import Foundation

/// Turns whatever the user typed into an address: a URL as is, anything else as a web search.
enum WebAddress {
    static func url(from input: String) -> URL? {
        guard let text = input.nilIfBlank else { return nil }
        if hasWebScheme(text) { return URL(string: text) }
        if text.contains("."), !text.contains(" ") { return URL(string: "https://" + text) }
        return URL(string: "https://www.google.com").flatMap { SiteSearch.resultsURL(for: text, on: $0) }
    }

    private static func hasWebScheme(_ text: String) -> Bool {
        let lowered = text.lowercased()
        return lowered.hasPrefix("https://") || lowered.hasPrefix("http://")
    }
}
