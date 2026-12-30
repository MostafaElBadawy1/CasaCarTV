import SwiftUI

extension ChannelGenre {
    /// Only ever shown beside the category's name, so color is never the only clue.
    var color: Color {
        switch self {
        case .sports: return Color(.Colors.genreSports)
        case .news: return Color(.Colors.genreNews)
        case .kids: return Color(.Colors.genreKids)
        case .movies: return Color(.Colors.genreMovies)
        case .music: return Color(.Colors.genreMusic)
        }
    }
}
