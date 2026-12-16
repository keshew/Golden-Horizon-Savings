import SwiftUI

struct InsightsView: View {
    @EnvironmentObject private var store: SavingsStore
    @EnvironmentObject private var nav: Navigator
    @State private var period = Period.half

    var body: some View {
        let goals = store.goals
        let report = SavingsReport(goals: goals, period: period, today: store.today)
        Page {
            HStack {
                Text("Insights").font(.editorial)
                Spacer()
                RoundButton(icon: "chart.xyaxis.line", title: "Compare plans") { nav.modal = .forecast(nil) }
            }
            if report.hasEntries {
                Segments(items: Period.allCases, selected: $period) { $0.rawValue }
                VStack(alignment: .leading, spacing: 13) {
                    SectionHeading("Recorded savings")
                    SavingsChart(samples: report.balances)
                    Divider()
                    Text(summary(report)).font(.subheadline).foregroundColor(.muted)
                }.entrance(0)
                VStack(alignment: .leading, spacing: 15) {
                    SectionHeading("Monthly deposits")
                    if report.received > 0 {
                        SavingsChart(samples: report.deposits, legend: "Deposits", bars: true, shortRange: true)
                        trend(report)
                        Divider()
                        AdaptiveRow {
                            Metric(label: "Monthly average", value: store.currency.format(report.average))
                            Metric(label: "Largest deposit", value: store.currency.format(report.largest))
                        }
                        DetailRow(label: "Longest streak", value: report.consistent)
                        Text("A streak counts consecutive months with deposits. Averages include empty months and the current month so far.")
                            .font(.caption).foregroundColor(.muted)
                    } else {
                        EmptyPanel(icon: "calendar.badge.plus", title: "No deposits in this period",
                                   message: "Opening balances and withdrawals don’t count as deposits.",
                                   actionTitle: "Record a deposit") {
                            nav.modal = .contribution(nil, .deposit, nil)
                        }
                    }
                }.card().entrance(1)
            } else {
                EmptyPanel(icon: "chart.bar", title: "Your history starts here",
                           message: "Add an opening balance or record your first deposit to see your savings over time.",
                           illustration: Image(decorative: "SavingsLedger"))
                AdaptiveRow(spacing: 10) {
                    ActionButton(title: goals.isEmpty ? "Create a goal" : "Record a deposit", icon: "plus") {
                        nav.modal = goals.isEmpty ? .goal(nil) : .contribution(nil, .deposit, nil)
                    }
                    ActionButton(title: "Forecast", icon: "chart.xyaxis.line", secondary: true) {
                        nav.modal = .forecast(goals.first)
                    }
                }
            }
            if !goals.isEmpty {
                DistributionView(goals: goals).entrance(2)
                Text("Savings and activity exclude archived goals. Milestones include them.")
                    .font(.footnote).foregroundColor(.muted)
            }
            MilestoneStrip()
        }
    }

    private func summary(_ report: SavingsReport) -> String {
        let verb = report.net < 0 ? "Withdrawals exceeded deposits by" : "Net deposits totaled"
        return "\(verb) \(store.currency.format(abs(report.net))) since \(report.start.caption), excluding opening balances."
    }

    @ViewBuilder private func trend(_ report: SavingsReport) -> some View {
        if let latest = report.deposits.last, let previous = report.deposits.dropLast().last {
            let change = latest.value - previous.value
            let direction = change == 0 ? "the same as" : "\(store.currency.format(abs(change))) " + (change > 0 ? "above" : "below")
            Text("This month so far is \(direction) the full \(previous.date.monthLabel) total.")
                .font(.subheadline).foregroundColor(.muted)
        }
    }
}

private struct DistributionView: View {
    let goals: [SavingsGoal]
    @EnvironmentObject private var store: SavingsStore

    var body: some View {
        let items = Allocation.breakdown(goals)
        let completed = items.filter { $0.amount >= $0.goal.target }.count
        VStack(alignment: .leading, spacing: 16) {
            SectionHeading("Allocation today")
            DetailRow(label: "Completed goals", value: "\(completed) of \(items.count)")
            ForEach(items) { item in
                let goal = item.goal
                let ratio = item.fraction
                NavigationLink(value: Destination.goal(goal.id)) {
                    HStack(spacing: 12) {
                        GoalBadge(goal: goal, size: 40)
                        VStack(spacing: 8) {
                            AdaptiveRow(spacing: 6) {
                                Text(goal.title).multilineTextAlignment(.leading)
                                Spacer()
                                Text(ratio.percentage).monospacedDigit().foregroundColor(.muted)
                            }.font(.subheadline.weight(.medium))
                            ProgressTrack(amount: ratio, color: goal.hue.adaptive)
                            FinancialText(store.currency.format(item.amount)).font(.figureSmall).foregroundColor(.muted)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }.buttonStyle(PressStyle())
            }
        }
    }
}
