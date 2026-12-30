import Foundation

struct XtreamSeriesInfoResponse: Codable, Sendable {
    let episodes: [String: [XtreamEpisodeDTO]]?

    enum CodingKeys: String, CodingKey {
        case episodes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let dict = try? c.decode([String: [XtreamEpisodeDTO]].self, forKey: .episodes) {
            episodes = dict
        } else if let nestedArray = try? c.decode([[XtreamEpisodeDTO]].self, forKey: .episodes) {
            var mapped: [String: [XtreamEpisodeDTO]] = [:]
            for (idx, list) in nestedArray.enumerated() where !list.isEmpty {
                let seasonKey = list.first?.season.map { String($0.value) } ?? String(idx + 1)
                mapped[seasonKey] = list
            }
            episodes = mapped
        } else {
            episodes = nil
        }
    }
}
