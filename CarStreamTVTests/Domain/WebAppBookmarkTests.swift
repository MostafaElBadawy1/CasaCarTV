import Testing
import UIKit
@testable import CarStreamTV

@Suite("Web app bookmarks")
struct WebAppBookmarkTests {
    @Test("every built-in web app uses an icon that exists", arguments: WebAppBookmark.builtInApps)
    func builtInSymbolExists(app: WebAppBookmark) {
        #expect(UIImage(systemName: app.symbolName) != nil, "\(app.name) has no icon")
    }
}
