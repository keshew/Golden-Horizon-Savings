import Combine
import SwiftUI

struct SavingsError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

@MainActor
final class SavingsStore: ObservableObject {
    @Published private(set) var data = Portfolio()
    @Published private(set) var unavailable = false
    @Published private(set) var today = Date().day
    @Published var celebration: SavingsGoal?
    private let file: PortfolioFile

    var goals: [SavingsGoal] { data.includedGoals }
    var currency: Currency { data.currency }

    init(file: PortfolioFile = PortfolioFile()) {
        self.file = file
        load()
    }

    func refreshDay() {
        let day = Date().day
        if today != day { today = day }
    }

    func load() {
        do {
            data = try file.read()
            unavailable = false
        } catch {
            unavailable = true
        }
    }

    func update(_ change: (inout Portfolio) -> Void) throws {
        guard !unavailable else { throw SavingsError("Unlock your device and try again.") }
        var copy = data
        change(&copy)
        guard data != copy else { return }
        do {
            try file.write(copy)
            data = copy
        } catch let error as SavingsError {
            throw error
        } catch {
            throw SavingsError("Couldn’t save changes. Check available storage and try again.")
        }
    }

    func save(_ goal: SavingsGoal) throws {
        let wasComplete = data.goals.first { $0.id == goal.id }?.complete ?? false
        try update { portfolio in
            if let index = portfolio.goals.firstIndex(where: { $0.id == goal.id }) {
                portfolio.goals[index] = goal
            } else {
                portfolio.goals.append(goal)
            }
        }
        if goal.complete && !wasComplete && !goal.archived {
            celebration = goal
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    func reset() throws {
        try update { $0 = Portfolio() }
        celebration = nil
        ReminderService.cancel()
        CSVExport.clear()
    }
}
