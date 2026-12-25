import Foundation

struct SongJump: Identifiable, Sendable {
    let id: String
    let trackID: String
}

// Compute off the main actor and preserve source order inside each initial.
actor SongIndex {
    static let minimumCount = 24
    private var initials = [Character: String]()

    func group(_ tracks: [Track]) -> ([Track], [SongJump]) {
        guard tracks.count >= Self.minimumCount else { return (tracks, []) }
        var buckets = [String: [Track]]()
        for track in tracks {
            if Task.isCancelled { return ([], []) }
            buckets[initial(track.title), default: []].append(track)
        }
        guard buckets.count > 1 else { return (tracks, []) }
        var rows = [Track]()
        rows.reserveCapacity(tracks.count)
        var jumps = [SongJump]()
        for key in ["0–9"] + "ABCDEFGHIJKLMNOPQRSTUVWXYZ#".map({ String($0) }) {
            guard let group = buckets[key], let first = group.first else { continue }
            jumps.append(SongJump(id: key, trackID: first.id))
            rows.append(contentsOf: group)
        }
        return (rows, jumps)
    }

    private func initial(_ title: String) -> String {
        guard let first = title.first(where: { !$0.isWhitespace }) else { return "#" }
        if let cached = initials[first] { return cached }
        var text = String(first)
        if let scalar = first.unicodeScalars.first, (48...57).contains(scalar.value) ||
            (0xff10...0xff19).contains(scalar.value) { return "0–9" }
        if let scalar = first.unicodeScalars.first, (0x3400...0x9fff).contains(scalar.value) {
            text = text.applyingTransform(.mandarinToLatin, reverse: false) ?? ""
        }
        let letter = text.folding(options: [.widthInsensitive, .diacriticInsensitive], locale: nil)
            .uppercased().prefix(1)
        let key = letter.first?.isASCII == true && letter.first?.isLetter == true ? String(letter) : "#"
        if initials.count < 4096 { initials[first] = key }
        return key
    }
}
