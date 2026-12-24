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
    @State private var statistics = false
    @State private var detail: CollectionDetail?
    @State private var filtered = [Track]()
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
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: scope == .playlists ? "搜索歌单" : "搜索歌曲、歌手或专辑")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { statistics = true } label: { Label("收听统计", systemImage: "chart.bar") }
                        .disabled(!player.ready)
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    NavigationLink { SettingsScreen() } label: { Label("设置", systemImage: "gearshape") }
                    Button { importing = true } label: { Label("导入音乐", systemImage: "plus") }.disabled(player.loading)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let current = player.current { MiniPlayer(track: current) }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls): player.add(urls)
                case .failure: player.error = "无法打开所选音乐。"
                }
            }
        }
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
        .report($player.error)
    }

    private func refresh(_ list: [Track]? = nil) {
        if scope == .playlists { return }
        let tracks = list ?? (scope == .recent ? player.resolve(player.listening.recent.map(\.trackId)) : player.tracks)
        if (scope == .all || scope == .recent) && query.isEmpty {
            filtered = tracks
            groups = []
            covers = [:]
            return
        }
        let songs = Music.shared.select(songs: tracks.map(\.song), query: query, scope: scope.key, group: "")
        let ids = Set(songs.map(\.id))
        filtered = tracks.filter { ids.contains($0.id) }
        var candidates = [String: [Track]]()
        if scope == .artist || scope == .album {
            for track in filtered {
                let name = scope == .artist ? track.artist : track.album
                if candidates[name, default: []].count < 4 { candidates[name, default: []].append(track) }
            }
        }
        covers = candidates
        groups = scope == .artist || scope == .album ? Music.shared.group(songs: songs, byArtist: scope == .artist) : []
    }

    @ViewBuilder private var library: some View {
        if player.loading && player.tracks.isEmpty { ProgressView("正在读取音乐") }
        else if scope == .playlists { Playlists(query: query) }
        else if player.tracks.isEmpty {
            VStack {
                EmptyState(symbol: "waveform", title: "听听本地音乐", detail: "选择音频文件即可播放，音乐保留在原位置。")
                Button("导入音乐") { importing = true }.buttonStyle(.borderedProminent)
            }
        } else if scope == .recent && filtered.isEmpty && query.isEmpty {
            EmptyState(symbol: "clock", title: "最近播放", detail: "播放后会在这里保留最近的 100 首歌曲。")
        } else if filtered.isEmpty {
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
            List {
                if scope == .recent { Text("最近播放").appFont(.headline).listRowSeparator(.hidden) }
                PlayAll(tracks: filtered)
                ForEach(filtered) { track in TrackRow(track: track, list: filtered, detail: $detail) }
            }.listStyle(.plain)
        }
    }
}
