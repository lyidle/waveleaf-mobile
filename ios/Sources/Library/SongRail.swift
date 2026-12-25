import SwiftUI

struct SongRail: View {
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var expanded = false
    @State private var active: String?
    let jumps: [SongJump]
    let jump: (String) -> Void

    var body: some View {
        GeometryReader { frame in
            let height = min(CGFloat(jumps.count) * 22, max(1, frame.size.height - 52))
            if frame.size.height >= 92 {
                VStack(spacing: 0) {
                    Button {
                        withAnimation(reduce ? nil : .easeInOut(duration: 0.18)) { expanded.toggle() }
                    } label: {
                        Image(systemName: expanded ? "chevron.right" : "textformat.abc")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(width: 36, height: 44).contentShape(Rectangle())
                    }.accessibilityLabel(expanded ? "收起首字母索引" : "展开首字母索引")
                    if expanded {
                        letters(height: height)
                            .transition(reduce ? .identity : .opacity.combined(with: .move(edge: .trailing)))
                    }
                }
                .foregroundStyle(Color.accentInk)
                .background(Color(uiColor: .secondarySystemBackground), in: Capsule())
                .frame(maxHeight: .infinity)
            }
        }.frame(width: 36).padding(.trailing, 8)
    }

    private func letters(height: CGFloat) -> some View {
        let step = height / CGFloat(jumps.count)
        let stride = max(1, Int(ceil(13 / step)))
        return VStack(spacing: 0) {
            ForEach(jumps.indices, id: \.self) { index in
                let target = jumps[index]
                Text(index.isMultiple(of: stride) ? target.id : "")
                    .font(.system(size: 11, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: 36, height: step)
                    .accessibilityLabel(target.id)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { jump(target.trackID) }
                    .overlay(alignment: .trailing) {
                        if active == target.id {
                            Text(target.id).font(.headline).foregroundStyle(.white)
                                .frame(width: 50, height: 50).background(Color.indigo, in: Circle())
                                .offset(x: -44).allowsHitTesting(false)
                        }
                    }
            }
        }
        .frame(height: height)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { drag in
                let index = max(0, min(jumps.count - 1, Int(drag.location.y / step)))
                let target = jumps[index]
                if active != target.id {
                    active = target.id
                    jump(target.trackID)
                }
            }
            .onEnded { _ in active = nil })
        .padding(.bottom, 8)
    }
}
