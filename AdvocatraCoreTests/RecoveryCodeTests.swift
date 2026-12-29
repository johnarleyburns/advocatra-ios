// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct RecoveryCodeTests {
    private let code = RecoveryCode(random: Data((0..<15).map { UInt8($0 * 17) }))

    @Test func itIsFiveGroupsOfFiveThatCannotBeMistaken() {
        let groups = code.text.split(separator: "-")
        #expect(groups.count == 5 && groups.allSatisfy { $0.count == 5 })
        #expect(code.text.allSatisfy { !"ILOU".contains($0) })
        #expect(code.lastGroup == groups.last.map(String.init))
        #expect(RecoveryCode(random: Data(count: 15)) != RecoveryCode(random: Data(repeating: 1, count: 15)))
    }

    /// Printed codes have to open backups for ever, so the way from the random bytes to the text stays as it is.
    @Test func theSameBytesAlwaysGiveTheSameCode() {
        #expect(code.text == "008J4-CT4AN-K7F24-SNAXW-SQFE3", "\(code.text)")
    }

    @Test func itIsReadHoweverItIsTyped() {
        let plain = code.text.filter { $0 != "-" }
        for typed in [code.text, plain, plain.lowercased(), "  \(code.text.replacingOccurrences(of: "-", with: " ")) \n"] {
            #expect(RecoveryCode(typed: typed) == code)
        }
        // Letters that look like digits.
        #expect(RecoveryCode(typed: code.text.replacingOccurrences(of: "0", with: "O")) == code)
        let zero = RecoveryCode(random: Data(repeating: 0b0000_1000, count: 15))
        #expect(RecoveryCode(typed: zero.text.replacingOccurrences(of: "1", with: "l")) == zero)
    }

    @Test func oneWrongCharacterIsNoticed() {
        let plain = Array(code.text.filter { $0 != "-" })
        for index in plain.indices {
            var wrong = plain
            wrong[index] = plain[index] == "7" ? "8" : "7"
            #expect(RecoveryCode(typed: String(wrong)) == nil)
        }
        for typed in ["", "correct horse battery staple", String(plain.dropLast()), String(plain) + "7", "UUUUU-UUUUU-UUUUU-UUUUU-UUUUU"] {
            #expect(RecoveryCode(typed: typed) == nil)
        }
    }

    // MARK: The plan

    @Test func aPlanFromBeforeOpensAndSaysWhatItLacks() throws {
        func plan(_ isLocked: Bool) throws -> BackupPlan {
            let old = #"{"mark":"AQ==","folder":"Backups","isLocked":\#(isLocked),"days":["2026-12-28"],"contents":"x"}"#
            return try JSONDecoder().decode(BackupPlan.self, from: Data(old.utf8))
        }
        #expect(try plan(true).key == nil && plan(false).key == nil)
        let relocked = try plan(true).locked(with: "k")
        #expect(relocked.key == "k" && relocked.days == ["2026-12-28"] && relocked.contents == nil, "everything is written again")
        // The files of an unlocked plan have another name, and are the owner's to delete.
        #expect(try plan(false).locked(with: "k").days.isEmpty && plan(false).locked(with: "k").isLocked)
    }
}
