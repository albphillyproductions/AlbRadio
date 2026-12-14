import Foundation
import WidgetKit

/// Polls the AzuraCast Now Playing API every 15 seconds and updates the
/// song text. API / network failures are silently skipped — they must
/// never change the player status or isPlaying.
final class NowPlayingService: ObservableObject {

    private var timer: Timer?
    private var currentTask: URLSessionDataTask?
    private var isPolling = false

    /// Starts the 15-second poll loop (no-op if already running).
    /// Polls once immediately, then on the timer.
    func startPolling() {
        guard !isPolling else { return }
        isPolling = true
        poll()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: SharedConstants.nowPlayingPollInterval, repeats: true) { [weak self] _ in
            self?.poll()
        }
    }

    func stopPolling() {
        isPolling = false
        timer?.invalidate()
        timer = nil
        currentTask?.cancel()
        currentTask = nil
    }

    private func poll() {
        currentTask?.cancel()
        let task = URLSession.shared.dataTask(with: SharedConstants.nowPlayingAPIURL) { [weak self] data, _, error in
            guard let self else { return }
            guard error == nil, let data else { return } // Failure: skip this poll.
            guard let text = self.songText(from: data), !text.isEmpty else { return }
            let uppercased = text.uppercased()
            Task { @MainActor in
                // Only update (and reload widgets) when the text actually changed.
                guard AppState.shared.npText != uppercased else { return }
                AppState.shared.updateSongText(uppercased)
                RadioPlayer.shared.updateNowPlayingInfo()
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
        currentTask = task
        task.resume()
    }

    /// Decodes the API JSON and returns the song text, uppercasing left to the caller.
    /// Falls back to "artist - title" when `text` is empty, then to "AlbRadio".
    private func songText(from data: Data) -> String? {
        struct NowPlayingResponse: Decodable {
            struct NowPlaying: Decodable {
                struct Song: Decodable {
                    let artist: String?
                    let title: String?
                    let text: String?
                    let art: String?
                }
                let song: Song?
            }
            let nowPlaying: NowPlaying?

            enum CodingKeys: String, CodingKey {
                case nowPlaying = "now_playing"
            }
        }

        guard let response = try? JSONDecoder().decode(NowPlayingResponse.self, from: data),
              let song = response.nowPlaying?.song else {
            return nil
        }

        if let text = song.text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty {
            return text
        }

        let artist = song.artist?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let title = song.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        switch (artist.isEmpty, title.isEmpty) {
        case (false, false):
            return "\(artist) - \(title)"
        case (false, true):
            return artist
        case (true, false):
            return title
        case (true, true):
            return SharedConstants.fallbackSongText
        }
    }
}
