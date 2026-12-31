// SPDX-License-Identifier: AGPL-3.0-only
//
// Backs up an invented practice, and restores it on a device that has nothing. Debug builds only, and only when started with
// `-AdvocatraRehearsal backup|restore|check`. scripts/rehearse-backup.sh deletes the app or changes the device in between.
//
// It uses the real place for the records and does what the buttons do. A simulator has no iCloud Drive and no passcode, so those two
// are taken for granted here. The file picker is not used either. All three are for the owner's phone.
#if DEBUG
import AdvocatraCore
import AdvocatraStorage
import Foundation

@MainActor
enum Rehearsal {
    private struct Failure: Error { let what: String }

    private struct Contents: Encodable {
        let records: PracticeRecords
        /// Each file by the SHA-256 of what is in it, with its size.
        let files: [String: Int]
    }

    nonisolated static let step = UserDefaults.standard.string(forKey: "AdvocatraRehearsal")
    nonisolated static var isOn: Bool { step != nil }
    private static let isLocked = UserDefaults.standard.bool(forKey: "AdvocatraRehearsalLocked")
    /// On the Mac, so that it is still there when the simulator is gone.
    private static let place = URL(fileURLWithPath: UserDefaults.standard.string(forKey: "AdvocatraRehearsalFolder") ?? "/", isDirectory: true)
    private static var backups: URL { place.appendingPathComponent("Backups", isDirectory: true) }
    private static var codeFile: URL { place.appendingPathComponent("code.txt") }

    static func model() -> AppModel {
        isLocked ? AppModel(store: .default) : AppModel(store: .default, isInICloud: { _ in true })
    }

    static func run(_ model: AppModel) async {
        var result = "ok"
        do {
            await model.open()
            switch step {
            case "backup": try await backUp(model)
            case "restore": try await restore(model)
            default: try expect(model.stage == .open, "the restored records open again")
            }
            try expect(try PracticeStore.default.load() == model.records, "what shows is what is on disk")
            try write(model.records)
        } catch let failure as Failure {
            result = "FAILED: \(failure.what). \(model.backupProblem ?? model.errorMessage ?? model.saveError ?? "")"
        } catch {
            result = "FAILED: \(error)"
        }
        try? Data(result.utf8).write(to: place.appendingPathComponent("\(step ?? "").txt"), options: .atomic)
    }

    private static func expect(_ isTrue: Bool, _ what: String) throws {
        guard isTrue else { throw Failure(what: "Not so: \(what)") }
    }

    private static func backUp(_ model: AppModel) async throws {
        try expect(model.stage == .welcome, "the app begins empty")
        model.start()
        var practice = try DemoPractice.records()
        practice.education = DemoPractice.education
        try DemoPractice.addStudyClient(to: &practice)
        try expect(model.save { $0 = practice }, "the practice is saved")
        try Demo.addPapers(to: model)
        try Demo.addForm(to: model)
        Demo.addCertificate(to: model)
        Demo.addPolicies(to: model)

        if isLocked {
            guard let code = await model.recoveryCode() else { throw Failure(what: "No recovery code") }
            try expect(await model.codeWasSaved(code), "the code is kept")
            try Data(code.text.utf8).write(to: codeFile)
        }
        await model.backUpByItself(in: backups)
        try expect(model.backupProblem == nil && model.lastBackup == model.today, "the first backup is made")

        // Then the work goes on, and the backup that is made by itself takes it in.
        guard let paper = model.records.documents.first else { throw Failure(what: "No papers") }
        let late = try Taxpayer(id: "late", type: .individual, name: "Änne O'Late / Sons")
        try expect(model.save { $0.save(late) }, "a client is added")
        try expect(
            model.addDocument(
                pdf: Demo.placeholder("a paper that came later") ?? Data(), title: "W-2: 2026 / second copy", type: .other, clientId: late.id,
                matterId: nil, taxYear: 2026, isPrivate: true), "a paper is added")
        try expect(model.save { $0.deleteDocument(paper.id) }, "a paper is deleted")
        await model.backUp()
        try expect(model.backupProblem == nil, "the second backup is made")
    }

    private static func restore(_ model: AppModel) async throws {
        try expect(model.stage == .welcome, "nothing is left on the device")
        if isLocked {
            try expect(BackupKeys.all().isEmpty, "the device does not know the code")
            let names = try FileManager.default.contentsOfDirectory(atPath: backups.path).filter { $0.hasSuffix(".age") }
            guard names.count == 1 else { throw Failure(what: "\(names.count) locked files") }
            let file = try Backup.copy(of: backups.appendingPathComponent(names[0]))
            defer { Backup.discard(file) }
            let code = try String(contentsOf: codeFile, encoding: .utf8)
            try expect(await model.restore(file, typed: "") == .needsCode, "it asks for the code")
            try expect(await model.restore(file, typed: RecoveryCode(random: Data(count: 15)).text) == .needsCode, "a wrong code does not open it")
            try expect(model.stage == .welcome, "a wrong code changes nothing")
            try expect(await model.restore(file, typed: code.lowercased()) == .done, "the right code opens it")
        } else {
            let folder = try BackupFolder.remember(backups).mark
            guard let day = try Backup.days(in: folder).first else { throw Failure(what: "No day in the folder") }
            try expect(await model.restore(folder: folder, day: day), "the folder is restored")
        }
    }

    /// What is on disk now, for the script to compare.
    private static func write(_ records: PracticeRecords) throws {
        var files: [String: Int] = [:]
        // Each is checked against its SHA-256 when it is read.
        for ref in records.fileRefs { files[ref] = try PracticeStore.default.loadDocument(ref).count }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
        try encoder.encode(Contents(records: records, files: files)).write(to: place.appendingPathComponent("\(step ?? "").json"))
    }
}
#endif
