import SwiftUI

extension Font {
    static let editorial = Font.system(.largeTitle, design: .serif).weight(.medium)
    static let heading = Font.system(.title2, design: .serif).weight(.medium)
    static let amount = Font.system(.title3, design: .rounded).weight(.semibold).monospacedDigit()
    static let eyebrow = Font.caption.weight(.semibold)
    static let figure = Font.system(.title, design: .rounded).weight(.semibold).monospacedDigit()
    static let figureSmall = Font.system(.subheadline, design: .rounded).weight(.semibold).monospacedDigit()
}

struct Eyebrow: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(.eyebrow).tracking(0.35)
    }
}

extension View {
    func fitting() -> some View {
        lineLimit(1).minimumScaleFactor(0.52).allowsTightening(true)
    }
}

struct FinancialText: View {
    private let value: String
    init(_ value: String) { self.value = value }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text(value).fixedSize()
            Text(value).font(.amount).fixedSize()
            Text(value).font(.figureSmall).fixedSize()
            Text(value).font(.figureSmall).fixedSize(horizontal: false, vertical: true)
        }.monospacedDigit().allowsTightening(true)
            .accessibilityElement(children: .ignore).accessibilityLabel(value)
    }
}

struct AdaptiveRow<Content: View>: View {
    var spacing: CGFloat = 14
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        ViewThatFits(in: .horizontal) {
            if !type.isAccessibilitySize {
                HStack(alignment: .center, spacing: spacing, content: content)
            }
            VStack(alignment: .leading, spacing: 10, content: content)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
