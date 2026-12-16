import Foundation

struct Projection {
    let start: Decimal
    let target: Decimal
    let monthly: Decimal
    var extra: Decimal = 0
    let deadline: Date?
    let today: Date
    let currency: Currency

    var gap: Decimal { max(0, target - start - extra) }

    var months: Int? {
        if gap == 0 { return 0 }
        guard monthly > 0 else { return nil }
        let count = (gap / monthly).rounded(0, mode: .up)
        guard count <= Decimal(Int.max) else { return nil }
        return NSDecimalNumber(decimal: count).intValue
    }

    var estimate: String {
        guard gap > 0 else { return "Target met" }
        guard monthly > 0 else { return "No plan" }
        guard let months, months <= 1200 else { return "Over 100 years" }
        return today.day.addingMonths(months).caption
    }

    var payments: Int? {
        guard let deadline else { return nil }
        let count = Calendar.savings.dateComponents([.month], from: today.month, to: deadline.month).month ?? 0
        return max(0, today.day.addingMonths(count) > deadline.day ? count - 1 : count)
    }

    var requiredAmount: Decimal? {
        if gap == 0 { return 0 }
        guard let payments, payments > 0 else { return nil }
        return (gap / Decimal(payments)).rounded(currency.digits, mode: .up)
    }

    var required: String {
        if let requiredAmount { return currency.format(requiredAmount) }
        return deadline == nil ? "No deadline" : "No payment dates"
    }

    func balance(at month: Int) -> Decimal {
        start + extra + min(gap, max(0, monthly) * Decimal(max(0, month)))
    }

    static let explanation = "Payments start one month from today, on the same day or the last day of a shorter month. The last payment covers only the remaining gap. The required monthly amount rounds up to cover the gap by the deadline. No interest, fees or future withdrawals are assumed."
}
