// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation
import Testing

@testable import AdvocatraStorage

private func directory() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
}

private let scan = Data("%PDF-1.7 a letter to Ada Example".utf8)

private let certificate = Data("%PDF-1.7 a certificate of completion".utf8)

private func filled(_ store: PracticeStore) throws -> PracticeRecords {
    let ref = try store.saveDocument(scan)
    let paper = try store.saveDocument(certificate)
    let records = PracticeRecords(
        taxpayers: [try Taxpayer(id: "t", type: .individual, name: "Ada Example")],
        documents: [
            CaseDocument(
                id: "d", taxpayerId: "t", type: .notice, description: "Letter", fileRef: ref,
                uploadedAt: "2027-01-01T00:00:00Z")
        ],
        education: ContinuingEducation(
            enrolledOn: "2025-03-17", group: .zeroToThree,
            courses: [CECourse(id: "c", title: "Basis", day: "2026-05-20", subject: .taxLaw, hours: 8, certificate: paper)]))
    try store.save(records)
    return records
}

@Suite struct BackupTests {
    private let password = "correct horse battery staple"
    private let day = "2027-01-05"

    private func make(_ store: PracticeStore, _ password: String?) throws -> URL {
        return try Backup.make(from: store, password: password, today: day, work: 4)
    }

    private func file(_ data: Data) throws -> URL {
        let url = directory()
        try data.write(to: url)
        return url
    }

    @Test(arguments: [true, false])
    func aNewDeviceGetsEverythingBack(isLocked: Bool) throws {
        let old = PracticeStore(directory: directory())
        let records = try filled(old)
        let file = try make(old, isLocked ? password : nil)
        #expect(Backup.isLocked(file) == isLocked)

        let new = PracticeStore(directory: directory())
        try Backup.restore(file, passwords: isLocked ? [password] : [], into: new)
        #expect(try new.load() == records)
        #expect(try new.loadDocument(records.documents[0].fileRef) == scan)
        #expect(try new.loadDocument(#require(records.education?.courses[0].certificate)) == certificate)
        #expect(new.digest() == old.digest())
    }

    @Test func aLockedFileShowsNothingOfTheClient() throws {
        let store = PracticeStore(directory: directory())
        _ = try filled(store)
        let file = try make(store, password)
        for secret in ["Ada", "Example", "Letter", "%PDF", "records", password] {
            #expect(try Data(contentsOf: file).range(of: Data(secret.utf8)) == nil)
        }
    }

    @Test func theWrongPasswordRestoresNothing() throws {
        let store = PracticeStore(directory: directory())
        _ = try filled(store)
        let file = try make(store, password)
        let new = PracticeStore(directory: directory())
        #expect(throws: Backup.Problem.wrongKey) { try Backup.restore(file, passwords: ["something else"], into: new) }
        #expect(throws: Backup.Problem.wrongKey) { try Backup.restore(file, passwords: [], into: new) }
        #expect(try new.load() == nil)
    }

    @Test func recordsAreNeverReplaced() throws {
        let store = PracticeStore(directory: directory())
        _ = try filled(store)
        let file = try make(store, nil)
        #expect(throws: Backup.Problem.alreadyInUse) { try Backup.restore(file, passwords: [], into: store) }
    }

    @Test func damagedRecordsMakeRoomForABackupAndAreKept() throws {
        let old = PracticeStore(directory: directory())
        let records = try filled(old)
        let whole = try make(old, nil)

        let folder = directory()
        let store = PracticeStore(directory: folder)
        #expect(try !store.isDamaged())
        let damaged = Data("{\"taxpayers\":".utf8)
        try damaged.write(to: folder.appendingPathComponent("records.json"))
        #expect(try store.isDamaged())
        // A file that is no backup changes nothing.
        #expect(throws: (any Error).self) { try Backup.restore(file(Data("no".utf8)), passwords: [], into: store) }
        #expect(try store.isDamaged())
        try Backup.restore(whole, passwords: [], into: store)
        #expect(try store.load() == records)
        #expect(try Data(contentsOf: folder.appendingPathComponent("records-damaged-1.json")) == damaged)
        #expect(throws: Backup.Problem.alreadyInUse) { try Backup.restore(whole, passwords: [], into: store) }
    }

    @Test func aBackupIsNotMadeWhenADocumentIsGone() throws {
        let store = PracticeStore(directory: directory())
        let records = try filled(store)
        store.deleteDocument(records.documents[0].fileRef)
        #expect(throws: DocumentProblem.self) { try make(store, nil) }
    }

    @Test func aBackupWithoutACertificateIsNotMadeAndNotRestored() throws {
        let store = PracticeStore(directory: directory())
        let paper = try #require(filled(store).education?.courses[0].certificate)
        var archive = try BackupArchive(reading: Data(contentsOf: make(store, nil)))
        archive.documents[paper] = nil
        let packed = try file(archive.encoded(on: day))
        let new = PracticeStore(directory: directory())
        #expect(throws: Backup.Problem.incomplete) { try Backup.restore(packed, passwords: [], into: new) }
        store.deleteDocument(paper)
        #expect(throws: DocumentProblem.self) { try make(store, nil) }
    }

    @Test func aBackupWithoutOneOfItsDocumentsIsRefused() throws {
        let store = PracticeStore(directory: directory())
        _ = try filled(store)
        var archive = try BackupArchive(reading: Data(contentsOf: make(store, nil)))
        archive.documents = [:]
        let packed = try file(archive.encoded(on: day))
        let new = PracticeStore(directory: directory())
        #expect(throws: Backup.Problem.incomplete) { try Backup.restore(packed, passwords: [], into: new) }
        #expect(try new.load() == nil)
    }

    /// Several documents, longer than one piece of the lock. `BackupArchiveTests` checks that no more than one is read at a time.
    @Test(arguments: [true, false])
    func manyScansComeBackAndNothingIsLeftBehind(isLocked: Bool) throws {
        let store = PracticeStore(directory: directory())
        var records = try filled(store)
        for number in 0..<20 {
            let scan = Data((0..<100_000 + number).map { UInt8(truncatingIfNeeded: $0 &* 7 &+ number) })
            records.save(
                CaseDocument(
                    id: "s\(number)", taxpayerId: "t", type: .notice, description: "Scan", fileRef: try store.saveDocument(scan),
                    uploadedAt: "2027-01-01T00:00:00Z"))
        }
        try store.save(records)
        let made = try make(store, isLocked ? password : nil)
        #expect(made.lastPathComponent == "Advocatra 2027-01-05.zip" + (isLocked ? ".age" : ""))
        let new = PracticeStore(directory: directory())
        try Backup.restore(Backup.copy(of: made), passwords: ["another", password], into: new)
        #expect(try new.load() == records)
        for document in records.documents { #expect(try new.loadDocument(document.fileRef) == store.loadDocument(document.fileRef)) }
        Backup.discard(made)
        #expect(!FileManager.default.fileExists(atPath: made.deletingLastPathComponent().path))
        // Only its own temporary files.
        let other = try file(Data([1]))
        Backup.discard(other)
        #expect(FileManager.default.fileExists(atPath: other.path))
    }

    // MARK: By itself

    @Test func aFolderGetsOneFileADayAndLosesOldOnes() throws {
        let store = PracticeStore(directory: directory())
        let records = try filled(store)
        let folder = directory()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // A file that is not ours stays, whatever its age.
        try Data().write(to: folder.appendingPathComponent("Advocatra 2010-01-01.zip.age"))
        let place = try BackupFolder.remember(folder)
        let code = BackupKeys.make()
        var plan = BackupPlan(mark: place.mark, folder: place.name, key: BackupKeys.name(of: code))
        for day in ["2027-01-05", "2027-01-05"] + (1...20).map({ String(format: "2034-03-%02d", $0) }) {
            plan = try Backup.run(plan, from: store, password: code.text, today: day, work: 1)
        }
        #expect(plan.contents == store.digest())
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        #expect(names.count == 14 + 1 && names.first == "Advocatra 2010-01-01.zip.age")

        let file = folder.appendingPathComponent("Advocatra 2034-03-20.zip.age")
        #expect(Backup.isLocked(file))
        let new = PracticeStore(directory: directory())
        try Backup.restore(file, passwords: [BackupKeys.make().text, code.text], into: new)
        #expect(try new.load() == records)
    }

    /// A plan of 2026-12-28 has no key in it.
    @Test func onlyICloudDriveGetsAnOpenFile() throws {
        let store = PracticeStore(directory: directory())
        let records = try filled(store)
        let folder = directory()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let mark = try BackupFolder.remember(folder).mark.base64EncodedString()
        let old = Data(#"{"mark":"\#(mark)","folder":"Backups","isLocked":false,"days":[]}"#.utf8)
        let plan = try JSONDecoder().decode(BackupPlan.self, from: old)
        for answer in [false, nil] {
            #expect(throws: Backup.Problem.needsCode) { try Backup.run(plan, from: store, password: "x", today: day, isInICloud: { _ in answer }) }
        }
        // This folder is really not in iCloud Drive.
        #expect(BackupFolder.isInICloud(plan.mark) == false)
        #expect(throws: Backup.Problem.needsCode) { try Backup.run(plan, from: store, password: "x", today: day) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)

        _ = try Backup.run(plan, from: store, password: nil, today: day, isInICloud: { _ in true })
        let new = PracticeStore(directory: directory())
        try Backup.restore(folder: plan.mark, day: day, into: new)
        #expect(try new.load() == records)
    }

    // MARK: Folders that can be read without Advocatra

    private func newFolder() throws -> (url: URL, plan: BackupPlan) {
        let folder = directory()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let place = try BackupFolder.remember(folder)
        return (folder, BackupPlan(mark: place.mark, folder: place.name, key: nil))
    }

    private func run(_ plan: BackupPlan, _ store: PracticeStore, _ day: String) throws -> BackupPlan {
        try Backup.run(plan, from: store, password: nil, today: day, isInICloud: { _ in true })
    }

    private func pdfs(_ folder: URL) -> [String] {
        // Paths from the folder on: macOS has two ways to write where a temporary folder is.
        let files = FileManager.default.enumerator(atPath: folder.appendingPathComponent("Advocatra Files").path)?.allObjects as? [String] ?? []
        return files.filter { $0.hasSuffix(".pdf") }.sorted()
    }

    /// A shared folder: the backup is locked, and the firm reads the client folders (owner, 2027-01-01).
    @Test func theFirmReadsClientFoldersBesideALockedBackup() throws {
        let store = PracticeStore(directory: directory())
        var records = try filled(store)
        let code = BackupKeys.make()
        let folder = directory()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let place = try BackupFolder.remember(folder)
        var plan = BackupPlan(mark: place.mark, folder: place.name, key: BackupKeys.name(of: code))
        plan.sharesWithFirm = true
        func run(_ day: String, isInDrive: Bool = true) throws {
            plan = try Backup.run(plan, from: store, password: code.text, today: day, work: 2, isInICloud: { _ in false }, isInDrive: { _ in isInDrive })
        }
        #expect(throws: Backup.Problem.firmPlace) { try run(day, isInDrive: false) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)

        try run(day)
        func files() -> [String] {
            (FileManager.default.enumerator(atPath: folder.path)?.allObjects as? [String] ?? []).filter { $0.contains(".") }.sorted()
        }
        let paper = "Advocatra for My Firm/Clients/Ada Example/2027-01-01 Letter.pdf"
        #expect(files().contains(paper) && files().contains { $0.hasSuffix(".age") })
        #expect(!files().contains { $0.contains("Private") || $0.hasSuffix(".json") || $0.contains("Practice") })
        #expect(!Backup.hasOpenRecords(in: plan.mark))

        // What a colleague adds stays. What becomes private goes.
        let note = folder.appendingPathComponent("Advocatra for My Firm/Clients/Ada Example/From a colleague.txt")
        try Data("x".utf8).write(to: note)
        records.documents[0].isPrivate = true
        try store.save(records)
        try run("2027-02-01")
        #expect(!files().contains(paper))
        #expect(FileManager.default.fileExists(atPath: note.path))

        // The locked backup is whole.
        let locked = try #require(files().last { $0.hasSuffix(".age") })
        let new = PracticeStore(directory: directory())
        try Backup.restore(folder.appendingPathComponent(locked), passwords: [code.text], into: new)
        #expect(try new.load() == records)
    }

    @Test func aFolderHoldsEveryPaperOnceHoweverManyDays() throws {
        let store = PracticeStore(directory: directory())
        var records = try filled(store)
        var (folder, plan) = try newFolder()
        for day in 1...20 {
            records.taxpayers[0].notes = "Day \(day)"
            try store.save(records)
            plan = try run(plan, store, String(format: "2027-01-%02d", day))
        }
        #expect(pdfs(folder) == ["Clients/Ada Example/2027-01-01 Letter.pdf", "Practice/Continuing Education/2026-05-20 Basis.pdf"])
        #expect(try Data(contentsOf: folder.appendingPathComponent("Advocatra Files/Clients/Ada Example/2027-01-01 Letter.pdf")) == scan)
        #expect(plan.contents == store.digest())
        let days = try Backup.days(in: plan.mark)
        #expect(days.count == 14 && days.first == "2027-01-20" && days.last == "2027-01-07")
        let text = try String(contentsOf: folder.appendingPathComponent("Advocatra Files/Clients/Ada Example/Private/Whole Record.txt"), encoding: .utf8)
        #expect(text.contains("Day 20"))

        let new = PracticeStore(directory: directory())
        try Backup.restore(folder: plan.mark, day: "2027-01-10", into: new)
        #expect(try new.load()?.taxpayers[0].notes == "Day 10")
        #expect(try new.loadDocument(records.documents[0].fileRef) == scan)
        #expect(throws: Backup.Problem.alreadyInUse) { try Backup.restore(folder: plan.mark, day: "2027-01-10", into: new) }
    }

    @Test func aDeletedPaperComesBackWithAnOlderDay() throws {
        let store = PracticeStore(directory: directory())
        let before = try filled(store)
        var (folder, plan) = try newFolder()
        plan = try run(plan, store, "2027-01-05")
        var after = before
        after.documents = []
        try store.save(after)
        store.deleteDocument(before.documents[0].fileRef)
        plan = try run(plan, store, "2027-01-06")
        #expect(pdfs(folder).contains("Removed/Clients/Ada Example/2027-01-01 Letter.pdf") && pdfs(folder).count == 2)

        let new = PracticeStore(directory: directory())
        try Backup.restore(folder: plan.mark, day: "2027-01-05", into: new)
        #expect(try new.load() == before && new.loadDocument(before.documents[0].fileRef) == scan)
        // When no day needs it any more, it goes.
        for day in 1...28 { plan = try run(plan, store, String(format: "2034-02-%02d", day)) }
        #expect(pdfs(folder) == ["Practice/Continuing Education/2026-05-20 Basis.pdf"])
    }

    /// Whoever moves, renames or changes files in the folder loses nothing, and still gets a whole backup.
    @Test func filesOfOthersAreLeftAlone() throws {
        let store = PracticeStore(directory: directory())
        let records = try filled(store)
        var (folder, plan) = try newFolder()
        plan = try run(plan, store, "2027-01-05")
        let letter = folder.appendingPathComponent("Advocatra Files/Clients/Ada Example/2027-01-01 Letter.pdf")
        let mine = Data("%PDF-1.7 with my own marks on it".utf8) + Data(count: 50)
        try mine.write(to: letter)
        plan = try run(plan, store, "2027-01-06")
        #expect(try Data(contentsOf: letter) == mine)
        #expect(pdfs(folder).contains("Clients/Ada Example/2027-01-01 Letter 2.pdf"))
        #expect(try run(plan, store, "2027-01-06").folders == plan.folders, "nothing is written again")

        let moved = folder.appendingPathComponent("Advocatra Files/Somewhere else.PDF")
        try FileManager.default.moveItem(at: letter.deletingLastPathComponent().appendingPathComponent("2027-01-01 Letter 2.pdf"), to: moved)
        let new = PracticeStore(directory: directory())
        try Backup.restore(folder: plan.mark, day: "2027-01-06", into: new)
        #expect(try new.load() == records)
        try FileManager.default.removeItem(at: moved)
        let none = PracticeStore(directory: directory())
        #expect(throws: Backup.Problem.incomplete) { try Backup.restore(folder: plan.mark, day: "2027-01-06", into: none) }
        #expect(try none.load() == nil)
    }

    /// A new phone chooses the same folder again, and nothing is there twice.
    @Test func theSameFolderAgainWritesNothingTwice() throws {
        let store = PracticeStore(directory: directory())
        _ = try filled(store)
        let (folder, plan) = try newFolder()
        _ = try run(plan, store, "2027-01-05")
        let once = pdfs(folder)
        _ = try run(plan, store, "2027-01-06")
        #expect(pdfs(folder) == once)
    }

    /// Files with everything, from before 2026-12-30, go when their time is over and open until then.
    @Test func olderBackupsKeepTheirPlaceInTheSevenYears() throws {
        let store = PracticeStore(directory: directory())
        _ = try filled(store)
        var (folder, plan) = try newFolder()
        for day in ["2026-12-01", "2026-12-02"] {
            try Data([1]).write(to: folder.appendingPathComponent("Advocatra \(day).zip"))
            plan.made(on: day, contents: nil)
        }
        for day in 1...14 { plan = try run(plan, store, String(format: "2027-01-%02d", day)) }
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        #expect(names == ["Advocatra 2026-12-02.zip", "Advocatra Files"])
    }

    @Test func aPaperThatIsGoneEverywhereStopsTheBackup() throws {
        let store = PracticeStore(directory: directory())
        let records = try filled(store)
        store.deleteDocument(records.documents[0].fileRef)
        let (_, plan) = try newFolder()
        #expect(throws: DocumentProblem.self) { try run(plan, store, "2027-01-05") }
        #expect(try Backup.days(in: plan.mark).isEmpty)
    }

    /// Without the code it stops. It never falls back to an open file.
    @Test func aLockedPlanWithoutItsCodeWritesNothing() throws {
        let store = PracticeStore(directory: directory())
        _ = try filled(store)
        let folder = directory()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let place = try BackupFolder.remember(folder)
        let plan = BackupPlan(mark: place.mark, folder: place.name, key: "k")
        #expect(throws: Backup.Problem.needsCode) { try Backup.run(plan, from: store, password: nil, today: day) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
    }

    @Test func aCodeHasANameThatDoesNotGiveItAway() {
        let code = BackupKeys.make()
        #expect(BackupKeys.name(of: code) == BackupKeys.name(of: code) && BackupKeys.name(of: code).count == 8)
        #expect(BackupKeys.make() != code && BackupKeys.name(of: BackupKeys.make()) != BackupKeys.name(of: code))
        #expect(RecoveryCode(typed: code.text) == code)
    }
}

@Suite struct PracticeStoreTests {
    @Test func nothingIsThereBeforeTheFirstUse() throws {
        let store = PracticeStore(directory: directory())
        #expect(try store.load() == nil && store.digest() == nil)
    }

    @Test func recordsThatCannotBeReadAreAnErrorAndNotEmpty() throws {
        let folder = directory()
        let store = PracticeStore(directory: folder)
        try Data("{".utf8).write(to: folder.appendingPathComponent("records.json"))
        #expect(throws: (any Error).self) { try store.load() }
    }

    @Test func theDigestFollowsTheRecords() throws {
        let store = PracticeStore(directory: directory())
        var records = try filled(store)
        let before = store.digest()
        try store.save(records)
        #expect(store.digest() == before)
        records.taxpayers[0].notes = "x"
        try store.save(records)
        #expect(store.digest() != before)
    }

    @Test func aDocumentChangedOnDiskIsNoticed() throws {
        let folder = directory()
        let store = PracticeStore(directory: folder)
        let ref = try filled(store).documents[0].fileRef
        try Data("other".utf8).write(to: folder.appendingPathComponent("documents/\(ref).pdf"))
        #expect(throws: DocumentProblem.damaged) { try store.loadDocument(ref) }
    }

    @Test func aReferenceCannotLeaveTheFolder() {
        #expect(throws: DocumentProblem.missing) {
            try PracticeStore(directory: directory()).loadDocument("../records.json")
        }
    }

    @Test func thePlanIsKeptUntilItIsTurnedOff() throws {
        let store = PracticeStore(directory: directory())
        let plan = BackupPlan(mark: Data([1]), folder: "Backups", key: "k")
        try store.saveBackupPlan(plan)
        #expect(store.loadBackupPlan() == plan)
        try store.saveBackupPlan(nil)
        #expect(store.loadBackupPlan() == nil)
    }

    @Test func theSavedCodeIsRemembered() throws {
        let store = PracticeStore(directory: directory())
        #expect(store.savedKey() == nil)
        try store.setSavedKey("0A1B2C3D")
        #expect(store.savedKey() == "0A1B2C3D")
    }
}

@Suite struct SystemCryptographyTests {
    /// The public `age` tool opened these two files. They come from Saldima's scripts/age-answers.py.
    @Test(arguments: ["short", "long"])
    func aFileOfThePublicToolOpens(name: String) throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Age/\(name).age")
        let expected =
            name == "short" ? Data("Alder Lane Insurance\n".utf8) : Data((0..<70_000).map { UInt8($0 * 7 % 251) })
        let locked = try Data(contentsOf: url)
        let age = Age(SystemCryptography())
        #expect(try age.unlock(locked, password: "correct horse battery staple") == expected)
        #expect(throws: Age.Failure.wrongPassword) { try age.unlock(locked, password: "correct horse") }
    }
}
