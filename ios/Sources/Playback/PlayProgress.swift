import SwiftUI
import WaveCore

struct PlayProgress: View {
    @ObservedObject var clock: PlayClock
    let duration: Int64
    let seek: (Int64) -> Void
    @State private var preview: Double?

    var body: some View {
        let value = preview ?? Double(min(duration, max(0, clock.position)))
        VStack(spacing: 0) {
            Slider(value: Binding(get: { value }, set: { preview = $0 }), in: 0...max(1, Double(duration))) { editing in
                if !editing, let preview {
                    seek(Int64(preview))
                    self.preview = nil
                }
            }.accessibilityLabel("播放位置")
            HStack {
                Text(Music.shared.clock(milliseconds: Int64(value)))
                Spacer()
                Text(Music.shared.clock(milliseconds: duration))
            }.appFont(.caption).monospacedDigit().foregroundStyle(.secondary)
        }
    }
}
