import Foundation
import AVFoundation
import MediaPlayer
import Combine
import UIKit

@MainActor
final class AudioPlayerManager: ObservableObject {
    @Published var currentTrack: Track?
    @Published var queue: [Track] = []
    @Published var currentIndex: Int = 0
    @Published var isPlaying: Bool = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var isShuffleEnabled: Bool = false
    @Published var repeatMode: RepeatMode = .off
    @Published var playbackRate: Float = 1.0
    @Published var sleepTimerRemaining: TimeInterval? = nil
    @Published var recentlyPlayed: [Track] = []
    @Published var selectedEQPreset: String = "Regional Mexicano"

    nonisolated static let eqPresets: [String] = [
        "Regional Mexicano",
        "Bass Booster",
        "Apple Digital Master",
        "Acústico",
        "Noche",
        "Plano"
    ]

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var sleepTimer: Timer?
    private var originalQueue: [Track] = []

    init() {
        configureAudioSession()
        configureRemoteCommands()
    }

    deinit {
        if let observer = endObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            print("AudioSession error: \(error)")
        }
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.isEnabled = true
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.resume() }
            return .success
        }

        center.pauseCommand.isEnabled = true
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }

        center.togglePlayPauseCommand.isEnabled = true
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }

        center.nextTrackCommand.isEnabled = true
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.nextTrack() }
            return .success
        }

        center.previousTrackCommand.isEnabled = true
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previousTrack() }
            return .success
        }

        center.changePlaybackPositionCommand.isEnabled = true
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let posEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            Task { @MainActor in self?.seek(to: posEvent.positionTime) }
            return .success
        }
    }

    func play(track: Track, in list: [Track]? = nil) {
        if let list = list, !list.isEmpty {
            originalQueue = list
            if isShuffleEnabled {
                var shuffled = list.filter { $0.id != track.id }.shuffled()
                shuffled.insert(track, at: 0)
                queue = shuffled
                currentIndex = 0
            } else {
                queue = list
                currentIndex = list.firstIndex(where: { $0.id == track.id }) ?? 0
            }
        } else if let existingIndex = queue.firstIndex(where: { $0.id == track.id }) {
            currentIndex = existingIndex
        } else {
            originalQueue = [track]
            queue = [track]
            currentIndex = 0
        }

        startPlayingCurrentTrack()
    }

    func playAll(_ list: [Track], shuffled: Bool = false) {
        guard !list.isEmpty else { return }
        originalQueue = list
        isShuffleEnabled = shuffled
        queue = shuffled ? list.shuffled() : list
        currentIndex = 0
        startPlayingCurrentTrack()
    }

    private func startPlayingCurrentTrack() {
        guard queue.indices.contains(currentIndex) else { return }
        let track = queue[currentIndex]
        guard let url = track.playbackURL else { return }

        cleanupCurrentPlayer()
        configureAudioSession()

        let item = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: item)
        self.player = newPlayer
        self.currentTrack = track
        self.currentTime = 0
        self.duration = track.duration
        recentlyPlayed.removeAll { $0.title == track.title && $0.artist == track.artist }
        recentlyPlayed.insert(track, at: 0)
        if recentlyPlayed.count > 20 {
            recentlyPlayed = Array(recentlyPlayed.prefix(20))
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleTrackEnded()
            }
        }

        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = newPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self = self else { return }
                let secs = CMTimeGetSeconds(time)
                if secs.isFinite && secs >= 0 {
                    self.currentTime = secs
                }
                if let itemDur = self.player?.currentItem?.duration {
                    let durSecs = CMTimeGetSeconds(itemDur)
                    if durSecs.isFinite && durSecs > 0 {
                        self.duration = durSecs
                    }
                }
                self.updateNowPlayingElapsed()
            }
        }

        newPlayer.play()
        if !track.isStream {
            newPlayer.rate = playbackRate
        }
        isPlaying = true
        updateNowPlayingInfo()
    }

    private func cleanupCurrentPlayer() {
        if let observer = timeObserver, let existingPlayer = player {
            existingPlayer.removeTimeObserver(observer)
            timeObserver = nil
        }
        if let endObs = endObserver {
            NotificationCenter.default.removeObserver(endObs)
            endObserver = nil
        }
        player?.pause()
        player = nil
    }

    func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
        updateNowPlayingElapsed()
    }

    func resume() {
        guard let player = player else {
            if !queue.isEmpty { startPlayingCurrentTrack() }
            return
        }
        configureAudioSession()
        player.play()
        if let track = currentTrack, !track.isStream {
            player.rate = playbackRate
        }
        isPlaying = true
        updateNowPlayingElapsed()
    }

    func nextTrack() {
        guard !queue.isEmpty else { return }
        if currentIndex + 1 < queue.count {
            currentIndex += 1
            startPlayingCurrentTrack()
        } else if repeatMode == .all {
            currentIndex = 0
            startPlayingCurrentTrack()
        } else {
            pause()
            seek(to: 0)
        }
    }

    func previousTrack() {
        guard !queue.isEmpty else { return }
        if currentTime > 3.0 && !(currentTrack?.isStream ?? false) {
            seek(to: 0)
            return
        }
        if currentIndex > 0 {
            currentIndex -= 1
            startPlayingCurrentTrack()
        } else if repeatMode == .all {
            currentIndex = queue.count - 1
            startPlayingCurrentTrack()
        } else {
            seek(to: 0)
        }
    }

    func seek(to time: TimeInterval) {
        guard let player = player, !(currentTrack?.isStream ?? true) else { return }
        let clamped = max(0, min(time, duration))
        let cmTime = CMTime(seconds: clamped, preferredTimescale: 600)
        player.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = clamped
        updateNowPlayingElapsed()
    }

    func toggleShuffle() {
        isShuffleEnabled.toggle()
        guard let current = currentTrack else { return }
        if isShuffleEnabled {
            var rest = originalQueue.filter { $0.id != current.id }.shuffled()
            rest.insert(current, at: 0)
            queue = rest
            currentIndex = 0
        } else {
            queue = originalQueue
            currentIndex = queue.firstIndex(where: { $0.id == current.id }) ?? 0
        }
    }

    func cycleRepeatMode() {
        repeatMode = repeatMode.next
    }

    func setPlaybackRate(_ rate: Float) {
        playbackRate = rate
        if isPlaying, let track = currentTrack, !track.isStream {
            player?.rate = rate
        }
        updateNowPlayingElapsed()
    }

    func setSleepTimer(minutes: Int?) {
        sleepTimer?.invalidate()
        sleepTimer = nil

        guard let minutes = minutes, minutes > 0 else {
            sleepTimerRemaining = nil
            return
        }

        sleepTimerRemaining = TimeInterval(minutes * 60)
        sleepTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self, let remaining = self.sleepTimerRemaining else { return }
                if remaining <= 1 {
                    self.pause()
                    self.sleepTimer?.invalidate()
                    self.sleepTimer = nil
                    self.sleepTimerRemaining = nil
                } else {
                    self.sleepTimerRemaining = remaining - 1
                }
            }
        }
    }

    private func handleTrackEnded() {
        if repeatMode == .one {
            seek(to: 0)
            resume()
        } else {
            nextTrack()
        }
    }

    private func updateNowPlayingInfo() {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? Double(playbackRate) : 0.0,
            MPNowPlayingInfoPropertyIsLiveStream: track.isStream
        ]

        if !track.isStream && duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }

        if let artURL = track.localArtworkURL,
           let data = try? Data(contentsOf: artURL),
           let image = UIImage(data: data) {
            let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            info[MPMediaItemPropertyArtwork] = artwork
            MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        } else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = info
            if let remoteURL = track.remoteArtworkURL {
                let trackId = track.id
                Task {
                    if let (data, _) = try? await URLSession.shared.data(from: remoteURL),
                       let image = UIImage(data: data),
                       self.currentTrack?.id == trackId {
                        var updated = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? info
                        updated[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
                        MPNowPlayingInfoCenter.default().nowPlayingInfo = updated
                    }
                }
            }
        }
    }

    private func updateNowPlayingElapsed() {
        guard var info = MPNowPlayingInfoCenter.default().nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? Double(playbackRate) : 0.0
        if let track = currentTrack, !track.isStream, duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
