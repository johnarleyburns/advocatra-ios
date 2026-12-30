// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct ClientFoldersTests {
    private let chicago = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        return calendar
    }()

    private func paper(_ id: String, _ title: String, matter: String? = nil, ref: String? = nil, isPrivate: Bool = false, client: String = "t") -> CaseDocument {
        CaseDocument(
            id: id, taxpayerId: client, matterId: matter, type: .notice, description: title, fileRef: ref ?? id, uploadedAt: "2027-01-05T15:00:00Z",
            isPrivate: isPrivate ? true : nil)
    }

    private func records(_ papers: [CaseDocument]) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example", taxpayerIdNumber: "000123456"))
        records.save(
            try Matter(
                id: "m", taxpayerId: "t", category: .collection, matterType: "Collection case", status: .open, taxYears: [2022, 2023],
                openedDate: "2027-01-05"))
        for paper in papers { records.save(paper) }
        return records
    }

    @Test func eachClientHasAFolderAndEachMatterOneInIt() throws {
        let wanted = ClientFolders.papers(
            in: try records([
                paper("a", "Letter"), paper("b", "Form 2848, signed copy of 01/07/2027", matter: "m"), paper("c", "My thoughts", matter: "m", isPrivate: true),
            ]))
        #expect(
            wanted == [
                "Clients/Ada Example/2027-01-05 Letter.pdf": "a",
                "Clients/Ada Example/Collection case, 2022, 2023/2027-01-05 Form 2848, signed copy of 01-07-2027.pdf": "b",
                "Clients/Ada Example/Private/Collection case, 2022, 2023/2027-01-05 My thoughts.pdf": "c",
            ])
    }

    @Test func thePracticeAndStudyClientsStandApart() throws {
        let demo = try DemoPractice.records()
        let wanted = ClientFolders.papers(in: demo)
        #expect(Set(wanted.values) == demo.fileRefs)
        for path in wanted.keys { #expect(["Clients/", "Study Clients/", "Practice/"].contains { path.hasPrefix($0) }, "\(path)") }
    }

    /// Two of the same name, also where big and small letters are the same.
    @Test func nothingShadowsAnything() throws {
        var records = try records([paper("a", "Letter"), paper("b", "LETTER"), paper("c", "Letter")])
        records.save(try Taxpayer(id: "u", type: .individual, name: "ada example"))
        records.save(paper("d", "Letter", client: "u"))
        let wanted = ClientFolders.papers(in: records)
        #expect(wanted.count == 4 && Set(wanted.keys.map { $0.lowercased() }).count == 4)
        #expect(Set(wanted.keys.map { $0.split(separator: "/")[1].lowercased() }).count == 2)
        #expect(ClientFolders.papers(in: records) == wanted)
    }

    @Test(arguments: [("a/b:c\\d", "a-b-c-d"), ("..", "Untitled"), (".hidden", "hidden"), ("  What? \"Now\" ", "What- -Now-"), ("a\nb", "a b"), ("", "Untitled")])
    func aNameIsSafeOnEveryComputer(given: String, expected: String) {
        #expect(ClientFolders.name(given) == expected)
        #expect(ClientFolders.name(String(repeating: "é", count: 300)).utf8.count <= 160)
    }

    @Test func theRecordCanBeReadWithoutTheApp() throws {
        var records = try records([])
        records.save(
            try Correspondence(
                id: "k", matterId: "m", direction: .outbound, method: .note, date: "2027-01-06", summary: "A secret thought", taxpayerId: "t",
                isPrivate: true))
        let texts = ClientFolders.texts(in: records, calendar: chicago)
        let open = try #require(texts["Clients/Ada Example/Record.txt"])
        #expect(open.contains("ADA EXAMPLE") || open.contains("Ada Example"))
        #expect(!open.contains("A secret thought") && !open.contains("000-12-3456"))
        let whole = try #require(texts["Clients/Ada Example/Private/Whole Record.txt"])
        #expect(whole.contains("A secret thought") && whole.contains("000-12-3456"))
        #expect(texts["Read Me.txt"]?.contains("without Advocatra") == true)
        // Nothing to write again when nothing has changed.
        #expect(ClientFolders.texts(in: records, calendar: chicago) == texts)
    }

    // MARK: From one backup to the next

    private func after(_ folders: ClientFolders, _ wanted: [String: String], on day: String, kept: [String]) -> ClientFolders {
        var folders = folders
        for change in folders.changes(to: wanted, keptDays: kept) {
            switch change {
            case let .write(path, ref): folders.wrote(path, at: path, ref: ref, size: 1)
            case let .remove(path): folders.removed(path)
            }
        }
        folders.used(Set(wanted.values), on: day)
        return folders
    }

    @Test func aDocumentIsWrittenOnce() {
        var folders = ClientFolders()
        #expect(folders.changes(to: ["a.pdf": "1"], keptDays: []) == [.write(path: "a.pdf", ref: "1")])
        folders = after(folders, ["a.pdf": "1"], on: "2027-01-05", kept: [])
        #expect(folders.changes(to: ["a.pdf": "1"], keptDays: ["2027-01-05"]).isEmpty)
        #expect(folders.changes(to: ["b.pdf": "1"], keptDays: ["2027-01-05"]) == [.write(path: "b.pdf", ref: "1"), .remove(path: "a.pdf")])
    }

    @Test func whatIsDeletedStaysAsLongAsABackupNeedsIt() {
        var folders = after(ClientFolders(), ["c/a.pdf": "1"], on: "2027-01-05", kept: [])
        #expect(folders.changes(to: [:], keptDays: ["2027-01-05"]) == [.write(path: "Removed/c/a.pdf", ref: "1"), .remove(path: "c/a.pdf")])
        folders = after(folders, [:], on: "2027-01-06", kept: ["2027-01-05"])
        #expect(folders.changes(to: [:], keptDays: ["2027-01-05", "2027-01-06"]).isEmpty)
        #expect(folders.changes(to: [:], keptDays: ["2027-01-06"]) == [.remove(path: "Removed/c/a.pdf")])
        // And back again.
        #expect(
            folders.changes(to: ["c/a.pdf": "1"], keptDays: ["2027-01-05"]) == [.write(path: "c/a.pdf", ref: "1"), .remove(path: "Removed/c/a.pdf")])
    }

    @Test func aNewPaperOfTheSameNameDoesNotCostTheOldOne() {
        let folders = after(ClientFolders(), ["a.pdf": "1"], on: "2027-01-05", kept: [])
        #expect(
            folders.changes(to: ["a.pdf": "2"], keptDays: ["2027-01-05"])
                == [.write(path: "Removed/a.pdf", ref: "1"), .remove(path: "a.pdf"), .write(path: "a.pdf", ref: "2")])
    }

    @Test func thePlanKeepsWhatIsInTheFolder() throws {
        var plan = BackupPlan(mark: Data([1]), folder: "Backups", key: nil)
        plan.folders = after(ClientFolders(), ["a.pdf": "1"], on: "2027-01-05", kept: [])
        #expect(try JSONDecoder().decode(BackupPlan.self, from: JSONEncoder().encode(plan)) == plan)
        let old = Data(#"{"mark":"AQ==","folder":"Backups","isLocked":false,"days":["2026-12-30"]}"#.utf8)
        #expect(try JSONDecoder().decode(BackupPlan.self, from: old).folders == nil)
    }
}
