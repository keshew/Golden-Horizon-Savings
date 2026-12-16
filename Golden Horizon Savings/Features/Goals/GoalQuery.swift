import Foundation

enum GoalFilter: String, CaseIterable {
    case active = "Active", completed = "Completed", archived = "Archived"

    init(_ goal: SavingsGoal) {
        self = goal.archived ? .archived : (goal.complete ? .completed : .active)
    }
}

enum GoalOrder: String, CaseIterable {
    case newest = "Newest first", progress = "Highest progress", deadline = "Earliest target date", amount = "Largest target"
}

struct GoalQuery {
    var text = ""
    var order = GoalOrder.newest

    func results(in goals: [SavingsGoal], filter: GoalFilter) -> [SavingsGoal] {
        let term = text.trimmed
        let matches = goals.filter { goal in
            if term.isEmpty { return GoalFilter(goal) == filter }
            return [goal.title, goal.category.rawValue, goal.notes].contains { $0.localizedStandardContains(term) }
        }
        if order == .progress {
            return matches.map { ($0, $0.progress) }.sorted { $0.1 > $1.1 }.map(\.0)
        }
        return matches.sorted { a, b in
            switch order {
            case .deadline: return (a.deadline ?? .distantFuture) < (b.deadline ?? .distantFuture)
            case .amount: return a.target > b.target
            default: return a.created > b.created
            }
        }
    }
}
