import AVFoundation
import UIKit

/// A view whose own layer plays video, so it resizes with the view.
final class PlayerLayerUIView: UIView {
    override static var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer? { layer as? AVPlayerLayer }
}
