import Foundation

/// Account facts a server reports after a successful sign-in.
struct XtreamAccount: Equatable, Sendable {
    let status: String
    let expirationDate: Date?
    let maxConnections: Int?
}
