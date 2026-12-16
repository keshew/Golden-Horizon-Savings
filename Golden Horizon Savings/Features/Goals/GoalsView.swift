import SwiftUI

struct GoalsView: View {
    private var filter: GoalFilter { nav.goalFilter }
    @State private var query = GoalQuery()
    @EnvironmentObject private var store: SavingsStore
    @EnvironmentObject private var nav: Navigator
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let goals = query.results(in: store.data.goals, filter: filter)
        let searching = !query.text.trimmed.isEmpty
        Page(spacing: 16) {
            HStack {
                Text("Goals").font(.editorial)
                Spacer()
                RoundButton(icon: "plus", title: "New goal") { nav.modal = .goal(nil) }
            }
            SearchField(title: "Search all goals", text: $query.text)
            if searching {
                Text("Searching active, completed and archived goals").font(.caption).foregroundColor(.muted)
            } else {
                Segments(items: GoalFilter.allCases, selected: $nav.goalFilter) { $0.rawValue }
            }
            if !goals.isEmpty {
                AdaptiveRow {
                    Eyebrow("\(goals.count) " + (goals.count == 1 ? "goal" : "goals")).foregroundColor(.muted)
                    Spacer(minLength: 0)
                    Menu {
                        Picker("Sort by", selection: $query.order) {
                            ForEach(GoalOrder.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Label(query.order.rawValue, systemImage: "arrow.up.arrow.down").font(.footnote.weight(.medium))
                            .padding(.horizontal, 12).frame(minHeight: 44).background(Color.panel, in: Capsule())
                    }.accessibilityLabel("Sort goals, " + query.order.rawValue)
                }
            }
            if goals.isEmpty && searching {
                EmptyPanel(icon: "magnifyingglass", title: "No matches", message: "Try a name, category or description.",
                           actionTitle: "Clear search") { query.text = "" }
            } else if goals.isEmpty {
                let icon = filter == .completed ? "checkmark.seal" : (filter == .archived ? "archivebox" : "flag")
                EmptyPanel(icon: icon, title: "No \(filter.rawValue.lowercased()) goals", message: emptyMessage,
                           illustration: filter == .active ? Image(decorative: "GoalSummit") : nil,
                           actionTitle: filter == .active ? "Create a goal" : "View active goals") {
                    if filter == .active { nav.modal = .goal(nil) }
                    else { nav.goalFilter = .active }
                }
            } else {
                LazyVStack(spacing: 16) {
                    ForEach(Array(goals.enumerated()), id: \.element.id) { index, goal in
                        GoalCard(goal: goal, showStatus: searching).entrance(index)
                    }
                }.animation(reduced ? nil : .easeInOut(duration: 0.3), value: goals.map(\.id))
            }
        }
        .onChange(of: store.data.goals.count) { _ in query.text = "" }
    }

    private var emptyMessage: String {
        switch filter {
        case .active: return "Choose what you’re saving for and how much you’d like to set aside."
        case .completed: return "Goals move here once their balances reach the target."
        case .archived: return "Archive a goal to set it aside without losing its history."
        }
    }
}
