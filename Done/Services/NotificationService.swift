import Foundation
import UserNotifications

/// Check-in notifications with the 4 actions. Free Apple ID signing cannot use the
/// Time Sensitive entitlement, so these are normal (.active) notifications.
@MainActor
enum NotificationService {
    static let category = "CHECKIN"
    static let done = "DONE", later = "LATER", notYet = "NOTYET", skip = "SKIP"
    static let prefix = "occ."
    static let maxPending = 60   // iOS keeps only the nearest 64 pending; leave headroom

    static var center: UNUserNotificationCenter { .current() }

    static func registerCategories() {
        let actions = [
            UNNotificationAction(identifier: done, title: "Yes, completed", options: [],
                                 icon: UNNotificationActionIcon(systemImageName: "checkmark.circle")),
            UNNotificationAction(identifier: later, title: "Remind me in \(Defaults.snoozeMinutes) min", options: [],
                                 icon: UNNotificationActionIcon(systemImageName: "clock")),
            UNNotificationAction(identifier: notYet, title: "Not yet", options: [],
                                 icon: UNNotificationActionIcon(systemImageName: "arrow.uturn.forward")),
            UNNotificationAction(identifier: skip, title: "Skip today", options: [.destructive],
                                 icon: UNNotificationActionIcon(systemImageName: "forward.end")),
        ]
        center.setNotificationCategories([
            UNNotificationCategory(identifier: category, actions: actions, intentIdentifiers: [], options: [])
        ])
    }

    static func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func status() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// Makes the pending check-ins exactly match the open occurrences (nearest first).
    /// Identifiers are deterministic (occurrence + fire time), so re-running never duplicates.
    static func reconcile(_ occurrences: [Occurrence], now: Date) async {
        var wanted: [(date: Date, request: UNNotificationRequest)] = []
        for o in occurrences where o.state.isOpen {
            for date in FollowUpPlanner.fireDates(for: o, now: now) {
                wanted.append((date, request(for: o, at: date)))
            }
        }
        wanted.sort { $0.date < $1.date }
        let keep = wanted.prefix(maxPending)
        let keepIDs = Set(keep.map { $0.request.identifier })
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending.filter { !keepIDs.contains($0) })
        let pendingIDs = Set(pending)
        for item in keep where !pendingIDs.contains(item.request.identifier) {
            try? await center.add(item.request)
        }
    }

    static func removeDelivered(for o: Occurrence) async {
        let mine = prefix + o.id.uuidString
        let ids = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix(mine) }
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    static func request(for o: Occurrence, at date: Date) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = o.title
        content.subtitle = "Quick check-in"
        let time = o.scheduledAt.formatted(date: .omitted, time: .shortened)
        content.body = "\(question(for: o)) Scheduled at \(time)."
        content.sound = .default
        content.categoryIdentifier = category
        content.threadIdentifier = o.id.uuidString
        content.interruptionLevel = .active
        content.userInfo = ["occ": o.id.uuidString]
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return UNNotificationRequest(identifier: "\(prefix)\(o.id.uuidString).\(Int(date.timeIntervalSince1970))",
                                     content: content,
                                     trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
    }

    /// "Did you take your 2 capsules?" / "Did you drink your 8 glasses?" / "Did you do it?"
    static func question(for o: Occurrence) -> String {
        guard !o.detail.isEmpty else { return "Did you do it?" }
        let unit = o.detail.lowercased()
        let drinks = ["glass", "ml"].contains(where: { unit.contains($0) })
        let takes = ["capsule", "tablet", "pill", "scoop"].contains(where: { unit.contains($0) })
        let verb = drinks ? "drink" : takes ? "take" : "do"
        return "Did you \(verb) your \(o.detail)?"
    }

    /// Settings test: a check-in with the 4 actions in a few seconds, not tied to any reminder.
    static func sendTestCheckIn(in seconds: TimeInterval) async {
        let content = UNMutableNotificationContent()
        content.title = "Test check-in"
        content.subtitle = "Quick check-in"
        content.body = "Press and hold to see the 4 buttons. This test changes nothing."
        content.sound = .default
        content.categoryIdentifier = category
        content.userInfo = ["occ": "test"]
        try? await center.add(UNNotificationRequest(identifier: "test.\(UUID().uuidString)", content: content,
                                                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)))
    }
}
