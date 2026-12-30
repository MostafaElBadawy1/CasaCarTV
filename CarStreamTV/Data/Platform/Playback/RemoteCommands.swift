import MediaPlayer

/// Connects steering-wheel, headphone and Lock Screen buttons to the player.
enum RemoteCommands {
    /// MediaPlayer calls these handlers on a background queue, so each one hops to the main actor.
    static func connect(to player: StreamPlayerManager) {
        let center = MPRemoteCommandCenter.shared()
        add(center.playCommand) { [weak player] in player?.resume() }
        add(center.pauseCommand) { [weak player] in player?.pause() }
        add(center.togglePlayPauseCommand) { [weak player] in player?.togglePlayPause() }
        add(center.nextTrackCommand) { [weak player] in player?.nextItem() }
        add(center.previousTrackCommand) { [weak player] in player?.previousItem() }
    }

    private static func add(_ command: MPRemoteCommand, action: @escaping @MainActor @Sendable () -> Void) {
        command.isEnabled = true
        command.addTarget { _ in
            Task { @MainActor in action() }
            return .success
        }
    }
}
