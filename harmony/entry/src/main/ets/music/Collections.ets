import { Track } from './Tracks'
import { Artwork } from './Artwork'
import { Rows } from '../common/Rows'

class Group {
  name: string
  track: Track
  count: number = 1
  alternatives: Track[] = []

  constructor(name: string, track: Track) {
    this.name = name
    this.track = track
  }
}

@Component
export struct Collections {
  @StorageProp('uiFont') uiFont: string = ''
  @Prop @Watch('reload') rows: Track[] = []
  @Prop @Watch('reload') artist: boolean = false
  open: (name: string) => void = () => {}
  private items = new Rows<Group>()

  aboutToAppear(): void {
    this.reload()
  }

  private reload(): void {
    const groups = new Map<string, Group>()
    for (const track of this.rows) {
      const name = this.artist ? track.artist : track.album
      const group = groups.get(name)
      if (group) {
        group.count++
        if (group.alternatives.length < 3) {
          group.alternatives.push(track)
        }
      } else {
        groups.set(name, new Group(name, track))
      }
    }
    this.items.replace(Array.from(groups.values()).sort((a: Group, b: Group) => a.name.localeCompare(b.name)))
  }

  build() {
    List({ space: 10 }) {
      LazyForEach(this.items, (group: Group) => {
        ListItem() {
          Column({ space: 8 }) {
            Artwork({ track: group.track, alternatives: group.alternatives, edge: 240, round: this.artist, label: group.name })
            Text(group.name).fontFamily(this.uiFont).maxLines(1).fontColor($r('app.color.ink')).textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(group.count + ' 首').fontFamily(this.uiFont).fontSize(12).fontColor($r('app.color.sub'))
          }.width('100%').padding(14).backgroundColor($r('app.color.surface')).borderRadius(14)
            .onClick(() => this.open(group.name))
        }.padding({ left: 7, right: 7 })
      }, (group: Group) => this.artist.toString() + group.track.key + ':' + group.count +
        group.alternatives.map((track: Track) => track.key).join(':'))
    }.lanes({ minLength: 148, maxLength: 236 }).width('100%').height('100%').scrollBar(BarState.Auto).scrollBarWidth(3)
  }
}
