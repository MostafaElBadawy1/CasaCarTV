import Foundation
import Testing
import UIKit
@testable import CarStreamTV

@Suite("Web app bookmarks")
struct WebAppBookmarkTests {
    @Test("every built-in web app uses an icon that exists", arguments: WebAppBookmark.builtInApps)
    func builtInSymbolExists(app: WebAppBookmark) {
        #expect(UIImage(systemName: app.symbolName) != nil, "\(app.name) has no icon")
    }

    @Test("websites saved by the previous version still open")
    func decodesOldBookmarks() throws {
        let old = #"[{"id":"custom_1","name":"Mine","urlString":"https://a.test","symbolName":"globe","accentName":"cyan","isBuiltIn":false}]"#
        #expect(try JSONDecoder().decode([WebAppBookmark].self, from: Data(old.utf8)).first?.name == "Mine")
    }
}
