import MediaPlayer
import UIKit

/// Publishes the current title, progress and artwork to the system.
@MainActor
final class NowPlayingCenter {
    private let center = MPNowPlayingInfoCenter.default()
    private let imageCache: ImageCache
    private var artworkTask: Task<Void, Never>?
    private var artwork: (itemID: String, image: MPMediaItemArtwork)?

    init(imageCache: ImageCache) {
        self.imageCache = imageCache
    }

    func show(_ snapshot: NowPlayingSnapshot) {
        let item = snapshot.item
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: item.title,
            MPMediaItemPropertyArtist: snapshot.programTitle ?? item.subtitle ?? item.categoryName,
            MPNowPlayingInfoPropertyIsLiveStream: item.isLive,
            MPNowPlayingInfoPropertyPlaybackRate: snapshot.isPlaying ? 1.0 : 0.0
        ]
        if !item.isLive, snapshot.duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = snapshot.duration
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = snapshot.position
        }
        if artwork?.itemID == item.id {
            info[MPMediaItemPropertyArtwork] = artwork?.image
        }
        center.nowPlayingInfo = info
        loadArtworkIfNeeded(for: item)
    }

    func clear() {
        artworkTask?.cancel()
        artwork = nil
        center.nowPlayingInfo = nil
    }

    private func loadArtworkIfNeeded(for item: MediaItem) {
        guard artwork?.itemID != item.id, let url = item.logoURL else { return }
        artworkTask?.cancel()
        artworkTask = Task { [imageCache] in
            guard let image = await imageCache.image(for: url, targetSize: CGSize(width: 240, height: 240)),
                  !Task.isCancelled else { return }
            let loaded = Self.makeArtwork(from: image)
            artwork = (item.id, loaded)
            center.nowPlayingInfo?[MPMediaItemPropertyArtwork] = loaded
        }
    }

    /// Nonisolated because the system asks for the image on a background queue.
    nonisolated private static func makeArtwork(from image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }
}
