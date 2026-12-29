// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Foundation

public enum Backup {
    public enum Problem: Error, Equatable {
        /// There are records already, and a backup never replaces them.
        case alreadyInUse
        case needsPassword
        case wrongPassword
        case incomplete
    }

    /// Everything on disk in one file, opened again and checked before it is
    /// handed over: a backup that cannot be restored is worse than none.
    /// Without a password anyone who has the file can read it.
    ///
    /// `work` is how hard a password is to guess. Tests take less.
    public static func make(from store: PracticeStore, password: String?, today: String, work: Int = 16) throws -> Data {
        guard let records = try store.loadData() else { throw Problem.incomplete }
        var documents: [String: Data] = [:]
        for ref in try PracticeStore.decode(records).fileRefs {
            documents[ref] = try store.loadDocument(ref)
        }
        let archive = BackupArchive(records: records, documents: documents)
        let file = try archive.encoded(on: today)
        guard try BackupArchive(reading: file) == archive else { throw Problem.incomplete }
        guard let password else { return file }
        let age = Age(SystemCryptography())
        let locked = try age.lock(file, password: password, work: work)
        guard try age.unlock(locked, password: password) == file else { throw Problem.incomplete }
        return locked
    }

    public static func isLocked(_ file: Data) -> Bool { Age.isLocked(file) }

    /// Puts a backup on a device that has no records, or only damaged ones, which are kept beside it. Everything in it is checked
    /// first, and the records are written last, so a restore that is cut short
    /// leaves nothing that looks whole.
    public static func restore(_ file: Data, password: String?, into store: PracticeStore) throws {
        guard try store.loadData() == nil || store.isDamaged() else { throw Problem.alreadyInUse }
        var file = file
        if isLocked(file) {
            guard let password else { throw Problem.needsPassword }
            do {
                file = try Age(SystemCryptography()).unlock(file, password: password)
            } catch Age.Failure.wrongPassword {
                throw Problem.wrongPassword
            }
        }
        let archive = try BackupArchive(reading: file)
        let records = try PracticeStore.decode(archive.records)
        for ref in records.fileRefs {
            guard let pdf = archive.documents[ref], PracticeStore.reference(of: pdf) == ref else { throw Problem.incomplete }
        }
        for ref in records.fileRefs {
            if let pdf = archive.documents[ref] { try store.saveDocument(pdf) }
        }
        try store.setDamagedAside()
        try store.save(records)
    }

    /// Puts today's backup into the plan's folder and takes away the ones whose time is over.
    public static func run(
        _ plan: BackupPlan, from store: PracticeStore, password: String?, today: String, work: Int = 16
    ) throws -> BackupPlan {
        guard !plan.isLocked || password != nil else { throw Problem.needsPassword }
        var plan = plan
        // Read first: a change made meanwhile is then backed up the next time.
        let contents = store.digest()
        let file = try make(from: store, password: plan.isLocked ? password : nil, today: today, work: work)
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
}
