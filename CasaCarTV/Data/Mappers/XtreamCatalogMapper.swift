import Foundation

/// Turns an Xtream server's raw lists into the app's own channels, movies and series.
struct XtreamCatalogMapper {
    let profile: PlaylistProfile
    let password: String

    func categories(_ dtos: [XtreamCategoryDTO], kind: MediaCategory.CategoryKind, unnamed: String) -> [MediaCategory] {
        var seen = Set<String>()
        return dtos
            .map { MediaCategory(id: $0.categoryID.value, name: $0.categoryName.value.nilIfBlank ?? unnamed, kind: kind) }
            .filter { seen.insert($0.id).inserted }
    }

    func liveChannels(_ liveDTOs: [XtreamLiveStreamDTO], categories: [MediaCategory]) -> [MediaItem] {
        let base = profile.normalizedServerURL
        let encodedUser = profile.username.urlPathSegment
        let encodedPass = password.urlPathSegment
        let headers = ["User-Agent": profile.customUserAgent]

        let liveCatMap = Dictionary(categories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })

        let primaryExt = profile.preferredLiveFormat.rawValue
        let fallbackExt = profile.preferredLiveFormat == .m3u8 ? "ts" : "m3u8"

        var seenLiveIDs = Set<String>()
        var liveChannels: [MediaItem] = []
        liveChannels.reserveCapacity(liveDTOs.count)

        for dto in liveDTOs {
            let sid = String(dto.streamID.value)
            let itemID = "live_\(profile.id.uuidString)_\(sid)"
            guard seenLiveIDs.insert(itemID).inserted else { continue }
            guard let primaryURL = URL(string: "\(base)/live/\(encodedUser)/\(encodedPass)/\(sid).\(primaryExt)") else {
                continue
            }
            let fallbackURL = URL(string: "\(base)/live/\(encodedUser)/\(encodedPass)/\(sid).\(fallbackExt)")
            let catID = dto.categoryID?.value ?? "0"
            let catName = liveCatMap[catID] ?? "Live TV"
            liveChannels.append(MediaItem(
                id: itemID,
                playlistID: profile.id,
                kind: .live,
                title: dto.name?.value.nilIfBlank ?? "Channel \(sid)",
                subtitle: catName,
                categoryID: catID,
                categoryName: catName,
                streamURL: primaryURL,
                fallbackStreamURL: fallbackURL,
                logoURL: safeURL(dto.streamIcon?.value),
                backdropURL: nil,
                streamID: sid,
                epgChannelID: dto.epgChannelID?.value.nilIfBlank,
                rating: nil,
                year: nil,
                containerExtension: primaryExt,
                customHeaders: headers,
                seriesID: nil,
                seasonNumber: nil,
                episodeNumber: nil
            ))
        }
        return liveChannels
    }

    func movies(_ vodDTOs: [XtreamVODStreamDTO], categories: [MediaCategory]) -> [MediaItem] {
        let base = profile.normalizedServerURL
        let encodedUser = profile.username.urlPathSegment
        let encodedPass = password.urlPathSegment
        let headers = ["User-Agent": profile.customUserAgent]

        let vodCatMap = Dictionary(categories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })

        var seenVodIDs = Set<String>()
        var movies: [MediaItem] = []
        movies.reserveCapacity(vodDTOs.count)

        for dto in vodDTOs {
            let sid = String(dto.streamID.value)
            let itemID = "vod_\(profile.id.uuidString)_\(sid)"
            guard seenVodIDs.insert(itemID).inserted else { continue }
            let ext = dto.containerExtension?.value.nilIfBlank ?? "mp4"
            guard let streamURL = URL(string: "\(base)/movie/\(encodedUser)/\(encodedPass)/\(sid).\(ext)") else {
                continue
            }
            let fallbackURL = ext.lowercased() != "mp4"
                ? URL(string: "\(base)/movie/\(encodedUser)/\(encodedPass)/\(sid).mp4")
                : nil
            let catID = dto.categoryID?.value ?? "0"
            let catName = vodCatMap[catID] ?? "Movies"
            let rating = dto.rating?.value.nilIfBlank
            movies.append(MediaItem(
                id: itemID,
                playlistID: profile.id,
                kind: .movie,
                title: dto.name?.value.nilIfBlank ?? "Movie \(sid)",
                subtitle: rating.map { "★ \($0) • \(catName)" } ?? catName,
                categoryID: catID,
                categoryName: catName,
                streamURL: streamURL,
                fallbackStreamURL: fallbackURL,
                logoURL: safeURL(dto.streamIcon?.value),
                backdropURL: nil,
                streamID: sid,
                epgChannelID: nil,
                rating: rating,
                year: nil,
                containerExtension: ext,
                customHeaders: headers,
                seriesID: nil,
                seasonNumber: nil,
                episodeNumber: nil
            ))
        }
        return movies
    }

    func series(_ seriesDTOs: [XtreamSeriesDTO], categories: [MediaCategory]) -> [SeriesSummary] {
        let seriesCatMap = Dictionary(categories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })

        var seenSeriesIDs = Set<String>()
        var series: [SeriesSummary] = []
        series.reserveCapacity(seriesDTOs.count)

        for dto in seriesDTOs {
            let sid = String(dto.seriesID.value)
            let itemID = "series_\(profile.id.uuidString)_\(sid)"
            guard seenSeriesIDs.insert(itemID).inserted else { continue }
            let catID = dto.categoryID?.value ?? "0"
            series.append(SeriesSummary(
                id: itemID,
                playlistID: profile.id,
                seriesID: sid,
                name: dto.name?.value.nilIfBlank ?? "Series \(sid)",
                categoryID: catID,
                categoryName: seriesCatMap[catID] ?? "Series",
                coverURL: safeURL(dto.cover?.value),
                backdropURL: safeURL(dto.backdropPath?.first),
                plot: dto.plot?.value.nilIfBlank,
                cast: dto.cast?.value.nilIfBlank,
                director: dto.director?.value.nilIfBlank,
                genre: dto.genre?.value.nilIfBlank,
                releaseDate: dto.releaseDate?.value.nilIfBlank,
                rating: dto.rating?.value.nilIfBlank
            ))
        }
        return series
    }

    private func safeURL(_ raw: String?) -> URL? {
        raw?.nilIfBlank.flatMap(URL.init(string:))
    }
}
