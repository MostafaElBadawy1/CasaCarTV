import Foundation

struct XtreamVODMetadata: Codable, Sendable {
    let plot: FlexibleString?
    let cast: FlexibleString?
    let director: FlexibleString?
    let genre: FlexibleString?
    let releaseDate: FlexibleString?
    let duration: FlexibleString?
    let rating: FlexibleString?
    let movieImage: FlexibleString?
    let backdropPath: [String]?

    enum CodingKeys: String, CodingKey {
        case plot, cast, director, genre, duration, rating
        case releaseDate = "releasedate"
        case movieImage = "movie_image"
        case backdropPath = "backdrop_path"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        plot = try? c.decode(FlexibleString.self, forKey: .plot)
        cast = try? c.decode(FlexibleString.self, forKey: .cast)
        director = try? c.decode(FlexibleString.self, forKey: .director)
        genre = try? c.decode(FlexibleString.self, forKey: .genre)
        releaseDate = try? c.decode(FlexibleString.self, forKey: .releaseDate)
        duration = try? c.decode(FlexibleString.self, forKey: .duration)
        rating = try? c.decode(FlexibleString.self, forKey: .rating)
        movieImage = try? c.decode(FlexibleString.self, forKey: .movieImage)
        if let arr = try? c.decode([String].self, forKey: .backdropPath) {
            backdropPath = arr
        } else if let single = try? c.decode(String.self, forKey: .backdropPath), !single.isEmpty {
            backdropPath = [single]
        } else {
            backdropPath = nil
        }
    }
}
