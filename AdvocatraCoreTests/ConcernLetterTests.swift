// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct ConcernLetterTests {
    private var practice: PracticeProfile {
        var practice = PracticeProfile.empty
        practice.name = "Zed Example, EA"
        practice.address = "1 Example Street"
        practice.phone = "555-0100"
        return practice
    }

    private func letter(_ kind: ConcernKind, questions: [AskedQuestion] = []) throws -> ConcernLetter {
        var concern = Concern(id: "c", taxpayerId: "t", matterId: "m", kind: kind, topic: nil, text: "My own private thought", raisedOn: "2027-03-01")
        concern.questions = questions
        return ConcernLetter(
            concern: concern, client: try Taxpayer(id: "t", type: .individual, name: "Ada Example", address: "2 Oak Ave"), practice: practice,
            matter: "Office audit, 2023", day: "2027-03-10")
    }

    @Test(arguments: ConcernKind.allCases) func everyKindHasALetter(kind: ConcernKind) throws {
        let letter = try letter(kind)
        for part in ["Zed Example, EA", "Ada Example", "March 10, 2027", "Office audit, 2023"] { #expect(letter.draft.contains(part)) }
        #expect(!letter.title.isEmpty)
        #expect(letter.signedByClient == (kind == .conflict || kind == .recordsBack))
    }

    /// What the practitioner noted for himself is not for the client to read.
    @Test(arguments: ConcernKind.allCases) func theConcernItselfIsNotQuoted(kind: ConcernKind) throws {
        #expect(try !letter(kind).draft.contains("private thought"))
    }

    @Test func onlyTheOpenQuestionsAreAsked() throws {
        let draft = try letter(
            .question, questions: [.init(question: "Is there a log?", answer: "Yes"), .init(question: "How many miles?", answer: " ")]
        ).draft
        #expect(draft.contains("- How many miles?") && !draft.contains("Is there a log?"))
        #expect(ConcernLetter.gaps(in: draft).isEmpty)
        #expect(try ConcernLetter.gaps(in: letter(.question).draft) == ["What do you need to know?"])
    }

    @Test func aLetterWithAGapIsNotReady() throws {
        let draft = try letter(.mistake).draft
        #expect(ConcernLetter.gaps(in: draft).count == 2, "what is wrong, and what follows from it")
        #expect(ConcernLetter.gaps(in: "All said.").isEmpty)
    }

    @Test func theConsentSaysWhatConsentNeeds() throws {
        let draft = try letter(.conflict).draft
        #expect(ConcernLetter.gaps(in: draft).count == 2, "the conflict, and what it can mean")
        for part in ["another adviser", "withdraw", "in writing"] { #expect(draft.contains(part), "\(part)") }
    }
}

@Suite struct ConflictSearchTests {
    private func records(_ others: Taxpayer...) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(
            try Taxpayer(
                id: "t", type: .individual, name: "Ada Marie Example", taxpayerIdNumber: "000123456", address: "2 Oak Ave\nDallas, TX",
                phones: ["(512) 555-0100"], emails: ["Ada@example.com"], spouse: Spouse(name: "Ben Example")))
        for other in others { records.save(other) }
        return records
    }

    private func found(_ other: Taxpayer) throws -> [String] {
        ConflictSearch.matches(for: "t", in: try records(other)).flatMap(\.reasons)
    }

    @Test func aStrangerIsNoMatch() throws {
        #expect(try found(Taxpayer(id: "o", type: .individual, name: "Cy Other", address: "9 Elm St")).isEmpty)
        #expect(ConflictSearch.matches(for: "nobody", in: try records()).isEmpty)
    }

    @Test func whatTheyShareIsNamed() throws {
        #expect(try found(Taxpayer(id: "o", type: .individual, name: "ben example")) == ["The spouse has this name"])
        #expect(try found(Taxpayer(id: "o", type: .individual, name: "Dee Example")) == ["Same last name"])
        #expect(try found(Taxpayer(id: "o", type: .business, name: "Oak LLC", address: "2 oak ave, Dallas TX")) == ["Same address"])
        #expect(try found(Taxpayer(id: "o", type: .business, name: "Oak LLC", phones: ["512-555-0100"])) == ["Same phone number"])
        #expect(try found(Taxpayer(id: "o", type: .business, name: "Oak LLC", emails: ["ada@EXAMPLE.com"])) == ["Same email address"])
        #expect(try found(Taxpayer(id: "o", type: .individual, name: "Cy Other", spouse: Spouse(name: "Ada Marie Example"))) == ["Their spouse has this name"])
        #expect(try found(Taxpayer(id: "o", type: .individual, name: "A. Other", taxpayerIdNumber: "000123456")) == ["Same taxpayer number"])
    }

    @Test func aBusinessWithTheNameOfAPersonIsNamed() throws {
        #expect(try found(Taxpayer(id: "o", type: .business, name: "Example Holdings LLC")) == ["Has the last name in its own"])
    }

    @Test func aNoteThatNamesThemCounts() throws {
        #expect(try found(Taxpayer(id: "o", type: .individual, name: "Cy Other", notes: "Sued by Ada Marie Example")) == ["Named in the notes"])
    }

    @Test func aStudyClientIsNotARealOne() throws {
        #expect(try found(Taxpayer(id: "o", type: .individual, name: "Dee Example", study: true)).isEmpty)
    }

    @Test func theStrongestComeFirst() throws {
        let all = try records(
            Taxpayer(id: "a", type: .individual, name: "Dee Example"), Taxpayer(id: "b", type: .individual, name: "Ben Example", address: "2 Oak Ave, Dallas TX"))
        #expect(ConflictSearch.matches(for: "t", in: all).map(\.client.id) == ["b", "a"])
    }
}
