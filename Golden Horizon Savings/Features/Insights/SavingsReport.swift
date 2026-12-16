import Foundation

enum Period: String, CaseIterable {
    case month = "1M", quarter = "3M", half = "6M", year = "1Y", all = "All"

    func firstMonth(today: Date, earliest: Date?) -> Date {
        switch self {
        case .month: return today.month
        case .quarter: return today.month.addingMonths(-2)
        case .half: return today.month.addingMonths(-5)
        case .year: return today.month.addingMonths(-11)
        case .all: return min(earliest?.month ?? today.month, today.month)
        }
    }
}

struct Sample: Identifiable, Equatable {
    let date: Date
    let value: Decimal
    var comparison: Decimal?
    var id: Date { date }
}

struct Allocation: Identifiable {
    let goal: SavingsGoal
    let amount: Decimal
    let fraction: Decimal
    var id: UUID { goal.id }

    static func breakdown(_ goals: [SavingsGoal]) -> [Allocation] {
        let balances = goals.map { (goal: $0, saved: $0.saved) }
        let total = balances.reduce(Decimal.zero) { $0 + $1.saved }
        return balances.sorted { $0.saved > $1.saved }.map {
            Allocation(goal: $0.goal, amount: $0.saved, fraction: total > 0 ? $0.saved / total : 0)
        }
    }
}

struct SavingsReport {
    let start: Date
    let balances: [Sample]
    let deposits: [Sample]
    let largest: Decimal
    let net: Decimal
    let average: Decimal
    let received: Decimal
    let withdrawn: Decimal
    let streak: [Date]
    let hasEntries: Bool

    init(goals: [SavingsGoal], period: Period, today: Date) {
        let cal = Calendar.savings
        let now = today.day
        let earliest = period == .all ? goals.lazy.flatMap(\.entries).map(\.date).min() : nil
        let first = period.firstMonth(today: now, earliest: earliest)
        start = first
        hasEntries = goals.contains { !$0.entries.isEmpty }
        var balance = Decimal.zero
        var incoming = Decimal.zero
        var outgoing = Decimal.zero
        var maximum = Decimal.zero
        var byDay: [Date: Decimal] = [:]
        var byMonth: [Date: Decimal] = [:]
        for goal in goals {
            for entry in goal.entries {
                if entry.date < first {
                    balance += entry.signed
                    continue
                }
                let day = cal.startOfDay(for: entry.date)
                byDay[day, default: 0] += entry.signed
                switch entry.kind {
                case .deposit:
                    incoming += entry.amount
                    maximum = max(maximum, entry.amount)
                    byMonth[day.month, default: 0] += entry.amount
                case .withdrawal:
                    outgoing += entry.amount
                case .opening:
                    break
                }
            }
        }
        largest = maximum
        received = incoming
        withdrawn = outgoing
        net = incoming - outgoing
        let months = cal.dateComponents([.month], from: first, to: now.month).month ?? 0
        let totals = (0...max(0, months)).map { offset -> Sample in
            let month = first.addingMonths(offset)
            return Sample(date: month, value: byMonth[month, default: 0])
        }
        deposits = totals
        average = received / Decimal(totals.count)
        var best = 0..<0
        var runStart = 0
        for (index, sample) in totals.enumerated() {
            if sample.value == 0 { runStart = index + 1 }
            if index + 1 - runStart >= best.count { best = runStart..<(index + 1) }
        }
        streak = totals[best].map(\.date)

        var points: [Sample] = []
        let dates = Set(byDay.keys).union([first, now]).sorted()
        for day in dates {
            balance += byDay[day, default: 0]
            points.append(Sample(date: day, value: balance))
        }
        balances = points
    }

    var consistent: String {
        guard let first = streak.first, let last = streak.last else { return "No deposits" }
        if first == last { return first.monthLabel }
        return "\(first.monthLabel) – \(last.monthLabel)"
    }
}
