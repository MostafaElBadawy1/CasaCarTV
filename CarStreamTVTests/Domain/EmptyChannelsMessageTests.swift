import Testing
@testable import CarStreamTV

@Suite("Empty channel list in the car")
struct EmptyChannelsMessageTests {
    @Test("a playlist that is still loading is not reported as empty")
    func loading() {
        #expect(EmptyChannelsMessage.text(playlistName: "Home", isLoading: true) == "Loading Home…")
        #expect(EmptyChannelsMessage.text(playlistName: "Home", isLoading: false) == "Home has no channels yet.")
        #expect(EmptyChannelsMessage.text(playlistName: nil, isLoading: true).contains("add a playlist"))
    }
}
