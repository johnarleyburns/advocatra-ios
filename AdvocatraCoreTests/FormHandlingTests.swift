// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct FormHandlingTests {
    @Test func everyFormSaysWhoSignsAndWhereItGoes() throws {
        for id in FormCatalog.all.map(\.id) + ["f2848", "f8821"] {
            let handling = try #require(FormHandling.of(id), "\(id)")
            #expect(!handling.send.isEmpty && !handling.who.isEmpty, "\(id)")
            #expect(handling.send.allSatisfy { $0.hasSuffix(".") }, "\(id)")
        }
        #expect(FormHandling.of("protest-letter") == nil)
    }

    /// IRM Exhibit 10.10.1-1 of November 23, 2026. Everything else is signed in ink.
    @Test func onlyWhatTheIRSNamesIsSignedOnAScreen() {
        let any = FormCatalog.all.map(\.id).filter { FormHandling.of($0)?.ink == .any }
        #expect(Set(any) == ["f1127", "f3911"])
        #expect(FormHandling.of("f8879")?.ink == .eFile && FormHandling.of("f2848")?.ink == .upload)
    }

    /// Forms with a line for the representative. The client does not have to be asked.
    @Test func whatHeCanSignHimself() {
        let mine = FormCatalog.all.map(\.id).filter { FormHandling.of($0)?.signers == .clientOrYou }
        #expect(Set(mine) == ["f12153", "f12203", "f12256", "f12277", "f13711", "f14039", "f8822", "f8822b", "f911", "f9423"])
    }

    @Test func theTextToTheClientFitsTheForm() throws {
        let ink = try #require(FormText.sign("f9465", client: "Ada Example", isJoint: true, practitioner: "Jordan Ellis"))
        #expect(ink.contains("Form 9465") && ink.contains("in ink") && ink.contains("Your spouse signs too"))
        #expect(ink.contains("blue") && ink.contains("lock") && ink.contains("Jordan Ellis"))
        #expect(try #require(FormText.sign("f9465", client: "Ada", isJoint: false, practitioner: "J")).contains("spouse") == false)
        #expect(try #require(FormText.sign("f3911", client: "Ada", isJoint: false, practitioner: "J")).contains("Markup"))
        // Nobody signs it, or somebody else does.
        #expect(FormText.sign("f4868", client: "Ada", isJoint: false, practitioner: "J") == nil)
        #expect(FormText.sign("f12508", client: "Ada", isJoint: false, practitioner: "J") == nil)
    }

    @Test func aRequestAsksForWhatTheMattersNeed() throws {
        var records = PracticeRecords.empty
        records.practice = DemoPractice.practice
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example", taxpayerIdNumber: "000123456"))
        #expect(FormText.documents(clientId: "t", in: records).contains("photo ID"))
        records.save(try Matter(id: "m", taxpayerId: "t", category: .collection, matterType: "x", status: .open, openedDate: "2027-01-05"))
        records.save(try Matter(id: "r", taxpayerId: "t", category: .returnPreparation, matterType: "x", status: .open, openedDate: "2027-01-05"))
        let text = FormText.documents(clientId: "t", in: records)
        #expect(text.contains("IRS letters") && text.contains("W-2") && text.contains("lock") && !text.contains("123456"))
        #expect(text.contains(DemoPractice.practice.name))
    }

    // MARK: Whose signature it is

    @Test func anIdentityCheckIsKeptAndCounts() throws {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example"))
        #expect(!IdentityCheck(day: "2027-01-05", photoId: " ", compared: .videoCall, secondPaper: "IRS notice", hasRecordedDetails: true).isComplete)
        #expect(!IdentityCheck(day: "2027-01-05", photoId: "Driver's license", compared: .videoCall, secondPaper: "IRS notice", hasRecordedDetails: false).isComplete)
        let check = IdentityCheck(day: "2027-01-05", photoId: "Texas driver's license", compared: .videoCall, secondPaper: "IRS notice", hasRecordedDetails: true)
        #expect(check.isComplete)
        records.setIdentityCheck(check, clientId: "t")
        #expect(records.taxpayer("t")?.identityCheck == check)
        #expect(Onboarding.steps(for: "t", in: records).first { $0.kind == .identification }?.isDone == true)
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        let own = try #require(Binder.record(clientId: "t", options: BinderOptions(audience: .ownFile, matterId: nil), in: records, calendar: calendar))
        #expect(own.contains("Texas driver's license") && own.contains("video call"))
        let other = try #require(Binder.record(clientId: "t", options: BinderOptions(audience: .outside, matterId: nil), in: records, calendar: calendar))
        #expect(!other.contains("license"))
    }
}
