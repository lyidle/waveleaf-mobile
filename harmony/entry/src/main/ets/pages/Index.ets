import { common } from '@kit.AbilityKit'
import { Header, Action, EmptyState, Segmented } from '../common/Controls'
import { atomicWrite } from '../common/Files'
import { Track, importTracks, load, removeTrack, store } from '../music/Tracks'
import { Collections } from '../music/Collections'
import { TrackList } from '../music/TrackList'
import { session } from '../music/Session'

@Entry
@Component
struct Index {
  @StorageProp('uiFont') uiFont: string = ''
  private context = this.getUIContext().getHostContext() as common.UIAbilityContext
  private tracks: Track[] = []
  @State filtered: Track[] = []
  @State title: string = ''
  private loaded: boolean = false
  @State tab: number = 0
  @State query: string = ''
  @State busy: boolean = false
  @State detail: string = ''
  @State members: Track[] = []
  @State sheet: boolean = false
  @StorageProp('playing') playing: boolean = false
  @StorageProp('currentKey') @Watch('retitle') current: string = ''
  @StorageLink('musicIssue') @Watch('issue') message: string = ''
  private pending: number = -1

  onPageShow(): void {
    try {
      if (!this.loaded) {
        this.reload()
        this.loaded = true
      }
      this.retitle()
      const colors = AppStorage.get<string>('pluginResult')
      if (colors) {
        atomicWrite(this.context.filesDir + '/colors.txt', colors)
        AppStorage.delete('pluginResult')
        this.toast('歌词配色已应用')
      }
    } catch (e) {
      this.toast('无法读取音乐库或保存配色')
    }
  }

  aboutToDisappear(): void {
    clearTimeout(this.pending)
  }

  private retitle(): void {
    this.title = session.current()?.title ?? ''
  }

  private toast(value: string): void {
    this.getUIContext().getPromptAction().showToast({ message: value })
  }

  private issue(): void {
    if (this.message) {
      this.toast(this.message)
      this.message = ''
    }
  }

  private reload(): void {
    this.tracks = load(this.context.filesDir)
    session.open(this.context, this.tracks)
    this.retitle()
    this.filter()
    if (this.sheet) {
      this.members = this.members.map((row: Track) => this.tracks.find((v: Track) => v.key === row.key))
        .filter((row: Track | undefined) => row !== undefined) as Track[]
    }
  }

  private filter(): void {
    const key = this.query.toLowerCase().trim()
    this.filtered = this.tracks.filter((row: Track) => {
      return (this.tab !== 3 || row.favorite) &&
        (!key || (row.title + ' ' + row.album + ' ' + row.artist).toLowerCase().includes(key))
    })
  }

  private show(name: string, artist: boolean): void {
    this.detail = name
    this.members = this.tracks.filter((row: Track) => (artist ? row.artist : row.album) === name)
    this.sheet = true
  }

  private async add(copy: boolean): Promise<void> {
    if (this.busy) {
      return
    }
    this.busy = true
    try {
      const message = await importTracks(this.context, copy)
      if (message) {
        this.toast(message)
      }
      this.reload()
    } catch (e) {
      this.toast('音乐导入失败，请检查文件权限和可用空间')
    } finally {
      this.busy = false
    }
  }

  private favorite(row: Track): void {
    if (this.busy) {
      return
    }
    try {
      const index = this.tracks.findIndex((item: Track) => item.key === row.key)
      this.tracks[index].favorite = !this.tracks[index].favorite
      store(this.context.filesDir, this.tracks)
      this.reload()
    } catch (e) {
      this.toast('收藏修改失败')
    }
  }

  private remove(row: Track): void {
    this.getUIContext().showAlertDialog({
      title: '从音乐库移除「' + row.title + '」？',
      message: row.copy ? '将同时删除应用内副本，原文件会保留。' : '原文件会保留。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '移除', action: () => {
          try {
            removeTrack(this.context.filesDir, row)
            session.drop(row)
            this.reload()
          } catch (e) {
            this.toast('移除失败')
          }
        }
      }
    })
  }

  private actions(row: Track): MenuElement[] {
    return [
      { value: row.favorite ? '取消收藏' : '收藏', action: () => this.favorite(row) },
      { value: '下一首播放', action: () => session.later(row) },
      { value: '查看专辑', action: () => this.show(row.album, false) },
      { value: '查看歌手', action: () => this.show(row.artist, true) },
      { value: '从音乐库移除', action: () => this.remove(row) }
    ]
  }

  @Builder
  collection() {
    Column({ space: 14 }) {
      Text(this.detail).fontFamily(this.uiFont).fontSize(20).fontWeight(FontWeight.Bold).fontColor($r('app.color.ink'))
      Column() {
        TrackList({ rows: this.members, actions: (row: Track) => this.actions(row), selected: () => this.sheet = false })
      }.layoutWeight(1)
    }.width('100%').height('100%').padding(18).backgroundColor($r('app.color.paper'))
  }

  build() {
    Column({ space: 12 }) {
      Header({ title: '音乐库', back: false, action: '设置',
        tap: () => this.getUIContext().getRouter().pushUrl({ url: 'pages/Settings' }) })
      Row({ space: 10 }) {
        Search({ value: this.query, placeholder: '搜索音乐' })
          .textFont({ family: this.uiFont }).placeholderFont({ family: this.uiFont }).layoutWeight(1).height(44)
          .onChange((value: string) => {
            this.query = value
            clearTimeout(this.pending)
            this.pending = setTimeout(() => this.filter(), 150)
          })
        Button(this.busy ? '导入中…' : '导入').fontFamily(this.uiFont).fontColor($r('app.color.on_primary'))
          .backgroundColor($r('app.color.primary')).fontSize(14).enabled(!this.busy)
          .bindMenu([{ value: '引用原文件', action: () => this.add(false) },
            { value: '保存离线副本', action: () => this.add(true) }])
      }.width('100%')
      Segmented({ names: ['歌曲', '专辑', '歌手', '收藏'], selected: this.tab, change: (index: number) => {
        this.tab = index
        this.filter()
      } })
      if (this.filtered.length === 0) {
        EmptyState({ title: this.busy ? '正在导入' : this.query ? '没有搜索结果' : '还没有歌曲',
          hint: '引用原文件可节省空间，访问授权到期后请重新选择文件。离线副本可长期播放。' })
      } else {
        Column() {
          if (this.tab === 1 || this.tab === 2) {
            Collections({ rows: this.filtered, artist: this.tab === 2, open: (name: string) => this.show(name, this.tab === 2) })
          } else {
            TrackList({ rows: this.filtered, actions: (row: Track) => this.actions(row) })
          }
        }.layoutWeight(1).enabled(!this.busy)
      }
      if (this.current) {
        Row({ space: 6 }) {
          Text(this.title).fontFamily(this.uiFont).layoutWeight(1).maxLines(1).fontColor($r('app.color.ink')).height(50)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .onClick(() => this.getUIContext().getRouter().pushUrl({ url: 'pages/Player' }))
          Action({ text: this.playing ? '暂停' : '播放', primary: true, tap: () => session.toggle() })
          Action({ text: '下一首', tap: () => session.advance(true) })
        }.width('100%')
      }
    }.width('100%').height('100%').padding(16).backgroundColor($r('app.color.paper'))
      .bindSheet($$this.sheet, this.collection(), { height: SheetSize.MEDIUM, showClose: true })
  }
}
