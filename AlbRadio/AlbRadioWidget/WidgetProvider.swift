import WidgetKit
import SwiftUI

/// Shared App Group suite the main app and the widget both read/write.
/// The main app writes `isPlaying`, `npText` and `state` whenever the
/// playback state or the song changes, and calls
/// `WidgetCenter.shared.reloadAllTimelines()` so the widget refreshes.
let albRadioAppGroup = "group.com.albphilly.albradio"

/// One timeline entry: the playback state, the song, and the background
/// choice the user picked for this widget.
struct WidgetEntry: TimelineEntry {
    let date: Date
    let isPlaying: Bool
    let npText: String
    let background: WidgetBackground
}

/// Reads the shared App Group UserDefaults and produces timeline entries.
/// The widget never polls the Now Playing API — the main app owns that
/// and triggers timeline reloads when the state or the song changes.
struct WidgetProvider: AppIntentTimelineProvider {
    typealias Entry = WidgetEntry
    typealias Intent = AlbRadioConfigurationIntent

    /// The background choice for the placeholder (widget gallery preview).
    private var placeholderBackground: WidgetBackground { .dark }

    func placeholder(in context: Context) -> WidgetEntry {
        WidgetEntry(
            date: Date(),
            isPlaying: false,
            npText: "AlbRadio",
            background: placeholderBackground
        )
    }

    func snapshot(for configuration: AlbRadioConfigurationIntent, in context: Context) async -> WidgetEntry {
        entry(for: configuration, date: Date())
    }

    func timeline(for configuration: AlbRadioConfigurationIntent, in context: Context) async -> Timeline<WidgetEntry> {
        let entry = entry(for: configuration, date: Date())
        // The main app reloads timelines on every state/song change, so a
        // long refresh interval is fine as a fallback.
        let nextRefresh = Date().addingTimeInterval(15 * 60)
        return Timeline(entries: [entry], policy: .after(nextRefresh))
    }

    // MARK: - Private

    private func entry(for configuration: AlbRadioConfigurationIntent, date: Date) -> WidgetEntry {
        let defaults = UserDefaults(suiteName: albRadioAppGroup)
        let isPlaying = defaults?.bool(forKey: "isPlaying") ?? false
        let npText = defaults?.string(forKey: "npText") ?? "AlbRadio"
        return WidgetEntry(
            date: date,
            isPlaying: isPlaying,
            npText: npText,
            background: configuration.background
        )
    }
}
