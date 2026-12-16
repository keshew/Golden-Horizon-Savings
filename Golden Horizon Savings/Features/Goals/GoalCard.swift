import SwiftUI

struct GoalCard: View {
    let goal: SavingsGoal
    var showStatus = false
    @EnvironmentObject private var store: SavingsStore
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.radius, style: .continuous)
        NavigationLink(value: Destination.goal(goal.id)) {
            VStack(alignment: .leading, spacing: 0) {
                banner
                VStack(alignment: .leading, spacing: 13) {
                    AdaptiveRow {
                        FinancialText(store.currency.format(goal.saved)).font(.figure)
                            .accessibilityLabel("Saved, " + store.currency.format(goal.saved))
                        Spacer(minLength: 0)
                        Text(goal.progress.percentage).font(.figureSmall).foregroundColor(goal.hue.adaptive)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(goal.hue.adaptive.opacity(0.10), in: Capsule())
                    }
                    ProgressTrack(amount: goal.progress, color: goal.hue.adaptive, divisions: true)
                    AdaptiveRow {
                        Metric(label: "Target", value: store.currency.format(goal.target))
                        Metric(label: "Remaining", value: store.currency.format(goal.gap))
                    }
                    Divider()
                    status
                }.padding(17)
            }
            .foregroundColor(.ink).background(Color.panel)
            .clipShape(shape).overlay(shape.strokeBorder(Color.border.opacity(0.7)))
            .shadow(color: Color.night.opacity(0.09), radius: 11, y: 6)
            .contentShape(shape)
        }.buttonStyle(PressStyle()).accessibilityIdentifier("goal." + goal.title)
    }

    private var banner: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 8) {
                Label(showStatus ? goal.category.rawValue + " · " + GoalFilter(goal).rawValue : goal.category.rawValue,
                      systemImage: goal.icon)
                    .font(.caption.weight(.medium)).foregroundColor(.sage)
                Text(goal.title).font(.heading).foregroundColor(.ivory)
                    .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            if !type.isAccessibilitySize {
                CategoryArt(category: goal.category)
                    .foregroundColor(goal.hue.tint).frame(width: 91, height: 65)
            }
        }
        .padding(.horizontal, 17).padding(.vertical, 15)
        .background(HeroSurface(hue: goal.hue, bend: goal.category.bend))
    }

    private var status: some View {
        HStack(spacing: 9) {
            Image(systemName: goal.archived ? "archivebox" : (goal.complete ? "checkmark.seal.fill" : "calendar"))
                .foregroundColor(goal.complete ? .bronze : .muted)
            VStack(alignment: .leading, spacing: 4) {
                if goal.archived {
                    Text("Archived")
                } else if goal.complete {
                    Text("Target reached").foregroundColor(.bronze)
                } else {
                    if let date = goal.deadline {
                        Text((date.day < store.today ? "Past due · " : "Target date · ") + date.caption)
                            .foregroundColor(date.day < store.today ? .loss : .ink)
                    }
                    Text(goal.monthly > 0 ? "Estimate · " + goal.plan(on: store.today, currency: store.currency).estimate :
                            "No monthly plan")
                }
            }.multilineTextAlignment(.leading)
            Spacer()
            Image(systemName: "chevron.right").font(.caption2.weight(.bold))
        }.font(.caption.weight(.medium)).foregroundColor(.muted)
    }
}
