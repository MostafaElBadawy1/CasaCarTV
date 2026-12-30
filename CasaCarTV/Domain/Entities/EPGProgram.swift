import Foundation

struct EPGProgram: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let description: String
    let start: Date
    let end: Date

    var isNowPlaying: Bool {
        let now = Date()
        return now >= start && now <= end
    }

    var progress: Double {
        let total = end.timeIntervalSince(start)
        guard total > 0 else { return 0 }
        let elapsed = Date().timeIntervalSince(start)
        return min(max(elapsed / total, 0), 1)
    }

    var timeRangeText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "\(formatter.string(from: start)) – \(formatter.string(from: end))"
    }
}
