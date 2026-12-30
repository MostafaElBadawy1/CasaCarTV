import UIKit
import WidgetKit

/// Reads what the app saved. The app asks for a redraw when something changes, so there is no schedule.
struct WatchProvider: TimelineProvider {
    let storage: WidgetSnapshotStore?

    func placeholder(in context: Context) -> WatchEntry {
        let channels = (1...4).map { WidgetMedia(id: "\($0)", title: "Channel \($0)", detail: "", isLive: true) }
        let resume = WidgetMedia(id: "0", title: "Your last movie", detail: "Movies", isLive: false, progress: 0.4)
        return WatchEntry(date: .now, snapshot: WidgetSnapshot(accent: .amber, resume: resume, channels: channels), artwork: [:])
    }

    func getSnapshot(in context: Context, completion: @escaping (WatchEntry) -> Void) {
        let entry = entry()
        let isEmpty = entry.snapshot.resume == nil && entry.snapshot.channels.isEmpty
        completion(context.isPreview && isEmpty ? placeholder(in: context) : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchEntry>) -> Void) {
        completion(Timeline(entries: [entry()], policy: .never))
    }

    private func entry() -> WatchEntry {
        let snapshot = storage?.load() ?? .empty
        let files = ([snapshot.resume].compactMap { $0 } + snapshot.channels).compactMap(\.artworkFile)
        let artwork = Dictionary(files.compactMap { file in
            storage?.artwork(file).flatMap(UIImage.init(data:)).map { (file, $0) }
        }, uniquingKeysWith: { first, _ in first })
        return WatchEntry(date: .now, snapshot: snapshot, artwork: artwork)
    }
}
