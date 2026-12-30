// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct ClientAuthorizationTests {
    private func records(_ type: TaxpayerType = .individual) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: type, name: "Ada Example"))
        records.save(
            try Matter(id: "m", taxpayerId: "t", category: .collection, matterType: "x", status: .open, openedDate: "2027-01-05"))
        return records
    }

    private func isDone(_ records: PracticeRecords) -> Bool? {
        Onboarding.steps(for: "t", in: records).first { $0.kind == .authorization }?.isDone
    }

    @Test func aRequestIsNotYetAnAuthorization() throws {
        var records = try records()
        #expect(records.authorization(of: "t") == .missing)
        records.requestedOnline("t", on: "2027-01-05")
        #expect(records.authorization(of: "t") == .requested("2027-01-05"))
        #expect(isDone(records) == false)
        records.approvedOnline("t", on: "2027-01-06")
        #expect(records.authorization(of: "t") == .approved("2027-01-06"))
        #expect(isDone(records) == true)
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
        records.clearOnline("t")
        #expect(records.authorization(of: "t") == .missing)
    }

    @Test func aSignedFormCountsButOneThatWaitsDoesNot() throws {
        var records = try records()
        var form = CaseDocument(
            id: "f", taxpayerId: "t", type: .authorization, description: "Form 2848", fileRef: "f",
            uploadedAt: "2027-01-05T00:00:00Z", awaitingSignatureSince: "2027-01-05")
        records.save(form)
        #expect(records.authorization(of: "t") == .missing)
        form.awaitingSignatureSince = nil
        records.save(form)
        #expect(records.authorization(of: "t") == .signedForm)
        #expect(isDone(records) == true)
    }

    /// irs.gov/taxproaccount: requests go to individuals. A business needs the form.
    @Test func onlyIndividualsCanApproveOnline() {
        #expect(TaxProAccount.canRequest(for: .individual))
        #expect(!TaxProAccount.canRequest(for: .business))
        #expect(TaxProAccount.clientMessage(practitioner: "Jordan Ellis").contains("Jordan Ellis"))
        #expect(TaxProAccount.clientMessage(practitioner: "Jordan Ellis").contains("https://www.irs.gov/account"))
    }

    @Test func theCAFReminderGoesAwayForGoodWhenDismissed() throws {
        var practice = PracticeProfile.empty
        #expect(SetupReminder.due(practice) == [.cafNumber])
        practice.dismiss(.cafNumber)
        #expect(SetupReminder.due(practice).isEmpty)
        #expect(try JSONDecoder().decode(PracticeProfile.self, from: JSONEncoder().encode(practice)) == practice)
        practice = .empty
        practice.cafNumber = "0000-00000R"
        #expect(SetupReminder.due(practice).isEmpty)
        practice.cafNumber = "  "
        #expect(SetupReminder.due(practice) == [.cafNumber])
    }
}
