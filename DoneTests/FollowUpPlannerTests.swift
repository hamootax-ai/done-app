import XCTest
@testable import Done

final class FollowUpPlannerTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Amman")!
        return c
    }()

    private func at(_ h: Int, _ m: Int, day: Int = 29) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 11, day: day, hour: h, minute: m))!
    }

    private func plan(_ scheduled: Date, snoozed: Date? = nil, alarm: Bool = true, every: Int = 30, max: Int = 3, now: Date) -> [Date] {
        FollowUpPlanner.fireDates(scheduledAt: scheduled, snoozedUntil: snoozed, usesAlarm: alarm,
                                  intervalMinutes: every, maxFollowUps: max, now: now, calendar: cal)
    }

    func testAlarmReminderGetsFollowUpsAfterTheAlarm() {
        XCTAssertEqual(plan(at(9, 0), now: at(8, 0)), [at(9, 30), at(10, 0), at(10, 30)])
    }

    func testNotificationReminderAlsoPingsAtItsOwnTime() {
        XCTAssertEqual(plan(at(9, 0), alarm: false, now: at(8, 0)), [at(9, 0), at(9, 30), at(10, 0), at(10, 30)])
    }

    func testPastFireDatesAreDropped() {
        XCTAssertEqual(plan(at(9, 0), now: at(9, 45)), [at(10, 0), at(10, 30)])
    }

    func testSnoozeRestartsTheChainFromTheSnoozeEnd() {
        XCTAssertEqual(plan(at(9, 0), snoozed: at(9, 40), now: at(9, 31)), [at(9, 40), at(10, 10), at(10, 40), at(11, 10)])
    }

    func testNeverNagsPastMidnight() {
        XCTAssertEqual(plan(at(23, 0), max: 6, now: at(22, 0)), [at(23, 30)])
    }

    func testNoFollowUpsMeansNothingForAnAlarm() {
        XCTAssertEqual(plan(at(9, 0), every: 0, now: at(8, 0)), [])
        XCTAssertEqual(plan(at(9, 0), max: 0, now: at(8, 0)), [])
    }
}
