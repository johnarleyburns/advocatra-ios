// SPDX-License-Identifier: AGPL-3.0-only

/// Tax years as people type them: "2021-2023, 2025".
public enum TaxYears {
    /// Nil when something in the text is not a year or a range of years.
    public static func parse(_ text: String) -> [Int]? {
        var tidy = text.replacingOccurrences(ofAny: ["–", "—"], with: "-")
        while tidy.contains(" -") || tidy.contains("- ") {
            tidy = tidy.replacingOccurrences(ofAny: [" -", "- "], with: "-")
        }
        var years = Set<Int>()
        for part in tidy.split(whereSeparator: { $0 == "," || $0 == ";" || $0.isWhitespace }) {
            let ends = part.split(separator: "-", omittingEmptySubsequences: false).map { year($0) }
            switch ends.count {
            case 1:
                guard let only = ends[0] else { return nil }
                years.insert(only)
            case 2:
                guard let first = ends[0], let last = ends[1], first <= last else { return nil }
                years.formUnion(first...last)
            default:
                return nil
            }
        }
        return years.sorted()
    }

    /// Three or more years in a row become a range.
    public static func text(_ years: [Int]) -> String {
        var runs: [ClosedRange<Int>] = []
        for year in Set(years).sorted() {
            if let last = runs.last, last.upperBound + 1 == year {
                runs[runs.count - 1] = last.lowerBound...year
            } else {
                runs.append(year...year)
            }
        }
        return runs.flatMap { run in
            run.count >= 3 ? ["\(run.lowerBound)-\(run.upperBound)"] : run.map(String.init)
        }.joined(separator: ", ")
    }

    private static func year(_ text: Substring) -> Int? {
        guard text.count == 4, let year = Int(text), (1900...2100).contains(year) else { return nil }
        return year
    }
}

extension String {
    fileprivate func replacingOccurrences(ofAny targets: [String], with replacement: String) -> String {
        targets.reduce(self) { $0.split(separator: $1, omittingEmptySubsequences: false).joined(separator: replacement) }
    }
}
