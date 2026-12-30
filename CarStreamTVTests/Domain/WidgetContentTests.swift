import Foundation
import Testing
@testable import CarStreamTV

@Suite("What the widget shows")
struct WidgetContentTests {
    private let movie = Sample.item("movie", kind: .movie)
    private let news = Sample.item("news")
    private let sport = Sample.item("sport")

    @Test("resumes the last title and lists starred channels")
    func resumeAndChannels() {
        let content = WidgetContent(favorites: [news, sport, movie], history: [Sample.watched(movie, position: 412)], accent: .teal)
        #expect(content.snapshot.accent == .teal)
        #expect(content.snapshot.resume?.id == "movie")
        #expect(content.snapshot.resume?.progress == 0.4)
        #expect(content.snapshot.channels.map(\.id) == ["news", "sport"])
    }

    @Test("uses recent channels when none are starred, without repeating the first")
    func recentChannels() {
        let content = WidgetContent(favorites: [], history: [Sample.watched(news), Sample.watched(sport)], accent: .amber)
        #expect(content.snapshot.resume?.id == "news")
        #expect(content.snapshot.resume?.progress == nil)
        #expect(content.snapshot.channels.map(\.id) == ["sport"])
    }

    @Test("does not change for every second watched")
    func steadyProgress() {
        let first = WidgetContent(favorites: [], history: [Sample.watched(movie, position: 401)], accent: .amber)
        #expect(first == WidgetContent(favorites: [], history: [Sample.watched(movie, position: 409)], accent: .amber))
    }

    @Test("never contains the stream link, which holds the password")
    func noPassword() throws {
        let content = WidgetContent(favorites: [news], history: [Sample.watched(movie)], accent: .amber)
        let json = String(bytes: try JSONEncoder().encode(content.snapshot), encoding: .utf8)
        #expect(json?.contains("file:") == false)
        #expect(json?.contains("streamURL") == false)
    }
}
