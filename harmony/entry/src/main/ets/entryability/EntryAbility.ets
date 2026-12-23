import { UIAbility } from '@kit.AbilityKit'
import { window } from '@kit.ArkUI'
import { restoreAppearance } from '../common/Preferences'
import { session } from '../music/Session'

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(stage: window.WindowStage): void {
    restoreAppearance(this.context)
    stage.loadContent('pages/Index')
  }

  onForeground(): void {
    session.foreground = true
  }

  onBackground(): void {
    session.foreground = false
    session.savePosition()
  }

  onDestroy(): void {
    session.release()
  }
}
