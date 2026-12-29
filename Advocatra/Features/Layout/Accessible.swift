// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraViews
import SwiftUI

/// What went wrong, with a symbol, because color alone does not reach everybody. VoiceOver says it as soon as it is there.
struct ProblemText: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(Color.problem)
            .onChange(of: text, initial: true) { AccessibilityNotification.Announcement(text).post() }
    }
}

extension View {
    /// The one main action of a page. In the dark the accent is a pale light, so the words on it are dark.
    func mainAction() -> some View { modifier(MainAction()) }

    /// A link inside a row that is a button itself cannot be reached with VoiceOver. This offers it as an action of the row.
    func opensSource(_ citation: String) -> some View { modifier(OpensSource(citation: citation)) }
}

private struct MainAction: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        if isEnabled {
            content.buttonStyle(.borderedProminent).foregroundStyle(Color.onFill)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}
