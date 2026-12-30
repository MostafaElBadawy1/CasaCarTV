/// Talks to an Xtream Codes server.
protocol XtreamServicing: Sendable {
    func authenticate(profile: PlaylistProfile, password: String) async throws -> XtreamAccount
    func fetchFullCatalog(profile: PlaylistProfile, password: String) async throws -> PlaylistCatalog
    func fetchVODDetails(item: MediaItem, profile: PlaylistProfile, password: String) async throws -> VODDetails
    func fetchSeriesDetails(summary: SeriesSummary, profile: PlaylistProfile, password: String) async throws -> SeriesDetails
    func fetchShortEPG(streamID: String, profile: PlaylistProfile, password: String) async throws -> [EPGProgram]
}
