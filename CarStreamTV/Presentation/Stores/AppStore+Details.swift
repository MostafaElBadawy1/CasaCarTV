import Foundation

/// Program guide, movie and series details, loaded on demand.
extension AppStore {
    func loadEPGIfNeeded(for item: MediaItem) async -> [EPGProgram] {
        guard item.isLive else { return [] }
        if let cached = epgByStreamID[item.streamID], !cached.isEmpty {
            return cached
        }
        guard let profile = profiles.first(where: { $0.id == item.playlistID }),
              profile.type == .xtream else {
            return []
        }
        let password = credentials.loadPassword(for: profile.id) ?? ""
        do {
            let programs = try await xtream.fetchShortEPG(
                streamID: item.streamID,
                profile: profile,
                password: password
            )
            epgByStreamID[item.streamID] = programs
            return programs
        } catch {
            return []
        }
    }

    func currentProgram(for item: MediaItem) -> EPGProgram? {
        guard let programs = epgByStreamID[item.streamID] else { return nil }
        return programs.first(where: { $0.isNowPlaying }) ?? programs.first
    }

    func fetchVODDetails(for item: MediaItem) async throws -> VODDetails {
        guard let profile = profiles.first(where: { $0.id == item.playlistID }),
              profile.type == .xtream else {
            return VODDetails(
                item: item,
                plot: item.subtitle,
                cast: nil,
                director: nil,
                genre: item.categoryName,
                duration: nil,
                releaseDate: item.year,
                rating: item.rating,
                backdropURL: item.backdropURL ?? item.logoURL
            )
        }
        let password = credentials.loadPassword(for: profile.id) ?? ""
        return try await xtream.fetchVODDetails(item: item, profile: profile, password: password)
    }

    func fetchSeriesDetails(for summary: SeriesSummary) async throws -> SeriesDetails {
        guard let profile = profiles.first(where: { $0.id == summary.playlistID }),
              profile.type == .xtream else {
            return SeriesDetails(summary: summary, seasons: [])
        }
        let password = credentials.loadPassword(for: profile.id) ?? ""
        return try await xtream.fetchSeriesDetails(summary: summary, profile: profile, password: password)
    }
}
