import Combine
import CryptoKit
import OSLog
import UIKit

/// Observer: rewrites the widget's snapshot whenever favorites, history or the accent change.
@MainActor
final class WidgetPublisher {
    private static let logger = Logger(subsystem: "com.mostafa.CarStreamTV", category: "WidgetPublisher")

    private let storage: WidgetSnapshotStore
    private let imageCache: ImageCache
    private let reload: () -> Void
    private var cancellable: AnyCancellable?
    private var update: Task<Void, Never>?

    init(
        content: some Publisher<WidgetContent, Never>, storage: WidgetSnapshotStore, imageCache: ImageCache, reload: @escaping () -> Void
    ) {
        self.storage = storage
        self.imageCache = imageCache
        self.reload = reload
        cancellable = content
            .removeDuplicates()
            .throttle(for: .seconds(2), scheduler: DispatchQueue.main, latest: true)
            .sink { [weak self] content in
                guard let self else { return }
                update?.cancel()
                update = Task { await self.publish(content) }
            }
    }

    func publish(_ content: WidgetContent) async {
        var artwork: [String: Data] = [:]
        var names: [String: String] = [:]
        for (id, url) in content.artworkURLs {
            guard let data = await imageCache.image(for: url, targetSize: CGSize(width: 170, height: 170), scale: 2)?.pngData() else { continue }
            let name = SHA256.hash(data: Data(url.absoluteString.utf8)).prefix(12).map { String(format: "%02x", $0) }.joined() + ".png"
            names[id] = name
            artwork[name] = data
        }
        guard !Task.isCancelled else { return }
        var snapshot = content.snapshot
        if let id = snapshot.resume?.id { snapshot.resume?.artworkFile = names[id] }
        for index in snapshot.channels.indices { snapshot.channels[index].artworkFile = names[snapshot.channels[index].id] }
        do {
            try storage.save(snapshot, artwork: artwork)
            reload()
        } catch {
            Self.logger.error("Could not update the widget: \(error.localizedDescription, privacy: .public)")
        }
    }
}
