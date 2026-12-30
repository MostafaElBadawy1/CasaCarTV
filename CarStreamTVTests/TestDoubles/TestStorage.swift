import Foundation
@testable import CarStreamTV

/// Separate settings and files for each test.
@MainActor
struct TestStorage {
    let defaults: UserDefaults
    let directory: URL
    let credentials = InMemoryCredentials()

    init() throws {
        let name = "test-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: name) else { throw CocoaError(.fileNoSuchFile) }
        self.defaults = defaults
        directory = FileManager.default.temporaryDirectory.appending(path: name)
    }

    func container(xtream: XtreamStub = XtreamStub()) -> AppContainer {
        AppContainer(defaults: defaults, catalogDirectory: directory, xtream: xtream, credentials: credentials, widgetStorage: nil)
    }
}
