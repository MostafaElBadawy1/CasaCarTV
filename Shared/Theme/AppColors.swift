import SwiftUI

/// Every color in the app: charcoal and off-white, one accent the user picks, and color from the artwork.
enum AppColors {
    static let background = Color(.Colors.background)
    static let surface = Color(.Colors.surface)
    static let surfaceRaised = Color(.Colors.surfaceRaised)
    static let separator = Color(.Colors.separator)
    static let textPrimary = Color(.Colors.textPrimary)
    static let textSecondary = Color(.Colors.textSecondary)
    static let live = Color(.Colors.live)
    static let liveFill = Color(.Colors.liveFill)

    /// These follow `AccentChoice` through `AccentTrait`.
    static let accent = Color(uiColor: UIColor { $0.accentChoice.text.resolvedColor(with: $0) })
    static let accentFill = Color(uiColor: UIColor { $0.accentChoice.fill.resolvedColor(with: $0) })
    static let onAccent = Color(uiColor: UIColor { $0.accentChoice.onFill.resolvedColor(with: $0) })

    /// Text and icons placed on video or artwork, which is dark in both appearances.
    static let onVideo = Color.white
    static let onVideoSecondary = Color.white.opacity(0.8)
    static let videoBackdrop = Color.black
    /// Behind white text when the artwork has no color of its own.
    static let heroBackdrop = Color(.Colors.heroBackdrop)
}
