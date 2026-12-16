import Foundation

enum Currency: String, Codable, CaseIterable {
    case USD, EUR, GBP, CAD, AUD, NZD, CHF, INR, BRL, MXN, PLN, SEK, NOK, DKK, CZK, TRY, RUB, UAH, KZT, CNY, HKD, SGD, AED, ZAR, JPY, KRW, IDR, PHP, THB

    var digits: Int { self == .JPY || self == .KRW ? 0 : 2 }

    var title: String {
        let name = Locale(identifier: "en_US").localizedString(forCurrencyCode: rawValue) ?? ""
        return "\(rawValue) · \(name)"
    }

    func format(_ amount: Decimal, locale: Locale = .autoupdatingCurrent) -> String {
        amount.formatted(.currency(code: rawValue).locale(locale).precision(.fractionLength(digits)))
    }

    func parse(_ raw: String, optional: Bool = false, wholeDigits: Int = 15) -> Decimal? {
        let input = raw.trimmed
        if input.isEmpty { return optional ? 0 : nil }
        guard input.count <= wholeDigits + digits + 1 else { return nil }
        var normalized = ""
        var decimals = false
        var whole = 0
        var fraction = 0
        for character in input {
            if ".,٫".contains(character) {
                guard !decimals, digits > 0 else { return nil }
                decimals = true
            } else {
                guard character.unicodeScalars.count == 1,
                      character.unicodeScalars.allSatisfy(CharacterSet.decimalDigits.contains),
                      let digit = character.wholeNumberValue else { return nil }
                if decimals { fraction += 1 } else { whole += 1 }
                normalized += String(digit)
            }
        }
        guard whole <= wholeDigits, fraction <= digits, !normalized.isEmpty, !decimals || fraction > 0,
              let value = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        return value / (fraction == 2 ? 100 : (fraction == 1 ? 10 : 1))
    }
}
