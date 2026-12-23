import Foundation
import AVFoundation
import CryptoKit
import WaveCore

extension Track {
    var song: Song {
        Song(id: id, title: title, artist: artist, album: album, duration: duration, favorite: favorite)
    }

    static func read(_ url: URL) async throws -> Track {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard url.isFileURL else { throw CocoaError(.fileReadUnsupportedScheme) }
        let asset = AVURLAsset(url: url)
        guard try await asset.load(.isPlayable) else { throw CocoaError(.fileReadCorruptFile) }
        let seconds = try await asset.load(.duration).seconds
        guard seconds.isFinite && seconds > 0 && seconds < 31_536_000 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let fields = try await asset.load(.commonMetadata)
        func name(_ key: AVMetadataKey, _ fallback: String) async -> String {
            guard let item = fields.first(where: { $0.commonKey == key }),
                  let text = try? await item.load(.stringValue),
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return fallback }
            return String(text.prefix(320))
        }
        let bookmark = try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
        let key = SHA256.hash(data: Data(url.standardizedFileURL.absoluteString.utf8))
            .map { String(format: "%02x", $0) }.joined()
        return Track(id: key, bookmark: bookmark,
                     title: await name(.commonKeyTitle, url.deletingPathExtension().lastPathComponent),
                     artist: await name(.commonKeyArtist, "未知歌手"),
                     album: await name(.commonKeyAlbumName, "未知专辑"),
                     duration: Int64(seconds * 1000))
    }
}

final class PlayingFile {
    let url: URL
    private let access: Bool

    init(_ track: Track) throws {
        var stale = false
        url = try URL(resolvingBookmarkData: track.bookmark, options: .withoutUI,
                      relativeTo: nil, bookmarkDataIsStale: &stale)
        access = url.startAccessingSecurityScopedResource()
    }

    deinit { if access { url.stopAccessingSecurityScopedResource() } }
}
