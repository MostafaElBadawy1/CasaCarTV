import AVFoundation
import SwiftUI

/// Draws the player's video.
struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer
    let videoGravity: AVLayerVideoGravity

    func makeUIView(context: Context) -> PlayerLayerUIView { PlayerLayerUIView() }

    func updateUIView(_ view: PlayerLayerUIView, context: Context) {
        view.playerLayer?.player = player
        view.playerLayer?.videoGravity = videoGravity
    }
}
