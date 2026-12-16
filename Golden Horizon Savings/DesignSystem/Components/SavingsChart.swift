import SwiftUI
import Charts

struct SavingsChart: View {
    let samples: [Sample]
    var legend = "Balance"
    var bars = false
    var forecast = false
    var shortRange = false
    @State private var selectedDate: Date?
    @EnvironmentObject private var store: SavingsStore
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var selected: Sample? {
        guard let selectedDate else { return samples.last }
        return samples.first { $0.date == selectedDate } ?? samples.last
    }

    private var upper: Double {
        let peak = samples.lazy.map { max($0.value, $0.comparison ?? 0).scalar }.max() ?? 0
        return peak.isFinite && peak > 0 ? peak * 1.14 : 1
    }

    var body: some View {
        if let point = selected, let first = samples.first, let last = samples.last {
            VStack(alignment: .leading, spacing: 10) {
                readout(point)
                plot(point)
                    .frame(height: shortRange ? 156 : 198)
                    .animation(reduced ? nil : .easeInOut(duration: 0.32), value: samples)
                    .accessibilityLabel(forecast ? "Projected balances" : legend)
                    .accessibilityValue(description(point))
                    .accessibilityAdjustableAction { direction in
                        let index = samples.firstIndex(of: point) ?? 0
                        let next = direction == .increment ? index + 1 : index - 1
                        if samples.indices.contains(next) { selectedDate = samples[next].date }
                    }
                HStack {
                    Text(caption(first))
                    Spacer()
                    if first.date != last.date { Text(caption(last)) }
                }.font(.caption2).foregroundColor(.muted)
                if forecast {
                    Text("Projected monthly balances, including any extra payment today.")
                        .font(.caption).foregroundColor(.muted)
                }
            }.onChange(of: samples) { _ in selectedDate = nil }
        }
    }

    private func readout(_ point: Sample) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(caption(point), systemImage: selectedDate == nil ? "calendar" : "scope")
                    .font(.caption.weight(.medium)).foregroundColor(.muted)
                Spacer(minLength: 0)
                if selectedDate != nil {
                    Button { selectedDate = nil } label: {
                        Image(systemName: "arrow.uturn.right").font(.footnote.weight(.semibold))
                            .frame(width: 44, height: 44).contentShape(Rectangle())
                    }.accessibilityLabel("Show latest value")
                } else {
                    Text(store.currency.rawValue).font(.caption.weight(.semibold)).foregroundColor(.muted)
                }
            }.frame(minHeight: 44)
            AdaptiveRow {
                ChartKey(title: legend, value: store.currency.format(point.value), alternate: false)
                if let comparison = point.comparison {
                    ChartKey(title: "Adjusted", value: store.currency.format(comparison), alternate: true)
                }
            }
        }
        .padding(.horizontal, 12).padding(.bottom, 12).padding(.top, 5)
        .background(selectedDate == nil ? Color.well : Color.raised, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(selectedDate == nil ? .clear : Color.highlight.opacity(0.42)))
    }

    private func plot(_ point: Sample) -> some View {
        Chart {
            ForEach(samples) { sample in
                if bars {
                    BarMark(x: .value("Month", sample.date, unit: .month),
                            y: .value(legend, sample.value.scalar), width: .ratio(0.52))
                        .foregroundStyle(point.date == sample.date ? Color.mintTint : Color.mintTint.opacity(0.46))
                        .cornerRadius(4)
                } else {
                    AreaMark(x: .value("Date", sample.date), y: .value(legend, sample.value.scalar))
                        .interpolationMethod(.stepEnd)
                        .foregroundStyle(LinearGradient(colors: [.mintTint.opacity(0.25), .mintTint.opacity(0.02)],
                                                        startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Date", sample.date), y: .value(legend, sample.value.scalar),
                             series: .value("Plan", legend))
                        .interpolationMethod(.stepEnd)
                        .foregroundStyle(Color.mintTint)
                        .lineStyle(StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                    if let comparison = sample.comparison {
                        LineMark(x: .value("Date", sample.date), y: .value("Adjusted", comparison.scalar),
                                 series: .value("Plan", "Adjusted"))
                            .interpolationMethod(.stepEnd)
                            .foregroundStyle(Color.bronze)
                            .lineStyle(StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round, dash: [4, 5]))
                    }
                }
            }
            if !bars {
                RuleMark(x: .value("Selected date", point.date))
                    .foregroundStyle(Color.muted.opacity(0.6)).lineStyle(StrokeStyle(dash: [2, 4]))
                PointMark(x: .value("Date", point.date), y: .value(legend, point.value.scalar))
                    .foregroundStyle(Color.mintTint.opacity(0.18)).symbolSize(210)
                PointMark(x: .value("Date", point.date), y: .value(legend, point.value.scalar))
                    .foregroundStyle(Color.mintTint).symbolSize(65)
                if let comparison = point.comparison {
                    PointMark(x: .value("Date", point.date), y: .value("Adjusted", comparison.scalar))
                        .symbol(.diamond).foregroundStyle(Color.bronze).symbolSize(54)
                }
            }
        }
        .chartYScale(domain: 0...upper)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(dash: [2, 5])).foregroundStyle(Color.muted.opacity(0.24))
                AxisValueLabel(format: FloatingPointFormatStyle<Double>.number.notation(.compactName))
                    .foregroundStyle(Color.muted)
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geo in
                let plot = geo[proxy.plotAreaFrame]
                ChartSelectionSurface { x in
                    guard plot.width > 0 else { return }
                    if x <= plot.minX + 3 { selectedDate = samples.first?.date }
                    else if x >= plot.maxX - 3 { selectedDate = samples.last?.date }
                    else { select(at: x - plot.minX, proxy: proxy) }
                }
                .accessibilityHidden(true)
            }
        }
    }

    private func caption(_ sample: Sample) -> String {
        bars ? sample.date.monthLabel : sample.date.caption
    }

    private func description(_ point: Sample) -> String {
        var label = "\(caption(point)), \(legend) \(store.currency.format(point.value))"
        if let comparison = point.comparison { label += ", adjusted " + store.currency.format(comparison) }
        return label
    }

    private func select(at x: CGFloat, proxy: ChartProxy) {
        guard !samples.isEmpty, let date: Date = proxy.value(atX: x) else { return }
        if bars {
            let month = date.month
            selectedDate = samples.first { $0.date == month }?.date ?? samples.last?.date
        } else {
            // A step chart keeps the previous balance until the next entry.
            var lower = 0
            var upper = samples.count
            while lower < upper {
                let middle = lower + (upper - lower) / 2
                if samples[middle].date <= date { lower = middle + 1 } else { upper = middle }
            }
            selectedDate = samples[max(0, lower - 1)].date
        }
    }
}

private struct ChartSelectionSurface: UIViewRepresentable {
    let select: (CGFloat) -> Void

    func makeUIView(context: Context) -> SelectionView { SelectionView() }

    func updateUIView(_ view: SelectionView, context: Context) {
        view.select = select
    }

    final class SelectionView: UIView {
        var select: ((CGFloat) -> Void)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            let pan = UIPanGestureRecognizer(target: self, action: #selector(handle(_:)))
            addGestureRecognizer(pan)
            addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handle(_:))))
        }

        required init?(coder: NSCoder) { nil }

        override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: self)
            return abs(velocity.x) > abs(velocity.y)
        }

        @objc private func handle(_ gesture: UIGestureRecognizer) {
            select?(gesture.location(in: self).x)
        }
    }
}

private struct ChartKey: View {
    let title: String
    let value: String
    let alternate: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: alternate ? "diamond.fill" : "circle.fill")
                    .font(.system(size: 8)).foregroundColor(alternate ? .bronze : .mintTint).accessibilityHidden(true)
                Text(title).font(.caption).foregroundColor(.muted)
            }
            FinancialText(value).font(.amount)
        }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }
}

struct HistoryPanel: View {
    let goals: [SavingsGoal]
    @EnvironmentObject private var store: SavingsStore
    @EnvironmentObject private var nav: Navigator
    @State private var period = Period.quarter

    var body: some View {
        let report = SavingsReport(goals: goals, period: period, today: store.today)
        if report.hasEntries {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeading("Savings history")
                Segments(items: Period.allCases, selected: $period) { $0.rawValue }
                SavingsChart(samples: report.balances, shortRange: true)
            }.card()
        } else {
            let goal = goals.count == 1 ? goals.first : nil
            let archived = goal?.archived == true
            EmptyPanel(icon: "chart.xyaxis.line", title: "No contributions yet",
                       message: archived ? "Restore this goal to record a deposit." : "Your first entry will start your savings timeline.",
                       actionTitle: archived ? nil : "Record a deposit") {
                nav.modal = .contribution(goal, .deposit, nil)
            }
        }
    }
}
