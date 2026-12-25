import SwiftUI

struct Playlists: View {
    @EnvironmentObject private var player: Player
    var query = ""
    var adding: [String] = []
    var done: () -> Void = {}
    @State private var creating = false
    @State private var name = ""
    @State private var opened: Playlist?

    var body: some View {
        let selected = Set(adding)
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let lists = player.listening.playlists.filter { term.isEmpty || $0.name.localizedCaseInsensitiveContains(term) }
        List {
            Button { name = ""; creating = true } label: {
                Label("新建歌单", systemImage: "plus.circle").frame(minHeight: 38)
            }.disabled(!player.ready)
            if lists.isEmpty {
                EmptyState(symbol: "music.note.list", title: term.isEmpty ? "还没有歌单" : "未找到歌单",
                           detail: term.isEmpty ? "新建后可从歌曲的更多操作里添加音乐。" : "试试其他名称。")
                    .listRowSeparator(.hidden)
            }
            ForEach(lists) { list in
                let included = !adding.isEmpty && selected.isSubset(of: list.trackIds)
                Button {
                    if adding.isEmpty { opened = list }
                    else { player.change(.add(list.id, adding), success: done) }
                } label: {
                    HStack(spacing: 12) {
                        Artwork(track: player.resolve(Array(list.trackIds.prefix(1))).first).frame(width: 48)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: list.name).appFont(.headline).lineLimit(1)
                            Text("\(list.trackIds.count) 首").appFont(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: adding.isEmpty ? "chevron.right" : included ? "checkmark" : "plus")
                            .foregroundStyle(.secondary)
                    }.contentShape(Rectangle()).padding(.vertical, 4)
                }.buttonStyle(.plain).disabled(included)
            }
        }.listStyle(.plain)
        .alert("新建歌单", isPresented: $creating) {
            TextField("歌单名称", text: $name)
            Button("取消", role: .cancel) {}
            Button("创建") {
                player.change(.create(name, adding), success: done)
            }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .sheet(item: $opened) { list in PlaylistDetail(id: list.id) }
    }
}

struct PlaylistPicker: View {
    @EnvironmentObject private var player: Player
    @Environment(\.dismiss) private var dismiss
    let tracks: [Track]

    var body: some View {
        NavigationStack {
            Playlists(adding: tracks.compactMap(\.syncId), done: { dismiss() })
                .appNavigationTitle("加入歌单").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("取消") { dismiss() } }
        }.presentationDetents([.medium, .large])
            .report($player.error)
    }
}

private struct PlaylistDetail: View {
    @EnvironmentObject private var player: Player
    @Environment(\.dismiss) private var dismiss
    let id: String
    @State private var editing = EditMode.inactive
    @State private var selection = TrackSelection()
    @State private var renaming = false
    @State private var deleting = false
    @State private var name = ""

    var body: some View {
        let list = player.listening.playlists.first { $0.id == id }
        let tracks = player.resolve(list?.trackIds ?? [])
        NavigationStack {
            List {
                if tracks.isEmpty {
                    EmptyState(symbol: "music.note", title: "歌单里还没有歌曲", detail: "在歌曲的更多操作中选择「加入歌单」。")
                } else {
                    if !selection.enabled { PlayAll(tracks: tracks, beginSelection: editing.isEditing ? nil : { selection.enabled = true }) }
                    ForEach(tracks) { track in
                        if selection.enabled { SelectableTrack(selection: $selection, track: track) }
                        else { TrackRow(track: track, list: tracks, detail: .constant(nil), showGroups: false, playlist: id) }
                    }.onMove { indices, offset in
                        var ids = tracks.compactMap(\.syncId)
                        ids.move(fromOffsets: indices, toOffset: offset)
                        player.change(.reorder(id, ids))
                    }
                }
            }.listStyle(.plain)
            .environment(\.editMode, $editing)
            .onChange(of: list?.trackIds) { _ in selection = TrackSelection() }
            .safeAreaInset(edge: .top, spacing: 0) {
                if selection.enabled { SelectionBar(selection: $selection, tracks: tracks) }
            }
            .appNavigationTitle(list?.name ?? "歌单").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("关闭") { dismiss() } }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    if tracks.count > 1 && !selection.enabled {
                        Button(editing.isEditing ? "完成" : "排序") {
                            editing = editing.isEditing ? .inactive : .active
                        }
                    }
                    Menu {
                        Button("重命名") { name = list?.name ?? ""; renaming = true }
                        Button("删除歌单", role: .destructive) { deleting = true }
                    } label: { Label("管理歌单", systemImage: "ellipsis.circle") }
                }
            }
        }
        .alert("重命名歌单", isPresented: $renaming) {
            TextField("歌单名称", text: $name)
            Button("取消", role: .cancel) {}
            Button("保存") { player.change(.rename(id, name)) }
        }
        .confirmationDialog("删除「\(list?.name ?? "")」？音乐库和原文件会保留。", isPresented: $deleting,
                            titleVisibility: .visible) {
            Button("删除歌单", role: .destructive) { player.change(.delete(id)) }
        }
        .onChange(of: list?.id) { if $0 == nil { dismiss() } }
        .report($player.error)
    }
}
