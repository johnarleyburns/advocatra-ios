// SPDX-License-Identifier: AGPL-3.0-only
//
// The IRS forms whose blanks the app carries, unchanged, from
// https://www.irs.gov/pub/irs-pdf/ID.pdf, fetched 2026-12-26. Works of the US
// government have no copyright. Each purpose was read in the form itself. State
// forms come unchanged from the state's own site, named with each.

public struct FormInfo: Sendable, Equatable, Identifiable {
    public enum Topic: String, Sendable, CaseIterable {
        case collection = "Collection and payment plans"
        case offers = "Offers in compromise"
        case appeals = "Appeals and hearings"
        case relief = "Relief and advocacy"
        case season = "Tax returns"
        case records = "Records, refunds and identity"
        case states = "States"
    }

    /// The file name on irs.gov and in Resources, without its ending.
    public let id: String
    public let number: String
    public let title: String
    public let topic: Topic
    public let use: String
    /// Nil for the IRS.
    public let state: String?
    public let source: String

    init(
        _ id: String, _ number: String, _ title: String, _ topic: Topic, _ use: String, state: String? = nil,
        source: String? = nil
    ) {
        self.id = id
        self.number = number
        self.title = title
        self.topic = topic
        self.use = use
        self.state = state
        self.source = source ?? "https://www.irs.gov/pub/irs-pdf/\(id).pdf"
    }

    /// "Form 9465" or "Texas Form 01-137"
    public var name: String { (state.map { "\($0) " } ?? "") + "Form \(number)" }
}

public enum FormCatalog {
    public static func form(_ id: String) -> FormInfo? { all.first { $0.id == id } }

    /// Every word has to be in the number, the title or the purpose.
    public static func matching(_ text: String) -> [FormInfo] {
        let words = text.lowercased().split(whereSeparator: \.isWhitespace)
        return all.filter { form in
            let searched = "\(form.name) \(form.title) \(form.use)".lowercased()
            return words.allSatisfy { searched.contains($0) }
        }
    }

    public static let all: [FormInfo] = [
        .init(
            "f433f", "433-F", "Collection Information Statement", .collection,
            "Income, expenses, property and debts, for the automated collection office"),
        .init(
            "f433a", "433-A", "Collection Information Statement for Wage Earners and Self-Employed Individuals", .collection,
            "Full financial statement of a person, for a revenue officer"),
        .init(
            "f433b", "433-B", "Collection Information Statement for Businesses", .collection,
            "Full financial statement of a business, for a revenue officer"),
        .init(
            "f9465", "9465", "Long-Term Payment Plan Request", .collection,
            "Asks to pay a balance over time (installment agreement)"),
        .init(
            "f433d", "433-D", "Installment Agreement", .collection,
            "Payment plan terms, with direct debit from a bank account"),
        .init(
            "f2159", "2159", "Payroll Deduction Agreement", .collection,
            "Payment plan taken from wages by the employer"),
        .init(
            "f13844", "13844", "Application for Reduced User Fee for Installment Agreements", .collection,
            "Lower payment plan fee for a low income"),
        .init(
            "f1127", "1127", "Application for Extension of Time for Payment of Tax Due to Undue Hardship", .collection,
            "More time to pay when paying now would be a hardship"),
        .init(
            "f12277", "12277", "Application for Withdrawal of Filed Form 668(Y), Notice of Federal Tax Lien", .collection,
            "Takes back the public notice of a lien"),
        .init(
            "f14134", "14134", "Application for Certificate of Subordination of Federal Tax Lien", .collection,
            "Lets another lender come before the lien"),
        .init(
            "f14135", "14135", "Application for Certificate of Discharge of Property from Federal Tax Lien", .collection,
            "Frees one property from the lien, such as for a sale"),
        .init(
            "f656", "656", "Offer in Compromise", .offers,
            "Offers less than is owed, because it cannot be paid in full"),
        .init(
            "f433aoi", "433-A (OIC)", "Collection Information Statement for Wage Earners and Self-Employed Individuals", .offers,
            "Financial statement of a person, with an offer"),
        .init(
            "f433boi", "433-B (OIC)", "Collection Information Statement for Businesses", .offers,
            "Financial statement of a business, with an offer"),
        .init(
            "f656ppv", "656-PPV", "Offer in Compromise, Periodic Payment Voucher", .offers,
            "Goes with each payment while an offer is considered"),
        .init(
            "f656l", "656-L", "Offer in Compromise, Doubt as to Liability", .offers,
            "Offers less because the tax itself is in dispute"),
        .init(
            "f13711", "13711", "Request for Appeal of Offer in Compromise", .appeals,
            "Appeals a rejected offer"),
        .init(
            "f12153", "12153", "Request for a Collection Due Process or Equivalent Hearing", .appeals,
            "Asks for a hearing after a lien or levy notice"),
        .init(
            "f12256", "12256", "Withdrawal of Request for Collection Due Process or Equivalent Hearing", .appeals,
            "Takes back a hearing request"),
        .init(
            "f9423", "9423", "Collection Appeal Request", .appeals,
            "Appeals a lien, levy, seizure or payment plan decision"),
        .init(
            "f12203", "12203", "Request for Appeals Review", .appeals,
            "Small case request after an audit"),
        .init(
            "f12661", "12661", "Disputed Issue Verification", .appeals,
            "Lists the audit changes in dispute, with the reasons"),
        .init(
            "f911", "911", "Request for Taxpayer Advocate Service Assistance", .relief,
            "Help from the Taxpayer Advocate in hardship or when the IRS does not act"),
        .init(
            "f843", "843", "Claim for Refund and Request for Abatement", .relief,
            "Asks to remove or refund penalties, interest and some taxes"),
        .init(
            "f8857", "8857", "Request for Innocent Spouse Relief", .relief,
            "Relief from tax on a joint return caused by the other spouse"),
        .init(
            "f12507", "12507", "Innocent Spouse Statement", .relief,
            "More facts for an innocent spouse request"),
        .init(
            "f12508", "12508", "Questionnaire for Non-Requesting Spouse", .relief,
            "The other spouse's side of an innocent spouse request"),
        .init(
            "f8379", "8379", "Injured Spouse Allocation", .relief,
            "Gets back a spouse's share of a refund taken for the other's debt"),
        .init(
            "f4868", "4868", "Application for Automatic Extension of Time To File U.S. Individual Income Tax Return", .season,
            "Extension for a person"),
        .init(
            "f7004", "7004", "Application for Automatic Extension of Time To File Certain Business Returns", .season,
            "Extension for a business"),
        .init(
            "f8879", "8879", "IRS e-file Signature Authorization", .season,
            "The client allows the return to be e-filed"),
        .init(
            "f8867", "8867", "Paid Preparer's Due Diligence Checklist", .season,
            "For EIC, child credits, AOTC and head of household"),
        .init(
            "f8332", "8332", "Release/Revocation of Release of Claim to Exemption for Child by Custodial Parent", .season,
            "Lets the other parent claim a child"),
        .init(
            "f8275", "8275", "Disclosure Statement", .season,
            "Discloses a position taken on a return"),
        .init(
            "f8948", "8948", "Preparer Explanation for Not Filing Electronically", .season,
            "Why a return goes on paper"),
        .init(
            "f4852", "4852", "Substitute for Form W-2 or Form 1099-R", .season,
            "When an employer or payer sends none, or a wrong one"),
        .init(
            "f1310", "1310", "Statement of Person Claiming Refund Due a Deceased Taxpayer", .season,
            "Refund for someone who has died"),
        .init(
            "f4506t", "4506-T", "Request for Transcript of Tax Return", .records,
            "Return and wage records from the IRS"),
        .init(
            "f3911", "3911", "Taxpayer Statement Regarding Refund", .records,
            "Traces a missing refund"),
        .init(
            "f8822", "8822", "Change of Address", .records,
            "New home address"),
        .init(
            "f8822b", "8822-B", "Change of Address or Responsible Party, Business", .records,
            "New business address or responsible party"),
        .init(
            "f56", "56", "Notice Concerning Fiduciary Relationship", .records,
            "An executor, trustee or guardian acts for the taxpayer"),
        .init(
            "f14039", "14039", "Identity Theft Affidavit", .records,
            "Someone used a person's tax number"),
        .init(
            "f14039b", "14039-B", "Business Identity Theft Affidavit", .records,
            "Someone used a business's tax number"),
        .init(
            "fss4", "SS-4", "Application for Employer Identification Number", .records,
            "New EIN"),
        .init(
            "fw7", "W-7", "Application for IRS Individual Taxpayer Identification Number", .records,
            "New or renewed ITIN"),
        .init(
            "tx01-137", "01-137", "Limited Power of Attorney", .states,
            "Lets you represent a client before the Texas Comptroller", state: "Texas",
            source: "https://comptroller.texas.gov/forms/01-137.pdf"),
    ]
}
