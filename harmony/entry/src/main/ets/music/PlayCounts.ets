import { Track } from './Tracks'

type Totals = Record<string, number>

export class PlayCounts {
  totals: Totals = {}
  days: Record<string, Totals> = {}
}

export class RankedSong {
  track: Track
  plays: number

  constructor(track: Track, plays: number) {
    this.track = track
    this.plays = plays
  }
}

export class ListeningSummary {
  total: number = 0
  songs: number = 0
  artists: number = 0
  albums: number = 0
  top: RankedSong[] = []
}

// Convert local calendar components to an ordinal without assuming 24-hour local days.
function localDay(date: Date): number {
  return Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / 86400000
}

function updated(values: Totals, id: string, remove: boolean): Totals {
  const next: Totals = {}
  for (const key of Object.keys(values)) {
    if (key !== id) {
      next[key] = values[key]
    }
  }
  if (!remove) {
    next[id] = (values[id] ?? 0) + 1
  }
  return next
}

// Share unchanged days until the atomic write succeeds. Lifetime totals outlive the daily window.
export function changeCounts(counts: PlayCounts, id: string, started?: Date): PlayCounts {
  const next = new PlayCounts()
  next.totals = updated(counts.totals, id, !started)
  const today = started ? localDay(started) : 0
  for (const key of Object.keys(counts.days)) {
    const values = counts.days[key]
    if (!started && values[id] !== undefined) {
      const kept = updated(values, id, true)
      if (Object.keys(kept).length > 0) {
        next.days[key] = kept
      }
    } else if (!started || Number(key) >= today - 365) {
      next.days[key] = values
    }
  }
  if (started) {
    const key = today.toString()
    const empty: Totals = {}
    next.days[key] = updated(counts.days[key] ?? empty, id, false)
  }
  return next
}

function periodCounts(counts: PlayCounts, period: number, date: Date): Totals {
  if (period === 3) {
    return counts.totals
  }
  const end = localDay(date)
  const start = period === 2 ? Date.UTC(date.getFullYear(), 0, 1) / 86400000 : end - (period === 0 ? 6 : 29)
  const result: Totals = {}
  for (let day = start; day <= end; day++) {
    const values = counts.days[day.toString()]
    if (values) {
      for (const id of Object.keys(values)) {
        result[id] = (result[id] ?? 0) + values[id]
      }
    }
  }
  return result
}

function precedes(track: Track, plays: number, row: RankedSong): boolean {
  if (plays !== row.plays) {
    return plays > row.plays
  }
  const title = track.title.toLowerCase()
  const other = row.track.title.toLowerCase()
  return title === other ? track.key < row.track.key : title < other
}

export function summary(counts: PlayCounts, period: number, lookup: (id: string) => Track | undefined): ListeningSummary {
  const values = periodCounts(counts, period, new Date())
  const result = new ListeningSummary()
  const artists = new Set<string>()
  const albums = new Set<string>()
  for (const id of Object.keys(values)) {
    const track = lookup(id)
    const plays = values[id]
    if (!track || plays <= 0) {
      continue
    }
    result.total += plays
    result.songs++
    artists.add(track.artist)
    albums.add(track.album)
    let index = 0
    while (index < result.top.length && !precedes(track, plays, result.top[index])) {
      index++
    }
    if (index < 10) {
      result.top.splice(index, 0, new RankedSong(track, plays))
      if (result.top.length > 10) {
        result.top.pop()
      }
    }
  }
  result.artists = artists.size
  result.albums = albums.size
  return result
}
