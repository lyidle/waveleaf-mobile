import SwiftUI

@MainActor
final class SongListModel: ObservableObject {
    @Published private(set) var rows = [Track]()
    @Published private(set) var jumps = [SongJump]()
    private let index = SongIndex()
    private var indexing: Task<Void, Never>?

    func update(_ tracks: [Track], indexed: Bool = true) {
        indexing?.cancel()
        guard indexed && tracks.count >= SongIndex.minimumCount else {
            rows = tracks
            jumps = []
            return
        }
        indexing = Task { [weak self, index] in
            let (songs, sections) = await index.group(tracks)
            guard !Task.isCancelled else { return }
            self?.rows = songs
            self?.jumps = sections
        }
    }

    deinit { indexing?.cancel() }
}

struct SongList: View {
    @ObservedObject var songs: SongListModel
    @Binding var detail: CollectionDetail?
    var recent = false
    var inGroup = false
    @State private var selection = TrackSelection()

    var body: some View {
        ScrollViewReader { proxy in
            List {
                if recent { Text("最近播放").appFont(.headline).listRowSeparator(.hidden) }
                if !songs.rows.isEmpty && !selection.enabled { PlayAll(tracks: songs.rows) { selection.enabled = true } }
                ForEach(songs.rows) { track in
                    Group {
                        if selection.enabled { SelectableTrack(selection: $selection, track: track) }
                        else { TrackRow(track: track, list: songs.rows, detail: $detail, showGroups: !inGroup) }
                    }
                        .padding(.trailing, songs.jumps.isEmpty ? 0 : 32)
                }
            }
            .listStyle(.plain)
            .onReceive(songs.$rows) { _ in selection = TrackSelection() }
            .safeAreaInset(edge: .top, spacing: 0) {
                if selection.enabled { SelectionBar(selection: $selection, tracks: songs.rows) }
            }
            .overlay(alignment: .trailing) {
                if !songs.jumps.isEmpty {
                    SongRail(jumps: songs.jumps) { proxy.scrollTo($0, anchor: .top) }
                }
            }
        }
    }
}
