import Foundation

enum Category: String, Codable, CaseIterable {
    case emergency = "Emergency Fund", travel = "Travel", education = "Education", home = "Home"
    case vehicle = "Vehicle", technology = "Technology", family = "Family"
    case lifestyle = "Lifestyle", business = "Business", other = "Other"

    var icon: String {
        switch self {
        case .emergency: return "shield.lefthalf.filled"
        case .travel: return "airplane"
        case .education: return "graduationcap.fill"
        case .home: return "house.fill"
        case .vehicle: return "car.fill"
        case .technology: return "laptopcomputer"
        case .family: return "heart.fill"
        case .lifestyle: return "leaf.fill"
        case .business: return "briefcase.fill"
        case .other: return "star.fill"
        }
    }

    static var icons: [String] {
        allCases.map(\.icon) + ["camera.fill", "pawprint.fill", "gift.fill", "sailboat.fill", "mountain.2.fill"]
    }
}

enum Hue: String, Codable, CaseIterable {
    case jade, lagoon, amber, coral, sky, olive
}

struct Entry: Identifiable, Codable, Equatable {
    enum Kind: String, Codable, CaseIterable {
        case deposit = "Deposit", withdrawal = "Withdrawal", opening = "Opening balance"
    }

    var id = UUID()
    var kind: Kind
    @StoredAmount var amount: Decimal
    var date: Date
    var note: String
    var signed: Decimal { kind == .withdrawal ? -amount : amount }
}

struct SavingsGoal: Identifiable, Codable, Equatable {
    var id = UUID()
    var created = Date()
    var title = ""
    var category = Category.emergency
    var icon = Category.emergency.icon
    var hue = Hue.jade
    var notes = ""
    @StoredAmount var target: Decimal = 0
    @StoredAmount var monthly: Decimal = 0
    var deadline: Date?
    var archived = false
    var entries: [Entry] = []

    var saved: Decimal { entries.reduce(0) { $0 + $1.signed } }
    var gap: Decimal { max(0, target - saved) }
    var complete: Bool { target > 0 && saved >= target }
    var progress: Decimal { target > 0 ? min(1, saved / target) : 0 }

    func plan(on date: Date, currency: Currency) -> Projection {
        Projection(start: saved, target: target, monthly: monthly, deadline: deadline, today: date, currency: currency)
    }

    func duplicate(on date: Date = Date()) -> SavingsGoal {
        var copy = self
        copy.id = UUID()
        copy.created = date
        copy.title = title + " (copy)"
        copy.archived = false
        copy.entries = []
        if let deadline, deadline.day < date.day { copy.deadline = nil }
        return copy
    }

    func deposited(in month: Date) -> Decimal {
        let start = month.month
        let end = start.addingMonths(1)
        return entries.reduce(0) { total, entry in
            guard entry.kind == .deposit, entry.date >= start, entry.date < end else { return total }
            return total + entry.amount
        }
    }

    func recording(_ entry: Entry) -> SavingsGoal {
        var copy = self
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            copy.entries[index] = entry
        } else {
            copy.entries.append(entry)
        }
        return copy
    }

    func removing(_ entry: Entry) -> SavingsGoal {
        var copy = self
        copy.entries.removeAll { $0.id == entry.id }
        return copy
    }

    var hasValidBalances: Bool {
        var balance = Decimal.zero
        guard entries.contains(where: { $0.kind == .withdrawal }) else { return true }
        let calendar = Calendar.savings
        var days: [Date: Decimal] = [:]
        for entry in entries { days[calendar.startOfDay(for: entry.date), default: 0] += entry.signed }
        for day in days.keys.sorted() {
            balance += days[day, default: 0]
            if balance < 0 { return false }
        }
        return true
    }
}

struct Record: Identifiable {
    let goal: SavingsGoal
    let entry: Entry
    var id: UUID { entry.id }
}

extension Array where Element == SavingsGoal {
    var records: [Record] {
        flatMap { goal in goal.entries.map { Record(goal: goal, entry: $0) } }
            .reversed().sorted { $0.entry.date > $1.entry.date }
    }
    var total: Decimal { reduce(0) { $0 + $1.saved } }
    var target: Decimal { reduce(0) { $0 + $1.target } }
    var gap: Decimal { reduce(0) { $0 + $1.gap } }
    var progress: Decimal { target > 0 ? (target - gap) / target : 0 }
}
