// SPDX-License-Identifier: AGPL-3.0-only
//
// PBKDF2-HMAC-SHA256 (RFC 8018) from Apple's CommonCrypto. An earlier version
// built it from CryptoKit's HMAC one round at a time, which at 600,000 rounds
// held up the screen for seconds. The fixture tests prove that both give the
// same key.
import CommonCrypto
import Foundation

enum PBKDF2 {
    static func deriveBits(password: Data, salt: Data, iterations: Int, byteCount: Int) -> Data {
        let secret = [UInt8](password).map { CChar(bitPattern: $0) }
        let saltBytes = [UInt8](salt)
        var output = [UInt8](repeating: 0, count: byteCount)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2), secret, secret.count, saltBytes, saltBytes.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), UInt32(iterations), &output, byteCount)
        precondition(status == Int32(kCCSuccess), "PBKDF2 failed")
        return Data(output)
    }
}
