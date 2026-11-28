import Foundation
import SwiftData

/// The scheduling engine: turns reminders into dated occurrences, moves their states,
/// and makes the system's alarms + notifications match. Every entry point (launch, foreground,
/// notification action, alarm button, clock/time-zone change) ends in `sync()`, which is idempotent.
@MainActor
final class Engine {
    static let shared = Engine()

    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    /// Settings test alarms are not occurrences; keep sync() from cancelling them.
    var testAlarmIDs: Set<UUID> = []

    private init() {
        do {
            // Default SwiftData store lives in the app's own container (Application Support).
            // It survives Sideloadly refreshes and updates as long as the bundle ID stays the same.
            container = try ModelContainer(for: Reminder.self, Occurrence.self)
        } catch {
            // Never silently recreate an empty store: that would wipe history.
            fatalError("Could not open the Done. database: \(error)")
        }
    }

    // MARK: Sync

    func refresh() { Task { await sync() } }

    func sync(now: Date = Date()) async {
        generateOccurrences(now: now)
        updateStates(now: now)
        try? context.save()
        let open = openOccurrences(now: now)
        await NotificationService.reconcile(open, now: now)
        await AlarmService.reconcile(open, now: now, keep: testAlarmIDs)
    }

    /// Rolling 2-day horizon (today + tomorrow); each launch/foreground extends it.
    private func generateOccurrences(now: Date) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let reminders = (try? context.fetch(FetchDescriptor<Reminder>())) ?? []
        let existing = Set(((try? context.fetch(FetchDescriptor<Occurrence>(predicate: #Predicate { $0.scheduledAt >= today }))) ?? []).map(\.key))
        for r in reminders where !r.isPaused {
            for offset in 0...1 {
                guard let day = cal.date(byAdding: .day, value: offset, to: today), r.occurs(on: day) else { continue }
                for minute in r.minutesOfDay {
                    // bySettingHour handles DST: a missing 2:30 moves to the next valid time.
                    guard let at = cal.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day),
                          at >= r.createdAt.addingTimeInterval(-60) else { continue }
                    let d = cal.dateComponents([.year, .month, .day], from: day)
                    let key = "\(r.id.uuidString)|\(d.year!)-\(d.month!)-\(d.day!)|\(minute)"
                    if existing.contains(key) { continue }
                    context.insert(Occurrence(key: key, reminder: r, scheduledAt: at))
                }
            }
        }
    }

    private func updateStates(now: Date) {
        let today = Calendar.current.startOfDay(for: now)
        for o in fetchOpen() {
            if o.scheduledAt < today {
                o.state = .missed               // never carried into the next day
            } else if o.state == .upcoming && o.scheduledAt <= now {
                o.state = .awaiting
            }
        }
    }

    private func fetchOpen() -> [Occurrence] {
        let open = [OccurrenceState.upcoming.rawValue, OccurrenceState.awaiting.rawValue, OccurrenceState.snoozed.rawValue]
        return (try? context.fetch(FetchDescriptor<Occurrence>(predicate: #Predicate { open.contains($0.stateRaw) }))) ?? []
    }

    private func openOccurrences(now: Date) -> [Occurrence] {
        let today = Calendar.current.startOfDay(for: now)
        return fetchOpen().filter { $0.scheduledAt >= today }
    }

    private func occurrence(_ id: String?) -> Occurrence? {
        guard let id, let uuid = UUID(uuidString: id) else { return nil }
        return try? context.fetch(FetchDescriptor<Occurrence>(predicate: #Predicate { $0.id == uuid })).first
    }

    // MARK: Actions

    /// Notification buttons and the alarm's "Done" button land here (app may be launched in the background).
    func handle(action: String, occurrenceID: String?) async {
        guard let o = occurrence(occurrenceID), o.state.isOpen else { return }
        switch action {
        case NotificationService.done:
            o.state = .completed
            o.completedAt = Date()
            o.snoozedUntil = nil
        case NotificationService.skip:
            o.state = .skipped
            o.snoozedUntil = nil
        case NotificationService.later:
            snooze(o, minutes: Defaults.snoozeMinutes)
        case NotificationService.notYet:
            snooze(o, minutes: o.followUpMinutes > 0 ? o.followUpMinutes : Defaults.followUpMinutes)
        default:
            return   // tapping the notification body just opens the app
        }
        try? context.save()
        await NotificationService.removeDelivered(for: o)
        await sync()
    }

    private func snooze(_ o: Occurrence, minutes: Int) {
        o.state = .snoozed
        o.snoozedUntil = Date().addingTimeInterval(TimeInterval(minutes * 60))
    }

    /// Alarm "Stop": heard it, not done. Follow-ups are already scheduled, nothing else to do.
    func acknowledge(_ occurrenceID: String) async {
        guard let o = occurrence(occurrenceID) else { return }
        o.acknowledgedAt = Date()
        if o.state == .upcoming { o.state = .awaiting }
        try? context.save()
    }

    /// One tap on the dashboard. Returns what is needed to undo it.
    func complete(_ o: Occurrence) async -> UndoInfo {
        let undo = UndoInfo(occurrence: o, state: o.state, snoozedUntil: o.snoozedUntil)
        await handle(action: NotificationService.done, occurrenceID: o.id.uuidString)
        return undo
    }

    /// Undo puts the occurrence back exactly as it was; sync() re-creates its alarm/follow-ups
    /// under the same deterministic ids, so nothing is duplicated.
    func undo(_ info: UndoInfo) async {
        info.occurrence.state = info.state
        info.occurrence.completedAt = nil
        info.occurrence.snoozedUntil = info.snoozedUntil
        try? context.save()
        await sync()
    }

    struct UndoInfo {
        let occurrence: Occurrence
        let state: OccurrenceState
        let snoozedUntil: Date?
    }

    // MARK: Creating

    func addReminder(name: String, quantity: Double, unit: String, symbol: String, time: Date,
                     repeats: Bool, usesAlarm: Bool, followUpMinutes: Int, maxFollowUps: Int = Defaults.maxFollowUps) async {
        let cal = Calendar.current
        let now = Date()
        let parts = cal.dateComponents([.hour, .minute], from: time)
        let minute = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
        var startDay = cal.startOfDay(for: now)
        // A one-time reminder whose time already passed today means tomorrow.
        if !repeats, let todayAt = cal.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: now), todayAt <= now {
            startDay = cal.date(byAdding: .day, value: 1, to: startDay)!
        }
        let r = Reminder(name: name, quantity: quantity, unit: unit, symbol: symbol, minutesOfDay: [minute],
                         repeatRule: repeats ? .daily : .never, startDay: startDay, usesAlarm: usesAlarm,
                         followUpMinutes: followUpMinutes, maxFollowUps: maxFollowUps)
        r.createdAt = now
        context.insert(r)
        try? context.save()
        await sync()
    }

    // MARK: Permissions

    func requestPermissions() async {
        _ = await NotificationService.requestAuthorization()
        if AlarmService.state == .notDetermined { _ = await AlarmService.requestAuthorization() }
        await sync()
    }
}
