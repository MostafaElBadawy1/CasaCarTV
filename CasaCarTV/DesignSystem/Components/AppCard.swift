import SwiftUI

/// Groups related content on a raised surface.
struct AppCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: AppDimensions.spaceM) { content }
            .padding(AppDimensions.spaceL)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColors.surface, in: .rect(cornerRadius: AppDimensions.radiusL))
    }
}
