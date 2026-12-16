import SwiftUI

struct ForecastView: View {
    private static let balanceDigits = 30
    private let name: String?
    private let originalDeadline: Date?
    @State private var starting: String
    @State private var target: String
    @State private var current: String
    @State private var adjusted: String
    @State private var extra = ""
    @State private var deadline: Date
    @State private var expanded = false
    @EnvironmentObject private var store: SavingsStore

    init(goal: SavingsGoal?) {
        name = goal?.title
        originalDeadline = goal?.deadline
        _starting = State(initialValue: goal?.saved.input ?? "")
        _target = State(initialValue: goal?.target.input ?? "")
        _current = State(initialValue: goal?.monthly.input ?? "")
        _adjusted = State(initialValue: goal?.monthly.input ?? "")
        _deadline = State(initialValue: max(goal?.deadline ?? Date().day.addingMonths(12), Date().day))
    }

    private var plans: (Projection, Projection)? {
        let unit = store.currency
        guard let start = unit.parse(starting, optional: true, wholeDigits: Self.balanceDigits),
              let goal = unit.parse(target), goal > 0,
              let base = unit.parse(current, optional: true),
              let change = unit.parse(adjusted, optional: true),
              let bonus = unit.parse(extra, optional: true) else { return nil }
        return (
            Projection(start: start, target: goal, monthly: base, deadline: deadline, today: store.today, currency: unit),
            Projection(start: start, target: goal, monthly: change, extra: bonus, deadline: deadline, today: store.today, currency: unit)
        )
    }

    var body: some View {
        SheetPage(title: "Savings forecast") {
            VStack(alignment: .leading, spacing: 7) {
                if let name { Eyebrow(name).foregroundColor(.highlight) }
                Text("Compare two plans").font(.editorial)
                Text("Changes here won’t affect your records. Blank payments count as zero.")
                    .font(.subheadline).foregroundColor(.muted)
            }
            MoneyField(title: "Target amount", value: $target, prominent: true)
            MoneyField(title: "Starting balance", value: $starting, wholeDigits: Self.balanceDigits)
            if let originalDeadline, originalDeadline.day < store.today {
                Text("The original date, \(originalDeadline.caption), has passed. Choose a new date for this comparison.")
                    .font(.footnote).foregroundColor(.highlight)
            }
            DatePicker("Target date", selection: $deadline, in: store.today..., displayedComponents: .date)
                .insetField()
                .onChange(of: store.today) { today in deadline = max(today, deadline) }
            Divider()
            SectionHeading("Monthly payments")
            MoneyField(title: "Current plan", value: $current)
            MoneyField(title: "Adjusted plan", value: $adjusted)
            MoneyField(title: "Extra payment today · adjusted plan", value: $extra)
            if let (base, change) = plans {
                ForecastResults(base: base, change: change)
            } else {
                Text("Enter a positive target and nonnegative amounts with up to \(store.currency.digits) decimal places.")
                    .font(.subheadline).foregroundColor(.muted).card()
            }
            DisclosureGroup("How projections work", isExpanded: $expanded) {
                Text(Projection.explanation).font(.footnote).foregroundColor(.muted).padding(.top, 8)
            }.card()
        }
    }
}

private struct ForecastResults: View {
    let base: Projection
    let change: Projection
    @State private var showTable = false
    @State private var limit = 12

    private var series: [Sample] {
        let horizon = max(base.payments ?? 0, base.months ?? (base.monthly > 0 ? 1200 : 0),
                          change.months ?? (change.monthly > 0 ? 1200 : 0))
        return (0...max(1, min(horizon, 1200))).map { offset in
            Sample(date: base.today.addingMonths(offset), value: base.balance(at: offset),
                   comparison: change.balance(at: offset))
        }
    }

    private func duration(_ plan: Projection) -> String {
        guard plan.monthly > 0 || plan.gap == 0 else { return "No payments" }
        guard let count = plan.months, count <= 1200 else { return "Over 100 years" }
        return count == 0 ? "Today" : "\(count) " + (count == 1 ? "month" : "months")
    }

    private func row(_ label: String, _ left: String, _ right: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Text(label).font(.subheadline.weight(.medium))
            AdaptiveRow {
                Metric(label: "Current", value: left)
                Metric(label: "Adjusted", value: right)
            }
        }
        .accessibilityElement(children: .combine)
    }

    var body: some View {
        let samples = series
        let unit = base.currency
        VStack(alignment: .leading, spacing: 16) {
            SectionHeading("Projected balances")
            if let old = base.months, let new = change.months, old != new, max(old, new) <= 1200 {
                let months = abs(old - new)
                let unit = months == 1 ? "month" : "months"
                let direction = new < old ? "earlier" : "later"
                Label("The adjusted plan reaches the target \(months) \(unit) \(direction).",
                      systemImage: "calendar")
                    .font(.subheadline.weight(.medium)).foregroundColor(.bronze)
            }
            SavingsChart(samples: samples, legend: "Current", forecast: true)
            if samples.count == 1201 {
                Text("Chart and table show the first 100 years only.").font(.caption).foregroundColor(.muted)
            }
            row("Gap today", unit.format(base.gap), unit.format(change.gap))
            row("Time", duration(base), duration(change))
            row("Estimated finish", base.estimate, change.estimate)
            row("Required monthly", base.required, change.required)
            let count = base.payments ?? 0
            row("At deadline", unit.format(base.balance(at: count)), unit.format(change.balance(at: count)))
            if count == 0 {
                Text("The deadline comes before the first payment. Any gap would need to be covered up front.")
                    .font(.footnote).foregroundColor(.muted)
            }
            DisclosureGroup("Month by month", isExpanded: $showTable) {
                ForEach(samples.prefix(limit + 1)) { sample in
                    row(sample.date.caption, unit.format(sample.value), unit.format(sample.comparison ?? 0))
                }
                if samples.count > limit + 1 {
                    Button("Show next year") { limit += 12 }.padding(.top, 8)
                }
            }
        }.card()
    }
}
