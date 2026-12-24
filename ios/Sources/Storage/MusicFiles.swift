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

    init(root: URL = LocalFiles.support) {
        library = root.appendingPathComponent("library.plist")
        listening = root.appendingPathComponent("listening.json")
        queue = root.appendingPathComponent("queue.plist")
        lyricsRoot = root.appendingPathComponent("lyrics")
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
        try LocalFiles.write(PropertyListEncoder().encode(tracks), to: library)
    }

    func listeningData() throws -> ListeningData {
        guard FileManager.default.fileExists(atPath: listening.path) else { return ListeningData() }
        return try JSONDecoder().decode(ListeningData.self, from: Data(contentsOf: listening))
    }

    func update(_ edit: ListeningEdit) throws -> ListeningData {
        var data = try listeningData()
        try data.apply(edit)
        try LocalFiles.write(JSONEncoder().encode(data), to: listening)
        return data
    }

    func persist(_ state: QueueSnapshot) throws {
        try LocalFiles.write(PropertyListEncoder().encode(state), to: queue)
    }

    func lyrics(_ id: String) -> String {
        (try? LocalFiles.text(at: lyricFile(id), maxBytes: 512 * 1024)) ?? ""
    }

    func attach(_ file: URL, to id: String) throws -> String {
        let raw = try LocalFiles.text(at: file, maxBytes: 512 * 1024)
        guard !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !raw.utf8.contains(0) else { throw CocoaError(.fileReadCorruptFile) }
        try LocalFiles.write(Data(raw.utf8), to: lyricFile(id))
        return raw
    }

    func detach(_ id: String) { try? FileManager.default.removeItem(at: lyricFile(id)) }
}
