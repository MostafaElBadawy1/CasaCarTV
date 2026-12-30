import Foundation

/// Builds a site's own search results address, so a search works even when no text field is selected.
enum SiteSearch {
    private static let sites: [(host: String, prefix: String, suffix: String)] = [
        ("youtube.com", "https://m.youtube.com/results?search_query=", ""),
        ("twitch.tv", "https://m.twitch.tv/search?term=", ""),
        ("vimeo.com", "https://vimeo.com/search?q=", ""),
        ("dailymotion.com", "https://www.dailymotion.com/search/", "/videos"),
        ("google.com", "https://www.google.com/search?q=", "")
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
