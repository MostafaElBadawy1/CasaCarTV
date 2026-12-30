import Foundation

enum DemoStreamsProvider {
    static let demoProfileID = UUID(uuidString: "00000000-0000-0000-0000-00000000CA27")!

    static func makeDemoProfile() -> PlaylistProfile {
        PlaylistProfile(
            id: demoProfileID,
            name: "Public HLS Demo Streams",
            type: .demo,
            serverURL: "https://devstreaming-cdn.apple.com",
            username: "demo",
            preferredLiveFormat: .m3u8,
            lastSyncedAt: Date(),
            accountStatus: "Active (Built-in Demo)"
        )
    }

    static func makeDemoCatalog() -> PlaylistCatalog {
        let pid = demoProfileID
        let liveCat = MediaCategory(id: "demo_live", name: "Public Test Feeds", kind: .live)
        let vodCat = MediaCategory(id: "demo_vod", name: "Open Movies (HLS)", kind: .vod)

        let liveChannels: [MediaItem] = [
            MediaItem(
                id: "demo_live_1",
                playlistID: pid,
                kind: .live,
                title: "Apple Advanced HLS Stream",
                subtitle: "Public Test Feeds • 1080p",
                categoryID: liveCat.id,
                categoryName: liveCat.name,
                streamURL: URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8")!,
                fallbackStreamURL: nil,
                logoURL: nil,
                backdropURL: nil,
                streamID: "demo_1",
                epgChannelID: nil,
                rating: nil,
                year: nil,
                containerExtension: "m3u8",
                customHeaders: nil,
                seriesID: nil,
                seasonNumber: nil,
                episodeNumber: nil
            ),
            MediaItem(
                id: "demo_live_2",
                playlistID: pid,
                kind: .live,
                title: "Mux Live Test Feed",
                subtitle: "Public Test Feeds • Adaptive HLS",
                categoryID: liveCat.id,
                categoryName: liveCat.name,
                streamURL: URL(string: "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8")!,
                fallbackStreamURL: nil,
                logoURL: nil,
                backdropURL: nil,
                streamID: "demo_2",
                epgChannelID: nil,
                rating: nil,
                year: nil,
                containerExtension: "m3u8",
                customHeaders: nil,
                seriesID: nil,
                seasonNumber: nil,
                episodeNumber: nil
            )
        ]

        let movies: [MediaItem] = [
            MediaItem(
                id: "demo_vod_1",
                playlistID: pid,
                kind: .movie,
                title: "Big Buck Bunny (Open Movie)",
                subtitle: "Blender Foundation • HLS",
                categoryID: vodCat.id,
                categoryName: vodCat.name,
                streamURL: URL(string: "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8")!,
                fallbackStreamURL: nil,
                logoURL: nil,
                backdropURL: nil,
                streamID: "demo_vod_1",
                epgChannelID: nil,
                rating: "8.2",
                year: "2008",
                containerExtension: "m3u8",
                customHeaders: nil,
                seriesID: nil,
                seasonNumber: nil,
                episodeNumber: nil
            ),
            MediaItem(
                id: "demo_vod_2",
                playlistID: pid,
                kind: .movie,
                title: "Tears of Steel (Open Sci-Fi)",
                subtitle: "Blender Foundation • HLS",
                categoryID: vodCat.id,
                categoryName: vodCat.name,
                streamURL: URL(string: "https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8")!,
                fallbackStreamURL: nil,
                logoURL: nil,
                backdropURL: nil,
                streamID: "demo_vod_2",
                epgChannelID: nil,
                rating: "7.8",
                year: "2012",
                containerExtension: "m3u8",
                customHeaders: nil,
                seriesID: nil,
                seasonNumber: nil,
                episodeNumber: nil
            )
        ]

        return PlaylistCatalog(
            playlistID: pid,
            syncedAt: Date(),
            liveCategories: [liveCat],
            liveChannels: liveChannels,
            vodCategories: [vodCat],
            movies: movies,
            seriesCategories: [],
            series: []
        )
    }
}
