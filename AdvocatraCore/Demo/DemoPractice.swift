// SPDX-License-Identifier: AGPL-3.0-only
//
// An invented practice for the App Store screenshots and the website. Debug
// builds only: none of this is in the app that people install. Every person,
// company and number is made up, and the numbers are ones that cannot exist.
#if DEBUG
public enum DemoPractice {
    /// A Monday in the middle of filing season.
    public static let today = "2027-03-08"
    public static let featuredClientId = "walter"
    public static let featuredMatterId = "walter-exam"
    public static let featuredAgreementId = "walter-fee"
    public static let featuredInvoiceId = "walter-invoice"

    public static let practice = PracticeProfile(
        name: "Jordan Ellis", firmName: "Demo Tax Practice", address: "100 Example Street, Suite 4\nAustin, TX 78701",
        phone: "512-555-0142", fax: "512-555-0143", email: "jordan@example.com", cafNumber: "0000-00000R",
        ptin: "P00000000", designation: .attorney, jurisdiction: "TX", licenseNumber: "00000000",
        zelle: "pay@example.com", paymentNote: "Cash and checks payable to Demo Tax Practice are welcome too.")

    public static func records() throws -> VaultRecords {
        var records = VaultRecords.empty
        records.practice = practice
        try addServices(&records)
        try addClients(&records)
        try addMatters(&records)
        try addWork(&records)
        return records
    }

    private static func addServices(_ records: inout VaultRecords) throws {
        let services: [(String, String, ServicePricing, Int)] = [
            ("s1", "Form 1040, simple return", .flat, 25_000),
            ("s2", "Form 1040 with Schedule C", .flat, 47_500),
            ("s3", "Form 1120-S or 1065", .flat, 95_000),
            ("s4", "Penalty relief request", .flat, 60_000),
            ("s5", "Installment agreement", .flat, 85_000),
            ("s6", "IRS examination", .hourly, 27_500),
            ("s7", "Tax Court case", .hourly, 32_500),
        ]
        for (id, name, pricing, cents) in services {
            try records.save(Service(id: id, name: name, pricing: pricing, amountCents: cents), today: "2027-01-04")
        }
    }

    private static func addClients(_ records: inout VaultRecords) throws {
        let people: [(String, TaxpayerType, String, String, String)] = [
            ("walter", .individual, "Walter Hensley", "000124417", "0110"),
            ("maria", .individual, "Maria Castellan", "000235528", "0111"),
            ("priya", .individual, "Priya Ramanath", "000346639", "0112"),
            ("bakery", .business, "Sample Street Bakery LLC", "001457740", "0113"),
            ("rentals", .business, "Example Lane Rentals LLC", "001568851", "0114"),
            ("grace", .individual, "Grace Okonedo", "000679962", "0115"),
            ("tomas", .individual, "Tomas Lindgren", "000781073", "0116"),
            ("elena", .individual, "Elena Vasquero", "000892184", "0117"),
            ("sam", .individual, "Sam Whitlock", "000903295", "0118"),
            ("noah", .individual, "Noah Kimball", "000114306", "0119"),
            ("ruth", .individual, "Ruth Abernall", "000225417", "0120"),
        ]
        for (id, type, name, number, phone) in people {
            records.save(
                try Taxpayer(
                    id: id, type: type, name: name, taxpayerIdNumber: number,
                    address: "\(phone.dropFirst()) Sample Avenue\nAustin, TX 78701", phones: ["512-555-\(phone)"],
                    emails: ["\(id)@example.com"]))
        }
    }

    private static func addMatters(_ records: inout VaultRecords) throws {
        let matters: [(String, String, MatterCategory, String, [Int], String, String)] = [
            ("walter-exam", "walter", .examination, "Office audit", [2023, 2024], "2027-01-05", "sent"),
            ("walter-1040", "walter", .returnPreparation, "Form 1040", [2026], "2027-02-01", "preparing"),
            ("maria-1040", "maria", .returnPreparation, "Form 1040", [2026], "2027-02-10", "documents"),
            ("priya-1040", "priya", .returnPreparation, "Form 1040 with Schedule C", [2026], "2027-02-03", "review"),
            ("bakery-1120", "bakery", .returnPreparation, "Form 1120-S", [2026], "2027-01-20", "signature"),
            ("rentals-1065", "rentals", .returnPreparation, "Form 1065", [2026], "2027-01-25", "preparing"),
            ("noah-1040", "noah", .returnPreparation, "Form 1040", [2026], "2027-02-02", "filed"),
            ("grace-cdp", "grace", .cdp, "Lien hearing", [2021, 2022], "2026-11-16", "preparing"),
            ("tomas-ia", "tomas", .collection, "Installment agreement", [2020, 2021, 2022], "2026-12-07", "submitted"),
            ("elena-court", "elena", .taxCourt, "Deficiency case", [2022], "2026-09-14", "appeals"),
            ("sam-penalty", "sam", .penalties, "Late filing penalty", [2024], "2027-01-18", "drafting"),
            ("ruth-1040", "ruth", .returnPreparation, "Form 1040", [2025], "2026-10-05", "done"),
        ]
        for (id, client, category, title, years, opened, stop) in matters {
            records.save(
                try Matter(
                    id: id, taxpayerId: client, category: category, matterType: title, status: .open, taxYears: years,
                    openedDate: opened,
                    taxCourtDetails: category == .taxCourt ? TaxCourtDetails(docketNumber: "00000-26") : nil))
            // The history shows how each matter got to where it is.
            let stops = Roadmap.stops(for: category)
            let passed = stops.prefix { $0.id != stop }.dropFirst() + stops.filter { $0.id == stop }
            for (index, next) in passed.enumerated() {
                let day = index < 9 ? "0\(index + 1)" : "\(index + 1)"
                records.move(
                    matterId: id, to: next, entryId: "\(id)-\(next.id)", at: "2027-02-\(day)T15:00:00Z")
            }
        }
        let tasks: [(String, String, String?)] = [
            ("walter-exam", "Call the examiner about the mileage log", "2027-03-10"),
            ("bakery-1120", "Get the signature, then file Form 1120-S", "2027-03-15"),
            ("rentals-1065", "Finish Form 1065", "2027-03-15"),
            ("grace-cdp", "Send the hearing exhibits", "2027-03-18"),
            ("sam-penalty", "Mail the penalty relief request", "2027-03-24"),
            ("walter-exam", "Reply to the document request", "2027-04-02"),
            ("elena-court", "Exchange settlement figures", "2027-04-12"),
            ("maria-1040", "Ask for the missing 1099", nil),
        ]
        for (index, task) in tasks.enumerated() {
            records.save(try CaseTask(id: "k\(index)", matterId: task.0, title: task.1, dueDate: task.2, status: .open))
        }
    }

    private static func addWork(_ records: inout VaultRecords) throws {
        func agree(
            _ id: String, _ client: String, _ matter: String, _ title: String, _ service: String,
            _ pricing: EngagementPricingType, _ cents: Int
        ) throws {
            records.save(
                try Engagement(
                    id: id, taxpayerId: client, matterId: matter, description: title, services: [service],
                    pricingType: pricing, committedAmountCents: pricing == .flat ? cents : nil,
                    hourlyRateCentsPerHour: pricing == .hourly ? cents : nil, status: .active, createdAt: "2027-01-05"))
        }
        try agree("walter-fee", "walter", "walter-exam", "Office audit, 2023 and 2024", "IRS examination", .hourly, 27_500)
        try agree("bakery-fee", "bakery", "bakery-1120", "2026 Form 1120-S", "Form 1120-S or 1065", .flat, 95_000)
        try agree("noah-fee", "noah", "noah-1040", "2026 Form 1040", "Form 1040, simple return", .flat, 25_000)
        try agree("tomas-fee", "tomas", "tomas-ia", "Installment agreement", "Installment agreement", .flat, 85_000)
        try agree("elena-fee", "elena", "elena-court", "Deficiency case, 2022", "Tax Court case", .hourly, 32_500)
        try agree("grace-fee", "grace", "grace-cdp", "Lien hearing", "Collection hearing", .proBono, 0)

        func work(_ agreement: String, _ day: String, _ hours: Double, _ text: String) throws {
            records.save(
                try TimeEntry(
                    id: "\(agreement)-\(day)", engagementId: agreement, date: day, durationHours: hours, description: text,
                    rateAtEntryCentsPerHour: records.engagement(agreement)?.hourlyRateCentsPerHour ?? 0))
        }
        try work("walter-fee", "2027-01-12", 1.5, "Reviewed the exam letter and planned the response")
        try work("walter-fee", "2027-01-20", 2.25, "Went through 2023 bank statements and receipts")
        try work("walter-fee", "2027-02-03", 1, "Called the examiner and agreed on the scope")
        _ = try records.issueInvoice(engagementId: "noah-fee", id: "noah-invoice", on: "2027-02-12", due: "2027-03-14")
        _ = try records.issueInvoice(engagementId: "tomas-fee", id: "tomas-invoice", on: "2027-02-15", due: "2027-03-17")
        _ = try records.issueInvoice(
            engagementId: "walter-fee", id: featuredInvoiceId, on: "2027-02-16", due: "2027-03-18")
        try work("elena-fee", "2027-02-25", 3, "Prepared for the settlement conference")
        _ = try records.issueInvoice(engagementId: "elena-fee", id: "elena-invoice", on: "2027-03-01", due: "2027-03-31")
        try work("walter-fee", "2027-02-24", 1.75, "Prepared the 2024 mileage log and receipts")
        try work("walter-fee", "2027-03-04", 0.5, "Sent the records and confirmed receipt")
        try work("grace-fee", "2027-02-18", 2, "Met with Grace and gathered hardship records")
        try work("grace-fee", "2027-03-02", 1.5, "Drafted the hearing statement")

        try records.add(
            Payment(id: "p1", invoiceId: "noah-invoice", date: "2027-02-14", amountCents: 25_000, method: .zelle))
        try records.add(
            Payment(id: "p2", invoiceId: "tomas-invoice", date: "2027-02-20", amountCents: 40_000, method: .cash))
        try records.add(
            Payment(id: "p3", invoiceId: featuredInvoiceId, date: "2027-02-22", amountCents: 65_000, method: .zelle))
    }

    // MARK: Papers of the featured client

    public static func authorization(signed: Bool) throws -> AuthorizationForm {
        let records = try records()
        guard let client = records.taxpayer(featuredClientId) else {
            throw CaseValidationError.invalidField("demo", "has no featured client")
        }
        var form = AuthorizationForm(
            kind: .form2848, client: client, practice: practice,
            lines: [.suggested(for: records.matter(featuredMatterId)), .civilPenalty(years: [2023, 2024])])
        if signed {
            form.clientMark = SignedMark(signature: scribble(waves: 7, slant: 0.02), day: "2027-01-05")
            form.practitionerMark = SignedMark(signature: scribble(waves: 5, slant: -0.03), day: "2027-01-05")
        }
        return form
    }

    public static func letter() throws -> EngagementLetter {
        let records = try records()
        guard let client = records.taxpayer(featuredClientId), let fee = records.engagement(featuredAgreementId) else {
            throw CaseValidationError.invalidField("demo", "has no featured client")
        }
        return EngagementLetter(
            template: EngagementLetter.starterTemplate, client: client, practice: practice,
            services: "Represent you before the IRS in the office audit of your 2023 and 2024 income tax returns.",
            years: [2023, 2024], fee: fee.feeText, day: "2027-01-05")
    }

    /// A line that looks like handwriting and is nobody's signature.
    public static func scribble(waves: Double, slant: Double) -> Signature {
        let points = (0...120).map { step -> SignaturePoint in
            let t = Double(step) / 120
            // A triangle wave bent into loops; Core has no trigonometry on every platform.
            let phase = (t * waves).truncatingRemainder(dividingBy: 1)
            let wave = phase < 0.5 ? phase * 4 - 1 : 3 - phase * 4
            let bend = wave * (1.5 - 0.5 * wave * wave)
            return SignaturePoint(
                x: 0.08 + 0.75 * t + 0.035 * (phase - 0.5), y: 0.16 + slant * t - 0.06 * bend * (1 - 0.65 * t))
        }
        return Signature(strokes: [points])
    }
}
#endif
