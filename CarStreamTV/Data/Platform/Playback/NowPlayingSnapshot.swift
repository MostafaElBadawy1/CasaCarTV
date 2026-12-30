/// What the Lock Screen and the car's Now Playing screen should show.
struct NowPlayingSnapshot {
    let item: MediaItem
    let programTitle: String?
    let isPlaying: Bool
    let position: Double
    let duration: Double
}
