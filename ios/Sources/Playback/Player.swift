import SwiftUI
import AVFoundation
import WaveCore

@MainActor
final class Player: ObservableObject {
    let engine = AVPlayer()
    let queue = WaveCore.Queue()
    let files = MusicFiles()
    let remote = SystemPlayback()
    let clock = PlayClock()
    var source: PlayingFile?
    var event: NSObjectProtocol?
    var status: NSKeyValueObservation?
    var timeControl: NSKeyValueObservation?
    var resumeAfterInterruption = false
    var visit = PlayVisit()
    private(set) var ready = false
    private var active = false
    private var lyricsVisible = false
    @Published private(set) var readingLyrics = false
    private var lyricRequest: Task<Void, Never>?

    @Published private(set) var listening = ListeningData()
    private var bySyncId = [String: Track]()
    @Published private(set) var tracks = [Track]()
    @Published private(set) var indexed = [String: Track]()
    @Published var current: Track?
    @Published var playing = false
    @Published var loading = true
    @Published var miniSheet = false
    @Published var error: String?
    @Published var lyrics = Lyrics.companion.parse(raw: "")
    @Published var palette = UserDefaults.standard.string(forKey: "colors") ?? ""

    init() {
        remote.bind(to: self)
        timeControl = engine.observe(\.timeControlStatus, options: [.new]) { [weak self] engine, change in
            let item = engine.currentItem
            let started = change.newValue == .playing
            let date = Date()
            let zone = TimeZone.current
            Task { @MainActor in
                guard let self, self.engine.currentItem === item else { return }
                let status = self.engine.timeControlStatus
                self.playing = status != .paused
                self.clock.observe(self.engine, visible: self.active && self.playing)
                if item != nil, let id = self.current?.syncId, self.visit.started(playing: started) {
                    self.change(.played(id, date, zone))
                }
                if !self.playing { self.capturePosition() }
                self.publish()
            }
        }
        Task {
            defer { loading = false }
            do {
                let (saved, state) = try await files.load()
                index(saved)
                do { listening = try await files.listeningData() }
                catch { self.error = "无法读取歌单和收听记录，原记录已保留。" }
                ready = true
                let valid = state.order.filter { indexed[$0] != nil }
                _ = queue.setMode(value: state.mode)
                if queue.replace(ids: valid, start: state.current), let track = indexed[state.current] {
                    current = track
                    clock.position = max(0, min(track.duration, state.position))
                }
            } catch { self.error = "无法读取音乐库。" }
        }
    }

    private func index(_ values: [Track]) {
        bySyncId.removeAll(keepingCapacity: true)
        for track in values {
            if let id = track.syncId { bySyncId[id] = track }
        }
        tracks = values
        indexed = Dictionary(values.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func resolve(_ ids: [String]) -> [Track] {
        ids.compactMap { bySyncId[$0] }
    }

    func setActive(_ value: Bool) {
        active = value
        clock.observe(engine, visible: active && playing)
        if !active { save() }
    }

    func change(_ edit: ListeningEdit, success: @escaping () -> Void = {}) {
        Task { await updateListening(edit, success: success) }
    }

    private func updateListening(_ edit: ListeningEdit, success: () -> Void = {}) async {
        if case let .played(id, _, _) = edit, bySyncId[id] == nil { return }
        do {
            listening = try await files.update(edit)
            success()
        }
        catch let problem as ListeningError { error = problem.errorDescription }
        catch { self.error = "歌单或收听记录保存失败，原记录已保留。" }
    }

    func add(_ urls: [URL]) {
        guard ready, !loading else { return }
        loading = true
        Task {
            defer { loading = false }
            var next = tracks
            var positions = Dictionary(next.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a })
            var skipped = 0
            for url in urls {
                guard var value = try? await Track.read(url) else { skipped += 1; continue }
                if let old = positions[value.id] {
                    value.favorite = next[old].favorite
                    value.syncId = next[old].syncId
                    value.modifiedAt = next[old].modifiedAt
                    next[old] = value
                } else {
                    positions[value.id] = next.count
                    next.append(value)
                }
            }
            do {
                try await files.write(next)
                index(next)
                if let id = current?.id { current = indexed[id] }
                if skipped > 0 { error = "\(skipped) 个文件无法播放，已跳过。" }
            } catch { self.error = "文件信息保存失败。" }
        }
    }

    func edit(_ track: Track, remove: Bool = false) {
        guard !loading, let position = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        loading = true
        Task {
            defer { loading = false }
            var next = tracks
            if remove { next.remove(at: position) }
            else {
                next[position].favorite.toggle()
                next[position].modifiedAt = millisecondsNow()
            }
            do {
                try await files.write(next)
                index(next)
                if remove {
                    queue.remove(id: track.id)
                    if current?.id == track.id { choose(queue.current, autoplay: playing) }
                    save()
                    if let id = track.syncId { await updateListening(.forgetTrack(id)) }
                    await files.detach(track.id)
                } else if current?.id == track.id { current = indexed[track.id] }
            } catch { self.error = "音乐库更新失败。" }
        }
    }

    func showLyrics(_ visible: Bool) {
        guard lyricsVisible != visible else { return }
        lyricsVisible = visible
        readLyrics()
    }

    func readLyrics() {
        lyricRequest?.cancel()
        readingLyrics = false
        if !lyrics.lines.isEmpty { lyrics = Lyrics.companion.parse(raw: "") }
        guard lyricsVisible, let id = current?.id else { return }
        readingLyrics = true
        lyricRequest = Task {
            let text = await files.lyrics(id)
            guard !Task.isCancelled && id == current?.id else { return }
            lyrics = Lyrics.companion.parse(raw: text)
            readingLyrics = false
        }
    }

    func attachLyrics(_ url: URL, to id: String) {
        guard indexed[id] != nil else { return }
        Task {
            do {
                _ = try await files.attach(url, to: id)
                if id == current?.id && lyricsVisible { readLyrics() }
            } catch { self.error = "请导入不超过 512 KiB 的 UTF-8 歌词。" }
        }
    }

    func apply(_ item: Plugin) {
        palette = item.content
        UserDefaults.standard.set(item.content, forKey: "colors")
        error = "已应用「\(item.name)」歌词配色。"
    }
}
