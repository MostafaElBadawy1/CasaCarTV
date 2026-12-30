import Combine
import Foundation
import Testing
@testable import CarStreamTV

@MainActor
@Suite("Updating the widget")
struct WidgetPublisherTests {
    private let content = WidgetContent(favorites: [Sample.item("news")], history: [], accent: .coral)

    private func publisher(directory: URL, reload: @escaping () -> Void) -> WidgetPublisher {
        WidgetPublisher(
            content: Empty<WidgetContent, Never>(), storage: WidgetSnapshotStore(directory: directory), imageCache: ImageCache(), reload: reload
        )
    }

    @Test("saves the content, then redraws")
    func saves() async {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        var reloads = 0
        await publisher(directory: directory) { reloads += 1 }.publish(content)
        #expect(reloads == 1)
        #expect(WidgetSnapshotStore(directory: directory).load() == content.snapshot)
    }

    @Test("does not redraw when saving fails")
    func failure() async throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try Data().write(to: file)
        var reloads = 0
        await publisher(directory: file) { reloads += 1 }.publish(content)
        #expect(reloads == 0)
    }
}
