import SwiftUI

struct Milestone: Identifiable {
    let title: String
    let detail: String
    let icon: String
    let achieved: Bool
    var id: String { title }

    init(_ title: String, _ detail: String, _ icon: String, _ achieved: Bool) {
        self.title = title
        self.detail = detail
        self.icon = icon
        self.achieved = achieved
    }

    static func list(_ goals: [SavingsGoal], individual: Bool = false) -> [Milestone] {
        let months = Set(goals.lazy.flatMap(\.entries).filter { $0.kind == .deposit }.map { $0.date.month })
        let consistent = months.contains { months.contains($0.addingMonths(-1)) && months.contains($0.addingMonths(-2)) }
        let progress = goals.map(\.progress).max() ?? 0
        let finished = goals.filter(\.complete).count
        var results = [
            Milestone("First Goal", "Create a savings goal.", "flag.fill", !goals.isEmpty),
            Milestone("First Contribution", "Record a deposit.", "plus", !months.isEmpty),
            Milestone("Quarter of the Way", "Reach 25% of a target.", "circle.bottomhalf.filled", progress >= 0.25),
            Milestone("Halfway There", "Reach 50% of a target.", "circle.lefthalf.filled", progress >= 0.5),
            Milestone("Goal Completed", "Reach a target in full.", "checkmark", finished > 0),
            Milestone("Consistent Saver", "Deposit in three consecutive months.", "calendar", consistent)
        ]
        if !individual {
            results.append(Milestone("Multiple Goals Completed", "Reach two targets.", "star.fill", finished >= 2))
        }
        return results
    }
}

struct Medallion: View {
    let icon: String
    let earned: Bool
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            Circle().fill(AngularGradient(colors: [.champagne, .ivory, Color(hex: 0x99713F), .ivory, .champagne], center: .center))
            Circle().fill(Color.night).padding(size * 0.055)
            DialTicks().stroke(Color.metal, lineWidth: 0.8).padding(size * 0.09)
            Circle().strokeBorder(Color.metal, lineWidth: size * 0.012).padding(size * 0.15)
            Circle().fill(LinearGradient(colors: [Color.champagne.opacity(0.25), .clear],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                .padding(size * 0.16)
            Image(systemName: icon).font(.system(size: size * 0.34, weight: .semibold)).foregroundStyle(Color.metal)
        }.frame(width: size, height: size)
            .saturation(earned ? 1 : 0).opacity(earned ? 1 : 0.46)
            .shadow(color: Color.champagne.opacity(earned ? 0.15 : 0), radius: 8)
            .accessibilityHidden(true)
    }
}

struct MilestoneStrip: View {
    var goal: SavingsGoal?
    @EnvironmentObject private var store: SavingsStore
    @EnvironmentObject private var nav: Navigator
    @ScaledMetric(relativeTo: .caption) private var column: CGFloat = 88
    @State private var selected: Milestone?

    var body: some View {
        let items = Milestone.list(goal.map { [$0] } ?? store.data.goals, individual: goal != nil)
        VStack(alignment: .leading, spacing: 14) {
            SectionHeading("Milestones", link: goal == nil ? "View all" : "\(items.filter(\.achieved).count) of \(items.count)") {
                nav.path.append(.achievements)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 7) {
                    ForEach(items) { item in
                        Button {
                            selected = item
                        } label: {
                            VStack(spacing: 9) {
                                Medallion(icon: item.icon, earned: item.achieved)
                                Text(item.title).font(.caption2.weight(.medium))
                                    .foregroundColor(item.achieved ? .ink : .muted)
                                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                            }.frame(width: column)
                        }.buttonStyle(PressStyle()).accessibilityValue(item.achieved ? "Earned" : "In progress")
                    }
                }.padding(.vertical, 6)
            }
        }
        .alert(item: $selected) { item in
            Alert(title: Text(item.title), message: Text((item.achieved ? "Earned. " : "In progress. ") + item.detail))
        }
    }
}

struct AchievementsView: View {
    @EnvironmentObject private var store: SavingsStore

    var body: some View {
        let items = Milestone.list(store.data.goals)
        let earned = items.filter(\.achieved).count
        Page {
            VStack(alignment: .leading, spacing: 10) {
                Text("Milestones").font(.editorial)
                Text("\(earned) of \(items.count) earned").foregroundColor(.bronze).font(.headline)
                ProgressTrack(amount: Decimal(earned) / Decimal(items.count), color: .bronze)
                Text("Based on current balances and activity, including archived goals.")
                    .font(.subheadline).foregroundColor(.muted)
            }
            VStack(spacing: 0) {
                ForEach(items) { item in
                    HStack(spacing: 14) {
                        Medallion(icon: item.icon, earned: item.achieved)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.title).font(.headline)
                            Text(item.detail).font(.subheadline).foregroundColor(.muted)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: item.achieved ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(item.achieved ? .bronze : .muted)
                            .accessibilityLabel(item.achieved ? "Earned" : "In progress")
                    }.padding(.vertical, 16).accessibilityElement(children: .combine)
                    if item.id != items.last?.id { Divider().padding(.leading, 70) }
                }
            }
        }
    }
}
