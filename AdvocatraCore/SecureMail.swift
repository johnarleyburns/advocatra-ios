// SPDX-License-Identifier: AGPL-3.0-only
//
// Documents to and from a client through the owner's own Proton Mail, if he uses it (owner, 2026-12-30). Advocatra hands a message to
// that app and never talks with Proton. He sets the password and taps Send there.
//
// Read on 2026-12-30: proton.me/support/password-protected-emails (every plan, 28 days at most, five replies to a message) and
// proton.me/support/can-outside-users-respond-to-encrypted-messages (Reply securely, with attachments). The source of the iPhone app,
// github.com/ProtonMail/ios-mail 7.10: its share extension takes text alone as the message, and a file as an attachment without a message.

public enum SecureMail {
    public static let app = LawSource(
        label: "Get Proton Mail", title: "Free on the App Store", url: "https://apps.apple.com/us/app/proton-mail-encrypted-email/id979659905")
    public static let guide = LawSource(
        label: "How a message with a password works", title: "Clients need no Proton account", url: "https://proton.me/support/password-protected-emails")

    public static let steps = [
        "Choose Proton Mail in the list. If it is not there, tap More.",
        "Write the client's email address and a subject.",
        "Tap the lock and set the password above. Without it, the message is an ordinary email.",
        "Check that the lock is set, then send it.",
    ]

    static let replying = """
        To answer, tap Reply Securely below this message and attach your files. Never attach tax documents to a normal email.

        The message closes after 28 days at the latest and takes up to five replies.
        """

    /// Asks for what the open matters need first. He changes the list before it goes.
    public static func request(clientId: String, in records: PracticeRecords) -> String {
        let open = records.matters(taxpayerId: clientId).filter { $0.status != .closed }
        var needs: [String] = []
        if !records.hasSigned(.identification, taxpayerId: clientId) { needs.append("A photo ID, front and back") }
        if open.contains(where: { $0.category == .returnPreparation }) {
            needs += ["Your W-2, 1099 and other income forms", "Last year's tax return"]
        }
        if open.contains(where: { $0.category != .returnPreparation }) { needs.append("All pages of the IRS letters you received") }
        if needs.isEmpty { needs = [""] }
        return message(to: clientId, "Please send me:\n\n" + needs.map { "- " + $0 }.joined(separator: "\n"), in: records)
    }

    /// Goes with a paper.
    public static func cover(_ paper: String, clientId: String, in records: PracticeRecords) -> String {
        message(to: clientId, "Attached for you: \(paper).", in: records)
    }

    private static func message(to clientId: String, _ words: String, in records: PracticeRecords) -> String {
        let practice = records.practice
        let sender = [practice.name, practice.firmName, practice.phone].filter { !$0.isBlankText }.joined(separator: "\n")
        return ["Hello \(records.taxpayer(clientId)?.name ?? ""),", words, replying, sender].filter { !$0.isEmpty }.joined(separator: "\n\n")
    }
}

extension PracticeProfile {
    public var offersProtonMail: Bool { usesProtonMail == true }
}

extension PracticeRecords {
    public mutating func setSecureMailPassword(_ password: String, clientId: String) {
        guard var client = taxpayer(clientId) else { return }
        client.secureMailPassword = password
        save(client)
    }
}
