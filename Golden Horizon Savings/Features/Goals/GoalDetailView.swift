import SwiftUI

struct GoalDetailView: View {
    let id: UUID
    @EnvironmentObject private var store: SavingsStore
    @EnvironmentObject private var nav: Navigator
    @Environment(\.dismiss) private var dismiss
    @State private var deleting = false
    @State private var error: String?

    private var goal: SavingsGoal? { store.data.goals.first { $0.id == id } }

    var body: some View {
        Page {
            if let goal {
                hero(goal)
                if goal.archived {
                    ActionButton(title: "Restore goal", icon: "arrow.uturn.backward") { toggleArchive(goal) }
                } else {
                    AdaptiveRow(spacing: 10) {
                        ActionButton(title: "Deposit", icon: "plus") { nav.modal = .contribution(goal, .deposit, nil) }
                        ActionButton(title: "Withdraw", icon: "minus", secondary: true) {
                            nav.modal = .contribution(goal, .withdrawal, nil)
                        }.disabled(goal.saved == 0)
                    }
                }
                if !goal.notes.isEmpty { Text(goal.notes).font(.body).foregroundColor(.muted) }
                planCard(goal)
                HistoryPanel(goals: [goal])
                MilestoneStrip(goal: goal)
                if !goal.entries.isEmpty {
                    VStack(spacing: 8) {
                        SectionHeading("Timeline", link: "All entries") { nav.path.append(.activity(id)) }
                        ActivityList(records: Array([goal].records.prefix(5)), showGoal: false)
                    }
                }
                if !goal.archived {
                    ActionButton(title: "Archive goal", icon: "archivebox", secondary: true) { toggleArchive(goal) }
                }
                ActionButton(title: "Duplicate goal", icon: "doc.on.doc", secondary: true) {
                    nav.modal = .duplicate(goal)
                }
                Button("Delete goal", role: .destructive) { deleting = true }
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .navigationTitle(goal?.category.rawValue ?? "Goal")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { if let goal { nav.modal = .goal(goal) } }
            }
        }
        .confirmationDialog("Delete this goal and all its entries?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Delete permanently", role: .destructive) {
                do {
                    try store.update { $0.goals.removeAll { $0.id == id } }
                    dismiss()
                } catch { self.error = error.localizedDescription }
            }
        }.errorAlert($error)
    }

    private func hero(_ goal: SavingsGoal) -> some View {
        VStack(spacing: 20) {
            Label(goal.title, systemImage: goal.icon).font(.heading)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            SavingsRing(progress: goal.progress, tint: goal.hue.tint, size: 160)
            VStack(spacing: 4) {
                Text("Saved").font(.caption).foregroundColor(.sage)
                BalanceText(amount: goal.saved, currency: store.currency).font(.figure)
                    .accessibilityIdentifier("balance.goal")
            }
            Divider().overlay(Color.ivory.opacity(0.16))
            AdaptiveRow {
                Metric(label: "Target", value: store.currency.format(goal.target), light: true)
                Metric(label: "Remaining", value: store.currency.format(goal.gap), light: true)
            }
        }.foregroundColor(.ivory).padding(22)
            .background {
                HeroSurface(hue: goal.hue, bend: goal.category.bend)
                    .overlay(alignment: .bottomTrailing) {
                        CategoryArt(category: goal.category).foregroundColor(goal.hue.tint.opacity(0.13))
                            .frame(width: 194, height: 135)
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: Layout.hero, style: .continuous))
    }

    private func planCard(_ goal: SavingsGoal) -> some View {
        let plan = goal.plan(on: store.today, currency: store.currency)
        return VStack(alignment: .leading, spacing: 11) {
            SectionHeading("Monthly plan", link: "Compare") { nav.modal = .forecast(goal) }
            AdaptiveRow {
                Metric(label: "Planned monthly", value: store.currency.format(goal.monthly), icon: "calendar")
                Metric(label: "Estimated finish", value: plan.estimate, icon: "flag")
            }.padding(.vertical, 5)
            Divider()
            if goal.monthly > 0 {
                let actual = goal.deposited(in: store.today)
                DetailRow(label: "Deposited this month", value: store.currency.format(actual))
                ProgressTrack(amount: min(1, actual / goal.monthly), color: goal.hue.adaptive)
                if actual == goal.monthly {
                    Label("Monthly plan met", systemImage: "checkmark.circle.fill")
                        .foregroundColor(.mintTint).font(.subheadline)
                } else {
                    DetailRow(label: actual > goal.monthly ? "Above plan" : "Left this month",
                              value: store.currency.format(abs(goal.monthly - actual)))
                }
                Text("Compared with your current monthly plan. Opening balances and withdrawals are excluded.")
                    .font(.caption).foregroundColor(.muted)
            }
            Button("Adjust monthly plan") { nav.modal = .goal(goal) }
                .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
            DetailRow(label: "Target date", value: goal.deadline?.caption ?? "Not set")
            DetailRow(label: "Required monthly", value: plan.required)
            if let deadline = goal.deadline, !goal.complete, plan.payments == 0 {
                Text(deadline.day < store.today ? "Your target date has passed. Edit the goal to set a new date." :
                     "The deadline is before the first payment. You’d need to cover the gap up front.")
                    .font(.footnote).foregroundColor(.highlight)
            }
            Divider()
            DisclosureGroup("How the estimate works") {
                Text(Projection.explanation).font(.footnote).foregroundColor(.muted).padding(.top, 8)
            }.font(.subheadline)
        }.card()
    }

    private func toggleArchive(_ goal: SavingsGoal) {
        var changed = goal
        changed.archived.toggle()
        do {
            try store.save(changed)
            nav.goalFilter = GoalFilter(changed)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
