import Testing
@testable import CarStreamTV

@Suite("Catalog search")
struct CatalogSearchTests {
    private let channels = [
        Sample.item("Beyoncé Live", category: "1", categoryName: "Music"),
        Sample.item("BBC News", category: "2", categoryName: "News"),
        Sample.item("CNN", category: "2", categoryName: "News")
    ]

    @Test("ignores case and accents, and searches category names")
    func matching() {
        #expect(CatalogFilter.apply(channels, categoryID: nil, query: "beyonce").map(\.id) == ["Beyoncé Live"])
        #expect(CatalogFilter.apply(channels, categoryID: nil, query: "NEWS").map(\.id) == ["BBC News", "CNN"])
    }

    @Test("category and text combine")
    func combined() {
        #expect(CatalogFilter.apply(channels, categoryID: "2", query: "bbc").map(\.id) == ["BBC News"])
        #expect(CatalogFilter.apply(channels, categoryID: "1", query: "bbc").isEmpty)
        #expect(CatalogFilter.apply(channels, categoryID: nil, query: "  ") == channels)
    }

    @Test("results are limited, and blank text finds nothing")
    func limits() {
        var catalog = PlaylistCatalog.empty(for: Sample.playlistID)
        catalog.liveChannels = channels
        #expect(CatalogSearch.results(for: "news", in: catalog, limit: 1).channels.count == 1)
        #expect(CatalogSearch.results(for: " ", in: catalog, limit: 5).isEmpty)
    }
}
