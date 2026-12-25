import { request } from '../common/Core'
import { atomicWrite, readOptional } from '../common/Files'
import { Track } from './Tracks'

class State {
  current: string = ''
  order: string[] = []
  position: number = 0
  mode: string = 'order'
}

export class Queue {
  private path: string = ''
  state: State = new State()

  open(root: string, tracks: Track[]): void {
    this.path = root + '/queue.json'
    try {
      const raw = readOptional(this.path, 16 * 1024 * 1024)
      this.state = raw === '' ? new State() : JSON.parse(raw) as State
      if (!Array.isArray(this.state.order) || !Number.isFinite(this.state.position) || this.state.position < 0) {
        throw new Error('播放状态不可用')
      }
    } catch (e) {
      this.state = new State()
      AppStorage.setOrCreate('musicIssue', '无法恢复播放队列，请重新选择歌曲')
    }
    const keys = new Set<string>(tracks.map((track: Track) => track.key))
    this.state.order = this.state.order.filter((key: string) => keys.has(key))
    if (!this.state.order.includes(this.state.current)) {
      this.state.current = this.state.order[0] ?? ''
      this.state.position = 0
    }
    request('mode', this.state.mode)
    request('queue', this.state.order.join('\n'), this.state.current)
  }

  persist(): void {
    if (this.path) {
      atomicWrite(this.path, JSON.stringify(this.state))
    }
  }

  start(tracks: Track[], active: Track): boolean {
    const order = tracks.map((it: Track) => it.key)
    if (request('queue', order.join('\n'), active.key) !== '1') {
      return false
    }
    this.state.order = order
    this.state.current = active.key
    this.state.position = 0
    return true
  }

  select(key: string): boolean {
    if (request('select', key) !== '1') {
      return false
    }
    this.state.current = key
    this.state.position = 0
    return true
  }

  enqueue(row: Track, next: boolean): void {
    this.state.order = request(next ? 'later' : 'append', row.key).split('\n')
    if (!this.state.current) {
      this.state.current = row.key
    }
    this.persist()
  }

  append(rows: Track[]): void {
    if (rows.length === 0) {
      return
    }
    const keys = rows.map((row: Track) => row.key)
    this.state.order = request('append', keys.join('\n')).split('\n')
    if (!this.state.current) {
      this.state.current = this.state.order[0]
      this.state.position = 0
    }
    this.persist()
  }

  remove(row: Track): void {
    const next = request('drop', row.key)
    this.state.order = this.state.order.filter((key: string) => key !== row.key)
    if (this.state.current === row.key) {
      this.state.current = next
      this.state.position = 0
    }
  }

  advance(forward: boolean, ended: boolean): boolean {
    const key = request('next', ended ? 'ended' : '', '', forward ? 1 : 0)
    if (!key) {
      return false
    }
    this.state.current = key
    this.state.position = 0
    return true
  }

  mode(value: string): void {
    if (request('mode', value) === '1') {
      this.state.mode = value
      this.persist()
    }
  }
}
