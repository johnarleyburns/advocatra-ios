// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct FirmPoliciesTests {
    private let today = "2027-03-10"

    private func practice() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.practice.name = "Zed Example, EA"
        records.practice.address = "1 Example Street\nHouston, TX 77001"
        records.practice.phone = "555-0100"
        records.practice.ptin = "P00000000"
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ann Example"))
        records.save(try Matter(id: "m", taxpayerId: "t", category: .examination, matterType: "x", status: .open, openedDate: "2027-03-01"))
        records.mark(.noConflict, taxpayerId: "t", on: "2027-03-01", id: "d1")
        records.mark(.yearlyCheck, taxpayerId: nil, on: "2027-01-02", id: "d2")
        records.save(
            CaseDocument(id: "l", taxpayerId: "t", type: .engagementLetter, description: "L", fileRef: "r", uploadedAt: "2027-03-01T00:00:00Z"))
        return records
    }

    private func answered(_ kind: PolicyKind, in records: inout PracticeRecords, everythingDone: Bool = true) {
        var book = records.policies ?? PolicyBook()
        for question in kind.questions(book) { book.answers[question] = "Answer to \(question)" }
        if everythingDone { book.done.formUnion(kind.safeguards(book)) }
        records.policies = book
    }

    private func adopted(_ kind: PolicyKind, on day: String) -> FirmPolicy {
        FirmPolicy(id: kind.rawValue + day, kind: kind, title: kind.title, fileRef: "file-\(kind.rawValue)-\(day)", adoptedOn: day)
    }

    @Test(arguments: PolicyKind.allCases) func everyTemplateIsComplete(kind: PolicyKind) throws {
        var records = try practice()
        #expect(!kind.basis.isEmpty && !kind.about.isEmpty)
        answered(kind, in: &records)
        let text = kind.text(records, day: today)
        #expect(!text.contains("[[") && !text.contains("{{") && !text.contains("+ "), "\(text)")
        #expect(text.contains("Zed Example, EA") && text.contains("03/10/2027"))
        #expect(kind.problems(records).isEmpty)
    }

    @Test func anAnswerIsAskedOnceAndUsedEverywhere() {
        let shared = Set(PolicyKind.wisp.questions(PolicyBook())).intersection(PolicyKind.breach.questions(PolicyBook()))
        #expect(!shared.isEmpty)
        let all = PolicyKind.wisp.questions(PolicyBook())
        #expect(Set(all).count == all.count)
    }

    @Test func aPolicyWithAnOpenQuestionCannotBeAdopted() throws {
        var records = try practice()
        #expect(!PolicyKind.wisp.problems(records).isEmpty)
        answered(.wisp, in: &records)
        records.policies?.answers[PolicyKind.wisp.questions(PolicyBook())[0]] = " "
        #expect(PolicyKind.wisp.problems(records).count == 1)
        records.practice.name = ""
        #expect(PolicyKind.wisp.problems(records).contains("Your name is empty."))
    }

    /// A plan that promises what is not done would be a false paper.
    @Test func whatIsNotDoneIsCalledNotDone() throws {
        var records = try practice()
        answered(.wisp, in: &records, everythingDone: false)
        let safeguards = PolicyKind.wisp.safeguards(PolicyBook())
        records.policies?.done = Set(safeguards.dropFirst())
        let text = PolicyKind.wisp.text(records, day: today)
        let open = try #require(text.range(of: "# Not in place yet"))
        #expect(text[open.upperBound...].contains(safeguards[0]) && !text[..<open.lowerBound].contains(safeguards[0]))
        records.policies?.done = Set(safeguards)
        #expect(!PolicyKind.wisp.text(records, day: today).contains("# Not in place yet"))
    }

    @Test func anAnswerIsNeverReadAsATemplate() throws {
        var records = try practice()
        answered(.wisp, in: &records)
        let question = PolicyKind.wisp.questions(PolicyBook())[0]
        records.policies?.answers[question] = "{{firm}} [[x]]"
        #expect(PolicyKind.wisp.text(records, day: today).contains("{{firm}} [[x]]"))
    }

    @Test func ownWordingTakesThePlaceOfTheStarterText() throws {
        var records = try practice()
        records.policies = PolicyBook(texts: [PolicyKind.conflicts.rawValue: "{{firm}} says no. [[Why?]]"])
        #expect(PolicyKind.conflicts.questions(try #require(records.policies)) == ["Why?"])
        records.policies?.answers["Why?"] = "Because."
        #expect(PolicyKind.conflicts.text(records, day: today) == "Zed Example, EA says no. Because.")
    }

    @Test func texasIsSuggestedOnlyInTexas() throws {
        var profile = try practice().practice
        let question = PolicyKind.stateLawQuestion
        #expect(PolicyKind.suggestion(for: question, practice: profile)?.contains("521.053") == true)
        profile.address = "1 Example Street\nReno, NV 89501"
        #expect(PolicyKind.suggestion(for: question, practice: profile) == nil)
    }

    // MARK: Keeping them current

    private func policyFindings(_ records: PracticeRecords, on day: String) -> [Finding] {
        Circular230.findings(in: records, today: day).filter { $0.remedy == .policies || $0.remedy == .privacyNotice }
    }

    @Test func aMissingPlanIsUrgentAndAnOldOneIsReviewed() throws {
        var records = try practice()
        #expect(policyFindings(records, on: today).map(\.isUrgent) == [true, false], "the security plan, and one line for the rest")
        #expect(policyFindings(records, on: today).last?.title == "6 policies are not on file")
        for kind in PolicyKind.allCases { records.adopt(adopted(kind, on: "2027-03-01")) }
        records.mark(.privacyNotice, taxpayerId: "t", on: "2027-03-02", id: "p")
        #expect(policyFindings(records, on: today).isEmpty)
        #expect(policyFindings(records, on: "2028-02-29").isEmpty)
        #expect(policyFindings(records, on: "2028-03-10").count == PolicyKind.allCases.count)
        records.policies?.review(.wisp, on: "2028-03-05")
        #expect(policyFindings(records, on: "2028-03-10").count == PolicyKind.allCases.count - 1)
    }

    @Test func safeguardsThatAreNotInPlaceStayOnTheList() throws {
        var records = try practice()
        for kind in PolicyKind.allCases { records.adopt(adopted(kind, on: "2027-03-01")) }
        records.mark(.privacyNotice, taxpayerId: "t", on: "2027-03-02", id: "p")
        records.policies?.current(.wisp).map { policy in
            var policy = policy
            policy.missing = ["Use a password manager"]
            records.policies?.save(policy)
        }
        #expect(policyFindings(records, on: today).map(\.title) == ["1 safeguard of your security plan is not in place yet"])
    }

    @Test func aClientGetsThePrivacyNoticeOnceThereIsOne() throws {
        var records = try practice()
        for kind in PolicyKind.allCases { records.adopt(adopted(kind, on: "2027-03-01")) }
        #expect(policyFindings(records, on: today).map(\.remedy) == [.privacyNotice])
        #expect(policyFindings(records, on: today).first?.taxpayerId == "t")
    }

    /// 15 U.S.C. 6803(d): not for certified public accountants bound by their state to confidentiality.
    @Test func accountantsAndAttorneysAreNotToldToGiveANotice() throws {
        var records = try practice()
        records.practice.designation = .certifiedPublicAccountant
        for kind in PolicyKind.allCases where kind != .privacy { records.adopt(adopted(kind, on: "2027-03-01")) }
        #expect(policyFindings(records, on: today).isEmpty)
    }

    @Test func earlierVersionsStayOnFileAndInTheBackup() throws {
        var records = try practice()
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: Data("{}".utf8)).policies == nil)
        records.adopt(adopted(.wisp, on: "2026-03-01"))
        records.adopt(adopted(.wisp, on: "2027-03-01"))
        #expect(records.policies?.current(.wisp)?.adoptedOn == "2027-03-01")
        #expect(records.policies?.earlier(.wisp).map(\.adoptedOn) == ["2026-03-01"])
        #expect(records.fileRefs.isSuperset(of: ["file-wisp-2026-03-01", "file-wisp-2027-03-01"]))
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
        let before = records
        records.policies?.delete("wisp2026-03-01")
        #expect(records.documentRefsMissing(since: before) == ["file-wisp-2026-03-01"])
    }
}
