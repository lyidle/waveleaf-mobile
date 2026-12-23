import { fileIo as fs } from '@kit.CoreFileKit'
import { media } from '@kit.MediaKit'
import { audio } from '@kit.AudioKit'

export interface OutputEvents {
  state: (playing: boolean) => void
  prepared: (duration: number) => void
  tick: (position: number) => void
  finished: () => void
  failed: () => void
}

export class AudioOutput {
  private engine?: media.AVPlayer
  private handle?: fs.File
  private generation: number = 0
  private desired: boolean = false
  private failed?: () => void

  async open(path: string, position: number, events: OutputEvents): Promise<void> {
    const key = ++this.generation
    await this.closeCurrent()
    if (key !== this.generation) {
      return
    }
    this.desired = true
    try {
      const handle = await fs.open(path, fs.OpenMode.READ_ONLY)
      if (key !== this.generation) {
        await fs.close(handle)
        return
      }
      this.handle = handle
      const av = await media.createAVPlayer()
      if (key !== this.generation) {
        await av.release()
        return
      }
      this.engine = av
      const failed = (): void => {
        if (key === this.generation) {
          this.release()
          events.failed()
        }
      }
      this.failed = failed
      av.on('error', failed)
      av.on('stateChange', (status: string) => {
        if (key !== this.generation) {
          return
        }
        if (status === 'initialized') {
          av.prepare().catch(failed)
        } else if (status === 'prepared') {
          events.prepared(av.duration)
          if (position > 0) {
            av.seek(position)
          }
          if (this.desired) {
            av.play().catch(failed)
          }
        } else if (status === 'playing' || status === 'paused') {
          events.state(status === 'playing')
        } else if (status === 'completed') {
          events.finished()
        }
      })
      av.on('timeUpdate', (time: number) => {
        if (key === this.generation) {
          events.tick(time)
        }
      })
      av.on('audioInterrupt', (e: audio.InterruptEvent) => {
        if (key !== this.generation) {
          return
        }
        if (e.hintType === audio.InterruptHint.INTERRUPT_HINT_PAUSE ||
          e.hintType === audio.InterruptHint.INTERRUPT_HINT_STOP) {
          this.pause()
        }
      })
      av.on('audioOutputDeviceChangeWithInfo', (e: audio.AudioStreamDeviceChangeInfo) => {
        if (key === this.generation && e.changeReason === audio.AudioStreamDeviceChangeReason.REASON_OLD_DEVICE_UNAVAILABLE) {
          this.pause()
        }
      })
      av.fdSrc = { fd: handle.fd }
    } catch (e) {
      if (key === this.generation) {
        await this.release()
        events.failed()
      }
    }
  }

  play(): boolean {
    if (this.engine?.state === 'paused' || this.engine?.state === 'prepared') {
      this.desired = true
      const failed = this.failed
      this.engine.play().catch(() => failed?.())
      return true
    }
    return false
  }

  pause(): void {
    this.desired = false
    if (this.engine?.state === 'playing') {
      const failed = this.failed
      this.engine.pause().catch(() => failed?.())
    }
  }

  seek(time: number): void {
    const player = this.engine
    if (player && (player.state === 'playing' || player.state === 'paused' || player.state === 'prepared')) {
      player.seek(time)
    }
  }

  private async closeCurrent(): Promise<void> {
    const engine = this.engine
    const file = this.handle
    this.failed = undefined
    this.engine = undefined
    this.handle = undefined
    try {
      await engine?.release()
    } catch (e) {
      // The native side may have released a failed player already.
    } finally {
      if (file) {
        await fs.close(file).catch(() => {})
      }
    }
  }

  async release(): Promise<void> {
    this.generation++
    this.desired = false
    await this.closeCurrent()
  }
}
