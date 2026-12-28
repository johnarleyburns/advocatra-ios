// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct Circular230Tests {
    private let today = "2027-03-10"

    /// A client with nothing left to do.
    private func clean(_ category: MatterCategory = .examination, stop: String? = nil) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.practice.ptin = "P00000000"
        records.save(try Taxpayer(id: "t", type: .individual, name: "Zed Example"))
        records.save(
            try Matter(
                id: "m", taxpayerId: "t", category: category, matterType: "Case", status: .open, taxYears: [2025],
                openedDate: "2027-03-01", roadmapStop: stop))
        records.save(
            CaseDocument(
                id: "letter", taxpayerId: "t", type: .engagementLetter, description: "Letter", fileRef: "r", uploadedAt: "2027-03-01T00:00:00Z"))
        records.mark(.noConflict, taxpayerId: "t", on: "2027-03-01", id: "d1")
        records.mark(.yearlyCheck, taxpayerId: nil, on: "2027-01-02", id: "d2")
        records.mark(.privacyNotice, taxpayerId: "t", on: "2027-03-01", id: "d3")
        for kind in PolicyKind.allCases {
            records.adopt(FirmPolicy(id: kind.rawValue, kind: kind, title: kind.title, fileRef: kind.rawValue, adoptedOn: "2027-03-01"))
        }
        return records
    }

    private func sections(_ records: PracticeRecords, on day: String? = nil) -> [String] {
        Circular230.findings(in: records, today: day ?? today).map(\.section)
    }

    private func concern(_ kind: ConcernKind, topic: ConcernTopic? = nil, matter: String? = "m") -> Concern {
        Concern(id: "c", taxpayerId: "t", matterId: matter, kind: kind, topic: topic, text: "Something", raisedOn: "2027-03-02")
    }

    @Test func aCleanPracticeHasNothingToDo() throws {
        #expect(sections(try clean()).isEmpty)
        #expect(Circular230.findings(in: .empty, today: today).isEmpty, "nothing before the first client")
    }

    @Test func everyClientNeedsTermsAndAConflictCheck() throws {
        var records = try clean()
        records.deleteDocument("letter")
        #expect(sections(records) == ["10.33(a)(1)"])
        records.duties = []
        #expect(Set(sections(records)) == ["10.33(a)(1)", "10.29(a)", "10.36", "12 CFR 1016.4"])
        records.close(matterId: "m", on: today, entryId: "x", at: "2027-03-10T00:00:00Z")
        #expect(sections(records) == ["10.36"], "only while there is work")
    }

    @Test func aStudyClientIsNotPartOfThePractice() throws {
        var records = try clean()
        records.save(try Taxpayer(id: "s", type: .individual, name: "Ann Invented", study: true))
        records.save(try Matter(id: "sm", taxpayerId: "s", category: .collection, matterType: "x", status: .open, openedDate: "2026-01-01"))
        #expect(sections(records).isEmpty)
        #expect(!Circular230.findings(clientId: "s", in: records, today: today).isEmpty, "but it shows what a real one would need")
    }

    @Test func actingForBothSpousesAsksForALookAtTheConflict() throws {
        var records = try clean()
        var matter = try #require(records.matter("m"))
        matter.isJoint = true
        records.save(matter)
        #expect(sections(records) == ["10.29(a)"])
        records.save(concern(.conflict))
        #expect(sections(records) == ["10.29(b)"], "once it is written down, its own steps count")
    }

    @Test func aConflictNeedsConsentAndThenPaperWithinThirtyDays() throws {
        var records = try clean()
        records.save(concern(.conflict))
        let first = try #require(Circular230.findings(in: records, today: today).first)
        #expect(first.section == "10.29(b)" && first.isUrgent && first.concernId == "c")

        records.setStep(.consented, of: "c", on: "2027-03-05", taskId: "k")
        let task = try #require(records.tasks.first { $0.id == "k" })
        #expect(task.dueDate == "2027-04-04" && task.matterId == "m", "10.29(b)(3): no later than 30 days")
        #expect(Circular230.findings(in: records, today: today).first?.due == "2027-04-04")

        records.setStep(.confirmed, of: "c", on: "2027-03-08", taskId: "k2")
        #expect(records.tasks.first { $0.id == "k" }?.status == .done && records.tasks.count == 1)
        records.setStep(.able, of: "c", on: "2027-03-08", taskId: "k3")
        records.settle("c", outcome: "Both signed", on: "2027-03-08")
        #expect(records.concern("c")?.isOpen == false)
        #expect(sections(records).isEmpty)
    }

    @Test func aConsentTakenBackTakesItsTaskWithIt() throws {
        var records = try clean()
        records.save(concern(.conflict))
        records.setStep(.consented, of: "c", on: "2027-03-05", taskId: "k")
        records.setStep(.consented, of: "c", on: nil, taskId: "k2")
        #expect(records.tasks.isEmpty)
    }

    @Test func consentsAreKeptForThirtySixMonthsAfterTheEnd() throws {
        var records = try clean()
        #expect(Circular230.keepUntil(clientId: "t", in: records) == nil)
        records.save(concern(.conflict))
        #expect(Circular230.keepUntil(clientId: "t", in: records) == .whileOpen)
        records.close(matterId: "m", on: "2027-05-31", entryId: "x", at: "2027-05-31T00:00:00Z")
        #expect(Circular230.keepUntil(clientId: "t", in: records) == .day("2030-05-31"))
    }

    @Test(arguments: [
        (ConcernKind.question, "10.34(d)"), (.mistake, "10.21"), (.irsRequest, "10.20(a)"), (.recordsBack, "10.28(a)"),
    ]) func everyOpenConcernIsWorkUntilItIsSettled(kind: ConcernKind, section: String) throws {
        var records = try clean()
        records.save(concern(kind))
        #expect(sections(records) == [section])
        for step in kind.steps { records.setStep(step, of: "c", on: "2027-03-09", taskId: "k") }
        #expect(sections(records) == [section], "the outcome is still missing")
        records.settle("c", outcome: " ", on: today)
        #expect(records.concern("c")?.isOpen == true, "an outcome cannot be empty")
        records.settle("c", outcome: "Fine", on: today)
        #expect(sections(records).isEmpty)
    }

    @Test func aMistakeCannotBeSettledBeforeTheClientKnows() throws {
        var records = try clean()
        records.save(concern(.mistake))
        records.settle("c", outcome: "Never mind", on: today)
        #expect(records.concern("c")?.isOpen == true)
        #expect(records.concern("c")?.missingSteps == [.toldClient, .consequences])
    }

    @Test func aReturnIsNotFiledOverAnOpenQuestion() throws {
        var records = try clean(.returnPreparation, stop: "preparing")
        records.save(concern(.question))
        #expect(Circular230.findings(in: records, today: today).first?.isUrgent == false)
        records.move(matterId: "m", to: try #require(Roadmap.stop("signature", in: .returnPreparation)), entryId: "x", at: "2027-03-09T00:00:00Z")
        let found = Circular230.findings(in: records, today: today)
        #expect(found.first?.section == "10.34(d)" && found.first?.isUrgent == true)
        #expect(found.contains { $0.section == "10.34(c)" }, "penalties are considered before it is filed")
        records.mark(.penalties, taxpayerId: "t", matterId: "m", on: today, id: "d")
        #expect(!sections(records).contains("10.34(c)"))
    }

    @Test func refundableCreditsNeedForm8867() throws {
        var records = try clean(.returnPreparation, stop: "preparing")
        records.save(concern(.question, topic: .earnedIncomeCredit))
        #expect(sections(records).contains("26 CFR 1.6695-2(b)"))
        records.save(FormDraft(id: "f", taxpayerId: "t", matterId: "m", form: "f8867", revision: "x", values: [:], changedAt: "2027-03-09T00:00:00Z"))
        #expect(!sections(records).contains("26 CFR 1.6695-2(b)"))
        #expect(ConcernTopic.allCases.allSatisfy { !$0.questions.isEmpty || $0 == .other })
    }

    @Test func aMatterThatLiesStillIsPointedOut() throws {
        var records = try clean(.collection, stop: Roadmap.stops(for: .collection).first { $0.waitingOn == .me }?.id)
        #expect(sections(records, on: "2027-03-30").isEmpty)
        #expect(sections(records, on: "2027-04-10") == ["10.23"])
        records.save(
            try Correspondence(id: "x", matterId: "m", direction: .outbound, method: .phone, date: "2027-04-01", summary: "Called"))
        #expect(sections(records, on: "2027-04-10").isEmpty)
        records.save(try CaseTask(id: "k", matterId: "m", title: "Reply", dueDate: "2027-04-05", status: .open))
        let late = try #require(Circular230.findings(in: records, today: "2027-04-10").first)
        #expect(late.section == "10.23" && late.isUrgent)
    }

    @Test func aFeeThatDependsOnTheResultIsPointedOut() throws {
        var records = try clean()
        for (words, isFlagged) in [
            ("20% of the refund", true), ("Contingent on winning", true), ("10 percent of tax saved", true), ("Office audit", false),
        ] {
            records.save(
                try Engagement(
                    id: "e", taxpayerId: "t", description: words, pricingType: .flat, committedAmountCents: 1, status: .active,
                    createdAt: "2027-03-01"))
            #expect(sections(records) == (isFlagged ? ["10.27(b)"] : []), "\(words)")
        }
    }

    @Test func thePractitionersOwnStandingCounts() throws {
        var records = try clean(.returnPreparation, stop: "preparing")
        records.practice.ptin = ""
        #expect(sections(records) == ["10.8(a)"])
        records.practice.ptin = "P00000000"
        records.education = ContinuingEducation(enrolledOn: "2015-06-01", group: .sevenToNine)
        #expect(sections(records).contains("10.6"))
        records.education = nil
        #expect(sections(records, on: "2028-01-03").contains("10.36"), "the yearly check comes back")
    }

    @Test func anEnrolledAgentIsNotCertified() throws {
        var records = try clean()
        records.practice.letterTemplate = "I am a Certified enrolled agent."
        #expect(sections(records) == ["10.30(a)(1)"])
        records.practice.designation = .certifiedPublicAccountant
        #expect(sections(records).isEmpty)
    }

    @Test func urgentOnesComeFirst() throws {
        var records = try clean()
        records.deleteDocument("letter")
        records.save(concern(.mistake))
        #expect(Circular230.findings(in: records, today: today).map(\.isUrgent) == [true, false])
    }

    // MARK: Keeping

    @Test func concernsAreKeptAndOlderRecordsOpen() throws {
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: Data("{}".utf8)).openConcerns().isEmpty)
        var records = try clean()
        records.save(concern(.question, topic: .business))
        records.setStep(.asked, of: "c", on: today, taskId: "k")
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
        records.deleteMatter("m")
        #expect(records.concern("c")?.matterId == nil && records.concerns(taxpayerId: "t").count == 1)
        records.deleteClient("t")
        #expect(records.concerns(taxpayerId: "t").isEmpty && records.duties?.map(\.id) == ["d2"])
    }

    @Test func aConcernIsPrivateUntilThePractitionerSaysOtherwise() throws {
        var records = try clean()
        var question = concern(.question, topic: .business)
        question.questions = [.init(question: "Which records do you have?", answer: "Bank statements")]
        records.save(question)
        func text(_ audience: BinderOptions.Audience) -> String {
            Binder.record(clientId: "t", options: .init(audience: audience, matterId: nil), in: records, calendar: .current) ?? ""
        }
        #expect(!text(.outside).contains("Something") && text(.ownFile).contains("Something"))
        #expect(Binder.leftOut(clientId: "t", options: .init(audience: .outside, matterId: nil), in: records) == ["1 private concern"])
        question.isPrivate = false
        records.save(question)
        records.settle("c", outcome: "Statements agree with the books", on: "2027-03-09")
        #expect(
            text(.outside).contains(
                """
                # 03/02/2027, something to clear up: Business income and expenses
                Something
                Asked: Which records do you have?
                Answered: Bank statements
                Settled 03/09/2027: Statements agree with the books
                """))
    }
}
