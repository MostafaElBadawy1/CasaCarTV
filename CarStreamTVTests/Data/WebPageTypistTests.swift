import Testing
import WebKit
@testable import CarStreamTV

/// Runs against a real web view, because the bug lived between the app and the page.
@MainActor
@Suite("Typing into a web page", .serialized)
struct WebPageTypistTests {
    private func page(_ body: String) async throws -> WKWebView {
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 400, height: 300))
        webView.loadHTMLString("<html><body>\(body)</body></html>", baseURL: nil)
        for _ in 0..<200 {
            let ready = try? await webView.evaluateJavaScript("document.readyState === 'complete' && !!document.body && document.body.children.length > 0") as? Bool
            if ready == true { return webView }
            try await Task.sleep(for: .milliseconds(25))
        }
        Issue.record("Page never loaded")
        return webView
    }

    private func value(_ script: String, in webView: WKWebView) async throws -> String? {
        try await webView.evaluateJavaScript(script) as? String
    }

    @Test("types into the focused field")
    func focusedField() async throws {
        let webView = try await page("<input id='a'><input id='b'>")
        _ = try await webView.evaluateJavaScript("document.getElementById('b').focus()")
        #expect(await WebPageTypist().type("hello", in: webView, target: .focusedField) == .typed)
        #expect(try await value("document.getElementById('b').value", in: webView) == "hello")
        #expect(try await value("document.getElementById('a').value", in: webView) == "")
    }

    @Test("prefers the search box when nothing is focused")
    func searchField() async throws {
        let webView = try await page("<input id='a'><input id='s' type='search'>")
        #expect(await WebPageTypist().type("cats", in: webView, target: .anyField) == .typed)
        #expect(try await value("document.getElementById('s').value", in: webView) == "cats")
    }

    @Test("tells the page about the new text and submits the form")
    func firesInputAndSubmit() async throws {
        let webView = try await page("""
        <form onsubmit='window.sent=document.getElementById("s").value;return false'>
        <input id='s' oninput='window.heard=this.value'></form>
        """)
        #expect(await WebPageTypist().type("dogs", in: webView, target: .anyField) == .typed)
        #expect(try await value("window.heard", in: webView) == "dogs")
        #expect(try await value("window.sent", in: webView) == "dogs")
    }

    @Test("text is data and never runs as script")
    func doesNotExecuteText() async throws {
        let webView = try await page("<input id='s'>")
        let hostile = "'); window.hacked = 'yes'; ('"
        #expect(await WebPageTypist().type(hostile, in: webView, target: .anyField) == .typed)
        #expect(try await value("document.getElementById('s').value", in: webView) == hostile)
        #expect(try await value("window.hacked || 'no'", in: webView) == "no")
    }

    @Test("refuses password fields")
    func passwordField() async throws {
        let webView = try await page("<input id='p' type='password'>")
        _ = try await webView.evaluateJavaScript("document.getElementById('p').focus()")
        #expect(await WebPageTypist().type("secret", in: webView, target: .focusedField) == .passwordField)
        #expect(try await value("document.getElementById('p').value", in: webView) == "")
    }

    @Test("reports a page with nowhere to type")
    func noField() async throws {
        let webView = try await page("<p>Nothing here</p>")
        #expect(await WebPageTypist().type("x", in: webView, target: .anyField) == .noField)
    }
}
