// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Security

/// A secret that the app needs without asking for it. On this device only, in no
/// backup, and gone when the device's passcode is removed.
public struct DeviceSecret: Sendable {
    /// The owner's key for an assistant and the model he chose.
    public static let assistant = DeviceSecret(name: "assistant")
    /// The password that locks the backups made by themselves.
    public static let backupPassword = DeviceSecret(name: "backup")

    public struct NotKept: Error {}

    let name: String

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "guru.parso.advocatra.\(name)",
            kSecAttrAccount as String: name,
        ]
    }

    public func store(_ data: Data) throws {
        forget()
        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else { throw NotKept() }
    }

    public func load() -> Data? {
        var wanted = query
        wanted[kSecReturnData as String] = true
        var result: AnyObject?
        return SecItemCopyMatching(wanted as CFDictionary, &result) == errSecSuccess ? result as? Data : nil
    }

    public func forget() { SecItemDelete(query as CFDictionary) }
}
