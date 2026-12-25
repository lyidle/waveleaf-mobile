import { SongJump } from './SongIndex'

@Component
export struct SongRail {
  @StorageProp('reduceMotion') reduce: boolean = false
  @Prop jumps: SongJump[] = []
  @Prop available: number = 0
  @State expanded: boolean = false
  @State active: number = -1
  scroller: Scroller = new Scroller()

  private railHeight(): number {
    return Math.max(1, Math.min(this.available - 52, this.jumps.length * 22))
  }

  private step(): number {
    return this.railHeight() / Math.max(1, this.jumps.length)
  }

  private slide(event: TouchEvent): void {
    if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
      this.active = -1
      return
    }
    if (!event.touches.length || !this.jumps.length) {
      return
    }
    const target = Math.min(this.jumps.length - 1, Math.max(0, Math.floor(event.touches[0].y / this.step())))
    if (target !== this.active) {
      this.active = target
      this.scroller.scrollToIndex(this.jumps[target].index, false, ScrollAlign.START)
    }
  }

  build() {
    Column() {
      Button(this.expanded ? '›' : 'A–Z').fontSize(this.expanded ? 21 : 13).padding(0).width(36).height(44)
        .backgroundColor(Color.Transparent).fontColor($r('app.color.primary'))
        .accessibilityText(this.expanded ? '收起首字母索引' : '展开首字母索引')
        .onClick(() => {
          this.getUIContext().animateTo({ duration: this.reduce ? 0 : 180, curve: Curve.EaseOut }, () => {
            this.expanded = !this.expanded
            this.active = -1
          })
        })
      if (this.expanded) {
        Stack({ alignContent: Alignment.TopStart }) {
          Column() {
            ForEach(this.jumps, (jump: SongJump, index: number) => {
              Stack() {
                if (index % Math.ceil(13 / this.step()) === 0) {
                  Text(jump.label).fontSize(11).width(36).height(14).textAlign(TextAlign.Center)
                    .fontColor($r('app.color.primary')).fontWeight(FontWeight.Medium)
                }
              }.width(36).height(this.step()).accessibilityText(jump.label)
                .onClick(() => this.scroller.scrollToIndex(jump.index, false, ScrollAlign.START))
            }, (jump: SongJump) => jump.label + ':' + jump.index)
          }.width(36).height(this.railHeight()).onTouch((event: TouchEvent) => this.slide(event))
          if (this.active >= 0 && this.active < this.jumps.length) {
            Text(this.jumps[this.active].label).fontSize(17).fontWeight(FontWeight.Bold)
              .width(48).height(48).borderRadius(24).textAlign(TextAlign.Center)
              .backgroundColor($r('app.color.primary')).fontColor($r('app.color.on_primary'))
              .position({ x: -56, y: (this.active + 0.5) * this.step() - 24 }).hitTestBehavior(HitTestMode.None)
          }
        }.width(36).height(this.railHeight()).margin({ bottom: 8 }).transition(TransitionEffect.OPACITY)
      }
    }.width(36).borderRadius(18).backgroundColor($r('app.color.tint')).margin({ right: 8 })
  }
}
