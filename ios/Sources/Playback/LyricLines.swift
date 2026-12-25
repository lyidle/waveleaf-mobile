import SwiftUI
import WaveCore

private func ink(_ content: String, dark: Bool, current: Bool) -> Color {
    let hex = ActionsKt.lyricColor(content: content, dark: dark, current: current)
    guard hex >= 0 else { return current ? .accentInk : .secondary }
    return Color(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
}

struct ColorSample: View {
    @EnvironmentObject private var fonts: FontSettings
    @Environment(\.colorScheme) private var scheme
    let palette: String

    var body: some View {
        VStack(spacing: 8) {
            Text("海风吹过耳边").bold().foregroundStyle(ink(palette, dark: scheme == .dark, current: true))
            Text("远处灯火渐亮").foregroundStyle(ink(palette, dark: scheme == .dark, current: false))
        }.appFont(.body, target: .lyrics)
            .onAppear { fonts.restore(.lyrics) }
            .padding(.vertical)
    }
}

struct LyricLines: View {
    @EnvironmentObject private var fonts: FontSettings
    @EnvironmentObject private var player: Player
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduce
    let lyrics: Lyrics
    let palette: String
    let clock: PlayClock
    @State private var active = -1

    var body: some View {
        let rows = lyrics.lines
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    ForEach(rows.indices, id: \.self) { index in
                        Button {
                            if lyrics.timed { player.seek(rows[index].milliseconds) }
                        } label: {
                            Text(verbatim: rows[index].text).appFont(.title3, target: .lyrics)
                                .fontWeight(index == active ? .bold : .regular)
                                .foregroundStyle(ink(palette, dark: scheme == .dark, current: index == active))
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }.disabled(!lyrics.timed).id(index)
                    }
                }.padding(.vertical, 40).padding(.trailing, 20)
            }
            .onAppear { fonts.restore(.lyrics) }
            .onReceive(clock.$position) { time in
                let next = Int(lyrics.index(position: time))
                guard next != active else { return }
                withAnimation(reduce ? nil : .easeInOut(duration: 0.22)) {
                    active = next
                    if next >= 0 { proxy.scrollTo(next, anchor: .center) }
                }
            }
        }
    }
}
