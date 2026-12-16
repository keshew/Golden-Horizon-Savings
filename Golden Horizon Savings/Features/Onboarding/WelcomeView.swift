import SwiftUI

struct WelcomeView: View {
    @State var currency: Currency
    var replay = false
    @State private var page = 0
    @State private var error: String?
    @EnvironmentObject private var store: SavingsStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced

    private let chapters = [
        ("Imagine Your Future", "Name something worth saving for. Give it a target and a place of its own."),
        ("Make Every Step Count", "Record each deposit and withdrawal. See how a series of small steps adds up."),
        ("Watch Your Savings Grow", "Compare monthly plans and see when you could reach your goal.")
    ]

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: proxy.size.height < 670 ? 13 : 19) {
                    HStack {
                        HorizonMark().frame(width: 38, height: 38)
                        Text("Golden Horizon").font(.headline)
                        Spacer(minLength: 0)
                        if replay { Button("Close") { dismiss() } }
                    }.foregroundColor(.champagne)
                    TabView(selection: $page) {
                        ForEach(chapters.indices, id: \.self) { index in
                            ChapterArt(stage: index, selected: page == index).tag(index)
                        }
                    }.tabViewStyle(.page(indexDisplayMode: .never))
                        .frame(height: min(360, max(150, proxy.size.height * 0.37)))
                    HStack(spacing: 6) {
                        ForEach(chapters.indices, id: \.self) { index in
                            Capsule().fill(index <= page ? Color.champagne : Color.sage.opacity(0.25))
                                .frame(width: 24, height: 3)
                        }
                    }.accessibilityElement().accessibilityLabel("Step \(page + 1) of 3")
                    VStack(spacing: 12) {
                        Text(chapters[page].0).font(.editorial).foregroundColor(.ivory)
                        Text(chapters[page].1).font(.body).foregroundColor(.sage).lineSpacing(3)
                    }
                    .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    .id(page).transition(reduced ? .identity : .opacity.combined(with: .offset(y: 6)))
                    Spacer(minLength: 0)
                    if page == 2 && !replay {
                        AdaptiveRow {
                            Text("Currency").foregroundColor(.ivory)
                            Spacer()
                            CurrencyPicker(selection: $currency)
                        }.padding(.horizontal, 16).padding(.vertical, 9)
                            .background(Color.ivory.opacity(0.08), in: RoundedRectangle(cornerRadius: 15))
                    }
                    HStack {
                        if page > 0 {
                            Button { page = max(0, page - 1) } label: {
                                Image(systemName: "arrow.left").frame(width: 52, height: 52)
                                    .background(Color.ivory.opacity(0.09), in: Circle())
                            }.accessibilityLabel("Previous page")
                        }
                        ActionButton(title: page == 2 ? (replay ? "Finish" : "Get Started") : "Continue",
                                     icon: "arrow.right") { advance() }
                    }
                }.padding(.horizontal, 24).padding(.vertical, 16)
                    .frame(maxWidth: 520, minHeight: proxy.size.height).frame(maxWidth: .infinity)
            }
        }
        .background {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x103B32), .night, Color(hex: 0x041412)],
                               startPoint: .topLeading, endPoint: .bottom)
                RadialGradient(colors: [Color.champagne.opacity(0.13), .clear],
                               center: UnitPoint(x: 0.68, y: 0.29), startRadius: 2, endRadius: 242)
            }.ignoresSafeArea()
        }
        .tint(.champagne).animation(reduced ? nil : .easeInOut(duration: 0.32), value: page)
        .errorAlert($error)
    }

    private func advance() {
        if page < 2 { page += 1; return }
        if replay { dismiss(); return }
        do {
            try store.update { $0.currency = currency; $0.onboarded = true }
        } catch { self.error = error.localizedDescription }
    }
}

struct CurrencyPicker: View {
    @Binding var selection: Currency
    var body: some View {
        Menu {
            Picker("Currency", selection: $selection) {
                ForEach(Currency.allCases, id: \.self) { Text($0.title).tag($0) }
            }
        } label: {
            Label(selection.rawValue, systemImage: "chevron.up.chevron.down")
                .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
        }.accessibilityLabel("Currency, \(selection.rawValue)")
    }
}
