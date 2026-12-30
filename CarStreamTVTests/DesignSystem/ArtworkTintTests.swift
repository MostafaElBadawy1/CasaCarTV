import Testing
import UIKit
@testable import CarStreamTV

@MainActor
@Suite("Color from artwork")
struct ArtworkTintTests {
    private func image(_ background: UIColor, mark: UIColor? = nil) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 60, height: 60)).image { context in
            background.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 60, height: 60))
            mark?.setFill()
            if mark != nil { context.fill(CGRect(x: 20, y: 20, width: 20, height: 20)) }
        }
    }

    @Test("finds a small bright logo on a plain background")
    func logo() throws {
        let tint = try #require(ArtworkTint(image: image(.white, mark: .systemBlue)))
        #expect((0.52...0.65).contains(tint.hue))
    }

    @Test("finds nothing in gray, white or clear artwork")
    func colorless() {
        #expect(ArtworkTint(image: image(.gray)) == nil)
        #expect(ArtworkTint(image: image(.white, mark: .black)) == nil)
        #expect(ArtworkTint(image: image(.clear)) == nil)
    }

    @Test("text stays readable on any artwork color", arguments: 0..<24)
    func readable(step: Int) {
        let tint = ArtworkTint(hue: Double(step) / 24, saturation: 1)
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            #expect(Contrast.ratio(UIColor(resource: .Colors.textPrimary), tint.wash, traits: traits) >= 4.5)
            #expect(Contrast.ratio(UIColor(resource: .Colors.textSecondary), tint.wash, traits: traits) >= 4.5)
            #expect(Contrast.ratio(UIColor(white: 0.8, alpha: 1), tint.deep, traits: traits) >= 4.5)
        }
    }
}
