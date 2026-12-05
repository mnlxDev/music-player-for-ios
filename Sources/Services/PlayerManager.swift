import Foundation
import AVFoundation
import MediaPlayer
import UIKit

@MainActor
final class PlayerManager: ObservableObject {
    enum RepeatMode { case off, all, one }

    @Published private(set) var currentTrack: Track?
    @Published private(set) var currentArtwork: UIImage?
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published private(set) var isShuffling = false
    @Published private(set) var repeatMode: RepeatMode = .off

    private let player = AVPlayer()
    private var queue: [Track] = []
    private var order: [Int] = []
    private var position = 0
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var nowPlayingArtwork: MPMediaItemArtwork?

    init() {
        configureAudioSession()
        setupRemoteCommands()
        observeInterruptions()

        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            Task { @MainActor in self?.timeDidAdvance(time) }
        }
    }

    // MARK: - Iniciar reprodução

    /// Toca uma faixa dentro de uma lista (a fila passa a ser essa lista).
    func start(_ track: Track, in list: [Track]) {
        guard let index = list.firstIndex(where: { $0.id == track.id }) else { return }
        queue = list
        buildOrder(startingAt: index)
        if currentTrack?.id == track.id {
            play()
        } else {
            load(track, autoplay: true)
        }
    }

    func playAll(_ list: [Track], shuffled: Bool) {
        guard !list.isEmpty else { return }
        isShuffling = shuffled
        queue = list
        let startIndex = shuffled ? Int.random(in: 0..<list.count) : 0
        buildOrder(startingAt: startIndex)
        load(queue[order[position]], autoplay: true)
    }

    // MARK: - Controles

    func play() {
        guard currentTrack != nil else { return }
        player.play()
        isPlaying = true
        updateNowPlaying()
    }

    func pause() {
        player.pause()
        isPlaying = false
        updateNowPlaying()
    }

    func togglePlayPause() {
        isPlaying ? pause() : play()
    }

    func next(auto: Bool = false) {
        guard !queue.isEmpty else { return }

        if auto && repeatMode == .one {
            seek(to: 0)
            play()
            return
        }

        var newPosition = position + 1
        if newPosition >= order.count {
            if auto && repeatMode == .off {
                // Fim da fila: para na primeira faixa, pausado.
                position = 0
                load(queue[order[0]], autoplay: false)
                isPlaying = false
                return
            }
            newPosition = 0
        }
        position = newPosition
        load(queue[order[position]], autoplay: true)
    }

    func previous() {
        guard !queue.isEmpty else { return }

        // Depois de 3 segundos, "anterior" volta ao começo da faixa.
        if currentTime > 3 {
            seek(to: 0)
            return
        }
        position = position - 1 < 0 ? order.count - 1 : position - 1
        load(queue[order[position]], autoplay: true)
    }

    func seek(to time: TimeInterval) {
        let target = max(0, min(time, duration > 0 ? duration : time))
        currentTime = target
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600),
                    toleranceBefore: .zero,
                    toleranceAfter: .zero)
        updateNowPlaying()
    }

    func toggleShuffle() {
        isShuffling.toggle()
        guard let current = currentTrack,
              let index = queue.firstIndex(where: { $0.id == current.id }) else { return }
        buildOrder(startingAt: index)
    }

    func cycleRepeat() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    // MARK: - Interno

    private func buildOrder(startingAt index: Int) {
        if isShuffling {
            var rest = Array(queue.indices).filter { $0 != index }
            rest.shuffle()
            order = [index] + rest
            position = 0
        } else {
            order = Array(queue.indices)
            position = index
        }
    }

    private func load(_ track: Track, autoplay: Bool) {
        currentTrack = track
        currentArtwork = nil
        nowPlayingArtwork = nil
        currentTime = 0
        duration = track.duration

        let item = AVPlayerItem(url: track.url)

        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.next(auto: true) }
        }

        player.replaceCurrentItem(with: item)
        if autoplay {
            player.play()
            isPlaying = true
        }
        updateNowPlaying()

        Task { [weak self] in
            let image = await ArtworkLoader.shared.image(for: track)
            guard let self, self.currentTrack?.id == track.id else { return }
            self.currentArtwork = image
            if let image {
                self.nowPlayingArtwork = Self.makeArtwork(image)
            }
            self.updateNowPlaying()
        }
    }

    private func timeDidAdvance(_ time: CMTime) {
        let seconds = time.seconds
        guard seconds.isFinite else { return }
        currentTime = seconds

        if let item = player.currentItem {
            let itemDuration = item.duration.seconds
            if itemDuration.isFinite, itemDuration > 0, abs(itemDuration - duration) > 0.5 {
                duration = itemDuration
            }
        }
    }

    // MARK: - Sessão de áudio, tela de bloqueio e interrupções

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)
    }

    private func observeInterruptions() {
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let info = note.userInfo,
                  let rawType = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: rawType) else { return }

            var shouldResume = false
            if type == .ended, let rawOptions = info[AVAudioSessionInterruptionOptionKey] as? UInt {
                shouldResume = AVAudioSession.InterruptionOptions(rawValue: rawOptions).contains(.shouldResume)
            }

            Task { @MainActor in
                guard let self else { return }
                switch type {
                case .began:
                    self.isPlaying = false
                case .ended:
                    if shouldResume { self.play() }
                @unknown default:
                    break
                }
            }
        }
    }

    // Declarado como nonisolated para os callbacks do sistema não herdarem o MainActor.
    nonisolated private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.play() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            let position = event.positionTime
            Task { @MainActor in self?.seek(to: position) }
            return .success
        }
    }

    // Também nonisolated: o bloco do MPMediaItemArtwork roda fora da thread principal.
    nonisolated private static func makeArtwork(_ image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }

    private func updateNowPlaying() {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let nowPlayingArtwork {
            info[MPMediaItemPropertyArtwork] = nowPlayingArtwork
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
