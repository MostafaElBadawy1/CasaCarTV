import Foundation

enum LiveBufferPreset: String, CaseIterable, Identifiable {
    case lowLatency = "low"
    case balanced = "balanced"
    case antiLag = "antilag"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lowLatency: return "Low Latency (4s)"
        case .balanced: return "Smooth / Balanced (10s)"
        case .antiLag: return "Anti-Lag (18s)"
        }
    }

    var seconds: TimeInterval {
        switch self {
        case .lowLatency: return 4.0
        case .balanced: return 10.0
        case .antiLag: return 18.0
        }
    }
}
