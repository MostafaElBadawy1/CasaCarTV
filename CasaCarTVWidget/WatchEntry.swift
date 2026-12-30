import UIKit
import WidgetKit

/// One state of the widget, with its pictures already loaded.
struct WatchEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let artwork: [String: UIImage]

    func image(for media: WidgetMedia) -> UIImage? {
        media.artworkFile.flatMap { artwork[$0] }
    }
}
