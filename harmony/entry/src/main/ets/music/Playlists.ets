import { Action, EmptyState } from '../common/Controls'
import { Rows } from '../common/Rows'
import { Artwork } from './Artwork'
import { listening, Playlist } from './ListeningData'
import { session } from './Session'
import { Track } from './Tracks'

@Component
struct PlaylistRow {
  @StorageProp('uiFont') uiFont: string = ''
  item: Playlist = new Playlist()
  private cover?: Track

  aboutToAppear(): void {
    this.cover = session.resolve(this.item.trackIds.slice(0, 1))[0]
  }

  build() {
    Row({ space: 12 }) {
      if (this.cover) {
        Column() { Artwork({ track: this.cover, edge: 128 }) }.width(48)
      } else {
        Text('单').fontFamily(this.uiFont).fontSize(19).fontColor($r('app.color.primary'))
          .width(48).height(48).textAlign(TextAlign.Center).backgroundColor($r('app.color.tint')).borderRadius(12)
      }
      Column({ space: 4 }) {
        Text(this.item.name).fontFamily(this.uiFont).fontSize(17).fontColor($r('app.color.ink')).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.item.trackIds.length + ' 首').fontFamily(this.uiFont).fontSize(13).fontColor($r('app.color.sub'))
      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      Text('›').fontSize(20).fontColor($r('app.color.sub'))
    }.width('100%').height(68).padding({ left: 14, right: 16 })
  }
}

@Component
export struct Playlists {
  @Prop @Watch('refresh') lists: Playlist[] = []
  private visible = new Rows<Playlist>()
  select: (item: Playlist) => void = () => {}

  aboutToAppear(): void {
    this.refresh()
  }

  private refresh(): void {
    this.visible.replace(this.lists)
  }

  build() {
    if (this.lists.length === 0) {
      EmptyState({ title: '没有找到歌单', hint: '可以新建歌单，再从歌曲的更多操作里添加音乐。' })
    } else {
      List() {
        LazyForEach(this.visible, (list: Playlist) => {
          ListItem() {
            PlaylistRow({ item: list })
          }.onClick(() => this.select(list))
        }, (list: Playlist) => list.id + ':' + list.modifiedAt)
      }.height('100%').width('100%').scrollBar(BarState.Auto).scrollBarWidth(3)
    }
  }
}

@Component
export struct PlaylistEditor {
  @StorageProp('uiFont') uiFont: string = ''
  editing: string = ''
  adding: string[] = []
  @State name: string = ''
  @State choosing: boolean = false
  close: () => void = () => {}

  aboutToAppear(): void {
    this.choosing = this.adding.length > 0 && listening.data.playlists.length > 0
    this.name = listening.data.playlists.find((item: Playlist) => item.id === this.editing)?.name ?? ''
  }

  build() {
    Column({ space: 16 }) {
      Text(this.choosing ? '加入歌单' : this.editing ? '重命名歌单' : '新建歌单')
        .fontFamily(this.uiFont).fontSize(19).fontColor($r('app.color.ink'))
      if (this.choosing) {
        Action({ text: '新建歌单', tap: () => this.choosing = false })
        Column() {
          Playlists({ lists: listening.data.playlists, select: (item: Playlist) => {
            if (listening.add(item.id, this.adding)) {
              this.close()
            }
          } })
        }.layoutWeight(1)
      } else {
        TextInput({ text: this.name, placeholder: '歌单名称' }).fontFamily(this.uiFont).maxLength(64)
          .padding({ left: 16, right: 16 }).margin({ left: 20, right: 20 })
          .onChange((value: string) => this.name = value)
        Row({ space: 12 }) {
          Action({ text: '取消', tap: this.close })
          Action({ text: this.editing ? '保存' : '创建', primary: true, tap: () => {
            if (listening.name(this.editing, this.name, this.adding)) {
              this.close()
            }
          } })
        }
      }
    }.width('100%').height('100%').padding({ top: 20, bottom: 20 }).backgroundColor($r('app.color.paper'))
  }
}
