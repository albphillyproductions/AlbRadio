import AppIntents
import Foundation

/// Runs when the user taps the widget's play/pause button.
/// The widget never plays audio itself — it only signals the main app:
/// it sets the shared `toggleRequested` flag (with a timestamp) in the
/// App Group UserDefaults, then opens the app, which reads the flag and
/// toggles playback.
struct TogglePlayIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Playback"

    /// Open the main app after the intent runs, so it can act on the flag.
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: albRadioAppGroup)
        defaults?.set(true, forKey: "toggleRequested")
        defaults?.set(Date().timeIntervalSince1970, forKey: "toggleRequestedAt")
        return .result()
    }
}
