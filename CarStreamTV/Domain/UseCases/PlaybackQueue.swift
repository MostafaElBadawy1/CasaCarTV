/// Keeps "next" and "previous" fast on playlists with tens of thousands of entries.
enum PlaybackQueue {
    static let maximumCount = 120

    /// Returns the part of `items` around `item`, always including `item`.
    static func window(around item: MediaItem, in items: [MediaItem]) -> [MediaItem] {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else {
            return [item] + items.prefix(maximumCount - 1)
        }
        guard items.count > maximumCount else { return items }
        let start = min(max(0, index - maximumCount / 2), items.count - maximumCount)
        return Array(items[start..<start + maximumCount])
    }

    /// The entry `offset` steps from `item`, wrapping around at both ends.
    static func item(_ offset: Int, from item: MediaItem, in queue: [MediaItem]) -> MediaItem? {
        guard let index = queue.firstIndex(where: { $0.id == item.id }) else { return nil }
        return queue[(index + offset % queue.count + queue.count) % queue.count]
    }
}
