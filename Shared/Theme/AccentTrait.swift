import SwiftUI

/// Carries the accent choice down every screen, so `AppColors.accent` changes everywhere at once,
/// in SwiftUI on the phone and in UIKit on the car screen.
struct AccentTrait: UITraitDefinition {
    static let defaultValue = AccentChoice.amber
    static let affectsColorAppearance = true
    static let identifier = "com.mostafa.CarStreamTV.accent"
}

private struct AccentKey: UITraitBridgedEnvironmentKey {
    static let defaultValue = AccentChoice.amber

    static func read(from traitCollection: UITraitCollection) -> AccentChoice { traitCollection.accentChoice }

    static func write(to mutableTraits: inout any UIMutableTraits, value: AccentChoice) { mutableTraits.accentChoice = value }
}

extension UITraitCollection {
    var accentChoice: AccentChoice { self[AccentTrait.self] }
}

extension UIMutableTraits {
    var accentChoice: AccentChoice {
        get { self[AccentTrait.self] }
        set { self[AccentTrait.self] = newValue }
    }
}

extension EnvironmentValues {
    var accentChoice: AccentChoice {
        get { self[AccentKey.self] }
        set { self[AccentKey.self] = newValue }
    }
}
