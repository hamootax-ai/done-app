import Foundation
import SwiftData

/// Lifecycle of one scheduled dose/task. Acknowledging an alarm never means completed.
enum OccurrenceState: String, Codable {
    case upcoming, awaiting, snoozed, completed, skipped, missed

    var isOpen: Bool { self == .upcoming || self == .awaiting || self == .snoozed }
}

enum RepeatRule: String, Codable {
    case never, daily   // phase 2 adds weekdays, every X days, weekly, monthly
}

enum Defaults {
    static let followUpMinutes = 30
    static let maxFollowUps = 6
    static let snoozeMinutes = 10
}

/// The definition: what, when, how it alerts. Every property has a default so future
/// additive schema changes migrate automatically and never wipe the store.
@Model
final class Reminder {
    var id: UUID = UUID()
    var name: String = ""
    var quantity: Double = 0          // 0 = no amount
    var unit: String = ""
    var symbol: String = "pills"
    var minutesOfDay: [Int] = []      // several times a day = several independent occurrences
    var repeatRaw: String = RepeatRule.daily.rawValue
    var startDay: Date = Date()
    var usesAlarm: Bool = true
    var followUpMinutes: Int = Defaults.followUpMinutes   // 0 = no follow-ups
    var maxFollowUps: Int = Defaults.maxFollowUps
    var isPaused: Bool = false
    var createdAt: Date = Date()

    init(name: String, quantity: Double, unit: String, symbol: String, minutesOfDay: [Int],
         repeatRule: RepeatRule, startDay: Date, usesAlarm: Bool, followUpMinutes: Int, maxFollowUps: Int) {
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.symbol = symbol
        self.minutesOfDay = minutesOfDay
        self.repeatRaw = repeatRule.rawValue
        self.startDay = startDay
        self.usesAlarm = usesAlarm
        self.followUpMinutes = followUpMinutes
        self.maxFollowUps = maxFollowUps
    }

    var repeatRule: RepeatRule { RepeatRule(rawValue: repeatRaw) ?? .daily }

    func occurs(on day: Date, calendar: Calendar = .current) -> Bool {
        switch repeatRule {
        case .never: return calendar.isDate(day, inSameDayAs: startDay)
        case .daily: return calendar.startOfDay(for: day) >= calendar.startOfDay(for: startDay)
        }
    }

    var amountText: String { Reminder.amountText(quantity, unit) }

    static func amountText(_ quantity: Double, _ unit: String) -> String {
        guard quantity > 0 else { return "" }
        let n = quantity.formatted(.number.precision(.fractionLength(0...2)))
        return unit.isEmpty ? n : "\(n) \(unit)"
    }
}

/// One concrete scheduled instance ("Ashwagandha, Nov 29, 9:00"). Has its own state,
/// its own alarm (id) and its own follow-ups. Name/amount are snapshotted so history
/// stays correct after the reminder is edited or deleted.
@Model
final class Occurrence {
    @Attribute(.unique) var key: String = ""   // reminderID|day|minute: blocks duplicate occurrences
    var id: UUID = UUID()                      // also the AlarmKit alarm id + notification prefix
    var reminderID: UUID = UUID()
    var title: String = ""
    var detail: String = ""
    var symbol: String = "pills"
    var scheduledAt: Date = Date()
    var stateRaw: String = OccurrenceState.upcoming.rawValue
    var acknowledgedAt: Date?
    var completedAt: Date?
    var snoozedUntil: Date?
    var usesAlarm: Bool = true
    var followUpMinutes: Int = Defaults.followUpMinutes
    var maxFollowUps: Int = Defaults.maxFollowUps

    init(key: String, reminder: Reminder, scheduledAt: Date) {
        self.key = key
        self.reminderID = reminder.id
        self.title = reminder.name
        self.detail = reminder.amountText
        self.symbol = reminder.symbol
        self.scheduledAt = scheduledAt
        self.usesAlarm = reminder.usesAlarm
        self.followUpMinutes = reminder.followUpMinutes
        self.maxFollowUps = reminder.maxFollowUps
    }

    var state: OccurrenceState {
        get { OccurrenceState(rawValue: stateRaw) ?? .upcoming }
        set { stateRaw = newValue.rawValue }
    }
}
