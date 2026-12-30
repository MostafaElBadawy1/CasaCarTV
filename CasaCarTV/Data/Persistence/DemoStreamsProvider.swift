import Foundation

/// Free public test streams, so the app can be tried without a playlist.
enum DemoStreamsProvider {
    static let demoProfileID = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0xCA, 0x27))

    private static let live = MediaCategory(id: "demo_live", name: "Sample channels", kind: .live)
    private static let movies = MediaCategory(id: "demo_vod", name: "Open movies", kind: .vod)

    static func makeDemoProfile() -> PlaylistProfile {
        PlaylistProfile(
            id: demoProfileID,
            name: "Sample channels",
            type: .demo,
            serverURL: "https://devstreaming-cdn.apple.com",
            username: "demo",
            preferredLiveFormat: .m3u8,
            lastSyncedAt: Date(),
            accountStatus: "Active"
        )
    }

    static func makeDemoCatalog() -> PlaylistCatalog {
        PlaylistCatalog(
            playlistID: demoProfileID,
            syncedAt: Date(),
            liveCategories: [live],
            liveChannels: [
                stream("live_1", "Apple test stream", in: live, at: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8"),
                stream("live_2", "Mux test stream", in: live, at: "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8")
            ].compactMap { $0 },
            vodCategories: [movies],
            movies: [
                stream("vod_1", "Big Buck Bunny", in: movies, year: "2008", at: "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8"),
                stream(
                    "vod_2", "Tears of Steel", in: movies, year: "2012",
                    at: "https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8"
                )
            ].compactMap { $0 },
            seriesCategories: [],
            series: []
        )
    }

    private static func stream(_ id: String, _ title: String, in category: MediaCategory, year: String? = nil, at address: String) -> MediaItem? {
        guard let url = URL(string: address) else { return nil }
        return MediaItem(
            id: "demo_\(id)", playlistID: demoProfileID, kind: category.kind == .live ? .live : .movie, title: title,
            subtitle: category.name, categoryID: category.id, categoryName: category.name, streamURL: url, fallbackStreamURL: nil,
            logoURL: nil, backdropURL: nil, streamID: "demo_\(id)", epgChannelID: nil, rating: nil, year: year,
            containerExtension: "m3u8", customHeaders: nil, seriesID: nil, seasonNumber: nil, episodeNumber: nil
        )
    }
}
