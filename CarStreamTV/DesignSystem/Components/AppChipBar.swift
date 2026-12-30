import SwiftUI

/// A scrolling row of choices where one is selected.
struct AppChipBar<ID: Hashable>: View {
    struct Chip: Identifiable {
        let id: ID
        let title: String
        var mark: Color?
    }

    let chips: [Chip]
    @Binding var selection: ID

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: AppDimensions.spaceS) {
                ForEach(chips) { chip in
                    let isSelected = chip.id == selection
                    AppTappable(action: { selection = chip.id }, content: {
                        HStack(spacing: 6) {
                            if let mark = chip.mark, !isSelected { AppColorMark(color: mark) }
                            AppText(
                                verbatim: chip.title,
                                font: AppFonts.tileTitle,
                                color: isSelected ? AppColors.background : AppColors.textPrimary
                            )
                        }
                        .padding(.horizontal, AppDimensions.spaceM)
                        .frame(minHeight: 36)
                        .background(isSelected ? AppColors.textPrimary : AppColors.surfaceRaised, in: .rect(cornerRadius: AppDimensions.radiusM))
                        .frame(minHeight: AppDimensions.minTouchTarget)
                    })
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal, AppDimensions.spaceL)
        }
        .scrollIndicators(.hidden)
        .fixedSize(horizontal: false, vertical: true)
    }
}
