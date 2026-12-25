import Foundation

struct QueueSnapshot: Codable, Sendable {
    var order: [String] = []
    var current = ""
    var mode = "order"
    var position: Int64 = 0
}

/// Library metadata, queue state and per-track lyrics have separate lifetimes.
actor MusicFiles {
    private let library: URL
    private let listening: URL
    private let queue: URL
    private let lyricsRoot: URL
    let identity: URL

    init(root: URL = LocalFiles.support) {
        library = root.appendingPathComponent("library.plist")
        listening = root.appendingPathComponent("listening.json")
        queue = root.appendingPathComponent("queue.plist")
        lyricsRoot = root.appendingPathComponent("lyrics")
        identity = root.appendingPathComponent("library-identity.json")
    }

    private func lyricFile(_ id: String) throws -> URL {
        guard id.utf8.count == 64, id.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }) else {
            throw CocoaError(.fileReadInvalidFileName)
        }
        return lyricsRoot.appendingPathComponent(id + ".lrc")
    }

    func load() throws -> ([Track], QueueSnapshot) {
        let decoder = PropertyListDecoder()
        guard FileManager.default.fileExists(atPath: library.path) else { return ([], QueueSnapshot()) }
        var tracks = try decoder.decode([Track].self, from: Data(contentsOf: library))
        var changed = false
        for index in tracks.indices where tracks[index].syncId == nil {
            tracks[index].syncId = newID()
            tracks[index].modifiedAt = millisecondsNow()
            changed = true
        }
        if changed { try write(tracks) }
        let state = try? decoder.decode(QueueSnapshot.self, from: Data(contentsOf: queue))
        return (tracks, state ?? QueueSnapshot())
    }

    func write(_ tracks: [Track]) throws {
        let bytes = try PropertyListEncoder().encode(tracks)
        try recordChange { try LocalFiles.write(bytes, to: library) }
    }

    func listeningData() throws -> ListeningData {
        guard FileManager.default.fileExists(atPath: listening.path) else { return ListeningData() }
        return try JSONDecoder().decode(ListeningData.self, from: Data(contentsOf: listening))
    }

    func exportPlaylists() throws -> [Playlist] {
        struct Index: Decodable { let playlists: [Playlist] }
        do {
            let data = try Data(contentsOf: listening, options: .mappedIfSafe)
            return try JSONDecoder().decode(Index.self, from: data).playlists
        } catch CocoaError.fileReadNoSuchFile { return [] }
    }

    func update(_ edit: ListeningEdit) throws -> ListeningData {
        var data = try listeningData()
        try data.apply(edit)
        let bytes = try JSONEncoder().encode(data)
        if case .played = edit { try LocalFiles.write(bytes, to: listening) }
        else { try recordChange { try LocalFiles.write(bytes, to: listening) } }
        return data
    }

    func persist(_ state: QueueSnapshot) throws {
        try LocalFiles.write(PropertyListEncoder().encode(state), to: queue)
    }

    func lyrics(_ id: String) -> String {
        (try? LocalFiles.text(at: lyricFile(id), maxBytes: 512 * 1024)) ?? ""
    }

    // An absent LRC is optional. Unreadable files and links must not become a successful export.
    func exportLyrics(_ id: String) throws -> String? {
        let source = try lyricFile(id)
        let attributes: [FileAttributeKey: Any]
        do { attributes = try FileManager.default.attributesOfItem(atPath: source.path) }
        catch CocoaError.fileReadNoSuchFile { return nil }
        let directory = try FileManager.default.attributesOfItem(atPath: lyricsRoot.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
              directory[.type] as? FileAttributeType == .typeDirectory else { throw CocoaError(.fileReadCorruptFile) }
        return try LocalFiles.text(at: source, maxBytes: 512 * 1024)
    }

    func attach(_ file: URL, to id: String) throws -> String {
        let raw = try LocalFiles.text(at: file, maxBytes: 512 * 1024)
        guard !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !raw.utf8.contains(0) else { throw CocoaError(.fileReadCorruptFile) }
        let target = try lyricFile(id)
        try recordChange { try LocalFiles.write(Data(raw.utf8), to: target) }
        return raw
    }

    func detach(_ id: String) {
        guard let target = try? lyricFile(id), FileManager.default.fileExists(atPath: target.path) else { return }
        try? recordChange { try FileManager.default.removeItem(at: target) }
    }
}
