import Foundation

struct XtreamServerInfo: Codable, Sendable {
    let url: FlexibleString?
    let port: FlexibleString?
    let httpsPort: FlexibleString?
    let serverProtocol: FlexibleString?
    let timezone: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case url, port, timezone
        case httpsPort = "https_port"
        case serverProtocol = "server_protocol"
    }
}
