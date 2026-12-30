import Testing
import UIKit
@testable import CarStreamTV

@MainActor
@Suite("Accent colors")
struct AccentChoiceTests {
    nonisolated private static let styles: [UIUserInterfaceStyle] = [.light, .dark]

    @Test("text is readable on every background", arguments: AccentChoice.allCases, styles)
    func textContrast(choice: AccentChoice, style: UIUserInterfaceStyle) {
        let traits = UITraitCollection(userInterfaceStyle: style)
        for background in [UIColor(resource: .Colors.background), UIColor(resource: .Colors.surface), UIColor(resource: .Colors.surfaceRaised)] {
            #expect(Contrast.ratio(choice.text, background, traits: traits) >= 4.5)
        }
        #expect(Contrast.ratio(choice.onFill, choice.fill, traits: traits) >= 4.5)
    }

    @Test("shared colors follow the choice")
    func followsTrait() {
        let teal = UITraitCollection { $0.accentChoice = .teal }
        #expect(CarPlayPalette.accent.resolvedColor(with: teal) == AccentChoice.teal.fill.resolvedColor(with: teal))
        #expect(CarPlayPalette.accent.resolvedColor(with: UITraitCollection()) == AccentChoice.amber.fill.resolvedColor(with: UITraitCollection()))
    }

    @Test("the choice is remembered")
    func remembered() throws {
        let storage = try TestStorage()
        #expect(storage.container().settings.accent == .amber)
        storage.container().settings.accent = .lime
        #expect(storage.container().settings.accent == .lime)
    }
}
