import Foundation
import Testing
@testable import CarStreamTV

@MainActor
@Suite("App store")
struct AppStoreTests {
    @Test("favorites, history and settings survive a restart")
    func persistence() throws {
        let storage = try TestStorage()
        let first = storage.container()
        first.store.toggleFavorite(Sample.item("bbc"))
        first.store.recordWatchProgress(item: Sample.item("film", kind: .movie), position: 300, duration: 1000)
        first.settings.appearance = .light

        let second = storage.container()
        #expect(second.store.favorites.map(\.id) == ["bbc"])
        #expect(second.store.savedResumePosition(for: Sample.item("film", kind: .movie)) == 300)
        #expect(second.settings.appearance == .light)
        #expect(second.settings.autoReconnectLive)
    }

    @Test("signing in saves the playlist, its channels and the password")
    func addAccount() async throws {
        let storage = try TestStorage()
        let store = storage.container(xtream: XtreamStub(channels: [Sample.item("bbc")])).store
        let profile = try await store.addXtreamAccount(XtreamLogin(
            name: "Home", serverURL: "http://example.test", username: "u", password: "secret"
        ))
        #expect(store.activeProfileID == profile.id)
        #expect(store.catalog.liveChannels.map(\.id) == ["bbc"])
        #expect(storage.credentials.loadPassword(for: profile.id) == "secret")
    }

    @Test("a failed sign-in adds nothing")
    func failedAccount() async throws {
        let storage = try TestStorage()
        let store = storage.container(xtream: XtreamStub(fails: true)).store
        await #expect(throws: XtreamStub.Failure.self) {
            try await store.addXtreamAccount(XtreamLogin(
                name: "Home", serverURL: "http://example.test", username: "u", password: "secret"
            ))
        }
        #expect(store.profiles.isEmpty)
    }

    @Test("a program guide failure is not an error for the user")
    func failedGuide() async throws {
        let store = try TestStorage().container(xtream: XtreamStub(fails: true)).store
        store.profiles = [Sample.profile()]
        #expect(await store.loadEPGIfNeeded(for: Sample.item("bbc")).isEmpty)
    }
}
