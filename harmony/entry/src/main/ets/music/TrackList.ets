import { Rows } from '../common/Rows'
import { Artwork } from './Artwork'
import { Track } from './Tracks'
import { session } from './Session'
import { SongJump } from './SongIndex'
import { SongRail } from './SongRail'

@Component
export struct TrackList {
  @StorageProp('uiFont') uiFont: string = ''
  @Link @Watch('refresh') rows: Track[]
  @Prop jumps: SongJump[] = []
  @State viewportHeight: number = 0
  scroller: Scroller = new Scroller()
  first: number = 0
  private visible = new Rows<Track>()
  @StorageProp('currentKey') current: string = ''
  queue: boolean = false
  @Prop ordered: boolean = false
  @Prop selecting: boolean = false
  @Prop marked: string[] = []
  toggleTrack: (row: Track) => void = () => {}
  @Prop @Watch('refresh') contextKey: string = ''
  actions: (row: Track) => MenuElement[] = () => []
  selected: () => void = () => {}
  remove: (row: Track) => void = () => {}

  aboutToAppear(): void {
    this.refresh()
  }

  private refresh(): void {
    this.visible.replace(this.rows)
  }

  private rowKey(row: Track): string {
    let key = this.contextKey + row.key + row.favorite.toString()
    if (this.ordered) {
      if (this.rows[0]?.key === row.key) {
        key += '-first'
      }
      if (this.rows[this.rows.length - 1]?.key === row.key) {
        key += '-last'
      }
    }
    return key
  }

  @Builder
  songs() {
    List({ scroller: this.scroller, initialIndex: this.first }) {
      LazyForEach(this.visible, (row: Track) => {
        ListItem() {
          Row({ space: 12 }) {
            Row({ space: 12 }) {
              Column() { Artwork({ track: row, edge: 128 }) }.width(46)
              Column({ space: 5 }) {
                Text() {
                  if (row.favorite) {
                    Span('♥  ')
                  }
                  Span(row.title).fontFamily(this.uiFont)
                }.fontSize(16).maxLines(1)
                  .fontColor(this.current === row.key ? $r('app.color.primary') : $r('app.color.ink'))
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(row.artist + ' · ' + row.album).fontFamily(this.uiFont).fontSize(13).fontColor($r('app.color.sub'))
                  .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
            }.layoutWeight(1).height(60)
              .onClick(() => {
                if (this.selecting) {
                  this.toggleTrack(row)
                  return
                }
                if (this.queue) {
                  session.playQueued(row)
                } else {
                  session.start(this.rows, row)
                }
                this.selected()
              })
            if (this.selecting) {
              Button(this.marked.includes(row.key) ? '✓' : '○')
                .width(42).height(42).backgroundColor(Color.Transparent)
                .fontColor($r('app.color.primary')).accessibilityText('选择' + row.title)
                .onClick(() => this.toggleTrack(row))
            } else if (this.queue) {
              Button('−').fontSize(22).width(44).height(44).backgroundColor(Color.Transparent)
                .fontColor($r('app.color.sub')).accessibilityText('移出队列，' + row.title)
                .onClick(() => this.remove(row))
            } else {
              Button('···').fontSize(17).width(42).height(42).backgroundColor(Color.Transparent)
                .fontColor($r('app.color.sub')).accessibilityText('更多操作').bindMenu(this.actions(row))
            }
          }.width('100%').padding({ left: 14, right: this.jumps.length > 1 && this.viewportHeight >= 92 ? 48 : 8, top: 3, bottom: 3 })
            .backgroundColor((this.selecting ? this.marked.includes(row.key) : this.queue && this.current === row.key) ? $r('app.color.tint') : Color.Transparent)
            .accessibilitySelected(this.selecting ? this.marked.includes(row.key) : this.current === row.key)
        }
      }, (row: Track) => this.rowKey(row))
    }.width('100%').height('100%').scrollBar(BarState.Auto).scrollBarWidth(3)
  }

  build() {
    Stack({ alignContent: Alignment.End }) {
      this.songs()
      if (this.jumps.length > 1 && this.viewportHeight >= 92) {
        SongRail({ jumps: this.jumps, available: this.viewportHeight, scroller: this.scroller })
      }
    }.width('100%').height('100%').onAreaChange((_, area) => this.viewportHeight = Number(area.height))
  }
}
