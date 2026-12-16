import Foundation

extension Decimal {
    var scalar: Double { NSDecimalNumber(decimal: self).doubleValue }
    var input: String {
        guard self != 0 else { return "" }
        return NSDecimalNumber(decimal: self).stringValue.replacingOccurrences(
            of: ".", with: Locale.autoupdatingCurrent.decimalSeparator ?? "."
        )
    }

    func rounded(_ digits: Int, mode: Decimal.RoundingMode = .plain) -> Decimal {
        var source = self
        var result = Decimal()
        NSDecimalRound(&result, &source, digits, mode)
        return result
    }

    var percentage: String {
        let truncated = min(100, max(0, (self * 100).rounded(1, mode: .down)))
        return (truncated / 100).formatted(.percent.precision(.fractionLength(0...1)))
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

extension Calendar {
    static var savings: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.locale = Locale(identifier: "en_US")
        return value
    }
}

extension Date {
    var day: Date { Calendar.savings.startOfDay(for: self) }
    var month: Date { Calendar.savings.dateInterval(of: .month, for: self)?.start ?? day }

    func addingMonths(_ count: Int) -> Date {
        Calendar.savings.date(byAdding: .month, value: count, to: self) ?? self
    }

    private func label(_ style: Date.FormatStyle) -> String {
        var format = style.locale(Locale(identifier: "en_US"))
        format.calendar = .savings
        return formatted(format)
    }

    var caption: String { label(.dateTime.month(.abbreviated).day().year()) }
    var monthLabel: String { label(.dateTime.month(.abbreviated).year()) }
}
