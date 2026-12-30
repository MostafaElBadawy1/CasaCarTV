import Testing
@testable import CarStreamTV

@MainActor
@Suite("Sharing the car screen")
struct CarScreenTests {
    @Test("a page stays on the phone when no car is connected")
    func noCar() throws {
        let container = try TestStorage().container()
        container.webApps.sendToCarPlay()
        #expect(!container.webApps.isProjectedToCarPlay)
    }

    @Test("sending a page to the car stops the stream, and a stream takes the screen back")
    func takesTurns() throws {
        let container = try TestStorage().container()
        container.store.carPlayMode = .connected
        container.player.play(item: Sample.item("bbc"))
        container.webApps.sendToCarPlay()
        #expect(container.webApps.isProjectedToCarPlay)
        #expect(container.player.currentItem == nil)

        container.player.play(item: Sample.item("bbc"))
        #expect(!container.webApps.isProjectedToCarPlay)
        container.player.stop()
    }

    @Test("typing without an open page reports that there is nowhere to type")
    func typingWithoutPage() async throws {
        #expect(await (try TestStorage()).container().webApps.typeOnPage("cats") == .noField)
    }
}
