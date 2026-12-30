import SwiftUI

/// "All" followed by the playlist's own categories.
struct CategoryBar: View {
    let categories: [MediaCategory]
    @Binding var selection: String?

    var body: some View {
        if !categories.isEmpty {
            AppChipBar(
                chips: [.init(id: nil, title: String(localized: "All"))] + categories.map { .init(id: $0.id, title: $0.name, mark: mark($0)) },
                selection: $selection
            )
            .padding(.vertical, AppDimensions.spaceXS)
        }
    }

    /// Only channels: in the movie library almost everything would get the same mark.
    private func mark(_ category: MediaCategory) -> Color? {
        category.kind == .live ? ChannelGenre(categoryName: category.name)?.color : nil
    }
}
