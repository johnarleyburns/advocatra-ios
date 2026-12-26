// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct EngagementLetterTests {
    private var practice: PracticeProfile {
        PracticeProfile(
            name: "Pat Preparer", firmName: "", address: "1 Main St\nAustin, TX 78701", phone: "512-555-0100", fax: "",
            email: "pat@example.com", cafNumber: "", ptin: "", designation: .enrolledAgent, jurisdiction: "",
            licenseNumber: "")
    }

    private func letter(template: String = EngagementLetter.starterTemplate) throws -> EngagementLetter {
        EngagementLetter(
            template: template,
            client: try Taxpayer(id: "t", type: .individual, name: "Ada Example", address: "2 Oak Ave\nDallas, TX"),
            practice: practice, services: "Prepare your Form 1040.", years: [2026], fee: "$500, due when I finish.",
            day: "2027-01-05")
    }

    @Test func theStarterLetterFillsCompletely() throws {
        let text = try letter().text
        #expect(!text.contains("{{"))
        for part in ["Ada Example", "Prepare your Form 1040.", "$500, due when I finish.", "January 5, 2027", "2026"] {
            #expect(text.contains(part))
        }
        #expect(try letter().problems.isEmpty)
    }

    /// Without a firm name, the letter speaks for the practitioner.
    @Test func theFirmFallsBackToThePractitioner() throws {
        #expect(try letter(template: "{{firm}}").text == "Pat Preparer")
    }

    @Test func aPlaceholderNobodyKnowsIsNamedAndNotHidden() throws {
        let odd = try letter(template: "Dear {{client}}, {{retainer}}")
        #expect(odd.problems == ["{{retainer}} is not something Advocatra can fill in."])
        #expect(odd.text == "Dear Ada Example, {{retainer}}")
    }

    @Test func anEmptyValueThatTheTemplateNeedsIsNamed() throws {
        var bare = try letter(template: "{{fee}} {{years}}")
        bare.fee = "  "
        bare.years = []
        #expect(bare.problems == ["The fee is empty.", "The tax years are empty."])
        // Not a problem when the template does not use it.
        bare.template = "{{client}}"
        #expect(bare.problems.isEmpty)
    }

    /// What a client is called must not be read as a placeholder.
    @Test func valuesAreNotFilledAgain() throws {
        var letter = try letter(template: "{{services}} {{fee}}")
        letter.services = "{{fee}}"
        letter.fee = "$5"
        #expect(letter.text == "{{fee}} $5")
    }
}

@Suite struct OnboardingTests {
    private func records(_ category: MatterCategory?) throws -> VaultRecords {
        var records = VaultRecords.empty
        records.save(
            try Taxpayer(id: "t", type: .individual, name: "Ada", taxpayerIdNumber: "000123456", address: "2 Oak"))
        if let category {
            records.save(
                try Matter(
                    id: "m", taxpayerId: "t", category: category, matterType: "x", status: .open,
                    openedDate: "2027-01-05"))
        }
        return records
    }

    @Test func aPreparationClientNeedsNoPowerOfAttorney() throws {
        #expect(
            Onboarding.steps(for: "t", in: try records(.returnPreparation)).map(\.kind)
                == [.details, .matter, .letter, .identification])
        #expect(
            Onboarding.steps(for: "t", in: try records(.examination)).map(\.kind)
                == [.details, .matter, .letter, .authorization, .identification])
    }

    @Test func stepsAreDoneByWhatIsInTheFile() throws {
        var records = try records(.examination)
        func done() -> [Onboarding.Kind] { Onboarding.steps(for: "t", in: records).filter(\.isDone).map(\.kind) }
        #expect(done() == [.details, .matter])
        for (id, type) in [("a", CaseDocumentType.engagementLetter), ("b", .authorization), ("c", .identification)] {
            records.save(
                CaseDocument(
                    id: id, taxpayerId: "t", type: type, description: id, encryptedObjectRef: id,
                    uploadedAt: "2027-01-05T00:00:00Z"))
        }
        #expect(done() == [.details, .matter, .letter, .authorization, .identification])
        #expect(Onboarding.steps(for: "gone", in: records).isEmpty)
    }

    @Test func aVaultFromBeforeThePracticeProfileStillOpens() throws {
        let old = try JSONDecoder().decode(VaultRecords.self, from: Data(#"{"taxpayers":[]}"#.utf8))
        #expect(old.practice == .empty)
        #expect(old == .empty)
    }
}
