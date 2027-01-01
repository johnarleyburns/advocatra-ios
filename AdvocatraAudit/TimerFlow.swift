// SPDX-License-Identifier: AGPL-3.0-only
import XCTest

/// Runs the timer of a matter, and sees its time arrive on the fee agreement.
final class TimerFlow: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor func testTimeIsAddedFromTheMatter() {
        let app = XCUIApplication()
        app.launchArguments = ["-AdvocatraDemo", "matter", "-AppleLanguages", "(en-US)", "-AppleLocale", "en_US"]
        app.launch()
        let start = find("Start Timer", in: app)
        let before = soFar(app)
        start.tap()
        let stop = app.buttons["Stop and Add the Time"]
        XCTAssertTrue(stop.waitForExistence(timeout: 5))
        keep("timer-1-running")

        // Cancelled, it runs on.
        stop.tap()
        XCTAssertTrue(app.navigationBars["Add Time"].waitForExistence(timeout: 5))
        keep("timer-2-form")
        app.navigationBars["Add Time"].buttons["Cancel"].tap()
        XCTAssertTrue(stop.waitForExistence(timeout: 5))

        // The front page says that it runs.
        app.navigationBars.buttons["Advocatra"].tap()
        XCTAssertTrue(app.staticTexts["Timer"].waitForExistence(timeout: 5))
        keep("timer-3-home")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Office audit'")).firstMatch.tap()

        find("Stop and Add the Time", in: app).tap()
        let what = app.descendants(matching: .any).matching(NSPredicate(format: "placeholderValue == 'What you did'")).firstMatch
        XCTAssertTrue(what.waitForExistence(timeout: 5))
        what.tap()
        what.typeText("Call with the examiner")
        app.navigationBars["Add Time"].buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Start Timer"].waitForExistence(timeout: 5))
        XCTAssertNotEqual(soFar(app), before)
        keep("timer-4-added")
    }

    @MainActor private func soFar(_ app: XCUIApplication) -> String {
        let row = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'So far'")).firstMatch
        return row.exists ? row.label + "\(row.value ?? "")" : ""
    }

    @MainActor private func find(_ label: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[label].firstMatch
        for _ in 0..<10 where !(button.exists && button.isHittable) {
            if !button.waitForExistence(timeout: 2) || !button.isHittable { app.swipeUp(velocity: .slow) }
        }
        XCTAssertTrue(button.isHittable, label)
        return button
    }

    @MainActor private func keep(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
