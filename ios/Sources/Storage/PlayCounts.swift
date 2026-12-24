import Foundation

/// One selection may enter the playing state many times after buffering or pausing.
struct PlayVisit {
    private var counted = false

    mutating func started(playing: Bool) -> Bool {
        guard playing, !counted else { return false }
        counted = true
        return true
    }
}

enum ListeningPeriod: String, CaseIterable, Sendable {
    case week = "近7天", month = "近30天", year = "今年", all = "全部"
}

struct RankedSong: Identifiable, Sendable {
    let id: String
    let track: Track
    let plays: Int
}

struct ListeningSummary: Sendable {
    var total = 0
    var songs = 0
    var artists = 0
    var albums = 0
    var top: [RankedSong] = []
}

/// UTC ordinal of the local civil date. Use the offset at each instant, including DST.
struct LocalDay: Sendable {
    let number: Int
    let yearStart: Int

    init(_ date: Date = Date(), zone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        func day(_ value: Date) -> Int {
            Int(floor((value.timeIntervalSince1970 + Double(zone.secondsFromGMT(for: value))) / 86400))
        }
        number = day(date)
        yearStart = day(calendar.dateInterval(of: .year, for: date)?.start ?? date)
    }
}

struct PlayCounts: Codable, Sendable {
    private(set) var totals: [String: Int] = [:]
    private(set) var days: [String: [String: Int]] = [:]

    mutating func record(_ id: String, day: Int) {
        let key = String(day)
        if days[key] == nil {
            for old in days.keys where (Int(old) ?? day) < day - 365 { days[old] = nil }
        }
        totals[id, default: 0] += 1
        days[key, default: [:]][id, default: 0] += 1
    }

    mutating func remove(_ id: String) {
        totals[id] = nil
        for key in Array(days.keys) where days[key]?[id] != nil {
            days[key]?[id] = nil
            if days[key]?.isEmpty == true { days[key] = nil }
        }
    }

    private func counts(_ period: ListeningPeriod, today: LocalDay) -> [String: Int] {
        let start: Int
        switch period {
        case .week: start = today.number - 6
        case .month: start = today.number - 29
        case .year: start = today.yearStart
        case .all: return totals
        }
        var values: [String: Int] = [:]
        for day in start...today.number {
            guard let rows = days[String(day)] else { continue }
            for (id, plays) in rows { values[id, default: 0] += plays }
        }
        return values
    }

    func summary(_ period: ListeningPeriod, tracks: [Track], today: LocalDay = LocalDay()) -> ListeningSummary {
        let values = counts(period, today: today)
        var artists = Set<String>()
        var albums = Set<String>()
        var result = ListeningSummary()
        for track in tracks {
            guard let id = track.syncId, let plays = values[id], plays > 0 else { continue }
            result.total += plays
            result.songs += 1
            artists.insert(track.artist)
            albums.insert(track.album)
            let index = result.top.firstIndex { row in
                if plays != row.plays { return plays > row.plays }
                let order = track.title.caseInsensitiveCompare(row.track.title)
                return order == .orderedSame ? id < row.id : order == .orderedAscending
            } ?? result.top.count
            if index < 10 {
                result.top.insert(RankedSong(id: id, track: track, plays: plays), at: index)
                if result.top.count > 10 { result.top.removeLast() }
            }
        }
        result.artists = artists.count
        result.albums = albums.count
        return result
    }
}
