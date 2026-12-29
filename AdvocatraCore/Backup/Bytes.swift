// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// Something long that is read a piece at a time, so that a backup never has to fit into memory.
public protocol ByteSource {
    var count: Int { get }
    /// Exactly these bytes, or an error.
    func bytes(_ range: Range<Int>) throws -> Data
}

public struct MemoryBytes: ByteSource {
    private let data: Data
    public init(_ data: Data) { self.data = data }
    public var count: Int { data.count }

    public func bytes(_ range: Range<Int>) throws -> Data {
        guard range.lowerBound >= 0, range.upperBound <= data.count else { throw FileBytes.Problem.cutShort }
        return Data(data[data.startIndex + range.lowerBound..<data.startIndex + range.upperBound])
    }
}

/// Not mapped into memory: a protected file that iOS closes while the device is locked then gives an error, not a crash.
public final class FileBytes: ByteSource {
    public enum Problem: Error { case cutShort }

    private let handle: FileHandle
    public let count: Int

    public init(_ url: URL) throws {
        handle = try FileHandle(forReadingFrom: url)
        count = Int(try handle.seekToEnd())
    }

    deinit { try? handle.close() }

    public func bytes(_ range: Range<Int>) throws -> Data {
        guard !range.isEmpty else { return Data() }
        return try pooled {
            try handle.seek(toOffset: UInt64(range.lowerBound))
            guard let data = try handle.read(upToCount: range.count), data.count == range.count else { throw Problem.cutShort }
            return data
        }
    }
}

/// Lets go of what Foundation holds on to, which adds up over thousands of pieces.
public func pooled<Value>(_ work: () throws -> Value) rethrows -> Value {
    #if canImport(ObjectiveC)
    try autoreleasepool { try work() }
    #else
    try work()
    #endif
}
