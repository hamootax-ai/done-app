import XCTest

/// CI screenshot tour (scheme "Screenshots"). Best effort: it never asserts, so a missing
/// system UI (banner, alert) costs one picture instead of the whole set.
final class ScreenshotTests: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = true
    }

    /// A time zone where it is ~10 AM right now, so the demo day reads like the mockup
    /// (9 AM awaiting, 12 PM upcoming) whatever time the CI runner has.
    private func morningTimeZone() -> String {
        let now = Date()
        return TimeZone.knownTimeZoneIdentifiers.first { id in
            var c = Calendar(identifier: .gregorian)
            c.timeZone = TimeZone(identifier: id)!
            return c.component(.hour, from: now) == 10
        } ?? "UTC"
    }

    private func launch(dark: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-seedDemo"] + (dark ? ["-forceDark"] : [])
        app.launchEnvironment["TZ"] = morningTimeZone()
        app.launch()
        return app
    }

    private func shot(_ name: String) {
        sleep(1)
        let s = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: s)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        if let dir = ProcessInfo.processInfo.environment["SHOTS_DIR"] {
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? s.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name + ".png"))
        }
    }

    private func dismissKeyboardTip(_ app: XCUIApplication) {
        let tip = app.buttons["Continue"]
        if tip.waitForExistence(timeout: 2) { tip.tap(); sleep(1) }
    }

    private func dump(_ name: String, _ text: String) {
        guard let dir = ProcessInfo.processInfo.environment["SHOTS_DIR"] else { return }
        try? text.write(toFile: dir + "/" + name, atomically: true, encoding: .utf8)
    }

    /// Taps "Allow" on the notification + alarm permission alerts if they show up.
    private func allowPermissions() {
        for _ in 0..<3 {
            let alert = springboard.alerts.firstMatch
            guard alert.waitForExistence(timeout: 4) else { return }
            let allow = alert.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Allow'")).firstMatch
            if allow.exists { allow.tap() } else { alert.buttons.element(boundBy: alert.buttons.count - 1).tap() }
        }
    }

    func test1LightTour() {
        let app = launch()
        allowPermissions()
        _ = app.buttons["Add reminder"].waitForExistence(timeout: 10); sleep(2)
        shot("02-today-light")

        app.buttons["Add reminder"].tap()
        _ = app.navigationBars["New reminder"].waitForExistence(timeout: 5)
        dismissKeyboardTip(app)
        shot("03-add-reminder")
        app.buttons["Supplement"].tap()
        app.typeText("Omega-3\n")
        shot("04-add-reminder-filled")
        app.buttons["Cancel"].tap()

        app.buttons["Settings"].tap()
        _ = app.navigationBars["Settings"].waitForExistence(timeout: 5)
        shot("05-settings")
        // Demo mode: the "Test check-in" button sends a real Ashwagandha check-in in 12 s.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Test check-in'")).firstMatch.tap()
        app.navigationBars["Settings"].buttons["Done"].tap()

        XCUIDevice.shared.press(.home)
        sleep(2)
        // Shoot each home page (page 1 first); new apps land on a later page. Stop before the App Library.
        for _ in 0..<3 { springboard.swipeRight(); usleep(400_000) }
        for page in 1...3 {
            shot("01-home-page-\(page)")
            if springboard.icons["Done."].exists && springboard.icons["Done."].isHittable { break }
            springboard.swipeLeft()
            sleep(1)
        }
        dump("springboard-after-home.txt", springboard.debugDescription)

        let checkIn = NSPredicate(format: "label CONTAINS 'Ashwagandha'")
        let banner = springboard.descendants(matching: .any).matching(checkIn).firstMatch
        if banner.waitForExistence(timeout: 20) {
            shot("06-checkin-banner")
            banner.press(forDuration: 1.2)
            sleep(1)
            shot("07-checkin-actions")
            return
        }
        // Banner missed: open Notification Center, where delivered check-ins stay.
        let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.005))
        top.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.7)))
        sleep(2)
        shot("06-notification-center")
        dump("springboard-notification-center.txt", springboard.debugDescription)
        let cell = springboard.descendants(matching: .any).matching(checkIn).firstMatch
        if cell.waitForExistence(timeout: 5) {
            cell.press(forDuration: 1.2)
            sleep(1)
            shot("07-checkin-actions")
        }
    }

    func test2DarkTour() {
        let app = launch(dark: true)
        allowPermissions()
        _ = app.buttons["Add reminder"].waitForExistence(timeout: 10); sleep(2)
        shot("08-today-dark")
        app.buttons["Add reminder"].tap()
        _ = app.navigationBars["New reminder"].waitForExistence(timeout: 5)
        dismissKeyboardTip(app)
        app.buttons["Supplement"].tap()
        app.typeText("Omega-3\n")
        shot("09-add-reminder-dark")
        app.buttons["Cancel"].tap()
        app.buttons["Settings"].tap()
        _ = app.navigationBars["Settings"].waitForExistence(timeout: 5)
        shot("10-settings-dark")
    }
}
