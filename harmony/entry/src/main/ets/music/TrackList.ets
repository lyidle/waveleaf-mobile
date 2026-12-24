import { Rows } from '../common/Rows'
import { Track } from './Tracks'
import { session } from './Session'

@Component
export struct TrackList {
  @StorageProp('uiFont') uiFont: string = ''
  @Prop @Watch('refresh') rows: Track[] = []
  private visible = new Rows<Track>()
  @StorageProp('currentKey') current: string = ''
  actions: (row: Track) => MenuElement[] = () => []
  selected: () => void = () => {}

  aboutToAppear(): void {
    this.refresh()
  }

  private refresh(): void {
    this.visible.replace(this.rows)
  }

  build() {
    List({ space: 6 }) {
      LazyForEach(this.visible, (row: Track) => {
        ListItem() {
          Row({ space: 12 }) {
            Row({ space: 12 }) {
              Text(row.title.slice(0, 1)).fontFamily(this.uiFont).fontSize(20).fontWeight(FontWeight.Medium)
                .width(44).height(44).textAlign(TextAlign.Center).borderRadius(10)
                .backgroundColor($r('app.color.tint')).fontColor($r('app.color.primary'))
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
            Button('···').fontSize(17).width(42).height(42).backgroundColor(Color.Transparent)
              .fontColor($r('app.color.sub')).accessibilityText('更多操作').bindMenu(this.actions(row))
          }.padding({ left: 12, right: 8, top: 3, bottom: 3 })
            .backgroundColor($r('app.color.surface')).borderRadius(12)
        }
      }, (row: Track) => row.key + row.favorite.toString())
    }.width('100%').height('100%')
  }
}
