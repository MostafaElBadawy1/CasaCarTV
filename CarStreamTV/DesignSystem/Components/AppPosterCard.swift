import SwiftUI

/// A movie or series poster with its title below.
struct AppPosterCard: View {
    let title: String
    let detail: String?
    let artworkURL: URL?
    let placeholder: String
    let action: () -> Void

    var body: some View {
        AppTappable(action: action) {
            VStack(alignment: .leading, spacing: AppDimensions.spaceXS) {
                AppArtwork(url: artworkURL, placeholder: placeholder, fills: true)
                    .aspectRatio(2 / 3, contentMode: .fit)
                AppText(verbatim: title, font: AppFonts.tileTitle).lineLimit(1)
                AppText(verbatim: detail ?? " ", font: AppFonts.caption, color: AppColors.textSecondary).lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
