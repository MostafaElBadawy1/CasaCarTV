import Testing
@testable import CarStreamTV

@Suite("M3U parser")
struct M3UParserTests {
    @Test("reads names, groups, logos and headers")
    func fullEntry() throws {
        let catalog = try M3UParser.parse(content: """
        #EXTM3U
        #EXTINF:-1 tvg-id="bbc.uk" tvg-logo="http://a.test/b.png" group-title="News",BBC One
        #EXTVLCOPT:http-user-agent=Custom
        http://a.test/live.m3u8
        #EXTINF:-1,A Film
        http://a.test/film.mp4
        """, profile: Sample.profile())
        let channel = try #require(catalog.liveChannels.first)
        #expect(channel.title == "BBC One")
        #expect(channel.logoURL?.absoluteString == "http://a.test/b.png")
        #expect(channel.customHeaders?["User-Agent"] == "Custom")
        #expect(catalog.liveCategories.map(\.name) == ["News"])
        #expect(catalog.movies.map(\.title) == ["A Film"])
        #expect(catalog.movies.first?.customHeaders?["User-Agent"] != "Custom")
    }

    @Test("skips lines that are not web addresses")
    func skipsBadLines() throws {
        let catalog = try M3UParser.parse(content: "file:///etc/passwd\nnot a link\nhttps://a.test/x", profile: Sample.profile())
        #expect(catalog.liveChannels.count == 1)
    }

    @Test("an empty playlist is an error")
    func empty() {
        #expect(throws: M3UParserError.self) { try M3UParser.parse(content: "#EXTM3U", profile: Sample.profile()) }
    }
}
