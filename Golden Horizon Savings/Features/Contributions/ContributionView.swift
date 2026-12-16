import SwiftUI

struct ContributionView: View {
    private let chooseGoal: Bool
    private let existing: Entry?
    private let canDelete: Bool
    @State private var newEntryID = UUID()
    @State private var selected: UUID?
    @State private var kind: Entry.Kind
    @State private var amount: String
    @State private var date: Date
    @State private var note: String
    @State private var deleting = false
    @State private var saving = false
    @State private var error: String?
    @EnvironmentObject private var nav: Navigator
    @EnvironmentObject private var store: SavingsStore
    @Environment(\.dismiss) private var dismiss

    init(goal: SavingsGoal?, kind: Entry.Kind, entry: Entry?, goals: [SavingsGoal]) {
        existing = entry
        if let goal, let entry {
            canDelete = entry.kind == .withdrawal || goal.removing(entry).hasValidBalances
        } else {
            canDelete = false
        }
        chooseGoal = goal == nil
        _selected = State(initialValue: goal?.id ?? goals.first(where: { !$0.complete })?.id ?? goals.first?.id)
        _kind = State(initialValue: entry?.kind ?? kind)
        _amount = State(initialValue: entry?.amount.input ?? "")
        _date = State(initialValue: entry?.date ?? Date())
        _note = State(initialValue: entry?.note ?? "")
    }

    private var goal: SavingsGoal? { store.data.goals.first { $0.id == selected } }

    var body: some View {
        SheetPage(title: existing == nil ? "Record savings" : "Edit entry") {
            if let goal {
                let parsed = store.currency.parse(amount)
                HStack(spacing: 12) {
                    GoalBadge(goal: goal)
                    VStack(alignment: .leading, spacing: 5) {
                        if chooseGoal {
                            Menu {
                                ForEach(store.goals) { item in
                                    Button("\(item.title) · \(store.currency.format(item.saved))") { selected = item.id }
                                }
                            } label: {
                                HStack {
                                    Text(goal.title).multilineTextAlignment(.leading)
                                    Image(systemName: "chevron.up.chevron.down").font(.caption.bold())
                                }.font(.headline).frame(minHeight: 44)
                            }
                        } else { Text(goal.title).font(.headline) }
                        FinancialText(store.currency.format(goal.saved) + " saved").font(.figureSmall).foregroundColor(.muted)
                    }
                    Spacer(minLength: 0)
                }
                if kind != .opening {
                    Segments(items: [.deposit, .withdrawal], selected: $kind) { $0.rawValue }
                }
                MoneyField(title: kind.rawValue, value: $amount, prominent: true)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))]) {
                    ForEach([10, 25, 50, 100], id: \.self) { suggestion in
                        Button {
                            amount = String(suggestion)
                        } label: {
                            let selectedAmount = parsed == Decimal(suggestion)
                            Text(String(suggestion)).font(.figureSmall).frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundColor(selectedAmount ? .highlight : .ink)
                                .background(selectedAmount ? Color.raised : Color.panel, in: Capsule())
                                .overlay(Capsule().strokeBorder(selectedAmount ? Color.highlight : .border))
                        }.buttonStyle(PressStyle()).accessibilityLabel(store.currency.format(Decimal(suggestion)))
                            .accessibilityAddTraits(parsed == Decimal(suggestion) ? .isSelected : [])
                            .accessibilityIdentifier("quick.\(suggestion)")
                    }
                }
                DatePicker("Entry date", selection: $date, in: ...Date(), displayedComponents: .date).insetField()
                TextField("Note (optional)", text: $note, axis: .vertical).lineLimit(2...4).insetField()
                let proposal = proposedGoal(goal, amount: parsed)
                let valid = proposal != nil && ((existing == nil && kind == .deposit) || proposal?.hasValidBalances == true)
                if let proposal {
                    DetailRow(label: "New balance", value: store.currency.format(proposal.saved))
                    if !valid {
                        Label("This change would make the balance negative. Check the amount and entry date.",
                              systemImage: "exclamationmark.circle").font(.footnote).foregroundColor(.loss)
                    } else {
                        ProgressTrack(amount: proposal.progress, color: goal.hue.adaptive, divisions: true)
                    }
                } else if parsed == 0 {
                    Text("Enter an amount above zero.").font(.footnote).foregroundColor(.loss)
                }
                ActionButton(title: existing == nil ? "Record \(kind.rawValue.lowercased())" : "Save changes",
                             icon: "checkmark") { if let proposal { commit(proposal) } }
                    .disabled(!valid || saving)
                    .accessibilityIdentifier("entry.save")
                if let existing {
                    if !canDelete {
                        Text("Deleting this entry would leave a negative balance. Adjust the related withdrawals first.")
                            .font(.footnote).foregroundColor(.loss)
                    }
                    Button("Delete entry", role: .destructive) { deleting = true }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .disabled(saving || !canDelete)
                        .confirmationDialog("Delete this entry?", isPresented: $deleting, titleVisibility: .visible) {
                            Button("Confirm deletion", role: .destructive) {
                                commit(goal.removing(existing))
                            }
                        } message: {
                            Text("The balance and history for \(goal.title) will change. This can’t be undone.")
                        }
                }
            }
        }.errorAlert($error)
    }

    private func proposedGoal(_ goal: SavingsGoal, amount: Decimal?) -> SavingsGoal? {
        guard let amount, amount > 0 else { return nil }
        let entry = Entry(id: existing?.id ?? newEntryID, kind: kind, amount: amount,
                          date: min(date, Date()), note: note.trimmed)
        return goal.recording(entry)
    }

    private func commit(_ copy: SavingsGoal) {
        guard !saving else { return }
        saving = true
        do {
            try store.save(copy)
            nav.goalFilter = GoalFilter(copy)
            dismiss()
        } catch {
            saving = false
            self.error = error.localizedDescription
        }
    }
}
