import SwiftUI
import WidgetKit

// MARK: - Shared bits

/// The app's dark background colour (#121212), used when the user picked
/// the dark background. Transparent widgets use no background at all.
private let albRadioDarkBackground = Color(red: 0x12 / 255.0,
                                           green: 0x12 / 255.0,
                                           blue: 0x12 / 255.0)

/// Gradient circular play/pause button, matching the app:
/// blue (#1E88E5) to red (#E53935) when paused, green (#43A047) to
/// (#1B5E20) when playing. Tapping it runs TogglePlayIntent, which signals
/// the main app to toggle playback and opens the app.
struct PlayToggleButton: View {
    let isPlaying: Bool
    let diameter: CGFloat

    var body: some View {
        Button(intent: TogglePlayIntent()) {
            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: diameter * 0.34, weight: .bold))
                .foregroundColor(.white)
                .frame(width: diameter, height: diameter)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: isPlaying
                                           ? [Color(red: 0x43 / 255.0, green: 0xA0 / 255.0, blue: 0x47 / 255.0),
                                              Color(red: 0x1B / 255.0, green: 0x5E / 255.0, blue: 0x20 / 255.0)]
                                           : [Color(red: 0x1E / 255.0, green: 0x88 / 255.0, blue: 0xE5 / 255.0),
                                              Color(red: 0xE5 / 255.0, green: 0x39 / 255.0, blue: 0x35 / 255.0)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

/// Applies the chosen widget background: a rounded #121212 fill for dark,
/// or no background for transparent.
private struct WidgetBackgroundModifier: ViewModifier {
    let background: WidgetBackground

    func body(content: Content) -> some View {
        if background == .dark {
            content.background(albRadioDarkBackground)
        } else {
            content
        }
    }
}

private extension View {
    /// Container background for the widget: dark #121212 (rounded) or transparent.
    func albRadioWidgetBackground(_ background: WidgetBackground) -> some View {
        modifier(WidgetBackgroundModifier(background: background))
    }

    /// Tapping anywhere except the play button opens the app.
    func albRadioWidgetURL() -> some View {
        widgetURL(URL(string: "albradio://open"))
    }
}

// MARK: - Small widget (systemSmall): play button + logo

struct SmallWidgetView: View {
    var entry: WidgetEntry

    var body: some View {
        VStack(spacing: 8) {
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(height: 34)
            PlayToggleButton(isPlaying: entry.isPlaying, diameter: 52)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .albRadioWidgetBackground(entry.background)
        .albRadioWidgetURL()
    }
}

// MARK: - Medium widget (systemMedium): logo, play button, Now Playing song

struct MediumWidgetView: View {
    var entry: WidgetEntry

    var body: some View {
        HStack(spacing: 12) {
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(height: 40)

            PlayToggleButton(isPlaying: entry.isPlaying, diameter: 56)

            VStack(alignment: .leading, spacing: 3) {
                Text("Tani jeni duke dëgjuar")
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
                Text(entry.npText.uppercased())
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .albRadioWidgetBackground(entry.background)
        .albRadioWidgetURL()
    }
}

// MARK: - Large widget (systemLarge): logo, play button, station + song

struct LargeWidgetView: View {
    var entry: WidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text("AlbRadio")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                    Text("PAK NOSTALGJI - SHUMË KUALITET")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.gray)
                }
            }

            HStack(spacing: 16) {
                PlayToggleButton(isPlaying: entry.isPlaying, diameter: 64)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Tani jeni duke dëgjuar")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                    Text(entry.npText.uppercased())
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(3)
                }
            }

            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .albRadioWidgetBackground(entry.background)
        .albRadioWidgetURL()
    }
}
