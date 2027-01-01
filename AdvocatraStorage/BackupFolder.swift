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

    /// iCloud Drive encrypts what it holds, on the way and on Apple's servers: support.apple.com/102651. iOS does not say which other service
    /// a folder belongs to, or what that one does, so only this one counts.
    ///
    /// Only for a folder of his own: in one that is shared, other people would read everything.
    public static func isInICloud(_ folder: URL) -> Bool { isInDrive(folder) && !isShared(folder) }

    private static func isInDrive(_ folder: URL) -> Bool {
        folder.standardizedFileURL.path.contains("/Library/Mobile Documents/") && FileManager.default.isUbiquitousItem(at: folder)
    }

    /// Shared with other people, itself or with a folder that it is in.
    public static func isShared(_ folder: URL) -> Bool {
        var place = folder.standardizedFileURL
        place.removeAllCachedResourceValues()
        while place.path.contains("/Library/Mobile Documents/") {
            if (try? place.resourceValues(forKeys: [.ubiquitousItemIsSharedKey]))?.ubiquitousItemIsShared == true { return true }
            place.deleteLastPathComponent()
        }
        return false
    }

    /// Nil when the folder cannot be reached now.
    public static func isInICloud(_ mark: Data) -> Bool? {
        guard let url = try? folder(mark).url else { return nil }
        return try? inside(url) { isInICloud(url) }
    }

    /// In iCloud Drive, shared or not. Nil when the folder cannot be reached now.
    public static func isInDrive(_ mark: Data) -> Bool? {
        guard let url = try? folder(mark).url else { return nil }
        return try? inside(url) { isInDrive(url) }
    }

    public static func isShared(_ mark: Data) -> Bool? {
        guard let url = try? folder(mark).url else { return nil }
        return try? inside(url) { isShared(url) }
    }

    /// Replaces a file of that name in one step. Returns the mark to use from now on, because marks can get old.
    static func write(_ file: URL, named name: String, in mark: Data) throws -> Data {
        let (folder, isStale) = try folder(mark)
        return try inside(folder) {
            try write(to: folder.appendingPathComponent(name)) { try Backup.copy(file, to: $0) }
            return isStale ? try folder.bookmarkData() : mark
        }
    }

    /// Whole or not at all: first beside it, then in one step to its name.
    private static func write(to file: URL, _ fill: (URL) throws -> Void) throws {
        try coordinate(file, .forReplacing) { place in
            let part = place.deletingLastPathComponent().appendingPathComponent(".\(place.lastPathComponent).part")
            try? FileManager.default.removeItem(at: part)
            guard FileManager.default.createFile(atPath: part.path, contents: nil) else { throw Failure() }
            do {
                try fill(part)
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
    }

    /// Everything that is done in the folder while the way is open.
    struct Visit {
        let root: URL

        private func url(_ path: String) -> URL { root.appendingPathComponent(path) }

        /// Nil when there is no such file. It does not have to be downloaded for this.
        func size(_ path: String) -> Int? {
            let values = try? url(path).resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
            return values?.isRegularFile == true ? values?.fileSize : nil
        }

        func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: url(path).path) }

        /// Waits for iCloud if the file is not on this device.
        func read(_ path: String) throws -> Data { try read(url(path)) }

        private func read(_ file: URL) throws -> Data {
            var refusal: NSError?
            var result: Result<Data, any Error> = .failure(Failure())
            NSFileCoordinator().coordinate(readingItemAt: file, options: [], error: &refusal) { url in
                result = Result { try Data(contentsOf: url) }
            }
            if let refusal { throw refusal }
            return try result.get()
        }

        /// Read again and compared: a backup that cannot be read is worse than none.
        func write(_ data: Data, to path: String) throws {
            let file = url(path)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try BackupFolder.write(to: file) { try data.write(to: $0) }
            guard try read(path) == data else { throw Failure() }
        }

        /// And the folders that are empty without it.
        func remove(_ path: String) throws {
            let file = url(path)
            try coordinate(file, .forDeleting) { try FileManager.default.removeItem(at: $0) }
            var folder = file.deletingLastPathComponent()
            while folder.path.hasPrefix(root.path + "/"), try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty {
                try FileManager.default.removeItem(at: folder)
                folder.deleteLastPathComponent()
            }
        }

        func names(in folder: String) -> [String] { (try? FileManager.default.contentsOfDirectory(atPath: url(folder).path)) ?? [] }

        /// Every PDF, wherever somebody may have moved it.
        func eachPDF(_ look: (Data) throws -> Bool) rethrows {
            guard let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { return }
            for case let file as URL in files where file.pathExtension.lowercased() == "pdf" {
                guard try pooled({ try (try? read(file)).map(look) ?? true }) else { return }
            }
        }
    }

    /// Returns the mark to use from now on, because marks can get old.
    static func visit<Value>(_ mark: Data, _ work: (Visit) throws -> Value) throws -> (value: Value, mark: Data) {
        let (folder, isStale) = try folder(mark)
        return try inside(folder) { (try work(Visit(root: folder.standardizedFileURL)), isStale ? try folder.bookmarkData() : mark) }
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
