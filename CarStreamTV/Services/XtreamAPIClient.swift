import Foundation

enum XtreamAPIError: LocalizedError {
    case invalidURL
    case authenticationFailed(String)
    case httpError(Int)
    case decodingFailed(String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL. Include host and port (e.g. http://example.com:8080)."
        case .authenticationFailed(let reason):
            return "Authentication failed: \(reason)"
        case .httpError(let code):
            return "Server returned HTTP \(code)."
        case .decodingFailed(let detail):
            return "Could not parse server response: \(detail)"
        case .emptyResponse:
            return "Server returned an empty response."
        }
    }
}

actor XtreamAPIClient {
    static let shared = XtreamAPIClient()

    private let session: URLSession
    private let decoder: JSONDecoder

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = true
        self.session = URLSession(configuration: config)
        self.decoder = JSONDecoder()
    }

    // MARK: - Authentication

    func authenticate(profile: PlaylistProfile, password: String) async throws -> XtreamAuthResponse {
        let url = try buildAPIURL(profile: profile, password: password, action: nil)
        let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
        guard !data.isEmpty else { throw XtreamAPIError.emptyResponse }

        do {
            let response = try decoder.decode(XtreamAuthResponse.self, from: data)
            guard let userInfo = response.userInfo, userInfo.isAuthorized else {
                let message = response.userInfo?.message?.value ?? "Invalid username, password, or expired account."
                throw XtreamAPIError.authenticationFailed(message)
            }
            return response
        } catch let error as XtreamAPIError {
            throw error
        } catch {
            throw XtreamAPIError.decodingFailed(error.localizedDescription)
        }
    }

    // MARK: - Full Catalog Sync (Sequential to keep peak RAM low on 30k+ catalogs)

    func fetchFullCatalog(profile: PlaylistProfile, password: String) async throws -> PlaylistCatalog {
        let base = profile.normalizedServerURL
        let encodedUser = urlPathSegment(profile.username)
        let encodedPass = urlPathSegment(password)
        let headers = ["User-Agent": profile.customUserAgent]

        // 1. Live TV
        let liveCatsDTO: [XtreamCategoryDTO] = await fetchArrayOrEmpty(profile: profile, password: password, action: "get_live_categories")
        let liveCategories = deduplicateCategories(liveCatsDTO.map {
            MediaCategory(id: $0.categoryID.value, name: $0.categoryName.value.nilIfBlank ?? "Uncategorized", kind: .live)
        })
        let liveCatMap = Dictionary(liveCategories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })

        let liveStreamsDTO: [XtreamLiveStreamDTO] = await fetchArrayOrEmpty(profile: profile, password: password, action: "get_live_streams")
        let primaryExt = profile.preferredLiveFormat.rawValue
        let fallbackExt = profile.preferredLiveFormat == .m3u8 ? "ts" : "m3u8"

        var seenLiveIDs = Set<String>()
        var liveChannels: [MediaItem] = []
        liveChannels.reserveCapacity(liveStreamsDTO.count)

        for dto in liveStreamsDTO {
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

        // 2. Movies (VOD)
        let vodCatsDTO: [XtreamCategoryDTO] = await fetchArrayOrEmpty(profile: profile, password: password, action: "get_vod_categories")
        let vodCategories = deduplicateCategories(vodCatsDTO.map {
            MediaCategory(id: $0.categoryID.value, name: $0.categoryName.value.nilIfBlank ?? "Movies", kind: .vod)
        })
        let vodCatMap = Dictionary(vodCategories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })

        let vodStreamsDTO: [XtreamVODStreamDTO] = await fetchArrayOrEmpty(profile: profile, password: password, action: "get_vod_streams")
        var seenVodIDs = Set<String>()
        var movies: [MediaItem] = []
        movies.reserveCapacity(vodStreamsDTO.count)

        for dto in vodStreamsDTO {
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

        // 3. Series
        let seriesCatsDTO: [XtreamCategoryDTO] = await fetchArrayOrEmpty(profile: profile, password: password, action: "get_series_categories")
        let seriesCategories = deduplicateCategories(seriesCatsDTO.map {
            MediaCategory(id: $0.categoryID.value, name: $0.categoryName.value.nilIfBlank ?? "Series", kind: .series)
        })
        let seriesCatMap = Dictionary(seriesCategories.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })

        let seriesDTO: [XtreamSeriesDTO] = await fetchArrayOrEmpty(profile: profile, password: password, action: "get_series")
        var seenSeriesIDs = Set<String>()
        var series: [SeriesSummary] = []
        series.reserveCapacity(seriesDTO.count)

        for dto in seriesDTO {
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

        return PlaylistCatalog(
            playlistID: profile.id,
            syncedAt: Date(),
            liveCategories: liveCategories,
            liveChannels: liveChannels,
            vodCategories: vodCategories,
            movies: movies,
            seriesCategories: seriesCategories,
            series: series
        )
    }

    private func deduplicateCategories(_ categories: [MediaCategory]) -> [MediaCategory] {
        var seen = Set<String>()
        return categories.filter { seen.insert($0.id).inserted }
    }

    private func safeURL(_ raw: String?) -> URL? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return URL(string: trimmed)
    }

    // MARK: - VOD & Series Details

    func fetchVODDetails(item: MediaItem, profile: PlaylistProfile, password: String) async throws -> VODDetails {
        let url = try buildAPIURL(profile: profile, password: password, action: "get_vod_info", extraQuery: ["vod_id": item.streamID])
        let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
        let response = try decoder.decode(XtreamVODInfoResponse.self, from: data)
        let info = response.info
        let backdrop = URL(string: info?.backdropPath?.first ?? info?.movieImage?.value ?? "")
        return VODDetails(
            item: item,
            plot: info?.plot?.value.nilIfBlank,
            cast: info?.cast?.value.nilIfBlank,
            director: info?.director?.value.nilIfBlank,
            genre: info?.genre?.value.nilIfBlank,
            duration: info?.duration?.value.nilIfBlank,
            releaseDate: info?.releaseDate?.value.nilIfBlank,
            rating: info?.rating?.value.nilIfBlank ?? item.rating,
            backdropURL: backdrop ?? item.logoURL
        )
    }

    func fetchSeriesDetails(summary: SeriesSummary, profile: PlaylistProfile, password: String) async throws -> SeriesDetails {
        let url = try buildAPIURL(profile: profile, password: password, action: "get_series_info", extraQuery: ["series_id": summary.seriesID])
        let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
        let response = try decoder.decode(XtreamSeriesInfoResponse.self, from: data)

        let base = profile.normalizedServerURL
        let encodedUser = urlPathSegment(profile.username)
        let encodedPass = urlPathSegment(password)
        let headers = ["User-Agent": profile.customUserAgent]

        let episodesBySeason = response.episodes ?? [:]
        var seasons: [SeasonGroup] = []

        for (seasonKey, dtoList) in episodesBySeason {
            let seasonNum = Int(seasonKey) ?? dtoList.first?.season?.value ?? 1
            let sortedDTOs = dtoList.sorted { ($0.episodeNum?.value ?? 0) < ($1.episodeNum?.value ?? 0) }
            let episodes: [MediaItem] = sortedDTOs.compactMap { ep in
                let epID = ep.id.value
                let ext = ep.containerExtension?.value.nilIfBlank ?? "mp4"
                guard let streamURL = URL(string: "\(base)/series/\(encodedUser)/\(encodedPass)/\(epID).\(ext)") else {
                    return nil
                }
                let epNum = ep.episodeNum?.value ?? 0
                let epTitle = ep.title?.value.nilIfBlank ?? "Episode \(epNum)"
                return MediaItem(
                    id: "ep_\(profile.id.uuidString)_\(epID)",
                    playlistID: profile.id,
                    kind: .episode,
                    title: epTitle,
                    subtitle: "\(summary.name) • S\(String(format: "%02d", seasonNum))E\(String(format: "%02d", epNum))",
                    categoryID: summary.categoryID,
                    categoryName: summary.name,
                    streamURL: streamURL,
                    fallbackStreamURL: ext.lowercased() != "mp4"
                        ? URL(string: "\(base)/series/\(encodedUser)/\(encodedPass)/\(epID).mp4")
                        : nil,
                    logoURL: URL(string: ep.info?.movieImage?.value ?? "") ?? summary.coverURL,
                    backdropURL: summary.backdropURL,
                    streamID: epID,
                    epgChannelID: nil,
                    rating: summary.rating,
                    year: summary.releaseDate,
                    containerExtension: ext,
                    customHeaders: headers,
                    seriesID: summary.seriesID,
                    seasonNumber: seasonNum,
                    episodeNumber: epNum
                )
            }
            if !episodes.isEmpty {
                seasons.append(SeasonGroup(id: seasonNum, seasonNumber: seasonNum, title: "Season \(seasonNum)", episodes: episodes))
            }
        }

        seasons.sort { $0.seasonNumber < $1.seasonNumber }
        return SeriesDetails(summary: summary, seasons: seasons)
    }

    // MARK: - Short EPG

    func fetchShortEPG(streamID: String, profile: PlaylistProfile, password: String, limit: Int = 6) async throws -> [EPGProgram] {
        let url = try buildAPIURL(
            profile: profile,
            password: password,
            action: "get_short_epg",
            extraQuery: ["stream_id": streamID, "limit": String(limit)]
        )
        let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
        let response = try decoder.decode(XtreamEPGResponse.self, from: data)
        let listings = response.epgListings ?? []

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")

        return listings.enumerated().compactMap { index, dto in
            let title = decodeBase64OrPlain(dto.title?.value)
            guard !title.isEmpty else { return nil }
            let desc = decodeBase64OrPlain(dto.description?.value)

            let startDate: Date? = {
                if let rawTS = dto.startTimestamp?.value, let ts = TimeInterval(rawTS), ts > 0 {
                    return Date(timeIntervalSince1970: ts)
                }
                if let rawStr = dto.start?.value {
                    return dateFormatter.date(from: rawStr)
                }
                return nil
            }()

            let endDate: Date? = {
                if let rawTS = dto.stopTimestamp?.value, let ts = TimeInterval(rawTS), ts > 0 {
                    return Date(timeIntervalSince1970: ts)
                }
                if let rawStr = dto.end?.value {
                    return dateFormatter.date(from: rawStr)
                }
                return nil
            }()

            guard let start = startDate, let end = endDate else { return nil }
            return EPGProgram(
                id: dto.id?.value.nilIfBlank ?? "\(streamID)_\(index)",
                title: title,
                description: desc,
                start: start,
                end: end
            )
        }
    }

    // MARK: - Helpers

    private func fetchArrayOrEmpty<T: Decodable>(
        profile: PlaylistProfile,
        password: String,
        action: String
    ) async -> [T] {
        do {
            let url = try buildAPIURL(profile: profile, password: password, action: action)
            let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
            guard !data.isEmpty else { return [] }
            return (try? decoder.decode([T].self, from: data)) ?? []
        } catch {
            return []
        }
    }

    private func buildAPIURL(
        profile: PlaylistProfile,
        password: String,
        action: String?,
        extraQuery: [String: String] = [:]
    ) throws -> URL {
        guard var components = URLComponents(string: "\(profile.normalizedServerURL)/player_api.php") else {
            throw XtreamAPIError.invalidURL
        }
        var items = [
            URLQueryItem(name: "username", value: profile.username),
            URLQueryItem(name: "password", value: password)
        ]
        if let action {
            items.append(URLQueryItem(name: "action", value: action))
        }
        for (k, v) in extraQuery {
            items.append(URLQueryItem(name: k, value: v))
        }
        components.queryItems = items
        guard let url = components.url else { throw XtreamAPIError.invalidURL }
        return url
    }

    private func fetchData(url: URL, userAgent: String) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw XtreamAPIError.httpError(http.statusCode)
        }
        return data
    }

    private func decodeBase64OrPlain(_ raw: String?) -> String {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return ""
        }
        if let data = Data(base64Encoded: raw, options: .ignoreUnknownCharacters),
           let decoded = String(data: data, encoding: .utf8),
           !decoded.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return decoded.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return raw
    }

    private func urlPathSegment(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? value
    }
}

extension String {
    var nilIfBlank: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
