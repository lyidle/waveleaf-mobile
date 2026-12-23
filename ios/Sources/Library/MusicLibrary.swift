import SwiftUI
import UniformTypeIdentifiers
import WaveCore

private enum Scope: String, CaseIterable {
    case all = "歌曲", album = "专辑", artist = "歌手", favorites = "收藏"
    var key: String {
        switch self { case .all: return "all"; case .favorites: return "favorites"; case .album: return "album"; case .artist: return "artist" }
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
    @State private var detail: CollectionDetail?
    @State private var filtered = [Track]()
    @State private var groups = [String]()
    @State private var covers = [String: Track]()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("音乐库", selection: $scope) {
                    ForEach(Scope.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.pickerStyle(.segmented).padding(.horizontal).padding(.vertical, 10)
                library.frame(maxWidth: .infinity, maxHeight: .infinity)
                    .animation(reduce ? nil : .easeInOut(duration: 0.17), value: scope)
            }
            .navigationTitle("音乐库")
            .searchable(text: $query, prompt: "搜索歌曲、歌手或专辑")
            .toolbar {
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
        .onReceive(player.$tracks) { refresh($0) }
        .task(id: query) {
            if !query.isEmpty { try? await Task.sleep(nanoseconds: 150_000_000) }
            if !Task.isCancelled { refresh() }
        }
        .onChange(of: scene) { phase in if phase != .active { player.save() } }
        .sheet(item: $detail) { group in
            GroupSheet(group: group)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $player.miniSheet) { NowPlaying() }
        .report($player.error)
    }

    private func refresh(_ list: [Track]? = nil) {
        let tracks = list ?? player.tracks
        if scope == .all && query.isEmpty {
            filtered = tracks
            groups = []
            covers = [:]
            return
        }
        let songs = Music.shared.select(songs: tracks.map(\.song), query: query, scope: scope.key, group: "")
        let ids = Set(songs.map(\.id))
        filtered = tracks.filter { ids.contains($0.id) }
        covers = [:]
        if scope == .artist || scope == .album {
            for track in filtered {
                let name = scope == .artist ? track.artist : track.album
                if covers[name] == nil { covers[name] = track }
            }
        }
        groups = scope == .artist || scope == .album ? Music.shared.group(songs: songs, byArtist: scope == .artist) : []
    }

    @ViewBuilder private var library: some View {
        if player.loading && player.tracks.isEmpty { ProgressView("正在读取音乐") }
        else if player.tracks.isEmpty {
            VStack {
                EmptyState(symbol: "waveform", title: "听听本地音乐", detail: "选择音频文件即可播放，音乐保留在原位置。")
                Button("导入音乐") { importing = true }.buttonStyle(.borderedProminent)
            }
        } else if filtered.isEmpty {
            EmptyState(symbol: "music.note", title: scope == .favorites ? "还没有收藏" : "没有匹配的音乐",
                       detail: query.isEmpty ? "长按歌曲即可收藏。" : "试试其他关键词。")
        } else if scope == .artist || scope == .album {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 18)], spacing: 18) {
                    ForEach(groups, id: \.self) { name in
                        Button { detail = CollectionDetail(name: name, artist: scope == .artist) } label: {
                            VStack {
                                Artwork(track: covers[name], artist: scope == .artist, large: true)
                                Text(verbatim: name).lineLimit(1).foregroundStyle(.primary)
                            }
                        }.buttonStyle(.plain)
                    }
                }.padding()
            }
        } else {
            List(filtered) { track in TrackRow(track: track, list: filtered, detail: $detail) }.listStyle(.plain)
        }
    }
}
