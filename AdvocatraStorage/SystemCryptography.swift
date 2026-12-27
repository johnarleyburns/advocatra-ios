// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import CryptoKit
import Foundation

public struct SystemCryptography: Cryptography {
    public init() {}

    public func randomBytes(_ count: Int) -> Data {
        // Apple's own secure generator, which cannot fail halfway.
        var generator = SystemRandomNumberGenerator()
        return Data((0..<count).map { _ in UInt8.random(in: .min ... .max, using: &generator) })
    }

    public func hmacSHA256(_ data: Data, key: Data) -> Data {
        Data(HMAC<SHA256>.authenticationCode(for: data, using: SymmetricKey(data: key)))
    }

    public func sealChaCha(_ data: Data, key: Data, nonce: Data) throws -> Data {
        let box = try ChaChaPoly.seal(data, using: SymmetricKey(data: key), nonce: ChaChaPoly.Nonce(data: nonce))
        return box.ciphertext + box.tag
    }

    public func openChaCha(_ sealed: Data, key: Data, nonce: Data) throws -> Data {
        try ChaChaPoly.open(ChaChaPoly.SealedBox(combined: nonce + sealed), using: SymmetricKey(data: key))
    }
}
