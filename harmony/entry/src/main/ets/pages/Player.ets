import { common, ConfigurationConstant } from '@kit.AbilityKit'
import { request } from '../common/Core'
import { FontSettings } from '../common/FontSettings'
import { Rows } from '../common/Rows'
import { Action, Header, Segmented, EmptyState } from '../common/Controls'
import { atomicWrite, choose, read, readOptional } from '../common/Files'
import { commitLibrary } from '../common/LibraryVersion'
import { Artwork } from '../music/Artwork'
import { Line, lines, lyricColor } from '../music/Lines'
import { QueueDrawer } from '../music/QueueDrawer'
import { PlaylistEditor } from '../music/Playlists'
import { localPath, Track, toggleFavorite } from '../music/Tracks'
import { session } from '../music/Session'

@Entry
@Component
struct Player {
  @StorageProp('reduceMotion') reduce: boolean = false
  @StorageProp('uiFont') uiFont: string = ''
  @StorageProp('lyricFont') lyricFont: string = ''
  private context = this.getUIContext().getHostContext() as common.UIAbilityContext
  private scroller: Scroller = new Scroller()
  private dark: boolean = this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK
  @StorageProp('currentKey') @Watch('changed') current: string = ''
  @StorageProp('duration') duration: number = 0
  @StorageProp('playing') playing: boolean = false
  @StorageProp('elapsed') @Watch('tick') elapsed: number = 0
  @State wide: boolean = false
  @State compact: boolean = false
  @State coverSize: number = 1
  @State active: number = -1
  private lyrics = new Rows<Line>()
  @State adding: boolean = false
  private target: string = ''
  @State lineCount: number = 0
  @State tab: number = 0
  @State track: Track = new Track()
  @State colors: string = ''
  @State preview: number = -1
  @State showQueue: boolean = false
  @State showFonts: boolean = false
  @State mode: string = ''
  private modes: string[] = ['order', 'loop', 'one', 'shuffle']
  private captions: string[] = ['顺序播放', '列表循环', '单曲循环', '随机播放']

  onPageShow(): void {
    session.observing = true
    this.mode = session.queue.state.mode
    try {
      this.colors = readOptional(this.context.filesDir + '/colors.txt', 96)
    } catch (e) {
      this.colors = ''
    }
    AppStorage.setOrCreate('elapsed', session.queue.state.position)
    this.changed()
  }

  onBackPress(): boolean {
    if (!this.showQueue) {
      return false
    }
    this.showQueue = false
    return true
  }

  onPageHide(): void {
    session.observing = false
    session.savePosition()
  }

  private changed(): void {
    const track = session.current()
    if (!track) {
      this.showQueue = false
      this.getUIContext().getRouter().back()
      return
    }
    this.track = track
    this.active = -1
    this.preview = -1
    this.loadLyrics()
  }

  private loadLyrics(): void {
    this.active = -1
    if (this.tab !== 1) {
      if (this.lineCount > 0) {
        this.lyrics.replace([])
        this.lineCount = 0
        request('lyrics', '')
      }
      return
    }
    try {
      this.lyrics.replace(lines(readOptional(localPath(this.context.filesDir, this.track.key, false), 512 * 1024)))
      this.lineCount = this.lyrics.totalCount()
      this.tick()
    } catch (e) {
      this.lyrics.replace([])
      this.lineCount = 0
    }
  }

  private tick(): void {
    if (this.lineCount === 0 || this.tab !== 1) {
      return
    }
    const index = Number(request('index', '', '', this.elapsed))
    if (index !== this.active) {
      this.getUIContext().animateTo({ duration: this.reduce ? 0 : 180 }, () => this.active = index)
      if (index >= 0) {
        this.scroller.scrollToIndex(index, !this.reduce, ScrollAlign.CENTER)
      }
    }
  }

  private async attach(): Promise<void> {
    const key = this.track.key
    try {
      const url = await choose(this.context, '歌词|.lrc,.txt')
      if (!url) {
        return
      }
      const text = read(url, 512 * 1024)
      if (lines(text).length === 0) {
        throw new Error('文件没有歌词')
      }
      commitLibrary(localPath(this.context.filesDir, key, false), text)
    } catch (e) {
      this.getUIContext().getPromptAction().showToast({ message: '请导入 512 KiB 内的 UTF-8 歌词' })
    } finally {
      this.changed()
    }
  }

  private options(): MenuElement[] {
    return this.modes.map((mode: string, index: number): MenuElement => {
      return { value: this.captions[index], action: () => {
        session.queue.mode(mode)
        this.mode = mode
      } }
    })
  }

  @Builder
  lyricSettings() {
    Column() {
      FontSettings({ lyricsOnly: true })
    }.width('100%').padding(18)
  }

  @Builder
  addPanel() {
    PlaylistEditor({ adding: [this.target], close: () => this.adding = false })
  }

  private favorite(): void {
    try {
      const tracks = toggleFavorite(this.context.filesDir, this.track.key)
      session.update(tracks)
      AppStorage.setOrCreate('favoritesChanged', true)
      this.track = session.current() ?? this.track
    } catch (e) {
      this.getUIContext().getPromptAction().showToast({ message: '收藏修改失败' })
    }
  }

  private switchTab(tab: number): void {
    this.getUIContext().animateTo({ duration: this.reduce ? 0 : 175, curve: Curve.EaseOut }, () => this.tab = tab)
    this.loadLyrics()
  }

  @Builder
  mediaPanel() {
    Segmented({ names: ['封面', '歌词'], selected: this.tab, change: (tab: number) => this.switchTab(tab) })
    if (this.tab === 0) {
      Column() {
        ForEach([this.track], (track: Track) => {
          Column() { Artwork({ track: track }) }.width(this.coverSize)
        }, (track: Track) => track.key)
      }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center).clip(true)
        .accessibilityText('查看歌词').onClick(() => this.switchTab(1))
        .onAreaChange((_, area) => {
          this.coverSize = Math.max(1, Math.min(400, Number(area.height), Number(area.width)))
        })
        .transition(TransitionEffect.OPACITY.animation({ duration: this.reduce ? 0 : 160 }))
    } else if (this.lineCount === 0) {
      EmptyState({ title: '还没有歌词', hint: '从右上角的更多操作中导入 LRC 或文本文件。' })
    } else {
      List({ space: 18, scroller: this.scroller }) {
        LazyForEach(this.lyrics, (line: Line, index: number) => {
          ListItem() {
            Text(line.text).fontFamily(this.lyricFont).fontSize(19).lineHeight(28).width('100%')
              .fontWeight(index === this.active ? FontWeight.Bold : FontWeight.Regular)
              .fontColor(lyricColor(this.colors, this.dark, index === this.active))
              .onClick(() => {
                if (line.time >= 0) {
                  session.seek(line.time)
                }
              })
          }
        }, (line: Line, index: number) => index + ':' + line.time + ':' + line.text)
      }.layoutWeight(1).padding(12).scrollBar(BarState.Off)
        .onAppear(() => {
          this.active = -1
          this.tick()
        })
        .transition(TransitionEffect.OPACITY.animation({ duration: this.reduce ? 0 : 160 }))
    }
  }

  @Builder
  playback() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Column({ space: 5 }) {
          Text(this.track.title).fontFamily(this.uiFont).fontSize(22).fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.ink')).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.track.artist + ' · ' + this.track.album).fontFamily(this.uiFont).fontSize(15)
            .fontColor($r('app.color.sub')).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        Button(this.track.favorite ? '♥' : '♡').width(46).height(46).fontSize(28)
          .accessibilityText(this.track.favorite ? '取消收藏' : '收藏')
          .backgroundColor(Color.Transparent).fontColor($r('app.color.primary')).onClick(() => this.favorite())
      }.width('100%')
      Row() {
        Text(request('clock', '', '', this.preview >= 0 ? this.preview : this.elapsed)).fontFamily(this.uiFont)
          .fontColor($r('app.color.sub')).fontSize(12)
        Slider({ value: this.preview >= 0 ? this.preview : this.elapsed, min: 0, max: Math.max(1, this.duration) })
          .enabled(this.duration > 0).layoutWeight(1).selectedColor($r('app.color.primary'))
          .onChange((value: number, phase: SliderChangeMode) => {
            if (phase === SliderChangeMode.End || phase === SliderChangeMode.Click) {
              session.seek(value)
              this.preview = -1
            } else {
              this.preview = value
            }
          })
        Text(request('clock', '', '', this.duration)).fontFamily(this.uiFont).fontSize(12).fontColor($r('app.color.sub'))
      }.width('100%')
      Row({ space: 8 }) {
        Action({ text: '上一首', tap: () => session.advance(false) })
        Action({ text: this.playing ? '暂停' : '播放', primary: true, tap: () => session.toggle() })
        Action({ text: '下一首', tap: () => session.advance(true) })
      }
      Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center, justifyContent: FlexAlign.Center }) {
        Button(this.captions[Math.max(0, this.modes.indexOf(this.mode))]).fontFamily(this.uiFont).bindMenu(this.options())
          .backgroundColor(Color.Transparent).fontColor($r('app.color.sub')).fontSize(14)
        Action({ text: '播放队列', tap: () => this.showQueue = true })
      }.width('100%')
    }.width('100%')
  }

  private more(): MenuElement[] {
    const items: MenuElement[] = [
      { value: '加入歌单', action: () => {
        this.target = this.track.key
        this.adding = true
      } },
      { value: '导入歌词', action: () => this.attach() },
      { value: '歌词字体', action: () => this.showFonts = true },
      { value: '插件中心', action: () => this.getUIContext().getRouter().pushUrl({ url: 'pages/Plugins' }) }
    ]
    if (this.colors) {
      items.push({ value: '恢复默认配色', action: () => {
        try {
          atomicWrite(this.context.filesDir + '/colors.txt', '')
          this.colors = ''
        } catch (e) {
          this.getUIContext().getPromptAction().showToast({ message: '配色保存失败' })
        }
      } })
    }
    return items
  }

  @Builder
  player() {
    Column({ space: 12 }) {
      Row() {
        Header({ title: '正在播放' }).layoutWeight(1)
          .bindSheet($$this.showFonts, this.lyricSettings(), { height: SheetSize.FIT_CONTENT })
        Button('···').width(46).height(44).fontSize(20).backgroundColor($r('app.color.surface'))
          .fontColor($r('app.color.primary')).accessibilityText('更多操作').bindMenu(this.more())
          .bindSheet($$this.adding, this.addPanel(), { height: SheetSize.MEDIUM, showClose: true })
      }.width('100%').padding({ left: 16, right: 16 })
      if (this.wide) {
        Row({ space: 24 }) {
          Column({ space: 10 }) { this.mediaPanel() }.layoutWeight(1).height('100%').padding({ left: 16 })
          Scroll() {
            Column() { this.playback() }.width('100%').padding({ right: 16 })
          }.layoutWeight(1).constraintSize({ maxHeight: '100%' }).scrollBar(BarState.Auto).scrollBarWidth(3)
        }.layoutWeight(1).width('100%')
      } else if (this.compact) {
        Scroll() {
          Column({ space: 12 }) {
            Column({ space: 10 }) { this.mediaPanel() }.height(212).width('100%')
            this.playback()
          }.width('100%').padding({ left: 16, right: 16 })
        }.width('100%').layoutWeight(1).scrollBar(BarState.Auto).scrollBarWidth(3)
      } else {
        Column({ space: 12 }) {
          this.mediaPanel()
          this.playback()
        }.width('100%').layoutWeight(1).padding({ left: 16, right: 16 })
      }
    }.width('100%').height('100%').padding({ top: 12, bottom: 12 }).backgroundColor($r('app.color.paper'))
      .linearGradient({ direction: GradientDirection.Bottom, colors: [[$r('app.color.tint'), 0], [$r('app.color.paper'), 0.8]] })
      .onAreaChange((_, area) => {
        const width = Number(area.width)
        const height = Number(area.height)
        this.wide = width >= 740 || (width >= 600 && height < 580)
        this.compact = height < 530
      })
  }

  build() {
    Stack() {
      QueueDrawer({ open: $showQueue, allowSwipe: !this.adding && !this.showFonts && this.preview < 0 }) {
        this.player()
      }
    }.width('100%').height('100%')
  }
}
