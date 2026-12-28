// SPDX-License-Identifier: AGPL-3.0-only

/// The first draft of the letter that a concern calls for. In our own words, not reviewed by a lawyer: the
/// practitioner reads and changes it. `[[…]]` marks what only he can say, and nothing is signed while one is left.
///
/// 31 CFR 10.20(a), 10.21, 10.28(a), 10.29(b) and 10.34(d), read on 2026-12-28.
public struct ConcernLetter: Sendable, Equatable {
    public var concern: Concern
    public var client: Taxpayer
    public var practice: PracticeProfile
    /// The heading of the matter, if there is one.
    public var matter: String?
    public var day: String

    public init(concern: Concern, client: Taxpayer, practice: PracticeProfile, matter: String?, day: String) {
        self.concern = concern
        self.client = client
        self.practice = practice
        self.matter = matter
        self.day = day
    }

    public var title: String { Self.title(concern.kind) }

    public static func title(_ kind: ConcernKind) -> String {
        switch kind {
        case .question: "Questions to the client"
        case .mistake: "Notice of an error or omission"
        case .irsRequest: "Request for records"
        case .recordsBack: "Return of records"
        case .conflict: "Consent to a conflict of interest"
        }
    }

    /// A consent and a receipt are the client's to sign. The others are the practitioner's letters.
    public var signedByClient: Bool { concern.kind == .conflict || concern.kind == .recordsBack }

    public var draft: String {
        let head = [
            practice.firmName.isBlankText ? practice.name : practice.firmName, practice.address, practice.phone, "",
            EngagementLetter.longDay(day), "", client.name, client.address ?? "",
        ]
        let about = matter.map { ["", "About: \($0)"] } ?? []
        return (head.filter { $0.isEmpty || !$0.isBlankText } + about + ["", body]).joined(separator: "\n")
    }

    /// What still has to be said.
    public static func gaps(in text: String) -> [String] {
        text.components(before: "]]", after: "[[")
    }

    private var body: String {
        switch concern.kind {
        case .question:
            """
            I am working on your tax matter and need your help with some questions. I have to ask when something looks incomplete or does \
            not fit together, so that what goes to the IRS is right.

            # Please answer
            \(openQuestions ?? "[[What do you need to know?]]")

            Please send copies of any papers that show this. I will not finish this part before I have your answers.
            """
        case .mistake:
            """
            I have to tell you about something I found in your tax matter.

            # What I found
            [[What is the error, omission or return not filed, and for which year?]]

            # What can follow from it
            [[What are the consequences, such as more tax, interest, penalties or a longer time for the IRS to look at the year?]]

            # What you can do
            Please call me, so that we can go through your choices, such as correcting the return. The decision is yours. I may have to stop \
            working on this matter if it affects what I would send to the IRS and is not put right.
            """
        case .irsRequest:
            """
            The IRS has asked for records in your matter, and I have to answer promptly.

            # What the IRS asks for
            [[What does the IRS ask for?]]

            # What I need from you, and by when
            [[Which of these do you need from the client, and by which day?]]

            If you do not have something, please tell me who might have it. If you think that something is confidential between you and an \
            attorney or me, do not leave it out without a word: tell me, and we will talk about it before anything is sent.
            """
        case .recordsBack:
            """
            Here are the records that you asked for.

            # What is returned
            [[Which records do you return?]]

            I keep copies for my file. If something is missing, please tell me.

            # Receipt
            By signing below you confirm that you received these records.
            """
        case .conflict:
            """
            Before I go on, I have to tell you about a conflict of interest and ask for your decision.

            # The conflict
            [[Who else is involved, and how could your interests and theirs go against each other? Name another client only with that client's permission.]]

            # What it can mean for you
            [[What could go worse for you because I also have the other interest, and what would I be unable to do or tell you?]]

            # What I will do
            I believe that I can represent you competently and diligently in spite of this, and no law forbids it. If that changes, I will tell \
            you at once, and I may have to withdraw.

            # Your choice
            You do not have to agree. You may take time, ask another adviser or an attorney who has no part in this, and choose somebody else to \
            represent you. You may take back your consent at any time by telling me in writing.

            # Consent
            I have read this, I could ask questions, and I understand the conflict and what it can mean. I agree that \(practice.name) \
            represents me, and I confirm that in writing with my signature.
            """
        }
    }

    private var openQuestions: String? {
        let open = concern.questions.filter { $0.answer.isBlankText && !$0.question.isBlankText }.map { "- \($0.question.tidied)" }
        return open.isEmpty ? nil : open.joined(separator: "\n")
    }
}

extension String {
    fileprivate func components(before close: String, after open: String) -> [String] {
        var found: [String] = []
        var rest = self[...]
        while let start = rest.firstRange(of: open), let end = rest[start.upperBound...].firstRange(of: close) {
            found.append(String(rest[start.upperBound..<end.lowerBound]).tidied)
            rest = rest[end.upperBound...]
        }
        return found
    }
}
