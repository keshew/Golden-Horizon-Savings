import Combine
import SwiftUI

struct ActionButton: View {
    let title: String
    var icon: String? = nil
    var secondary = false
    let action: () -> Void
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.control, style: .continuous)
        Button(action: action) {
            HStack(spacing: 9) {
                if let icon { Image(systemName: icon).font(.body.weight(.medium)).accessibilityHidden(true) }
                Text(title).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }
            .font(.headline)
            .foregroundColor(secondary ? .ink : .night)
            .padding(.horizontal, 10).padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background {
                if secondary { shape.fill(Color.panel) } else { shape.fill(Color.metal) }
            }
            .overlay(shape.strokeBorder(secondary ? Color.border : .ivory.opacity(0.52), lineWidth: 1))
            .shadow(color: Color.night.opacity(secondary ? 0.04 : 0.13), radius: 6, y: 4)
            .contentShape(shape)
        }
        .buttonStyle(PressStyle())
        .opacity(enabled ? 1 : 0.46)
    }
}

struct RoundButton: View {
    let icon: String
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 19, weight: .medium)).frame(width: 46, height: 46)
                .foregroundColor(.highlight).background(Color.panel, in: Circle())
                .overlay(Circle().strokeBorder(Color.border))
        }.accessibilityLabel(title).buttonStyle(PressStyle())
    }
}

struct Segments<Item: Hashable>: View {
    let items: [Item]
    @Binding var selected: Item
    let label: (Item) -> String
    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 3) { options }
            VStack(spacing: 3) { options }
        }.padding(4).background(Color.well, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(Color.border, lineWidth: 0.7))
    }

    @ViewBuilder private var options: some View {
        ForEach(items, id: \.self) { item in
            Button {
                guard selected != item else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                selected = item
            } label: {
                Text(label(item)).font(.footnote.weight(.semibold))
                    .foregroundColor(selected == item ? .ink : .muted)
                    .padding(.horizontal, 6).padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: 44)
                    .background {
                        if selected == item {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(Color.raised)
                                .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Color.highlight.opacity(0.32)))
                                .shadow(color: Color.night.opacity(0.09), radius: 4, y: 2)
                                .matchedGeometryEffect(id: "selection", in: namespace)
                        }
                    }.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected == item ? .isSelected : [])
        }.animation(reduced ? nil : .spring(response: 0.34, dampingFraction: 0.86), value: selected)
    }
}

struct FieldGroup<Content: View>: View {
    let label: String
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.subheadline.weight(.medium)).foregroundColor(.muted)
            content()
        }
    }
}

struct MoneyField: View {
    let title: String
    @Binding var value: String
    var prominent = false
    var wholeDigits = 15
    @EnvironmentObject private var store: SavingsStore
    @FocusState private var focused: Bool
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let amount = store.currency.parse(value, wholeDigits: wholeDigits)
        let invalid = !value.trimmed.isEmpty && amount == nil
        let placeholder = Decimal.zero.formatted(.number.precision(.fractionLength(store.currency.digits)))
        FieldGroup(label: title) {
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Text(store.currency.rawValue).font(.caption.bold()).tracking(0.7).foregroundColor(.highlight)
                    .padding(.horizontal, 9).padding(.vertical, 6)
                    .background(Color.raised, in: RoundedRectangle(cornerRadius: 8))
                    .fixedSize()
                TextField(placeholder, text: $value)
                    .keyboardType(store.currency.digits == 0 ? .numberPad : .decimalPad).focused($focused)
                    .accessibilityIdentifier("amount." + title)
                    .font(prominent ? .figure : .amount).monospacedDigit()
                    .multilineTextAlignment(.trailing).accessibilityLabel("\(title), \(store.currency.rawValue)")
            }
            .padding(.vertical, prominent ? 6 : 0)
            .insetField(active: focused, invalid: invalid)
            .contentShape(Rectangle()).onTapGesture { focused = true }
            if invalid {
                Text(store.currency.digits == 0 ? "Use up to \(wholeDigits) whole digits." : "Use up to \(wholeDigits) whole digits and two decimals, without grouping separators.")
                    .font(.caption).foregroundColor(.loss)
            } else if let amount, value.count >= 8 {
                FinancialText(store.currency.format(amount)).font(.figureSmall).foregroundColor(.muted)
            }
        }
    }
}

struct SheetPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss
    @State private var keyboardVisible = false

    var body: some View {
        NavigationStack {
            Page(spacing: 18, content: content)
                .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").font(.footnote.bold()).foregroundColor(.ink)
                                .frame(width: 44, height: 44).background(Color.raised, in: Circle())
                        }.accessibilityLabel("Close")
                    }
                    if keyboardVisible {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                                                to: nil, from: nil, for: nil)
                            }
                        }
                    }
                }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardVisible = false
        }
        .presentationDragIndicator(.visible)
    }
}
