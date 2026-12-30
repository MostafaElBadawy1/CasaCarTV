import SwiftUI

/// All text in the app. Use `verbatim` for names that come from playlists or websites.
struct AppText: View {
    private let text: Text
    private let font: Font
    private let color: Color

    init(_ key: LocalizedStringKey, font: Font = AppFonts.body, color: Color = AppColors.textPrimary) {
        text = Text(key)
        self.font = font
        self.color = color
    }

    init(verbatim: String, font: Font = AppFonts.body, color: Color = AppColors.textPrimary) {
        text = Text(verbatim: verbatim)
        self.font = font
        self.color = color
    }

    var body: some View {
        text.font(font).foregroundStyle(color)
    }
}
