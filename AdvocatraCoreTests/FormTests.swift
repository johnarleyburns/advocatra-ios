// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct FormTests {
    static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("AdvocatraForms/Resources/Forms")

    static func map(_ id: String) throws -> FormMap {
        try FormMap.read(Data(contentsOf: folder.appendingPathComponent(id + ".json")))
    }

    private let person = try! Taxpayer(
        id: "t", type: .individual, name: "Ada Q. Example", taxpayerIdNumber: "000123456",
        address: "2 Oak Avenue\nApt 4\nDallas, TX 75201-0001", phones: ["214-555-0100"], emails: ["ada@example.com"])
    private let business = try! Taxpayer(
        id: "b", type: .business, name: "Example Bakery LLC", taxpayerIdNumber: "001234567", address: "5 Elm Street\nWaco, TX 76701")
    private var practice: PracticeProfile {
        var practice = PracticeProfile.empty
        practice.name = "Pat Preparer"
        practice.address = "1 Main Street\nAustin, TX 78701"
        practice.phone = "512-555-0100"
        practice.ptin = "P00000000"
        return practice
    }

    // MARK: The catalog

    @Test func theCatalogAndTheBlanksAreTheSameForms() throws {
        let files = try FileManager.default.contentsOfDirectory(atPath: Self.folder.path)
        #expect(Set(files.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }) == Set(FormCatalog.all.map(\.id)))
        #expect(Set(files.filter { $0.hasSuffix(".pdf") }.map { String($0.dropLast(4)) }) == Set(FormCatalog.all.map(\.id)))
        #expect(FormCatalog.all.count == 47)
        #expect(Set(FormCatalog.all.map(\.number)).count == 47)
    }

    @Test(arguments: FormCatalog.all.map(\.id))
    func everyFieldHasALabelABoxAndItsOwnId(_ id: String) throws {
        let map = try Self.map(id)
        #expect(map.id == id)
        #expect(!map.revision.isEmpty)
        #expect(Set(map.fields.map(\.id)).count == map.fields.count)
        for field in map.fields {
            #expect(!field.label.isEmpty)
            #expect(!field.boxes.isEmpty)
            #expect(field.boxes.allSatisfy { $0.page < map.pages && $0.box.width > 0 && $0.box.height > 0 })
            if let fill = field.fill { #expect(FormFacts.keys.contains(fill), "\(fill)") }
        }
    }

    @Test func aFormIsFoundByNumberOrPurpose() {
        #expect(FormCatalog.matching("9465").map(\.id) == ["f9465"])
        #expect(FormCatalog.matching("spouse").map(\.id).contains("f8857"))
        #expect(FormCatalog.matching(" ").count == 47)
    }

    // MARK: What is known already

    @Test func aPersonsFactsGoWhereTheFormAsks() throws {
        let matter = try Matter(
            id: "m", taxpayerId: "t", category: .collection, matterType: "Balance due", status: .open,
            taxYears: [2022, 2023], openedDate: "2027-01-05")
        let values = try Self.map("f9465").prefilled(FormFacts(client: person, matter: matter, practice: practice))
        let map = try Self.map("f9465")
        func value(_ key: String) -> String? { map.fields.first { $0.fill == key }.flatMap { values[$0.id] } }
        #expect(value("first") == "Ada Q.")
        #expect(value("last") == "Example")
        #expect(value("ssn") == "000-12-3456")
        #expect(value("street") == "2 Oak Avenue, Apt 4")
        #expect(value("cityStateZip") == "Dallas, TX 75201-0001")
        #expect(value("years") == "2022, 2023")
        #expect(value("ein") == nil)
    }

    @Test func aBusinessIsNeverPutInAPersonsBoxes() throws {
        let facts = FormFacts(client: business, matter: nil, practice: practice)
        #expect(facts["ssn"] == nil && facts["first"] == nil && facts["person"] == nil)
        #expect(facts["ein"] == "00-1234567" && facts["tin"] == "00-1234567")
        #expect(facts["business"] == "Example Bakery LLC")
        #expect(FormFacts(client: person, matter: nil, practice: practice)["business"] == nil)
    }

    @Test func addressesArePutInParts() throws {
        let facts = FormFacts(client: person, matter: nil, practice: practice)
        #expect(facts["city"] == "Dallas" && facts["state"] == "TX" && facts["zip"] == "75201-0001")
        #expect(facts["addressLine"] == "2 Oak Avenue, Apt 4, Dallas, TX 75201-0001")
        #expect(facts["nameAddress"] == "Ada Q. Example\n2 Oak Avenue\nApt 4\nDallas, TX 75201-0001")
        #expect(facts["phoneArea"] == "214" && facts["phoneNumber"] == "555-0100")
        #expect(facts["rep.city"] == "Austin")
    }

    @Test func anAddressThatCannotBeReadIsLeftToThePerson() throws {
        var client = person
        client.address = "Somewhere far away"
        let facts = FormFacts(client: client, matter: nil, practice: practice)
        #expect(facts["city"] == nil && facts["zip"] == nil && facts["cityStateZip"] == nil)
        #expect(facts["addressLine"] == "Somewhere far away")
    }

    @Test func whatTheFormHasPrintedInABoxIsKept() throws {
        let map = try Self.map("f656")
        let values = map.prefilled(FormFacts(client: person, matter: nil, practice: practice))
        #expect(map.fields.contains { $0.printed == "1" && values[$0.id] == "1" })
    }

    // MARK: Changing

    @Test func oneOfAGroupIsChosen() throws {
        let map = try Self.map("f8867")
        let group = map.fields.filter { $0.group == 0 }
        #expect(group.count == 2)
        var values: [String: String] = [:]
        map.set(group[0].id, "1", in: &values)
        map.set(group[1].id, "1", in: &values)
        #expect(values == [group[1].id: "1"])
        map.set(group[1].id, "", in: &values)
        #expect(values.isEmpty)
    }

    @Test func aCopyForTheTaxpayerIsFilledToo() throws {
        #expect(try Self.map("f2159").fields.first { $0.fill == "years" }?.boxes.map(\.page) == [0, 2, 4])
    }

    @Test(arguments: ["f2159", "f433d", "f433a", "f12153"])
    func boxesForTheIRSItselfAreLeftOut(_ id: String) throws {
        let labels = try Self.map(id).fields.map { "\($0.label) \($0.heading ?? "")".lowercased() }
        #expect(!labels.contains { $0.contains("irs use only") || $0.contains("csed") || $0.contains("originator") })
    }

    @Test func texasGetsItsOwnPowerOfAttorney() throws {
        let form = try #require(FormCatalog.matching("texas").first)
        #expect(form.id == "tx01-137" && form.name == "Texas Form 01-137")
        #expect(form.source == "https://comptroller.texas.gov/forms/01-137.pdf")
        #expect(FormCatalog.form("f9465")?.source == "https://www.irs.gov/pub/irs-pdf/f9465.pdf")
        let map = try Self.map(form.id)
        func filled(_ client: Taxpayer) -> [String: String] {
            let values = map.prefilled(FormFacts(client: client, matter: nil, practice: practice))
            return Dictionary(uniqueKeysWithValues: values.map { ($0.key.split(separator: ".").last.map(String.init) ?? $0.key, $0.value) })
        }
        let own = filled(person)
        #expect(own["TPnm"] == "Ada Q. Example" && own["AGnm"] == "Pat Preparer" && own["Rela"] == "Enrolled agent")
        #expect(own["Add2"] == "Austin, TX 78701" && own["Name"] == "Ada Q. Example")
        // An officer signs for a business, and the app does not know who.
        #expect(filled(business)["TPnm"] == "Example Bakery LLC" && filled(business)["Name"] == nil)
    }

    // MARK: Drafts

    private func records() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(person)
        records.save(
            try Matter(id: "m", taxpayerId: "t", category: .collection, matterType: "x", status: .open, openedDate: "2027-01-05"))
        records.save(
            FormDraft(id: "d1", taxpayerId: "t", matterId: "m", form: "f9465", revision: "December 2026", values: ["a": "1"], changedAt: "2027-01-06T00:00:00Z"))
        records.save(
            FormDraft(id: "d2", taxpayerId: "t", matterId: nil, form: "f843", revision: "December 2024", values: [:], changedAt: "2027-01-07T00:00:00Z"))
        return records
    }

    @Test func draftsSurviveSavingAndOlderRecordsHaveNone() throws {
        let records = try records()
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: Data("{}".utf8)).forms.isEmpty)
        #expect(records.forms(taxpayerId: "t").map(\.id) == ["d2", "d1"])
        #expect(records.forms(matterId: "m").map(\.id) == ["d1"])
    }

    @Test func draftsStayWithTheClientAndGoWithTheClient() throws {
        var records = try records()
        records.deleteMatter("m")
        #expect(records.forms.count == 2 && records.forms.allSatisfy { $0.matterId == nil })
        records.deleteForm("d1")
        #expect(records.forms.map(\.id) == ["d2"])
        records.deleteClient("t")
        #expect(records.forms.isEmpty)
    }
}
