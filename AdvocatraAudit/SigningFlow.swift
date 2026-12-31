// SPDX-License-Identifier: AGPL-3.0-only
import XCTest

/// Taps through an engagement letter as the owner does: it may not go out before he has signed.
final class SigningFlow: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor func testALetterIsSignedBeforeItIsTexted() {
        let app = XCUIApplication()
        app.launchArguments = ["-AdvocatraDemo", "client", "-AppleLanguages", "(en-US)", "-AppleLocale", "en_US"]
        app.launch()
        tap("Engagement Letter", in: app)
        // The first matter has no fee yet, and without one there is no letter. The services and the fee follow the matter.
        let matter = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Matter, '")).firstMatch
        XCTAssertTrue(matter.waitForExistence(timeout: 10))
        matter.tap()
        app.buttons["Office audit, 2023, 2024"].firstMatch.tap()
        tap("Review and Sign", in: app)

        let text = app.buttons["Sign and Text to the Client"]
        XCTAssertTrue(text.waitForExistence(timeout: 20))
        let letter = "Yes, It Is Blue or Shows a Lock"

        // Closed without a signature: nothing goes out.
        text.tap()
        let pad = app.navigationBars["Sign"]
        XCTAssertTrue(pad.waitForExistence(timeout: 10), "It asks for his signature first")
        pad.buttons["Cancel"].tap()
        XCTAssertFalse(app.buttons[letter].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["You sign"].isEnabled)

        text.tap()
        XCTAssertTrue(pad.waitForExistence(timeout: 10))
        let area = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Signature of'")).firstMatch
        XCTAssertTrue(area.waitForExistence(timeout: 5))
        area.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.3)).press(
            forDuration: 0.05, thenDragTo: area.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.7)))
        pad.buttons["Sign"].tap()

        XCTAssertTrue(app.buttons[letter].waitForExistence(timeout: 10), "It goes on by itself")
        keep("signed-1-going")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
        XCTAssertFalse(app.buttons["You sign"].isEnabled)
        for _ in 0..<6 { app.swipeUp(velocity: .fast) }
        keep("signed-2-last-page")

        // It was kept, so the next one needs one tap and no pad.
        app.buttons["Start Over"].tap()
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        text.tap()
        XCTAssertTrue(app.buttons[letter].waitForExistence(timeout: 5))
        XCTAssertFalse(pad.exists)
    }

    @MainActor private func tap(_ label: String, in app: XCUIApplication) {
        let button = app.buttons[label].firstMatch
        for _ in 0..<12 where !(button.exists && button.isHittable) {
            if !button.waitForExistence(timeout: 2) || !button.isHittable { app.swipeUp(velocity: .slow) }
        }
        XCTAssertTrue(button.isHittable && button.isEnabled, label)
        button.tap()
    }

    @MainActor private func keep(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
