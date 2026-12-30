import Foundation
import OSLog

/// Repository: the folder the app writes for the widget and the widget reads.
struct WidgetSnapshotStore: Sendable {
    private static let logger = Logger(subsystem: "com.mostafa.CarStreamTV", category: "WidgetSnapshotStore")

    private let directory: URL
    private var snapshotURL: URL { directory.appending(path: "snapshot.json") }

    init(directory: URL) {
        self.directory = directory
    }

    /// The shared folder, or nil when the app was signed without the App Group.
    static func shared(in bundle: Bundle = .main) -> WidgetSnapshotStore? {
        guard let group = bundle.object(forInfoDictionaryKey: "AppGroupIdentifier") as? String,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else {
            logger.error("The App Group is missing, so the widget has nothing to show")
            return nil
        }
        return WidgetSnapshotStore(directory: container.appending(path: "Widget", directoryHint: .isDirectory))
    }

    func load() -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: snapshotURL) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func artwork(_ file: String) -> Data? {
        try? Data(contentsOf: directory.appending(path: file))
    }

    /// Saves the snapshot with its pictures, and removes pictures it no longer uses.
    func save(_ snapshot: WidgetSnapshot, artwork: [String: Data]) throws {
        let files = FileManager.default
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        for (name, data) in artwork {
            try data.write(to: directory.appending(path: name), options: .atomic)
        }
        try JSONEncoder().encode(snapshot).write(to: snapshotURL, options: .atomic)
        let used = Set(([snapshot.resume].compactMap { $0 } + snapshot.channels).compactMap(\.artworkFile) + [snapshotURL.lastPathComponent])
        for name in try files.contentsOfDirectory(atPath: directory.path) where !used.contains(name) {
            try files.removeItem(at: directory.appending(path: name))
        }
    }
}
