import SwiftUI

struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduced

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.86 : 1)
            .scaleEffect(configuration.isPressed && !reduced ? 0.968 : 1)
            .animation(reduced ? nil : .spring(response: 0.25, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

private struct Entrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) var reduced
    @State private var visible = false
    var index: Int

    func body(content: Content) -> some View {
        content.opacity(visible || reduced ? 1 : 0)
            .offset(y: visible || reduced ? 0 : 10)
            .onAppear {
                withAnimation(reduced ? nil : .easeOut(duration: 0.4).delay(Double(min(index, 3)) * 0.038)) {
                    visible = true
                }
            }
    }
}

extension View {
    func entrance(_ index: Int) -> some View { modifier(Entrance(index: index)) }
}

private struct CountingText: View, Animatable {
    var value: Double
    let final: Decimal
    let currency: Currency

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        FinancialText(currency.format(value == final.scalar ? final : Decimal(value)))
    }
}

struct BalanceText: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var ready = false
    let amount: Decimal
    let currency: Currency

    var body: some View {
        CountingText(value: ready || reduced ? amount.scalar : 0, final: amount, currency: currency)
            .animation(reduced ? nil : .easeOut(duration: 0.65), value: ready)
            .animation(reduced ? nil : .easeOut(duration: 0.45), value: amount)
            .onAppear { ready = true }
            .accessibilityLabel(currency.format(amount))
    }
}
