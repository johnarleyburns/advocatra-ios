// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct BackupArchiveTests {
    private let ref = String(repeating: "a1", count: 32)

    private func sample() -> BackupArchive {
        BackupArchive(
            records: Data("{}".utf8),
            documents: [ref: Data([0, 1, 2]), String(repeating: "b2", count: 32): Data()])
    }

    @Test func whatGoesInComesOut() throws {
        #expect(try BackupArchive(reading: sample().encoded(on: "2027-01-05")) == sample())
        let empty = BackupArchive(records: Data("{}".utf8), documents: [:])
        #expect(try BackupArchive(reading: empty.encoded(on: "2027-01-05")) == empty)
    }

    /// Made by Python's zipfile, not by the app. This format must open for ever.
    @Test func aBackupPackedByAnotherProgramOpens() throws {
        let file = try #require(Data(
                base64Encoded: """
                    UEsDBBQAAAAAAAAAJV5Dv6ajAgAAAAIAAAAMAAAAcmVjb3Jkcy5qc29ue31QSwMEFAAAAAAAAAAlXn+JVAgDAAAAAw\
                    AAAE4AAABkb2N1bWVudHMvYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFh\
                    MWExYTFhMWExYTFhMS5wZGYAAQJQSwECFAMUAAAAAAAAACVeQ7+mowIAAAACAAAADAAAAAAAAAAAAAAAgAEAAAAAcm\
                    Vjb3Jkcy5qc29uUEsBAhQDFAAAAAAAAAAlXn+JVAgDAAAAAwAAAE4AAAAAAAAAAAAAAIABLAAAAGRvY3VtZW50cy9h\
                    MWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExYTFhMWExLnBkZl\
                    BLBQYAAAAAAgACALYAAACbAAAAAAA=
                    """))
        #expect(try BackupArchive(reading: file) == BackupArchive(records: Data("{}".utf8), documents: [ref: Data([0, 1, 2])]))
    }

    @Test func aFileCutShortAnywhereIsRefused() throws {
        let whole = try sample().encoded(on: "2027-01-05")
        for length in 0..<whole.count {
            #expect(throws: BackupArchive.Problem.self) { try BackupArchive(reading: whole.prefix(length)) }
        }
    }

    @Test func aChangedByteNeverCrashesAndNeverChangesARecord() throws {
        let whole = try sample().encoded(on: "2027-01-05")
        for index in whole.indices {
            var changed = whole
            changed[index] ^= 0xFF
            if let read = try? BackupArchive(reading: changed) { #expect(read.records == sample().records) }
        }
    }

    @Test(arguments: ["documents/../../evil.pdf", "/etc/passwd", "documents/.pdf", "notes.txt"])
    func namesThatAreNotOursAreRefused(_ name: String) throws {
        let file = try Zip.pack([("records.json", Data("{}".utf8)), (name, Data())], day: "2027-01-05")
        #expect(throws: BackupArchive.Problem.notABackup) { try BackupArchive(reading: file) }
    }

    @Test func otherFilesAreRefused() throws {
        #expect(throws: BackupArchive.Problem.notABackup) { try BackupArchive(reading: Data("%PDF-1.7".utf8)) }
        let file = try Zip.pack([("documents/\(ref).pdf", Data())], day: "2027-01-05")
        #expect(throws: BackupArchive.Problem.notABackup) { try BackupArchive(reading: file) }
    }

    /// A slice does not start at index 0.
    @Test func aSliceOfALargerFileReadsTheSame() throws {
        let padded = Data([9, 9, 9]) + (try sample().encoded(on: "2027-01-05"))
        #expect(try BackupArchive(reading: padded.dropFirst(3)) == sample())
    }

    /// Remembers the most that was read in one go.
    private final class Watched: ByteSource {
        let data: Data
        var most = 0
        var count: Int { data.count }
        init(_ data: Data) { self.data = data }
        func bytes(_ range: Range<Int>) throws -> Data {
            most = max(most, range.count)
            return try MemoryBytes(data).bytes(range)
        }
    }

    /// However large the practice is, no more than one document is in memory.
    @Test func aBackupIsWrittenAndReadOneDocumentAtATime() throws {
        var file = Data(), longest = 0
        var writer = try BackupWriter(records: Data("{}".utf8), day: "2027-01-05") {
            file += $0
            longest = max(longest, $0.count)
        }
        let refs = (10..<60).map { String(repeating: "\($0)", count: 32) }
        for ref in refs { try writer.add(document: Data(repeating: 7, count: 100_000), reference: ref) }
        try writer.finish()
        #expect(file.count > 5_000_000 && longest == 100_000)

        let source = Watched(file)
        let reader = try BackupReader(source)
        #expect(reader.references == Set(refs) && source.most < 70_000, "opening it reads no document")
        for ref in refs { #expect(try reader.document(ref).count == 100_000) }
        #expect(source.most == 100_000)
        #expect(throws: BackupArchive.Problem.damaged) { try reader.document(String(repeating: "ff", count: 32)) }
    }

    @Test func aFileOnDiskReadsLikeOneInMemory() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let whole = try sample().encoded(on: "2027-01-05")
        try whole.write(to: url)
        let file = try FileBytes(url)
        #expect(file.count == whole.count)
        #expect(try file.bytes(0..<whole.count) == whole)
        #expect(try BackupReader(file).document(ref) == Data([0, 1, 2]))
        #expect(throws: (any Error).self) { try file.bytes(0..<whole.count + 1) }
    }

    @Test func theChecksumIsTheStandardOne() {
        #expect(Zip.crc32(Data("123456789".utf8)) == 0xCBF4_3926)
    }

    @Test func aPasswordIsLongEnoughAndTypedTwice() {
        #expect(BackupPassword.problem("short", again: "short") != nil)
        #expect(BackupPassword.problem("long enough", again: "long enuogh") != nil)
        #expect(BackupPassword.problem("long enough", again: "long enough") == nil)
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
