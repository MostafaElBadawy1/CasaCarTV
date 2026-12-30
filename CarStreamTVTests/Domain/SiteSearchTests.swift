import Foundation
import Testing
@testable import CarStreamTV

@Suite("Site search")
struct SiteSearchTests {
    @Test("known video sites get their own results page", arguments: [
        ("https://m.youtube.com/watch?v=1", "https://m.youtube.com/results?search_query=lo-fi%20beats"),
        ("https://www.twitch.tv/", "https://m.twitch.tv/search?term=lo-fi%20beats"),
        ("https://vimeo.com/123", "https://vimeo.com/search?q=lo-fi%20beats"),
        ("https://www.dailymotion.com", "https://www.dailymotion.com/search/lo-fi%20beats/videos"),
        ("https://www.google.com", "https://www.google.com/search?q=lo-fi%20beats")
    ])
    func knownSites(page: String, expected: String) throws {
        let url = try #require(URL(string: page))
        #expect(SiteSearch.resultsURL(for: "lo-fi beats", on: url)?.absoluteString == expected)
    }

    @Test("special characters cannot change the query")
    func escapesReservedCharacters() throws {
        let url = try #require(URL(string: "https://m.youtube.com"))
        #expect(SiteSearch.resultsURL(for: "a&b=c#d+e", on: url)?.absoluteString
            == "https://m.youtube.com/results?search_query=a%26b%3Dc%23d%2Be")
    }

    @Test("lookalike and unknown hosts are not treated as known sites", arguments: [
        "https://notyoutube.com", "https://youtube.com.example.org", "https://example.com"
    ])
    func unknownSites(page: String) throws {
        let url = try #require(URL(string: page))
        #expect(SiteSearch.resultsURL(for: "x", on: url) == nil)
    }
}
