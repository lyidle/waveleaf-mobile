import { media } from '@kit.MediaKit'
import { image } from '@kit.ImageKit'
import { fileIo as fs } from '@kit.CoreFileKit'
import { common } from '@kit.AbilityKit'
import { source, Track } from './Tracks'

// The metadata extractor initially decodes at the original resolution. Limit
// concurrent artwork requests and skip cards that have already scrolled away.
class Decoders {
  private active: number = 0
  private waiting: Array<() => void> = []

  async acquire(): Promise<void> {
    if (this.active < 2) {
      this.active++
      return
    }
    await new Promise<void>((resolve: () => void) => this.waiting.push(resolve))
  }

  release(): void {
    const next = this.waiting.shift()
    if (next) {
      next()
    } else {
      this.active--
    }
  }
}

const decoders = new Decoders()

async function cover(path: string, edge: number): Promise<image.PixelMap> {
  const file = await fs.open(path, fs.OpenMode.READ_ONLY)
  try {
    if (canIUse('SystemCapability.Multimedia.Media.AVMetadataExtractor')) {
      const extractor = await media.createAVMetadataExtractor()
      try {
        extractor.fdSrc = { fd: file.fd }
        const map = await extractor.fetchAlbumCover()
        try {
          const info = await map.getImageInfo()
          const scale = Math.min(1, edge / Math.max(info.size.width, info.size.height))
          if (scale < 1) {
            await map.scale(scale, scale)
          }
          return map
        } catch (e) {
          await map.release()
          throw new Error('未能缩小封面')
        }
      } finally {
        await extractor.release()
      }
    }
    throw new Error('系统未提供封面提取功能')
  } finally {
    await fs.close(file)
  }
}

@Component
export struct Artwork {
  @StorageProp('uiFont') uiFont: string = ''
  track: Track = new Track()
  edge: number = 512
  round: boolean = false
  label: string = ''
  @State value?: image.PixelMap = undefined
  private generation: number = 0

  aboutToAppear(): void {
    this.load(++this.generation)
  }

  private async load(revision: number): Promise<void> {
    await decoders.acquire()
    try {
      if (revision !== this.generation) {
        return
      }
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext
      const map = await cover(source(ctx.filesDir, this.track), this.edge)
      if (revision === this.generation) {
        this.value = map
      } else {
        await map.release()
      }
    } catch (e) {
      // The title remains visible for files without embedded covers.
    } finally {
      decoders.release()
    }
  }

  aboutToDisappear(): void {
    this.generation++
    this.value?.release()
    this.value = undefined
  }

  build() {
    Stack() {
      if (this.value) {
        Image(this.value).objectFit(ImageFit.Cover).width('100%').height('100%')
          .transition(TransitionEffect.OPACITY.animation({ duration: 170 }))
      } else {
        Text((this.label || this.track.title).slice(0, 1)).fontFamily(this.uiFont).fontSize(32).fontColor($r('app.color.primary'))
      }
    }.width('100%').aspectRatio(1).backgroundColor($r('app.color.tint'))
      .borderRadius(this.round ? '50%' : 14).clip(true)
  }
}
