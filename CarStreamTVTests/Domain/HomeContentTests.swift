import Testing
@testable import CarStreamTV

@Suite("Home content")
struct HomeContentTests {
    @Test("continue skips a finished movie but keeps it under Recent")
    func skipsFinished() {
        let done = Sample.watched(Sample.item("done", kind: .movie), position: 990)
        let half = Sample.watched(Sample.item("half", kind: .movie), position: 500)
        let content = HomeContent(favorites: [], history: [done, half], liveChannels: [])
        #expect(content.continueEntry?.id == "half")
        #expect(content.recent.map(\.id) == ["done"])
    }

    @Test("live channels can always be continued")
    func liveContinues() {
        let content = HomeContent(favorites: [], history: [Sample.watched(Sample.item("bbc"), position: 0, duration: 0)], liveChannels: [])
        #expect(content.continueEntry?.id == "bbc")
        #expect(content.recent.isEmpty)
    }

    @Test("starred channels replace suggestions, and starred movies get their own row")
    func favorites() {
        let movie = Sample.item("movie", kind: .movie)
        let content = HomeContent(favorites: [movie, Sample.item("starred")], history: [], liveChannels: [Sample.item("other")])
        #expect(content.hasFavoriteChannels)
        #expect(content.channels.map(\.id) == ["starred"])
        #expect(content.savedTitles == [movie])
    }

    @Test("suggests the first channels when nothing is starred")
    func suggestions() {
        let content = HomeContent(favorites: [], history: [], liveChannels: (0..<50).map { Sample.item("\($0)") })
        #expect(!content.hasFavoriteChannels)
        #expect(content.channels.count == HomeContent.channelLimit)
    }

    @Test("a new user sees nothing to continue")
    func empty() {
        let content = HomeContent(favorites: [], history: [], liveChannels: [])
        #expect(content.continueEntry == nil)
        #expect(content.channels.isEmpty && content.recent.isEmpty && content.savedTitles.isEmpty)
    }
}
