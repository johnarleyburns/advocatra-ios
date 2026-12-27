// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import CryptoKit
import Foundation
import PDFKit
import Testing

@testable import AdvocatraForms

@Suite struct FormFillerTests {
    /// The same files that project.yml puts into the app.
    private static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("AdvocatraForms/Resources/Forms")

    private func map(_ id: String) throws -> FormMap {
        try FormMap.read(Data(contentsOf: Self.folder.appendingPathComponent(id + ".json")))
    }

    private func blank(_ id: String) -> URL { Self.folder.appendingPathComponent(id + ".pdf") }

    @Test(arguments: FormCatalog.all.map(\.id))
    func thePositionsBelongToTheBlank(_ id: String) throws {
        let data = try Data(contentsOf: blank(id))
        #expect(SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == (try map(id).sha256))
    }

    /// A short mark in every box, and each is read back from its own box.
    @Test(arguments: FormCatalog.all.map(\.id))
    func everyEntryLandsInItsOwnBox(_ id: String) throws {
        let map = try map(id)
        var values: [String: String] = [:]
        for (index, field) in map.fields.enumerated() {
            values[field.id] = field.kind == .check ? "1" : String((field.max ?? 9) < 3 ? "7" : "\(100 + index % 900)")
        }
        let result = try #require(FormFiller.fill(map, values: values, title: id, blank: blank(id)))
        try keep(result.pdf, "every box \(id)", only: ["f433a", "f8857", "f2159", "f656", "f14039", "f12507"])
        let document = try #require(PDFDocument(data: result.pdf))
        #expect(document.pageCount == map.pages)
        #expect(result.crowded.isEmpty, "\(result.crowded)")
        var lost: [String] = []
        for field in map.fields where field.kind != .check {
            for place in field.boxes {
                let box = CGRect(x: place.box.x, y: place.box.y, width: place.box.width, height: place.box.height)
                let read = (document.page(at: place.page)?.selection(for: box)?.string ?? "").filter { !$0.isWhitespace }
                if !read.contains(values[field.id] ?? "?") { lost.append("\(field.id) read \(read)") }
            }
        }
        #expect(lost.isEmpty, "\(lost)")
    }

    @Test func aPaymentPlanIsFilledFromTheClient() throws {
        let client = try Taxpayer(
            id: "t", type: .individual, name: "Ada Q. Example", taxpayerIdNumber: "000123456",
            address: "2 Oak Avenue\nDallas, TX 75201", phones: ["214-555-0100"])
        let matter = try Matter(
            id: "m", taxpayerId: "t", category: .collection, matterType: "Balance due", status: .open, taxYears: [2022, 2023],
            openedDate: "2027-01-05")
        let map = try map("f9465")
        let values = map.prefilled(FormFacts(client: client, matter: matter, practice: .empty))
        let result = try #require(FormFiller.fill(map, values: values, title: "Form 9465", blank: blank("f9465")))
        try keep(result.pdf, "Form 9465 filled", only: nil)
        let text = PDFDocument(data: result.pdf)?.string ?? ""
        for part in ["Ada Q.", "Example", "000-12-3456", "2 Oak Avenue", "Dallas, TX 75201", "2022, 2023"] {
            #expect(text.contains(part), "\(part)")
        }
    }

    @Test func anEntryThatIsTooLongIsReportedAndNotCutOff() throws {
        let map = try map("f9465")
        let field = try #require(map.fields.first { $0.fill == "last" })
        let long = String(repeating: "Longname", count: 20)
        let result = try #require(
            FormFiller.fill(map, values: [field.id: long], title: "Form 9465", blank: blank("f9465")))
        #expect(result.crowded == [field.id])
        let read = try #require(PDFDocument(data: result.pdf)?.string)
        let flat = read.filter { !$0.isWhitespace }
        #expect(flat.contains(long))
    }

    @Test func aLongAnswerIsWrapped() throws {
        let map = try map("f12661")
        let field = try #require(map.fields.first { $0.id.contains("reason_why_1") })
        let answer = String(repeating: "The mileage log shows each business trip. ", count: 8)
        let result = try #require(FormFiller.fill(map, values: [field.id: answer], title: "x", blank: blank("f12661")))
        #expect(result.crowded.isEmpty)
    }

    private func keep(_ data: Data, _ name: String, only: Set<String>?) throws {
        guard let folder = ProcessInfo.processInfo.environment["ADVOCATRA_SAMPLES"] else { return }
        if let only, !only.contains(String(name.split(separator: " ").last ?? "")) { return }
        // The log holds these, so only a few pages of the large ones.
        guard let document = PDFDocument(data: data) else { return }
        while document.pageCount > 2 { document.removePage(at: document.pageCount - 1) }
        try document.dataRepresentation()?.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".pdf"))
    }
}
