import SwiftUI

/// A small filled tag, such as "LIVE".
struct AppBadge: View {
    enum Kind { case live, accent, neutral }

    let text: LocalizedStringKey
    var kind: Kind = .neutral

    var body: some View {
        Text(text)
            .font(AppFonts.badge)
            .foregroundStyle(foreground)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(background, in: .rect(cornerRadius: AppDimensions.radiusS))
    }

    private var foreground: Color {
        switch kind {
        case .live: return AppColors.onVideo
        case .accent: return AppColors.onAccent
        case .neutral: return AppColors.textPrimary
        }
    }

    private var background: Color {
        switch kind {
        case .live: return AppColors.liveFill
        case .accent: return AppColors.accentFill
        case .neutral: return AppColors.surfaceRaised
        }
    }
}
