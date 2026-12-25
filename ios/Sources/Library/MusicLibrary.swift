import SwiftUI
import UniformTypeIdentifiers
import WaveCore

private enum Scope: String, CaseIterable {
    case all = "歌曲", album = "专辑", artist = "歌手", favorites = "收藏", playlists = "歌单", recent = "最近"
    var key: String {
        switch self {
        case .all, .playlists, .recent: return "all"
        case .favorites: return "favorites"
        case .album: return "album"
        case .artist: return "artist"
        }
    }
}

struct CollectionDetail: Identifiable {
    var id: String { (artist ? "artist:" : "album:") + name }
    let name: String
    let artist: Bool
}

struct MusicLibrary: View {
    @EnvironmentObject private var player: Player
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var scene
    @State private var scope = Scope.all
    @State private var query = ""
    @State private var importing = false
    @State private var exporting = false
    @State private var statistics = false
    @State private var queueVisible = false
    @State private var browsing = false
    @State private var detail: CollectionDetail?
    @StateObject private var songs = SongListModel()
    @State private var groups = [String]()
    @State private var covers = [String: [Track]]()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                GeometryReader { size in
                    ScrollView(.horizontal, showsIndicators: false) {
                        Segments("音乐库", Scope.allCases.map { ($0, $0.rawValue) }, selection: $scope)
                            .frame(width: max(308, size.size.width))
                    }
                }.frame(height: 56).padding(.horizontal, 12).padding(.vertical, 6)
                library.frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(reduce ? nil : .easeInOut(duration: 0.17), value: scope)
            }
            .appNavigationTitle("音乐库 · \(player.tracks.count) 首")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { browsing = true }
            .onDisappear { browsing = false }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: scope == .playlists ? "搜索歌单" : "搜索歌曲、歌手或专辑")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button { statistics = true } label: { Label("收听统计", systemImage: "chart.bar") }
                        Button { exporting = true } label: { Label("导出音乐库资料", systemImage: "square.and.arrow.up") }
                            .disabled(player.loading)
                    } label: { Label("音乐库", systemImage: "music.note.list") }
                    .disabled(!player.ready)
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    NavigationLink { SettingsScreen() } label: { Label("设置", systemImage: "gearshape") }
                    Button { importing = true } label: { Label("导入音乐", systemImage: "plus") }.disabled(player.loading)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let current = player.current { MiniPlayer(track: current, queueVisible: $queueVisible) }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls): player.add(urls)
                case .failure: player.error = "无法打开所选音乐。"
                }
            }
        }
        .queueDrawer(visible: $queueVisible, enabled: browsing && player.current != nil)
        .onChange(of: scope) { _ in refresh() }
        .onReceive(player.$listening) { data in
            if scope == .recent { refresh(player.resolve(data.recent.map(\.trackId))) }
        }
        .onAppear { player.setActive(scene == .active) }
        .onReceive(player.$tracks) { refresh(scope == .recent ? nil : $0) }
        .task(id: query) {
            if !query.isEmpty { try? await Task.sleep(nanoseconds: 150_000_000) }
            if !Task.isCancelled { refresh() }
        }
        .onChange(of: scene) { player.setActive($0 == .active) }
        .sheet(item: $detail) { group in
            GroupSheet(group: group)
                .presentationDetents([.medium, .large])
        }
        .fullScreenCover(isPresented: $player.miniSheet) { NowPlaying() }
        .sheet(isPresented: $statistics) { StatisticsSheet() }
        .modifier(LibraryExport(
            confirming: $exporting, notice: $player.error, error: $player.error, title: "导出音乐库资料",
            detail: "导出歌曲信息、收藏、歌单和已关联的歌词。压缩包不含音频、本机路径或设备权限。",
            prepare: { try await player.files.exportLibrary(tracks: player.tracks) },
            success: { _ in "已导出歌单、收藏和歌词" }
        ))
        .report($player.error)
    }

    private func refresh(_ list: [Track]? = nil) {
        if scope == .playlists { songs.update([]); return }
        let tracks = list ?? (scope == .recent ? player.resolve(player.listening.recent.map(\.trackId)) : player.tracks)
        if (scope == .all || scope == .recent) && query.isEmpty {
            songs.update(tracks, indexed: scope == .all)
            groups = []
            covers = [:]
            return
        }
        let selection = Music.shared.select(songs: tracks.map(\.song), query: query, scope: scope.key, group: "")
        let ids = Set(selection.map(\.id))
        let matches = tracks.filter { ids.contains($0.id) }
        songs.update(matches, indexed: scope == .all || scope == .favorites)
        var candidates = [String: [Track]]()
        if scope == .artist || scope == .album {
            for track in matches {
                let name = scope == .artist ? track.artist : track.album
                if candidates[name, default: []].count < 4 { candidates[name, default: []].append(track) }
            }
        }
        covers = candidates
        groups = scope == .artist || scope == .album ? Music.shared.group(songs: selection, byArtist: scope == .artist) : []
    }

    @ViewBuilder private var library: some View {
        if player.loading && player.tracks.isEmpty { ProgressView("正在读取音乐") }
        else if scope == .playlists { Playlists(query: query) }
        else if player.tracks.isEmpty {
            VStack {
                EmptyState(symbol: "waveform", title: "听听本地音乐", detail: "选择音频文件即可播放，音乐保留在原位置。")
                Button("导入音乐") { importing = true }.buttonStyle(.borderedProminent)
            }
        } else if scope == .recent && songs.rows.isEmpty && query.isEmpty {
            EmptyState(symbol: "clock", title: "最近播放", detail: "播放后会在这里保留最近的 100 首歌曲。")
        } else if songs.rows.isEmpty {
            EmptyState(symbol: "music.note", title: scope == .favorites ? "还没有收藏" : "没有匹配的音乐",
                       detail: query.isEmpty ? "长按歌曲即可收藏。" : "试试其他关键词。")
        } else if scope == .artist || scope == .album {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 18)], spacing: 18) {
                    ForEach(groups, id: \.self) { name in
                        Button { detail = CollectionDetail(name: name, artist: scope == .artist) } label: {
                            VStack {
                                let choices = covers[name] ?? []
                                Artwork(track: choices.first, artist: scope == .artist, grid: true,
                                        alternatives: Array(choices.dropFirst()))
                                Text(verbatim: name).lineLimit(1).foregroundStyle(.primary)
                            }
                        }.buttonStyle(.plain)
                    }
                }.padding()
            }
        } else {
            SongList(songs: songs, detail: $detail, recent: scope == .recent)
        }
    }
}
