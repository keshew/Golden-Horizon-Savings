import SwiftUI

struct ActivityView: View {
    let goalID: UUID?
    @EnvironmentObject private var store: SavingsStore

    var body: some View {
        let goals = goalID.map { id in store.data.goals.filter { $0.id == id } } ?? store.goals
        FilteredActivity(records: goals.records, title: goalID == nil ? "All unarchived goals" : goals.first?.title ?? "Savings",
                         showGoal: goalID == nil, today: store.today)
    }
}

private struct FilteredActivity: View {
    let records: [Record]
    let title: String
    let showGoal: Bool
    let today: Date
    @State private var filter = ActivityFilter()

    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 6) {
                Text("Activity").font(.editorial)
                Text(title)
                    .font(.subheadline).foregroundColor(.muted)
            }
            SearchField(title: "Search goals or notes", text: $filter.search)
            Segments(items: Period.allCases, selected: $filter.period) { $0.rawValue }
            Picker("Entry type", selection: $filter.kind) {
                Text("All entries").tag(Entry.Kind?.none)
                ForEach(Entry.Kind.allCases, id: \.self) { kind in
                    Text(kind.rawValue).tag(Optional(kind))
                }
            }.pickerStyle(.menu).frame(minHeight: 44)
            let matches = filter.apply(to: records, today: today)
            if records.isEmpty {
                Text("No entries yet.").foregroundColor(.muted)
            } else if matches.isEmpty {
                EmptyPanel(icon: "line.3.horizontal.decrease.circle", title: "No matching entries",
                           message: "Try another date range or entry type.", actionTitle: "Clear filters") {
                    filter = ActivityFilter()
                }
            } else {
                ActivityList(records: matches, showGoal: showGoal)
            }
        }.navigationTitle("Savings history")
    }
}

struct ActivityList: View {
    let records: [Record]
    var showGoal = true
    @EnvironmentObject private var store: SavingsStore
    @EnvironmentObject private var nav: Navigator

    var body: some View {
        if records.isEmpty {
            EmptyPanel(icon: "arrow.left.arrow.right", title: "No activity yet",
                       message: "Your opening balance, deposits and withdrawals will appear here.",
                       actionTitle: store.goals.isEmpty ? "Create a goal" : "Record a deposit") {
                nav.modal = store.goals.isEmpty ? .goal(nil) : .contribution(nil, .deposit, nil)
            }
        } else {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Array(records.enumerated()), id: \.element.id) { index, record in
                    if index == 0 || record.entry.date.day != records[index - 1].entry.date.day {
                        Text(record.entry.date.caption).font(.caption.weight(.medium)).foregroundColor(.muted)
                            .padding(.top, index == 0 ? 0 : 14).padding(.bottom, 5)
                            .accessibilityAddTraits(.isHeader)
                    }
                    row(record)
                    if index + 1 < records.count && record.entry.date.day == records[index + 1].entry.date.day {
                        Divider().padding(.leading, 50)
                    }
                }
            }.card()
        }
    }

    private func row(_ record: Record) -> some View {
        let entry = record.entry
        let color: Color = entry.kind == .withdrawal ? .loss : (entry.kind == .opening ? .muted : .mintTint)
        let amount = (entry.kind == .deposit ? "+" : "") + store.currency.format(entry.signed)
        return Button {
            nav.modal = .contribution(record.goal, entry.kind, entry)
        } label: {
            HStack(alignment: .top, spacing: 11) {
                if showGoal {
                    GoalBadge(goal: record.goal, size: 39)
                } else {
                    Image(systemName: entry.kind == .withdrawal ? "arrow.up.right" : (entry.kind == .opening ? "flag" : "arrow.down.left"))
                        .font(.system(size: 15, weight: .semibold)).foregroundColor(color)
                        .frame(width: 39, height: 39).background(color.opacity(0.12), in: Circle())
                }
                VStack(alignment: .leading, spacing: 5) {
                    AdaptiveRow(spacing: 5) {
                        Text(showGoal ? record.goal.title : entry.kind.rawValue).font(.subheadline.weight(.semibold))
                        Spacer(minLength: 0)
                        FinancialText(amount).font(.figureSmall).foregroundColor(color)
                    }
                    if showGoal { Text(entry.kind.rawValue).foregroundColor(.muted).font(.caption) }
                    if !entry.note.isEmpty { Text(entry.note).font(.caption).foregroundColor(.muted).lineLimit(3) }
                }
                Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).foregroundColor(.muted).padding(.top, 5)
            }.padding(.vertical, 11).multilineTextAlignment(.leading).contentShape(Rectangle())
        }.buttonStyle(PressStyle()).accessibilityHint("Edit or delete this entry")
            .accessibilityIdentifier("activity." + entry.kind.rawValue)
    }
}
