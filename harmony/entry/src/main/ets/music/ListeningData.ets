import { util } from '@kit.ArkTS'
import { atomicWrite, read } from '../common/Files'
import { commitLibrary } from '../common/LibraryVersion'
import { fileIo as fs } from '@kit.CoreFileKit'
import { changeCounts, PlayCounts } from './PlayCounts'

function newID(): string {
  return util.generateRandomUUID(true).toLowerCase()
}

export class Playlist {
  id: string = newID()
  name: string = ''
  trackIds: string[] = []
  modifiedAt: number = Date.now()
}

class RecentPlay {
  id: string = newID()
  trackId: string = ''
  modifiedAt: number = Date.now()
}

class Deletion {
  id: string = newID()
  kind: string
  targetId: string
  playlistId?: string
  modifiedAt: number = Date.now()

  constructor(kind: string, target: string, playlist?: string) {
    this.kind = kind
    this.targetId = target
    this.playlistId = playlist
  }
}

// Keep the device's audio references and permissions out of this document.
class ListeningData {
  playlists: Playlist[] = []
  recent: RecentPlay[] = []
  deletions: Deletion[] = []
  counts: PlayCounts = new PlayCounts()
}

function locate(data: ListeningData, id: string): Playlist {
  const item = data.playlists.find((list: Playlist) => list.id === id)
  if (!item) {
    throw new Error('歌单已变更')
  }
  item.modifiedAt = Date.now()
  return item
}

function removeMember(data: ListeningData, item: Playlist, track: string): void {
  const index = item.trackIds.indexOf(track)
  if (index >= 0) {
    item.trackIds.splice(index, 1)
    item.modifiedAt = Date.now()
    data.deletions.push(new Deletion('member', track, item.id))
  }
}

const LISTENING_LIMIT: number = 16 * 1024 * 1024

function loadListening(path: string): ListeningData {
  const data = fs.accessSync(path) ? JSON.parse(read(path, LISTENING_LIMIT)) as ListeningData : new ListeningData()
  if (!Array.isArray(data.playlists) || !Array.isArray(data.recent) || !Array.isArray(data.deletions) ||
    !data.playlists.every((item: Playlist) => typeof item.name === 'string' && Array.isArray(item.trackIds))) {
    throw new Error('歌单文件不可用')
  }
  return data
}

export function loadPlaylists(root: string): Playlist[] {
  return loadListening(root + '/listening.json').playlists
}

class ListeningStore {
  private path: string = ''
  private version: number = 0
  data: ListeningData = new ListeningData()

  open(root: string): void {
    this.path = ''
    this.data = new ListeningData()
    const path = root + '/listening.json'
    const data = loadListening(path)
    if (data.counts === undefined) {
      data.counts = new PlayCounts()
    }
    if (!data.counts.totals || !data.counts.days) {
      throw new Error('收听统计不可用')
    }
    this.data = data
    this.path = path
  }

  private commit(edit: (draft: ListeningData) => void, playback: boolean = false): boolean {
    try {
      if (!this.path) {
        throw new Error('无法读取记录')
      }
      const draft = new ListeningData()
      draft.counts = this.data.counts
      draft.deletions = this.data.deletions.slice()
      draft.playlists = playback ? this.data.playlists : JSON.parse(JSON.stringify(this.data.playlists)) as Playlist[]
      draft.recent = JSON.parse(JSON.stringify(this.data.recent)) as RecentPlay[]
      edit(draft)
      const body = JSON.stringify(draft)
      if (new util.TextEncoder().encodeInto(body).byteLength > LISTENING_LIMIT) {
        throw new Error('记录过大')
      }
      if (playback) {
        atomicWrite(this.path, body)
      } else {
        commitLibrary(this.path, body)
      }
      this.data = draft
      AppStorage.setOrCreate('listeningVersion', ++this.version)
      return true
    } catch (e) {
      AppStorage.setOrCreate('musicIssue', '歌单或收听记录保存失败，原记录已保留')
      return false
    }
  }

  name(id: string, value: string, tracks: string[]): boolean {
    const title = value.trim()
    const base = title.split('.')[0].trimEnd().toUpperCase()
    if (!title || title.length > 64 || title.endsWith('.') || /[\\\/:*?"<>|\x00-\x1f\x7f-\x9f]/.test(title) ||
      /^(CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[1-9¹²³]|LPT[1-9¹²³])$/.test(base)) {
      AppStorage.setOrCreate('musicIssue', '请用 1 到 64 个字符命名，避开保留名和文件名特殊字符')
      return false
    }
    if (this.data.playlists.some((list: Playlist) => list.id !== id && list.name.toLowerCase() === title.toLowerCase())) {
      AppStorage.setOrCreate('musicIssue', '已有同名歌单')
      return false
    }
    return this.commit((data: ListeningData) => {
      if (id) {
        locate(data, id).name = title
      } else {
        const list = new Playlist()
        list.name = title
        list.trackIds = Array.from(new Set<string>(tracks))
        data.playlists.push(list)
      }
    })
  }

  deleteList(id: string): boolean {
    return this.commit((data: ListeningData) => {
      locate(data, id)
      data.playlists = data.playlists.filter((list: Playlist) => list.id !== id)
      data.deletions.push(new Deletion('playlist', id))
    })
  }

  add(id: string, keys: string[]): boolean {
    return this.commit((data: ListeningData) => {
      const item = locate(data, id)
      item.trackIds = Array.from(new Set<string>(item.trackIds.concat(keys)))
    })
  }

  remove(id: string, key: string): void {
    this.commit((data: ListeningData) => removeMember(data, locate(data, id), key))
  }

  move(id: string, key: string, offset: number): void {
    this.commit((data: ListeningData) => {
      const ids = locate(data, id).trackIds
      const index = ids.indexOf(key)
      if (index >= 0 && index + offset >= 0 && index + offset < ids.length) {
        ids.splice(index, 1)
        ids.splice(index + offset, 0, key)
      }
    })
  }

  forgetTrack(key: string): void {
    this.commit((data: ListeningData) => {
      data.counts = changeCounts(data.counts, key)
      for (const list of data.playlists) {
        removeMember(data, list, key)
      }
      data.recent = data.recent.filter((play: RecentPlay) => play.trackId !== key)
      data.deletions.push(new Deletion('track', key))
    })
  }

  played(key: string): void {
    const started = new Date()
    this.commit((data: ListeningData) => {
      data.counts = changeCounts(data.counts, key, started)
      const play = data.recent.find((item: RecentPlay) => item.trackId === key) ?? new RecentPlay()
      play.trackId = key
      play.modifiedAt = started.getTime()
      data.recent = data.recent.filter((item: RecentPlay) => item.trackId !== key)
      data.recent.unshift(play)
      if (data.recent.length > 100) {
        data.recent.length = 100
      }
    }, true)
  }

  recentKeys(): string[] {
    return this.data.recent.map((item: RecentPlay) => item.trackId)
  }
}

export const listening = new ListeningStore()
