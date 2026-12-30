import Foundation

extension String {
    /// Escapes one part of a path. Unlike `.urlPathAllowed` this also escapes "/", which is legal in passwords.
    var urlPathSegment: String {
        addingPercentEncoding(withAllowedCharacters: .urlPathAllowed.subtracting(CharacterSet(charactersIn: "/"))) ?? self
    }
}
