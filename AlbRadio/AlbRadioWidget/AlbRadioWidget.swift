import WidgetKit
import SwiftUI

/// The widget extension bundle: three separate widgets in the picker —
/// small (play + logo), medium (wide bar with song), large (station + song).
/// Each widget is its own AppIntentConfiguration so the background choice
/// (dark / transparent) is stored per widget by WidgetKit.
@main
struct AlbRadioWidgetBundle: WidgetBundle {
    var body: some Widget {
        AlbRadioSmallWidget()
        AlbRadioMediumWidget()
        AlbRadioLargeWidget()
    }
}

// MARK: - Small widget (1x1): play button + logo

struct AlbRadioSmallWidget: Widget {
    let kind: String = "AlbRadioSmallWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: AlbRadioConfigurationIntent.self,
            provider: WidgetProvider()
        ) { entry in
            SmallWidgetView(entry: entry)
        }
        .configurationDisplayName("AlbRadio small")
        .description("AlbRadio — play and pause with one tap.")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Medium widget (4x1): logo, play button, Now Playing song

struct AlbRadioMediumWidget: Widget {
    let kind: String = "AlbRadioMediumWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: AlbRadioConfigurationIntent.self,
            provider: WidgetProvider()
        ) { entry in
            MediumWidgetView(entry: entry)
        }
        .configurationDisplayName("AlbRadio")
        .description("AlbRadio — play and pause, and see what's playing now.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - Large widget (4x2): logo, play button, station name + song

struct AlbRadioLargeWidget: Widget {
    let kind: String = "AlbRadioLargeWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: AlbRadioConfigurationIntent.self,
            provider: WidgetProvider()
        ) { entry in
            LargeWidgetView(entry: entry)
        }
        .configurationDisplayName("AlbRadio large")
        .description("AlbRadio — play and pause, and see what's playing now.")
        .supportedFamilies([.systemLarge])
    }
}
