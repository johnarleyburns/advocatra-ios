// SPDX-License-Identifier: AGPL-3.0-only
//
// Records written by an earlier build have to open for ever, with nothing lost. `Records/2026-12-28.json` is what the
// app wrote on that day, with every field that existed then. Never change it. When the format grows, add a file.
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct LastingFormatTests {
    private static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Records")
    static let days = ["2026-12-28", "2026-12-30", "2026-12-31", "2027-01-01", "2027-01-02", "2027-01-03"]

    private func file(_ day: String) throws -> Data { try Data(contentsOf: Self.folder.appendingPathComponent("\(day).json")) }

    @Test(arguments: days) func everythingInAnOlderFileIsStillThere(day: String) throws {
        let data = try file(day)
        let records = try JSONDecoder().decode(PracticeRecords.self, from: data)
        let before = try #require(try JSONSerialization.jsonObject(with: data) as? NSDictionary)
        let after = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(records)) as? NSDictionary)
        #expect(lost(before, after, "").isEmpty, "\(lost(before, after, ""))")
        #expect(records.taxpayers.count > 5 && records.policies != nil && records.concerns?.isEmpty == false)
    }

    /// Build 61 of 2026-12-30 could write two fields for Proton Mail, which was removed the same day. Its records open without them.
    @Test func recordsOfTheBuildWithProtonMailStillOpen() throws {
        let text = String(decoding: try file("2026-12-31"), as: UTF8.self)
            .replacingOccurrences(of: "\"remindersOn\": true,", with: "\"remindersOn\": true, \"usesProtonMail\": true,")
            .replacingOccurrences(of: "\"study\": true", with: "\"study\": true, \"secureMailPassword\": \"AAAA-BBBB-CCCC\"")
        #expect(text.contains("usesProtonMail") && text.contains("secureMailPassword"))
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: Data(text.utf8)) == JSONDecoder().decode(PracticeRecords.self, from: file("2026-12-31")))
    }

    /// Paths whose value is gone or different. New ones are welcome.
    private func lost(_ before: Any, _ after: Any?, _ path: String) -> [String] {
        if let before = before as? NSDictionary {
            guard let after = after as? NSDictionary else { return [path] }
            return before.flatMap { key, value in lost(value, after[key], "\(path)/\(key)") }
        }
        if let before = before as? [Any] {
            guard let after = after as? [Any], after.count == before.count else { return [path] }
            // The order in a set is not kept.
            if let old = before as? [String], let new = after as? [String] { return old.sorted() == new.sorted() ? [] : [path] }
            return zip(before, after).enumerated().flatMap { lost($1.0, $1.1, "\(path)/\($0)") }
        }
        return (before as? NSObject) == (after as? NSObject) ? [] : [path]
    }

    /// The sample is only worth something if no field is left empty in it.
    @Test func theNewestFileUsesEveryField() throws {
        let records = try JSONDecoder().decode(PracticeRecords.self, from: file(#require(Self.days.last)))
        var used: [String: Bool] = [:]
        func walk(_ value: Any) {
            let mirror = Mirror(reflecting: value)
            for child in mirror.children {
                if mirror.displayStyle == .struct, let label = child.label {
                    let inner = Mirror(reflecting: child.value)
                    let isEmpty = [.optional, .collection, .set, .dictionary].contains(inner.displayStyle) && inner.children.isEmpty
                    let key = "\(type(of: value)).\(label)"
                    used[key] = used[key] == true || !isEmpty
                }
                walk(child.value)
            }
        }
        walk(records)
        let empty = used.filter { !$0.value && !$0.key.hasPrefix("_") }.keys.sorted()
        #expect(empty.isEmpty, "Not in the sample: \(empty)")
        #expect(used.count > 150)
    }

    /// The words that are stored. Add to them, but never take one away or spell it differently.
    @Test func everyWordInAFileIsStillKnown() throws {
        func check<T: RawRepresentable & Decodable>(_: T.Type, _ words: String) where T.RawValue == String {
            for word in words.split(separator: " ") { #expect(T(rawValue: String(word)) != nil, "\(T.self): \(word)") }
        }
        let words = try #require(
            try JSONSerialization.jsonObject(with: Data(contentsOf: Self.folder.appendingPathComponent("words.json"))) as? [String: String])
        check(MatterCategory.self, words["MatterCategory"]!)
        check(CaseDocumentType.self, words["CaseDocumentType"]!)
        check(ConcernKind.self, words["ConcernKind"]!)
        check(ConcernTopic.self, words["ConcernTopic"]!)
        check(ConcernStep.self, words["ConcernStep"]!)
        check(PolicyKind.self, words["PolicyKind"]!)
        check(TaxpayerType.self, words["TaxpayerType"]!)
        check(Designation.self, words["Designation"]!)
        check(FormState.self, words["FormState"]!)
        check(PaymentMethod.self, words["PaymentMethod"]!)
        check(ServicePricing.self, words["ServicePricing"]!)
        check(CorrespondenceMethod.self, words["CorrespondenceMethod"]!)
        check(ContactRole.self, words["ContactRole"]!)
        check(EnrollmentGroup.self, words["EnrollmentGroup"]!)
        check(CESubject.self, words["CESubject"]!)
        check(CorrespondenceDirection.self, "inbound outbound")
        check(MatterStatus.self, "open pending closed")
        check(CaseTaskStatus.self, "open done")
        check(DutyMark.Duty.self, "no-conflict penalties yearly-check privacy-notice")
        let stops = try #require(words["stops"]).split(separator: " ")
        #expect(stops.count > 100)
        for stop in stops {
            let parts = stop.split(separator: "/").map(String.init)
            #expect(MatterCategory(rawValue: parts[0]).flatMap { Roadmap.stop(parts[1], in: $0) } != nil, "\(stop)")
        }
    }
}
