import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: SavingsStore
    @EnvironmentObject private var nav: Navigator
    @Environment(\.scenePhase) private var phase
    @State private var reminderStatus = ""
    @State private var draftName = ""
    @State private var naming = false
    @State private var pendingCurrency: Currency?
    @State private var resetting = false
    @State private var error: String?

    var body: some View {
        Page(spacing: 17) {
            Text("Profile").font(.editorial)
            Button {
                draftName = store.data.name
                naming = true
            } label: {
                HStack(spacing: 16) {
                    ZStack {
                        Circle().fill(Color.night)
                        if let letter = store.data.name.first {
                            Text(String(letter).uppercased()).font(.system(size: 28, design: .serif)).foregroundStyle(Color.metal)
                        } else {
                            HorizonMark().padding(6)
                        }
                    }.frame(width: 58, height: 58).overlay(Circle().strokeBorder(Color.metal)).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(store.data.name.isEmpty ? "Add your name" : store.data.name).font(.heading).lineLimit(2)
                        Text("Display name · optional").font(.caption).foregroundColor(.sage)
                    }
                    Spacer()
                    Image(systemName: "pencil").font(.body).padding(8).background(Color.ivory.opacity(0.12), in: Circle())
                }.foregroundColor(.ivory).padding(20)
                    .background(HeroSurface()).clipShape(RoundedRectangle(cornerRadius: Layout.radius))
            }.buttonStyle(PressStyle())
                .accessibilityLabel(store.data.name.isEmpty ? "Add your display name" : "Edit display name, \(store.data.name)")
                .alert("Display name", isPresented: $naming) {
                    TextField("Name", text: $draftName)
                    Button("Save") { save { $0.name = draftName.trimmed } }
                    Button("Cancel", role: .cancel) {}
                } message: { Text("Leave blank to remove your name.") }
            preferences
            SectionHeading("Your data")
            VStack(spacing: 10) {
                ProfileAction(icon: "square.and.arrow.up", title: "Export and share CSV") {
                    do { nav.modal = .export(try CSVExport.write(store.data)) }
                    catch { self.error = "Unable to create the export. Check your storage and try again." }
                }.disabled(store.data.goals.isEmpty).opacity(store.data.goals.isEmpty ? 0.55 : 1)
                if store.data.goals.isEmpty {
                    Text("Create a goal to enable CSV export.").font(.caption).foregroundColor(.muted)
                }
                Divider()
                DisclosureGroup("Privacy") {
                    Text("Your records are saved in a protected file on this device. The app has no account, analytics service or server. Device backups may include your data. CSV exports contain all goals, entries and notes, including archived items. Share only with people you trust.")
                        .font(.subheadline).foregroundColor(.muted).padding(.top, 8)
                }.padding(.vertical, 7)
            }.card()
            SectionHeading("Golden Horizon")
            VStack(spacing: 10) {
                ProfileAction(icon: "sunrise", title: "Replay introduction") { nav.modal = .replay }
                Divider()
                DisclosureGroup("About") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Golden Horizon Savings tracks the amounts you enter. It doesn’t move money or connect to a bank. Projections are estimates based on your plans.")
                        Text("Version \(version)").font(.caption.bold())
                    }.font(.subheadline).foregroundColor(.muted).padding(.top, 8)
                }.padding(.vertical, 7)
            }.card()
            Button("Reset all data", role: .destructive) { resetting = true }
                .frame(maxWidth: .infinity, minHeight: 44)
                .alert("Erase all savings data?", isPresented: $resetting) {
                    Button("Erase everything", role: .destructive) {
                        do { try store.reset() } catch { self.error = error.localizedDescription }
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("All goals, entries, preferences and reminders will be removed. This can’t be undone. Copies you exported won’t be affected.")
                }
        }
        .task(id: phase == .active && nav.modal == nil) {
            guard phase == .active, nav.modal == nil else { return }
            let status = await ReminderService.status(for: store.data.reminder)
            if !Task.isCancelled { reminderStatus = status }
        }
        .errorAlert($error)
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    private var preferences: some View {
        VStack(alignment: .leading, spacing: 15) {
            SectionHeading("Preferences")
            Eyebrow("Appearance").foregroundColor(.muted)
            Segments(items: Appearance.allCases, selected: Binding(
                get: { store.data.appearance },
                set: { choice in save { $0.appearance = choice } }
            )) { $0.rawValue }
            VStack(spacing: 10) {
                AdaptiveRow {
                    Label("Currency", systemImage: "banknote").foregroundColor(.ink)
                    Spacer()
                    CurrencyPicker(selection: Binding(
                        get: { store.currency },
                        set: { unit in
                            guard unit != store.currency else { return }
                            if store.data.canDisplay(unit) {
                                pendingCurrency = unit
                            } else {
                                error = "Your records contain fractional amounts. Choose a currency with two decimal places."
                            }
                        }
                    ))
                }
                .alert("Change currency?", isPresented: Binding(
                    get: { pendingCurrency != nil }, set: { if !$0 { pendingCurrency = nil } }
                ), presenting: pendingCurrency) { currency in
                    Button("Use \(currency.rawValue)") { save { $0.currency = currency } }
                    Button("Cancel", role: .cancel) {}
                } message: { currency in
                    Text("All amounts will be labeled \(currency.rawValue). The numbers stay the same. No exchange rate will be applied.")
                }
                Divider()
                ProfileAction(icon: "bell", title: "Savings reminders",
                              value: reminderStatus) { nav.modal = .reminders }
            }.card()
        }
    }

    private func save(_ changes: (inout Portfolio) -> Void) {
        do { try store.update(changes) } catch { self.error = error.localizedDescription }
    }
}

private struct ProfileAction: View {
    let icon: String
    let title: String
    var value = ""
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon).foregroundColor(.highlight).frame(width: 26)
                Text(title).multilineTextAlignment(.leading)
                Spacer()
                Text(value).font(.footnote).foregroundColor(.muted)
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.muted)
            }.frame(minHeight: 48).contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(value)
        .accessibilityIdentifier(title)
    }
}
