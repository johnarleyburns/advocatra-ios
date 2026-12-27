// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import AdvocatraCore

/// The audit of the app's roadmap against the IRS's own: Publication 5341, The Taxpayer Roadmap
/// (Rev. 3-2025), https://www.irs.gov/pub/irs-pdf/p5341.pdf. The lists were read off the map by hand.
/// docs/ROADMAP.md is the same audit for a person.
@Suite struct Publication5341Tests {
    static let stops: [String: [String]] = [
        "Tax Return Preparation": [
            "Taxpayer Receives and Gathers Tax Information", "Taxpayer Seeks Answers to Tax Questions", "IRS.gov",
            "IRS Tax Law Phone Line", "IRS Forms and Publications", "IRS Taxpayer Assistance Centers (TACs)",
            "Tax Return Preparers", "Tax Software", "Can Taxpayer File Return by Deadline",
            "Taxpayer Files Extension for More Time", "Does Taxpayer Owe",
            "Taxpayer Estimates Tax Due and Submits Payment", "Taxpayer Prepares Return", "Paid Return Preparer",
            "Commercial Tax Software", "Free File/Free File Fillable Forms", "VITA/TCE", "File Electronically or Paper",
            "Taxpayer e-Files Return", "Return Passes Filters", "Return Rejected",
            "Taxpayer Addresses e-File Errors and Refiles", "Taxpayer Files Return on Paper", "Taxpayer Mails Return",
        ],
        "Tax Return Processing": [
            "Processing Station", "Balance Due Return", "Refund Claim", "ID Theft Filters", "No ID Theft Filters",
            "Identity Verified", "Return Processing Stopped, Notice Issued", "Were Errors Found on Return",
            "IRS Corrects Errors and Posts Return", "IRS Issues Math Error Notice", "IRS Posts Return",
            "Return Reviewed by IRS for Questionable Refundable Credits", "Did Questioned Credits Get Verified",
            "90-Day Notice of Deficiency", "Account Adjusted", "Were Wages and Withholding Verified",
            "Notice of Claim Disallowance", "Assessment Station", "Refund Due to Taxpayer", "IRS Offsets for IRS Debts",
            "BFS Offsets for Non-Tax Debts", "Refund, If Any, Issued to Taxpayer", "Balance Due to IRS by Taxpayer",
            "Does Taxpayer Pay Balance Due", "No Refund or No Balance Due", "No Further Action",
        ],
        "Math Error Notice": [
            "Math Error Notice", "Taxpayer Agrees With Adjustment", "Taxpayer Requests Abatement Within 60 Days",
            "Adjustment Remains in Place", "Adjustment Abated",
        ],
        "Exam": [
            "Screening Station", "Correspondence Exam", "Office Exam", "Field Exam",
            "Initial Contact Combined With 30-Day Letter and Report", "Letter Notifying Taxpayer of Audit",
            "Appointment Scheduled", "Appointment Confirmation", "Taxpayer Provides Documentation",
            "Documentation Fully or Partially Accepted", "IRS Fully Accepts Taxpayer Documentation", "No Change in Tax",
            "Audit Report/Letter Giving Taxpayer 30 Days to Respond", "Taxpayer Agrees With Proposed Changes",
            "Payment Options", "Taxpayer Requests Appeals Conference", "90-Day Notice of Deficiency",
            "Taxpayer Timely Petitions Tax Court",
        ],
        "Exam Alternatives": [
            "Taxpayer Disagrees With Assessment", "Tax Is Paid", "Claim for Refund", "Innocent Spouse Claim",
            "Tax Is Not Paid", "Audit Reconsideration", "Offer in Compromise (Doubt As to Liability)",
        ],
        "Collection": [
            "Notice of Tax Due and Demand for Payment", "Balance Paid", "Taxpayer Requests Refund", "Case Closed",
            "Taxpayer Disagrees With Assessed Amount", "IRS Sends Taxpayer Collection Notices",
            "Taxpayer Calls IRS to Discuss Collection Alternatives", "Sorting Station", "Automated Collection System",
            "Field Collection", "Case Waiting for Assignment (Queue)", "Case Not Assigned (Shelved)",
            "Refund From Another Year Applied to Debt", "Notice of Federal Tax Lien Filed",
            "Notice of Lien Filed and Right to CDP Hearing", "Notice of Intent to Levy and Right to CDP Hearing",
            "Taxpayer Requests CDP, Equivalent Hearing or CAP", "Collection Station", "Levy/Seizure of Assets",
            "Taxpayer Requests Collection Appeals Program", "Lien Enforcement", "Government Files Suit in Court",
            "Reduce Assessment to Judgment", "Foreclosure of Tax Lien", "Action to Enforce Levy",
        ],
        "Private Debt Collection": [
            "Private Debt Collection", "Full Payment", "Installment Agreement (Private)",
            "Case Returns to IRS or IRS Recalls Case",
        ],
        "Collection Alternatives": [
            "Collection Alternatives Station", "Levy Relief", "Wrongful Levy", "Levy Release (With Economic Hardship)",
            "Return of Levy Proceeds", "Installment Agreement", "Partial Pay Installment Agreement",
            "Currently Not Collectible", "Bankruptcy (Insolvency)", "Pay Tax Due in Full", "Offer in Compromise",
            "Doubt As to Liability", "Doubt As to Collectability", "Effective Tax Administration", "Lien Relief",
            "Withdrawal of Notice of Federal Tax Lien", "Lien Discharge", "Lien Subordination", "Lien Release",
        ],
        "Appeals": [
            "Appeal Station", "Taxpayer Protests 30-Day Letter", "Face-to-Face or Telephone Conference",
            "Hazards of Litigation", "Appeals Agrees With Taxpayer", "Taxpayer Agrees With Appeals", "Tax Assessed",
            "No Agreement or Partial Agreement", "90-Day Notice of Deficiency", "Taxpayer Timely Petitions",
            "Settlement With Reservations", "Taxpayer Appeals Refund Claim Denial", "Appeals Considers Refund Claim",
            "Notice of Partial or Full Claim Disallowance", "Taxpayer Files Complaint in Court",
            "Taxpayer Files CAP Request", "Appeals Conference", "Appeals Determination",
            "Taxpayer Files CDP Request Within 30 Days", "Taxpayer Files Equivalent Hearing Request Within 1 Year",
            "CDP: Appeals Considers", "CDP Determination Letter", "Equivalent Hearing Letter",
            "CDP: Appeals Agrees With Taxpayer", "CDP: Appeals Does Not Agree With Taxpayer",
            "Taxpayer Files Petition Within 30 Days of CDP Determination",
        ],
        "Litigation": [
            "Litigation Station", "90-Day Notice of Deficiency", "General Claims Taxpayer Can Bring",
            "Taxpayer Files Tax Court Petition", "Previous IRS Appeal", "Appeals Consideration", "Case Settled",
            "Taxpayer Owes Tax", "Tax Court Decision", "Refund Claim Disallowed or 6 Months Since Filed",
            "Taxpayer Files Complaint in Court", "Taxpayer Files for Bankruptcy in Federal Court",
            "Federal Court Decision", "Taxpayer Owes Tax and Does Not Appeal",
            "Taxpayer Prevails and Government Does Not Appeal", "Taxpayer or Government Appeals",
            "Federal Appeals Court", "Federal Appeals Court Decision", "United States Supreme Court",
        ],
    ]

    /// Places where a taxpayer without a practitioner goes for help.
    static let leftOut: Set<String> = [
        "IRS.gov", "IRS Tax Law Phone Line", "IRS Taxpayer Assistance Centers (TACs)",
        "Free File/Free File Fillable Forms", "VITA/TCE",
    ]

    /// Every notice, letter and form that the map prints beside a stop.
    static let letters = [
        "Letter 12C", "Letter 5216C", "CP11", "CP12", "Letter 4800C", "Letter 3219C", "CP05A", "CP49", "Letter 566B",
        "Letter 566S", "Letter 2202", "Letter 2205-A", "Letter 692", "Letter 1020(DO)", "Letter 3402", "Letter 525",
        "Letter 915", "Letter 3219", "Letter 531", "CP14", "CP501", "CP503", "CP504", "CP504B", "Letter 3172",
        "Letter 1058", "Letter 5972C", "LT16", "CP521", "CP523", "Letter 5157", "Letter 3324", "Letter 965", "Letter 966",
        "Letter 5248", "Letter 913", "Letter 894", "Letter 1278", "Letter 2682", "Letter 1277", "Letter 5100",
        "Letter 3171", "Letter 3886", "Letter 3177", "Letter 4052", "Letter 2272C", "Letter 5259", "Letter 2975",
        "Letter 5603", "Letter 4205", "Letter 4027", "Letter 4711", "Letter 3975", "Letter 4837", "Letter 3193",
        "Letter 3210", "Form 12256", "Form 12257", "Letter 3288", "Letter 970", "Letter 105C",
    ]

    /// What the online version adds: https://www.taxpayeradvocate.irs.gov/get-help/roadmap/ (2026-12-27).
    static let lettersOnline = [
        "CP01A", "CP05", "CP06", "CP14H", "CP14I", "CP16", "CP21A", "CP21B", "CP22A", "CP23", "CP24", "CP39", "CP40",
        "CP60", "CP62", "CP71C", "CP75", "CP2000", "CP2501", "CP3219A", "LT11", "Letter 106C", "Letter 1802C",
        "Letter 2202-B", "Letter 3573", "Letter 3820", "Letter 3846", "Letter 4380", "Letter 4381", "Letter 4383",
        "Letter 4388", "Letter 4389", "Letter 4390", "Letter 4439", "Letter 4440", "Letter 4993", "Letter 5071C",
        "Letter 5145", "Letter 5747C", "Form 668(Y)(c)", "Form 12153",
    ]

    private var all: [RoadmapStop] { MatterCategory.allCases.flatMap { Roadmap.stops(for: $0) } }

    @Test func everyStopOfTheMapIsInTheAppOrLeftOutOnPurpose() {
        let covered = Set(all.flatMap(\.onMap))
        let wanted = Set(Self.stops.values.flatMap { $0 })
        #expect(wanted.subtracting(covered).subtracting(Self.leftOut).sorted() == [])
        #expect(covered.subtracting(wanted).sorted() == [], "a name that is not on the map")
        #expect(covered.isDisjoint(with: Self.leftOut))
    }

    @Test func everyLetterOfTheMapIsInTheApp() {
        let known = Set(all.flatMap(\.letters))
        #expect((Self.letters + Self.lettersOnline).filter { !known.contains($0) } == [])
    }
}
