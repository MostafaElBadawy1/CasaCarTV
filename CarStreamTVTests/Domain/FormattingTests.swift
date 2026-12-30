import Testing
@testable import CarStreamTV

@Suite("Addresses, pages and times")
struct FormattingTests {
    @Test("typed text becomes an address or a search", arguments: [
        ("youtube.com", "https://youtube.com"),
        ("HTTP://example.com/a", "HTTP://example.com/a"),
        ("cat videos", "https://www.google.com/search?q=cat%20videos"),
        ("javascript:alert(1)", "https://www.google.com/search?q=javascript%3Aalert%281%29")
    ])
    func webAddress(input: String, expected: String) {
        #expect(WebAddress.url(from: input)?.absoluteString == expected)
    }

    @Test("blank text opens nothing")
    func blankAddress() { #expect(WebAddress.url(from: "   ") == nil) }

    @Test("pages cover every item exactly once")
    func pages() {
        let all = Array(0..<25)
        let pages = (0..<4).map { ListPage(all, page: $0, size: 10) }
        #expect(pages.flatMap(\.items) == all)
        #expect(pages.map(\.remaining) == [15, 5, 0, 0])
    }

    @Test("playback times", arguments: [(5.0, "0:05"), (245, "4:05"), (3729, "1:02:09"), (.nan, "0:00"), (-3, "0:00")])
    func clock(seconds: Double, expected: String) { #expect(PlaybackClock.text(seconds) == expected) }
}
