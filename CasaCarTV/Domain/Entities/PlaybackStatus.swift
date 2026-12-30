/// What the player is doing right now.
enum PlaybackStatus: Equatable {
    case idle
    case loading
    case playing
    case paused
    case buffering
    case failed(String)

    var isActive: Bool {
        switch self {
        case .loading, .playing, .paused, .buffering: return true
        case .idle, .failed: return false
        }
    }

    /// True while a video is running or about to run, so the button should offer pause.
    var isPlaying: Bool {
        switch self {
        case .loading, .playing, .buffering: return true
        case .idle, .paused, .failed: return false
        }
    }

    var displayText: String {
        switch self {
        case .idle: return "Ready"
        case .loading: return "Connecting..."
        case .playing: return "Playing"
        case .paused: return "Paused"
        case .buffering: return "Buffering..."
        case .failed(let msg): return msg
        }
    }
}
