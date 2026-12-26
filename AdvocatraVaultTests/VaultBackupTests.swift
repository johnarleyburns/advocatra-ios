// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import Testing

@testable import AdvocatraVault

@Suite struct VaultBackupTests {
    private let passphrase = "correct horse battery staple"
    private let scan = Data("%PDF-1.7 a letter to Ada Example".utf8)

    private func emptyStore() -> LocalVaultStore {
        LocalVaultStore(directory: directory())
    }

    private func directory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    private func filled(_ store: LocalVaultStore) throws -> (CreateVaultResult, VaultRecords) {
        let created = try VaultAccess.createVault(
            vaultId: "v", appVersion: "0.1.0", createdAt: "2027-01-01T00:00:00Z", passphrase: passphrase)
        let ref = try store.saveDocument(
            encrypted: DocumentCipher.encrypt(scan, masterKeyMaterial: created.masterKeyMaterial, vaultId: "v"))
        let records = VaultRecords(
            taxpayers: [try Taxpayer(id: "t", type: .individual, name: "Ada Example")],
            documents: [
                CaseDocument(
                    id: "d", taxpayerId: "t", type: .notice, description: "Letter", encryptedObjectRef: ref,
                    uploadedAt: "2027-01-01T00:00:00Z")
            ])
        try store.saveManifest(created.manifest)
        try store.saveSnapshot(
            VaultSnapshot.encryptRecords(
                records: records, masterKeyMaterial: created.masterKeyMaterial, vaultId: "v"))
        return (created, records)
    }

    @Test(arguments: [true, false])
    func aNewPhoneGetsEverythingBack(usingRecoveryCode: Bool) throws {
        let old = emptyStore()
        let (created, records) = try filled(old)
        let file = try VaultBackup.make(from: old, masterKeyMaterial: created.masterKeyMaterial)

        let new = emptyStore()
        let key = try VaultBackup.restore(
            file, secret: usingRecoveryCode ? created.recoveryCode : passphrase, into: new)
        #expect(key == created.masterKeyMaterial)
        let snapshot = try #require(try new.loadSnapshot())
        #expect(try VaultSnapshot.decryptRecords(envelope: snapshot, masterKeyMaterial: key, vaultId: "v") == records)
        let bytes = try new.loadDocument(records.documents[0].encryptedObjectRef)
        #expect(try DocumentCipher.decrypt(bytes, masterKeyMaterial: key, vaultId: "v") == scan)
    }

    @Test func theFileShowsNothingOfTheClient() throws {
        let store = emptyStore()
        let (created, _) = try filled(store)
        let file = try VaultBackup.make(from: store, masterKeyMaterial: created.masterKeyMaterial)
        for secret in ["Ada", "Example", "Letter", "%PDF", passphrase, created.recoveryCode] {
            #expect(file.range(of: Data(secret.utf8)) == nil)
        }
    }

    @Test func theWrongSecretRestoresNothing() throws {
        let store = emptyStore()
        let (created, _) = try filled(store)
        let file = try VaultBackup.make(from: store, masterKeyMaterial: created.masterKeyMaterial)
        let new = emptyStore()
        #expect(throws: VaultBackup.Problem.wrongSecret) {
            try VaultBackup.restore(file, secret: "not the passphrase", into: new)
        }
        #expect(try new.loadManifest() == nil)
    }

    @Test func aVaultIsNeverReplaced() throws {
        let store = emptyStore()
        let (created, _) = try filled(store)
        let file = try VaultBackup.make(from: store, masterKeyMaterial: created.masterKeyMaterial)
        #expect(throws: VaultBackup.Problem.vaultAlreadyHere) {
            try VaultBackup.restore(file, secret: passphrase, into: store)
        }
    }

    @Test func aBackupIsNotMadeWhenADocumentIsGone() throws {
        let store = emptyStore()
        let (created, records) = try filled(store)
        store.deleteDocument(records.documents[0].encryptedObjectRef)
        #expect(throws: DocumentProblem.self) {
            try VaultBackup.make(from: store, masterKeyMaterial: created.masterKeyMaterial)
        }
    }

    @Test func aDocumentChangedOnDiskIsNoticed() throws {
        let folder = directory()
        let store = LocalVaultStore(directory: folder)
        let (_, records) = try filled(store)
        let ref = records.documents[0].encryptedObjectRef
        try Data("other".utf8).write(to: folder.appendingPathComponent("documents/\(ref)"))
        #expect(throws: DocumentProblem.damaged) { try store.loadDocument(ref) }
    }

    @Test func aDocumentOfAnotherVaultDoesNotOpen() throws {
        let key = Data(repeating: 7, count: 32)
        let file = try DocumentCipher.encrypt(scan, masterKeyMaterial: key, vaultId: "v")
        #expect(throws: (any Error).self) {
            try DocumentCipher.decrypt(file, masterKeyMaterial: key, vaultId: "w")
        }
    }

    @Test func aReferenceCannotLeaveTheFolder() {
        #expect(throws: DocumentProblem.missing) { try emptyStore().loadDocument("../manifest.json") }
    }
}
