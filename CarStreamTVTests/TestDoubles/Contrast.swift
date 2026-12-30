import UIKit

/// WCAG contrast between two colors, from 1 (same) to 21 (black on white).
enum Contrast {
    static func ratio(_ first: UIColor, _ second: UIColor, traits: UITraitCollection) -> Double {
        let values = [luminance(first.resolvedColor(with: traits)), luminance(second.resolvedColor(with: traits))].sorted()
        return (values[1] + 0.05) / (values[0] + 0.05)
    }

    private static func luminance(_ color: UIColor) -> Double {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: nil)
        let linear = [red, green, blue].map { Double($0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4)) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }
}
