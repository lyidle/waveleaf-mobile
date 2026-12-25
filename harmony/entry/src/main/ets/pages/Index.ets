import { common } from '@kit.AbilityKit'
import { Action, EmptyState } from '../common/Controls'
import { atomicWrite } from '../common/Files'
import { Track, importTracks, load, removeTrack, toggleFavorite } from '../music/Tracks'
import { Collections } from '../music/Collections'
import { TrackList } from '../music/TrackList'
import { TrackSelection } from '../music/TrackSelection'
import { session } from '../music/Session'
import { listening, Playlist } from '../music/ListeningData'
import { PlaylistEditor, Playlists } from '../music/Playlists'
import { MiniPlayer } from '../music/MiniPlayer'
import { LibraryToolbar } from '../music/LibraryToolbar'
import { ExportPanel } from '../music/ExportPanel'
import { QueueDrawer } from '../music/QueueDrawer'
import { SongIndex, SongJump } from '../music/SongIndex'
import { StatisticsPanel } from '../music/StatisticsPanel'

@Entry
@Component
struct Index {
  @StorageProp('uiFont') uiFont: string = ''
  private context = this.getUIContext().getHostContext() as common.UIAbilityContext
  private tracks: Track[] = []
  private loaded: boolean = false
  @State count: number = 0
  @State filtered: Track[] = []
  private songIndex = new SongIndex()
  @State jumps: SongJump[] = []
  @State selecting: boolean = false
  @State marked: string[] = []
  @State showQueue: boolean = false
  @State lists: Playlist[] = []
  @State tab: number = 0
  @State query: string = ''
  @State busy: boolean = false
  @State exporting: boolean = false
  @State cancelling: boolean = false
  @State compact: boolean = false
  @State detail: string = ''
  @State playlist: string = ''
  private artist: boolean = false
  @State editor: boolean = false
  @State statistics: boolean = false
  private editing: string = ''
  private adding: string[] = []
  @State active: Track = new Track()
  @StorageProp('currentKey') @Watch('retitle') current: string = ''
  @StorageProp('listeningVersion') @Watch('updated') version: number = 0
  @StorageLink('musicIssue') @Watch('issue') message: string = ''
  private pending: number = -1

  onPageShow(): void {
    session.observing = true
    try {
      if (!this.loaded || AppStorage.get<boolean>('favoritesChanged')) {
        this.reload()
        this.loaded = true
        AppStorage.setOrCreate('favoritesChanged', false)
      }
      this.retitle()
      AppStorage.setOrCreate('elapsed', session.queue.state.position)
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

  onPageHide(): void {
    session.observing = false
  }

  onBackPress(): boolean {
    if (this.exporting) {
      this.cancelling = true
      return true
    }
    if (this.showQueue) {
      this.showQueue = false
      return true
    }
    if (this.selecting && !this.editor) {
      this.selecting = false
      this.marked = []
      return true
    }
    if (!this.detail || this.editor || this.statistics) {
      return false
    }
    this.back()
    return true
  }

  private back(): void {
    this.detail = ''
    this.playlist = ''
    this.filter()
  }

  aboutToDisappear(): void {
    clearTimeout(this.pending)
  }

  private retitle(): void {
    this.active = session.current() ?? new Track()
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
    this.count = this.tracks.length
    session.open(this.context, this.tracks)
    this.retitle()
    this.filter()
  }

  private updated(): void {
    if (this.tab >= 4 || this.playlist) {
      this.filter()
    }
  }

  private filter(): void {
    this.selecting = false
    this.marked = []
    this.jumps = []
    if (this.playlist) {
      const item = listening.data.playlists.find((list: Playlist) => list.id === this.playlist)
      if (item) {
        this.detail = item.name
        this.filtered = session.resolve(item.trackIds)
      } else {
        this.back()
      }
      return
    }
    if (this.detail) {
      const members = this.tracks.filter((row: Track) => (this.artist ? row.artist : row.album) === this.detail)
      this.filtered = this.songIndex.group(members)
      this.jumps = this.songIndex.jumps
      return
    }
    const key = this.query.toLowerCase().trim()
    if (this.tab === 4) {
      this.lists = listening.data.playlists.filter((list: Playlist) => list.name.toLowerCase().includes(key))
      this.filtered = []
      return
    }
    const rows = this.tab === 5 ? session.resolve(listening.recentKeys()) : this.tracks
    const matches = rows.filter((row: Track) => {
      return (this.tab !== 3 || row.favorite) &&
        (!key || (row.title + ' ' + row.album + ' ' + row.artist).toLowerCase().includes(key))
    })
    if (this.tab === 0 || this.tab === 3) {
      this.filtered = this.songIndex.group(matches)
      this.jumps = this.songIndex.jumps
    } else {
      this.filtered = matches
    }
  }

  private show(name: string, artist: boolean): void {
    this.detail = name
    this.artist = artist
    this.filter()
  }

  private confirmExport(): void {
    if (this.busy || this.exporting) {
      return
    }
    this.getUIContext().showAlertDialog({
      title: '导出音乐库资料',
      message: '导出歌曲信息、收藏、歌单和已关联的歌词。压缩包不含音频、本机路径或设备权限。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '选择位置', action: () => {
        this.cancelling = false
        this.exporting = true
      } }
    })
  }

  private async add(copy: boolean): Promise<void> {
    if (this.busy || this.exporting) {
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
      this.tracks = toggleFavorite(this.context.filesDir, row.key)
      session.update(this.tracks)
      this.retitle()
      this.filter()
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
            listening.forgetTrack(row.key)
            session.drop(row)
            this.reload()
          } catch (e) {
            this.toast('移除失败')
          }
        }
      }
    })
  }

  private edit(id: string, tracks: Track[]): void {
    this.editing = id
    this.adding = tracks.map((row: Track) => row.key)
    this.editor = true
  }

  private deleteList(): void {
    const id = this.playlist
    this.getUIContext().showAlertDialog({
      title: '删除「' + this.detail + '」？', message: '仅删除歌单，音乐库和原文件会保留。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '删除', action: () => { listening.deleteList(id) } }
    })
  }

  private actions(row: Track): MenuElement[] {
    const items: MenuElement[] = [
      { value: row.favorite ? '取消收藏' : '收藏', action: () => this.favorite(row) },
      { value: '下一首播放', action: () => session.enqueue(row, true) },
      { value: '加入队尾', action: () => session.enqueue(row, false) },
      { value: '加入歌单', action: () => this.edit('', [row]) }
    ]
    const id = this.playlist
    if (id) {
      if (this.filtered[0]?.key !== row.key) {
        items.push({ value: '上移', action: () => listening.move(id, row.key, -1) })
      }
      if (this.filtered[this.filtered.length - 1]?.key !== row.key) {
        items.push({ value: '下移', action: () => listening.move(id, row.key, 1) })
      }
      items.push({ value: '从歌单移除', action: () => listening.remove(id, row.key) })
    } else {
      if (!this.detail) {
        items.push({ value: '查看专辑', action: () => this.show(row.album, false) })
        items.push({ value: '查看歌手', action: () => this.show(row.artist, true) })
      }
      items.push({ value: '从音乐库移除', action: () => this.remove(row) })
    }
    return items
  }

  @Builder
  editPanel() {
    PlaylistEditor({ editing: this.editing, adding: this.adding, close: () => this.editor = false })
  }

  @Builder
  statisticsPanel() {
    StatisticsPanel({ close: () => this.statistics = false })
  }

  @Builder
  heading() {
    Row({ space: 8 }) {
      Action({ text: '返回', tap: () => this.back() })
      Text(this.detail).fontFamily(this.uiFont).fontSize(19).maxLines(1).fontWeight(FontWeight.Bold)
        .layoutWeight(1).fontColor($r('app.color.ink')).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.playlist) {
        Button('管理').fontFamily(this.uiFont).fontSize(14).fontColor($r('app.color.primary'))
          .backgroundColor($r('app.color.surface')).bindMenu([
          { value: '重命名', action: () => this.edit(this.playlist, []) },
          { value: '删除歌单', action: () => this.deleteList() }
        ])
      } else if (this.filtered.length > 0) {
        Action({ text: '加入歌单', tap: () => this.edit('', this.filtered) })
      }
    }.width('100%')
  }

  @Builder
  results() {
    if (this.tab === 4 && !this.detail) {
      Action({ text: '新建歌单', primary: true, tap: () => this.edit('', []) })
      Column() {
        Playlists({ lists: this.lists, select: (item: Playlist) => {
          this.playlist = item.id
          this.filter()
        } })
      }.layoutWeight(1)
    } else if (this.filtered.length === 0) {
      EmptyState({ title: this.busy ? '正在导入' : this.detail ? '还没有歌曲' : this.query ? '没有搜索结果' :
        this.tab === 5 ? '最近播放' : this.tab === 3 ? '还没有收藏' : '还没有歌曲',
        hint: this.playlist ? '在歌曲的更多操作中选择「加入歌单」。' : this.tab === 5 ? '最近播放会保留 100 首歌曲。' :
          this.tab === 3 ? '在歌曲的更多操作中选择「收藏」。' : '可导入音频文件，引用原文件或保存离线副本。' })
    } else if (!this.detail && (this.tab === 1 || this.tab === 2)) {
      Column() {
        Collections({ rows: this.filtered, artist: this.tab === 2, open: (name: string) => this.show(name, this.tab === 2) })
      }.layoutWeight(1)
    } else {
      if (this.selecting) {
        TrackSelection({ tracks: $filtered, keys: $marked, active: $selecting,
          add: (rows: Track[]) => this.edit('', rows) })
      } else {
      Row() {
        Action({ text: '播放全部', tap: () => session.start(this.filtered, this.filtered[0]) })
        Action({ text: '批量操作', tap: () => { this.selecting = true } })
        Blank()
        Text((this.tab === 5 && !this.detail ? '最近播放 · ' : '') + this.filtered.length + ' 首')
          .fontFamily(this.uiFont).fontSize(14).fontColor($r('app.color.sub'))
      }.width('100%').padding({ left: 14, right: 14 })
      }
      Column() {
        TrackList({ rows: $filtered, jumps: this.jumps, contextKey: this.playlist || this.detail,
          selecting: this.selecting, marked: this.marked, toggleTrack: (row: Track) => {
            this.marked = this.marked.includes(row.key) ?
              this.marked.filter((key: string) => key !== row.key) : this.marked.concat([row.key])
          },
          ordered: this.playlist.length > 0, actions: (row: Track) => this.actions(row) })
      }.layoutWeight(1)
    }
  }

  @Builder
  library() {
    Column({ space: this.compact ? 4 : 9 }) {
      Column() {
        if (this.detail) {
          this.heading()
        } else {
          LibraryToolbar({ count: this.count, compact: this.compact, busy: this.busy, tab: this.tab, query: this.query,
            exportMusic: () => this.confirmExport(),
            statistics: () => this.statistics = true, add: (copy: boolean) => this.add(copy),
            search: (value: string) => {
              this.query = value
              clearTimeout(this.pending)
              this.pending = setTimeout(() => this.filter(), 150)
            },
            change: (index: number) => {
              this.tab = index
              this.filter()
            } })
        }
      }.width('100%').padding({ left: 14, right: 14 })
      Column({ space: 6 }) {
        this.results()
      }.width('100%').layoutWeight(1).enabled(!this.busy)
        .bindSheet($$this.statistics, this.statisticsPanel(), { height: SheetSize.LARGE, showClose: true })
      if (this.current && this.active.key) {
        Column() {
          MiniPlayer({ track: this.active, openQueue: () => this.showQueue = true })
        }.width('100%').padding({ left: 12, right: 12 }).enabled(!this.busy)
      }
    }.width('100%').height('100%').padding({ top: this.compact ? 4 : 12, bottom: this.compact ? 4 : 10 })
      .backgroundColor($r('app.color.paper'))
      .enabled(!this.exporting).accessibilityLevel(this.exporting ? 'no-hide-descendants' : 'auto')
      .onAreaChange((_, area) => this.compact = Number(area.height) < 460)
      .bindSheet($$this.editor, this.editPanel(), { height: SheetSize.MEDIUM, showClose: true })
  }

  build() {
    Stack() {
      QueueDrawer({ open: $showQueue,
        allowSwipe: this.current.length > 0 && !this.busy && !this.editor && !this.statistics && !this.exporting }) {
        this.library()
      }
      if (this.exporting) {
        ExportPanel({ cancelling: $cancelling, complete: (message: string) => {
          this.exporting = false
          this.toast(message)
        } })
      }
    }.width('100%').height('100%')
  }
}
