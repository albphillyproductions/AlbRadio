import SwiftUI

/// Main screen, matching the Android design: dark background, logo, station
/// title and tagline, a large gradient Play/Pause button, status text, and
/// the current song. No song artwork anywhere.
struct ContentView: View {

    @StateObject private var player = RadioPlayer.shared
    @StateObject private var appState = AppState.shared

    @State private var isPulsing = false

    var body: some View {
        ZStack {
            Color(hex: 0x121212)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                    .frame(height: 24)

                // Logo
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)

                Text("AlbRadio")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.top, 16)

                Text("PAK NOSTALGJI - SHUMË KUALITET")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.top, 8)

                Text("AlbPhilly.com")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .padding(.top, 4)

                Spacer()
                    .frame(height: 48)

                // Large Play / Pause button
                Button(action: {
                    player.toggle()
                }) {
                    ZStack {
                        // Pulsing ring while playing
                        if appState.isPlaying && appState.state == .playing {
                            Circle()
                                .stroke(Color.white.opacity(0.5), lineWidth: 3)
                                .frame(width: 190, height: 190)
                                .scaleEffect(isPulsing ? 1.25 : 1.0)
                                .opacity(isPulsing ? 0.0 : 0.8)
                                .animation(
                                    .easeOut(duration: 1.5).repeatForever(autoreverses: false),
                                    value: isPulsing
                                )
                        }

                        Circle()
                            .fill(playButtonGradient)
                            .frame(width: 190, height: 190)
                            .shadow(color: .black.opacity(0.5), radius: 12, x: 0, y: 6)

                        if appState.state == .buffering {
                            // Spinner while buffering — no buffering text.
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(1.8)
                        } else if appState.isPlaying {
                            Image(systemName: "pause.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 64, height: 64)
                                .foregroundColor(.white)
                        } else {
                            Image(systemName: "play.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 64, height: 64)
                                .foregroundColor(.white)
                                .offset(x: 6)
                        }
                    }
                }
                .buttonStyle(.plain)
                .onAppear { isPulsing = true }
                .accessibilityLabel(appState.isPlaying ? "Pause" : "Play")

                // Status text
                Text(statusText)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(appState.isPlaying ? .green : .gray)
                    .padding(.top, 20)

                Spacer()

                // Now Playing — left aligned
                VStack(alignment: .leading, spacing: 6) {
                    Text("Tani jeni duke dëgjuar")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.gray)

                    Text(appState.npText)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .lineLimit(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }

    private var playButtonGradient: LinearGradient {
        if appState.isPlaying {
            // Green gradient while playing (#43A047 -> #1B5E20)
            LinearGradient(
                colors: [Color(hex: 0x43A047), Color(hex: 0x1B5E20)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            // Blue-to-red gradient while paused (#1E88E5 -> #E53935)
            LinearGradient(
                colors: [Color(hex: 0x1E88E5), Color(hex: 0xE53935)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var statusText: String {
        appState.isPlaying ? "Duke luajtur" : "Paused"
    }
}

extension Color {
    init(hex: UInt, opacity: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

#Preview {
    ContentView()
}
