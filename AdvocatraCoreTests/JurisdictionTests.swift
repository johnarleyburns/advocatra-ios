// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct JurisdictionTests {
    private func letter(_ state: Jurisdiction, _ designation: Designation = .enrolledAgent, isPreparation: Bool = true) throws -> EngagementLetter {
        EngagementLetter(
            template: EngagementLetter.starterTemplate,
            client: try Taxpayer(id: "t", type: .individual, name: "Ada Example", address: "2 Oak Ave\nSomewhere, \(state.code) 00000"),
            practice: PracticeProfile(
                name: "Pat Preparer", firmName: "", address: "1 Main St\nTown, \(state.code) 00000", phone: "555-0100", fax: "", email: "",
                cafNumber: "", ptin: "", designation: designation, jurisdiction: "", licenseNumber: ""),
            services: "Prepare your Form 1040.", years: [2026], fee: "$500", day: "2027-01-05", isPreparation: isPreparation)
    }

    @Test func thereAreFiftyStatesTheDistrictAndFiveTerritories() {
        #expect(Jurisdiction.all.count == 56 && Set(Jurisdiction.all.map(\.code)).count == 56)
        #expect(Jurisdiction.all.filter(\.isTerritory).count == 5)
    }

    @Test(arguments: Jurisdiction.all) func everyLetterIsCompleteAndNamesItsOwnState(_ state: Jurisdiction) throws {
        for designation in Designation.allCases {
            for isPreparation in [true, false] {
                let letter = try letter(state, designation, isPreparation: isPreparation)
                #expect(letter.problems.isEmpty)
                let text = letter.text
                #expect(!text.contains("{{") && !text.contains("the the "))
                #expect(text.contains("the law of \(state.nameInText) governs this letter") && text.contains(state.agency))
                for other in Jurisdiction.all where other != state { #expect(!text.contains(other.agency)) }
            }
        }
    }

    /// A Texas practice with a client in Oregon: the law of the one, the taxes of the other.
    @Test func theLawIsThatOfThePracticeAndTheTaxesAreThoseOfTheClient() throws {
        var letter = try letter(#require(.with(code: "TX")))
        #expect(letter.text.contains("Texas taxes, such as franchise tax and sales tax,") && letter.text.contains("Form 01-137"))
        letter.clientState = .with(code: "OR")
        #expect(letter.text.contains("the law of Texas governs") && letter.text.contains("the Oregon Department of Revenue"))
        #expect(!letter.text.contains("Comptroller"))
    }

    @Test(arguments: [
        ("1 Main St\nHouston, TX 77002", "TX"), ("1 Main St\nHouston, TX 77002-1234", "TX"), ("1 Main St, Houston, Texas", "TX"),
        ("2 Hill Rd\nCharleston, West Virginia 25301", "WV"), ("3 K St NW\nWashington, DC 20001", "DC"), ("PO Box 1\nHagatna, GU 96910", "GU"),
        ("4 Pine St\nSeattle, Washington 98101", "WA"), ("5 Rue\nParis\nFrance", nil), ("", nil), ("6 Ohio Ave\nAustin, TX", "TX"),
    ]) func theStateIsReadFromAnAddress(_ address: String, _ code: String?) {
        #expect(Jurisdiction.inAddress(address)?.code == code)
    }

    @Test func aMissingStateIsNamed() throws {
        var letter = try letter(#require(.with(code: "TX")))
        letter.clientState = nil
        letter.practice.address = "1 Main St"
        #expect(letter.problems == ["The client's state is empty.", "The state in your address is empty."])
    }

    /// Only Oregon asks an enrolled agent to register.
    @Test func whatThePractitionerHasToDoFirst() {
        #expect(Jurisdiction.all.filter { $0.reminder(for: .enrolledAgent, preparesReturns: true) != nil }.map(\.code) == ["OR"])
        #expect(Jurisdiction.all.allSatisfy { $0.reminder(for: .enrolledAgent, preparesReturns: false) == nil })
    }

    @Test func anAttorneyDoesNotDenyBeingOne() throws {
        let text = try letter(#require(.with(code: "TX")), .attorney).text
        #expect(text.contains("I am an attorney.") && !text.contains("not an attorney"))
    }
}
