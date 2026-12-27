// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Security

/// The owner's key for an assistant and the model he chose. On this device only,
/// and in no backup.
public enum AssistantKey {
    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "guru.parso.advocatra.assistant",
            kSecAttrAccount as String: "assistant",
        ]
    }

    public static func store(_ data: Data) throws {
        forget()
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw VaultKeychainError.storeFailed(status) }
    }

    public static func load() -> Data? {
        var wanted = query
        wanted[kSecReturnData as String] = true
        var result: AnyObject?
        return SecItemCopyMatching(wanted as CFDictionary, &result) == errSecSuccess ? result as? Data : nil
    }

    public static func forget() { SecItemDelete(query as CFDictionary) }
}
