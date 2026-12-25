import Foundation

private struct LibraryIdentity: Codable {
    let id: String
    var revision: Int64

    init(at url: URL, initialCount: Int) throws {
        if FileManager.default.fileExists(atPath: url.path) {
            self = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        } else {
            id = newID()
            revision = Int64(initialCount)
            try save(to: url)
        }
    }

    func save(to url: URL) throws {
        try LocalFiles.write(JSONEncoder().encode(self), to: url)
    }
}

extension MusicFiles {
    /// Start tracking at the first snapshot. Reserve the next revision before replacing a
    /// library file so an interrupted save can skip a number but never reuse a published one.
    func recordChange(_ write: () throws -> Void) throws {
        guard FileManager.default.fileExists(atPath: identity.path) else { return try write() }
        var state = try LibraryIdentity(at: identity, initialCount: 0)
        guard LibraryManifest.validNumber(state.revision), LibraryManifest.validNumber(state.revision + 1)
        else { throw CocoaError(.fileReadCorruptFile) }
        state.revision += 1
        try state.save(to: identity)
        do { try write() }
        catch {
            state.revision -= 1
            try? state.save(to: identity)
            throw error
        }
    }

    /// Use the complete, already loaded collection. Never resolve bookmarks or load the queue.
    func exportLibrary(tracks: [Track]) throws -> LibraryArchive {
        try Task.checkCancellation()
        let playlists = try exportPlaylists().sorted {
            $0.modifiedAt == $1.modifiedAt ? $0.id < $1.id : $0.modifiedAt > $1.modifiedAt
        }
        let songs = try tracks.indices.map { index in
            try Task.checkCancellation()
            guard let id = tracks[index].syncId else { throw CocoaError(.fileReadCorruptFile) }
            return (id: id, index: index)
        }.sorted { $0.id < $1.id }
        let state = try LibraryIdentity(at: identity, initialCount: songs.count + playlists.count)
        var manifest = try LibraryManifest(product: "waveleaf", libraryID: state.id, revision: state.revision)
        return try LibraryArchive(filename: "听澜音乐库.zip") { zip in
            let names = LibraryNames()
            try manifest.array("tracks", songs) { song in
                let track = tracks[song.index]
                guard LibraryManifest.validNumber(track.duration), [track.title, track.artist, track.album].allSatisfy({
                    !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                }) else { throw CocoaError(.fileReadCorruptFile) }
                var item: [String: Any] = ["id": song.id, "title": track.title, "artist": track.artist,
                                          "album": track.album, "durationMs": track.duration, "favorite": track.favorite]
                if let text = try exportLyrics(track.id), !text.isEmpty {
                    let path = "歌词/" + names.take(track.title + " - " + track.artist, extension: "lrc")
                    try zip.add(path, Data(text.utf8))
                    item["lyricsFile"] = path
                }
                return item
            }
            let trackIDs = manifest.ids
            try manifest.array("playlists", playlists) { list in
                guard LibraryManifest.validNumber(list.modifiedAt),
                      !list.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                      Set(list.trackIds).count == list.trackIds.count, list.trackIds.allSatisfy(trackIDs.contains)
                else { throw CocoaError(.fileReadCorruptFile) }
                return ["id": list.id, "name": list.name, "modifiedAt": list.modifiedAt, "tracks": list.trackIds]
            }
            try manifest.finish(in: zip)
            return songs.count
        }
    }
}
