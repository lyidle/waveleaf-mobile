import Foundation
#if canImport(WaveCore)
import WaveCore
#endif

func newID() -> String { UUID().uuidString.lowercased() }
func millisecondsNow() -> Int64 { Int64(Date().timeIntervalSince1970 * 1000) }

struct Playlist: Codable, Identifiable, Sendable {
    var id = newID()
    var name: String
    var trackIds: [String] = []
    var modifiedAt: Int64
}

struct RecentPlay: Codable, Identifiable, Sendable {
    var id = newID()
    let trackId: String
    var modifiedAt: Int64
}

struct Deletion: Codable, Identifiable, Sendable {
    var id = newID()
    let kind: String
    let targetId: String
    var playlistId: String?
    let modifiedAt: Int64
}

enum ListeningEdit: Sendable {
    case create(String, [String]), rename(String, String), delete(String)
    case add(String, [String]), remove(String, String), reorder(String, [String])
    case played(String, Date = Date(), TimeZone = .current), forgetTrack(String)
}

enum ListeningError: LocalizedError {
    case invalidName, duplicateName, unavailable
    var errorDescription: String? {
        switch self {
        case .invalidName: return "请用 1 到 64 个字符命名，避开保留名和文件名特殊字符。"
        case .duplicateName: return "已有同名歌单。"
        case .unavailable: return "歌单已变更，请重新打开。"
        }
    }
}

/// Only portable IDs cross this boundary. Bookmarks and local file keys stay in the library.
struct ListeningData: Codable, Sendable {
    var playlists: [Playlist] = []
    var recent: [RecentPlay] = []
    var deletions: [Deletion] = []
    var counts: PlayCounts?

    mutating func apply(_ edit: ListeningEdit, at time: Int64 = millisecondsNow()) throws {
        switch edit {
        case let .create(name, ids):
            let title = try checked(name)
            playlists.append(Playlist(name: title, trackIds: unique(ids), modifiedAt: time))
        case let .rename(id, name):
            let index = try locate(id)
            playlists[index].name = try checked(name, except: id)
            playlists[index].modifiedAt = time
        case let .delete(id):
            let index = try locate(id)
            playlists.remove(at: index)
            deletions.append(Deletion(kind: "playlist", targetId: id, modifiedAt: time))
        case let .add(id, ids):
            let index = try locate(id)
            playlists[index].trackIds = unique(playlists[index].trackIds + ids)
            playlists[index].modifiedAt = time
        case let .remove(id, track):
            let index = try locate(id)
            guard playlists[index].trackIds.contains(track) else { return }
            playlists[index].trackIds.removeAll { $0 == track }
            playlists[index].modifiedAt = time
            deletions.append(Deletion(kind: "member", targetId: track, playlistId: id, modifiedAt: time))
        case let .reorder(id, ids):
            let index = try locate(id)
            let old = playlists[index].trackIds
            guard old.count == ids.count, Set(old) == Set(ids) else { throw ListeningError.unavailable }
            playlists[index].trackIds = ids
            playlists[index].modifiedAt = time
        case let .played(track, date, zone):
            let time = Int64(date.timeIntervalSince1970 * 1000)
            if counts == nil { counts = PlayCounts() }
            counts?.record(track, day: LocalDay(date, zone: zone).number)
            var play = recent.first { $0.trackId == track } ?? RecentPlay(trackId: track, modifiedAt: time)
            play.modifiedAt = time
            recent.removeAll { $0.trackId == track }
            recent.insert(play, at: 0)
            if recent.count > 100 { recent.removeLast(recent.count - 100) }
        case let .forgetTrack(track):
            counts?.remove(track)
            for list in playlists where list.trackIds.contains(track) {
                try apply(.remove(list.id, track), at: time)
            }
            recent.removeAll { $0.trackId == track }
            deletions.append(Deletion(kind: "track", targetId: track, modifiedAt: time))
        }
    }

    private func locate(_ id: String) throws -> Int {
        guard let index = playlists.firstIndex(where: { $0.id == id }) else { throw ListeningError.unavailable }
        return index
    }

    private func checked(_ value: String, except id: String? = nil) throws -> String {
        #if canImport(WaveCore)
        guard let name = CollectionRules.shared.name(input: value) else { throw ListeningError.invalidName }
        #else
        // The standalone storage check links only Foundation.
        let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = String(name.prefix { $0 != "." }).trimmingCharacters(in: .whitespaces).uppercased()
        guard (1...64).contains(name.utf16.count), !name.hasSuffix("."),
              name.range(of: #"[\\/:*?"<>|\x00-\x1f\x7f-\x9f]"#, options: .regularExpression) == nil,
              base.range(of: #"^(CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[1-9¹²³]|LPT[1-9¹²³])$"#, options: .regularExpression) == nil
        else { throw ListeningError.invalidName }
        #endif
        guard !playlists.contains(where: { $0.id != id && $0.name.lowercased() == name.lowercased() }) else {
            throw ListeningError.duplicateName
        }
        return name
    }

    private func unique(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        return ids.filter { seen.insert($0).inserted }
    }
}
