// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing
@testable import AdvocatraCore

/// What two independent reviews found on 2027-01-01, each checked against the code or the official source before it was changed.
struct IndependentAuditTests {
    private func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.practice.name = "Jo Practitioner"
        records.save(try Taxpayer(id: "a", type: .individual, name: "Ada Example", address: "12 Sample Street\nHouston, TX"))
        records.save(try Taxpayer(id: "b", type: .individual, name: "Tom Riddlemore"))
        records.save(try Taxpayer(id: "c", type: .business, name: "Sample Bakery LLC"))
        var study = try Taxpayer(id: "s", type: .individual, name: "Study Person")
        study.study = true
        records.save(study)
        records.save(try Matter(id: "m", taxpayerId: "a", category: .collection, matterType: "Balance due", status: .open, openedDate: "2027-01-05", notes: "Secret plan"))
        func paper(_ id: String, _ client: String, _ ref: String, isPrivate: Bool? = nil) -> CaseDocument {
            CaseDocument(
                id: id, taxpayerId: client, matterId: client == "a" ? "m" : nil, type: .other, description: "Paper \(id)", fileRef: ref,
                uploadedAt: "2027-01-06T10:00:00Z", isPrivate: isPrivate)
        }
        records.documents = [
            paper("open", "a", String(repeating: "1", count: 64)), paper("private", "a", String(repeating: "2", count: 64), isPrivate: true),
            paper("study", "s", String(repeating: "3", count: 64)),
        ]
        return records
    }

    // MARK: The firm's folder

    @Test func theFirmSeesClientFoldersAndNothingPrivate() throws {
        let records = try records()
        let papers = ClientFolders.firmPapers(in: records)
        #expect(Set(papers.values) == [String(repeating: "1", count: 64)])
        #expect(papers.keys.allSatisfy { $0.hasPrefix("Clients/Ada Example/") })
        let texts = ClientFolders.firmTexts(in: records, calendar: Calendar(identifier: .gregorian))
        #expect(texts.keys.sorted() == ["Clients/Ada Example/Record.txt", "Clients/Sample Bakery LLC/Record.txt", "Clients/Tom Riddlemore/Record.txt", "Read Me.txt"])
        #expect(!texts.values.joined().contains("Secret plan"))
        #expect(!(texts["Read Me.txt"] ?? "").contains("Advocatra Records"))
    }

    /// What becomes private leaves the firm's folder with the next backup.
    @Test func whatBecomesPrivateIsTakenOut() throws {
        var records = try records()
        var state = ClientFolders()
        for case let .write(path, ref) in state.changes(to: ClientFolders.firmPapers(in: records), keptDays: []) { state.wrote(path, at: path, ref: ref, size: 1) }
        records.documents[0].isPrivate = true
        let changes = state.changes(to: ClientFolders.firmPapers(in: records), keptDays: [])
        #expect(changes.count == 1)
        guard case .remove = changes.first else { return #expect(Bool(false), "not removed") }
    }

    @Test func thePlanRemembersTheFirmWhenItsLockChanges() throws {
        var plan = BackupPlan(mark: Data([1]), folder: "Firm", key: nil)
        plan.sharesWithFirm = true
        #expect(plan.locked(with: "k").sharesWithFirm == true)
        let old = try JSONDecoder().decode(BackupPlan.self, from: Data(#"{"mark":"AQ==","folder":"F","isLocked":false,"days":[]}"#.utf8))
        #expect(old.sharesWithFirm == nil)
    }

    @Test func theReadMeSaysThatTheRecordsAreForNobodyElse() throws {
        let text = ClientFolders.texts(in: try records(), calendar: Calendar(identifier: .gregorian))["Read Me.txt"] ?? ""
        #expect(text.contains("Do not share Advocatra Records"))
    }

    // MARK: What leaves the app

    @Test func aPrivatePaperNeverGetsIntoABinderForOthers() throws {
        var options = BinderOptions(audience: .outside, matterId: nil)
        options.documentIds = ["open", "private"]
        #expect(Binder.documents(clientId: "a", options: options, in: try records()).map(\.id) == ["open"])
        options.audience = .ownFile
        #expect(Binder.documents(clientId: "a", options: options, in: try records()).count == 2)
    }

    @Test func tasksGoToAnAssistantOnlyWithTheNotes() throws {
        var records = try records()
        records.save(try CaseTask(id: "k", matterId: "m", title: "Ask about the boat", dueDate: nil, status: .open))
        func brief(_ notes: Bool) -> String? { MatterBrief.text(matterId: "m", question: "What next?", includesNotes: notes, in: records, today: "2027-01-10") }
        #expect(brief(false)?.contains("boat") == false)
        #expect(brief(true)?.contains("Ask about the boat") == true)
    }

    @Test(arguments: [
        "900/70/0001", "900\u{2013}70\u{2013}0001", "900 - 70 - 0001", "9007 00001", "900 70 0001", "90\u{2013}7000001", "3/14/1962", "03-14-1962", "March 14, 1962",
        "Riddlemore", "Sample Bakery", "12 Sample St",
    ])
    func whatSaysWhoItIsIsTakenOut(secret: String) throws {
        let brief = MatterBrief.text(matterId: "m", question: "About \(secret) please", includesNotes: false, in: try records(), today: "2027-01-10") ?? ""
        #expect(!brief.contains(secret), "\(brief.prefix(80))")
    }

    @Test func datesAndYearsOfTheCaseStay() throws {
        let brief = MatterBrief.text(matterId: "m", question: "Letter of 12/15/2026 for 2009, owes 4,250", includesNotes: false, in: try records(), today: "2027-01-10") ?? ""
        #expect(brief.contains("Letter of 12/15/2026 for 2009, owes 4,250"))
    }

    /// It is refused before anything is decrypted, so the cryptography here does nothing.
    @Test func aBrokenLockedFileIsAnErrorAndNoCrash() {
        struct None: Cryptography {
            func randomBytes(_ count: Int) -> Data { Data(count: count) }
            func hmacSHA256(_ data: Data, key: Data) -> Data { Data(count: 32) }
            func sealChaCha(_ data: Data, key: Data, nonce: Data) throws -> Data { data }
            func openChaCha(_ sealed: Data, key: Data, nonce: Data) throws -> Data { sealed }
        }
        for text in ["age-encryption.org/v1\n--- AAAA\n", "age-encryption.org/v1\n--- \n"] {
            #expect(throws: Age.Failure.self) { try Age(None()).unlock(MemoryBytes(Data(text.utf8)), password: "x") { _ in } }
        }
    }

    // MARK: Tax

    @Test(arguments: ["CP90", "CP297", "CP297A", "CP77", "CP92", "CP242"])
    func levyNoticesAreFound(letter: String) {
        #expect(Roadmap.stops(for: .collection).first { $0.id == "levy" }?.letters.contains(letter) == true)
        #expect(Roadmap.stops(for: .cdp).first { $0.id == "notice" }?.letters.contains(letter) == true)
    }

    /// 26 U.S.C. 6532(a)(1) and (4).
    @Test func theTwoYearsForARefundSuitAreSaid() {
        for (category, id) in [(MatterCategory.examination, "claimdenied"), (.appeals, "refund"), (.appeals, "refunddenied"), (.taxCourt, "complaint")] {
            let about = Roadmap.stops(for: category).first { $0.id == id }?.about ?? ""
            #expect(about.contains("2 years"), "\(id)")
        }
    }

    @Test func aRepresentativeAttachesThePowerOfAttorney() throws {
        #expect(try #require(FormHandling.of("f8822")).who.contains("Attach a copy"))
        #expect(!(try #require(FormHandling.of("f8822")).who.contains("on file")))
        #expect(try #require(FormHandling.of("f14039")).note?.contains("box 4") == true)
    }

    @Test func everyPetitionSaysWhoSignsIt() {
        let petitions = FormGuide.rules.filter { $0.id.hasSuffix("petition") }
        #expect(petitions.count == 6)
        #expect(petitions.allSatisfy { $0.why.contains("admitted to practice before the Tax Court") })
    }
}
