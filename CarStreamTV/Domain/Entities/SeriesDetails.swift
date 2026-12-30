import Foundation

struct SeriesDetails: Hashable, Sendable {
    let summary: SeriesSummary
    let seasons: [SeasonGroup]
}
