import SwiftUI
import UniformTypeIdentifiers
import WaveCore

struct NowPlaying: View {
    @EnvironmentObject private var player: Player
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scene
    @State private var showLyrics = false
    @State private var adding: Track?
    @State private var settings = false
    @State private var importing = false
    @State private var target = ""

    var body: some View {
        NavigationStack {
            if let current = player.current {
                GeometryReader { frame in
                    let panel = ListeningPanel(track: current, showLyrics: $showLyrics, select: select)
                    if frame.size.width >= 660 || (frame.size.width >= 520 && frame.size.height < 460) {
                        HStack(spacing: 24) {
                            panel
                            ViewThatFits(in: .vertical) {
                                playback(current)
                                ScrollView { playback(current) }
                            }.frame(minWidth: 270, maxWidth: .infinity)
                        }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if frame.size.height < 410 {
                        ScrollView {
                            panel.frame(height: 220)
                            playback(current)
                        }
                    } else {
                        VStack(spacing: 16) {
                            panel
                            playback(current)
                        }
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 12)
                .background(
                    LinearGradient(colors: [Color.accentInk.opacity(0.15), Color(uiColor: .systemBackground)],
                                   startPoint: .topLeading, endPoint: .bottom).ignoresSafeArea()
                )
                .appNavigationTitle("正在播放").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button { dismiss() } label: { Label("收起", systemImage: "chevron.down") }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Menu {
                            Button("加入歌单") { adding = current }
                            Button("字体与插件") { settings = true }
                            Button("导入歌词") { select(current.id) }
                            Button("恢复默认配色") {
                                player.palette = ""
                                UserDefaults.standard.removeObject(forKey: "colors")
                            }
                        } label: { Label("更多操作", systemImage: "ellipsis.circle") }
                    }
                }
            }
        }
        .onAppear { observe() }
        .onChange(of: scene) { _ in observe() }
        .onChange(of: showLyrics) { _ in observe() }
        .onChange(of: player.current?.id) { id in if id == nil { dismiss() } }
        .onDisappear {
            player.showLyrics(false)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.plainText, UTType(filenameExtension: "lrc") ?? .data]) { result in
            if case .success(let url) = result { player.attachLyrics(url, to: target) }
        }
        .sheet(isPresented: $settings) {
            NavigationStack {
                SettingsScreen().toolbar { Button("完成") { settings = false } }
            }
        }
        .sheet(item: $adding) { PlaylistPicker(tracks: [$0]) }
        .report($player.error)
    }

    private func observe() {
        player.showLyrics(showLyrics && scene == .active)
    }
    private func select(_ id: String) { target = id; importing = true }

    private func playback(_ current: Track) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: current.title).appFont(.title3).bold()
                    Text(verbatim: current.artist + " · " + current.album).foregroundStyle(.secondary)
                }.lineLimit(1)
                Spacer()
                Button { player.edit(current) } label: {
                    Label(current.favorite ? "取消收藏" : "收藏", systemImage: current.favorite ? "heart.fill" : "heart")
                }.labelStyle(.iconOnly).frame(width: 44, height: 44)
            }
            PlayProgress(clock: player.clock, duration: current.duration, seek: player.seek)
            controls
        }.frame(maxWidth: 520)
    }

    private var controls: some View {
        HStack(spacing: 0) {
            Menu {
                ForEach(["order", "loop", "one", "shuffle"], id: \.self) { key in
                    Button { player.setMode(key) } label: {
                        Label(mode(key).0, systemImage: mode(key).1)
                    }
                }
            } label: {
                Label(mode(player.queue.mode).0, systemImage: mode(player.queue.mode).1).frame(width: 44, height: 44)
            }
            Spacer()
            Button { player.next(false) } label: { Label("上一首", systemImage: "backward.end.fill").frame(width: 44, height: 44) }
            Spacer()
            Button(action: player.toggle) {
                Label(player.playing ? "暂停" : "播放", systemImage: player.playing ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 60))
            }
            Spacer()
            Button { player.next(true) } label: { Label("下一首", systemImage: "forward.end.fill").frame(width: 44, height: 44) }
            Spacer()
            QueueButton()
        }.font(.title3).labelStyle(.iconOnly)
    }

    private func mode(_ key: String) -> (String, String) {
        switch key {
        case "loop": return ("列表循环", "repeat")
        case "one": return ("单曲循环", "repeat.1")
        case "shuffle": return ("随机播放", "shuffle")
        default: return ("顺序播放", "arrow.right")
        }
    }
}

struct QueueSheet: View {
    @EnvironmentObject private var player: Player
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let tracks = player.queue.ids().compactMap { player.indexed[$0] }
        NavigationStack {
            List(tracks) { track in
                Button {
                    player.start(track, in: tracks)
                    dismiss()
                } label: {
                    HStack {
                        Artwork(track: track).frame(width: 42)
                        VStack(alignment: .leading) {
                            Text(verbatim: track.title)
                            Text(verbatim: track.artist).appFont(.caption).foregroundStyle(.secondary)
                        }.lineLimit(1)
                        Spacer()
                        if player.current?.id == track.id { Image(systemName: "waveform") }
                    }
                }
            }
            .appNavigationTitle("播放队列 · \(tracks.count) 首").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("完成") { dismiss() } }
        }
    }
}
