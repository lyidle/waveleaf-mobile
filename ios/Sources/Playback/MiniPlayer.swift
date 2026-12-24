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
            QueueButton()
        }
        .labelStyle(.iconOnly).padding(.horizontal, 16).padding(.vertical, 10)
        .overlay(alignment: .bottom) { MiniProgress(clock: player.clock, duration: track.duration) }
        .background(.regularMaterial).clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
        .shadow(color: .black.opacity(0.13), radius: 10, y: 3)
        .padding(.horizontal, 12).padding(.vertical, 8)
    }
}

private struct MiniProgress: View {
    @ObservedObject var clock: PlayClock
    let duration: Int64

    var body: some View {
        ProgressView(value: Double(min(duration, max(0, clock.position))), total: Double(max(1, duration)))
            .progressViewStyle(.linear).padding(.horizontal, 14).accessibilityLabel("播放进度")
    }
}

struct QueueButton: View {
    @State private var visible = false

    var body: some View {
        Button { visible = true } label: {
            Label("播放队列", systemImage: "list.bullet").frame(width: 44, height: 44)
        }
        .sheet(isPresented: $visible) { QueueSheet().presentationDetents([.medium, .large]) }
    }
}
