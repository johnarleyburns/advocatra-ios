// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// Locks a file with a password, in the public format of https://age-encryption.org.
/// So a backup can be opened on any computer, without Advocatra: `age -d backup.zip.age`.
/// The same as in Saldima, by the same author.
public struct Age: Sendable {
    public enum Failure: Error, Equatable, Sendable {
        case wrongPassword
        /// Something in it was changed, or the end is missing.
        case damaged
        /// Locked in a way that this app does not know, or that asks too much of a phone.
        case unsupported
    }

    private static let version = Data("age-encryption.org/v1\n".utf8)
    private static let chunk = 64 * 1024
    private static let tag = 16
    /// 2^18, what the public tool uses, takes 256 MB.
    private static let mostWork = 18

    private let cryptography: any Cryptography

    public init(_ cryptography: any Cryptography) {
        self.cryptography = cryptography
    }

    public static func isLocked(_ file: Data) -> Bool { file.starts(with: version) }

    public func lock(_ file: Data, password: String, work: Int = 16) throws -> Data {
        var output = Data()
        try lock(MemoryBytes(file), password: password, work: work) { output += $0 }
        return output
    }

    public func unlock(_ locked: Data, password: String) throws -> Data {
        var output = Data()
        try unlock(MemoryBytes(locked), password: password) { output += $0 }
        return output
    }

    /// A piece at a time, so that the length does not matter.
    public func lock(_ file: any ByteSource, password: String, work: Int = 16, write: (Data) throws -> Void) throws {
        let fileKey = cryptography.randomBytes(16), salt = cryptography.randomBytes(16)
        let nonce = cryptography.randomBytes(16)
        let wrapped = try cryptography.sealChaCha(
            fileKey, key: passwordKey(password, salt, work), nonce: Data(count: 12))
        var header = Self.version
        header += Data("-> scrypt \(Self.text(salt)) \(work)\n\(Self.text(wrapped))\n---".utf8)
        header += Data(" \(Self.text(proof(of: header, fileKey)))\n".utf8)
        try write(header + nonce)

        let key = derive(fileKey, salt: nonce, "payload")
        var start = 0, index = 0
        repeat {
            let end = min(start + Self.chunk, file.count)
            try pooled {
                try write(
                    cryptography.sealChaCha(file.bytes(start..<end), key: key, nonce: Self.nonce(index, isLast: end == file.count)))
            }
            (start, index) = (end, index + 1)
        } while start < file.count
    }

    /// What is written before an error is not to be used: the end can still turn out to be missing.
    public func unlock(_ locked: any ByteSource, password: String, write: (Data) throws -> Void) throws {
        let top = try locked.bytes(0..<min(4096 + 64, locked.count))
        guard Self.isLocked(top),
              let mark = top.range(of: Data("\n--- ".utf8), in: 0..<min(4096, top.count)), mark.lowerBound >= Self.version.count,
              let line = top.range(of: Data("\n".utf8), in: mark.upperBound..<min(mark.upperBound + 64, top.count)),
              let proof = Self.data(String(decoding: top[mark.upperBound..<line.lowerBound], as: UTF8.self))
        else { throw Failure.damaged }
        let header = String(decoding: top[Self.version.count..<mark.lowerBound], as: UTF8.self)
        let lines = header.split(separator: "\n", omittingEmptySubsequences: false)
        let words = lines[0].split(separator: " ")
        guard lines.count == 2, words.count == 4, words[0] == "->", words[1] == "scrypt",
              let work = Int(words[3]), (1...Self.mostWork).contains(work)
        else { throw Failure.unsupported }
        guard let salt = Self.data(String(words[2])), let wrapped = Self.data(String(lines[1])) else {
            throw Failure.damaged
        }
        guard let fileKey = try? cryptography.openChaCha(
            wrapped, key: passwordKey(password, salt, work), nonce: Data(count: 12))
        else { throw Failure.wrongPassword }
        guard self.proof(of: Data(top[0..<mark.upperBound - 1]), fileKey) == proof,
              locked.count >= line.upperBound + 16 + Self.tag
        else { throw Failure.damaged }

        var start = line.upperBound + 16, index = 0
        let key = derive(fileKey, salt: try locked.bytes(line.upperBound..<start), "payload")
        repeat {
            let end = min(start + Self.chunk + Self.tag, locked.count)
            guard end - start >= Self.tag, index == 0 || end - start > Self.tag else { throw Failure.damaged }
            try pooled {
                let sealed = try locked.bytes(start..<end)
                guard let piece = try? cryptography.openChaCha(sealed, key: key, nonce: Self.nonce(index, isLast: end == locked.count))
                else { throw Failure.damaged }
                try write(piece)
            }
            (start, index) = (end, index + 1)
        } while start < locked.count
    }

    private func passwordKey(_ password: String, _ salt: Data, _ work: Int) -> Data {
        // The same letters can be stored in two ways.
        Scrypt.key(
            password: Data(password.precomposedStringWithCanonicalMapping.utf8),
            salt: Data("age-encryption.org/v1/scrypt".utf8) + salt, work: work
        ) { cryptography.hmacSHA256($0, key: $1) }
    }

    /// HKDF with SHA-256, for the one block of 32 bytes that is ever needed.
    private func derive(_ key: Data, salt: Data, _ purpose: String) -> Data {
        let first = cryptography.hmacSHA256(key, key: salt.isEmpty ? Data(count: 32) : salt)
        return cryptography.hmacSHA256(Data(purpose.utf8) + [1], key: first)
    }

    private func proof(of header: Data, _ fileKey: Data) -> Data {
        cryptography.hmacSHA256(header, key: derive(fileKey, salt: Data(), "header"))
    }

    /// A counter, and whether it ends here: so nothing can be left out or cut off.
    private static func nonce(_ index: Int, isLast: Bool) -> Data {
        Data(count: 3) + withUnsafeBytes(of: UInt64(index).bigEndian) { Data($0) } + [isLast ? 1 : 0]
    }

    private static func text(_ data: Data) -> String {
        String(data.base64EncodedString().prefix { $0 != "=" })
    }

    private static func data(_ text: String) -> Data? {
        // Some characters stand for the same bytes. Only the usual one is taken, as the
        // public tool does, so that no change goes unnoticed.
        Data(base64Encoded: text + String(repeating: "=", count: (4 - text.count % 4) % 4))
            .flatMap { Self.text($0) == text ? $0 : nil }
    }
}
