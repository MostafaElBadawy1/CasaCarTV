import Foundation

/// Saves the websites the user added.
struct BookmarkStorage {
    private static let key = "carstreamtv.webBookmarks.v1"
    let defaults: UserDefaults

    func load() -> [WebAppBookmark] {
        guard let data = defaults.data(forKey: Self.key) else { return [] }
        return (try? JSONDecoder().decode([WebAppBookmark].self, from: data)) ?? []
    }

    func save(_ bookmarks: [WebAppBookmark]) {
        guard let data = try? JSONEncoder().encode(bookmarks) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
