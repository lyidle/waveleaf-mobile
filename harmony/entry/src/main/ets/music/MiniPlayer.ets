import { Action } from '../common/Controls'
import { Artwork } from './Artwork'
import { session } from './Session'
import { Track } from './Tracks'
import { TrackList } from './TrackList'

@Component
export struct QueuePanel {
  @StorageProp('uiFont') uiFont: string = ''
  @State rows: Track[] = []
  close: () => void = () => {}

  aboutToAppear(): void {
    this.rows = session.order()
  }

  build() {
    Column({ space: 12 }) {
      Text('播放队列 · ' + this.rows.length + ' 首').fontFamily(this.uiFont)
        .fontColor($r('app.color.ink')).fontSize(18).fontWeight(FontWeight.Medium)
      Column() {
        TrackList({ rows: this.rows, queue: true, selected: this.close })
      }.layoutWeight(1)
    }.width('100%').height('100%').padding(18).backgroundColor($r('app.color.paper'))
  }
}

@Component
struct MiniProgress {
  @StorageProp('elapsed') elapsed: number = 0
  @StorageProp('duration') duration: number = 0

  build() {
    Progress({ value: Math.min(this.elapsed, this.duration), total: Math.max(1, this.duration), type: ProgressType.Linear })
      .width('94%').height(3).color($r('app.color.primary')).backgroundColor($r('app.color.line'))
      .style({ strokeWidth: 3 })
  }
}

@Component
export struct MiniPlayer {
  @StorageProp('uiFont') uiFont: string = ''
  @StorageProp('playing') playing: boolean = false
  @Prop track: Track = new Track()
  @State queue: boolean = false

  @Builder
  panel() {
    QueuePanel({ close: () => this.queue = false })
  }

  build() {
    Column({ space: 7 }) {
      Row({ space: 4 }) {
        Row({ space: 10 }) {
          ForEach([this.track], (item: Track) => {
            Column() { Artwork({ track: item, edge: 128 }) }.width(44)
          }, (item: Track) => item.key)
          Column({ space: 3 }) {
            Text(this.track.title).fontFamily(this.uiFont).fontSize(16).maxLines(1)
              .fontColor($r('app.color.ink')).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(this.track.artist).fontFamily(this.uiFont).fontSize(13).maxLines(1)
              .fontColor($r('app.color.sub')).textOverflow({ overflow: TextOverflow.Ellipsis })
          }.layoutWeight(1).alignItems(HorizontalAlign.Start)
        }.layoutWeight(1).onClick(() => this.getUIContext().getRouter().pushUrl({ url: 'pages/Player' }))
        Action({ text: this.playing ? '暂停' : '播放', primary: true, tap: () => session.toggle() })
        Action({ text: '队列', tap: () => this.queue = true })
      }.width('100%')
      MiniProgress()
    }.width('100%').padding({ top: 9, left: 10, right: 6, bottom: 3 })
      .backgroundColor($r('app.color.surface')).borderRadius(21)
      .shadow({ radius: 14, color: '#1C161D44', offsetY: 3 })
      .bindSheet($$this.queue, this.panel(), { height: SheetSize.MEDIUM, showClose: true })
  }
}
