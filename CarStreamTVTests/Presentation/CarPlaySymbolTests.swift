import Testing
import UIKit
@testable import CarStreamTV

@MainActor
@Suite("CarPlay list symbols")
struct CarPlaySymbolTests {
    @Test("symbols are white on dark and black on light", arguments: [
        (UIUserInterfaceStyle.dark, UInt8(255)), (.light, UInt8(0))
    ])
    func contrast(style: UIUserInterfaceStyle, expected: UInt8) throws {
        let image = try #require(CarPlaySymbol.image("star.fill"))
        let variant = try #require(image.imageAsset?.image(with: UITraitCollection(userInterfaceStyle: style)).cgImage)
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try #require(CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        // The center of the star is solid.
        context.draw(variant, in: CGRect(x: -22, y: -22, width: 44, height: 44))
        #expect(pixel[3] == 255)
        #expect(pixel[0] == expected)
    }

    @Test("an unknown symbol gives no image")
    func unknown() {
        #expect(CarPlaySymbol.image("not.a.symbol") == nil)
    }
}
