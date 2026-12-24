import SwiftUI

struct StatisticsSheet: View {
    @EnvironmentObject private var player: Player
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var period = ListeningPeriod.week
    @State private var today = LocalDay()

    var body: some View {
        let counts = player.listening.counts ?? PlayCounts()
        let stats = counts.summary(period, tracks: player.tracks, today: today)
        NavigationStack {
            List {
                Segments("统计范围", ListeningPeriod.allCases.map { ($0, $0.rawValue) }, selection: $period)
                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                Section {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110))], spacing: 18) {
                        metric("播放次数", stats.total)
                        metric("歌曲", stats.songs)
                        metric("歌手", stats.artists)
                        metric("专辑", stats.albums)
                    }.padding(.vertical, 8)
                } footer: {
                    Text("按本地日期统计，暂停后继续播放不重复计数。")
                }
                if stats.top.isEmpty {
                    Text("这段时间还没有收听记录").foregroundStyle(.secondary)
                } else {
                    Section("常听歌曲") {
                        ForEach(stats.top) { row in
                            Button {
                                player.start(row.track, in: stats.top.map(\.track))
                                dismiss()
                            } label: {
                                HStack(spacing: 10) {
                                    Artwork(track: row.track).frame(width: 44, height: 44)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(verbatim: row.track.title).appFont(.headline)
                                            .foregroundStyle(player.current?.id == row.track.id ? Color.accentInk : .primary)
                                        Text(verbatim: row.track.artist).appFont(.subheadline).foregroundStyle(.secondary)
                                    }.lineLimit(1)
                                    Spacer(minLength: 0)
                                    Text("\(row.plays) 次").appFont(.footnote).foregroundStyle(.secondary)
                                }.contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
            .animation(reduce ? nil : .easeInOut(duration: 0.16), value: period)
            .appNavigationTitle("收听统计").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("完成") { dismiss() } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in today = LocalDay() }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in today = LocalDay() }
        }
    }

    private func metric(_ title: String, _ value: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(value)").appFont(.title2).bold().foregroundStyle(Color.accentInk)
            Text(title).appFont(.subheadline).foregroundStyle(.secondary)
        }.accessibilityElement(children: .combine)
    }
}
