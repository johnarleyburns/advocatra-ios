// SPDX-License-Identifier: AGPL-3.0-only
import XCTest

/// Apple's audit of every screen of the demo practice: contrast, size of what can be tapped, words that are cut off,
/// what has no name for VoiceOver, and text that does not grow.
///
/// It cannot tell whether the words make sense. `docs/ACCESSIBILITY.md` has the list to go through by hand.
final class AccessibilityAudit: XCTestCase {
    private static let screens = [
        "home", "roadmap", "client", "client-roadmap", "matter", "agreement", "invoice", "services", "entries", "guide", "new-matter",
        "settings", "sources", "backup", "stops", "matter-roadmap", "every-stop", "study", "education", "course", "my-info", "binder",
        "contact", "duties", "concern", "policies", "policy", "lookup", "conflict", "duty-letter", "recovery-code",
    ]

    override func setUp() { continueAfterFailure = true }

    @MainActor func testLight() throws { try audit(.light) }
    @MainActor func testDark() throws { try audit(.dark) }

    @MainActor private func audit(_ look: XCUIDevice.Appearance) throws {
        XCUIDevice.shared.appearance = look
        for screen in Self.screens {
            let app = XCUIApplication()
            app.launchArguments = ["-AdvocatraDemo", screen, "-AppleLanguages", "(en-US)", "-AppleLocale", "en_US"]
            app.launch()
            _ = app.navigationBars.firstMatch.waitForExistence(timeout: 20)
            // Sheets and pushed pages take a moment to settle, and nothing in the app says when.
            _ = app.staticTexts["never there"].waitForExistence(timeout: 2)
            try app.performAccessibilityAudit { issue in
                let element = issue.element
                let what = element.map { "\($0.elementType.rawValue) \"\($0.label.prefix(80))\" \($0.frame.integral)" } ?? "no element"
                let ignored = Self.isTheSystems(issue)
                print("AUDIT\(ignored ? "-IGNORED" : "") \(look == .dark ? "dark" : "light") \(screen): \(issue.compactDescription) | \(what)")
                return ignored
            }
            app.terminate()
        }
    }

    /// What the system draws and we cannot change.
    @MainActor private static func isTheSystems(_ issue: XCUIAccessibilityAuditIssue) -> Bool { false }
}
