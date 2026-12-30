import Testing
@testable import CarStreamTV

@Suite("Playback queue")
struct PlaybackQueueTests {
    private let items = (0..<500).map { Sample.item("\($0)") }

    @Test("a large list is cut to a window that includes the item", arguments: [0, 1, 60, 250, 498, 499])
    func window(index: Int) {
        let queue = PlaybackQueue.window(around: items[index], in: items)
        #expect(queue.count == PlaybackQueue.maximumCount)
        #expect(queue.contains(items[index]))
    }

    @Test("next and previous wrap around", arguments: [(1, "0"), (-1, "1"), (4, "0"), (-5, "0")])
    func wraps(offset: Int, expected: String) {
        let queue = Array(items.prefix(3))
        #expect(PlaybackQueue.item(offset, from: queue[2], in: queue)?.id == expected)
    }

    @Test("an item outside the queue has no neighbor")
    func missing() {
        #expect(PlaybackQueue.item(1, from: items[9], in: []) == nil)
        #expect(PlaybackQueue.window(around: items[9], in: []) == [items[9]])
    }
}
