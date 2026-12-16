import SwiftUI

struct SavingsHero: View {
    let goals: [SavingsGoal]
    @EnvironmentObject private var store: SavingsStore
    @ScaledMetric(relativeTo: .largeTitle) private var valueSize: CGFloat = 43
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.hero, style: .continuous)
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text("Total savings").font(.subheadline.weight(.medium)).foregroundColor(.sage)
                    Spacer(minLength: 0)
                    Text(store.currency.rawValue).font(.caption.bold()).tracking(1.3).foregroundColor(.champagne)
                }
                BalanceText(amount: goals.total, currency: store.currency)
                    .accessibilityIdentifier("balance.total")
                    .font(.system(size: valueSize, weight: .semibold, design: .rounded))
                    .foregroundColor(.ivory)
            }
            if goals.isEmpty {
                HStack {
                    HorizonMark().frame(width: 42, height: 42)
                    Text("Your first goal will set the target.").font(.subheadline).foregroundColor(.sage)
                }.padding(.top, 16)
            } else {
                ViewThatFits(in: .horizontal) {
                    if !type.isAccessibilitySize {
                        HStack(spacing: 10) {
                            targets
                            SavingsRing(progress: goals.progress, size: 124)
                        }
                    }
                    VStack(alignment: .leading, spacing: 18) {
                        SavingsRing(progress: goals.progress, size: 142).frame(maxWidth: .infinity)
                        targets
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 11) {
                    Rectangle().fill(Color.ivory.opacity(0.2)).frame(height: 0.8)
                    let completed = goals.filter(\.complete).count
                    Label("\(completed) of \(goals.count) goals reached",
                          systemImage: completed > 0 ? "checkmark.seal.fill" : "flag")
                        .foregroundColor(completed > 0 ? .champagne : .sage)
                        .font(.footnote.weight(.medium))
                    if goals.contains(where: { $0.saved > $0.target }) {
                        Text("Progress stops at each target. Extra savings stay with that goal.")
                            .font(.caption).foregroundColor(.sage)
                    }
                }
            }
        }
        .padding(22)
        .background(HorizonLandscape())
        .clipShape(shape)
        .overlay(shape.strokeBorder(LinearGradient(colors: [.champagne.opacity(0.52), .ivory.opacity(0.07),
                                                            .champagne.opacity(0.25)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)))
        .shadow(color: Color.night.opacity(0.22), radius: 14, y: 8)
    }

    private var targets: some View {
        VStack(alignment: .leading, spacing: 15) {
            Metric(label: "Total target", value: store.currency.format(goals.target), light: true)
            Metric(label: "Remaining", value: store.currency.format(goals.gap), light: true)
        }
    }
}

struct HorizonLandscape: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x082822), Color(hex: 0x11634D), Color(hex: 0x183D32)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Color.champagne.opacity(0.38), .clear],
                           center: UnitPoint(x: 0.81, y: 0.54), startRadius: 2, endRadius: 186)
            Canvas { context, size in
                let w = size.width
                let h = size.height
                let center = CGPoint(x: w * 0.81, y: h * 0.55)
                for i in 1...8 {
                    let r = w * (0.18 + CGFloat(i * i) * 0.006)
                    let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                    context.stroke(circle, with: .color(.champagne.opacity(0.19)), lineWidth: 0.6)
                }
                for layer in 0..<4 {
                    let offset = CGFloat(layer) * h * 0.086
                    var ridge = Path()
                    ridge.move(to: CGPoint(x: 0, y: h * 0.55 + offset))
                    ridge.addCurve(to: CGPoint(x: w, y: h * 0.34 + 1.4 * offset),
                                   control1: CGPoint(x: w * 0.37, y: h * 0.34 + offset),
                                   control2: CGPoint(x: w * 0.55, y: h * 0.94 + offset))
                    context.stroke(ridge, with: .color(.champagne.opacity(layer == 1 ? 0.58 : 0.24)), lineWidth: 0.9)
                    ridge.addLine(to: CGPoint(x: w, y: h))
                    ridge.addLine(to: CGPoint(x: 0, y: h))
                    ridge.closeSubpath()
                    context.fill(ridge, with: .color(.night.opacity(0.44)))
                }
            }
            LinearGradient(colors: [Color.night.opacity(0.95), Color.night.opacity(0.6), .clear],
                           startPoint: .leading, endPoint: .trailing)
        }.accessibilityHidden(true).allowsHitTesting(false)
    }
}
