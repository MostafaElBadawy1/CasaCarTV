import Foundation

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
