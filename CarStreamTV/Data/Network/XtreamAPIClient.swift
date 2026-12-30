import Foundation

/// Downloads data from an Xtream Codes server.
actor XtreamAPIClient: XtreamServicing {
    private let session: URLSession
    private let decoder = JSONDecoder()

    init(session: URLSession = XtreamAPIClient.makeSession()) {
        self.session = session
    }

    private static func makeSession() -> URLSession {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = true
        return URLSession(configuration: config)
    }

    func authenticate(profile: PlaylistProfile, password: String) async throws -> XtreamAccount {
        let url = try buildAPIURL(profile: profile, password: password, action: nil)
        let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
        guard !data.isEmpty else { throw XtreamAPIError.emptyResponse }

        do {
            let response = try decoder.decode(XtreamAuthResponse.self, from: data)
            guard let userInfo = response.userInfo, userInfo.isAuthorized else {
                let message = response.userInfo?.message?.value ?? "Invalid username, password, or expired account."
                throw XtreamAPIError.authenticationFailed(message)
            }
            return XtreamAccount(
                status: userInfo.status?.value ?? "Active",
                expirationDate: userInfo.expirationDate,
                maxConnections: userInfo.maxConnections?.value
            )
        } catch let error as XtreamAPIError {
            throw error
        } catch {
            throw XtreamAPIError.decodingFailed(error.localizedDescription)
        }
    }

    /// Lists are fetched one after another to keep memory low on catalogs of 30,000+ titles.
    func fetchFullCatalog(profile: PlaylistProfile, password: String) async throws -> PlaylistCatalog {
        let mapper = XtreamCatalogMapper(profile: profile, password: password)
        func list<DTO: Decodable>(_ action: String) async -> [DTO] {
            await fetchArrayOrEmpty(profile: profile, password: password, action: action)
        }

        let liveCategories = mapper.categories(await list("get_live_categories"), kind: .live, unnamed: "Uncategorized")
        let liveChannels = mapper.liveChannels(await list("get_live_streams"), categories: liveCategories)
        let vodCategories = mapper.categories(await list("get_vod_categories"), kind: .vod, unnamed: "Movies")
        let movies = mapper.movies(await list("get_vod_streams"), categories: vodCategories)
        let seriesCategories = mapper.categories(await list("get_series_categories"), kind: .series, unnamed: "Series")
        let series = mapper.series(await list("get_series"), categories: seriesCategories)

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

    func fetchVODDetails(item: MediaItem, profile: PlaylistProfile, password: String) async throws -> VODDetails {
        let url = try buildAPIURL(profile: profile, password: password, action: "get_vod_info", extraQuery: ["vod_id": item.streamID])
        let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
        let response = try decoder.decode(XtreamVODInfoResponse.self, from: data)
        return XtreamDetailsMapper(profile: profile, password: password).vodDetails(response, item: item)
    }

    func fetchSeriesDetails(summary: SeriesSummary, profile: PlaylistProfile, password: String) async throws -> SeriesDetails {
        let url = try buildAPIURL(profile: profile, password: password, action: "get_series_info", extraQuery: ["series_id": summary.seriesID])
        let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
        let response = try decoder.decode(XtreamSeriesInfoResponse.self, from: data)
        return XtreamDetailsMapper(profile: profile, password: password).seriesDetails(response, summary: summary)
    }

    func fetchShortEPG(streamID: String, profile: PlaylistProfile, password: String) async throws -> [EPGProgram] {
        let url = try buildAPIURL(profile: profile, password: password, action: "get_short_epg", extraQuery: ["stream_id": streamID, "limit": "6"])
        let data = try await fetchData(url: url, userAgent: profile.customUserAgent)
        let response = try decoder.decode(XtreamEPGResponse.self, from: data)
        return XtreamDetailsMapper(profile: profile, password: password).programs(response, streamID: streamID)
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
}
