import SwiftUI

struct MiniPlayer: View {
    @EnvironmentObject private var player: Player
    let track: Track

    var body: some View {
        HStack {
            Button { player.miniSheet = true } label: {
                HStack(spacing: 12) {
                    Artwork(track: track).frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: track.title).appFont(.headline)
                        Text(verbatim: track.artist).appFont(.subheadline).foregroundStyle(.secondary)
                    }.lineLimit(1)
                    Spacer()
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button(action: player.toggle) {
                Label(player.playing ? "暂停" : "播放", systemImage: player.playing ? "pause.fill" : "play.fill")
                    .frame(width: 44, height: 44)
            }
            Button { player.next(true) } label: { Label("下一首", systemImage: "forward.end.fill").frame(width: 44, height: 44) }
        }
        .labelStyle(.iconOnly).padding(.horizontal, 16).padding(.vertical, 10)
        .background(.regularMaterial).overlay(alignment: .top) { Divider() }
    }
}
