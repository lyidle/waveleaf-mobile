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
        print("Swift music library, queue and lyric checks passed")
    }
}
