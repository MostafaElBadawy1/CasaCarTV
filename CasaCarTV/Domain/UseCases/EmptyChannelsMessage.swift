/// Explains an empty channel list in the car.
enum EmptyChannelsMessage {
    static func text(playlistName: String?, isLoading: Bool) -> String {
        guard let playlistName else { return "Open CasaCarTV on your iPhone to add a playlist." }
        return isLoading ? "Loading \(playlistName)…" : "\(playlistName) has no channels yet."
    }
}
