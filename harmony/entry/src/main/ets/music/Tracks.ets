import { fileIo as fs, picker } from '@kit.CoreFileKit'
import { media } from '@kit.MediaKit'
import { common } from '@kit.AbilityKit'
import { util } from '@kit.ArkTS'
import { readOptional } from '../common/Files'
import { commitLibrary } from '../common/LibraryVersion'

export class Track {
  key: string = ''
  uri: string = ''
  copy: boolean = false
  title: string = ''
  artist: string = ''
  album: string = ''
  duration: number = 0
  favorite: boolean = false
  modifiedAt: number = Date.now()
}

export function localPath(root: string, key: string, audio: boolean): string {
  if (!/^[0-9a-fA-F-]{36}$/.test(key)) {
    throw new Error('无法定位歌曲')
  }
  return root + '/' + key + (audio ? '.audio' : '.lrc')
}

export function source(root: string, row: Track): string {
  return row.copy ? localPath(root, row.key, true) : row.uri
}

export function load(root: string): Track[] {
  const raw = readOptional(root + '/tracks.json', 16 * 1024 * 1024)
  return raw ? JSON.parse(raw) as Track[] : []
}

export function store(root: string, values: Track[]): void {
  const raw = JSON.stringify(values)
  if (new util.TextEncoder().encodeInto(raw).byteLength > 16 * 1024 * 1024) {
    throw new Error('音乐库元数据过大')
  }
  commitLibrary(root + '/tracks.json', raw)
}

export function toggleFavorite(root: string, key: string): Track[] {
  const rows = load(root)
  const row = rows.find((item: Track) => item.key === key)
  if (!row) {
    throw new Error('歌曲已移除')
  }
  row.favorite = !row.favorite
  row.modifiedAt = Date.now()
  store(root, rows)
  return rows
}

async function extract(uri: string): Promise<Track> {
  const file = await fs.open(uri, fs.OpenMode.READ_ONLY)
  try {
    const row = new Track()
    row.uri = uri
    row.key = util.generateRandomUUID(true).toLowerCase()
    row.title = (file.name.replace(/\.[^.]+$/, '') || '未知歌曲').slice(0, 240)
    row.artist = '未知歌手'
    row.album = '未知专辑'
    if (canIUse('SystemCapability.Multimedia.Media.AVMetadataExtractor')) {
      const extractor = await media.createAVMetadataExtractor()
      try {
        extractor.fdSrc = { fd: file.fd }
        const tags = await extractor.fetchMetadata()
        if (tags.hasAudio === 'no' || !tags.duration || !(Number(tags.duration) > 0)) {
          throw new Error('不支持的音乐文件')
        }
        row.title = (tags.title || row.title).slice(0, 240)
        row.album = (tags.album || row.album).slice(0, 240)
        row.artist = (tags.artist || row.artist).slice(0, 240)
        row.duration = Number(tags.duration)
      } finally {
        await extractor.release()
      }
    }
    return row
  } finally {
    await fs.close(file)
  }
}

async function retain(root: string, track: Track): Promise<void> {
  const target = localPath(root, track.key, true)
  const from = await fs.open(track.uri, fs.OpenMode.READ_ONLY)
  try {
    const to = await fs.open(target, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC)
    try {
      await fs.copyFile(from.fd, to.fd)
      track.copy = true
    } finally {
      await fs.close(to)
    }
  } catch (e) {
    if (fs.accessSync(target)) {
      fs.unlinkSync(target)
    }
    throw new Error('无法保存离线副本')
  } finally {
    await fs.close(from)
  }
}

export async function importTracks(ctx: common.UIAbilityContext, offline: boolean): Promise<string> {
  const options = new picker.DocumentSelectOptions()
  options.maxSelectNumber = 100
  options.fileSuffixFilters = ['音频|.mp3,.m4a,.wav,.flac,.aac,.ogg,.opus']
  const chosen = await new picker.DocumentViewPicker(ctx).select(options)
  if (chosen.length === 0) {
    return ''
  }
  const rows = load(ctx.filesDir)
  const changed: Track[] = []
  const byUri = new Map<string, Track>()
  rows.forEach((row: Track) => byUri.set(row.uri, row))
  for (const uri of chosen) {
    try {
      const existing = byUri.get(uri)
      if (existing) {
        if (offline && !existing.copy) {
          await retain(ctx.filesDir, existing)
          changed.push(existing)
        }
        continue
      }
      const row = await extract(uri)
      if (offline) {
        await retain(ctx.filesDir, row)
      }
      changed.push(row)
      rows.push(row)
      byUri.set(uri, row)
    } catch (e) {
      continue
    }
  }
  try {
    if (changed.length > 0) {
      store(ctx.filesDir, rows)
    }
  } catch (e) {
    for (const item of changed) {
      if (item.copy) {
        fs.unlinkSync(localPath(ctx.filesDir, item.key, true))
      }
    }
    throw new Error('音乐库保存失败')
  }
  return '已添加或更新 ' + changed.length + ' 首，重复或不可用 ' + (chosen.length - changed.length) + ' 首'
}

export function removeTrack(root: string, row: Track): void {
  store(root, load(root).filter((it: Track) => it.key !== row.key))
  // The catalog write has committed. A failed unlink must not skip history or queue cleanup.
  for (const audio of row.copy ? [false, true] : [false]) {
    try {
      const owned = localPath(root, row.key, audio)
      if (fs.accessSync(owned)) {
        fs.unlinkSync(owned)
      }
    } catch (e) {
      AppStorage.setOrCreate('musicIssue', '歌曲已移除，未能清理部分应用内文件')
    }
  }
}
