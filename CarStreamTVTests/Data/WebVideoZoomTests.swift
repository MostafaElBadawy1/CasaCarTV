import Foundation
import Testing
import WebKit
@testable import CarStreamTV

/// Runs against a real web view, because the button and the page disagreed about what was enlarged.
@MainActor
@Suite("Filling the screen with a web video", .serialized)
struct WebVideoZoomTests {
    private let webApps: WebAppsManager

    init() throws {
        let defaults = try #require(UserDefaults(suiteName: "WebVideoZoomTests"))
        webApps = WebAppsManager(bookmarkStorage: BookmarkStorage(defaults: defaults))
        webApps.webView.frame = CGRect(x: 0, y: 0, width: 400, height: 240)
    }

    private func load(_ body: String, marker: String) async throws {
        webApps.webView.loadHTMLString("<html><body id='\(marker)'>\(body)</body></html>", baseURL: nil)
        try await wait { try await self.evaluate("document.readyState === 'complete' && document.body.id === '\(marker)'") }
    }

    private func evaluate(_ script: String) async throws -> Bool {
        try await webApps.webView.evaluateJavaScript(script) as? Bool ?? false
    }

    private func wait(_ condition: () async throws -> Bool) async throws {
        for _ in 0..<160 {
            if try await condition() { return }
            try await Task.sleep(for: .milliseconds(25))
        }
        Issue.record("Timed out")
    }

    private func fillsScreen(_ id: String) -> String {
        "(function(){const v=document.getElementById('\(id)');if(!v)return false;const b=v.getBoundingClientRect();"
            + "return b.x===0&&b.y===0&&b.width===innerWidth&&b.height===innerHeight})()"
    }

    @Test("fills the screen, then goes back")
    func fillsAndRestores() async throws {
        try await load("<video id='a' width='100' height='50'></video>", marker: "one")
        webApps.toggleFullscreenVideoFocus()
        try await wait { try await self.evaluate(self.fillsScreen("a")) }
        #expect(webApps.isVideoZoomed)
        webApps.toggleFullscreenVideoFocus()
        try await wait { try await !self.evaluate(self.fillsScreen("a")) }
        #expect(!webApps.isVideoZoomed)
    }

    @Test("stays off when the page has no video")
    func noVideo() async throws {
        try await load("<p>Results</p>", marker: "one")
        webApps.toggleFullscreenVideoFocus()
        try await Task.sleep(for: .milliseconds(400))
        #expect(!webApps.isVideoZoomed)
    }

    @Test("follows the next video when the page swaps it")
    func swappedVideo() async throws {
        try await load("<video id='a'></video>", marker: "one")
        webApps.toggleFullscreenVideoFocus()
        try await wait { try await self.evaluate(self.fillsScreen("a")) }
        _ = try await evaluate("document.body.innerHTML = \"<video id='b'></video>\"; true")
        try await wait { try await self.evaluate(self.fillsScreen("b")) }
    }

    @Test("turns off when another page opens")
    func newPage() async throws {
        try await load("<video id='a'></video>", marker: "one")
        webApps.toggleFullscreenVideoFocus()
        try await wait { self.webApps.isVideoZoomed }
        try await load("<video id='b'></video>", marker: "two")
        try await wait { !self.webApps.isVideoZoomed }
    }

    @Test("shows the page again when its video goes away")
    func videoRemoved() async throws {
        try await load("<video id='a'></video>", marker: "one")
        webApps.toggleFullscreenVideoFocus()
        try await wait { self.webApps.isVideoZoomed }
        _ = try await evaluate("document.body.innerHTML = '<p>Home</p>'; true")
        try await wait { !self.webApps.isVideoZoomed }
        #expect(try await evaluate("getComputedStyle(document.body).overflow !== 'hidden'"))
    }

    @Test("hides the page's own bars, which sites draw above the player")
    func hidesPageBars() async throws {
        try await load(
            "<header id='h' style='position:fixed;z-index:9'>Logo</header><div style='position:fixed;z-index:2'><video id='a'></video></div>",
            marker: "one"
        )
        webApps.toggleFullscreenVideoFocus()
        try await wait { self.webApps.isVideoZoomed }
        #expect(try await evaluate("getComputedStyle(document.getElementById('h')).visibility === 'hidden'"))
        #expect(try await evaluate("getComputedStyle(document.getElementById('a')).visibility === 'visible'"))
        webApps.toggleFullscreenVideoFocus()
        try await wait { try await self.evaluate("getComputedStyle(document.getElementById('h')).visibility === 'visible'") }
    }

    @Test("fills the screen from inside a shifted, faded, clipped player")
    func shiftedPlayer() async throws {
        try await load(
            "<div id='p' style='margin-top:48px;height:90px;overflow:hidden;opacity:0;transform:translateY(0)'><video id='a'></video></div>",
            marker: "one"
        )
        webApps.toggleFullscreenVideoFocus()
        try await wait { self.webApps.isVideoZoomed }
        #expect(try await evaluate(fillsScreen("a")))
        #expect(try await evaluate("(s=>s.opacity==='1'&&s.overflow==='visible')(getComputedStyle(document.getElementById('p')))"))
        webApps.toggleFullscreenVideoFocus()
        try await wait { try await self.evaluate("getComputedStyle(document.getElementById('p')).opacity === '0'") }
    }
}
