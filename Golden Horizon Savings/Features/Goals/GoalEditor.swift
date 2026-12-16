import SwiftUI

struct GoalEditor: View {
    private let editing: Bool
    private let duplicate: Bool
    @State private var saving = false
    @EnvironmentObject private var nav: Navigator
    @State private var goal: SavingsGoal
    @State private var target: String
    @State private var monthly: String
    @State private var opening = ""
    @State private var error: String?
    @EnvironmentObject private var store: SavingsStore
    @Environment(\.dismiss) private var dismiss

    init(existing: SavingsGoal?, duplicate: Bool = false) {
        self.duplicate = duplicate
        editing = existing != nil && !duplicate
        _goal = State(initialValue: existing ?? SavingsGoal())
        _target = State(initialValue: existing?.target.input ?? "")
        _monthly = State(initialValue: existing?.monthly.input ?? "")
    }

    var body: some View {
        SheetPage(title: duplicate ? "Duplicate goal" : (editing ? "Edit goal" : "New goal")) {
            if duplicate {
                Text("The copy starts with no entries. Your original balance won’t change.")
                    .font(.subheadline).foregroundColor(.muted)
            }
            HStack(spacing: 12) {
                GoalBadge(goal: goal)
                TextField("Goal name", text: $goal.title).submitLabel(.done).accessibilityIdentifier("goal.name")
                    .font(.heading).insetField()
            }
            MoneyField(title: "Target amount", value: $target, prominent: true)
            if editing {
                DetailRow(label: "Saved in activity", value: store.currency.format(goal.saved))
            } else {
                MoneyField(title: "Already saved (optional)", value: $opening)
                Text("This sets the opening balance. It won’t count as a deposit.")
                    .font(.footnote).foregroundColor(.muted)
            }
            MoneyField(title: "Monthly plan (optional)", value: $monthly)
            VStack(spacing: 12) {
                Toggle("Set a target date", isOn: Binding(
                    get: { goal.deadline != nil },
                    set: { goal.deadline = $0 ? store.today.addingMonths(12) : nil }
                )).tint(.controlTint)
                if let deadline = goal.deadline, deadline.day < store.today {
                    DetailRow(label: "Past target date", value: deadline.caption)
                    Button("Choose a new date") { goal.deadline = store.today.addingMonths(1) }
                        .frame(minHeight: 44)
                } else if goal.deadline != nil {
                    DatePicker("Target date", selection: Binding(
                        get: { goal.deadline ?? store.today },
                        set: { goal.deadline = $0.day }
                    ), in: store.today..., displayedComponents: .date)
                }
            }.card()
            HStack {
                SectionHeading("Style")
                Spacer()
                CategoryArt(category: goal.category).foregroundColor(goal.hue.adaptive)
                    .frame(width: 76, height: 54)
            }
            GoalStylePicker(goal: $goal)
            TextField("Description (optional)", text: $goal.notes, axis: .vertical)
                .lineLimit(2...5).insetField()
            if goal.title.trimmed.isEmpty || (store.currency.parse(target) ?? 0) <= 0 {
                Text("Enter a name and a target greater than zero.").font(.footnote).foregroundColor(.muted)
            }
            ActionButton(title: editing ? "Save changes" : "Create goal", icon: "checkmark", action: save)
                .disabled(saving || goal.title.trimmed.isEmpty || (store.currency.parse(target) ?? 0) <= 0 ||
                          store.currency.parse(monthly, optional: true) == nil || store.currency.parse(opening, optional: true) == nil)
                .accessibilityIdentifier("goal.save")
        }.errorAlert($error)
    }

    private func save() {
        guard let amount = store.currency.parse(target), amount > 0 else {
            error = "Enter a target greater than zero, without grouping separators."
            return
        }
        guard let plan = store.currency.parse(monthly, optional: true),
              let initial = store.currency.parse(opening, optional: true) else {
            error = "Enter nonnegative amounts with up to \(store.currency.digits) decimal places."
            return
        }
        guard !saving else { return }
        saving = true
        var copy = goal
        copy.title = goal.title.trimmed
        copy.notes = goal.notes.trimmed
        copy.target = amount
        copy.monthly = plan
        if !editing && initial > 0 {
            copy.entries.append(Entry(kind: .opening, amount: initial, date: copy.created, note: ""))
        }
        do {
            try store.save(copy)
            nav.goalFilter = GoalFilter(copy)
            if duplicate { nav.path = [.goal(copy.id)] }
            dismiss()
        } catch {
            saving = false
            self.error = error.localizedDescription
        }
    }
}
