import Foundation
import UserNotifications

/// Schedules the planned alerts with UserNotifications. The plan is recomputed from scratch whenever the data changes,
/// so removing a trip or a counter also removes its warnings.
@MainActor
final class AlertScheduler {
    enum Permission { case unknown, granted, denied }

    static let shared = AlertScheduler()
    private let center = UNUserNotificationCenter.current()

    func permission() async -> Permission {
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral: .granted
        case .denied: .denied
        default: .unknown
        }
    }

    /// Asked in context, when the user flips a switch, never at launch.
    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// Replaces every pending Boundays alert with `alerts`. Does nothing if notifications aren't allowed.
    func apply(_ alerts: [PlannedAlert], calendar: Calendar = .current) async {
        guard await permission() == .granted else { return }
        center.removeAllPendingNotificationRequests()
        for alert in alerts {
            let content = UNMutableNotificationContent()
            content.title = alert.title
            content.body = alert.body
            content.sound = .default
            var parts = DateComponents()
            parts.year = alert.day.year; parts.month = alert.day.month; parts.day = alert.day.day
            parts.hour = alert.hour; parts.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: alert.id, content: content, trigger: trigger))
        }
    }

    func clear() { center.removeAllPendingNotificationRequests() }

    func pendingIDs() async -> [String] { await center.pendingNotificationRequests().map(\.identifier) }
}
