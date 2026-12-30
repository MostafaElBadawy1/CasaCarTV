import SwiftUI

/// The two halves of the library.
enum LibrarySection: CaseIterable, Identifiable {
    case movies, series

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .movies: return "Movies"
        case .series: return "Series"
        }
    }
}
