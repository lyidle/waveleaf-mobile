import SwiftUI
import AVFoundation
import WaveCore

@MainActor
final class PlayClock: ObservableObject {
    @Published var position: Int64 = 0
    private var token: Any?

    func observe(_ engine: AVPlayer, visible: Bool) {
        guard visible != (token != nil) else { return }
        if let token { engine.removeTimeObserver(token); self.token = nil }
        guard visible else { return }
        token = engine.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 4), queue: .main) { [weak self] time in
            guard time.seconds.isFinite else { return }
            Task { @MainActor in self?.position = Int64(max(0, time.seconds) * 1000) }
        }
    }
}

extension Player {
    func start(_ track: Track, in list: [Track]) {
        guard queue.replace(ids: list.map(\.id), start: track.id) else { return }
        choose(track.id, autoplay: true)
    }

    func removeFromQueue(_ id: String) {
        let wasCurrent = current?.id == id
        queue.remove(id: id)
        if wasCurrent {
            choose(queue.current, autoplay: playing)
            // A prepared item is already persisted by choose. Empty or unavailable queues still need saving.
            if engine.currentItem != nil { return }
        } else {
            objectWillChange.send()
        }
        save()
    }

    func choose(_ id: String, autoplay: Bool, at position: Int64 = 0) {
        engine.pause()
        visit = PlayVisit()
        status = nil
        if let event { NotificationCenter.default.removeObserver(event); self.event = nil }
        engine.replaceCurrentItem(with: nil)
        source = nil
        current = indexed[id]
        clock.position = position
        readLyrics()
        guard let current else { miniSheet = false; remote.clear(); return }
        do {
            let file = try PlayingFile(current)
            source = file
            let item = AVPlayerItem(url: file.url)
            item.preferredForwardBufferDuration = 2
            status = item.observe(\.status, options: [.new]) { [weak self] item, _ in
                Task { @MainActor in
                    guard let self, self.engine.currentItem === item, item.status == .failed else { return }
                    self.error = "无法播放，请检查文件是否仍然可用，或重新导入。"
                    self.pause()
                }
            }
            event = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime,
                        object: item, queue: .main) { [weak self] note in
                Task { @MainActor in
                    guard let self, let ended = note.object as? AVPlayerItem, self.engine.currentItem === ended else { return }
                    self.next(true, ended: true)
                }
            }
            engine.replaceCurrentItem(with: item)
            if position > 0 { seek(position) }
            if autoplay { beginPlayback() }
            save()
        } catch { self.error = "音乐文件无法访问，请重新导入。"; remote.clear() }
    }

    func play() {
        guard let current else { return }
        if engine.currentItem == nil || engine.currentItem?.status == .failed {
            choose(current.id, autoplay: true, at: clock.position)
            return
        }
        beginPlayback()
    }

    private func beginPlayback() {
        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playback, mode: .default)
            try audio.setActive(true)
            engine.play()
        } catch { self.error = "无法取得系统音频播放权限。" }
    }

    func pause() {
        engine.pause()
        clock.position = position
        save()
    }
    func toggle() { if playing { pause() } else { play() } }

    func next(_ forward: Bool, ended: Bool = false) {
        guard let id = queue.advance(forward: forward, ended: ended) else {
            if ended {
                pause()
                seek(0)
                visit = PlayVisit()
            }
            return
        }
        if ended && id == current?.id {
            visit = PlayVisit()
            seek(0)
            play()
        } else {
            choose(id, autoplay: true)
        }
    }

    func setMode(_ mode: String) {
        if queue.setMode(value: mode) { objectWillChange.send(); save() }
    }

    func enqueue(_ track: Track, next: Bool) {
        if next { queue.insertNext(id: track.id) } else { queue.append(id: track.id) }
        if current == nil { current = track; readLyrics() }
        objectWillChange.send()
        save()
    }

    func append(_ tracks: [Track]) {
        guard let first = tracks.first else { return }
        queue.appendAll(ids: tracks.map(\.id))
        if current == nil { current = first; readLyrics() }
        objectWillChange.send()
        save()
    }

    func seek(_ milliseconds: Int64) {
        let value = max(0, min(milliseconds, current?.duration ?? 0))
        clock.position = value
        guard engine.currentItem != nil else { save(); return }
        engine.seek(to: CMTime(value: value, timescale: 1000),
                    toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] finished in
            if finished { Task { @MainActor in self?.publish(); self?.save() } }
        }
    }

    func capturePosition() { clock.position = position }

    private var position: Int64 {
        let seconds = engine.currentTime().seconds
        return engine.currentItem != nil && seconds.isFinite ? Int64(max(0, seconds) * 1000) : clock.position
    }

    func save() {
        guard ready else { return }
        let state = QueueSnapshot(order: queue.ids(), current: queue.current, mode: queue.mode, position: position)
        Task {
            do { try await files.persist(state) }
            catch { self.error = "播放进度未能保存。" }
        }
    }

    func publish() {
        guard let current else { remote.clear(); return }
        remote.update(current, position: position, rate: engine.rate)
    }
}
