import UIKit

/// Symbols on equal squares, so titles line up in CarPlay lists.
/// CarPlay does not tint custom images, so each symbol carries a light and a dark version.
enum CarPlaySymbol {
    private static let canvas = CGSize(width: 44, height: 44)

    static func image(_ name: String) -> UIImage? {
        guard let light = draw(name, color: .black), let dark = draw(name, color: .white) else { return nil }
        let asset = UIImageAsset()
        asset.register(light, with: UITraitCollection(userInterfaceStyle: .light))
        asset.register(dark, with: UITraitCollection(userInterfaceStyle: .dark))
        return asset.image(with: UITraitCollection(userInterfaceStyle: .dark))
    }

    private static func draw(_ name: String, color: UIColor) -> UIImage? {
        let configuration = UIImage.SymbolConfiguration(pointSize: 24, weight: .medium)
        guard let symbol = UIImage(systemName: name, withConfiguration: configuration)?
            .withTintColor(color, renderingMode: .alwaysOriginal) else { return nil }
        let scale = min(1, canvas.width / symbol.size.width, canvas.height / symbol.size.height)
        let size = CGSize(width: symbol.size.width * scale, height: symbol.size.height * scale)
        return UIGraphicsImageRenderer(size: canvas).image { _ in
            symbol.draw(in: CGRect(
                x: (canvas.width - size.width) / 2, y: (canvas.height - size.height) / 2, width: size.width, height: size.height
            ))
        }
        .withRenderingMode(.alwaysOriginal)
    }
}
