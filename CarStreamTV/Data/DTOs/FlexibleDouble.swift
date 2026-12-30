import Foundation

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
