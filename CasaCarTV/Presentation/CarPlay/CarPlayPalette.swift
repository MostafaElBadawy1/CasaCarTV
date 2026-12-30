import UIKit

/// Colors for the car screen. It always shows the dark appearance because everything sits on video.
enum CarPlayPalette {
    static let accent = UIColor { $0.accentChoice.fill.resolvedColor(with: $0) }
    static let onAccent = UIColor { $0.accentChoice.onFill.resolvedColor(with: $0) }
    static let live = UIColor(resource: .Colors.liveFill)
    static let text = UIColor.white
    static let secondaryText = UIColor(white: 0.8, alpha: 1)
}
