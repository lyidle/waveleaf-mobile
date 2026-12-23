import { common, wantAgent } from '@kit.AbilityKit'
import { avSession } from '@kit.AVSessionKit'
import { backgroundTaskManager } from '@kit.BackgroundTasksKit'
import { Track } from './Tracks'

export class MediaKeys {
  private controls?: avSession.AVSession
  private running: boolean = false
  private tasks: Promise<void> = Promise.resolve()
  private context?: common.UIAbilityContext

  async start(context: common.UIAbilityContext, command: (op: string, ms: number) => void): Promise<void> {
    this.context = context
    const controls = await avSession.createAVSession(context, 'WaveLeaf', 'audio')
    this.controls = controls
    controls.on('play', () => command('play', 0))
    controls.on('pause', () => command('pause', 0))
    controls.on('stop', () => command('pause', 0))
    controls.on('playNext', () => command('next', 0))
    controls.on('playPrevious', () => command('previous', 0))
    controls.on('seek', (time: number) => command('seek', time))
    await controls.activate()
  }

  async describe(track: Track): Promise<void> {
    await this.controls?.setAVMetadata({ assetId: track.key, title: track.title, artist: track.artist,
      album: track.album, duration: track.duration })
  }

  state(playing: boolean, position: number): void {
    this.controls?.setAVPlaybackState({
      state: playing ? avSession.PlaybackState.PLAYBACK_STATE_PLAY : avSession.PlaybackState.PLAYBACK_STATE_PAUSE,
      speed: playing ? 1 : 0, position: { elapsedTime: position, updateTime: Date.now() }
    }).catch(() => {})
    this.tasks = this.tasks.then(() => this.background(playing)).catch(() => {
      AppStorage.setOrCreate('musicIssue', '系统未启用后台播放')
    })
  }

  private async background(playing: boolean): Promise<void> {
    const ctx = this.context
    if (!ctx || this.running === playing) {
      return
    }
    if (canIUse('SystemCapability.ResourceSchedule.BackgroundTaskManager.ContinuousTask')) {
      if (playing) {
        const agent = await wantAgent.getWantAgent({
          wants: [{ bundleName: ctx.abilityInfo.bundleName, abilityName: 'EntryAbility' }],
          operationType: wantAgent.OperationType.START_ABILITY,
          requestCode: 0,
          wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
        })
        await backgroundTaskManager.startBackgroundRunning(ctx, backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, agent)
      } else {
        await backgroundTaskManager.stopBackgroundRunning(ctx)
      }
      this.running = playing
    }
  }

  async release(): Promise<void> {
    await this.tasks
    await this.background(false)
    await this.controls?.destroy()
    this.controls = undefined
    this.context = undefined
  }
}
