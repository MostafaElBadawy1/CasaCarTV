import Foundation
import Testing
@testable import CarStreamTV

@Suite("Saving for the widget")
struct WidgetSnapshotStoreTests {
    private let storage = WidgetSnapshotStore(directory: .temporaryDirectory.appending(path: UUID().uuidString))

    private func snapshot(artwork: String) -> WidgetSnapshot {
        let media = WidgetMedia(id: "a", title: "A", detail: "", isLive: true, artworkFile: artwork)
        return WidgetSnapshot(accent: .lime, resume: nil, channels: [media])
    }

    @Test("reads back what was saved and drops old pictures")
    func roundTrip() throws {
        #expect(storage.load() == nil)
        try storage.save(snapshot(artwork: "old.png"), artwork: ["old.png": Data([1])])
        #expect(storage.artwork("old.png") == Data([1]))
        try storage.save(snapshot(artwork: "new.png"), artwork: ["new.png": Data([2])])
        #expect(storage.load() == snapshot(artwork: "new.png"))
        #expect(storage.artwork("new.png") == Data([2]))
        #expect(storage.artwork("old.png") == nil)
    }
}
