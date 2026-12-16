import SwiftUI

struct CelebrationView: View {
    let goal: SavingsGoal
    @EnvironmentObject private var store: SavingsStore
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var shown = false

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 18) {
                    ZStack {
                        Circle().fill(RadialGradient(colors: [.champagne.opacity(0.55), .clear],
                                                      center: .center, startRadius: 28, endRadius: 85))
                            .scaleEffect(shown || reduced ? 1 : 0.65)
                        Circle().trim(from: 0, to: shown || reduced ? 1 : 0)
                            .stroke(Color.metal, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .padding(16).rotationEffect(.degrees(-90))
                        Medallion(icon: goal.icon, earned: true, size: 114)
                            .scaleEffect(shown || reduced ? 1 : 0.7)
                    }.frame(width: 168, height: 168)
                    Label("Goal completed", systemImage: "checkmark.seal.fill")
                        .foregroundColor(.champagne).font(.headline)
                    Text(goal.title).font(.editorial).multilineTextAlignment(.center)
                    BalanceText(amount: goal.saved, currency: store.currency).font(.figure)
                    Divider().overlay(Color.sage.opacity(0.28))
                    AdaptiveRow {
                        Metric(label: "Target", value: store.currency.format(goal.target), light: true)
                        Metric(label: "Deposits", value: String(goal.entries.filter { $0.kind == .deposit }.count), light: true)
                    }
                    ActionButton(title: "Continue") { store.celebration = nil }
                }
                .foregroundColor(.ivory).padding(22)
                .background(HeroSurface(hue: goal.hue)).clipShape(RoundedRectangle(cornerRadius: Layout.hero))
                .overlay(RoundedRectangle(cornerRadius: Layout.hero).strokeBorder(Color.champagne.opacity(0.45)))
                .frame(maxWidth: 420).padding(20)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
        }
        .background(Color.black.opacity(0.72).ignoresSafeArea())
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { store.celebration = nil }
        .onAppear { withAnimation(reduced ? nil : .easeOut(duration: 0.85)) { shown = true } }
    }
}
