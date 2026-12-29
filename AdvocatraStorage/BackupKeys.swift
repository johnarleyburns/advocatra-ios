// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import CryptoKit
import Foundation
import Security

/// The recovery codes in iCloud Keychain, which Apple cannot read. Every device on the same Apple Account can open the backups.
/// Without iCloud Keychain they stay on this device, and the printed code does the rest.
///
/// A code is never replaced or deleted here, not even when backups are turned off: without it, the files it locked are lost.
/// Each has a name of its own, so that two devices that begin on the same day do not overwrite each other's.
public enum BackupKeys {
    public struct NotKept: Error {}

    private static let service = "guru.parso.advocatra.recovery"

    /// Says which code it is, and nothing about the code.
    public static func name(of code: RecoveryCode) -> String {
        HMAC<SHA256>.authenticationCode(for: Data("advocatra backup key".utf8), using: SymmetricKey(data: Data(code.text.utf8)))
            .prefix(4).map { String(format: "%02X", $0) }.joined()
    }

    public static func make() -> RecoveryCode { RecoveryCode(random: SystemCryptography().randomBytes(RecoveryCode.randomBytes)) }

    private static func query(_ name: String? = nil) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrSynchronizable as String: true,
        ]
        query[kSecAttrAccount as String] = name
        return query
    }

    public static func store(_ code: RecoveryCode) throws {
        var attributes = query(name(of: code))
        attributes[kSecValueData as String] = Data(code.text.utf8)
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlocked
        attributes[kSecAttrLabel as String] = "Advocatra recovery code"
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess || status == errSecDuplicateItem else { throw NotKept() }
    }

    public static func load(_ name: String) -> RecoveryCode? {
        var wanted = query(name)
        wanted[kSecReturnData as String] = true
        var result: AnyObject?
        guard SecItemCopyMatching(wanted as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return RecoveryCode(typed: String(decoding: data, as: UTF8.self))
    }

    /// The oldest first, so that every device chooses the same one.
    public static func all() -> [RecoveryCode] {
        var wanted = query()
        wanted[kSecMatchLimit as String] = kSecMatchLimitAll
        wanted[kSecReturnAttributes as String] = true
        var result: AnyObject?
        guard SecItemCopyMatching(wanted as CFDictionary, &result) == errSecSuccess, let items = result as? [[String: Any]] else { return [] }
        return items.compactMap { item -> (Date, String)? in
            guard let name = item[kSecAttrAccount as String] as? String else { return nil }
            return (item[kSecAttrCreationDate as String] as? Date ?? .distantFuture, name)
        }.sorted { $0 < $1 }.compactMap { load($0.1) }
    }
}
