import SwiftUI

struct TrackRow: View {
    @EnvironmentObject private var player: Player
    let track: Track
    let list: [Track]
    @Binding var detail: CollectionDetail?
    var showGroups = true
    var playlist: String? = nil
    @State private var adding = false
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
        .sheet(isPresented: $adding) { PlaylistPicker(tracks: [track]) }
        .contextMenu { actions }
        .confirmationDialog("从音乐库移除「\(track.title)」？原文件会保留。", isPresented: $removing, titleVisibility: .visible) {
            Button("从音乐库移除", role: .destructive) { player.edit(track, remove: true) }
        }
    }

    @ViewBuilder private var actions: some View {
        Button(track.favorite ? "取消收藏" : "收藏") { player.edit(track) }
        Button("下一首播放") { player.enqueue(track, next: true) }
        Button("加入队尾") { player.enqueue(track, next: false) }
        Button("加入歌单") { adding = true }
        if showGroups {
            Button("查看专辑") { detail = CollectionDetail(name: track.album, artist: false) }
            Button("查看歌手") { detail = CollectionDetail(name: track.artist, artist: true) }
        }
        if let playlist, let id = track.syncId {
            Button("从歌单移除", role: .destructive) { player.change(.remove(playlist, id)) }
        } else {
            Button("从音乐库移除", role: .destructive) { removing = true }
        }
    }
}

struct GroupSheet: View {
    @EnvironmentObject private var player: Player
    @Environment(\.dismiss) private var dismiss
    let group: CollectionDetail
    @StateObject private var songs = SongListModel()

    var body: some View {
        NavigationStack {
            SongList(songs: songs, detail: .constant(nil), inGroup: true)
                .onReceive(player.$tracks) { tracks in
                    songs.update(tracks.filter { (group.artist ? $0.artist : $0.album) == group.name })
                }
                .appNavigationTitle(group.name).navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("完成") { dismiss() } }
                .report($player.error)
        }
    }
}

struct PlayAll: View {
    @EnvironmentObject private var player: Player
    let tracks: [Track]
    var beginSelection: (() -> Void)?
    @State private var adding = false

    var body: some View {
        HStack {
            Button {
                if let first = tracks.first { player.start(first, in: tracks) }
            } label: { Label("播放全部", systemImage: "play.fill") }
            Text("\(tracks.count) 首").appFont(.subheadline).foregroundStyle(.secondary)
            Spacer()
            if let beginSelection {
                Button(action: beginSelection) {
                    Label("批量操作", systemImage: "checklist").labelStyle(.iconOnly).frame(width: 44, height: 44)
                }
            }
            Group {
                Button { adding = true } label: {
                    Label("整组加入歌单", systemImage: "text.badge.plus").labelStyle(.iconOnly)
                }
            }
        }.buttonStyle(.borderless).frame(minHeight: 38)
            .sheet(isPresented: $adding) { PlaylistPicker(tracks: tracks) }
    }
}
