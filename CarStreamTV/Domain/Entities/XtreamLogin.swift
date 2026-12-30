/// What the user enters to add an Xtream account.
struct XtreamLogin: Sendable {
    var name: String
    var serverURL: String
    var username: String
    var password: String
    var liveFormat: LiveStreamFormat = .m3u8
}
