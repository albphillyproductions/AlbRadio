import Foundation
import Combine

/// Shared constants for AlbRadio — app target, widgets and intents all use these.
enum SharedConstants {
    /// App Group shared by the app, widgets and intents.
    static let appGroupID = "group.com.albphilly.albradio"

    /// Live stream URL.
    static let streamURLString = "https://radio.albphilly.com/listen/albradio/radio.mp3"
    static var streamURL: URL { URL(string: streamURLString)! }

    /// Now Playing API URL.
    static let nowPlayingAPIURLString = "https://radio.albphilly.com/api/nowplaying/albradio"
    static var nowPlayingAPIURL: URL { URL(string: nowPlayingAPIURLString)! }

    /// Fallback song text shown when the API has nothing to report.
    static let fallbackSongText = "AlbRadio"

    /// How often (seconds) the Now Playing API is polled.
    static let nowPlayingPollInterval: TimeInterval = 15

    /// A widget toggle request is only honoured this long after it was made.
    static let toggleRequestValidity: TimeInterval = 60
}

/// The exact UserDefaults keys shared through the App Group suite.
/// These strings must never change — the widgets rely on them too.
enum SharedKeys {
    static let isPlaying = "isPlaying"
    static let npText = "npText"
    /// "playing", "paused", "buffering" or "error"
    static let state = "state"
    static let toggleRequested = "toggleRequested"
    static let toggleRequestedAt = "toggleRequestedAt"
}

/// Playback state values stored under `SharedKeys.state`.
enum PlaybackState: String {
    case playing
    case paused
    case buffering
    case error
}

/// Thin wrapper around the App Group shared UserDefaults.
enum SharedStore {
    static var defaults: UserDefaults? {
        UserDefaults(suiteName: SharedConstants.appGroupID)
    }

    static var isPlaying: Bool {
        get { defaults?.bool(forKey: SharedKeys.isPlaying) ?? false }
        set { defaults?.set(newValue, forKey: SharedKeys.isPlaying) }
    }

    static var npText: String {
        get { defaults?.string(forKey: SharedKeys.npText) ?? SharedConstants.fallbackSongText }
        set { defaults?.set(newValue, forKey: SharedKeys.npText) }
    }

    static var state: String {
        get { defaults?.string(forKey: SharedKeys.state) ?? PlaybackState.paused.rawValue }
        set { defaults?.set(newValue, forKey: SharedKeys.state) }
    }

    /// Writes the whole playback snapshot in one place so the app and
    /// widgets can never disagree about it.
    static func writePlayback(isPlaying: Bool, npText: String, state: PlaybackState) {
        defaults?.set(isPlaying, forKey: SharedKeys.isPlaying)
        defaults?.set(npText, forKey: SharedKeys.npText)
        defaults?.set(state.rawValue, forKey: SharedKeys.state)
    }

    /// Returns true if the widget asked for a toggle within the last
    /// 60 seconds, and clears the request so it is only honoured once.
    static func consumeToggleRequest() -> Bool {
        guard let defaults else { return false }
        guard defaults.bool(forKey: SharedKeys.toggleRequested) else { return false }
        let requestedAt = defaults.double(forKey: SharedKeys.toggleRequestedAt)
        defaults.set(false, forKey: SharedKeys.toggleRequested)
        guard requestedAt > 0 else { return false }
        return Date().timeIntervalSince1970 - requestedAt <= SharedConstants.toggleRequestValidity
    }
}

/// Observable playback state the SwiftUI views observe.
/// Kept in sync with the shared UserDefaults by RadioPlayer / NowPlayingService.
@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()

    @Published var isPlaying: Bool = false
    @Published var npText: String = SharedConstants.fallbackSongText
    @Published var state: PlaybackState = .paused

    private init() {
        isPlaying = SharedStore.isPlaying
        npText = SharedStore.npText
        if let saved = PlaybackState(rawValue: SharedStore.state) {
            state = saved
        }
    }

    /// Updates the published state and mirrors it to the shared store.
    func update(isPlaying: Bool, npText: String? = nil, state: PlaybackState? = nil) {
        self.isPlaying = isPlaying
        if let npText { self.npText = npText }
        if let state { self.state = state }
        SharedStore.writePlayback(
            isPlaying: self.isPlaying,
            npText: self.npText,
            state: self.state
        )
    }

    /// Updates only the song text (used by the Now Playing poller).
    func updateSongText(_ text: String) {
        npText = text
        SharedStore.npText = text
    }
}
