import SwiftUI
import WaveCore

struct ListeningPanel: View {
    @EnvironmentObject private var player: Player
    @Environment(\.accessibilityReduceMotion) private var reduce
    let track: Track
    @Binding var showLyrics: Bool
    let select: (String) -> Void

    var body: some View {
        VStack(spacing: 12) {
            Picker("播放内容", selection: $showLyrics) {
                Text("封面").tag(false)
                Text("歌词").tag(true)
            }.pickerStyle(.segmented)
            ZStack {
                if !showLyrics {
                    GeometryReader { frame in
                        let edge = min(360, frame.size.width, frame.size.height)
                        Artwork(track: track, large: true)
                            .frame(width: edge, height: edge)
                            .id(track.id)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }.transition(.opacity)
                } else if player.readingLyrics {
                    ProgressView().accessibilityLabel("正在读取歌词")
                } else if player.lyrics.lines.isEmpty {
                    Button("导入 LRC 或文本歌词") { select(track.id) }
                        .buttonStyle(.bordered)
                } else {
                    LyricLines(lyrics: player.lyrics, palette: player.palette, clock: player.clock)
                        .id(track.id)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(reduce ? nil : .easeInOut(duration: 0.18), value: showLyrics)
            .animation(reduce ? nil : .easeInOut(duration: 0.18), value: track.id)
        }
    }
}
