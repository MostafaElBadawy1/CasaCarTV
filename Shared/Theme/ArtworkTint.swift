import SwiftUI
import UIKit

/// The main color of a logo or poster, turned into backgrounds that keep text readable.
struct ArtworkTint: Equatable, Sendable {
    let hue: Double
    let saturation: Double

    /// Nil for black, white and gray artwork, which has no color to borrow.
    init?(image: UIImage) {
        guard let pixels = Self.pixels(of: image) else { return nil }
        // Vote by hue, so a small bright logo beats a large dull background.
        var votes = [Double](repeating: 0, count: 24)
        var hues = votes, saturations = votes
        for pixel in pixels {
            var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0
            pixel.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: nil)
            guard saturation > 0.25, brightness > 0.2 else { continue }
            let weight = Double(saturation * brightness), bin = min(Int(hue * 24), 23)
            votes[bin] += weight
            hues[bin] += Double(hue) * weight
            saturations[bin] += Double(saturation) * weight
        }
        guard let winner = votes.indices.max(by: { votes[$0] < votes[$1] }), votes[winner] > Double(Self.side * Self.side) * 0.02 else { return nil }
        self.init(hue: hues[winner] / votes[winner], saturation: saturations[winner] / votes[winner])
    }

    init(hue: Double, saturation: Double) {
        self.hue = hue
        self.saturation = saturation
    }

    /// Behind the player's text: a pale wash in light, a deep one in dark.
    var wash: UIColor {
        UIColor { [self] traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hue: hue, saturation: min(saturation, 0.6), brightness: 0.21, alpha: 1)
                : UIColor(hue: hue, saturation: min(saturation, 0.1), brightness: 0.98, alpha: 1)
        }
    }

    /// Behind white text in both appearances.
    var deep: UIColor { UIColor(hue: hue, saturation: min(saturation, 0.65), brightness: 0.3, alpha: 1) }

    private static let side = 24

    private static func pixels(of image: UIImage) -> [UIColor]? {
        guard let source = image.cgImage else { return nil }
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let isDrawn = bytes.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(source, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard isDrawn else { return nil }
        return stride(from: 0, to: bytes.count, by: 4).compactMap { index in
            let alpha = CGFloat(bytes[index + 3])
            guard alpha > 128 else { return nil }
            return UIColor(
                red: CGFloat(bytes[index]) / alpha, green: CGFloat(bytes[index + 1]) / alpha, blue: CGFloat(bytes[index + 2]) / alpha, alpha: 1
            )
        }
    }
}
