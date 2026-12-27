// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct FormGuideTests {
    private func records(
        _ category: MatterCategory, at stop: String, type: TaxpayerType = .individual, authorized: Bool = true
    ) throws -> VaultRecords {
        var records = VaultRecords.empty
        records.save(try Taxpayer(id: "t", type: type, name: "Ada Example"))
        records.save(
            try Matter(
                id: "m", taxpayerId: "t", category: category, matterType: "x", status: .open, openedDate: "2027-01-05",
                taxCourtDetails: category == .taxCourt ? TaxCourtDetails() : nil, roadmapStop: stop))
        if authorized {
            records.save(
                CaseDocument(
                    id: "p", taxpayerId: "t", type: .authorization, description: "Form 2848", encryptedObjectRef: "r",
                    uploadedAt: "2027-01-05T00:00:00Z"))
        }
        return records
    }

    private func needed(_ records: VaultRecords) -> [String] { records.formGuide(matterId: "m").needs.map(\.id) }

    @Test func theRulesNameRealFormsAndRealStops() {
        #expect(Set(FormGuide.rules.map(\.id)).count == FormGuide.rules.count)
        for rule in FormGuide.rules {
            if let category = rule.category {
                let stops = Set(Roadmap.stops(for: category).map(\.id))
                #expect(!rule.stops.isEmpty && rule.stops.isSubset(of: stops), "\(rule.id)")
            } else {
                #expect(rule.stops.isEmpty, "\(rule.id)")
            }
            #expect(rule.question?.hasSuffix("?") ?? true, "\(rule.id)")
            #expect(!rule.why.isEmpty && ["https://www.irs.gov/", "https://ustaxcourt.gov/", "https://comptroller.texas.gov/"].contains { rule.source.hasPrefix($0) }, "\(rule.id)")
            #expect(!(rule.ifYes + rule.ifNo).isEmpty, "\(rule.id)")
            for paper in rule.ifYes + rule.ifNo { #expect(paper.name.isEmpty == false && FormGuide.isKnown(paper), "\(rule.id)") }
        }
    }

    @Test func aStopAsksItsOwnQuestions() throws {
        let guide = try records(.collection, at: "lien").formGuide(matterId: "m")
        #expect(guide.questions.map(\.id).contains("collection-lien-withdraw"))
        #expect(!guide.questions.map(\.id).contains("collection-notice-plan"))
        #expect(guide.needs.isEmpty, "nothing is needed before a question is answered")
        #expect(guide.unanswered == guide.questions.count)
    }

    @Test func anAnswerBringsTheFormAndItStaysAtTheNextStop() throws {
        var records = try records(.collection, at: "lien")
        records.answer("collection-lien-withdraw", true, matterId: "m")
        #expect(needed(records) == ["f12277"])
        let next = try #require(Roadmap.stops(for: .collection).first { $0.id == "proposal" })
        records.move(matterId: "m", to: next, entryId: "a", at: "2027-02-01T00:00:00Z")
        #expect(needed(records) == ["f12277"])
        records.answer("collection-lien-withdraw", false, matterId: "m")
        #expect(needed(records).isEmpty)
        records.answer("collection-lien-withdraw", nil, matterId: "m")
        #expect(records.matter("m")?.formAnswers?["collection-lien-withdraw"] == nil)
    }

    @Test func noCanNeedSomethingToo() throws {
        var records = try records(.appeals, at: "protest")
        records.answer("appeals-small", false, matterId: "m")
        #expect(needed(records) == ["protest-letter"])
        records.answer("appeals-small", true, matterId: "m")
        #expect(needed(records) == ["f12203"])
    }

    @Test func someFormsNeedNoQuestion() throws {
        #expect(try needed(records(.cdp, at: "request")) == ["f12153"])
        #expect(try needed(records(.penalties, at: "drafting")) == ["f843"])
    }

    @Test func aFormThatWasNeverBegunIsNotAskedForAtLaterStops() throws {
        var records = try records(.cdp, at: "filed")
        #expect(needed(records).isEmpty)
        records.save(
            FormDraft(id: "d", taxpayerId: "t", matterId: "m", form: "f12153", revision: "x", values: [:], changedAt: "2027-01-06"))
        #expect(needed(records) == ["f12153"])
    }

    @Test func representationNeedsAnAuthorizationUntilOneIsOnFile() throws {
        #expect(try needed(records(.examination, at: "letter", authorized: false)) == ["f2848"])
        #expect(try needed(records(.examination, at: "letter")).isEmpty)
        #expect(try needed(records(.returnPreparation, at: "documents", authorized: false)).isEmpty)
    }

    @Test func aBusinessGetsTheBusinessForm() throws {
        var business = try records(.returnPreparation, at: "preparing", type: .business)
        business.answer("prep-extension-business", true, matterId: "m")
        #expect(needed(business) == ["f7004"])
        let questions = business.formGuide(matterId: "m").questions.map(\.id)
        #expect(!questions.contains("prep-extension") && !questions.contains("prep-credits"))
    }

    @Test func aStateIsKeptAndDoneFormsNoLongerCount() throws {
        var records = try records(.cdp, at: "request")
        #expect(records.formGuide(matterId: "m").needs.first?.state == .needed)
        records.save(
            FormDraft(id: "d", taxpayerId: "t", matterId: "m", form: "f12153", revision: "x", values: [:], changedAt: "2027-01-06"))
        #expect(records.formGuide(matterId: "m").needs.first?.state == .started)
        #expect(records.formGuide(matterId: "m").needs.first?.draftId == "d")
        #expect(records.formGuide(matterId: "m").open == 1)
        records.mark("f12153", .sent, matterId: "m")
        #expect(records.formGuide(matterId: "m").needs.first?.state == .sent)
        #expect(records.formGuide(matterId: "m").open == 0)
        records.mark("f12153", .needed, matterId: "m")
        #expect(records.formGuide(matterId: "m").needs.first?.state == .started)
    }

    @Test func questionsForAnyStopAreApart() throws {
        let guide = try records(.examination, at: "letter").formGuide(matterId: "m")
        #expect(guide.anytime.map(\.id).contains("any-hardship"))
        #expect(!guide.questions.map(\.id).contains("any-hardship"))
    }

    @Test func aTexasMatterGetsTheTexasForm() throws {
        var records = try records(.examination, at: "letter")
        records.answer("any-texas", true, matterId: "m")
        #expect(needed(records) == ["tx01-137"])
    }

    @Test func theMapCountsOpenForms() throws {
        let board = try records(.cdp, at: "request").roadmapBoard()
        #expect(board.lines.flatMap(\.stations).flatMap(\.entries).first?.openForms == 1)
        var closed = try records(.cdp, at: "request")
        closed.close(matterId: "m", on: "2027-02-01", entryId: "a", at: "2027-02-01T00:00:00Z")
        #expect(closed.formGuide(matterId: "m").open == 0)
    }

    @Test func aMatterFromAnOlderBuildOpens() throws {
        let old = #"{"id":"m","taxpayerId":"t","category":"cdp","matterType":"x","status":"open","taxYears":[],"openedDate":"2027-01-05"}"#
        let matter = try JSONDecoder().decode(Matter.self, from: Data(old.utf8))
        #expect(matter.formAnswers == nil && matter.formStates == nil)
    }

    @Test func aMatterThatChangesKindForgetsItsAnswers() throws {
        var records = try records(.collection, at: "lien")
        records.answer("collection-lien-withdraw", true, matterId: "m")
        var matter = try #require(records.matter("m"))
        matter.category = .appeals
        records.save(matter)
        #expect(needed(records).isEmpty)
    }
}
