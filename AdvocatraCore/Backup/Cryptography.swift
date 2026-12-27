// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// Hashing, randomness and sealing come from the system, through CryptoKit. The
/// core carries none of its own.
public protocol Cryptography: Sendable {
    /// Unpredictable bytes, fit for secrets.
    func randomBytes(_ count: Int) -> Data
    func hmacSHA256(_ data: Data, key: Data) -> Data
    /// ChaCha20-Poly1305: as long as `data`, and 16 bytes that prove it whole.
    func sealChaCha(_ data: Data, key: Data, nonce: Data) throws -> Data
    func openChaCha(_ sealed: Data, key: Data, nonce: Data) throws -> Data
}
