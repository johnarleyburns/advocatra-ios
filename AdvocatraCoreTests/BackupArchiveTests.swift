// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct BackupArchiveTests {
    private let ref = String(repeating: "a1", count: 32)

    private func sample() -> BackupArchive {
        BackupArchive(
            manifest: Data("m".utf8), snapshot: Data("s".utf8),
            documents: [ref: Data([0, 1, 2]), String(repeating: "b2", count: 32): Data()])
    }

    @Test func whatGoesInComesOut() throws {
        #expect(try BackupArchive(reading: sample().encoded()) == sample())
        let empty = BackupArchive(manifest: Data("m".utf8), snapshot: nil, documents: [:])
        #expect(try BackupArchive(reading: empty.encoded()) == empty)
    }

    /// A backup file made by version 1. It must open for ever.
    @Test func theFirstFormatStillOpens() throws {
        var file = Data("ADVOCATRA-BACKUP-1\n".utf8)
        file += [0, 0, 0, 2]
        file += [0, 13] + Data("manifest.json".utf8) + [0, 0, 0, 0, 0, 0, 0, 1] + Data("m".utf8)
        file += [0, 74] + Data("documents/\(ref)".utf8) + [0, 0, 0, 0, 0, 0, 0, 2] + [7, 8]
        let read = try BackupArchive(reading: file)
        #expect(read == BackupArchive(manifest: Data("m".utf8), snapshot: nil, documents: [ref: Data([7, 8])]))
        #expect(read.encoded() == file)
    }

    @Test func aFileCutShortAnywhereIsRefused() {
        let whole = sample().encoded()
        for length in 0..<whole.count {
            #expect(throws: BackupArchive.Problem.self) { try BackupArchive(reading: whole.prefix(length)) }
        }
    }

    @Test func extraBytesAndOtherFilesAreRefused() {
        #expect(throws: BackupArchive.Problem.self) { try BackupArchive(reading: sample().encoded() + [0]) }
        #expect(throws: BackupArchive.Problem.self) { try BackupArchive(reading: Data("%PDF-1.7".utf8)) }
    }

    @Test(arguments: ["documents/../../evil", "/etc/passwd", "documents/", "notes.txt"])
    func namesThatAreNotOursAreRefused(_ name: String) {
        var file = Data("ADVOCATRA-BACKUP-1\n".utf8) + [0, 0, 0, 1]
        file += [0, UInt8(name.utf8.count)] + Data(name.utf8) + [0, 0, 0, 0, 0, 0, 0, 0]
        #expect(throws: BackupArchive.Problem.self) { try BackupArchive(reading: file) }
    }

    /// A slice does not start at index 0.
    @Test func aSliceOfALargerFileReadsTheSame() throws {
        let padded = Data([9, 9, 9]) + sample().encoded()
        #expect(try BackupArchive(reading: padded.dropFirst(3)) == sample())
    }
}

@Suite struct BackupReminderTests {
    @Test func remindsOnceThereIsSomethingToLose() {
        #expect(BackupReminder.text(lastBackup: nil, today: "2027-01-05", clientCount: 0) == nil)
        #expect(BackupReminder.text(lastBackup: nil, today: "2027-01-05", clientCount: 1) == "Not backed up yet")
        #expect(BackupReminder.text(lastBackup: "2027-01-05", today: "2027-01-05", clientCount: 1) == nil)
        #expect(BackupReminder.text(lastBackup: "2027-01-05", today: "2027-01-07", clientCount: 1) == nil)
        #expect(
            BackupReminder.text(lastBackup: "2027-01-05", today: "2027-01-12", clientCount: 1)
                == "Last backup 7 days ago")
    }
}
