import { Action } from '../common/Controls'
import { Artwork } from './Artwork'
import { session } from './Session'
import { Track } from './Tracks'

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
  openQueue: () => void = () => {}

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
        Action({ text: '队列', tap: this.openQueue })
      }.width('100%')
      MiniProgress()
    }.width('100%').padding({ top: 9, left: 10, right: 6, bottom: 3 })
      .backgroundColor($r('app.color.surface')).borderRadius(21)
      .shadow({ radius: 14, color: '#1C161D44', offsetY: 3 })
  }
}
