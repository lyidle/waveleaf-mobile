import { i18n } from '@kit.LocalizationKit'
import { Track } from './Tracks'

export class SongJump {
  label: string
  index: number

  constructor(label: string, index: number) {
    this.label = label
    this.index = index
  }
}

export class SongIndex {
  private index?: i18n.IndexUtil
  private initials = new Map<string, string>()
  private labels: string[] = ['0–9'].concat('ABCDEFGHIJKLMNOPQRSTUVWXYZ#'.split(''))
  jumps: SongJump[] = []

  private initial(title: string): string {
    const first = title.trim().charAt(0)
    if (!first || /^[\uD800-\uDFFF]$/.test(first)) {
      return '#'
    }
    if (/^[0-9０-９]$/.test(first)) {
      return '0–9'
    }
    if (/^[a-zA-Z]$/.test(first)) {
      return first.toUpperCase()
    }
    const known = this.initials.get(first)
    if (known) {
      return known
    }
    const alphabet = this.index ?? i18n.getInstance('zh-CN')
    this.index = alphabet
    const letter = alphabet.getIndex(first).toUpperCase()
    const label = /^[A-Z]$/.test(letter) ? letter : '#'
    if (this.initials.size < 4096) {
      this.initials.set(first, label)
    }
    return label
  }

  group(tracks: Track[]): Track[] {
    this.jumps = []
    if (tracks.length < 24) {
      return tracks
    }
    const buckets = new Map<string, Track[]>()
    for (const row of tracks) {
      const key = this.initial(row.title)
      const bucket = buckets.get(key)
      if (bucket) {
        bucket.push(row)
      } else {
        buckets.set(key, [row])
      }
    }
    if (buckets.size < 2) {
      return tracks
    }
    const rows: Track[] = []
    for (const label of this.labels) {
      const group = buckets.get(label)
      if (group) {
        this.jumps.push(new SongJump(label, rows.length))
        for (const row of group) {
          rows.push(row)
        }
      }
    }
    return rows
  }
}
