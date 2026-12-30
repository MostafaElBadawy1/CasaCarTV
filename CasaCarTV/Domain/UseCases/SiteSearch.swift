import Foundation

/// Builds a site's own search results address, so a search works even when no text field is selected.
enum SiteSearch {
    private struct Site {
        let host: String
        let prefix: String
        var suffix = ""
    }

    private static let sites = [
        Site(host: "youtube.com", prefix: "https://m.youtube.com/results?search_query="),
        Site(host: "twitch.tv", prefix: "https://m.twitch.tv/search?term="),
        Site(host: "vimeo.com", prefix: "https://vimeo.com/search?q="),
        Site(host: "dailymotion.com", prefix: "https://www.dailymotion.com/search/", suffix: "/videos"),
        Site(host: "google.com", prefix: "https://www.google.com/search?q=")
    ]

    /// Returns nil when the site isn't one we know how to search.
    static func resultsURL(for query: String, on page: URL) -> URL? {
        guard let host = page.host()?.lowercased(),
              let site = sites.first(where: { host == $0.host || host.hasSuffix("." + $0.host) }),
              let encoded = query.addingPercentEncoding(withAllowedCharacters: unreserved) else { return nil }
        return URL(string: site.prefix + encoded + site.suffix)
    }

    /// RFC 3986 unreserved characters only, so `&`, `=`, `#` and `/` in a query stay part of the query.
    private static let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}
