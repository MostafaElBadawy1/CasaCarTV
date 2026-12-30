import SwiftUI

struct VODLibraryView: View {
    let onOpenPlayer: () -> Void

    @State private var section: VODSection = .movies

    enum VODSection: String, CaseIterable, Identifiable {
        case movies = "Movies"
        case series = "Series"
        var id: String { rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Library", selection: $section) {
                ForEach(VODSection.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 4)
            .background(Color.black)

            if section == .movies {
                MoviesView(onOpenPlayer: onOpenPlayer)
            } else {
                SeriesView(onOpenPlayer: onOpenPlayer)
            }
        }
        .background(Color.black.ignoresSafeArea())
    }
}
