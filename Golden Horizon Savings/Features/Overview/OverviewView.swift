import SwiftUI

struct OverviewView: View {
    @EnvironmentObject private var store: SavingsStore
    @EnvironmentObject private var nav: Navigator

    var body: some View {
        let goals = store.goals
        let featured = goals.lazy.filter { !$0.complete }.min {
            ($0.deadline ?? .distantFuture) < ($1.deadline ?? .distantFuture)
        }
        Page {
            header
            SavingsHero(goals: goals).entrance(0)
            AdaptiveRow(spacing: 10) {
                ActionButton(title: goals.isEmpty ? "Create a goal" : "Add entry", icon: "plus") {
                    nav.modal = goals.isEmpty ? .goal(nil) : .contribution(nil, .deposit, nil)
                }
                ActionButton(title: "Forecast", icon: "chart.xyaxis.line", secondary: true) {
                    nav.modal = .forecast(featured)
                }
            }.entrance(1)
            if goals.isEmpty {
                if store.data.goals.isEmpty {
                    EmptyPanel(icon: "flag", title: "What’s on your horizon?",
                               message: "Add your balance and a monthly plan to see when you could reach your goal.")
                } else {
                    EmptyPanel(icon: "archivebox", title: "Your goals are archived",
                               message: "Restore a goal to include its balance here.", actionTitle: "Show archive") {
                        nav.goalFilter = .archived
                        nav.tab = .goals
                    }
                }
            } else {
                MonthlySummary(goals: goals).entrance(2)
                if let featured {
                    VStack(spacing: 13) {
                        SectionHeading("In focus", link: "All goals") { nav.goalFilter = .active; nav.tab = .goals }
                        GoalCard(goal: featured)
                    }.entrance(3)
                } else {
                    ActionButton(title: "Start another goal", icon: "flag", secondary: true) { nav.modal = .goal(nil) }
                }
                HistoryPanel(goals: goals).entrance(4)
                if goals.contains(where: { !$0.entries.isEmpty }) {
                    VStack(spacing: 10) {
                        SectionHeading("Recent activity", link: "View all") { nav.path.append(.activity(nil)) }
                        ActivityList(records: Array(goals.records.prefix(4)))
                    }
                }
            }
            MilestoneStrip()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow("Golden Horizon").foregroundColor(.bronze)
                Text(store.data.name.isEmpty ? "Overview" : "Hello, \(store.data.name)")
                    .font(.editorial).lineLimit(2).minimumScaleFactor(0.75)
            }
            Spacer()
            Button { nav.tab = .profile } label: {
                HorizonMark().padding(4).frame(width: 48, height: 48).background(Color.night, in: Circle())
                    .overlay(Circle().strokeBorder(Color.champagne.opacity(0.44)))
            }.accessibilityLabel("Profile")
        }
    }
}

private struct MonthlySummary: View {
    let goals: [SavingsGoal]
    @EnvironmentObject private var store: SavingsStore

    var body: some View {
        let report = SavingsReport(goals: goals, period: .month, today: store.today)
        VStack(alignment: .leading, spacing: 15) {
            AdaptiveRow {
                Text("Net saved · " + store.today.monthLabel).font(.headline)
                Spacer(minLength: 0)
                FinancialText(store.currency.format(report.net)).font(.amount)
                    .foregroundColor(report.net < 0 ? .loss : .mintTint)
                    .accessibilityLabel("Net saved, " + store.currency.format(report.net))
            }
            AdaptiveRow(spacing: 10) {
                Metric(label: "Deposits", value: store.currency.format(report.received), icon: "arrow.down.left")
                    .card(padding: 13)
                Metric(label: "Withdrawals", value: store.currency.format(report.withdrawn), icon: "arrow.up.right")
                    .card(padding: 13)
            }
        }
    }
}
