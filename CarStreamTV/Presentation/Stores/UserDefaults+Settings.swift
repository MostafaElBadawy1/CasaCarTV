import Foundation

extension UserDefaults {
    /// A saved switch, on until the user turns it off.
    func flag(_ key: String) -> Bool {
        object(forKey: key) as? Bool ?? true
    }

    /// A saved choice, or `fallback` when there is none or it no longer exists.
    func choice<Choice: RawRepresentable<String>>(_ key: String, default fallback: Choice) -> Choice {
        string(forKey: key).flatMap(Choice.init(rawValue:)) ?? fallback
    }
}
