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
        let icon = springboard.icons["Done."]
        for _ in 0..<4 where !(icon.exists && icon.isHittable) {
            springboard.swipeLeft()
            sleep(1)
        }
        shot("01-home-screen-icon")

        let banner = springboard.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'Ashwagandha'")).firstMatch
        if banner.waitForExistence(timeout: 20) {
            shot("06-checkin-banner")
            banner.press(forDuration: 1.2)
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
        app.buttons["Supplement"].tap()
        app.typeText("Omega-3\n")
        shot("09-add-reminder-dark")
    }
}
