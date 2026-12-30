import SwiftUI

/// Shown until the user has a playlist.
struct HomeSetupCard: View {
    let addPlaylist: () -> Void
    let tryDemo: () -> Void

    var body: some View {
        AppCard {
            AppText("Add your channels", font: AppFonts.heroTitle)
            AppText("Sign in to your Xtream account or paste an M3U link. The websites below work without one.", color: AppColors.textSecondary)
            AppButton(title: "Add playlist", symbol: "plus", kind: .primary, isWide: true, action: addPlaylist)
            AppButton(title: "Try free sample channels", isWide: true, action: tryDemo)
        }
        .padding(.horizontal, AppDimensions.spaceL)
    }
}
