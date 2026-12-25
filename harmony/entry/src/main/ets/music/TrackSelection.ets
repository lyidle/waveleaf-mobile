import { Action } from '../common/Controls'
import { Track } from './Tracks'
import { session } from './Session'

@Component
export struct TrackSelection {
  @StorageProp('uiFont') uiFont: string = ''
  @Link tracks: Track[]
  @Link keys: string[]
  @Link active: boolean
  add: (rows: Track[]) => void = () => {}

  private close(): void {
    this.active = false
    this.keys = []
  }

  private perform(op: string): void {
    const ids = new Set<string>(this.keys)
    const rows = this.tracks.filter((row: Track) => ids.has(row.key))
    if (!rows.length) {
      return
    }
    this.close()
    if (op === 'play') {
      session.start(rows, rows[0])
    } else if (op === 'append') {
      session.append(rows)
    } else {
      this.add(rows)
    }
  }

  build() {
    Row({ space: 5 }) {
      Action({ text: '取消', tap: () => this.close() })
      Text('已选 ' + this.keys.length + ' 首').fontFamily(this.uiFont).fontSize(14)
        .fontColor($r('app.color.ink')).maxLines(1).layoutWeight(1)
      Action({ text: this.tracks.length === this.keys.length ? '取消全选' : '全选',
        tap: () => {
          this.keys = this.tracks.length === this.keys.length ? [] : this.tracks.map((row: Track) => row.key)
        } })
      Button('更多').fontFamily(this.uiFont).fontSize(14).height(40)
        .fontColor($r('app.color.primary')).backgroundColor(Color.Transparent)
        .enabled(this.keys.length > 0)
        .bindMenu([
          { value: '播放选中歌曲', action: () => this.perform('play') },
          { value: '加入队尾', action: () => this.perform('append') },
          { value: '加入歌单', action: () => this.perform('add') }
        ])
    }.width('100%').padding({ left: 12, right: 12 })
  }
}
