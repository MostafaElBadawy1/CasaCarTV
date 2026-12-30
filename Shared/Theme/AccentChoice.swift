import UIKit

/// The highlight color the user picked in Settings.
enum AccentChoice: String, CaseIterable, Codable, Identifiable, Sendable {
    case amber, teal, coral, lime

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .amber: return "Amber"
        case .teal: return "Teal"
        case .coral: return "Coral"
        case .lime: return "Lime"
        }
    }

    /// For text and symbols on the app's backgrounds.
    var text: UIColor {
        switch self {
        case .amber: return UIColor(resource: .Colors.amberText)
        case .teal: return UIColor(resource: .Colors.tealText)
        case .coral: return UIColor(resource: .Colors.coralText)
        case .lime: return UIColor(resource: .Colors.limeText)
        }
    }

    /// For filled buttons, switches and badges.
    var fill: UIColor {
        switch self {
        case .amber: return UIColor(resource: .Colors.amberFill)
        case .teal: return UIColor(resource: .Colors.tealFill)
        case .coral: return UIColor(resource: .Colors.coralFill)
        case .lime: return UIColor(resource: .Colors.limeFill)
        }
    }

    /// For text and symbols on top of `fill`.
    var onFill: UIColor {
        switch self {
        case .amber: return UIColor(resource: .Colors.amberOnFill)
        case .teal: return UIColor(resource: .Colors.tealOnFill)
        case .coral: return UIColor(resource: .Colors.coralOnFill)
        case .lime: return UIColor(resource: .Colors.limeOnFill)
        }
    }
}
