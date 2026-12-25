import { Segmented } from '../common/Controls'
import { Artwork } from './Artwork'
import { listening } from './ListeningData'
import { ListeningSummary, RankedSong, summary } from './PlayCounts'
import { session } from './Session'
import { Track } from './Tracks'

@Component
export struct StatisticsPanel {
  @StorageProp('uiFont') uiFont: string = ''
  @StorageProp('reduceMotion') reduce: boolean = false
  @StorageProp('currentKey') current: string = ''
  @StorageProp('listeningVersion') @Watch('refresh') version: number = 0
  @State period: number = 0
  @State stats: ListeningSummary = new ListeningSummary()
  close: () => void = () => {}
  private midnight: number = -1

  aboutToAppear(): void {
    this.refresh()
  }

  aboutToDisappear(): void {
    clearTimeout(this.midnight)
  }

  private refresh(): void {
    this.stats = summary(listening.data.counts, this.period, (id: string) => session.lookup(id))
    clearTimeout(this.midnight)
    const tomorrow = new Date()
    tomorrow.setHours(24, 0, 0, 0)
    this.midnight = setTimeout(() => this.refresh(), Math.max(1000, tomorrow.getTime() - Date.now()))
  }

  @Builder
  metric(name: string, value: number) {
    Column({ space: 4 }) {
      Text(value.toString()).fontFamily(this.uiFont).fontSize(22).fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.primary')).maxLines(1).minFontSize(14).maxFontSize(22)
      Text(name).fontFamily(this.uiFont).fontSize(14).fontColor($r('app.color.sub'))
    }.layoutWeight(1)
  }

  @Builder
  song(item: RankedSong) {
    Row({ space: 10 }) {
      Column() { Artwork({ track: item.track, edge: 128 }) }.width(44)
      Column({ space: 4 }) {
        Text(item.track.title).fontFamily(this.uiFont).fontSize(16).maxLines(1)
          .fontColor(this.current === item.track.key ? $r('app.color.primary') : $r('app.color.ink'))
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(item.track.artist).fontFamily(this.uiFont).fontSize(13).maxLines(1)
          .fontColor($r('app.color.sub')).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Text(item.plays + ' 次').fontFamily(this.uiFont).fontSize(14).fontColor($r('app.color.sub'))
    }.width('100%').height(60).onClick(() => {
      session.start(this.stats.top.map((row: RankedSong) => row.track), item.track)
      this.close()
    })
  }

  build() {
    Column({ space: 12 }) {
      Text('收听统计').fontFamily(this.uiFont).fontSize(20).fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.ink'))
      List({ space: 8 }) {
        ListItem() {
          Segmented({ names: ['近7天', '近30天', '今年', '全部'], selected: this.period, change: (index: number) => {
            this.getUIContext().animateTo({ duration: this.reduce ? 0 : 160 }, () => {
              this.period = index
              this.refresh()
            })
          } })
        }.padding({ left: 18, right: 18 })
        ListItem() {
          Column({ space: 14 }) {
            Row() {
              this.metric('播放次数', this.stats.total)
              this.metric('歌曲', this.stats.songs)
            }.width('100%')
            Row() {
              this.metric('歌手', this.stats.artists)
              this.metric('专辑', this.stats.albums)
            }.width('100%')
          }.padding(14).backgroundColor($r('app.color.surface')).borderRadius(16)
        }.padding({ left: 18, right: 18 })
        ListItem() {
          Text('按本地日期统计，暂停后继续播放不重复计数。').fontFamily(this.uiFont)
            .fontSize(13).fontColor($r('app.color.sub'))
        }.padding({ left: 18, right: 18 })
        ListItem() {
          Text(this.stats.songs ? '常听歌曲' : '这段时间还没有收听记录').fontFamily(this.uiFont)
            .fontSize(17).fontWeight(FontWeight.Medium).fontColor($r('app.color.ink')).padding({ top: 8 })
        }.padding({ left: 18, right: 18 })
        ForEach(this.stats.top, (item: RankedSong) => {
          ListItem() { this.song(item) }.padding({ left: 18, right: 18 })
        }, (item: RankedSong) => item.track.key + ':' + item.plays)
      }.layoutWeight(1).width('100%').scrollBar(BarState.Auto).scrollBarWidth(3)
    }.width('100%').height('100%').padding({ top: 18, bottom: 18 }).backgroundColor($r('app.color.paper'))
  }
}
