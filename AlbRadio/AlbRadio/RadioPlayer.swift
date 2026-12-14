import Foundation
import AVFoundation
import MediaPlayer
import WidgetKit

/// The single audio player for AlbRadio. Plays the live stream with AVPlayer,
/// drives the lock screen / CarPlay via MPNowPlayingInfoCenter and
/// MPRemoteCommandCenter, and mirrors playback state to the shared
/// UserDefaults (and widgets) whenever it changes.
final class RadioPlayer: NSObject, ObservableObject {

    static let shared = RadioPlayer()

    /// How long the player may sit stalled (waiting to play) before a restart is attempted.
    private static let stallTimeout: TimeInterval = 15
    /// Delay before retrying after a playback error.
    private static let retryDelay: TimeInterval = 2

    private var player: AVPlayer?
    private var playerItem: AVPlayerItem?
    private var timeControlStatusObservation: NSKeyValueObservation?
    private var stallTimer: Timer?
    private var waitingSince: Date?
    private var retryWorkItem: DispatchWorkItem?
    private var wasPlayingBeforeInterruption = false
    /// True once the user has asked to play (so errors / stalls retry instead of giving up).
    private var playRequested = false
    /// Local mirror of the published playing state (AppState is @MainActor,
    /// so this class reads its own copy instead of crossing isolation).
    private var isPlaying = false

    private override init() {
        super.init()
        configureAudioSession()
        setupRemoteCommands()
        observeInterruptions()
        startStallWatchdog()
    }

    // MARK: - Public control

    func play() {
        playRequested = true
        configureAudioSession()
        ensurePlayer()
        setState(.buffering, isPlaying: true)
        player?.play()
        updateNowPlayingInfo()
    }

    func pause() {
        playRequested = false
        player?.pause()
        setState(.paused, isPlaying: false)
        updateNowPlayingInfo()
    }

    func toggle() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    // MARK: - Player setup

    private func ensurePlayer() {
        guard player == nil else { return }
        let item = AVPlayerItem(url: SharedConstants.streamURL)
        playerItem = item
        player = AVPlayer(playerItem: item)
        // Keep playing when the app is backgrounded / the screen locks.
        player?.automaticallyWaitsToMinimizeStalling = true

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerItemFailed(_:)),
            name: .AVPlayerItemFailedToPlayToEndTime,
            object: item
        )

        timeControlStatusObservation = player?.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            self?.timeControlStatusChanged(player.timeControlStatus)
        }
    }

    /// Recreates the player item from scratch (used for stall / error recovery).
    private func restartStream() {
        let wasRequested = playRequested
        teardownPlayer()
        guard wasRequested else { return }
        playRequested = true
        ensurePlayer()
        setState(.buffering, isPlaying: true)
        player?.play()
        updateNowPlayingInfo()
    }

    private func teardownPlayer() {
        retryWorkItem?.cancel()
        retryWorkItem = nil
        timeControlStatusObservation?.invalidate()
        timeControlStatusObservation = nil
        NotificationCenter.default.removeObserver(
            self,
            name: .AVPlayerItemFailedToPlayToEndTime,
            object: playerItem
        )
        player?.pause()
        player = nil
        playerItem = nil
        waitingSince = nil
    }

    // MARK: - Audio session

    func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            // Playback can still be attempted; the failure is not fatal here.
            print("AlbRadio: failed to configure audio session: \(error)")
        }
    }

    private func observeInterruptions() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
    }

    @objc private func handleInterruption(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }

        switch type {
        case .began:
            // A phone call (or similar) started: pause and remember to resume.
            wasPlayingBeforeInterruption = isPlaying
            if wasPlayingBeforeInterruption {
                player?.pause()
                setState(.paused, isPlaying: false)
                updateNowPlayingInfo()
            }
        case .ended:
            guard let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt else { return }
            let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
            if options.contains(.shouldResume), wasPlayingBeforeInterruption {
                play()
            }
            wasPlayingBeforeInterruption = false
        @unknown default:
            break
        }
    }

    // MARK: - Playback status

    private func timeControlStatusChanged(_ status: AVPlayer.TimeControlStatus) {
        switch status {
        case .playing:
            waitingSince = nil
            setState(.playing, isPlaying: true)
            updateNowPlayingInfo()
        case .paused:
            waitingSince = nil
            // Only report paused when the user (or an interruption) paused;
            // a stall reports .waitingToPlayAtSpecifiedRate, not .paused.
            if !playRequested {
                setState(.paused, isPlaying: false)
                updateNowPlayingInfo()
            }
        case .waitingToPlayAtSpecifiedRate:
            if waitingSince == nil { waitingSince = Date() }
            if playRequested {
                setState(.buffering, isPlaying: true)
                updateNowPlayingInfo()
            }
        @unknown default:
            break
        }
    }

    @objc private func playerItemFailed(_ notification: Notification) {
        guard playRequested else { return }
        setState(.error, isPlaying: true)
        scheduleRetry()
    }

    private func scheduleRetry() {
        retryWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.restartStream()
        }
        retryWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.retryDelay, execute: workItem)
    }

    /// Basic stall watchdog: if the player has been waiting to play for
    /// longer than `stallTimeout` while playback was requested, restart the stream.
    private func startStallWatchdog() {
        stallTimer?.invalidate()
        stallTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            guard let self else { return }
            guard self.playRequested,
                  let waitingSince = self.waitingSince,
                  Date().timeIntervalSince(waitingSince) >= Self.stallTimeout else { return }
            self.restartStream()
        }
    }

    // MARK: - Shared state + widgets

    private func setState(_ state: PlaybackState, isPlaying: Bool) {
        self.isPlaying = isPlaying
        Task { @MainActor in
            AppState.shared.update(isPlaying: isPlaying, state: state)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // MARK: - Lock screen / CarPlay

    private func setupRemoteCommands() {
        let commandCenter = MPRemoteCommandCenter.shared()
        commandCenter.playCommand.isEnabled = true
        commandCenter.playCommand.addTarget { [weak self] _ in
            self?.play()
            return .success
        }
        commandCenter.pauseCommand.isEnabled = true
        commandCenter.pauseCommand.addTarget { [weak self] _ in
            self?.pause()
            return .success
        }
        commandCenter.togglePlayPauseCommand.isEnabled = true
        commandCenter.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.toggle()
            return .success
        }
    }

    /// Updates the lock screen / CarPlay Now Playing info.
    /// Artwork is always the station logo — never song art.
    /// The song is read from the shared store (already uppercased by the poller).
    func updateNowPlayingInfo() {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: SharedStore.npText,
            MPMediaItemPropertyArtist: "AlbRadio",
            MPNowPlayingInfoPropertyIsLiveStream: true,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let logo = UIImage(named: "Logo") {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: logo.size) { _ in logo }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
