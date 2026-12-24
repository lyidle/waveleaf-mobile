import Foundation

@main
struct StorageCheck {
    static func main() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let files = MusicFiles(root: folder)
        let id = String(repeating: "f", count: 64)
        let track = Track(id: id, bookmark: Data([7, 2, 3]), title: "海风", artist: "林",
                          album: "黄昏", duration: 125_000, favorite: true)
        let empty = try await files.load()
        precondition(empty.0.isEmpty && empty.1.order.isEmpty)
        try await files.write([track])
        try await files.persist(QueueSnapshot(order: [id], current: id, mode: "one", position: 6830))
        let restarted = MusicFiles(root: folder)
        let (library, state) = try await restarted.load()
        precondition(library.first?.bookmark == track.bookmark && library.first?.favorite == true)
        precondition(state.current == id && state.order == [id] && state.mode == "one" && state.position == 6830)
        try await checkListening(restarted, root: folder, track: track)
        try checkStatistics(track)
        let input = folder.appendingPathComponent("导入.lrc")
        let text = "\u{FEFF}[00:01.5]风起\r\n[00:09.00]日落 🌄\r\n"
        try LocalFiles.write(Data(text.utf8), to: input)
        _ = try await files.attach(input, to: id)
        let restored = await restarted.lyrics(id)
        precondition(restored.utf8.elementsEqual(text.utf8))
        let invalid = try? await files.attach(input, to: "../other")
        precondition(invalid == nil)
        for data in [Data([255]), Data([0]), Data(repeating: 32, count: 512 * 1024 + 1)] {
            try LocalFiles.write(data, to: input)
            let failed = try? await files.attach(input, to: id)
            let previous = await files.lyrics(id)
            precondition(failed == nil && previous == text)
        }
        await files.detach(id)
        let cleared = await files.lyrics(id)
        precondition(cleared.isEmpty && FileManager.default.fileExists(atPath: input.path))
        try LocalFiles.write(Data([1]), to: folder.appendingPathComponent("queue.plist"))
        let after = try await files.load()
        precondition(after.0.first?.id == id && after.1.order.isEmpty)
        print("Swift music library, playlists, history, queue and lyric checks passed")
    }

    static func checkListening(_ files: MusicFiles, root: URL, track: Track) async throws {
        let first = track.syncId!
        let second = newID()
        let data = try await files.update(.create("  晚风  ", [second, first, second]))
        let list = data.playlists[0]
        precondition(list.name == "晚风" && list.trackIds == [second, first])
        precondition(list.id == list.id.lowercased() && UUID(uuidString: list.id)!.uuid.6 >> 4 == 4)
        for name in ["晚风", "  ", "CON.txt", "LPT²", "a/b", "尾.", "a\\b", String(repeating: "曲", count: 65)] {
            let rejected = try? await files.update(.create(name, []))
            precondition(rejected == nil)
        }
        _ = try await files.update(.rename(list.id, "归途"))
        _ = try await files.update(.reorder(list.id, [first, second]))
        _ = try await files.update(.remove(list.id, first))
        _ = try await files.update(.add(list.id, [second, first]))
        let played = try await files.update(.played(first))
        _ = try await files.update(.played(second))
        _ = try await files.update(.played(first))
        let restored = try await MusicFiles(root: root).listeningData()
        precondition(restored.playlists[0].trackIds == [second, first] && restored.playlists[0].name == "归途")
        precondition(restored.recent.map(\.trackId) == [first, second] && restored.recent[0].id == played.recent[0].id)
        precondition(restored.counts?.totals == [first: 2, second: 1])
        let raw = String(decoding: try JSONEncoder().encode(restored), as: UTF8.self)
        precondition(!raw.contains(track.id) && !raw.contains("bookmark"))
        let removed = try await files.update(.forgetTrack(first))
        precondition(removed.playlists[0].trackIds == [second] && removed.recent.count == 1)
        precondition(removed.counts?.totals == [second: 1])
        precondition(removed.counts?.days.values.allSatisfy { $0[first] == nil } == true)
        var deleted = try await files.update(.delete(list.id))
        precondition(deleted.playlists.isEmpty && deleted.deletions.last?.targetId == list.id)
        precondition(Set(deleted.deletions.map(\.id)).count == 4)
        for _ in 0..<110 { try deleted.apply(.played(newID())) }
        precondition(deleted.recent.count == 100)
        precondition(deleted.counts?.totals.count == 111)
        let library = try await files.load()
        precondition(library.0.first?.syncId == first)
        let path = root.appendingPathComponent("listening.json")
        try LocalFiles.write(Data([1]), to: path)
        let failed = try? await files.update(.create("无法写入", []))
        let intact = try Data(contentsOf: path)
        precondition(failed == nil && intact == Data([1]))
    }

    static func checkStatistics(_ first: Track) throws {
        var visit = PlayVisit()
        precondition(!visit.started(playing: false))
        precondition(visit.started(playing: true))
        precondition(!visit.started(playing: false) && !visit.started(playing: true))
        visit = PlayVisit()
        precondition(visit.started(playing: true))
        let zone = TimeZone(secondsFromGMT: 8 * 3600)!
        let midnight = Date(timeIntervalSince1970: 1_704_067_200 - 8 * 3600) // 2024-01-01, UTC+8
        let day = LocalDay(midnight, zone: zone)
        precondition(day.number == day.yearStart)
        let second = Track(id: "b", bookmark: Data(), title: "山", artist: first.artist, album: "春", duration: 1)
        let tracks = [first, second]
        let old = Data(#"{"playlists":[],"recent":[],"deletions":[]}"#.utf8)
        var data = try JSONDecoder().decode(ListeningData.self, from: old)
        precondition(data.counts == nil)
        for offset in [-366, -30, -29, -7, -6, 0, 0] {
            try data.apply(.played(first.syncId!, midnight.addingTimeInterval(Double(offset) * 86400), zone))
        }
        try data.apply(.played(second.syncId!, midnight.addingTimeInterval(-1), zone))
        let counts = data.counts!
        precondition(counts.days.count == 6 && counts.days[String(day.number)]?[first.syncId!] == 2)
        let week = counts.summary(.week, tracks: tracks, today: day)
        precondition(week.total == 4 && week.songs == 2 && week.artists == 1 && week.albums == 2)
        precondition(week.top.map(\.plays) == [3, 1] && week.top.first?.id == first.syncId)
        precondition(counts.summary(.month, tracks: tracks, today: day).total == 6)
        precondition(counts.summary(.year, tracks: tracks, today: day).total == 2)
        precondition(counts.summary(.all, tracks: tracks, today: day).total == 8)
        precondition(counts.summary(.all, tracks: [second], today: day).total == 1)
        let pacific = TimeZone(identifier: "America/Los_Angeles")!
        let spring = Date(timeIntervalSince1970: 1_710_057_600) // 2024-03-10 00:00 PST
        let next = spring.addingTimeInterval(23 * 3600)
        precondition(LocalDay(next, zone: pacific).number == LocalDay(spring, zone: pacific).number + 1)
        var ranking = PlayCounts()
        var songs: [Track] = []
        for index in (0..<12).reversed() {
            let title = String(format: "%02d", index)
            let song = Track(id: title, bookmark: Data(), title: title, artist: title, album: "春", duration: 1)
            songs.append(song)
            ranking.record(song.syncId!, day: day.number)
        }
        let result = ranking.summary(.year, tracks: songs, today: day)
        precondition(result.songs == 12 && result.artists == 12 && result.albums == 1)
        precondition(result.top.count == 10 && result.top.first?.track.title == "00" && result.top.last?.track.title == "09")
    }
}
