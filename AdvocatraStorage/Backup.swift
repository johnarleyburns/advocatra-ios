// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation

/// Backups go from file to file, one document at a time. However much a practice keeps, it never has to fit into memory.
public enum Backup {
    public enum Problem: Error, Equatable {
        /// There are records already, and a backup never replaces them.
        case alreadyInUse
        /// None of the codes or passwords opens it.
        case wrongKey
        /// It has to be locked, and there is nothing to lock it with. It is never written open instead.
        case needsCode
        case incomplete
    }

    /// Everything on disk in one file, opened again and checked before it is
    /// handed over: a backup that cannot be restored is worse than none.
    /// Without a password it is an open ZIP file. `run` allows that only in iCloud Drive.
    ///
    /// The file is in a temporary folder of its own, protected like the records. Whoever takes it calls `discard`.
    /// `work` is how hard a password is to guess. Tests take less.
    public static func make(from store: PracticeStore, password: String?, today: String, work: Int = 16) throws -> URL {
        let file = try makeOpen(from: store, today: today)
        guard let password else { return file }
        defer { discard(file) }
        return try lock(file, password: password, today: today, work: work)
    }

    private static func makeOpen(from store: PracticeStore, today: String) throws -> URL {
        guard let records = try store.loadData() else { throw Problem.incomplete }
        let refs = try PracticeStore.decode(records).fileRefs.sorted()

        let file = try newFile(BackupKeeping.fileName(on: today, isLocked: false))
        do {
            try writing(to: file) { write in
                var writer = try BackupWriter(records: records, day: today, write: write)
                for ref in refs { try pooled { try writer.add(document: store.loadDocument(ref), reference: ref) } }
                try writer.finish()
            }
            let reader = try BackupReader(FileBytes(file))
            guard reader.records == records, reader.references == Set(refs) else { throw Problem.incomplete }
            try check(refs, in: reader)
        } catch {
            discard(file)
            throw error
        }

        return file
    }

    private static func lock(_ file: URL, password: String, today: String, work: Int) throws -> URL {
        let locked = try newFile(BackupKeeping.fileName(on: today, isLocked: true))
        do {
            let age = Age(SystemCryptography())
            let source = try FileBytes(file)
            try writing(to: locked) { write in try age.lock(source, password: password, work: work, write: write) }
            var position = 0
            try age.unlock(FileBytes(locked), password: password) { piece in
                let end = position + piece.count
                guard end <= source.count, try source.bytes(position..<end) == piece else { throw Problem.incomplete }
                position = end
            }
            guard position == source.count else { throw Problem.incomplete }
        } catch {
            discard(locked)
            throw error
        }
        return locked
    }

    public static func isLocked(_ file: URL) -> Bool {
        guard let source = try? FileBytes(file), let start = try? source.bytes(0..<min(64, source.count)) else { return false }
        return Age.isLocked(start)
    }

    /// Puts a backup on a device that has no records, or only damaged ones, which are kept beside it. Everything in it is checked
    /// first, and the records are written last, so a restore that is cut short
    /// leaves nothing that looks whole.
    ///
    /// `passwords` are tried in turn. Backups from before December 29, 2026 can have one of the person's own, or none.
    public static func restore(_ file: URL, passwords: [String], into store: PracticeStore) throws {
        guard try store.loadData() == nil || store.isDamaged() else { throw Problem.alreadyInUse }
        guard isLocked(file) else { return try restore(open: file, into: store) }
        for password in passwords {
            let opened = try newFile("Opened.zip")
            defer { discard(opened) }
            do {
                try writing(to: opened) { write in try Age(SystemCryptography()).unlock(FileBytes(file), password: password, write: write) }
            } catch Age.Failure.wrongPassword {
                continue
            }
            return try restore(open: opened, into: store)
        }
        throw Problem.wrongKey
    }

    private static func restore(open file: URL, into store: PracticeStore) throws {
        let reader = try BackupReader(FileBytes(file))
        let records = try PracticeStore.decode(reader.records)
        guard records.fileRefs.isSubset(of: reader.references) else { throw Problem.incomplete }
        try check(records.fileRefs.sorted(), in: reader)
        for ref in records.fileRefs { try pooled { _ = try store.saveDocument(reader.document(ref)) } }
        try store.setDamagedAside()
        try store.save(records)
    }

    private static func check(_ refs: [String], in reader: BackupReader) throws {
        for ref in refs {
            try pooled { guard try PracticeStore.reference(of: reader.document(ref)) == ref else { throw Problem.incomplete } }
        }
    }

    /// Puts today's backup into the plan's folder and takes away the ones whose time is over. Outside iCloud Drive it has to be locked
    /// (owner, 2026-12-29), and that is looked up each time, because a folder can be moved.
    public static func run(
        _ plan: BackupPlan, from store: PracticeStore, password: String?, today: String, work: Int = 16,
        isInICloud: (Data) -> Bool? = BackupFolder.isInICloud
    ) throws -> BackupPlan {
        guard plan.isLocked ? password != nil : isInICloud(plan.mark) == true else { throw Problem.needsCode }
        var plan = plan
        // Read first: a change made meanwhile is then backed up the next time.
        let contents = store.digest()
        let file = try make(from: store, password: plan.isLocked ? password : nil, today: today, work: work)
        defer { discard(file) }
        func name(_ day: String) -> String { BackupKeeping.fileName(on: day, isLocked: plan.isLocked) }
        plan.mark = try BackupFolder.write(file, named: name(today), in: plan.mark)
        plan.made(on: today, contents: contents)
        for day in BackupKeeping.expired(plan.days, today: today) {
            // Someone may have removed it already.
            try? BackupFolder.remove(name(day), in: plan.mark)
            plan.removed(day)
        }
        return plan
    }

    // MARK: Temporary files

    private static var workFolder: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("Backups", isDirectory: true)
    }

    /// What was left when the app was ended in the middle. Only at the start, when nothing is being made.
    public static func cleanUp() { try? FileManager.default.removeItem(at: workFolder) }

    /// A copy of a picked file, to be read after iOS has closed the way to the original.
    public static func copy(of picked: URL) throws -> URL {
        let file = try newFile("Picked")
        do {
            try copy(picked, to: file)
        } catch {
            discard(file)
            throw error
        }
        return file
    }

    /// Takes the file and its folder away.
    public static func discard(_ file: URL) {
        let folder = file.deletingLastPathComponent()
        guard folder.deletingLastPathComponent().standardizedFileURL == workFolder.standardizedFileURL else { return }
        try? FileManager.default.removeItem(at: folder)
    }

    private static func newFile(_ name: String) throws -> URL {
        let folder = workFolder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        let file = folder.appendingPathComponent(name)
        guard FileManager.default.createFile(atPath: file.path, contents: nil, attributes: [.protectionKey: FileProtectionType.complete])
        else { throw CocoaError(.fileWriteUnknown) }
        return file
    }

    private static func writing(to file: URL, _ work: (@escaping (Data) throws -> Void) throws -> Void) throws {
        let handle = try FileHandle(forWritingTo: file)
        defer { try? handle.close() }
        try work { piece in try pooled { try handle.write(contentsOf: piece) } }
        // On the disk, not only on its way there, before it is checked.
        try handle.synchronize()
    }

    static func copy(_ from: URL, to file: URL) throws {
        let source = try FileBytes(from)
        try writing(to: file) { write in
            var start = 0
            while start < source.count {
                let end = min(start + 1 << 20, source.count)
                try write(source.bytes(start..<end))
                start = end
            }
        }
    }
}
