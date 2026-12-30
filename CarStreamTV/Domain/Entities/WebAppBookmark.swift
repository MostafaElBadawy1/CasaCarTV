/// A website the user can open and send to the car screen.
struct WebAppBookmark: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var urlString: String
    var symbolName: String
    var isBuiltIn: Bool

    static let builtInApps: [WebAppBookmark] = [
        WebAppBookmark(
            id: "builtin_youtube",
            name: "YouTube",
            urlString: "https://m.youtube.com",
            symbolName: "play.rectangle.fill",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_twitch",
            name: "Twitch",
            urlString: "https://m.twitch.tv",
            symbolName: "gamecontroller.fill",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_kick",
            name: "Kick",
            urlString: "https://kick.com",
            symbolName: "bolt.fill",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_plex",
            name: "Plex",
            urlString: "https://app.plex.tv/desktop",
            symbolName: "play.square.stack.fill",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_vimeo",
            name: "Vimeo",
            urlString: "https://vimeo.com",
            symbolName: "video.fill",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_dailymotion",
            name: "Dailymotion",
            urlString: "https://www.dailymotion.com",
            symbolName: "film.circle.fill",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_google",
            name: "Web Search",
            urlString: "https://www.google.com",
            symbolName: "globe",
            isBuiltIn: true
        ),
        WebAppBookmark(
            id: "builtin_netflix",
            name: "Netflix",
            urlString: "https://www.netflix.com",
            symbolName: "sparkles.tv.fill",
            isBuiltIn: true
        )
    ]
}
