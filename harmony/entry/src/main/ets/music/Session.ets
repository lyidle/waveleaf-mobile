import { common } from '@kit.AbilityKit'
import { AudioOutput } from './AudioOutput'
import { MediaKeys } from './MediaKeys'
import { listening } from './ListeningData'
import { Queue } from './Queue'
import { Track, source } from './Tracks'

class Session {
  readonly queue = new Queue()
  private keys = new MediaKeys()
  private output = new AudioOutput()
  private tracks = new Map<string, Track>()
  private context?: common.UIAbilityContext
  private bound: boolean = false
  private playing: boolean = false
  observing: boolean = false
  foreground: boolean = true
  private selection: number = 0

  open(ctx: common.UIAbilityContext, tracks: Track[]): void {
    this.update(tracks)
    if (!this.context) {
      this.context = ctx
      this.queue.open(ctx.filesDir, tracks)
      try {
        listening.open(ctx.filesDir)
      } catch (e) {
        AppStorage.setOrCreate('musicIssue', '无法读取歌单和收听记录，原记录已保留')
      }
      this.publish()
    }
  }

  update(tracks: Track[]): void {
    const active = this.current()
    this.tracks.clear()
    tracks.forEach((row: Track) => this.tracks.set(row.key, row))
    const current = this.current()
    if (active && current && active.duration > 0) {
      current.duration = active.duration
    }
  }

  current(): Track | undefined {
    return this.tracks.get(this.queue.state.current)
  }

  lookup(id: string): Track | undefined {
    return this.tracks.get(id)
  }

  order(): Track[] {
    return this.resolve(this.queue.state.order)
  }

  resolve(ids: string[]): Track[] {
    const rows: Track[] = []
    for (const key of ids) {
      const row = this.tracks.get(key)
      if (row) {
        rows.push(row)
      }
    }
    return rows
  }

  private publish(): void {
    AppStorage.setOrCreate('currentKey', this.queue.state.current)
    AppStorage.setOrCreate('elapsed', this.queue.state.position)
    AppStorage.setOrCreate('duration', this.current()?.duration ?? 0)
    AppStorage.setOrCreate('playing', this.playing)
  }

  start(list: Track[], active: Track): void {
    if (this.queue.start(list, active)) {
      this.select()
    }
  }

  playQueued(track: Track): void {
    if (this.queue.select(track.key)) {
      this.select()
    }
  }

  enqueue(track: Track, next: boolean): void {
    this.queue.enqueue(track, next)
    this.publish()
  }

  append(rows: Track[]): void {
    this.queue.append(rows)
    this.publish()
  }

  removeFromQueue(row: Track): void {
    const current = this.current()?.key === row.key
    if (current) {
      this.selection++
    }
    this.queue.remove(row)
    if (current) {
      if (this.playing && this.current()) {
        this.select()
      } else {
        this.output.release()
        const next = this.current()
        if (next) {
          this.keys.describe(next).catch(() => {})
        }
        this.state(false)
        return
      }
    }
    this.savePosition()
    this.publish()
  }

  drop(row: Track): void {
    this.removeFromQueue(row)
    this.tracks.delete(row.key)
  }

  private command(op: string, time: number): void {
    if (op === 'seek') {
      this.seek(time)
    } else if (op === 'pause') {
      this.output.pause()
    } else if (op === 'play') {
      if (!this.playing) {
        this.toggle()
      }
    } else {
      this.advance(op === 'next')
    }
  }

  private async select(): Promise<void> {
    const token = ++this.selection
    const item = this.current()
    const ctx = this.context
    if (!ctx || !item) {
      return
    }
    this.playing = false
    this.publish()
    if (!this.bound) {
      this.bound = true
      try {
        await this.keys.start(ctx, (op: string, time: number) => this.command(op, time))
      } catch (e) {
        this.bound = false
        AppStorage.setOrCreate('musicIssue', '系统媒体控制不可用')
      }
    }
    if (token !== this.selection || item.key !== this.current()?.key) {
      return
    }
    this.keys.describe(item).catch(() => {})
    let reported = false
    await this.output.open(source(ctx.filesDir, item), this.queue.state.position, {
      state: (playing: boolean) => {
        if (token === this.selection) {
          this.state(playing)
          if (playing && !reported) {
            reported = true
            listening.played(item.key)
          }
        }
      },
      prepared: (duration: number) => {
        if (duration > 0 && token === this.selection) {
          item.duration = duration
          AppStorage.setOrCreate('duration', duration)
          this.keys.describe(item).catch(() => {})
        }
      },
      tick: (value: number) => {
        if (token !== this.selection) {
          return
        }
        this.queue.state.position = value
        if (this.observing && this.foreground) {
          AppStorage.setOrCreate('elapsed', value)
        }
      },
      finished: () => {
        if (token === this.selection) {
          this.advance(true, true)
        }
      },
      failed: () => {
        if (token !== this.selection) {
          return
        }
        this.state(false)
        AppStorage.setOrCreate('musicIssue', '无法播放，请重新选择原文件以恢复访问')
      }
    })
  }

  private state(playing: boolean): void {
    this.playing = playing
    this.publish()
    this.keys.state(playing, this.queue.state.position)
    this.savePosition()
  }

  toggle(): void {
    if (this.playing) {
      this.output.pause()
    } else if (!this.output.play()) {
      this.select()
    }
  }

  advance(forward: boolean, ended: boolean = false): void {
    if (this.queue.advance(forward, ended)) {
      this.select()
    } else if (ended) {
      this.queue.state.position = 0
      this.state(false)
    }
  }

  seek(time: number): void {
    const value = Math.min(Math.max(0, Math.floor(time)), this.current()?.duration ?? 0)
    this.queue.state.position = value
    this.output.seek(value)
    this.publish()
    this.keys.state(this.playing, value)
    this.savePosition()
  }

  savePosition(): void {
    try {
      this.queue.persist()
    } catch (e) {
      AppStorage.setOrCreate('musicIssue', '播放进度未保存')
    }
  }

  async release(): Promise<void> {
    this.savePosition()
    this.selection++
    this.context = undefined
    this.bound = false
    this.playing = false
    await this.output.release()
    await this.keys.release()
  }
}

export const session = new Session()
