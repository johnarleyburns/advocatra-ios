// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct DocumentRecordsTests {
    private func document(_ id: String, client: String = "t1", matter: String? = nil, at: String) -> CaseDocument {
        CaseDocument(
            id: id, taxpayerId: client, matterId: matter, type: .notice, description: id,
            encryptedObjectRef: "ref-\(id)", uploadedAt: at)
    }

    @Test func documentsAreNewestFirstAndOnlyTheirOwn() {
        var records = VaultRecords.empty
        records.save(document("a", at: "2027-01-01T00:00:00Z"))
        records.save(document("b", matter: "m1", at: "2027-01-03T00:00:00Z"))
        records.save(document("c", client: "t2", at: "2027-01-02T00:00:00Z"))
        #expect(records.documents(taxpayerId: "t1").map(\.id) == ["b", "a"])
        #expect(records.documents(matterId: "m1").map(\.id) == ["b"])
    }

    @Test func aDeletedDocumentLeavesItsFileToBeErased() {
        var records = VaultRecords.empty
        records.save(document("a", at: "2027-01-01T00:00:00Z"))
        records.save(document("b", at: "2027-01-02T00:00:00Z"))
        let before = records
        records.deleteDocument("a")
        #expect(records.documentRefsMissing(since: before) == ["ref-a"])
        #expect(before.documentRefsMissing(since: before).isEmpty)
    }

    @Test func aDocumentAlwaysTiedToAMatterStillDecodes() throws {
        let json = """
            {"id":"d","taxpayerId":"t","matterId":"m","type":"notice","description":"x",
             "encryptedObjectRef":"r","uploadedAt":"2026-11-28T00:00:00Z"}
            """
        #expect(try JSONDecoder().decode(CaseDocument.self, from: Data(json.utf8)).matterId == "m")
    }
}
