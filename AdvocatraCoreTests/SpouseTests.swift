// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct SpouseTests {
    private func client(type: TaxpayerType = .individual) throws -> Taxpayer {
        try Taxpayer(
            id: "t", type: type, name: "Ada Q. Example", taxpayerIdNumber: "000123456", birthDate: "1970-03-08",
            spouse: Spouse(name: "Ben R. Sample", taxpayerIdNumber: "000654321", birthDate: "1968-12-01", phone: "214-555-0101"))
    }

    private func matter(joint: Bool?) throws -> Matter {
        try Matter(
            id: "m", taxpayerId: "t", category: .collection, matterType: "x", status: .open, openedDate: "2027-01-05",
            isJoint: joint)
    }

    private func value(_ key: String, of form: String, joint: Bool?) throws -> String? {
        let map = try FormTests.map(form)
        let field = try #require(map.fields.first { $0.fill == key }, "\(form) \(key)")
        return map.prefilled(FormFacts(client: try client(), matter: try matter(joint: joint), practice: .empty))[field.id]
    }

    @Test func aJointMatterPutsTheSpouseOnTheForm() throws {
        #expect(try value("spouse.first", of: "f9465", joint: true) == "Ben R.")
        #expect(try value("spouse.last", of: "f9465", joint: true) == "Sample")
        #expect(try value("spouse.ssn", of: "f9465", joint: true) == "000-65-4321")
        #expect(try value("spouse.name", of: "f8879", joint: true) == "Ben R. Sample")
        #expect(try value("spouse.ssn3", of: "f2159", joint: true) == "4321")
    }

    /// A spouse who does not owe the tax is not named as if they did.
    @Test(arguments: [false, nil]) func aMatterOfOneSpouseDoesNot(_ joint: Bool?) throws {
        #expect(try value("spouse.first", of: "f9465", joint: joint) == nil)
        #expect(try value("spouse.name", of: "f843", joint: joint) == nil)
    }

    @Test func aFinancialStatementAsksForTheSpouseEitherWay() throws {
        #expect(try value("partner.ssn", of: "f433f", joint: false) == "000-65-4321")
        #expect(try value("partner.last", of: "f433aoi", joint: nil) == "Sample")
    }

    @Test func datesOfBirthFitTheirBoxes() throws {
        #expect(try value("birthDate", of: "f433aoi", joint: false) == "03/08/1970")
        #expect(try value("birthDate", of: "f433a", joint: false) == "03081970")
        #expect(try value("partner.birthDate", of: "f433a", joint: false) == "12011968")
    }

    @Test func aBusinessHasNoSpouse() throws {
        let facts = FormFacts(client: try client(type: .business), matter: try matter(joint: true), practice: .empty)
        #expect(facts["spouse.name"] == nil && facts["partner.name"] == nil && facts["birthDate"] == nil)
    }

    @Test func aTypedDayIsReadOnlyWhenItIsReal() {
        #expect(CaseDay.read("3/8/1970") == "1970-03-08")
        #expect(CaseDay.read(" 03/08/1970 ") == "1970-03-08")
        for wrong in ["", "02/30/1970", "3/8/70", "1970-03-08", "13/01/1970", "a/b/c"] { #expect(CaseDay.read(wrong) == nil) }
    }

    @Test func clientsAndMattersFromOlderBuildsOpen() throws {
        let old = #"{"id":"t","type":"individual","name":"Ada","phones":[],"emails":[]}"#
        let read = try JSONDecoder().decode(Taxpayer.self, from: Data(old.utf8))
        #expect(read.spouse == nil && read.birthDate == nil)
        let joint = try matter(joint: true)
        #expect(try JSONDecoder().decode(Matter.self, from: JSONEncoder().encode(joint)) == joint)
        #expect(try JSONDecoder().decode(Taxpayer.self, from: JSONEncoder().encode(client())) == client())
    }
}
