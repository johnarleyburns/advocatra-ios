// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// What locks the backups (owner, 2026-12-29). The app makes it, so nobody has to think of a password or remember one:
/// iCloud Keychain keeps it, and it is printed for the day when that is lost too.
///
/// The text itself, with its dashes, is the password of the `age` file, so any computer can open a backup with it.
public struct RecoveryCode: Sendable, Equatable {
    /// Crockford's 32 characters: no I, L, O or U.
    private static let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
    public static let randomBytes = 15
    private static let length = 25

    /// Five groups of five.
    public let text: String

    /// 120 random bits, and one character that gives a typing mistake away.
    public init(random: Data) {
        var values: [Int] = []
        var (buffer, bits) = (0, 0)
        for byte in random.prefix(Self.randomBytes) {
            (buffer, bits) = (buffer << 8 | Int(byte), bits + 8)
            while bits >= 5 {
                bits -= 5
                values.append(buffer >> bits & 31)
                buffer &= 1 << bits - 1
            }
        }
        self.init(values: values + [Self.check(values)])
    }

    /// As a person types it. Nil when it is no code, or has a mistake in it.
    public init?(typed: String) {
        var values: [Int] = []
        for character in typed.uppercased() where character.isLetter || character.isNumber {
            let read: Character = character == "O" ? "0" : character == "I" || character == "L" ? "1" : character
            guard let value = Self.alphabet.firstIndex(of: read) else { return nil }
            values.append(value)
        }
        guard values.count == Self.length, Self.check(Array(values.dropLast())) == values.last else { return nil }
        self.init(values: values)
    }

    private init(values: [Int]) {
        let characters = values.map { Self.alphabet[$0] }
        text = stride(from: 0, to: characters.count, by: 5).map { String(characters[$0..<min($0 + 5, characters.count)]) }
            .joined(separator: "-")
    }

    /// Typed again to show that the code was saved.
    public var lastGroup: String { String(text.suffix(5)) }

    /// Luhn's sum, for 32 characters: it finds every single mistake.
    private static func check(_ values: [Int]) -> Int {
        var sum = 0
        for (index, value) in values.reversed().enumerated() {
            let part = index % 2 == 0 ? value * 2 : value
            sum += part / 32 + part % 32
        }
        return (32 - sum % 32) % 32
    }
}
