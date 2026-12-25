import { fileIo as fs } from '@kit.CoreFileKit'
import { checkpoint, LibraryArchive, readEntry } from '../common/LibraryArchive'
import { checkId, libraryVersion, LibraryVersion, verifyVersion } from '../common/LibraryVersion'
import { load, localPath, Track } from './Tracks'
import { loadPlaylists, Playlist } from './ListeningData'
import { ExportNames } from './ExportNames'

interface Song {
  id: string
  title: string
  artist: string
  album: string
  durationMs: number
  favorite: boolean
  lyricsFile?: string
}

interface SongList {
  id: string
  name: string
  modifiedAt: number
  tracks: string[]
}

interface Manifest extends LibraryVersion {
  format: string
  version: number
  tracks: Song[]
  playlists: SongList[]
}

@Concurrent
export async function exportLibrary(root: string, target: string): Promise<number> {
  const version = libraryVersion(root)
  const tracks = load(root).sort((a: Track, b: Track) => a.key.localeCompare(b.key))
  const lists = loadPlaylists(root).sort((a: Playlist, b: Playlist) =>
    b.modifiedAt - a.modifiedAt || a.id.localeCompare(b.id))
  const manifest: Manifest = { format: 'waveleaf.library', version: 1, libraryId: version.libraryId,
    revision: version.revision, tracks: [], playlists: [] }
  const seen = new Set<string>()
  const names = new ExportNames()
  const zip = new LibraryArchive(target)
  try {
    for (const row of tracks) {
      checkpoint()
      checkId(row.key, seen)
      if (!row.title.trim() || !row.artist.trim() || !row.album.trim() ||
        !Number.isSafeInteger(row.duration) || row.duration < 0 || typeof row.favorite !== 'boolean') {
        throw new Error('歌曲资料不完整')
      }
      const song: Song = { id: row.key, title: row.title, artist: row.artist, album: row.album,
        durationMs: row.duration, favorite: row.favorite }
      const path = localPath(root, row.key, false)
      if (fs.accessSync(path)) {
        const lyrics = readEntry(path, 512 * 1024)
        if (lyrics.byteLength > 0) {
          const file = '歌词/' + names.take(row.title + ' - ' + row.artist)
          await zip.add(file, lyrics)
          song.lyricsFile = file
        }
      }
      manifest.tracks.push(song)
    }
    const tracksById = new Set<string>(seen)
    for (const list of lists) {
      checkpoint()
      checkId(list.id, seen)
      if (!list.name.trim() || !Number.isSafeInteger(list.modifiedAt) || list.modifiedAt < 0) {
        throw new Error('歌单资料不完整')
      }
      // A previous removal may have committed in tracks.json before playlist cleanup.
      const members = list.trackIds.filter((key: string) => tracksById.has(key))
      manifest.playlists.push({ id: list.id, name: list.name, modifiedAt: list.modifiedAt,
        tracks: Array.from(new Set<string>(members)) })
    }
    await zip.finish(JSON.stringify(manifest))
    verifyVersion(root, version)
    return manifest.tracks.length
  } finally {
    zip.close()
  }
}
