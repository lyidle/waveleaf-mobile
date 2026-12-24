import SwiftUI

struct TrackRow: View {
    @EnvironmentObject private var player: Player
    let track: Track
    let list: [Track]
    @Binding var detail: CollectionDetail?
    var showGroups = true
    @State private var removing = false

    var body: some View {
        HStack(spacing: 14) {
            Button { player.start(track, in: list) } label: {
                HStack(spacing: 12) {
                    Artwork(track: track).frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: track.title).appFont(.headline).foregroundStyle(
                            player.current?.id == track.id ? Color.accentInk : Color.primary)
                        Text(verbatim: track.artist + " · " + track.album).appFont(.subheadline).foregroundStyle(.secondary)
                    }.lineLimit(1)
                    Spacer()
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            Menu { actions } label: { Image(systemName: "ellipsis").frame(width: 38, height: 44) }
                .accessibilityLabel("更多操作")
        }
        .padding(.vertical, 4)
        .contextMenu { actions }
        .confirmationDialog("从音乐库移除「\(track.title)」？原文件会保留。", isPresented: $removing, titleVisibility: .visible) {
            Button("从音乐库移除", role: .destructive) { player.edit(track, remove: true) }
        }
    }

    @ViewBuilder private var actions: some View {
        Button(track.favorite ? "取消收藏" : "收藏") { player.edit(track) }
        Button("下一首播放") { player.later(track) }
        if showGroups {
            Button("查看专辑") { detail = CollectionDetail(name: track.album, artist: false) }
            Button("查看歌手") { detail = CollectionDetail(name: track.artist, artist: true) }
        }
        Button("移除", role: .destructive) { removing = true }
    }
}

struct GroupSheet: View {
    @EnvironmentObject private var player: Player
    @Environment(\.dismiss) private var dismiss
    let group: CollectionDetail

    var body: some View {
        let tracks = player.tracks.filter { (group.artist ? $0.artist : $0.album) == group.name }
        NavigationStack {
            List(tracks) { track in TrackRow(track: track, list: tracks, detail: .constant(nil), showGroups: false) }
                .listStyle(.plain)
                .appNavigationTitle(group.name).navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("完成") { dismiss() } }
        }
    }
}
