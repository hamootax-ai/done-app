import Foundation

/// Pure function: when should check-in notifications fire for one occurrence?
/// Everything is pre-scheduled, because iOS does not promise to wake the app after an alarm.
enum FollowUpPlanner {
    static func fireDates(scheduledAt: Date, snoozedUntil: Date?, usesAlarm: Bool,
                          intervalMinutes: Int, maxFollowUps: Int, now: Date,
                          calendar: Calendar = .current) -> [Date] {
        let base = snoozedUntil ?? scheduledAt
        var dates: [Date] = []
        // A snooze always pings at its end; a notification-type reminder pings at its own time.
        if snoozedUntil != nil || !usesAlarm { dates.append(base) }
        if intervalMinutes > 0 {
            for k in 0..<max(0, maxFollowUps) {
                dates.append(base.addingTimeInterval(TimeInterval((k + 1) * intervalMinutes * 60)))
            }
        }
        // Never nag past midnight of the scheduled day: missed doses are not carried over.
        let cutoff = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: scheduledAt))!
        return dates.filter { $0 > now && $0 < cutoff }
    }

    @MainActor
    static func fireDates(for o: Occurrence, now: Date) -> [Date] {
        fireDates(scheduledAt: o.scheduledAt, snoozedUntil: o.snoozedUntil, usesAlarm: o.usesAlarm,
                  intervalMinutes: o.followUpMinutes, maxFollowUps: o.maxFollowUps, now: now)
    }
}
