import SwiftUI

struct TrackSelection {
    var enabled = false
    private var all = false
    private var exceptions = Set<String>()

    func picked(_ id: String) -> Bool { all != exceptions.contains(id) }
    func count(_ total: Int) -> Int { all ? total - exceptions.count : exceptions.count }

    mutating func toggle(_ id: String) {
        if !exceptions.insert(id).inserted { exceptions.remove(id) }
    }

    mutating func toggleAll(_ total: Int) {
        all = count(total) != total
        exceptions.removeAll()
    }
}

struct SelectionBar: View {
    @EnvironmentObject private var player: Player
    @Binding var selection: TrackSelection
    let tracks: [Track]
    @State private var adding = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private func picked() -> [Track] { tracks.filter { selection.picked($0.id) } }
    private func close() {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.17)) { selection = TrackSelection() }
    }

    var body: some View {
        let n = selection.count(tracks.count)
        HStack(spacing: 0) {
            Button(action: close) { Label("取消多选", systemImage: "xmark").frame(width: 42, height: 44) }
            Text("已选 \(n) 首").appFont(.subheadline).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 2)
            Button { selection.toggleAll(tracks.count) } label: {
                Label(n == tracks.count ? "取消全选" : "全选", systemImage: "checklist").frame(width: 42, height: 44)
            }
            Group {
                Button {
                    let rows = picked()
                    guard let first = rows.first else { return }
                    player.start(first, in: rows)
                    close()
                } label: { Label("播放选中歌曲", systemImage: "play.fill").frame(width: 42, height: 44) }
                Button {
                    player.append(picked())
                    close()
                } label: { Label("选中歌曲加入队尾", systemImage: "text.append").frame(width: 42, height: 44) }
                Button { adding = true } label: {
                    Label("选中歌曲加入歌单", systemImage: "text.badge.plus").frame(width: 42, height: 44)
                }
            }.disabled(n == 0)
        }
        .labelStyle(.iconOnly)
        .padding(.horizontal, 6)
        .background(.regularMaterial)
        .sheet(isPresented: $adding, onDismiss: close) { PlaylistPicker(tracks: picked()) }
    }
}

struct SelectableTrack: View {
    @Binding var selection: TrackSelection
    let track: Track

    var body: some View {
        let checked = selection.picked(track.id)
        Button { selection.toggle(track.id) } label: {
            HStack(spacing: 12) {
                Artwork(track: track).frame(width: 48, height: 48)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: track.title).appFont(.headline)
                    Text(verbatim: track.artist + " · " + track.album).appFont(.subheadline).foregroundStyle(.secondary)
                }.lineLimit(1)
                Spacer()
                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(checked ? Color.accentColor : Color.secondary).frame(width: 38, height: 44)
            }.padding(.vertical, 4).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(checked ? .isSelected : [])
    }
}
