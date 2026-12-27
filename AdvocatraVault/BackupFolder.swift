// SPDX-License-Identifier: AGPL-3.0-only
//
// A folder from the Files app, in iCloud Drive or anywhere else that it reaches.
// iOS lets the app back in only through a bookmark. The same as in Saldima.
import AdvocatraCore
import Foundation

public enum BackupFolder {
    private struct Failure: Error {}

    public static func remember(_ folder: URL) throws -> (mark: Data, name: String) {
        try inside(folder) { (try folder.bookmarkData(), folder.lastPathComponent) }
    }

    /// Replaces a file of that name in one step. Returns the mark to use from now on, because marks can get old.
    public static func write(_ file: Data, named name: String, in mark: Data) throws -> Data {
        let (folder, isStale) = try folder(mark)
        return try inside(folder) {
            try coordinate(folder.appendingPathComponent(name), .forReplacing) { try file.write(to: $0, options: .atomic) }
            return isStale ? try folder.bookmarkData() : mark
        }
    }

    public static func remove(_ name: String, in mark: Data) throws {
        let folder = try folder(mark).url
        try inside(folder) {
            try coordinate(folder.appendingPathComponent(name), .forDeleting) { try FileManager.default.removeItem(at: $0) }
        }
    }

    private static func folder(_ mark: Data) throws -> (url: URL, isStale: Bool) {
        var isStale = false
        let url = try URL(resolvingBookmarkData: mark, bookmarkDataIsStale: &isStale)
        return (url, isStale)
    }

    private static func inside<Value>(_ folder: URL, _ work: () throws -> Value) throws -> Value {
        // Only a picked folder needs this, and it says false for one of the app's own.
        let isScoped = folder.startAccessingSecurityScopedResource()
        defer { if isScoped { folder.stopAccessingSecurityScopedResource() } }
        return try work()
    }

    /// Takes turns with iCloud and with other apps.
    private static func coordinate(
        _ url: URL, _ options: NSFileCoordinator.WritingOptions, _ work: (URL) throws -> Void
    ) throws {
        var refusal: NSError?
        var result: Result<Void, any Error> = .failure(Failure())
        NSFileCoordinator().coordinate(writingItemAt: url, options: options, error: &refusal) { url in
            result = Result { try work(url) }
        }
        if let refusal { throw refusal }
        try result.get()
    }
}

extension VaultBackup {
    /// Puts today's backup into the plan's folder and takes away the ones whose time is over.
    public static func run(
        _ plan: BackupPlan, from store: LocalVaultStore, masterKeyMaterial: Data, today: String
    ) throws -> BackupPlan {
        var plan = plan
        // Read first: a change made meanwhile is then backed up the next time.
        let contents = store.snapshotDigest()
        let file = try make(from: store, masterKeyMaterial: masterKeyMaterial)
        plan.mark = try BackupFolder.write(file, named: BackupKeeping.fileName(on: today), in: plan.mark)
        plan.made(on: today, contents: contents)
        for day in BackupKeeping.expired(plan.days, today: today) {
            // Someone may have removed it already.
            try? BackupFolder.remove(BackupKeeping.fileName(on: day), in: plan.mark)
            plan.removed(day)
        }
        return plan
    }
}
