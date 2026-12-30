import SwiftUI

/// Type styles. The wide cut is reserved for the app name, like lettering on a dashboard.
enum AppFonts {
    static let wordmark = Font.title2.weight(.bold).width(.expanded)
    static let heroTitle = Font.title2.weight(.semibold)
    static let sectionTitle = Font.title3.weight(.semibold)
    static let rowTitle = Font.body.weight(.medium)
    static let tileTitle = Font.subheadline.weight(.medium)
    static let body = Font.subheadline
    static let caption = Font.caption
    static let badge = Font.caption2.weight(.bold)
    static let timecode = Font.caption.monospacedDigit()
}
