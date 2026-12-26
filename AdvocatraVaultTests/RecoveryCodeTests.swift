// SPDX-License-Identifier: AGPL-3.0-only
//
// Mirrors packages/crypto/src/recovery.test.ts's structure.
import Testing

@testable import AdvocatraVault

@Suite struct RecoveryCodeTests {
    @Test func producesFiveGroupsOfFiveCrockfordBase32CharactersHyphenSeparated() {
        let code = RecoveryCode.generate()
        let groups = code.split(separator: "-", omittingEmptySubsequences: false)
        #expect(groups.count == 5)
        for group in groups {
            #expect(group.count == 5)
            #expect(group.allSatisfy { "0123456789ABCDEFGHJKMNPQRSTVWXYZ".contains($0) })
        }
    }

    @Test func neverContainsTheExcludedLookAlikeLettersILOU() {
        for _ in 0..<20 {
            #expect(!RecoveryCode.generate().contains(where: { "ILOU".contains($0) }))
        }
    }

    @Test func isNotDeterministicAcrossCalls() {
        #expect(RecoveryCode.generate() != RecoveryCode.generate())
    }
}

@Suite struct TypedRecoveryCodeTests {
    @Test(arguments: [
        "C04KV-31VF8-0K0JW-R7NPT-007DW", " c04kv 31vf8 0k0jw r7npt 007dw\n", "C04KV31VF80K0JWR7NPT007DW",
        "CO4KV-3IVF8-OKOJW-R7NPT-OO7DW",
    ])
    func isReadHoweverItIsTyped(_ typed: String) {
        #expect(RecoveryCode.canonical(typed) == "C04KV-31VF8-0K0JW-R7NPT-007DW")
    }

    @Test func aNewCodeIsAlreadyCanonical() {
        let code = RecoveryCode.generate()
        #expect(RecoveryCode.canonical(code) == code)
    }
}
