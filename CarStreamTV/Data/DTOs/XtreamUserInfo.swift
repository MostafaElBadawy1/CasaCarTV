import Foundation

struct XtreamUserInfo: Codable, Sendable {
    let username: FlexibleString?
    let message: FlexibleString?
    let auth: FlexibleInt?
    let status: FlexibleString?
    let expDate: FlexibleString?
    let isTrial: FlexibleString?
    let activeCons: FlexibleInt?
    let maxConnections: FlexibleInt?
    let allowedOutputFormats: [String]?

    enum CodingKeys: String, CodingKey {
        case username, message, auth, status
        case expDate = "exp_date"
        case isTrial = "is_trial"
        case activeCons = "active_cons"
        case maxConnections = "max_connections"
        case allowedOutputFormats = "allowed_output_formats"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        username = try? c.decode(FlexibleString.self, forKey: .username)
        message = try? c.decode(FlexibleString.self, forKey: .message)
        auth = try? c.decode(FlexibleInt.self, forKey: .auth)
        status = try? c.decode(FlexibleString.self, forKey: .status)
        expDate = try? c.decode(FlexibleString.self, forKey: .expDate)
        isTrial = try? c.decode(FlexibleString.self, forKey: .isTrial)
        activeCons = try? c.decode(FlexibleInt.self, forKey: .activeCons)
        maxConnections = try? c.decode(FlexibleInt.self, forKey: .maxConnections)
        if let arr = try? c.decode([String].self, forKey: .allowedOutputFormats) {
            allowedOutputFormats = arr
        } else if let dict = try? c.decode([String: String].self, forKey: .allowedOutputFormats) {
            allowedOutputFormats = Array(dict.values)
        } else {
            allowedOutputFormats = nil
        }
    }

    var isAuthorized: Bool {
        (auth?.value ?? 0) == 1 || (status?.value.lowercased() == "active")
    }

    var expirationDate: Date? {
        guard let raw = expDate?.value, let ts = TimeInterval(raw), ts > 0 else { return nil }
        return Date(timeIntervalSince1970: ts)
    }
}
