import Foundation

enum Appearance: String, CaseIterable, Codable {
    case midnight = "Midnight", daylight = "Daylight", system = "System"
}

struct Reminder: Codable, Equatable {
    var enabled = false
    var weekday = 1
    var hour = 18
    var minute = 0
    var weekly = true
}

struct Portfolio: Codable, Equatable {
    var version = 1
    var clientID = UUID()
    var onboarded = false
    var name = ""
    var appearance = Appearance.midnight
    var currency = Currency.USD
    var reminder = Reminder()
    var goals: [SavingsGoal] = []

    var includedGoals: [SavingsGoal] { goals.filter { !$0.archived } }

    func validate() throws {
        guard version == 1, (1...7).contains(reminder.weekday), (0...23).contains(reminder.hour),
              (0...59).contains(reminder.minute), Set(goals.map(\.id)).count == goals.count else {
            throw SavingsError("The savings file has invalid or unsupported records.")
        }
        var ids = Set<UUID>()
        for goal in goals {
            guard validAmount(goal.target), goal.target > 0, validAmount(goal.monthly),
                  !goal.title.trimmed.isEmpty, validDate(goal.created),
                  goal.deadline.map(validDate) != false else {
                throw SavingsError("Enter a name, a positive target and a nonnegative monthly plan.")
            }
            var opening = false
            for entry in goal.entries {
                guard validAmount(entry.amount), entry.amount > 0, ids.insert(entry.id).inserted,
                      validDate(entry.date),
                      !(entry.kind == .opening && opening) else {
                    throw SavingsError("Check entry amounts and opening balances.")
                }
                if entry.kind == .opening { opening = true }
            }
            guard goal.hasValidBalances else {
                throw SavingsError("This change would leave a negative balance. Check earlier entry dates and amounts.")
            }
        }
        guard canDisplay(currency) else {
            throw SavingsError("This currency can’t show the fractional amounts in your records. Choose a currency with two decimal places.")
        }
    }

    private func validAmount(_ value: Decimal) -> Bool {
        value.isFinite && value >= 0 && value < 1_000_000_000_000_000
    }

    private func validDate(_ date: Date) -> Bool {
        date.timeIntervalSinceReferenceDate.isFinite && date > .distantPast && date < .distantFuture
    }

    func canDisplay(_ unit: Currency) -> Bool {
        goals.allSatisfy { goal in
            goal.target.rounded(unit.digits) == goal.target &&
            goal.monthly.rounded(unit.digits) == goal.monthly &&
            goal.entries.allSatisfy { $0.amount.rounded(unit.digits) == $0.amount }
        }
    }
}
