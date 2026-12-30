import SwiftUI

/// "All" followed by the playlist's own categories.
struct CategoryBar: View {
    let categories: [MediaCategory]
    @Binding var selection: String?

    var body: some View {
        if !categories.isEmpty {
            AppChipBar(
                chips: [.init(id: nil, title: String(localized: "All"))] + categories.map { .init(id: $0.id, title: $0.name) },
                selection: $selection
            )
            .padding(.vertical, AppDimensions.spaceXS)
        }
    }
}
