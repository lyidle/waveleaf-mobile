import { KeyCode } from '@kit.InputKit'
import { session } from './Session'
import { Track } from './Tracks'
import { TrackList } from './TrackList'

@Component
struct QueueContents {
  @StorageProp('uiFont') uiFont: string = ''
  @StorageProp('reduceMotion') reduce: boolean = false
  @State rows: Track[] = []
  private scroller: Scroller = new Scroller()
  private first: number = 0
  close: () => void = () => {}

  aboutToAppear(): void {
    this.rows = session.order()
    this.first = this.currentIndex()
  }

  private currentIndex(): number {
    return Math.max(0, this.rows.findIndex((song: Track) => song.key === session.queue.state.current))
  }

  private remove(row: Track): void {
    session.removeFromQueue(row)
    this.rows = session.order()
    if (this.rows.length === 0) {
      this.close()
    }
  }

  build() {
    Column() {
      Row({ space: 4 }) {
        Text('播放队列 · ' + this.rows.length + ' 首').fontFamily(this.uiFont).fontWeight(FontWeight.Bold)
          .minFontSize(14).maxFontSize(18).maxLines(2).fontColor($r('app.color.ink')).layoutWeight(1)
        Button('定位').fontFamily(this.uiFont).fontSize(14).width(48).height(44)
          .backgroundColor(Color.Transparent).fontColor($r('app.color.primary')).accessibilityText('定位当前歌曲')
          .onClick(() => this.scroller.scrollToIndex(this.currentIndex(), !this.reduce, ScrollAlign.CENTER))
        Button('×').fontSize(24).width(44).height(44).defaultFocus(true).accessibilityText('关闭播放队列')
          .fontColor($r('app.color.ink')).backgroundColor(Color.Transparent).onClick(this.close)
      }.width('100%').padding({ left: 16, right: 6, top: 6, bottom: 6 })
      Divider().color($r('app.color.line'))
      Column() {
        TrackList({ rows: $rows, queue: true, scroller: this.scroller, first: this.first,
          selected: this.close, remove: (row: Track) => this.remove(row) })
      }.width('100%').layoutWeight(1)
    }.width('100%').height('100%').backgroundColor($r('app.color.surface'))
  }
}

@Component
export struct QueueDrawer {
  @Link open: boolean
  @Prop allowSwipe: boolean = true
  @BuilderParam content: () => void
  @StorageProp('reduceMotion') reduce: boolean = false
  private viewportWidth: number = 0
  private fromEdge: boolean = false

  build() {
    Stack({ alignContent: Alignment.End }) {
      Column() {
        this.content()
      }.width('100%').height('100%').enabled(!this.open)
        .accessibilityLevel(this.open ? 'no-hide-descendants' : 'auto')
      if (this.open) {
        Column().width('100%').height('100%').backgroundColor('#60000000')
          .onClick(() => this.open = false).accessibilityLevel('no')
          .transition(TransitionEffect.OPACITY.animation({ duration: this.reduce ? 0 : 180 }))
        Column() {
          QueueContents({ close: () => this.open = false })
        }.width('88%').constraintSize({ maxWidth: 420 }).height('100%').onClick(() => {})
          .transition(TransitionEffect.move(TransitionEdge.END).animation({
            duration: this.reduce ? 0 : 240, curve: Curve.EaseOut
          }))
      }
    }.width('100%').height('100%')
      .onAreaChange((_, area) => this.viewportWidth = Number(area.width))
      .parallelGesture(PanGesture({ direction: PanDirection.Horizontal, distance: 18 })
        .onActionStart((event: GestureEvent) => {
          const finger = event.fingerList[0]
          this.fromEdge = this.viewportWidth > 0 && !!finger && finger.localX - event.offsetX >= this.viewportWidth - 40
        })
        .onActionEnd((event: GestureEvent) => {
          if (Math.abs(event.offsetX) <= 1.6 * Math.abs(event.offsetY)) {
            return
          }
          if (this.open && event.offsetX > 48) {
            this.open = false
          } else if (!this.open && this.allowSwipe && this.fromEdge && event.offsetX < -48) {
            this.open = true
          }
        }))
      .onKeyEvent((event: KeyEvent): boolean => {
        if (this.open && event.type === KeyType.Down && event.keyCode === KeyCode.KEYCODE_ESCAPE) {
          this.open = false
          return true
        }
        return false
      })
  }
}
