// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import AdvocatraCore

@Suite struct MyInfoTests {
    @Test func theNumbersThatFormsAskForComeFirst() {
        let practice = PracticeProfile(
            name: "Jordan Ellis", firmName: "Demo Tax Practice", address: "100 Example Street\nAustin, TX 78701",
            phone: "512-555-0142", fax: "512-555-0143", email: "jordan@example.com", cafNumber: "0000-00000R",
            ptin: "P00000000", designation: .enrolledAgent, jurisdiction: "", licenseNumber: "00000000-EA")
        #expect(
            practice.facts.map(\.label) == [
                "EA number", "PTIN", "CAF number", "Name", "Firm", "Address", "Phone", "Fax", "Email",
            ])
        #expect(practice.facts.map(\.value).prefix(3) == ["00000000-EA", "P00000000", "0000-00000R"])
        #expect(practice.facts[5].value == "100 Example Street\nAustin, TX 78701")
    }

    @Test func whatIsNotEnteredIsLeftOutAndSpacesAreNotCopied() {
        var practice = PracticeProfile.empty
        #expect(practice.facts.isEmpty)
        practice.ptin = " P00000000 "
        practice.fax = "  "
        #expect(practice.facts == [PracticeFact(label: "PTIN", value: "P00000000")])
    }

    @Test func theLicenseIsNamedAfterTheCredential() {
        var practice = PracticeProfile.empty
        practice.licenseNumber = "1"
        practice.jurisdiction = "TX"
        #expect(practice.facts.map(\.label) == ["EA number"])
        practice.designation = .attorney
        #expect(practice.facts.map(\.label) == ["TX bar number"])
        practice.designation = .certifiedPublicAccountant
        practice.jurisdiction = ""
        #expect(practice.facts.map(\.label) == ["CPA license number"])
    }
}
