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
            Segments("播放内容", [(false, "封面"), (true, "歌词")], selection: $showLyrics)
                .padding(.trailing, 20)
            ZStack {
                if !showLyrics {
                    GeometryReader { frame in
                        let edge = min(360, frame.size.width, frame.size.height)
                        Button { showLyrics = true } label: {
                            Artwork(track: track, large: true).frame(width: edge, height: edge)
                        }.buttonStyle(.plain).accessibilityLabel("查看歌词")
                            .id(track.id)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }.padding(.trailing, 20).transition(.opacity)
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
