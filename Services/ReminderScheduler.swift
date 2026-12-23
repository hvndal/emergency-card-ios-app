@preconcurrency import UserNotifications
import EmergencyCore

/// The six-month "still right?" nudge, scheduled on the device. Permission is asked only when the user
/// turns the reminder on.
@MainActor
enum ReminderScheduler {
    static let enabledKey = "reminders.enabled"

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func schedule(profileID: UUID, anchor: Date) async {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Is your emergency card still right?")
        content.body = String(localized: "It has been six months. Check your allergies, medicines and contact.")
        content.sound = .default
        let due = max(FreshnessPolicy.dueDate(after: anchor), Date(timeIntervalSinceNow: 60))
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: due)
        let request = UNNotificationRequest(identifier: identifier(profileID), content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
        try? await UNUserNotificationCenter.current().add(request)
    }

    static func cancel(profileIDs: [UUID]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: profileIDs.map(identifier))
    }

    private static func identifier(_ id: UUID) -> String { "freshness-\(id.uuidString)" }
}
