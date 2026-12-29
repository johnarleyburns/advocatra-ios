// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

/// Not secure: it folds bytes together, which is enough to notice a wrong key or a changed byte.
/// `AdvocatraStorageTests` runs the real thing against files that the public tool opened.
private struct FakeCryptography: Cryptography {
    struct WrongSeal: Error {}

    private func fold(_ data: Data) -> Data {
        var folded = [UInt8](repeating: 0, count: 32)
        for (index, byte) in data.enumerated() { folded[index % 32] ^= byte }
        return Data(folded)
    }

    private func proof(_ hidden: Data, _ key: Data, _ nonce: Data) -> Data {
        let whole = fold(fold(hidden) + key + nonce)
        return Data(zip(whole.prefix(16), whole.suffix(16)).map { $0 ^ $1 })
    }

    func randomBytes(_ count: Int) -> Data { Data(repeating: UInt8(count), count: count) }
    func hmacSHA256(_ data: Data, key: Data) -> Data { fold(fold(key) + fold(data)) }

    func sealChaCha(_ data: Data, key: Data, nonce: Data) -> Data {
        let hidden = Data(data.map { $0 ^ 0x5A })
        return hidden + proof(hidden, key, nonce)
    }

    func openChaCha(_ sealed: Data, key: Data, nonce: Data) throws -> Data {
        guard sealed.count >= 16 else { throw WrongSeal() }
        let hidden = Data(sealed.dropLast(16))
        guard sealed.suffix(16) == proof(hidden, key, nonce) else { throw WrongSeal() }
        return Data(hidden.map { $0 ^ 0x5A })
    }
}

@Suite struct AgeTests {
    private let age = Age(FakeCryptography())

    /// What was locked opens again, at every size where a piece ends.
    @Test(arguments: [0, 1, 65_535, 65_536, 65_537, 131_072])
    func sizes(count: Int) throws {
        let file = Data((0..<count).map { UInt8(truncatingIfNeeded: $0) })
        let locked = try age.lock(file, password: "pässword", work: 1)
        #expect(Age.isLocked(locked) && !Age.isLocked(file))
        #expect(try age.unlock(locked, password: "pässword") == file)
        // The same letters, typed another way.
        #expect(try age.unlock(locked, password: "pa\u{308}ssword") == file)
        #expect(throws: Age.Failure.wrongPassword) { try age.unlock(locked, password: "password") }
    }

    /// A change anywhere, or a missing end, is noticed.
    @Test
    func damage() throws {
        let locked = try age.lock(Data(count: 70_000), password: "x", work: 1)
        for at in [30, 60, 90, 130, 200, 40_000, locked.count - 1] {
            var changed = locked
            changed[at] ^= 1
            #expect(throws: Age.Failure.self) { try age.unlock(changed, password: "x") }
        }
        let header = try #require(locked.range(of: Data("\n--- ".utf8))).upperBound + 44
        for count in [10, header, header + 16, header + 16 + 65_552, locked.count - 1] {
            #expect(throws: Age.Failure.self) { try age.unlock(locked.prefix(count), password: "x") }
        }
    }

    @Test
    func aPieceAtATime() throws {
        let file = Data((0..<300_000).map { UInt8(truncatingIfNeeded: $0) })
        var locked = Data(), opened = Data(), longest = 0
        try age.lock(MemoryBytes(file), password: "x", work: 1) {
            locked += $0
            longest = max(longest, $0.count)
        }
        try age.unlock(MemoryBytes(locked), password: "x") { opened += $0 }
        #expect(opened == file && longest < 70_000)
    }

    /// A file that asks for too much work is not tried.
    @Test
    func work() throws {
        let locked = try age.lock(Data([1]), password: "x", work: 1)
        let text = try #require(locked.range(of: Data(" 1\n".utf8)))
        let heavy = locked[..<text.lowerBound] + Data(" 30\n".utf8) + locked[text.upperBound...]
        #expect(throws: Age.Failure.unsupported) { try age.unlock(Data(heavy), password: "x") }
    }
}
