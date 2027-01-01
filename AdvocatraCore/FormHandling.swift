// SPDX-License-Identifier: AGPL-3.0-only
//
// Who signs each form, how the signature may be made, and where the form goes (owner, 2026-12-30). The app sends none of them.
//
// Each entry was read on 2026-12-30 in the blank that the app carries, whose address is `FormInfo.source`. Addresses that depend on the
// client's state are not repeated. Signatures: Internal Revenue Manual 10.10.1, effective November 23, 2026. Exhibit 10.10.1-1 names the
// forms that take any electronic signature. 10.10.1.4.2: from a taxpayer or representative whom an employee has verified, or as the answer to
// an IRS request, a scan or photo of a signature made in ink is accepted through a secure IRS channel. Typed names are not.
// Forms 2848 and 8821: irs.gov/tax-professionals/submit-forms-2848-and-8821-online. Form 8879: the form and Publication 1345.

public struct FormHandling: Sendable, Equatable {
    public enum Signers: Sendable, Equatable {
        case client
        /// The form has a line for a representative.
        case clientOrYou
        case you
        /// Not the client, or not the client alone.
        case others(String)
        case nobody
    }

    public enum Ink: Sendable, Equatable {
        case ink
        /// Exhibit 10.10.1-1.
        case any
        /// On a screen only if it is uploaded at IRS.gov.
        case upload
        /// It stays with the practitioner, and has rules of its own.
        case eFile
    }

    public let signers: Signers
    /// Both spouses sign when it is about a joint return or a joint debt.
    public let bothSpouses: Bool
    public let ink: Ink
    /// Where it goes, in the order to try.
    public let send: [String]
    public let note: String?
    public let links: [LawSource]

    init(_ signers: Signers, both: Bool = false, ink: Ink = .ink, _ send: [String], note: String? = nil, links: [LawSource] = []) {
        self.signers = signers
        bothSpouses = both
        self.ink = ink
        self.send = send
        self.note = note
        self.links = links
    }

    public var who: String {
        let spouse = bothSpouses ? " If it is about a joint return or debt, both spouses sign." : ""
        return switch signers {
        case .client: "The client signs." + spouse
        case .clientOrYou:
            "You can sign this one yourself as the representative. Attach a copy of the signed Form 2848 that covers this tax and these years. Or the client signs." + spouse
        case .you: "Only you sign or fill it in, as the preparer."
        case let .others(text): text
        case .nobody: "It has no signature line."
        }
    }

    /// How the signature gets onto it and back to you.
    public var signing: [String] {
        switch (signers, ink) {
        case (.nobody, _), (.you, _): []
        case (_, .ink):
            [
                "The client prints it and signs and dates it in ink. If you meet, print it and sign together.",
                "The client texts you a photo of each signed page and keeps the paper.",
                "To fax or upload, use the photo. An IRS employee may accept a photo of an ink signature in a case where they have verified you, or as "
                    + "the answer to an IRS request. They do not accept a typed name.",
                "To mail it, use the signed paper itself. The client can mail it if you give them the address.",
            ]
        case (_, .any):
            [
                "The IRS takes any kind of electronic signature on this form. The client can sign the PDF with Markup and text it back.",
                "In ink is fine too.",
            ]
        case (_, .upload):
            [
                "To upload it at IRS.gov, the client can sign on a screen. The IRS page names a stylus, a typed name and an image of a signature made in ink. It "
                    + "does not name a finger, so a photo of an ink signature is the safer way.",
                "To mail or fax it, the IRS takes only a signature in ink.",
                "If you do not know the client yet and they sign from somewhere else, check their identity first and write it down.",
            ]
        case (_, .eFile):
            [
                "Sign it together, on paper or on your device. Look at a photo ID if you do not know the client.",
                "From a distance, take a signature in ink and the paper or a fax of it, or use the e-signature in your tax software. Signing "
                    + "electronically from a distance needs an identity check against records, which Advocatra cannot do.",
            ]
        }
    }

    public static let manual = LawSource(
        label: "IRM 10.10.1", title: "Which signatures the IRS accepts", url: "https://www.irs.gov/irm/part10/irm_10-010-001")
    public static let uploadTool = LawSource(
        label: "IRS Document Upload Tool", title: "Answers a notice, with its number or access code", url: "https://www.irs.gov/help/irs-document-upload-tool")

    public static func of(_ id: String) -> FormHandling? { all[id] }

    private static func about(_ number: String) -> LawSource {
        LawSource(
            label: "About Form \(number.uppercased())", title: "Instructions, with where to file", url: "https://www.irs.gov/forms-pubs/about-form-\(number)")
    }

    private static let withTheReturn = "Attach it to the tax return. It goes where the return goes."
    private static let advisory = "Publication 4235 has the address of the Advisory Group Manager for the client's area."

    private static let all: [String: FormHandling] = [
        "f2848": .init(
            .client, ink: .upload,
            [
                "For a person, try a Tax Pro Account request first: they approve it online, and nobody signs this form.",
                "Otherwise upload the signed form at IRS.gov/Submit2848.",
                "Or fax or mail it, signed in ink. The number and address for the client's state are in its instructions.",
            ],
            note: "You sign it too. Spouses each need a form of their own.", links: [TaxProAccount.page, TaxProAccount.upload, about("2848")]),
        "f8821": .init(
            .client, ink: .upload,
            [
                "For a person, try a Tax Pro Account request first: they approve it online, and nobody signs this form.",
                "Otherwise upload the signed form at IRS.gov/Submit8821.",
                "Or fax or mail it, signed in ink. The number and address for the client's state are in its instructions.",
            ],
            note: "Spouses each need a form of their own.", links: [TaxProAccount.page, TaxProAccount.upload, about("8821")]),

        // Collection and payment plans
        "f433f": .init(
            .client, both: true, ["Send it to the office that asked for it, at the fax number or address on its letter.", "With Form 9465, send both together."],
            links: [uploadTool]),
        "f433a": .init(.client, both: true, ["Give it to the revenue officer or office that asked for it, with the papers that the form lists."]),
        "f433b": .init(
            .client, ["Give it to the revenue officer or office that asked for it, with the papers that the form lists."],
            note: "An owner or officer signs, with the title."),
        "f9465": .init(
            .client, both: true,
            [
                "See first whether the client can ask online, without this form: IRS.gov/OPA.",
                "With a return that is not filed yet, attach it to the front of the return.",
                "Alone, mail it to the address for the client's state in its instructions.",
            ],
            links: [LawSource(label: "Online Payment Agreement", title: "IRS.gov/OPA", url: "https://www.irs.gov/OPA"), about("9465")]),
        "f433d": .init(
            .client, both: true, ["Return Part 1 to the address on the letter it came with, or in the For assistance box on its front."],
            note: "There is also a box for the client's initials, above the signature."),
        "f2159": .init(
            .others("The client signs, the spouse too if the debt is joint, and so does the employer."),
            ["Return the parts that the letter asked for, to the address on the letter or on the front of the form."]),
        "f13844": .init(
            .client, both: true,
            ["Mail it to IRS ACS Correspondence, P.O. Box 24017, Stop 76101, Fresno, CA 93779."],
            note: "The form says that it has to be sent within 30 days from the date of the letter about the agreement."),
        "f1127": .init(
            .client, both: true, ink: .any,
            ["Send it to the Internal Revenue Service, Attn: Advisory Group Manager, for the area where the client lives.", advisory],
            note: "The IRS has to have it on or before the day the tax is due. For gift tax there is a different address on page 3 of the form.", links: [about("1127")]),
        "f12277": .init(
            .clientOrYou, ["Mail it to the IRS office that has the account.", "If you do not know which one has it, mail it to IRS, ATTN: Advisory Group Manager. " + advisory]),
        "f14134": .init(.client, ["Send it to the IRS advisory office for the area. Publication 784 says how to apply. " + advisory], note: "Attach every paper that the form asks for."),
        "f14135": .init(.client, ["Send it to the IRS advisory office for the area. Publication 783 says how to apply. " + advisory], note: "Attach every paper that the form asks for."),

        // Offers
        "f656": .init(
            .client, both: true,
            [
                "A person can file an offer in their own IRS online account.",
                "On paper, mail it with Form 433-A (OIC) or 433-B (OIC), the fee and the first payment to the address in the booklet, Form 656-B.",
            ],
            note: "For a joint offer both sign. You sign as the preparer, and attach Form 2848. A low income can remove the fee and payments: see its Section 1.",
            links: [LawSource(label: "Offer in compromise", title: "Booklet, tool and online filing", url: "https://www.irs.gov/payments/offer-in-compromise")]),
        "f433aoi": .init(.client, both: true, ["It goes in the same envelope as Form 656, with the papers that it lists."]),
        "f433boi": .init(.client, ["It goes in the same envelope as Form 656, with the papers that it lists."], note: "An owner or officer signs, with the title."),
        "f656ppv": .init(.nobody, ["Mail it with the check to the address on the voucher for the client's state. Do not staple them.", "A payment made online needs no voucher."]),
        "f656l": .init(
            .client, both: true,
            ["Mail it to Brookhaven Internal Revenue Service, DATL Unit, P.O. Box 9008, Stop 681-D, Holtsville, NY 11742-9008."],
            note: "Send no fee and no payment. Attach Form 2848 or 8821 and the explanation of why the tax is wrong."),

        // Appeals
        "f13711": .init(.clientOrYou, both: true, ["Send it to the address in the letter that rejected the offer."], note: "The last day to appeal is in that letter: enter it as a deadline."),
        "f12153": .init(
            .clientOrYou, both: true,
            [
                "Send it to the address for hearing requests on the CDP notice, not the payment address, with a copy of the notice.",
                "To fax it, or if you are not sure of the address, call the number on the notice or 1-800-829-1040.",
            ],
            note: "If you sign, attach the signed Form 2848 unless it is on file. The last day is in the notice: enter it as a deadline."),
        "f12256": .init(.clientOrYou, both: true, ["Send it to the office that has the hearing request now."], note: "It gives up rights that do not come back. Read it with the client first."),
        "f9423": .init(
            .clientOrYou, ["Send it to the Collection office or revenue officer who took the action. Never send it straight to Appeals."],
            note: "Page 2 of the form has the days for each kind of action, and when to ask for the manager first."),
        "f12203": .init(
            .clientOrYou, both: true, ["Send it to the address in the letter with the proposed changes."], note: "If you sign, attach a copy of Form 2848.", links: [uploadTool]),
        "f12661": .init(.nobody, ["Send it with your answer, to the address in the IRS letter."], note: "Send copies of the papers, never the originals.", links: [uploadTool]),

        // Relief
        "f911": .init(
            .clientOrYou, both: true,
            [
                "Fax it to (855) 828-2723.",
                "Or mail it to 7940 Kentucky Dr, MS 11 G, Florence, KY 41042.",
                "The form also offers email. It says that email is not encrypted, so do not use it for a client.",
            ],
            note: "You sign in Section II, as the representative. If nobody answers within 30 days, the form says how to ask."),
        "f843": .init(
            .client, both: true,
            ["If it answers a notice, mail it to the address in the notice.", "Otherwise the address depends on the kind of tax. It is in its instructions."],
            note: "For a corporation an officer signs, with the title. You sign as the paid preparer. You can also file it as the representative, with Form 2848 attached.", links: [about("843")]),
        "f8857": .init(
            .others("Only the spouse who asks for relief signs."),
            ["Send it alone, not with a tax return.", "The address and fax number are under Where To File in its instructions."],
            note: "The IRS has to contact the other spouse. Tell the client before they sign.", links: [about("8857")]),
        "f12507": .init(.others("The spouse who asks for relief signs."), ["Send it back with the letter it came with, to the address in that letter."]),
        "f12508": .init(
            .others("The other spouse signs, not the one who asks for relief."),
            ["Return the signed original, or fax it, as the letter says."],
            note: "If your client is the one who asks for relief, this form is not yours to fill in. Acting for both spouses is a conflict to look at first."),
        "f8379": .init(
            .others("The injured spouse signs, and only if the form is filed by itself."),
            ["With a joint return, attach it to the return. Then nobody signs it.", "By itself, mail it to the address in its instructions."], links: [about("8379")]),

        // Tax returns
        "f4868": .init(
            .nobody, ["E-file it with your tax software, or let the client pay online and mark the payment as an extension. Then no form is sent.", "On paper, mail it to the address for the client's state on the form."],
            links: [about("4868")]),
        "f7004": .init(.nobody, ["E-file it with your tax software.", "On paper, the address is in its instructions."], links: [about("7004")]),
        "f8879": .init(
            .client, both: true, ink: .eFile, ["Do not send it to the IRS. Keep it for 3 years from the due date of the return or the day the IRS received it, whichever is later."],
            note: "You need the signed form before the return is transmitted.", links: [about("8879")]),
        "f8867": .init(.you, ["Send it with the return. Keep your copy, and the notes of what you asked."], links: [about("8867")]),
        "f8332": .init(
            .others("The custodial parent signs, who may not be your client."),
            ["The other parent attaches it to the return for each year.", "With an e-filed return it goes to the IRS with Form 8453."], links: [about("8332")]),
        "f8948": .init(.you, ["Attach it to the paper return."], links: [about("8948")]),
        "f8275": .init(.nobody, [withTheReturn], links: [about("8275")]),
        "f4852": .init(.nobody, [withTheReturn], note: "The client has to ask the employer or payer for the missing form first.", links: [about("4852")]),
        "f56": .init(.others("The fiduciary signs, such as the executor or trustee."), ["Mail it to the address in its instructions."], links: [about("56")]),
        "f1310": .init(
            .others("The person who claims the refund signs."), ["Attach it to the return that claims the refund.", "Without a return, page 2 of the form says where it goes."],
            links: [about("1310")]),
        "f8822": .init(.clientOrYou, both: true, ["Mail it to the address on page 2 that goes with the client's old address."], links: [about("8822")]),
        "f8822b": .init(.clientOrYou, ["Mail it to the address on page 2 that goes with the old business address."], note: "An owner or officer signs, or you as the representative.", links: [about("8822-b")]),

        // Records, refunds and identity
        "f4506t": .init(
            .client, ["Mail or fax it. The address and fax number for the client's state are on page 2."],
            note: "The box above the signature has to be ticked. For a joint return one spouse is enough. The IRS has to get it within 120 days of the signature. You can sign only if line 5 of Form 2848 allows it, with Form 2848 attached.",
            links: [about("4506-t")]),
        "f14039": .init(
            .clientOrYou,
            [
                "The IRS prefers it online: irs.gov/dmaf/form/f14039. Nothing can be attached there.",
                "If it answers a letter, use the fax number or address in that letter.",
                "Otherwise fax it to 855-807-5720, with a cover sheet marked Confidential.",
                "Or mail it to Department of the Treasury, Internal Revenue Service, Fresno, CA 93725.",
            ],
            note: "You can sign only if the client cannot: tick box 4 in Section F. Choose one way only. If a return could not be e-filed because of the theft, attach this form to the back of the paper return instead."),
        "f14039b": .init(
            .others("The person named in Section C signs, who acts for the business."),
            ["If it answers a letter, use the fax number or address in that letter.", "Otherwise fax it to 855-807-5720.", "Or mail it to Internal Revenue Service, Ogden, UT 84201."],
            note: "It needs a copy of an ID and of a paper of the business, from the list on the form."),
        "fss4": .init(
            .client, ["See first whether the client can get the number online, without this form: IRS.gov/EIN.", "Otherwise the fax number and address are in its instructions."],
            note: "To get the number for the client, you have to be named as the third party designee.", links: [about("ss-4")]),
        "fw7": .init(
            .others("The applicant signs, or a parent for a child."), ["It goes with the tax return and the identity papers, to the address in its instructions."], links: [about("w-7")]),
        "f3911": .init(
            .client, both: true, ink: .any,
            ["Fax it to the number the IRS gave you, or use its envelope.", "Otherwise mail it to the service center where the client would file a paper return."], links: [about("3911")]),

        "tx01-137": .init(
            .client, ["Send it to the Texas Comptroller, as the form says."],
            note: "The Comptroller takes it only within 12 months of the signature. This one is not for the IRS, so its rules on signatures are not those above."),
    ]
}

/// Whose signature it is, when somebody signs from a distance. Not needed by the IRS for clients he knows, and still a good idea.
/// irs.gov/tax-professionals/submit-forms-2848-and-8821-online, read on 2026-12-30: look at a photo ID, compare it with a picture they take or
/// on a video call, record name, number, address and date of birth, verify them with a second paper, and keep a record of the papers used.
public struct IdentityCheck: Codable, Sendable, Equatable {
    public enum Comparison: String, Codable, Sendable, CaseIterable {
        case videoCall = "video-call"
        case selfie
        case inPerson = "in-person"

        public var title: String {
            switch self {
            case .videoCall: "On a video call, such as FaceTime"
            case .selfie: "With a picture they took of themselves"
            case .inPerson: "In person"
            }
        }

        var words: String {
            switch self {
            case .videoCall: "on a video call"
            case .selfie: "with a picture they took"
            case .inPerson: "in person"
            }
        }
    }

    public var day: String
    /// Which one, never its number.
    public var photoId: String
    public var compared: Comparison
    public var secondPaper: String
    public var hasRecordedDetails: Bool

    public init(day: String, photoId: String, compared: Comparison, secondPaper: String, hasRecordedDetails: Bool) {
        self.day = day
        self.photoId = photoId
        self.compared = compared
        self.secondPaper = secondPaper
        self.hasRecordedDetails = hasRecordedDetails
    }

    public var isComplete: Bool { !photoId.isBlankText && !secondPaper.isBlankText && hasRecordedDetails }

    public var summary: String { "\(CaseDay.american(day)): \(photoId), compared \(compared.words). Name, number and address verified with: \(secondPaper)" }
}

extension PracticeRecords {
    public mutating func setIdentityCheck(_ check: IdentityCheck?, clientId: String) {
        guard var client = taxpayer(clientId) else { return }
        client.identityCheck = check
        save(client)
    }
}

/// Words to text to a client. No number is in them, and nothing about the case.
///
/// Blue messages between Apple devices are encrypted from end to end, and those with Android phones when they show a lock:
/// support.apple.com/en-us/104972, read on 2026-12-30.
public enum FormText {
    static let safety = "Send them only in this conversation, and only if your messages are blue or you see a lock and the word Encrypted. If they are green "
        + "without a lock, stop and call me."
    public static let messages = LawSource(
        label: "Messages: iMessage, RCS and SMS", title: "Which ones are encrypted", url: "https://support.apple.com/en-us/104972")

    /// What he does with what comes back.
    public static let receiving = [
        "In Messages, touch and hold the photo or PDF, tap Share, and choose Advocatra.",
        "Choose the client and the matter, and save it.",
        "Look at it here. Then delete the photo or PDF in Messages, and ask the client to do the same.",
    ]

    /// Nil when the client does not sign this one.
    public static func sign(_ form: String, client: String, isJoint: Bool, practitioner: String) -> String? {
        guard let handling = FormHandling.of(form) else { return nil }
        switch handling.signers {
        case .client, .clientOrYou: break
        case .you, .nobody, .others: return nil
        }
        let name = form == "f8821" ? "Form 8821" : FormPaper.form(form).name
        var steps = ["Open the PDF and read it. If something is wrong, tell me and do not sign."]
        let spouse = isJoint && handling.bothSpouses ? " Your spouse signs too." : ""
        if handling.ink == .any {
            steps.append("On an iPhone or iPad, tap the PDF, then Markup, and add your signature and today's date." + spouse + " Or print it and sign it in ink.")
            steps.append("Send it back to me here.")
        } else {
            steps.append("Print it. Sign and date it in ink on the signature line." + spouse)
            steps.append("Lay each signed page flat in good light and take a photo that shows all four corners.")
            steps.append("Send me the photos here, and keep the paper. I may need the paper itself.")
        }
        steps.append(safety)
        return """
            Hello \(client), please sign \(name) for me:

            \(numbered(steps))

            No printer? Tell me, and we will sign it together.

            \(practitioner)
            """
    }

    /// Asks for what the open matters need first. He changes the list before it goes.
    public static func documents(clientId: String, in records: PracticeRecords) -> String {
        let open = records.matters(taxpayerId: clientId).filter { $0.status != .closed }
        var needs: [String] = []
        if !records.hasSigned(.identification, taxpayerId: clientId) { needs.append("Your photo ID, front and back") }
        if open.contains(where: { $0.category == .returnPreparation }) { needs += ["Your W-2, 1099 and other income forms", "Last year's tax return"] }
        if open.contains(where: { $0.category != .returnPreparation }) { needs.append("All pages of the IRS letters you received") }
        if needs.isEmpty { needs = [""] }
        return """
            Hello \(records.taxpayer(clientId)?.name ?? ""), please send me:

            \(needs.map { "- " + $0 }.joined(separator: "\n"))

            How:
            \(numbered([
                "Lay each page flat in good light and take a photo that shows all four corners. If you have a PDF, send that.",
                safety,
            ]))

            \(records.practice.name)
            """
    }

    /// A letter or consent of the firm. The IRS does not get it, so a signature with Markup will do.
    public static func sign(paper: String, client: String, practitioner: String, hasSigned: Bool) -> String {
        """
        Hello \(client), please sign the \(paper.prefix(1).lowercased() + paper.dropFirst()) for me:\(hasSigned ? " I have already signed and dated my part." : "")

        \(numbered([
            "Open the PDF and read it. If something is wrong or not clear, tell me and do not sign.",
            "On an iPhone or iPad, tap the PDF, then Markup, and add your signature and today's date. Or print it, sign it in ink and take a photo of every page.",
            "Send it back to me here.",
            safety,
        ]))

        \(practitioner)
        """
    }

    private static func numbered(_ steps: [String]) -> String { steps.enumerated().map { "\($0 + 1). \($1)" }.joined(separator: "\n") }
}
