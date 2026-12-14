import SwiftUI

@main
struct AlbRadioApp: App {

    @StateObject private var player = RadioPlayer.shared
    @StateObject private var appState = AppState.shared
    @StateObject private var nowPlayingService = NowPlayingService()

    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    player.configureAudioSession()
                    nowPlayingService.startPolling()
                    checkWidgetToggleRequest()
                }
                .onOpenURL { url in
                    // albradio://toggle — toggle playback from a widget / deep link.
                    if url.scheme == "albradio", url.host == "toggle" {
                        player.toggle()
                    }
                }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                player.configureAudioSession()
                nowPlayingService.startPolling()
                checkWidgetToggleRequest()
            }
        }
    }

    /// If the widget asked for a toggle (within the last 60 seconds), honour it once.
    private func checkWidgetToggleRequest() {
        if SharedStore.consumeToggleRequest() {
            player.toggle()
        }
    }
}
