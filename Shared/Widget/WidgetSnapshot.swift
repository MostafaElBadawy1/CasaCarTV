/// Everything the widget needs, written by the app.
struct WidgetSnapshot: Codable, Equatable, Sendable {
    static let channelLimit = 8
    static let empty = WidgetSnapshot(accent: .amber, resume: nil, channels: [])

    let accent: AccentChoice
    /// The last thing watched, unless it is finished.
    var resume: WidgetMedia?
    var channels: [WidgetMedia]
}
