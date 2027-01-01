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
        /// Client folders for the firm belong into iCloud Drive, which encrypts them.
        case firmPlace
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
        _ plan: BackupPlan, from store: PracticeStore, password: String?, today: String, calendar: Calendar = .current, work: Int = 16,
        isInICloud: (Data) -> Bool? = BackupFolder.isInICloud, isInDrive: (Data) -> Bool? = BackupFolder.isInDrive
    ) throws -> BackupPlan {
        guard plan.isLocked ? password != nil : isInICloud(plan.mark) == true else { throw Problem.needsCode }
        guard plan.isLocked else { return try runFolders(plan, from: store, today: today, calendar: calendar) }
        let sharesWithFirm = plan.sharesWithFirm == true
        guard !sharesWithFirm || isInDrive(plan.mark) == true else { throw Problem.firmPlace }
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
        return sharesWithFirm ? try updateFirm(plan, from: store, calendar: calendar) : plan
    }

    /// Readable client folders beside the locked file, for the people of the firm who share the folder (owner, 2027-01-01).
    private static func updateFirm(_ plan: BackupPlan, from store: PracticeStore, calendar: Calendar) throws -> BackupPlan {
        guard let records = try store.load() else { throw Problem.incomplete }
        var plan = plan
        (plan.firm, plan.mark) = try BackupFolder.visit(plan.mark) { chosen in
            let folder = BackupFolder.Visit(root: chosen.root.appendingPathComponent(ClientFolders.firmFolder, isDirectory: true))
            var state = plan.firm ?? ClientFolders()
            try update(
                &state, in: folder, papers: ClientFolders.firmPapers(in: records), texts: ClientFolders.firmTexts(in: records, calendar: calendar),
                keptDays: [], from: store)
            state.tidyUp()
            return state
        }
        return plan
    }

    /// Whether a folder has open backups with everything in them, from a time when it was not shared.
    public static func hasOpenRecords(in mark: Data) -> Bool {
        let found = try? BackupFolder.visit(mark) { chosen in
            chosen.exists("\(ClientFolders.folder)/\(ClientFolders.recordsFolder)") || chosen.names(in: "").contains { $0.hasPrefix("Advocatra ") && $0.hasSuffix(".zip") }
        }.value
        return found ?? false
    }

    // MARK: Folders that can be read without Advocatra

    /// One folder for each client. Every document is written once, and each day only adds the records.
    private static func runFolders(_ plan: BackupPlan, from store: PracticeStore, today: String, calendar: Calendar) throws -> BackupPlan {
        guard let data = try store.loadData() else { throw Problem.incomplete }
        let records = try PracticeStore.decode(data)
        var plan = plan
        let days = Set(plan.days + [today]).sorted()
        let expired = BackupKeeping.expired(days, today: today)
        let before = plan.folders ?? ClientFolders()

        let (folders, mark) = try BackupFolder.visit(plan.mark) { chosen in
            let folder = BackupFolder.Visit(root: chosen.root.appendingPathComponent(ClientFolders.folder, isDirectory: true))
            var state = before
            let wanted = ClientFolders.papers(in: records)
            try update(
                &state, in: folder, papers: wanted, texts: ClientFolders.texts(in: records, calendar: calendar),
                keptDays: days.filter { !expired.contains($0) }, from: store)

            let places = Dictionary(grouping: state.papers.values, by: \.ref).mapValues { $0.map(\.at).sorted() }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes, .prettyPrinted]
            try folder.write(encoder.encode(places), to: indexFile)
            // Last, so that a day that is there is whole.
            try folder.write(data, to: ClientFolders.recordsFile(on: today))
            state.used(Set(wanted.values), on: today)

            for day in expired {
                // Someone may have removed it already. Days from before 2026-12-30 have a file with everything.
                try? folder.remove(ClientFolders.recordsFile(on: day))
                let old = BackupKeeping.fileName(on: day, isLocked: false)
                if chosen.exists(old) { try? chosen.remove(old) }
            }
            state.tidyUp()
            return state
        }
        plan.mark = mark
        plan.folders = folders
        plan.made(on: today, contents: PracticeStore.reference(of: data))
        for day in expired { plan.removed(day) }
        return plan
    }

    /// Brings the PDFs and texts of a folder up to date, and leaves everything alone that Advocatra did not write.
    private static func update(
        _ state: inout ClientFolders, in folder: BackupFolder.Visit, papers wanted: [String: String], texts: [String: String], keptDays: [String],
        from store: PracticeStore
    ) throws {
        // What somebody has removed or changed is not ours any more.
        for (path, paper) in state.papers where folder.size(paper.at) != paper.size { state.removed(path) }
        let known = state.papers

        for change in state.changes(to: wanted, keptDays: keptDays) {
            try pooled {
                switch change {
                case let .write(path, ref):
                    let pdf: Data
                    do {
                        pdf = try store.loadDocument(ref)
                    } catch {
                        // A deleted paper is only in the folder.
                        let copies = (Array(known.values) + Array(state.papers.values)).filter { $0.ref == ref }
                        guard let copy = copies.lazy.compactMap({ try? folder.read($0.at) }).first(where: { PracticeStore.reference(of: $0) == ref })
                        else {
                            // One that only an older backup needs does not stop today's.
                            if wanted[path] == nil { return }
                            throw error
                        }
                        pdf = copy
                    }
                    let stem = path.hasSuffix(".pdf") ? String(path.dropLast(4)) : path
                    // From an earlier try, or from another device before a restore.
                    let place = ClientFolders.free(stem, ".pdf") { !folder.exists($0) || (folder.size($0) == pdf.count && (try? folder.read($0)) == pdf) }
                    if !folder.exists(place) { try folder.write(pdf, to: place) }
                    state.wrote(path, at: place, ref: ref, size: pdf.count)
                case let .remove(path):
                    if let paper = state.papers[path] { try? folder.remove(paper.at) }
                    state.removed(path)
                }
            }
        }

        for (path, text) in texts {
            // The mark in front tells every program that it is UTF-8.
            let bytes = Data("\u{FEFF}\(text)".utf8)
            let digest = PracticeStore.reference(of: bytes)
            guard state.texts[path] != digest || !folder.exists(path) else { continue }
            try folder.write(bytes, to: path)
            state.texts[path] = digest
        }
        for path in state.texts.keys where texts[path] == nil {
            try? folder.remove(path)
            state.texts[path] = nil
        }
    }

    private static let indexFile = "\(ClientFolders.recordsFolder)/Index.json"

    /// The folder itself, or the one that was chosen for backups.
    private static func files(_ picked: BackupFolder.Visit) -> BackupFolder.Visit {
        let inside = BackupFolder.Visit(root: picked.root.appendingPathComponent(ClientFolders.folder, isDirectory: true))
        return picked.exists(ClientFolders.recordsFolder) ? picked : inside
    }

    /// The days that can be restored from a folder, the newest first.
    public static func days(in mark: Data) throws -> [String] {
        try BackupFolder.visit(mark) { files($0).names(in: ClientFolders.recordsFolder).compactMap(ClientFolders.day(ofRecordsFile:)).sorted(by: >) }.value
    }

    /// Finds every document by what is in it, so it does not matter if somebody has renamed or moved files.
    public static func restore(folder mark: Data, day: String, into store: PracticeStore) throws {
        guard try store.loadData() == nil || store.isDamaged() else { throw Problem.alreadyInUse }
        _ = try BackupFolder.visit(mark) { picked in
            let folder = files(picked)
            let records = try PracticeStore.decode(folder.read(ClientFolders.recordsFile(on: day)))
            let index = (try? folder.read(indexFile)).flatMap { try? JSONDecoder().decode([String: [String]].self, from: $0) } ?? [:]
            var missing = records.fileRefs
            for ref in records.fileRefs {
                try pooled {
                    for path in index[ref] ?? [] {
                        guard let pdf = try? folder.read(path), PracticeStore.reference(of: pdf) == ref else { continue }
                        try store.saveDocument(pdf)
                        missing.remove(ref)
                        return
                    }
                }
            }
            if !missing.isEmpty {
                try folder.eachPDF { pdf in
                    if missing.remove(PracticeStore.reference(of: pdf)) != nil { try store.saveDocument(pdf) }
                    return !missing.isEmpty
                }
            }
            guard missing.isEmpty else { throw Problem.incomplete }
            try store.setDamagedAside()
            try store.save(records)
        }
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
