// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// A paper goes to the client by email and comes back signed (owner, 2026-12-29). The Mail app sends it, when he taps Send there.
extension PracticeRecords {
    public func hasSigned(_ type: CaseDocumentType, taxpayerId: String) -> Bool {
        documents.contains { $0.taxpayerId == taxpayerId && $0.type == type && $0.awaitingSignatureSince == nil }
    }

    public func waitingForSignature(taxpayerId: String) -> [CaseDocument] {
        documents(taxpayerId: taxpayerId).filter { $0.awaitingSignatureSince != nil }
    }

    /// The copy that came back stands beside the one that was sent, for the same matter.
    public mutating func fileSigned(_ sentId: String, id: String, fileRef: String, day: String, timestamp: String) throws {
        guard var sent = documents.first(where: { $0.id == sentId }), sent.awaitingSignatureSince != nil else {
            throw CaseValidationError.invalidField("document", "is not waiting for a signature")
        }
        var back = sent
        back.id = id
        back.fileRef = fileRef
        back.uploadedAt = timestamp
        back.awaitingSignatureSince = nil
        back.description = "\(Self.paperName(sent)), signed copy of \(CaseDay.american(day))"
        sent.awaitingSignatureSince = nil
        save(sent)
        save(back)
    }

    /// Without the "sent for signature" that was put behind it.
    private static func paperName(_ document: CaseDocument) -> String {
        document.description.components(separatedBy: SigningEmail.sentMark).first ?? document.description
    }
}

/// The words of the email. He can change them before it goes.
public struct SigningEmail: Sendable, Equatable {
    static let sentMark = ", sent for signature "

    public let subject: String
    public let body: String

    public static func title(_ paper: String, day: String) -> String { "\(paper)\(sentMark)\(CaseDay.american(day))" }

    /// - Parameter hasTaxNumber: IRS forms name the client's number, so they travel locked and never come back by plain email.
    public init(paper: String, signer: String, practice: PracticeProfile, isLocked: Bool, hasTaxNumber: Bool) {
        subject = "\(paper) for your signature"
        let name = paper.hasPrefix("Form") ? paper : paper.lowercased()
        var parts = ["Hello \(signer),", "Attached is the \(name) for you to read. If it is right, please sign and date it."]
        if isLocked { parts.append("The file opens with a password. I will give it to you by phone or text message.") }
        if hasTaxNumber {
            // An image of a signature is fine for the IRS when the form is uploaded: irs.gov/tax-professionals/submit-forms-2848-and-8821-online.
            var ways = ["with Reply Securely, if this came as a secure message", "with the secure upload link that I give you"]
            if !practice.fax.isBlankText { ways.append("by fax to \(practice.fax)") }
            parts.append("Send the signed form back \(Self.list(ways)).")
            parts.append("Never attach it to a normal email, because your Social Security number or tax number is on it.")
        } else {
            parts.append(
                "On an iPhone or iPad, open the attachment and use Markup to add your signature and the date. "
                    + "On a computer, sign with Preview or Adobe Acrobat Reader. You can also print it, sign it and take a clear photo.")
            parts.append("Then reply to this email with the signed copy attached.")
            parts.append("Please never put your Social Security number in an email.")
        }
        let sender = [practice.name, practice.firmName, practice.phone].filter { !$0.isBlankText }
        parts.append(sender.joined(separator: "\n"))
        body = parts.joined(separator: "\n\n")
    }

    private static func list(_ ways: [String]) -> String {
        guard let last = ways.last, ways.count > 1 else { return ways.first ?? "" }
        return ways.dropLast().joined(separator: ", ") + " or " + last
    }
}

/// Opens a locked PDF. Short enough to say on the phone.
public struct PaperPassword: Sendable, Equatable {
    /// Without I, L, O and U, which are misheard or misread.
    private static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
    public static let randomBytes = 8

    /// Three groups of four: 60 random bits.
    public let text: String

    public init(random: Data) {
        var number = random.prefix(Self.randomBytes).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        var characters: [Character] = []
        for _ in 0..<12 {
            characters.append(Self.alphabet[Int(number & 31)])
            number >>= 5
        }
        text = stride(from: 0, to: 12, by: 4).map { String(characters[$0..<$0 + 4]) }.joined(separator: "-")
    }
}
