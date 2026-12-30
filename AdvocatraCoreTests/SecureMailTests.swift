// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct SecureMailTests {
    @Test func itIsOffUntilHeTurnsItOn() throws {
        var practice = PracticeProfile.empty
        #expect(!practice.offersProtonMail)
        practice.usesProtonMail = true
        #expect(practice.offersProtonMail)
        #expect(try JSONDecoder().decode(PracticeProfile.self, from: JSONEncoder().encode(practice)) == practice)
    }

    @Test func aRequestAsksForWhatTheMattersNeed() throws {
        var records = PracticeRecords.empty
        records.practice = DemoPractice.practice
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example", taxpayerIdNumber: "000123456"))
        var text = SecureMail.request(clientId: "t", in: records)
        #expect(text.hasPrefix("Hello Ada Example,"))
        #expect(text.contains("photo ID"))
        #expect(!text.contains("letters"))
        records.save(try Matter(id: "m", taxpayerId: "t", category: .collection, matterType: "x", status: .open, openedDate: "2027-01-05"))
        records.save(
            try Matter(id: "r", taxpayerId: "t", category: .returnPreparation, matterType: "x", status: .open, openedDate: "2027-01-05"))
        records.save(
            CaseDocument(id: "i", taxpayerId: "t", type: .identification, description: "ID", fileRef: "i", uploadedAt: "2027-01-05T00:00:00Z"))
        text = SecureMail.request(clientId: "t", in: records)
        #expect(!text.contains("photo ID"))
        #expect(text.contains("IRS letters"))
        #expect(text.contains("W-2"))
        #expect(text.contains("Reply Securely"))
        #expect(text.contains("Never attach"))
        #expect(!text.contains("000"))
        #expect(text.contains(DemoPractice.practice.name))
    }

    @Test func aClientKeepsOnePassword() throws {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example"))
        #expect(records.taxpayer("t")?.secureMailPassword == nil)
        records.setSecureMailPassword("AAAA-BBBB-CCCC", clientId: "t")
        #expect(records.taxpayer("t")?.secureMailPassword == "AAAA-BBBB-CCCC")
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
    }

    @Test func theAssistantNeverSeesThePassword() throws {
        var records = try DemoPractice.records()
        records.setSecureMailPassword("AAAA-BBBB-CCCC", clientId: DemoPractice.featuredClientId)
        let matter = try #require(records.matters(taxpayerId: DemoPractice.featuredClientId).first)
        let brief = try #require(MatterBrief.text(matterId: matter.id, question: "x", includesNotes: true, in: records, today: "2027-01-10"))
        #expect(!brief.contains("AAAA-BBBB"))
    }
}
