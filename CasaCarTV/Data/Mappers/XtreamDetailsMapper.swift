import Foundation

/// Turns an Xtream server's detail responses into movies, seasons and program guides.
struct XtreamDetailsMapper {
    let profile: PlaylistProfile
    let password: String

    func vodDetails(_ response: XtreamVODInfoResponse, item: MediaItem) -> VODDetails {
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

    func seriesDetails(_ response: XtreamSeriesInfoResponse, summary: SeriesSummary) -> SeriesDetails {
        let base = profile.normalizedServerURL
        let encodedUser = profile.username.urlPathSegment
        let encodedPass = password.urlPathSegment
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

    func programs(_ response: XtreamEPGResponse, streamID: String) -> [EPGProgram] {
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
}
