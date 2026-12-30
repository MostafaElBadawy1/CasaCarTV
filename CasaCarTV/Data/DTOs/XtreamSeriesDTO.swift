import Foundation

struct XtreamSeriesDTO: Codable, Sendable {
    let num: FlexibleInt?
    let name: FlexibleString?
    let seriesID: FlexibleInt
    let cover: FlexibleString?
    let plot: FlexibleString?
    let cast: FlexibleString?
    let director: FlexibleString?
    let genre: FlexibleString?
    let releaseDate: FlexibleString?
    let rating: FlexibleString?
    let categoryID: FlexibleString?
    let backdropPath: [String]?

    enum CodingKeys: String, CodingKey {
        case num, name, cover, plot, cast, director, genre, rating
        case seriesID = "series_id"
        case releaseDate = "releaseDate"
        case categoryID = "category_id"
        case backdropPath = "backdrop_path"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        num = try? c.decode(FlexibleInt.self, forKey: .num)
        name = try? c.decode(FlexibleString.self, forKey: .name)
        seriesID = (try? c.decode(FlexibleInt.self, forKey: .seriesID)) ?? FlexibleInt(0)
        cover = try? c.decode(FlexibleString.self, forKey: .cover)
        plot = try? c.decode(FlexibleString.self, forKey: .plot)
        cast = try? c.decode(FlexibleString.self, forKey: .cast)
        director = try? c.decode(FlexibleString.self, forKey: .director)
        genre = try? c.decode(FlexibleString.self, forKey: .genre)
        releaseDate = try? c.decode(FlexibleString.self, forKey: .releaseDate)
        rating = try? c.decode(FlexibleString.self, forKey: .rating)
        categoryID = try? c.decode(FlexibleString.self, forKey: .categoryID)
        if let arr = try? c.decode([String].self, forKey: .backdropPath) {
            backdropPath = arr
        } else if let single = try? c.decode(String.self, forKey: .backdropPath), !single.isEmpty {
            backdropPath = [single]
        } else {
            backdropPath = nil
        }
    }
}
