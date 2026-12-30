import SwiftUI

/// Artwork, a title and a detail line, with room for a trailing control.
struct AppMediaRow<Trailing: View>: View {
    let title: String
    let detail: String
    let artworkURL: URL?
    let placeholder: String
    var mark: Color?
    var isPlaying = false
    var progress: Double?
    let action: () -> Void
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: AppDimensions.spaceS) {
            AppTappable(action: action) {
                HStack(spacing: AppDimensions.spaceM) {
                    AppArtwork(url: artworkURL, placeholder: placeholder)
                        .frame(width: AppDimensions.rowArtwork, height: AppDimensions.rowArtwork)
                    VStack(alignment: .leading, spacing: 2) {
                        AppText(verbatim: title, font: AppFonts.rowTitle, color: isPlaying ? AppColors.accent : AppColors.textPrimary)
                            .lineLimit(1)
                        HStack(spacing: 6) {
                            if let mark { AppColorMark(color: mark) }
                            AppText(verbatim: detail, font: AppFonts.caption, color: AppColors.textSecondary).lineLimit(1)
                        }
                        if let progress { AppProgressBar(value: progress).padding(.top, 2) }
                    }
                    Spacer(minLength: 0)
                }
            }
            .accessibilityElement(children: .combine)
            trailing
        }
        .padding(.vertical, AppDimensions.spaceS)
    }
}

extension AppMediaRow where Trailing == EmptyView {
    init(title: String, detail: String, artworkURL: URL?, placeholder: String, isPlaying: Bool = false, progress: Double? = nil, action: @escaping () -> Void) {
        self.init(
            title: title, detail: detail, artworkURL: artworkURL, placeholder: placeholder,
            isPlaying: isPlaying, progress: progress, action: action, trailing: { EmptyView() }
        )
    }
}
