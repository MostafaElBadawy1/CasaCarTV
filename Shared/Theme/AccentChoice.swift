import UIKit

/// The highlight color the user picked in Settings.
enum AccentChoice: String, CaseIterable, Codable, Identifiable, Sendable {
    case amber, teal, coral, lime
    /// The navy of the CasaCar icon, with lighter shades of it wherever navy would be too dark to see.
    case blue

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .amber: return "Amber"
        case .teal: return "Teal"
        case .coral: return "Coral"
        case .lime: return "Lime"
        case .blue: return "Blue"
        }
    }

    /// For text and symbols on the app's backgrounds.
    var text: UIColor {
        switch self {
        case .amber: return UIColor(resource: .Colors.amberText)
        case .teal: return UIColor(resource: .Colors.tealText)
        case .coral: return UIColor(resource: .Colors.coralText)
        case .lime: return UIColor(resource: .Colors.limeText)
        case .blue: return UIColor(resource: .Colors.blueText)
        }
    }

    /// For filled buttons, switches and badges.
    var fill: UIColor {
        switch self {
        case .amber: return UIColor(resource: .Colors.amberFill)
        case .teal: return UIColor(resource: .Colors.tealFill)
        case .coral: return UIColor(resource: .Colors.coralFill)
        case .lime: return UIColor(resource: .Colors.limeFill)
        case .blue: return UIColor(resource: .Colors.blueFill)
        }
    }

    /// For text and symbols on top of `fill`.
    var onFill: UIColor {
        switch self {
        case .amber: return UIColor(resource: .Colors.amberOnFill)
        case .teal: return UIColor(resource: .Colors.tealOnFill)
        case .coral: return UIColor(resource: .Colors.coralOnFill)
        case .lime: return UIColor(resource: .Colors.limeOnFill)
        case .blue: return UIColor(resource: .Colors.blueOnFill)
        }
    }
}
