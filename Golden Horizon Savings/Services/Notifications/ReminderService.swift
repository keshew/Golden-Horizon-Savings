import UserNotifications
import Foundation

enum ReminderService {
    private static let key = "savings-check-in"

    static func cancel() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [key])
        center.removeDeliveredNotifications(withIdentifiers: [key])
    }

    static func trigger(for reminder: Reminder) -> UNCalendarNotificationTrigger {
        var components = DateComponents()
        components.hour = reminder.hour
        components.minute = reminder.minute
        components.weekday = reminder.weekly ? reminder.weekday : nil
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
    }

    static func status(for reminder: Reminder) async -> String {
        guard reminder.enabled else { return "Off" }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .denied { return "Blocked" }
        let requests = await center.pendingNotificationRequests()
        guard let request = requests.first(where: { $0.identifier == key }),
              let scheduled = request.trigger as? UNCalendarNotificationTrigger,
              scheduled.repeats, scheduled.dateComponents.hour == reminder.hour,
              scheduled.dateComponents.minute == reminder.minute,
              scheduled.dateComponents.weekday == (reminder.weekly ? reminder.weekday : nil) else {
            return "Not scheduled"
        }
        return reminder.weekly ? "Weekly" : "Daily"
    }

    static func apply(_ reminder: Reminder) async throws {
        guard reminder.enabled else { cancel(); return }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                throw SavingsError("Allow notifications in Settings to use reminders.")
            }
        } else if settings.authorizationStatus == .denied {
            throw SavingsError("Allow notifications in Settings to use reminders.")
        }
        let content = UNMutableNotificationContent()
        content.title = "Savings check-in"
        content.body = "Take a moment to review your goals and record any savings."
        content.sound = .default
        try await center.add(UNNotificationRequest(identifier: key, content: content, trigger: trigger(for: reminder)))
    }
}
