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

    public static func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.practice = practice
        try addServices(&records)
        try addClients(&records)
        try addMatters(&records)
        try addWork(&records)
        try addContacts(&records)
        addConcerns(&records)
        return records
    }

    public static func policies(for practice: PracticeProfile) -> PolicyBook {
        var book = PolicyBook()
        for question in PolicyKind.allCases.flatMap({ $0.questions(book) }) {
            book.answers[question] = PolicyKind.suggestion(for: question, practice: practice)
        }
        for question in PolicyKind.privacy.questions(book) { book.answers[question] = "tax software and secure email" }
        for kind in PolicyKind.allCases { book.done.formUnion(kind.safeguards(book).prefix(5)) }
        return book
    }

    private static func addConcerns(_ records: inout PracticeRecords) {
        var miles = Concern(
            id: "concern1", taxpayerId: featuredClientId, matterId: featuredMatterId, kind: .question, topic: .car,
            text: "The log shows 14,000 miles for work in 2023. The repair bills point to about 11,000 in all.", raisedOn: "2027-02-21",
            questions: [
                .init(question: "Is there a mileage log, and was it kept at the time?", answer: "A notebook, filled in every week."),
                .init(question: "How many miles were for work, and how many in all?", answer: ""),
            ])
        miles.steps = [ConcernStep.asked.rawValue: "2027-02-22"]
        records.save(miles)
        for (index, client) in records.taxpayers.enumerated() where index % 3 != 0 {
            records.mark(.noConflict, taxpayerId: client.id, on: "2027-01-05", id: "demo-duty-\(index)")
        }
        records.mark(.yearlyCheck, taxpayerId: nil, on: "2027-01-02", id: "demo-yearly")
    }

    private static func addContacts(_ records: inout PracticeRecords) throws {
        func add(
            _ id: String, _ method: CorrespondenceMethod, _ direction: CorrespondenceDirection, _ day: String, _ time: String,
            _ role: ContactRole?, _ party: String?, _ said: String, _ questions: [AskedQuestion] = [], isPrivate: Bool = false
        ) throws {
            records.save(
                try Correspondence(
                    id: id, matterId: featuredMatterId, direction: direction, method: method, date: day, summary: said, party: party,
                    taxpayerId: featuredClientId, time: time, role: role, questions: questions, isPrivate: isPrivate,
                    recordedAt: "\(day)T23:00:00Z"))
        }
        try add(
            "log1", .inPerson, .outbound, "2027-01-12", "10:00", .client, "Walter Hensley",
            "Went through the exam letter and what the examiner asks for.",
            [
                .init(question: "Did you keep a mileage log in 2023 and 2024?", answer: "Yes, a paper notebook for both years."),
                .init(question: "Was the car used for anything but work?", answer: "On weekends, about a quarter of the miles."),
            ])
        try add(
            "log2", .phone, .outbound, "2027-02-03", "14:20", .irs, "Examiner, ID 0000000",
            "Agreed that the office audit covers car expenses only. The appointment was moved by two weeks.")
        try add(
            "log3", .email, .inbound, "2027-02-20", "08:45", .client, "Walter Hensley",
            "Sends the bank statements for 2023. The ones for 2024 follow next week.")
        try add("log4", .note, .outbound, "2027-02-21", "09:10", nil, nil, "How to present the weekend miles.", isPrivate: true)
    }

    /// For looking at the study client's screens. It is not in the store pictures.
    public static func addStudyClient(to records: inout PracticeRecords) throws {
        records.save(try Taxpayer(id: "study", type: .individual, name: "Casey Invented", study: true))
        records.save(
            try Matter(
                id: "study-lien", taxpayerId: "study", category: .collection, matterType: "Lien exercise", status: .open,
                taxYears: [2022, 2023], openedDate: "2027-03-01"))
    }

    /// For looking at the screens of continuing education.
    public static var education: ContinuingEducation {
        let courses: [(String, String, CESubject, Int)] = [
            ("Representation Before Collection", "2025-06-12", .taxLaw, 16), ("Circular 230 in Practice", "2025-09-04", .ethics, 2),
            ("Partnership Basis", "2026-05-20", .taxLaw, 12), ("Conflicts of Interest", "2026-10-02", .ethics, 2),
            ("2027 Tax Law Update", "2027-01-14", .update, 4),
        ]
        return ContinuingEducation(
            enrolledOn: "2025-03-17", group: .zeroToThree,
            courses: courses.enumerated().map {
                CECourse(
                    id: "ce\($0.offset)", title: $0.element.0, provider: "Example CE Provider", day: $0.element.1,
                    subject: $0.element.2, hours: $0.element.3)
            }, ptinYears: [2026, 2027])
    }

    private static func addServices(_ records: inout PracticeRecords) throws {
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

    private static func addClients(_ records: inout PracticeRecords) throws {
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

    private static func addMatters(_ records: inout PracticeRecords) throws {
        let matters: [(String, String, MatterCategory, String, [Int], String, String)] = [
            ("walter-exam", "walter", .examination, "Office audit", [2023, 2024], "2027-01-05", "sent"),
            ("walter-1040", "walter", .returnPreparation, "Form 1040", [2026], "2027-02-01", "preparing"),
            ("maria-1040", "maria", .returnPreparation, "Form 1040", [2026], "2027-02-10", "documents"),
            ("priya-1040", "priya", .returnPreparation, "Form 1040 with Schedule C", [2026], "2027-02-03", "review"),
            ("bakery-1120", "bakery", .returnPreparation, "Form 1120-S", [2026], "2027-01-20", "signature"),
            ("rentals-1065", "rentals", .returnPreparation, "Form 1065", [2026], "2027-01-25", "preparing"),
            ("noah-1040", "noah", .returnPreparation, "Form 1040", [2026], "2027-02-02", "processing"),
            ("grace-cdp", "grace", .cdp, "Lien hearing", [2021, 2022], "2026-11-16", "preparing"),
            ("tomas-ia", "tomas", .collection, "Installment agreement", [2020, 2021, 2022], "2026-12-07", "installment"),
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
            var passed: [RoadmapStop] = []
            // An office audit has an appointment on its way.
            for id in (id == "walter-exam" ? ["office", "appointment"] : []) + [stop] {
                guard let to = Roadmap.stop(id, in: category) else { continue }
                passed += Roadmap.shortestWay(from: passed.last ?? stops[0], to: to, in: category).dropFirst()
            }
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

    private static func addWork(_ records: inout PracticeRecords) throws {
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
            form.clientMark = SignedMark(signature: scribble([1, 0.35, 0.3, 0.8, 0.35, 0.25, 0.4, 0.2]), day: "2027-01-05")
            form.practitionerMark = SignedMark(signature: scribble([0.95, 0.3, 0.4, 0.3, 0.9, 0.85, 0.3]), day: "2027-01-05")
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
            years: [2023, 2024], fee: fee.feeText, day: "2027-01-05", isPreparation: false)
    }

    /// Loops of uneven height that look like handwriting and are nobody's
    /// signature. Each number is how tall one letter is.
    public static func scribble(_ letters: [Double]) -> Signature {
        var points: [SignaturePoint] = []
        let width = 0.8 / Double(letters.count)
        for (index, height) in letters.enumerated() {
            let left = 0.08 + width * Double(index)
            // One loop: up along the right, back over the top, down to the line and on.
            let loop: [(Double, Double)] = [
                (0, 0), (0.45, 0.3), (0.85, 0.75), (0.8, 1), (0.55, 0.95), (0.42, 0.6), (0.45, 0.15), (0.65, -0.05), (1, 0),
            ]
            for step in 0..<(loop.count - 1) {
                for part in 0..<6 {
                    let t = Double(part) / 6
                    let (before, from) = (loop[max(step - 1, 0)], loop[step])
                    let (to, after) = (loop[step + 1], loop[min(step + 2, loop.count - 1)])
                    let x = curve(before.0, from.0, to.0, after.0, t)
                    let y = curve(before.1, from.1, to.1, after.1, t)
                    points.append(SignaturePoint(x: left + width * x, y: 0.2 - 0.16 * height * y))
                }
            }
        }
        return Signature(strokes: [points])
    }

    /// Catmull-Rom: a smooth way through four points.
    private static func curve(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ t: Double) -> Double {
        let square = (2 * a - 5 * b + 4 * c - d) * t * t
        let cube = (3 * b - a - 3 * c + d) * t * t * t
        return 0.5 * (2 * b + (c - a) * t + square + cube)
    }
}
#endif
