import SwiftUI

/// Every color in the app. Charcoal, off-white and one amber, like instrument lighting.
enum AppColors {
    static let background = Color(.Colors.background)
    static let surface = Color(.Colors.surface)
    static let surfaceRaised = Color(.Colors.surfaceRaised)
    static let separator = Color(.Colors.separator)
    static let textPrimary = Color(.Colors.textPrimary)
    static let textSecondary = Color(.Colors.textSecondary)
    static let accent = Color(.Colors.accent)
    static let accentFill = Color(.Colors.accentFill)
    static let onAccent = Color(.Colors.onAccent)
    static let live = Color(.Colors.live)
    static let liveFill = Color(.Colors.liveFill)

    /// Text and icons placed on video, which is dark in both appearances.
    static let onVideo = Color.white
    static let videoBackdrop = Color.black
}
