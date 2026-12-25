import SwiftUI
import WaveCore

extension View {
    func queueDrawer(visible: Binding<Bool>, enabled: Bool, edge: CGFloat = 40) -> some View {
        modifier(QueueDrawer(visible: visible, enabled: enabled, edge: edge))
    }
}

private struct QueueDrawer: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Binding var visible: Bool
    let enabled: Bool
    let edge: CGFloat

    func body(content: Content) -> some View {
        GeometryReader { frame in
            ZStack(alignment: .trailing) {
                content
                    .allowsHitTesting(!visible)
                    .accessibilityHidden(visible)
                if visible {
                    Color.black.opacity(0.36).ignoresSafeArea()
                        .onTapGesture { visible = false }
                        .accessibilityHidden(true)
                        .transition(.opacity)
                    QueueContents { visible = false }
                        .frame(width: min(420, frame.size.width * 0.88))
                        .frame(maxHeight: .infinity, alignment: .top)
                        .background(Color(uiColor: .systemBackground).ignoresSafeArea())
                        .accessibilityAddTraits(.isModal)
                        .accessibilityAction(.escape) { visible = false }
                        .transition(reduce ? .identity : .move(edge: .trailing))
                }
            }
            .frame(width: frame.size.width, height: frame.size.height)
            .simultaneousGesture(swipe(width: frame.size.width))
            .animation(reduce ? nil : .easeOut(duration: 0.24), value: visible)
        }
        .onChange(of: enabled) { if !$0 { visible = false } }
    }

    private func swipe(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 18).onEnded { drag in
            let dx = drag.translation.width
            guard abs(dx) > 1.6 * abs(drag.translation.height) else { return }
            if visible && dx > 48 {
                visible = false
            } else if enabled && !visible && dx < -48 && drag.startLocation.x >= width - edge {
                visible = true
            }
        }
    }
}

private struct QueueContents: View {
    @EnvironmentObject private var player: Player
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var tracks = [Track]()
    let close: () -> Void

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    Text("播放队列 · \(tracks.count) 首")
                        .appFont(.headline).lineLimit(2).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Button {
                        withAnimation(reduce ? nil : .easeOut(duration: 0.18)) { locate(proxy) }
                    } label: {
                        Label("定位当前歌曲", systemImage: "scope").frame(width: 44, height: 44)
                    }
                    Button(action: close) {
                        Label("关闭播放队列", systemImage: "xmark").frame(width: 44, height: 44)
                    }.keyboardShortcut(.cancelAction)
                }
                .labelStyle(.iconOnly).padding(.leading, 16).padding(.trailing, 6).padding(.vertical, 6)
                Divider()
                List(tracks) { track in
                    let active = player.current?.id == track.id
                    row(track, active: active)
                        .listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 8))
                        .listRowBackground(active ? Color.accentInk.opacity(0.12) : Color.clear)
                }
                .listStyle(.plain)
                .onChange(of: tracks.isEmpty) { empty in
                    if empty { close() } else { locate(proxy) }
                }
            }
            .onAppear { tracks = player.queue.ids().compactMap { player.indexed[$0] } }
        }
    }

    private func locate(_ proxy: ScrollViewProxy) {
        if let id = player.current?.id { proxy.scrollTo(id, anchor: .center) }
    }

    private func row(_ track: Track, active: Bool) -> some View {
        HStack(spacing: 6) {
            Button {
                guard player.queue.select(id: track.id) else { return }
                player.choose(track.id, autoplay: true)
                close()
            } label: {
                HStack(spacing: 10) {
                    Artwork(track: track).frame(width: 42, height: 42)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: track.title).foregroundStyle(active ? Color.accentInk : .primary)
                        Text(verbatim: track.artist).appFont(.caption).foregroundStyle(.secondary)
                    }.lineLimit(1)
                    Spacer(minLength: 0)
                    if active { Image(systemName: "waveform").foregroundStyle(Color.accentInk) }
                }.frame(minHeight: 54).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : [])
            Button {
                player.removeFromQueue(track.id)
                tracks.removeAll { $0.id == track.id }
            } label: {
                Image(systemName: "minus.circle").frame(width: 44, height: 44)
                    .foregroundStyle(.secondary)
            }.buttonStyle(.borderless).accessibilityLabel("移出队列，\(track.title)")
        }
    }
}
