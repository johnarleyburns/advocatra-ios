// SPDX-License-Identifier: AGPL-3.0-only

/// US dollars as whole cents.
public enum Cents {
    /// "1,250.50" or "$80". Nil for anything else, a negative amount included.
    public static func parse(_ text: String) -> Int? {
        var kept = text.filter { !$0.isWhitespace && $0 != "," }
        if kept.first == "$" { kept.removeFirst() }
        let parts = kept.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
            parts.contains(where: { !$0.isEmpty }), parts.count == 1 || parts[1].count <= 2,
            let dollars = parts[0].isEmpty ? 0 : Int(parts[0]), dollars < 1_000_000_000
        else { return nil }
        var cents = parts.count == 2 ? String(parts[1]) : ""
        while cents.count < 2 { cents.append("0") }
        return Int(cents).map { dollars * 100 + $0 }
    }

    /// "$1,250.50"
    public static func text(_ cents: Int) -> String {
        var dollars = String(abs(cents) / 100)
        var groups: [String] = []
        while dollars.count > 3 {
            groups.insert(String(dollars.suffix(3)), at: 0)
            dollars.removeLast(3)
        }
        return (cents < 0 ? "-$" : "$") + ([dollars] + groups).joined(separator: ",") + "." + two(abs(cents) % 100)
    }

    /// "1250.50", for files.
    public static func plain(_ cents: Int) -> String {
        (cents < 0 ? "-" : "") + "\(abs(cents) / 100)." + two(abs(cents) % 100)
    }

    private static func two(_ number: Int) -> String { number < 10 ? "0\(number)" : "\(number)" }
}
