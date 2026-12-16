import SwiftUI
import UserNotifications

struct ReminderView: View {
    @State var reminder: Reminder
    @EnvironmentObject private var store: SavingsStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @State private var denied = false
    @State private var saving = false
    @State private var error: String?

    var body: some View {
        SheetPage(title: "Savings reminders") {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: "bell.badge").font(.title2).foregroundColor(.highlight)
                    .padding(12).background(Color.raised, in: Circle())
                Toggle("Savings check-in", isOn: $reminder.enabled).font(.headline).tint(.controlTint)
                Text("Reminders stay on this device. They never include balances or goal names.")
                    .font(.subheadline).foregroundColor(.muted)
            }.card()
            if reminder.enabled {
                Segments(items: [false, true], selected: $reminder.weekly) { $0 ? "Weekly" : "Daily" }
                VStack(spacing: 14) {
                    if reminder.weekly {
                        HStack {
                            Text("Every")
                            Spacer()
                            Picker("Weekday", selection: $reminder.weekday) {
                                ForEach(1...7, id: \.self) { day in
                                    Text(Calendar.savings.weekdaySymbols[day - 1]).tag(day)
                                }
                            }.labelsHidden()
                        }
                        Divider()
                    }
                    DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                }.card()
            }
            if denied && reminder.enabled {
                Text("Notifications are turned off for Golden Horizon Savings.").foregroundColor(.loss)
                Button("Open notification settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
            }
            ActionButton(title: saving ? "Saving…" : "Save preferences") { Task { await save() } }
                .disabled(saving || (denied && reminder.enabled))
        }
        .task(id: phase) { await refresh() }
        .interactiveDismissDisabled(saving)
        .disabled(saving)
        .errorAlert($error)
    }

    private var time: Binding<Date> {
        Binding(get: {
            Calendar.savings.date(bySettingHour: reminder.hour, minute: reminder.minute, second: 0, of: Date()) ?? Date()
        }, set: { newTime in
            reminder.hour = Calendar.savings.component(.hour, from: newTime)
            reminder.minute = Calendar.savings.component(.minute, from: newTime)
        })
    }

    private func refresh() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        denied = settings.authorizationStatus == .denied
    }

    @MainActor private func save() async {
        guard !saving else { return }
        saving = true
        defer { saving = false }
        let previous = store.data.reminder
        do {
            try await ReminderService.apply(reminder)
            do {
                try store.update { $0.reminder = reminder }
            } catch {
                do {
                    try await ReminderService.apply(previous)
                } catch {
                    ReminderService.cancel()
                    throw SavingsError("Your preferences couldn’t be saved. Reminders are paused until you save them again.")
                }
                throw error
            }
            dismiss()
        } catch {
            await refresh()
            self.error = (error as? SavingsError)?.message ?? "Couldn’t schedule a reminder. Please try again."
        }
    }
}
