import Foundation
import Testing
@testable import CarStreamTV

@MainActor
@Suite("Links from the widget")
struct DeepLinkTests {
    @Test("a link survives odd characters in the ID")
    func roundTrip() throws {
        let link = DeepLink.play(itemID: "m3u_A&B=1 ?#/é")
        #expect(DeepLink(url: try #require(link.url)) == link)
    }

    @Test("ignores other links", arguments: ["https://example.com/play?id=1", "casacartv://delete?id=1", "casacartv://play", "casacartv://play?id="])
    func rejects(address: String) throws {
        #expect(DeepLink(url: try #require(URL(string: address))) == nil)
    }

    @Test("plays a saved channel and ignores an unknown one")
    func opens() throws {
        let container = try TestStorage().container()
        container.router.open(.play(itemID: "news"))
        #expect(!container.router.isPlayerPresented)
        container.store.toggleFavorite(Sample.item("news"))
        container.router.open(.play(itemID: "news"))
        #expect(container.router.isPlayerPresented)
        #expect(container.player.currentItem?.id == "news")
        container.player.stop()
    }
}
