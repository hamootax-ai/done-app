import SwiftUI
import SwiftData
import UserNotifications

#if DEBUG

/// DEBUG-only screenshot support (CI simulator). Compiled out of the Release .ipa.
enum Demo {
    static let isOn = ProcessInfo.processInfo.arguments.contains("-seedDemo")
    static let forceDark = ProcessInfo.processInfo.arguments.contains("-forceDark")
}

extension Engine {
    /// Inserts the mockup's day once: Magnesium done, Ashwagandha awaiting, Vitamin D + Water upcoming.
    func seedDemoIfNeeded() async {
        guard Demo.isOn, ((try? context.fetchCount(FetchDescriptor<Reminder>())) ?? 0) == 0 else { return }
        let cal = Calendar.current
        let yesterday = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: Date()))!
        let items: [(name: String, qty: Double, unit: String, symbol: String, minute: Int)] = [
            ("Magnesium", 1, "capsule", "moon.stars", 8 * 60),
            ("Ashwagandha", 2, "capsules", "leaf", 9 * 60),
            ("Vitamin D", 1, "capsule", "sun.max", 12 * 60),
            ("Water", 8, "glasses", "drop", 15 * 60),
        ]
        for i in items {
            let r = Reminder(name: i.name, quantity: i.qty, unit: i.unit, symbol: i.symbol, minutesOfDay: [i.minute],
                             repeatRule: .daily, startDay: yesterday, usesAlarm: true,
                             followUpMinutes: Defaults.followUpMinutes, maxFollowUps: Defaults.maxFollowUps)
            r.createdAt = yesterday
            context.insert(r)
        }
        try? context.save()
        await sync()
        if let m = demoOccurrence("Magnesium") {
            m.state = .completed
            m.completedAt = m.scheduledAt.addingTimeInterval(4 * 60)
        }
        try? context.save()
        await sync()
    }

    /// A real check-in for today's Ashwagandha, delivered in `seconds` (separate id so sync() leaves it alone).
    func demoCheckIn(in seconds: TimeInterval) async {
        guard let o = demoOccurrence("Ashwagandha") else { return }
        let real = NotificationService.request(for: o, at: Date().addingTimeInterval(seconds))
        // Interval trigger: the screenshot test fakes the app's TZ, and a calendar trigger would be read in the system TZ.
        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "demo.checkin", content: real.content,
                                  trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)))
    }

    private func demoOccurrence(_ title: String) -> Occurrence? {
        var d = FetchDescriptor<Occurrence>(predicate: #Predicate { $0.title == title }, sortBy: [SortDescriptor(\.scheduledAt)])
        d.fetchLimit = 1
        return try? context.fetch(d).first
    }
}
#endif

extension View {
    /// DEBUG: `-forceDark` renders the whole app in dark mode for the dark screenshot. No-op in Release.
    func demoAppearance() -> some View {
        #if DEBUG
        return preferredColorScheme(Demo.forceDark ? .dark : nil)
        #else
        return self
        #endif
    }
}
