// SPDX-License-Identifier: AGPL-3.0-only
//
// Just enough of the ZIP format (PKWARE APPNOTE.TXT) for a backup: files are
// stored as they are, because PDFs are packed already.
import Foundation

enum Zip {
    enum Problem: Error { case tooLarge, unreadable }

    typealias Entry = (name: String, data: Data)

    static func isArchive(_ file: Data) -> Bool { file.starts(with: [0x50, 0x4B, 0x03, 0x04]) }

    /// Writes one file after the other, and the list of them at the end.
    struct Packer {
        private let write: (Data) throws -> Void
        private let date: Int
        private var position = 0
        private var list = Data()
        private var files = 0

        /// `day` is what a computer shows as the date of the files.
        init(day: String, write: @escaping (Data) throws -> Void) {
            self.write = write
            let parts = day.split(separator: "-").compactMap { Int($0) }
            date = parts.count == 3 && parts[0] >= 1980 ? (parts[0] - 1980) << 9 | parts[1] << 5 | parts[2] : 0x21
        }

        mutating func add(_ name: String, _ data: Data) throws {
            // Without ZIP64 there is room for 65,534 files and 4 GB.
            let after = position + data.count + list.count + 2 * name.utf8.count + 76 + 22
            guard files + 1 < 0xFFFF, after < 0xFFFF_FFFF else { throw Problem.tooLarge }
            // Version 2.0, names in UTF-8, stored, at midnight.
            var common = Data()
            for value in [20, 0x0800, 0, 0, date] { common.append(value, bytes: 2) }
            for value in [Int(crc32(data)), data.count, data.count] { common.append(value, bytes: 4) }
            for value in [name.utf8.count, 0] { common.append(value, bytes: 2) }

            var head = Data()
            head.append(0x0403_4B50, bytes: 4)
            head.append(common)
            head.append(contentsOf: name.utf8)

            list.append(0x0201_4B50, bytes: 4)
            list.append(20, bytes: 2)
            list.append(common)
            // No comment, first disk, no attributes.
            list.append(Data(count: 10))
            list.append(position, bytes: 4)
            list.append(contentsOf: name.utf8)

            try write(head)
            try write(data)
            position += head.count + data.count
            files += 1
        }

        func finish() throws {
            var end = list
            end.append(0x0605_4B50, bytes: 4)
            end.append(0, bytes: 4)
            end.append(files, bytes: 2)
            end.append(files, bytes: 2)
            end.append(list.count, bytes: 4)
            end.append(position, bytes: 4)
            end.append(0, bytes: 2)
            try write(end)
        }
    }

    static func pack(_ entries: [Entry], day: String) throws -> Data {
        var file = Data()
        var packer = Packer(day: day) { file.append($0) }
        for (name, data) in entries { try packer.add(name, data) }
        try packer.finish()
        return file
    }

    /// A file in the archive. The name can be anything: never use one as a path without a look.
    struct Item {
        let name: String
        let body: Range<Int>
        let crc: Int
    }

    private static func number(_ data: Data, _ at: Int, _ bytes: Int) throws -> Int {
        guard at >= 0, at + bytes <= data.count else { throw Problem.unreadable }
        return (0..<bytes).reduce(0) { $0 | Int(data[data.startIndex + at + $1]) << (8 * $1) }
    }

    /// What is in it, without reading it all.
    static func items(in archive: any ByteSource) throws -> [Item] {
        // The list of files is at the end, before a comment of 65,535 bytes at most.
        let tailStart = max(0, archive.count - 65_557)
        let tail = try archive.bytes(tailStart..<archive.count)
        guard let mark = tail.range(of: Data([0x50, 0x4B, 0x05, 0x06]), options: .backwards)?.lowerBound else { throw Problem.unreadable }
        let end = mark - tail.startIndex
        guard end + 22 + (try number(tail, end + 20, 2)) == tail.count else { throw Problem.unreadable }
        let (files, listStart) = (try number(tail, end + 10, 2), try number(tail, end + 16, 4))
        guard listStart <= tailStart + end else { throw Problem.unreadable }
        let list = try archive.bytes(listStart..<tailStart + end)
        var at = 0
        var items: [Item] = []
        for _ in 0..<files {
            guard try number(list, at, 4) == 0x0201_4B50, try number(list, at + 8, 2) & 1 == 0, try number(list, at + 10, 2) == 0
            else { throw Problem.unreadable }
            let (crc, size) = (try number(list, at + 16, 4), try number(list, at + 24, 4))
            let (nameLength, start) = (try number(list, at + 28, 2), try number(list, at + 42, 4))
            guard at + 46 + nameLength <= list.count, start + 30 <= archive.count else { throw Problem.unreadable }
            let name = String(decoding: list[list.startIndex + at + 46..<list.startIndex + at + 46 + nameLength], as: UTF8.self)
            at += 46 + nameLength + (try number(list, at + 30, 2)) + (try number(list, at + 32, 2))

            let head = try archive.bytes(start..<start + 30)
            guard try number(head, 0, 4) == 0x0403_4B50 else { throw Problem.unreadable }
            let body = start + 30 + (try number(head, 26, 2)) + (try number(head, 28, 2))
            guard body + size <= archive.count else { throw Problem.unreadable }
            items.append(Item(name: name, body: body..<body + size, crc: crc))
        }
        return items
    }

    /// Whole and checked.
    static func data(of item: Item, in archive: any ByteSource) throws -> Data {
        let data = try archive.bytes(item.body)
        guard Int(crc32(data)) == item.crc else { throw Problem.unreadable }
        return data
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
