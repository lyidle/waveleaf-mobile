import Foundation

/// Tiny reader for synthetic STORE fixtures. Pass an empty directory to keep the ZIP for interop checks.
private struct Snapshot {
    let files: [String: Data]
    let json: [String: Any]
    var id: String { json["libraryId"] as! String }
    var revision: Int64 { json["revision"] as! Int64 }

    init(_ archive: LibraryArchive, keep: Bool = false) throws {
        defer { withExtendedLifetime(archive) {} }
        let data = try Data(contentsOf: archive.url)
        func number(_ start: Int, _ count: Int) -> Int {
            data[start..<(start + count)].reversed().reduce(0) { $0 * 256 + Int($1) }
        }
        var entries = [String: Data]()
        var offset = 0
        while number(offset, 4) == 0x04034b50 {
            precondition(number(offset + 6, 2) == 0x800 && number(offset + 8, 2) == 0)
            let end = offset + 30 + number(offset + 26, 2)
            let path = String(decoding: data[(offset + 30)..<end], as: UTF8.self)
            let start = end + number(offset + 28, 2)
            offset = start + number(offset + 18, 4)
            precondition(entries[path] == nil && !path.hasPrefix("/") && !path.split(separator: "/").contains(".."))
            entries[path] = data.subdata(in: start..<offset)
        }
        precondition(number(offset, 4) == 0x02014b50 && number(data.count - 22, 4) == 0x06054b50)
        precondition(number(data.count - 12, 2) == entries.count && number(data.count - 6, 4) == offset)
        files = entries
        json = try JSONSerialization.jsonObject(with: entries["library.json"]!) as! [String: Any]
        precondition(json["version"] as? Int == 1 && UUID(uuidString: id) != nil)
        if keep, let path = CommandLine.arguments.dropFirst().first {
            let target = URL(fileURLWithPath: path).appendingPathComponent(archive.url.lastPathComponent)
            try FileManager.default.copyItem(at: archive.url, to: target)
        }
    }
}

@main
struct LibraryExportCheck {
    static func main() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = MusicFiles(root: root)
        let empty = try await Snapshot(store.exportLibrary(tracks: []))
        precondition(empty.files.count == 1 && empty.revision == 0)
        let bookmark = Data("file:///private/music".utf8)
        let songs: [Track] = (1...3).map { (index: Int) -> Track in
            let key = String(repeating: String(index), count: 64)
            return Track(id: key, bookmark: bookmark, title: "湖:岸", artist: "远山", album: "归途",
                         duration: Int64(index) * 1000, favorite: index == 1)
        }
        try await store.write(songs)
        let ids = songs.compactMap(\.syncId)
        let order = [ids[2], ids[0], ids[1]]
        _ = try await store.update(.create("我的歌单", order + order))
        _ = try await store.update(.create("空歌单", []))
        let source = root.appendingPathComponent("input.lrc")
        let raw = "\u{feff}[00:01.50]风起 🌊\r\n"
        try LocalFiles.write(Data(raw.utf8), to: source)
        for song in songs.prefix(2) { _ = try await store.attach(source, to: song.id) }
        let saved = try await Snapshot(store.exportLibrary(tracks: songs), keep: true)
        _ = try await store.update(.played(ids[2]))
        try await store.persist(QueueSnapshot(order: [songs[2].id], current: songs[2].id))
        let reopened = MusicFiles(root: root)
        let tracks = try await reopened.load().0
        let same = try await Snapshot(reopened.exportLibrary(tracks: tracks))
        precondition(saved.json["format"] as? String == "waveleaf.library")
        precondition(saved.id == empty.id && saved.id == same.id)
        precondition(saved.revision > empty.revision && saved.revision == same.revision)
        let rows = saved.json["tracks"] as! [[String: Any]]
        let lists = saved.json["playlists"] as! [[String: Any]]
        precondition(rows.map { $0["id"] as! String } == ids.sorted() && saved.files.count == 3)
        precondition(lists.count == 2 && lists.contains { $0["tracks"] as? [String] == order })
        precondition(rows.first { $0["id"] as? String == ids[0] }?["favorite"] as? Bool == true)
        precondition(rows.first { $0["id"] as? String == ids[2] }?["lyricsFile"] == nil)
        precondition(saved.files["歌词/湖_岸 - 远山.lrc"] == Data(raw.utf8))
        precondition(saved.files["歌词/湖_岸 - 远山 (2).lrc"] == Data(raw.utf8))
        let text = String(decoding: saved.files["library.json"]!, as: UTF8.self)
        for key in ["bookmark", "file:", "queue", "recent", "counts", songs[0].id] { precondition(!text.contains(key)) }
        await reopened.detach(songs[0].id)
        let changed = try await Snapshot(reopened.exportLibrary(tracks: tracks))
        precondition(changed.revision > same.revision && changed.files.count == 2)
        let bad = try? await reopened.exportLibrary(tracks: Array(tracks.dropLast()))
        precondition(bad == nil)
        print("WaveLeaf ZIP, lyrics, playlist order, identity and privacy checks passed")
    }
}
