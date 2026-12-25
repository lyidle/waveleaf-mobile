import Foundation

@main
struct SongIndexCheck {
    static func main() async {
        let index = SongIndex()
        let titles = ["  海风", "Acoustic", "１号", "星空", "after", "🎵", "3", "一叶"]
        let tracks = (0..<SongIndex.minimumCount).map { position in
            Track(id: String(position), bookmark: Data(), title: titles[position % titles.count],
                  artist: "", album: "", duration: 0)
        }

        let (rows, jumps) = await index.group(tracks)
        precondition(jumps.map(\.id) == ["0–9", "A", "H", "X", "Y", "#"])
        precondition(jumps.map(\.trackID) == ["2", "1", "0", "3", "7", "5"])
        precondition(Set(rows.map(\.id)) == Set(tracks.map(\.id)) && rows.count == tracks.count)
        precondition(rows.prefix(4).map(\.id) == ["2", "6", "10", "14"])

        let short = Array(tracks.dropLast())
        let (unchanged, hidden) = await index.group(short)
        precondition(hidden.isEmpty && unchanged.map(\.id) == short.map(\.id))
        let single = tracks.map { track in
            Track(id: track.id, bookmark: Data(), title: "海", artist: "", album: "", duration: 0)
        }
        let (same, singleGroup) = await index.group(single)
        precondition(singleGroup.isEmpty && same.map(\.id) == single.map(\.id))
    }
}
