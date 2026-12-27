// SPDX-License-Identifier: AGPL-3.0-only
//
// Just enough of the ZIP format (PKWARE APPNOTE.TXT) for a backup: files are
// stored as they are, because PDFs are packed already.
import Foundation

enum Zip {
    enum Problem: Error { case tooLarge, unreadable }

    typealias Entry = (name: String, data: Data)

    static func isArchive(_ file: Data) -> Bool { file.starts(with: [0x50, 0x4B, 0x03, 0x04]) }

    /// `day` is what a computer shows as the date of the files.
    static func pack(_ entries: [Entry], day: String) throws(Problem) -> Data {
        // Without ZIP64 there is room for 65,534 files and 4 GB.
        let size = entries.reduce(0) { $0 + $1.data.count + 2 * $1.name.utf8.count + 76 }
        guard entries.count < 0xFFFF, size < 0xFFFF_FFFF - 22 else { throw .tooLarge }
        let parts = day.split(separator: "-").compactMap { Int($0) }
        let date = parts.count == 3 && parts[0] >= 1980 ? (parts[0] - 1980) << 9 | parts[1] << 5 | parts[2] : 0x21

        var file = Data(capacity: size + 22)
        var list = Data()
        for (name, data) in entries {
            let start = file.count
            // Version 2.0, names in UTF-8, stored, at midnight.
            var common = Data()
            for value in [20, 0x0800, 0, 0, date] { common.append(value, bytes: 2) }
            for value in [Int(crc32(data)), data.count, data.count] { common.append(value, bytes: 4) }
            for value in [name.utf8.count, 0] { common.append(value, bytes: 2) }

            file.append(0x0403_4B50, bytes: 4)
            file.append(common)
            file.append(contentsOf: name.utf8)
            file.append(data)

            list.append(0x0201_4B50, bytes: 4)
            list.append(20, bytes: 2)
            list.append(common)
            // No comment, first disk, no attributes.
            list.append(Data(count: 10))
            list.append(start, bytes: 4)
            list.append(contentsOf: name.utf8)
        }
        let start = file.count
        file.append(list)
        file.append(0x0605_4B50, bytes: 4)
        file.append(0, bytes: 4)
        file.append(entries.count, bytes: 2)
        file.append(entries.count, bytes: 2)
        file.append(list.count, bytes: 4)
        file.append(start, bytes: 4)
        file.append(0, bytes: 2)
        return file
    }

    /// Every file in it, whole and checked. The names can be anything: never use one as a path without a look.
    static func unpack(_ archive: Data) throws(Problem) -> [Entry] {
        let archive = archive.startIndex == 0 ? archive : Data(archive)
        func number(_ at: Int, _ bytes: Int) throws(Problem) -> Int {
            guard at >= 0, at + bytes <= archive.count else { throw .unreadable }
            return (0..<bytes).reduce(0) { $0 | Int(archive[at + $1]) << (8 * $1) }
        }
        // The list of files is at the end, before a comment of 65,535 bytes at most.
        guard
            let end = archive.range(
                of: Data([0x50, 0x4B, 0x05, 0x06]), options: .backwards,
                in: max(0, archive.count - 65_557)..<archive.count)?.lowerBound
        else { throw .unreadable }
        guard end + 22 + (try number(end + 20, 2)) == archive.count else { throw .unreadable }
        var at = try number(end + 16, 4)
        var entries: [Entry] = []
        for _ in 0..<(try number(end + 10, 2)) {
            guard try number(at, 4) == 0x0201_4B50, try number(at + 8, 2) & 1 == 0, try number(at + 10, 2) == 0
            else { throw .unreadable }
            let crc = try number(at + 16, 4)
            let size = try number(at + 24, 4)
            let nameLength = try number(at + 28, 2)
            let start = try number(at + 42, 4)
            guard at + 46 + nameLength <= archive.count else { throw .unreadable }
            let name = String(decoding: archive[at + 46..<at + 46 + nameLength], as: UTF8.self)
            at += 46 + nameLength + (try number(at + 30, 2)) + (try number(at + 32, 2))

            guard try number(start, 4) == 0x0403_4B50 else { throw .unreadable }
            let body = start + 30 + (try number(start + 26, 2)) + (try number(start + 28, 2))
            guard body + size <= archive.count else { throw .unreadable }
            let data = Data(archive[body..<body + size])
            guard Int(crc32(data)) == crc else { throw .unreadable }
            entries.append((name, data))
        }
        return entries
    }

    private static let table: [UInt32] = (0..<256).map { index in
        (0..<8).reduce(UInt32(index)) { value, _ in value & 1 == 1 ? 0xEDB8_8320 ^ value >> 1 : value >> 1 }
    }

    static func crc32(_ data: Data) -> UInt32 {
        let table = table
        return ~data.withUnsafeBytes { bytes in
            bytes.reduce(UInt32.max) { table[Int(UInt8(truncatingIfNeeded: $0) ^ $1)] ^ $0 >> 8 }
        }
    }
}

extension Data {
    /// Lowest byte first.
    fileprivate mutating func append(_ value: Int, bytes: Int) {
        for index in 0..<bytes { append(UInt8(truncatingIfNeeded: value >> (8 * index))) }
    }
}
