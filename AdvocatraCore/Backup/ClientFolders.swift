// SPDX-License-Identifier: AGPL-3.0-only
//
// A backup in iCloud Drive as ordinary folders, one for each client, that anybody can read without Advocatra (owner, 2026-12-30).
// Every PDF is there once. What changes from day to day is a small file with the records.
import Foundation

/// What is in the backup folder, as far as Advocatra put it there. It never touches anything else.
public struct ClientFolders: Codable, Sendable, Equatable {
    public struct Paper: Codable, Sendable, Equatable {
        /// The SHA-256 of the PDF.
        public let ref: String
        /// Where it really is, if somebody else's file had the name.
        public let at: String
        public let size: Int
    }

    /// The days on which the records needed a file.
    struct Use: Codable, Sendable, Equatable {
        var first: String
        var last: String
    }

    public enum Change: Sendable, Equatable {
        case write(path: String, ref: String)
        case remove(path: String)
    }

    /// By the path that each should have.
    public private(set) var papers: [String: Paper] = [:]
    /// Digests of the readable records, by path.
    public var texts: [String: String] = [:]
    private var uses: [String: Use] = [:]

    public init() {}

    // MARK: Where things go

    /// Beside the days' files of older backups, in the folder that the owner chose.
    public static let folder = "Advocatra Files"
    public static let recordsFolder = "Advocatra Records"
    public static let readMe = "Read Me.txt"
    private static let removedFolder = "Removed"
    private static let privateFolder = "Private"

    public static func recordsFile(on day: String) -> String { "\(recordsFolder)/Records \(day).json" }

    /// The day of a file with records. Nil for any other file.
    public static func day(ofRecordsFile name: String) -> String? {
        guard name.hasPrefix("Records "), name.hasSuffix(".json") else { return nil }
        let day = String(name.dropFirst("Records ".count).dropLast(".json".count))
        return CaseDay.adding(0, to: day) == day ? day : nil
    }

    /// Path and reference of every PDF the records need.
    public static func papers(in records: PracticeRecords) -> [String: String] {
        var paths = Paths()
        let clients = clientFolders(in: records)
        for client in records.taxpayers {
            guard let folder = clients[client.id] else { continue }
            let papers = records.documents.filter { $0.taxpayerId == client.id }.sorted { ($0.uploadedAt, $0.id) < ($1.uploadedAt, $1.id) }
            let matters = matterFolders(of: client.id, in: records)
            for paper in papers {
                let place = [folder, paper.isKeptPrivate ? privateFolder : nil, paper.matterId.flatMap { matters[$0] }].compactMap(\.self)
                paths.add("\(paper.uploadedAt.prefix(10)) \(paper.description)", in: place.joined(separator: "/"), ref: paper.fileRef)
            }
        }
        // Nobody should lose a paper because its client is missing.
        let known = Set(records.taxpayers.map(\.id))
        for paper in records.documents where !known.contains(paper.taxpayerId) {
            paths.add("\(paper.uploadedAt.prefix(10)) \(paper.description)", in: "Practice/Other", ref: paper.fileRef)
        }
        for course in (records.education?.courses ?? []).sorted(by: { ($0.day, $0.id) < ($1.day, $1.id) }) {
            if let ref = course.certificate { paths.add("\(course.day) \(course.title)", in: "Practice/Continuing Education", ref: ref) }
        }
        for policy in (records.policies?.adopted ?? []).sorted(by: { ($0.adoptedOn, $0.id) < ($1.adoptedOn, $1.id) }) {
            paths.add("\(policy.adoptedOn) \(policy.title)", in: "Practice/Policies", ref: policy.fileRef)
        }
        return paths.refs
    }

    private struct Paths {
        var refs: [String: String] = [:]
        private var taken: Set<String> = []

        mutating func add(_ title: String, in folder: String, ref: String) {
            let path = ClientFolders.free("\(folder)/\(ClientFolders.name(title))", ".pdf") { !taken.contains($0.lowercased()) }
            taken.insert(path.lowercased())
            refs[path] = ref
        }
    }

    /// "Letter.pdf", or "Letter 2.pdf" if there is one.
    public static func free(_ stem: String, _ ending: String, where isFree: (String) -> Bool) -> String {
        var (path, number) = (stem + ending, 1)
        while !isFree(path) {
            number += 1
            path = "\(stem) \(number)\(ending)"
        }
        return path
    }

    private static func clientFolders(in records: PracticeRecords) -> [String: String] {
        var (folders, taken): ([String: String], Set<String>) = ([:], [])
        for client in records.taxpayers.sorted(by: { $0.id < $1.id }) {
            let folder = free("\(client.isStudy ? "Study Clients" : "Clients")/\(name(client.name))", "") { !taken.contains($0.lowercased()) }
            taken.insert(folder.lowercased())
            folders[client.id] = folder
        }
        return folders
    }

    private static func matterFolders(of clientId: String, in records: PracticeRecords) -> [String: String] {
        var (folders, taken): ([String: String], Set<String>) = ([:], [privateFolder.lowercased()])
        for matter in records.matters(taxpayerId: clientId).sorted(by: { ($0.openedDate, $0.id) < ($1.openedDate, $1.id) }) {
            let folder = free(name(matter.heading), "") { !taken.contains($0.lowercased()) }
            taken.insert(folder.lowercased())
            folders[matter.id] = folder
        }
        return folders
    }

    /// A name that iPhone, Mac and Windows all take.
    static func name(_ text: String) -> String {
        var name = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        name = String(name.map { "/:\\?*\"<>|".contains($0) || $0.asciiValue.map { $0 < 32 } == true ? "-" : $0 })
        let edges: Set<Character> = [".", " "]
        while let last = name.last, edges.contains(last) { name.removeLast() }
        while let first = name.first, edges.contains(first) { name.removeFirst() }
        while name.utf8.count > 160 { name.removeLast() }
        return name.isEmpty ? "Untitled" : name
    }

    // MARK: To read without the app

    /// The records of every client in words, by path. What is private is only in the folder of that name.
    public static func texts(in records: PracticeRecords, calendar: Calendar) -> [String: String] {
        var texts = [readMe: about]
        for (id, folder) in clientFolders(in: records) {
            var whole = BinderOptions(audience: .ownFile, matterId: nil)
            whole.showsFullNumbers = true
            let open = BinderOptions(audience: .outside, matterId: nil)
            texts["\(folder)/Record.txt"] = Binder.record(clientId: id, options: open, in: records, calendar: calendar).map(readable)
            texts["\(folder)/\(privateFolder)/Whole Record.txt"] =
                Binder.record(clientId: id, options: whole, in: records, calendar: calendar).map(readable)
        }
        return texts
    }

    /// Headings are underlined instead of marked.
    private static func readable(_ text: String) -> String {
        text.split(separator: "\n", omittingEmptySubsequences: false).map { line in
            guard line.hasPrefix("# ") else { return String(line) }
            let title = line.dropFirst(2)
            return "\(title)\n\(String(repeating: "-", count: min(title.count, 60)))"
        }.joined(separator: "\n") + "\n"
    }

    // MARK: For the firm

    /// In a folder that people share, beside the locked backup (owner, 2027-01-01).
    public static let firmFolder = "Advocatra for My Firm"

    /// No study clients and nothing private.
    private static func forTheFirm(_ records: PracticeRecords) -> PracticeRecords {
        var open = records
        open.taxpayers.removeAll(where: \.isStudy)
        let clients = Set(open.taxpayers.map(\.id))
        open.documents.removeAll { $0.isKeptPrivate || !clients.contains($0.taxpayerId) }
        return open
    }

    public static func firmPapers(in records: PracticeRecords) -> [String: String] {
        papers(in: forTheFirm(records)).filter { $0.key.hasPrefix("Clients/") }
    }

    public static func firmTexts(in records: PracticeRecords, calendar: Calendar) -> [String: String] {
        let open = forTheFirm(records)
        var texts = [readMe: aboutFirm]
        for (id, folder) in clientFolders(in: open) {
            texts["\(folder)/Record.txt"] = Binder.record(
                clientId: id, options: BinderOptions(audience: .outside, matterId: nil), in: open, calendar: calendar).map(readable)
        }
        return texts
    }

    private static let aboutFirm = """
        These are client files of one firm, from Advocatra. They are confidential, and only for people of the firm who work for these clients.

        Clients: a folder for each client, and in it one for each matter. The papers are ordinary PDF files, and can have tax numbers on them.
        Record.txt: what was recorded about the client, without private entries and with short tax numbers.

        Advocatra writes these files again when something changes, and takes away what was deleted or marked as private. Nothing that is changed
        or added here goes back into the app. Files that you add stay as they are.

        """

    private static let about = """
        This is a backup of Advocatra. You can read all of it without Advocatra.

        Clients: a folder for each client, and in it one for each matter. The papers are ordinary PDF files.
        Record.txt: what was recorded about the client, without anything private.
        Private: what you marked as private, and the whole record with full tax numbers. Do not share that folder.
        Practice: your certificates and policies.
        Removed: papers you deleted, for as long as an older backup needs them. The longest is 7 years.
        Advocatra Records: everything for each day with changes, also what is private, full tax numbers and the practitioner's signature.

        Do not share Advocatra Records, or a folder that it is in.

        To restore: install Advocatra, tap Restore from a Backup, then Choose the Backup Folder, and choose this folder.

        Advocatra writes these files. If you change one, or add your own, Advocatra leaves yours alone and saves its own beside it. Text files are
        written again when the record changes. Changes you make here do not come back into the app.

        """

    // MARK: From one backup to the next

    /// What to do so that the folder holds what is wanted, and what the days that are kept still need. In this order nothing is lost,
    /// even if it stops in the middle.
    public func changes(to wanted: [String: String], keptDays: [String]) -> [Change] {
        let current = Set(wanted.values)
        func isNeededLater(_ ref: String) -> Bool {
            guard !current.contains(ref), let use = uses[ref] else { return false }
            return keptDays.contains { use.first <= $0 && $0 <= use.last }
        }
        let removed = Self.removedFolder + "/"
        var changes: [Change] = []
        var set = Set(papers.filter { $0.key.hasPrefix(removed) && isNeededLater($0.value.ref) }.map(\.value.ref))
        var taken = Set(papers.keys.map { $0.lowercased() })
        for (path, paper) in papers.sorted(by: { $0.key < $1.key }) where !path.hasPrefix(removed) && wanted[path] != paper.ref {
            guard isNeededLater(paper.ref), set.insert(paper.ref).inserted else { continue }
            let stem = path.hasSuffix(".pdf") ? String(path.dropLast(4)) : path
            let place = Self.free(removed + stem, ".pdf") { !taken.contains($0.lowercased()) }
            taken.insert(place.lowercased())
            changes.append(.write(path: place, ref: paper.ref))
        }
        for (path, ref) in wanted.sorted(by: { $0.key < $1.key }) where papers[path]?.ref != ref {
            if papers[path] != nil { changes.append(.remove(path: path)) }
            changes.append(.write(path: path, ref: ref))
        }
        for (path, paper) in papers.sorted(by: { $0.key < $1.key }) where wanted[path] == nil {
            if path.hasPrefix(removed), isNeededLater(paper.ref) { continue }
            changes.append(.remove(path: path))
        }
        return changes
    }

    public mutating func wrote(_ path: String, at place: String, ref: String, size: Int) { papers[path] = Paper(ref: ref, at: place, size: size) }

    public mutating func removed(_ path: String) { papers[path] = nil }

    /// Today's records need these files.
    public mutating func used(_ refs: Set<String>, on day: String) {
        for ref in refs { uses[ref] = Use(first: min(uses[ref]?.first ?? day, day), last: max(uses[ref]?.last ?? day, day)) }
    }

    /// Forgets the times of files that are not there any more.
    public mutating func tidyUp() {
        let here = Set(papers.values.map(\.ref))
        uses = uses.filter { here.contains($0.key) }
    }
}
