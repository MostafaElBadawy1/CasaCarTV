import Foundation

/// A link into the app, such as a tap on the widget. The only place these links are built or read.
enum DeepLink: Equatable {
    case play(itemID: String)

    private static let scheme = "casacartv"

    init?(url: URL) {
        guard url.scheme == Self.scheme, url.host() == "play",
              let id = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "id" })?.value,
              !id.isEmpty else { return nil }
        self = .play(itemID: id)
    }

    var url: URL? {
        guard case .play(let id) = self else { return nil }
        var components = URLComponents()
        components.scheme = Self.scheme
        components.host = "play"
        components.queryItems = [URLQueryItem(name: "id", value: id)]
        return components.url
    }
}
