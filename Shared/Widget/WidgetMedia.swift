import Foundation

/// A channel or title as the widget shows it.
///
/// Never add stream links here: they contain the user's provider password.
struct WidgetMedia: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let detail: String
    let isLive: Bool
    var progress: Double?
    /// A file in the shared artwork folder.
    var artworkFile: String?
}
