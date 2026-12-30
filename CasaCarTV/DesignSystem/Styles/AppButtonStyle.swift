import SwiftUI

/// The three button looks in the app. Only one `primary` belongs on a screen.
struct AppButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, destructive }

    let kind: Kind
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFonts.rowTitle)
            .foregroundStyle(foreground)
            .padding(.horizontal, AppDimensions.spaceL)
            .frame(minHeight: AppDimensions.minTouchTarget)
            .background(background, in: .rect(cornerRadius: AppDimensions.radiusM))
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
    }

    private var foreground: Color {
        switch kind {
        case .primary: return AppColors.onAccent
        case .secondary: return AppColors.textPrimary
        case .destructive: return AppColors.live
        }
    }

    private var background: Color { kind == .primary ? AppColors.accentFill : AppColors.surfaceRaised }
}
