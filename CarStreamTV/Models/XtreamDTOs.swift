import Foundation

// MARK: - Raw Xtream Codes API DTOs

struct XtreamAuthResponse: Codable, Sendable {
    let userInfo: XtreamUserInfo?
    let serverInfo: XtreamServerInfo?

    enum CodingKeys: String, CodingKey {
        case userInfo = "user_info"
        case serverInfo = "server_info"
    }
}

struct XtreamUserInfo: Codable, Sendable {
    let username: FlexibleString?
    let message: FlexibleString?
    let auth: FlexibleInt?
    let status: FlexibleString?
    let expDate: FlexibleString?
    let isTrial: FlexibleString?
    let activeCons: FlexibleInt?
    let maxConnections: FlexibleInt?
    let allowedOutputFormats: [String]?

    enum CodingKeys: String, CodingKey {
        case username, message, auth, status
        case expDate = "exp_date"
        case isTrial = "is_trial"
        case activeCons = "active_cons"
        case maxConnections = "max_connections"
        case allowedOutputFormats = "allowed_output_formats"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        username = try? c.decode(FlexibleString.self, forKey: .username)
        message = try? c.decode(FlexibleString.self, forKey: .message)
        auth = try? c.decode(FlexibleInt.self, forKey: .auth)
        status = try? c.decode(FlexibleString.self, forKey: .status)
        expDate = try? c.decode(FlexibleString.self, forKey: .expDate)
        isTrial = try? c.decode(FlexibleString.self, forKey: .isTrial)
        activeCons = try? c.decode(FlexibleInt.self, forKey: .activeCons)
        maxConnections = try? c.decode(FlexibleInt.self, forKey: .maxConnections)
        if let arr = try? c.decode([String].self, forKey: .allowedOutputFormats) {
            allowedOutputFormats = arr
        } else if let dict = try? c.decode([String: String].self, forKey: .allowedOutputFormats) {
            allowedOutputFormats = Array(dict.values)
        } else {
            allowedOutputFormats = nil
        }
    }

    var isAuthorized: Bool {
        (auth?.value ?? 0) == 1 || (status?.value.lowercased() == "active")
    }

    var expirationDate: Date? {
        guard let raw = expDate?.value, let ts = TimeInterval(raw), ts > 0 else { return nil }
        return Date(timeIntervalSince1970: ts)
    }
}

struct XtreamServerInfo: Codable, Sendable {
    let url: FlexibleString?
    let port: FlexibleString?
    let httpsPort: FlexibleString?
    let serverProtocol: FlexibleString?
    let timezone: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case url, port, timezone
        case httpsPort = "https_port"
        case serverProtocol = "server_protocol"
    }
}

struct XtreamCategoryDTO: Codable, Sendable {
    let categoryID: FlexibleString
    let categoryName: FlexibleString

    enum CodingKeys: String, CodingKey {
        case categoryID = "category_id"
        case categoryName = "category_name"
    }
}

struct XtreamLiveStreamDTO: Codable, Sendable {
    let num: FlexibleInt?
    let name: FlexibleString?
    let streamID: FlexibleInt
    let streamIcon: FlexibleString?
    let epgChannelID: FlexibleString?
    let categoryID: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case num, name
        case streamID = "stream_id"
        case streamIcon = "stream_icon"
        case epgChannelID = "epg_channel_id"
        case categoryID = "category_id"
    }
}

struct XtreamVODStreamDTO: Codable, Sendable {
    let num: FlexibleInt?
    let name: FlexibleString?
    let streamID: FlexibleInt
    let streamIcon: FlexibleString?
    let rating: FlexibleString?
    let categoryID: FlexibleString?
    let containerExtension: FlexibleString?
    let added: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case num, name, rating, added
        case streamID = "stream_id"
        case streamIcon = "stream_icon"
        case categoryID = "category_id"
        case containerExtension = "container_extension"
    }
}

struct XtreamVODInfoResponse: Codable, Sendable {
    let info: XtreamVODMetadata?
    let movieData: XtreamVODMovieData?

    enum CodingKeys: String, CodingKey {
        case info
        case movieData = "movie_data"
    }
}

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

struct XtreamVODMovieData: Codable, Sendable {
    let streamID: FlexibleInt?
    let containerExtension: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case streamID = "stream_id"
        case containerExtension = "container_extension"
    }
}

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

struct XtreamSeriesInfoResponse: Codable, Sendable {
    let episodes: [String: [XtreamEpisodeDTO]]?

    enum CodingKeys: String, CodingKey {
        case episodes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let dict = try? c.decode([String: [XtreamEpisodeDTO]].self, forKey: .episodes) {
            episodes = dict
        } else if let nestedArray = try? c.decode([[XtreamEpisodeDTO]].self, forKey: .episodes) {
            var mapped: [String: [XtreamEpisodeDTO]] = [:]
            for (idx, list) in nestedArray.enumerated() where !list.isEmpty {
                let seasonKey = list.first?.season.map { String($0.value) } ?? String(idx + 1)
                mapped[seasonKey] = list
            }
            episodes = mapped
        } else {
            episodes = nil
        }
    }
}

struct XtreamEpisodeDTO: Codable, Sendable {
    let id: FlexibleString
    let episodeNum: FlexibleInt?
    let title: FlexibleString?
    let containerExtension: FlexibleString?
    let season: FlexibleInt?
    let info: XtreamEpisodeMetadata?

    enum CodingKeys: String, CodingKey {
        case id, title, season, info
        case episodeNum = "episode_num"
        case containerExtension = "container_extension"
    }
}

struct XtreamEpisodeMetadata: Codable, Sendable {
    let movieImage: FlexibleString?
    let plot: FlexibleString?
    let duration: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case plot, duration
        case movieImage = "movie_image"
    }
}

struct XtreamEPGResponse: Codable, Sendable {
    let epgListings: [XtreamEPGListingDTO]?

    enum CodingKeys: String, CodingKey {
        case epgListings = "epg_listings"
    }
}

struct XtreamEPGListingDTO: Codable, Sendable {
    let id: FlexibleString?
    let title: FlexibleString?
    let description: FlexibleString?
    let start: FlexibleString?
    let end: FlexibleString?
    let startTimestamp: FlexibleString?
    let stopTimestamp: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case id, title, description, start, end
        case startTimestamp = "start_timestamp"
        case stopTimestamp = "stop_timestamp"
    }
}
