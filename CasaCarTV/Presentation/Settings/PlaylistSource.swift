import SwiftUI

/// The ways to add a playlist.
enum PlaylistSource: CaseIterable, Identifiable {
    case xtream, link

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .xtream: return "Xtream account"
        case .link: return "M3U link or file"
        }
    }
}
