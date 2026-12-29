// SPDX-License-Identifier: AGPL-3.0-only
//
// A folder from the Files app, in iCloud Drive or anywhere else that it reaches.
// iOS lets the app back in only through a bookmark. The same as in Saldima.
import Foundation

public enum BackupFolder {
    private struct Failure: Error {}

    public static func remember(_ folder: URL) throws -> (mark: Data, name: String) {
        try inside(folder) { (try folder.bookmarkData(), folder.lastPathComponent) }
    }

    /// iCloud Drive encrypts what it holds, on the way and on Apple's servers: support.apple.com/102651. iOS does not say which other service
    /// a folder belongs to, or what that one does, so only this one counts.
    public static func isInICloud(_ folder: URL) -> Bool {
        folder.standardizedFileURL.path.contains("/Library/Mobile Documents/") && FileManager.default.isUbiquitousItem(at: folder)
    }

    /// Nil when the folder cannot be reached now.
    public static func isInICloud(_ mark: Data) -> Bool? {
        guard let url = try? folder(mark).url else { return nil }
        return try? inside(url) { isInICloud(url) }
    }

    /// Replaces a file of that name in one step. Returns the mark to use from now on, because marks can get old.
    static func write(_ file: URL, named name: String, in mark: Data) throws -> Data {
        let (folder, isStale) = try folder(mark)
        return try inside(folder) {
            try coordinate(folder.appendingPathComponent(name), .forReplacing) { place in
                // Whole or not at all: first beside it, then in one step to its name.
                let part = place.deletingLastPathComponent().appendingPathComponent(".\(place.lastPathComponent).part")
                try? FileManager.default.removeItem(at: part)
                guard FileManager.default.createFile(atPath: part.path, contents: nil) else { throw Failure() }
                do {
                    try Backup.copy(file, to: part)
                    if FileManager.default.fileExists(atPath: place.path) {
                        _ = try FileManager.default.replaceItemAt(place, withItemAt: part)
                    } else {
                        try FileManager.default.moveItem(at: part, to: place)
                    }
                } catch {
                    try? FileManager.default.removeItem(at: part)
                    throw error
                }
            }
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
