import SwiftUI

struct Page<Content: View>: View {
    var spacing: CGFloat = 24
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing, content: content)
                .frame(maxWidth: 620, alignment: .leading)
                .padding(.horizontal, Layout.gutter)
                .padding(.top, 14).padding(.bottom, 25)
                .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundColor(.ink)
        .background {
            ZStack(alignment: .topTrailing) {
                Color.canvas
                RadialGradient(colors: [Color.mintTint.opacity(0.10), .clear], center: .topTrailing,
                               startRadius: 0, endRadius: 390)
                Contours(color: .highlight, bend: 0.13)
                    .frame(height: 220).opacity(0.27)
                    .mask(LinearGradient(colors: [.white, .clear], startPoint: .topTrailing, endPoint: .center))
            }.ignoresSafeArea()
        }
        .toolbarBackground(Color.canvas, for: .navigationBar)
    }
}

extension View {
    func card(padding: CGFloat = Layout.gap) -> some View {
        let shape = RoundedRectangle(cornerRadius: Layout.radius, style: .continuous)
        return self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.panel, in: shape)
            .overlay(shape.strokeBorder(Color.border, lineWidth: 0.7))
            .shadow(color: Color.night.opacity(0.055), radius: 11, y: 5)
    }

    func insetField(active: Bool = false, invalid: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: Layout.control, style: .continuous)
        return padding(.horizontal, 14).padding(.vertical, 12)
            .background(Color.panel, in: shape)
            .overlay(shape.strokeBorder(invalid ? Color.loss : (active ? .highlight : .border),
                                        lineWidth: active || invalid ? 1.5 : 1))
    }

    func errorAlert(_ message: Binding<String?>) -> some View {
        alert("Unable to continue", isPresented: Binding(
            get: { message.wrappedValue != nil },
            set: { if !$0 { message.wrappedValue = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: { Text(message.wrappedValue ?? "") }
    }
}

struct SectionHeading: View {
    let title: String
    var link = ""
    var action: (() -> Void)?

    init(_ title: String, link: String = "", action: (() -> Void)? = nil) {
        self.title = title
        self.link = link
        self.action = action
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { heading; Spacer(minLength: 4); button }
            VStack(alignment: .leading, spacing: 2) { heading; button }
        }
    }

    private var heading: some View {
        Text(title).font(.heading).accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var button: some View {
        if let action {
            Button(action: action) {
                HStack(spacing: 5) {
                    Text(link)
                    Image(systemName: "chevron.right").font(.caption2.weight(.bold))
                }.font(.footnote.weight(.semibold)).foregroundColor(.highlight)
                    .frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(PressStyle())
        }
    }
}

struct Metric: View {
    let label: String
    let value: String
    var light = false
    var icon: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                if let icon { Image(systemName: icon).accessibilityHidden(true) }
                Text(label)
            }.font(.caption.weight(.medium)).foregroundColor(light ? .sage : .muted)
            FinancialText(value).font(light ? .amount : .figureSmall).foregroundColor(light ? .ivory : .ink)
        }.frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(label).foregroundColor(.muted)
                Spacer(minLength: 0)
                Text(value).font(.figureSmall)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(label).foregroundColor(.muted)
                FinancialText(value).font(.figureSmall)
            }
        }.font(.subheadline).padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
    }
}

struct EmptyPanel: View {
    let icon: String
    let title: String
    let message: String
    var illustration: Image? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Contours(color: .mintTint).frame(height: 68).opacity(0.75)
                    .mask(RadialGradient(colors: [.white, .clear], center: .center, startRadius: 54, endRadius: 130))
                if let illustration {
                    illustration.resizable().scaledToFit()
                        .frame(maxWidth: 216, maxHeight: 144)
                        .shadow(color: .night.opacity(0.16), radius: 8, y: 6)
                } else {
                    Circle().strokeBorder(Color.bronze.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [1, 4]))
                        .frame(width: 92, height: 92)
                    Circle().fill(Color.night).frame(width: 72, height: 72)
                        .overlay(Circle().strokeBorder(Color.metal, lineWidth: 1))
                    Image(systemName: icon).font(.system(size: 26, weight: .light)).foregroundStyle(Color.metal)
                    Image(systemName: "sparkle").font(.caption).foregroundColor(.bronze).offset(x: 32, y: -32)
                }
            }.accessibilityHidden(true)
            Text(title).font(.heading)
            Text(message).font(.subheadline).foregroundColor(.muted).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 350)
            if let actionTitle, let action {
                Button(action: action) {
                    Label(actionTitle, systemImage: "arrow.right.circle.fill")
                        .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
                }.foregroundColor(.highlight).buttonStyle(PressStyle())
            }
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 12)
    }
}
