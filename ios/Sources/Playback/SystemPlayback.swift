import Foundation
import AVFoundation
import MediaPlayer

@MainActor
final class SystemPlayback {
    private var targets: [(MPRemoteCommand, Any)] = []
    private var observers: [NSObjectProtocol] = []

    deinit {
        for (command, token) in targets { command.removeTarget(token) }
        for token in observers { NotificationCenter.default.removeObserver(token) }
    }

    func bind(to player: Player) {
        let commands = MPRemoteCommandCenter.shared()
        func handle(_ command: MPRemoteCommand, _ operation: @escaping @MainActor (Player) -> Void) {
            let target = command.addTarget { [weak player] _ in
                guard let player else { return .noSuchContent }
                Task { @MainActor in operation(player) }
                return .success
            }
            targets.append((command, target))
        }
        handle(commands.playCommand) { $0.play() }
        handle(commands.pauseCommand) { $0.pause() }
        handle(commands.togglePlayPauseCommand) { $0.toggle() }
        handle(commands.previousTrackCommand) { $0.next(false) }
        handle(commands.nextTrackCommand) { $0.next(true) }
        let seek = commands.changePlaybackPositionCommand
        let target = seek.addTarget { [weak player] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            let position = event.positionTime
            guard position.isFinite && (0...31_536_000).contains(position) else { return .commandFailed }
            Task { @MainActor in player?.seek(Int64(position * 1000)) }
            return .success
        }
        targets.append((seek, target))
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil,
                                             queue: .main) { [weak player] note in
            guard let value = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt else { return }
            let options = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            Task { @MainActor in
                guard let player else { return }
                if value == AVAudioSession.InterruptionType.began.rawValue {
                    player.resumeAfterInterruption = player.playing
                    player.pause()
                } else if player.resumeAfterInterruption {
                    player.resumeAfterInterruption = false
                    if AVAudioSession.InterruptionOptions(rawValue: options).contains(.shouldResume) { player.play() }
                }
            }
        })
        observers.append(center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil,
                                             queue: .main) { [weak player] note in
            let value = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            if value == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                Task { @MainActor in player?.pause() }
            }
        })
    }

    func update(_ track: Track, position: Int64, rate: Float) {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: Double(track.duration) / 1000,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: Double(position) / 1000,
            MPNowPlayingInfoPropertyPlaybackRate: rate
        ]
    }

    func clear() { MPNowPlayingInfoCenter.default().nowPlayingInfo = nil }
}
