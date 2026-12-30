import Foundation

/// What a playlist category is about, guessed from its name in English or Arabic.
enum ChannelGenre: CaseIterable, Sendable {
    case sports, news, kids, movies, music

    init?(categoryName: String) {
        let name = Self.normalized(categoryName)
        guard let match = Self.allCases.first(where: { $0.keywords.contains(where: name.contains) }) else { return nil }
        self = match
    }

    private var keywords: [String] {
        switch self {
        case .sports: return ["sport", "football", "soccer", "رياض", "كره القدم"]
        case .news: return ["news", "اخبار"]
        case .kids: return ["kids", "cartoon", "children", "اطفال", "كرتون"]
        case .movies: return ["movie", "cinema", "film", "افلام", "سينما"]
        case .music: return ["music", "اغاني", "موسيقي"]
        }
    }

    /// Lowercase, without accents, and with the Arabic letters people spell in several ways made equal.
    private static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en"))
            .replacingOccurrences(of: "[أإآ]", with: "ا", options: .regularExpression)
            .replacingOccurrences(of: "ة", with: "ه")
            .replacingOccurrences(of: "ى", with: "ي")
    }
}
