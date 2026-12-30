import Foundation

enum MaxBitratePreset: String, CaseIterable, Identifiable {
    case auto = "auto"
    case high = "high"
    case medium = "medium"
    case dataSaver = "low"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto: return "Auto (Best Available)"
        case .high: return "1080p (~8 Mbps)"
        case .medium: return "720p (~4 Mbps)"
        case .dataSaver: return "480p (~2 Mbps)"
        }
    }

    var bitsPerSecond: Double {
        switch self {
        case .auto: return 0
        case .high: return 8_000_000
        case .medium: return 4_000_000
        case .dataSaver: return 2_000_000
        }
    }
}
