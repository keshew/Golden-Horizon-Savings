import Foundation

@propertyWrapper
struct StoredAmount: Codable, Equatable {
    var wrappedValue: Decimal

    init(wrappedValue: Decimal) { self.wrappedValue = wrappedValue }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let string = try? container.decode(String.self) {
            guard let amount = Decimal(string: string, locale: Locale(identifier: "en_US_POSIX")),
                  amount.description == string else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid decimal amount")
            }
            wrappedValue = amount
        } else {
            // Earlier files used JSON numbers.
            wrappedValue = try container.decode(Decimal.self)
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue.description)
    }
}
