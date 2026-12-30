import Foundation

// MARK: - Resilient JSON Decoders for Real-World Xtream Servers

/// Decodes a value that an Xtream server may return as String, Int, Double, Bool, or null.
struct FlexibleString: Codable, Hashable, Sendable {
    let value: String

    init(_ value: String) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self.value = ""
        } else if let str = try? container.decode(String.self) {
            self.value = str
        } else if let intVal = try? container.decode(Int.self) {
            self.value = String(intVal)
        } else if let doubleVal = try? container.decode(Double.self) {
            self.value = String(doubleVal)
        } else if let boolVal = try? container.decode(Bool.self) {
            self.value = boolVal ? "1" : "0"
        } else {
            self.value = ""
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

struct FlexibleInt: Codable, Hashable, Sendable {
    let value: Int

    init(_ value: Int) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self.value = 0
        } else if let intVal = try? container.decode(Int.self) {
            self.value = intVal
        } else if let str = try? container.decode(String.self), let parsed = Int(str.trimmingCharacters(in: .whitespaces)) {
            self.value = parsed
        } else if let doubleVal = try? container.decode(Double.self) {
            self.value = Int(doubleVal)
        } else {
            self.value = 0
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

struct FlexibleDouble: Codable, Hashable, Sendable {
    let value: Double

    init(_ value: Double) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self.value = 0
        } else if let doubleVal = try? container.decode(Double.self) {
            self.value = doubleVal
        } else if let intVal = try? container.decode(Int.self) {
            self.value = Double(intVal)
        } else if let str = try? container.decode(String.self), let parsed = Double(str.trimmingCharacters(in: .whitespaces)) {
            self.value = parsed
        } else {
            self.value = 0
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

// MARK: - Playlist Source Profile

enum SourceType: String, Codable, CaseIterable, Identifiable, Sendable {
    case xtream = "Xtream Codes"
    case m3u = "M3U Playlist"
    case demo = "Demo Streams"

    var id: String { rawValue }
}

enum LiveStreamFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    case m3u8 = "m3u8"
    case ts = "ts"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .m3u8: return "HLS (.m3u8) — Recommended"
        case .ts: return "MPEG-TS (.ts)"
        }
    }
}

struct PlaylistProfile: Codable, Identifiable, Hashable, Sendable {
    var id: UUID = UUID()
    var name: String
    var type: SourceType
    var serverURL: String
    var username: String
    var preferredLiveFormat: LiveStreamFormat = .m3u8
    var customUserAgent: String = "CarStreamTV/1.0 (iOS; AppleTV)"
    var lastSyncedAt: Date?
    var accountStatus: String?
    var expirationDate: Date?
    var maxConnections: Int?

    /// Password is stored in Keychain keyed by `id.uuidString`; kept out of plain JSON.
    var normalizedServerURL: String {
        var cleaned = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.lowercased().hasPrefix("http://") && !cleaned.lowercased().hasPrefix("https://") {
            cleaned = "http://" + cleaned
        }
        if let components = URLComponents(string: cleaned),
           let scheme = components.scheme,
           let host = components.host, !host.isEmpty {
            let lowerPath = components.path.lowercased()
            if lowerPath.contains("player_api.php") || lowerPath.contains("get.php") || lowerPath.contains("xmltv.php") {
                if let port = components.port {
                    return "\(scheme)://\(host):\(port)"
                }
                return "\(scheme)://\(host)"
            }
        }
        while cleaned.hasSuffix("/") {
            cleaned.removeLast()
        }
        return cleaned
    }
}

// MARK: - Unified Media Models

enum MediaKind: String, Codable, Hashable, CaseIterable, Sendable {
    case live
    case movie
    case episode

    var label: String {
        switch self {
        case .live: return "Live TV"
        case .movie: return "Movie"
        case .episode: return "Episode"
        }
    }
}

struct MediaCategory: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let kind: CategoryKind

    enum CategoryKind: String, Codable, Hashable, Sendable {
        case live
        case vod
        case series
    }
}

struct MediaItem: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let playlistID: UUID
    let kind: MediaKind
    let title: String
    let subtitle: String?
    let categoryID: String
    let categoryName: String
    let streamURL: URL
    let fallbackStreamURL: URL?
    let logoURL: URL?
    let backdropURL: URL?
    let streamID: String
    let epgChannelID: String?
    let rating: String?
    let year: String?
    let containerExtension: String?
    let customHeaders: [String: String]?
    let seriesID: String?
    let seasonNumber: Int?
    let episodeNumber: Int?

    var isLive: Bool { kind == .live }
}

struct SeriesSummary: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let playlistID: UUID
    let seriesID: String
    let name: String
    let categoryID: String
    let categoryName: String
    let coverURL: URL?
    let backdropURL: URL?
    let plot: String?
    let cast: String?
    let director: String?
    let genre: String?
    let releaseDate: String?
    let rating: String?
}

struct SeasonGroup: Identifiable, Hashable, Sendable {
    let id: Int
    let seasonNumber: Int
    let title: String
    let episodes: [MediaItem]
}

struct SeriesDetails: Hashable, Sendable {
    let summary: SeriesSummary
    let seasons: [SeasonGroup]
}

struct VODDetails: Hashable, Sendable {
    let item: MediaItem
    let plot: String?
    let cast: String?
    let director: String?
    let genre: String?
    let duration: String?
    let releaseDate: String?
    let rating: String?
    let backdropURL: URL?
}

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

struct WatchHistoryEntry: Codable, Identifiable, Hashable, Sendable {
    let id: String // matches MediaItem.id
    let item: MediaItem
    var lastWatchedAt: Date
    var positionSeconds: Double
    var durationSeconds: Double

    var progress: Double {
        guard durationSeconds > 10 else { return 0 }
        return min(max(positionSeconds / durationSeconds, 0), 1)
    }
}

struct PlaylistCatalog: Codable, Sendable {
    var playlistID: UUID
    var syncedAt: Date
    var liveCategories: [MediaCategory]
    var liveChannels: [MediaItem]
    var vodCategories: [MediaCategory]
    var movies: [MediaItem]
    var seriesCategories: [MediaCategory]
    var series: [SeriesSummary]

    static func empty(for playlistID: UUID) -> PlaylistCatalog {
        PlaylistCatalog(
            playlistID: playlistID,
            syncedAt: .distantPast,
            liveCategories: [],
            liveChannels: [],
            vodCategories: [],
            movies: [],
            seriesCategories: [],
            series: []
        )
    }
}
