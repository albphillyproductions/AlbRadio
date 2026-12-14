import AppIntents
import Foundation

/// Background choice for a widget, picked by the user when adding it.
/// Stored per widget by WidgetKit via the configuration intent.
enum WidgetBackground: String, AppEnum {
    case dark
    case transparent

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Background")
    }

    static var caseDisplayRepresentations: [WidgetBackground: DisplayRepresentation] {
        [
            .dark: DisplayRepresentation(title: "Dark background"),
            .transparent: DisplayRepresentation(title: "No background")
        ]
    }
}

/// Configuration intent for all three AlbRadio widgets. WidgetKit stores
/// one instance per widget, so each widget can have its own background.
struct AlbRadioConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "AlbRadio Widget"
    static var description: IntentDescription = IntentDescription(
        "Choose the widget background."
    )

    @Parameter(title: "Background", default: .dark)
    var background: WidgetBackground
}
