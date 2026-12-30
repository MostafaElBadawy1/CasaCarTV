import Testing
@testable import CarStreamTV

@Suite("Guessing what a category is about")
struct ChannelGenreTests {
    @Test("knows common names", arguments: [
        ("AR| SPORTS HD", ChannelGenre.sports), ("beIN Sport", .sports), ("قنوات الرياضة", .sports),
        ("World News", .news), ("الأخبار", .news), ("Kids & Cartoon", .kids), ("أطفال", .kids),
        ("Movies 24/7", .movies), ("أفلام عربية", .movies), ("موسيقى", .music)
    ])
    func known(name: String, expected: ChannelGenre) {
        #expect(ChannelGenre(categoryName: name) == expected)
    }

    @Test("leaves other names unmarked", arguments: ["General", "Egypt", "", "4K"])
    func unknown(name: String) {
        #expect(ChannelGenre(categoryName: name) == nil)
    }
}
