import { common } from '@kit.AbilityKit'
import { AudioOutput } from './AudioOutput'
import { MediaKeys } from './MediaKeys'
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
      this.publish()
    }
  }

  update(tracks: Track[]): void {
    this.tracks.clear()
    tracks.forEach((row: Track) => this.tracks.set(row.key, row))
  }

  current(): Track | undefined {
    return this.tracks.get(this.queue.state.current)
  }

  order(): Track[] {
    const rows: Track[] = []
    for (const key of this.queue.state.order) {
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

  later(track: Track): void {
    this.queue.later(track)
    this.publish()
  }

  drop(row: Track): void {
    const current = this.current()?.key === row.key
    this.queue.remove(row)
    this.tracks.delete(row.key)
    if (current) {
      if (this.playing && this.current()) {
        this.select()
      } else {
        this.output.release()
        this.state(false)
      }
    }
    this.publish()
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
    await this.output.open(source(ctx.filesDir, item), this.queue.state.position, {
      state: (playing: boolean) => this.state(playing),
      prepared: (duration: number) => {
        if (duration > 0 && token === this.selection) {
          item.duration = duration
          AppStorage.setOrCreate('duration', duration)
          this.keys.describe(item).catch(() => {})
        }
      },
      tick: (value: number) => {
        this.queue.state.position = value
        if (this.observing && this.foreground) {
          AppStorage.setOrCreate('elapsed', value)
        }
      },
      finished: () => this.advance(true, true),
      failed: () => {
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
    } else {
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
