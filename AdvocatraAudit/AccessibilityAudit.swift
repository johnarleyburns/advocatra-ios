// SPDX-License-Identifier: AGPL-3.0-only
import XCTest

/// Apple's audit of every screen of the demo practice, with Increase Contrast on: contrast, size of what can be tapped, and what has
/// no name, no kind or a wrong one for VoiceOver.
///
/// Two of its checks are left out, clipped text and Dynamic Type. They report the system's own titles and buttons, and rows that
/// the pictures at the largest text show whole (`iphone-access` in the screenshots). Those are looked at instead.
/// It cannot tell whether the words make sense. `docs/ACCESSIBILITY.md` has the list to go through by hand.
final class AccessibilityAudit: XCTestCase {
    private static let screens = [
        "home", "roadmap", "client", "client-roadmap", "matter", "agreement", "invoice", "services", "entries", "guide", "new-matter",
        "settings", "about", "tips", "sources", "backup", "stops", "matter-roadmap", "every-stop", "study", "education", "course", "my-info", "binder",
        "contact", "duties", "concern", "policies", "policy", "lookup", "conflict", "duty-letter", "email-to-sign", "authorize", "caf", "identity", "sign-and-send", "ask-by-text", "your-practice", "recovery-code",
    ]
    private static let checks: XCUIAccessibilityAuditType = [.contrast, .elementDetection, .hitRegion, .sufficientElementDescription, .trait]

    override func setUp() { continueAfterFailure = true }

    @MainActor func testLight() throws { try audit(.light) }
    @MainActor func testDark() throws { try audit(.dark) }

    @MainActor private func audit(_ look: XCUIDevice.Appearance) throws {
        XCUIDevice.shared.appearance = look
        let name = look == .dark ? "dark" : "light"
        for screen in Self.screens {
            let app = XCUIApplication()
            app.launchArguments = ["-AdvocatraDemo", screen, "-AppleLanguages", "(en-US)", "-AppleLocale", "en_US"]
            app.launch()
            _ = app.navigationBars.firstMatch.waitForExistence(timeout: 20)
            // Sheets and pushed pages take a moment to settle, and nothing in the app says when.
            _ = app.staticTexts["never there"].waitForExistence(timeout: 2)
            let page = app.frame
            func run() throws {
                try app.performAccessibilityAudit(for: Self.checks) { issue in
                    let ignored = Self.isNotOurs(issue, page: page)
                    let what = issue.element.map { "\($0.elementType.rawValue) \"\($0.label.prefix(80))\" \($0.frame.integral)" } ?? "no element"
                    print("AUDIT\(ignored ? "-IGNORED" : "") \(name) \(screen): \(issue.compactDescription) | \(what)")
                    return ignored
                }
            }
            // On a busy machine it sometimes gives up. The second time counts.
            do { try run() } catch { try run() }
            print("AUDITED \(name) \(screen)")
            // A busy machine sometimes says that it could not close the app. The next launch closes it anyway.
            let options = XCTExpectedFailure.Options()
            options.isStrict = false
            XCTExpectFailure("Closing the app", options: options) { app.terminate() }
        }
    }

    /// What the system draws, or what the audit cannot see right.
    @MainActor private static func isNotOurs(_ issue: XCUIAccessibilityAuditIssue, page: CGRect) -> Bool {
        // Mostly shadows and separators. Without an element there is nothing to look up.
        guard let element = issue.element else { return issue.auditType == .contrast }
        switch issue.auditType {
        case .contrast:
            // Under the glass of the bars and the search field, and on buttons that are off until something is entered.
            return element.frame.minY < 130 || element.frame.maxY > page.maxY - 120 || !element.isEnabled
        case .hitRegion:
            // Words in a row, which is what is tapped, and the clear button of the system's search field.
            return element.elementType == .staticText || element.label == "Clear text"
        case .sufficientElementDescription:
            // An amount, and the words on the paper of an invoice.
            return element.label.hasPrefix("$")
        default: return false
        }
    }
}
