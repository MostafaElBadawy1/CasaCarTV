import Foundation
@testable import CarStreamTV

/// A server that answers from memory, or fails every call.
struct XtreamStub: XtreamServicing {
    struct Failure: Error {}

    var channels: [MediaItem] = []
    var programs: [EPGProgram] = []
    var fails = false

    private func check() throws {
        if fails { throw Failure() }
    }

    func authenticate(profile: PlaylistProfile, password: String) async throws -> XtreamAccount {
        try check()
        return XtreamAccount(status: "Active", expirationDate: nil, maxConnections: 2)
    }

    func fetchFullCatalog(profile: PlaylistProfile, password: String) async throws -> PlaylistCatalog {
        try check()
        var catalog = PlaylistCatalog.empty(for: profile.id)
        catalog.syncedAt = .now
        catalog.liveChannels = channels
        return catalog
    }

    func fetchVODDetails(item: MediaItem, profile: PlaylistProfile, password: String) async throws -> VODDetails { throw Failure() }

    func fetchSeriesDetails(summary: SeriesSummary, profile: PlaylistProfile, password: String) async throws -> SeriesDetails { throw Failure() }

    func fetchShortEPG(streamID: String, profile: PlaylistProfile, password: String) async throws -> [EPGProgram] {
        try check()
        return programs
    }
}
