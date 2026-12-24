import { Rows } from '../common/Rows'
import { Artwork } from './Artwork'
import { Track } from './Tracks'
import { session } from './Session'

@Component
export struct TrackList {
  @StorageProp('uiFont') uiFont: string = ''
  @Prop @Watch('refresh') rows: Track[] = []
  private visible = new Rows<Track>()
  @StorageProp('currentKey') current: string = ''
  queue: boolean = false
  @Prop ordered: boolean = false
  @Prop @Watch('refresh') contextKey: string = ''
  actions: (row: Track) => MenuElement[] = () => []
  selected: () => void = () => {}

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

  build() {
    List() {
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
                session.start(this.rows, row)
                this.selected()
              })
            if (!this.queue) {
              Button('···').fontSize(17).width(42).height(42).backgroundColor(Color.Transparent)
                .fontColor($r('app.color.sub')).accessibilityText('更多操作').bindMenu(this.actions(row))
            }
          }.padding({ left: 4, right: 2, top: 3, bottom: 3 })
        }
      }, (row: Track) => this.rowKey(row))
    }.width('100%').height('100%')
  }
}
