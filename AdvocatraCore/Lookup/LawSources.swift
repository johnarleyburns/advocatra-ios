// SPDX-License-Identifier: AGPL-3.0-only
//
// Where a form, publication, section or case can be read, from the way it is cited. Every kind of address and every
// entry in the tables was opened on 2026-12-28. What is not known gets no link, because a wrong one is worse.
import Foundation

/// Something to read, and where.
public struct LawSource: Sendable, Equatable, Identifiable {
    /// The way it is cited, such as "IRC § 162".
    public let label: String
    public var title: String?
    public let url: String
    public var id: String { url + label }

    public init(label: String, title: String? = nil, url: String) {
        self.label = label
        self.title = title
        self.url = url
    }

    /// Whose page it is.
    public var publisher: String {
        let host = url.dropFirst("https://".count).prefix { $0 != "/" }
        return switch host {
        case "www.irs.gov": "irs.gov"
        case "support.apple.com": "Apple Support"
        case "www.taxpayeradvocate.irs.gov": "Taxpayer Advocate Service"
        case "uscode.house.gov": "United States Code, House of Representatives"
        case "www.ecfr.gov": "eCFR, National Archives"
        case "www.govinfo.gov": "United States Reports, govinfo.gov"
        case "dawson.ustaxcourt.gov": url.contains("/search/") ? "DAWSON opinion search. The citation is copied, to paste in" : "DAWSON, U.S. Tax Court"
        case "www.courtlistener.com": "CourtListener, a nonprofit library"
        default: String(host)
        }
    }
}

public enum LawSources {
    public struct Found: Sendable, Equatable {
        public let range: Range<String.Index>
        public let source: LawSource
    }

    // MARK: Finding

    /// Every citation in a text, in its order.
    public static func find(in text: String) -> [Found] { find(in: text, anyCase: false) }

    /// The one thing that a short citation of our own means, such as "10.34(d)" of Circular 230.
    public static func source(for citation: String) -> LawSource? {
        find(in: citation).last?.source ?? find(in: "31 CFR \(citation)").first?.source
    }

    private static func find(in text: String, anyCase: Bool) -> [Found] {
        let whole = NSRange(text.startIndex..., in: text)
        var found: [(range: NSRange, source: LawSource)] = []
        for rule in anyCase ? looseRules : rules {
            for match in rule.expression.matches(in: text, range: whole) {
                let parts = (0..<match.numberOfRanges).map { index in
                    Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
                }
                for (group, source) in rule.sources(parts) {
                    let range = match.range(at: group)
                    // The first rule that fits wins.
                    if range.length > 0, !found.contains(where: { NSIntersectionRange($0.range, range).length > 0 }) { found.append((range, source)) }
                }
            }
        }
        return found.sorted { $0.range.location < $1.range.location }.compactMap { item in
            Range(item.range, in: text).map { Found(range: $0, source: item.source) }
        }
    }

    /// For the search field: a citation in any spelling, a bare number, or words of a title or a case.
    public static func lookUp(_ query: String) -> [LawSource] {
        let query = query.tidied
        guard query.count > 1 else { return [] }
        var results = find(in: query, anyCase: true).map(\.source)
        for start in ["Form ", "Publication ", "IRC § ", "26 CFR ", "31 CFR ", "Docket "] {
            guard !query.contains(" "), let first = find(in: start + query, anyCase: true).first else { continue }
            if start == "26 CFR ", query.hasPrefix("10.") { continue }
            if start == "31 CFR ", !query.hasPrefix("10.") { continue }
            if first.range.upperBound == (start + query).endIndex { results.append(first.source) }
        }
        let words = query.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init).filter { !["v", "vs", "the", "of", "irs"].contains($0) }
        func fits(_ text: String) -> Bool {
            let text = text.lowercased()
            return !words.isEmpty && words.allSatisfy { text.contains($0) }
        }
        results += cases.filter { fits($0.label) }.map(\.source)
        results += products.values.filter { fits("\($0.label) \($0.title ?? "")") }.sorted {
            ($0.label.hasPrefix("Form") ? 0 : 1, $0.label.count, $0.label) < ($1.label.hasPrefix("Form") ? 0 : 1, $1.label.count, $1.label)
        }.prefix(40)
        if words.contains(where: { $0.contains(where: \.isLetter) }) { results.append(opinionSearch(query)) }
        var seen: Set<String> = []
        return results.filter { seen.insert($0.url).inserted }
    }

    // MARK: Rules

    private struct Rule: Sendable {
        let expression: NSRegularExpression
        /// From the groups of a match to sources, each with the group that becomes the link.
        let sources: @Sendable ([String]) -> [(Int, LawSource)]
    }

    private static let rules = makeRules(anyCase: false)
    private static let looseRules = makeRules(anyCase: true)

    private static func makeRules(anyCase: Bool) -> [Rule] {
        func rule(_ pattern: String, _ sources: @escaping @Sendable ([String]) -> [(Int, LawSource)]) -> Rule {
            // The patterns are constants, and a test runs every one of them.
            Rule(expression: try! NSRegularExpression(pattern: pattern, options: anyCase ? .caseInsensitive : []), sources: sources)
        }
        func one(_ pattern: String, _ source: @escaping @Sendable ([String]) -> LawSource?) -> Rule {
            rule(pattern) { parts in source(parts).map { [(0, $0)] } ?? [] }
        }
        let paragraphs = #"((?:\([0-9A-Za-z]{1,5}\))*)"#
        let number = #"(?:[A-Z]{1,2}-?\d{1,2}[A-Z]?(?:-[A-Z]{1,3})?|\d{2,5}(?:-[A-Z0-9]{1,4})?)(?: \((?:OIC|Schedule [A-Z0-9-]+|[A-Z]{2,3})\))?"#
        var all = [
            // Regulations first, so that the numbers in them are not taken for something else.
            one(#"\b(\d{1,2}) C\.?F\.?R\.? (?:§§? ?|[Ss]ection )?(\d{1,4}\.\d+[A-Z]?(?:-\d+[A-Z]*)?)\#(paragraphs)"#) {
                regulation(title: $0[1], section: $0[2], paragraphs: $0[3])
            },
            one(#"\b(?:Treas\.? ?Reg\.?|Treasury Regulations?|Reg\.) ?(?:§§? ?|[Ss]ection |[Ss]ec\. )?(\d{1,3}\.\d+[A-Z]?(?:-\d+[A-Z]*)?)\#(paragraphs)"#) {
                regulation(title: "26", section: $0[1], paragraphs: $0[2])
            },
            one(#"\b(?:Circular (?:No\. )?230,? (?:§ ?|[Ss]ection )?|[Ss]ections? |§ ?)(10\.\d{1,2})\#(paragraphs)"#) {
                regulation(title: "31", section: $0[1], paragraphs: $0[2])
            },
            one(#"(?<![\w.])§ ?(\d{1,3}\.\d+[A-Z]?-\d+[A-Z]*)\#(paragraphs)"#) { regulation(title: "26", section: $0[1], paragraphs: $0[2]) },
            one(#"\bCircular (?:No\. )?230\b"#) { _ in LawSource(label: "Circular 230", title: "Practice before the IRS", url: Circular230.source) },
            // The Code
            one(#"\b(\d{1,2}) U\.? ?S\.? ?C\.? (?:§§? ?|[Ss]ection )?(\d{1,5}[A-Z]?)(?![\w-]|\.\d)\#(paragraphs)"#) { code(title: $0[1], section: $0[2], paragraphs: $0[3]) },
            one(#"\b(?:I\.?R\.?C\.?|Internal Revenue Code|Code) ?(?:§§? ?|[Ss]ections? |[Ss]ec\. )?(\d{1,4}[A-Z]?)(?![\w-]|\.\d)\#(paragraphs)"#) {
                code(title: "26", section: $0[1], paragraphs: $0[2])
            },
            // Without the name of the law, one digit is too little to go by.
            one(#"(?:\b[Ss]ections? |\b[Ss]ec\. |§§? ?)(\d{2,4}[A-Z]?)(?![\w-]|\.\d)\#(paragraphs)"#) { code(title: "26", section: $0[1], paragraphs: $0[2]) },
            // The IRS
            one(#"\bIRM (?:pt\. ?)?(\d{1,2})\.(\d{1,3})\.(\d{1,3})((?:\.\d+)*)"#) { manual($0) },
            one(#"\b(Rev\. ?Proc\.|Revenue Procedure|Rev\. ?Rul\.|Revenue Ruling|Notice|Announcement) (20\d\d)-(\d{1,3})\b"#) { guidance($0) },
            one(#"\b((?:CP|LT) ?\d{1,4}[A-Z]?|Letter \d{1,4}(?:-?[A-Z])?)\b"#) { letter($0[1]) },
            one(#"\b(?:Publication|Pub\.?) (\d{1,4}(?:-[A-Z]{1,2})?)\b"#) { product("P", $0[1]) },
            one(#"\bInstructions? (?:for|to) (?:Form )?(\#(number))"#) { product("I", $0[1]) },
            one(#"\bSchedule ([A-Z0-9-]{1,5}) \(Form (\d{3,4}(?:-[A-Z]{1,2})?)\)"#) { product("F", "\($0[2]) (Schedule \($0[1]))") },
            one(#"\bSchedule (SE|EIC|LEP|8812|1-A|[A-FHJR1-3])\b(?! \()"#) { product("F", "1040 (Schedule \($0[1]))") },
            rule(#"(?<!\w )\bForms? (\#(number))(?:(?:,| and| or|, and|, or) (\#(number)))?(?:(?:,| and| or|, and|, or) (\#(number)))?"#) { parts in
                // "Form 2848" is one link. In "Forms 2848 and 8821" each number has its own.
                let others = [2, 3].filter { !parts[$0].isEmpty }
                guard !others.isEmpty else { return product("F", parts[1]).map { [(0, $0)] } ?? [] }
                return ([1] + others).compactMap { group in product("F", parts[group]).map { (group, $0) } }
            },
            rule(#"(?<=\w )\bForms? (\#(number))"#) { parts in product("F", parts[1]).map { [(0, $0)] } ?? [] },
            // The courts
            one(#"\b(?:[Dd]ocket(?: (?:[Nn]o\.|[Nn]umber|[Nn]os\.))?|[Dd]kt\.(?: [Nn]o\.)?) ?(\d{1,5}-\d{2})[A-Z]{0,2}\b"#) {
                LawSource(label: "Docket \($0[1])", url: "https://dawson.ustaxcourt.gov/case-detail/\($0[1])")
            },
            one(#"\bT\. ?C\. ?(Memo|Summ(?:ary)?)\.? ?(?:Op(?:inion|\.) ?)?(\d{4}-\d{1,3})\b"#) {
                opinionSearch($0[1] == "Memo" ? "T.C. Memo. \($0[2])" : "T.C. Summary Opinion \($0[2])")
            },
            one(#"\b(\d{1,3}) (U\. ?S\.|T\. ?C\.|B\. ?T\. ?A\.|F\. ?(?:2d|3d|4th)|F\. Supp\.(?: ?[23]d)?) (\d{1,4})\b"#) { report($0[1], $0[2], $0[3]) },
        ]
        if anyCase {
            all.append(one(#"\b(\d{1,3}) (us|tc|bta|f2d|f3d|f4th) (\d{1,4})\b"#) { report($0[1], $0[2], $0[3]) })
        }
        for item in cases {
            all.append(one(item.pattern) { _ in item.source })
        }
        return all
    }

    // MARK: Addresses

    private static func regulation(title: String, section: String, paragraphs: String) -> LawSource {
        let anchor = paragraphs.isEmpty ? "" : "#p-\(section)\(paragraphs)"
        return LawSource(
            label: "\(title) CFR \(section)\(paragraphs)", url: "https://www.ecfr.gov/current/title-\(title)/section-\(section)\(anchor)")
    }

    private static func code(title: String, section: String, paragraphs: String) -> LawSource {
        let section = section.uppercased()
        return LawSource(
            label: (title == "26" ? "IRC § " : "\(title) U.S.C. ") + section + paragraphs,
            url: "https://uscode.house.gov/us/usc/t\(title)/s\(section)")
    }

    private static func manual(_ parts: [String]) -> LawSource? {
        let key = "\(parts[1]).\(parts[2]).\(parts[3])"
        guard let ending = manualEndings[key] else { return nil }
        func padded(_ text: String, _ width: Int) -> String { String(repeating: "0", count: max(0, width - text.count)) + text }
        return LawSource(
            label: "IRM \(key)\(parts[4])", title: "Internal Revenue Manual",
            url: "https://www.irs.gov/irm/part\(parts[1])/irm_\(padded(parts[1], 2))-\(padded(parts[2], 3))-\(padded(parts[3], 3))\(ending)")
    }

    private static func guidance(_ parts: [String]) -> LawSource {
        let word = parts[1].lowercased()
        let (kind, name) =
            word.contains("proc") ? ("rp", "Rev. Proc.") : word.contains("rul") ? ("rr", "Rev. Rul.") : word == "notice" ? ("n", "Notice") : ("a", "Announcement")
        let number = parts[3].count == 1 ? "0" + parts[3] : parts[3]
        // The yearly procedures 1 to 3 come out only in the first bulletin of the year.
        let isYearly = kind == "rp" && (Int(parts[3]) ?? 9) <= 3
        return LawSource(
            label: "\(name) \(parts[2])-\(parts[3])",
            url: isYearly ? "https://www.irs.gov/irb/\(parts[2])-01_IRB" : "https://www.irs.gov/pub/irs-drop/\(kind)-\(parts[2].suffix(2))-\(number).pdf")
    }

    private static func letter(_ name: String) -> LawSource? {
        let isLetter = name.lowercased().hasPrefix("letter")
        let key = (isLetter ? String(name.dropFirst(7)) : name.filter { $0 != " " }).uppercased()
        return letters[key].map { LawSource(label: isLetter ? "Letter \(key)" : key, url: $0) }
    }

    private static func product(_ kind: String, _ number: String) -> LawSource? { products["\(kind)|\(number.uppercased())"] }

    private static func report(_ volume: String, _ reporter: String, _ page: String) -> LawSource? {
        let plain = reporter.lowercased().filter { $0.isLetter || $0.isNumber }
        let names = [
            "us": "U.S.", "tc": "T.C.", "bta": "B.T.A.", "f2d": "F.2d", "f3d": "F.3d", "f4th": "F.4th", "fsupp": "F. Supp.",
            "fsupp2d": "F. Supp. 2d", "fsupp3d": "F. Supp. 3d",
        ]
        guard let name = names[plain] else { return nil }
        let citation = "\(volume) \(name) \(page)"
        if let known = cases.first(where: { $0.citation == citation }) { return known.source }
        // CourtListener has no page numbers for the newest volumes of the Tax Court.
        if plain == "tc", let volume = Int(volume), volume > 147 { return opinionSearch(citation) }
        return LawSource(label: citation, url: library(volume, name, page))
    }

    private static func library(_ volume: String, _ reporter: String, _ page: String) -> String {
        "https://www.courtlistener.com/c/\(reporter.replacingOccurrences(of: " ", with: "%20"))/\(volume)/\(page)/"
    }

    /// DAWSON takes no search in its address. What follows # is for the app, which copies it.
    private static func opinionSearch(_ text: String) -> LawSource {
        let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlHostAllowed) ?? ""
        return LawSource(label: text, title: "Search Tax Court opinions", url: "https://dawson.ustaxcourt.gov/search/opinion#\(encoded)")
    }

    // MARK: Tables

    /// By kind and number, such as "F|2848".
    static let products: [String: LawSource] = {
        var all: [String: LawSource] = [:]
        for line in IRSProducts.list.split(separator: "\n") {
            let parts = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 4 else { continue }
            let word = ["F": "Form", "I": "Instructions for Form", "P": "Publication"][parts[0]] ?? ""
            all["\(parts[0])|\(parts[1].uppercased())"] = LawSource(
                label: "\(word) \(parts[1])", title: parts[3].isEmpty ? nil : parts[3], url: "https://www.irs.gov/pub/irs-pdf/\(parts[2]).pdf")
        }
        // The app carries a few that the list leaves out.
        for form in FormCatalog.all where form.state == nil {
            let key = "F|\(form.number.uppercased())"
            if all[key] == nil { all[key] = LawSource(label: form.name, title: form.title, url: form.source) }
        }
        return all
    }()

    private static let manualEndings: [String: String] = {
        var all: [String: String] = [:]
        for (list, ending) in [(IRMSections.plain, ""), (IRMSections.withR, "r")] {
            for chapter in list.split(separator: " ") {
                let parts = chapter.split(separator: ":")
                guard parts.count == 2 else { continue }
                for section in parts[1].split(separator: ",") { all["\(parts[0]).\(section)"] = ending }
            }
        }
        return all
    }()

    private static let letters: [String: String] = {
        var all: [String: String] = [:]
        for line in letterPages.split(separator: "\n") {
            let parts = line.split(separator: "|").map(String.init)
            guard parts.count == 2 else { continue }
            let page = parts[1].dropFirst(2)
            all[parts[0]] =
                parts[1].hasPrefix("i:")
                ? "https://www.irs.gov/individuals/understanding-your-\(page)" : "https://www.taxpayeradvocate.irs.gov/notices/\(page)/"
        }
        return all
    }()

    struct Case: Sendable {
        let name: String
        let citation: String
        let source: LawSource
        /// "Welch v. Helvering", "Welch vs Helvering"
        let pattern: String
        var label: String { "\(name), \(citation)" }
    }

    /// Cases that come up often in tax practice. Not a citator: whether one is still good law has to be checked.
    static let cases: [Case] = caseList.split(separator: "\n").compactMap { line in
        let parts = line.split(separator: "|").map(String.init)
        guard parts.count == 3 else { return nil }
        let numbers = parts[1].split(separator: " ").map(String.init)
        let (volume, reporter, page) = (numbers[0], numbers[1], numbers[2])
        let label = "\(parts[0]), \(parts[1])"
        let source =
            switch parts[2] {
            case "govinfo": LawSource(label: label, url: "https://www.govinfo.gov/link/usreports/\(volume)/\(page)")
            case "dawson": LawSource(label: label, url: opinionSearch(parts[0]).url)
            default: LawSource(label: label, url: library(volume, reporter, page))
            }
        let sides = parts[0].components(separatedBy: " v. ")
        func escaped(_ side: String) -> String {
            // "Glenshaw Glass Co." is also cited as "Glenshaw Glass".
            var words = side.replacingOccurrences(of: ",", with: "").split(separator: " ").map(String.init)
            while let last = words.last, words.count > 1, ["Co.", "Inc.", "P.A.", "P.C.", "Association", "Associates", "Enterprises", "Consolidated"].contains(last) {
                words.removeLast()
            }
            if words == ["United", "States"] { return #"(?:United States|U\.? ?S\.?)"# }
            if words == ["Commissioner"] { return #"(?:Commissioner|Comm['’]r|Commr\.?|CIR)"# }
            return words.map(NSRegularExpression.escapedPattern).joined(separator: " ")
        }
        return Case(
            name: parts[0], citation: parts[1], source: source,
            pattern: #"\b"# + escaped(sides[0]) + #"(?:,? (?:Co\.|Inc\.|P\.A\.|P\.C\.|Ass['’]n|Association|Associates|Enterprises|Consolidated))*"#
                + #" (?:v|vs)\.? "# + escaped(sides[1]) + #"(?!\w)"#)
    }

    private static let caseList = """
        Ballard v. Commissioner|544 U.S. 40|govinfo
        Beard v. Commissioner|82 T.C. 766|courtlistener
        Boechler, P.C. v. Commissioner|596 U.S. 199|courtlistener
        Bradford v. Commissioner|796 F.2d 303|courtlistener
        Burnet v. Logan|283 U.S. 404|govinfo
        Chai v. Commissioner|851 F.3d 190|courtlistener
        Cheek v. United States|498 U.S. 192|courtlistener
        Cohan v. Commissioner|39 F.2d 540|courtlistener
        Commissioner v. Banks|543 U.S. 426|govinfo
        Commissioner v. Duberstein|363 U.S. 278|govinfo
        Commissioner v. Flowers|326 U.S. 465|govinfo
        Commissioner v. Glenshaw Glass Co.|348 U.S. 426|govinfo
        Commissioner v. Groetzinger|480 U.S. 23|govinfo
        Commissioner v. Idaho Power Co.|418 U.S. 1|govinfo
        Commissioner v. Soliman|506 U.S. 168|govinfo
        Commissioner v. Tufts|461 U.S. 300|govinfo
        Cottage Savings Association v. Commissioner|499 U.S. 554|govinfo
        Couch v. United States|409 U.S. 322|govinfo
        Crane v. Commissioner|331 U.S. 1|govinfo
        Eisner v. Macomber|252 U.S. 189|govinfo
        Fisher v. United States|425 U.S. 391|govinfo
        Flora v. United States|362 U.S. 145|govinfo
        Freytag v. Commissioner|501 U.S. 868|govinfo
        Golsen v. Commissioner|54 T.C. 742|courtlistener
        Goza v. Commissioner|114 T.C. 176|courtlistener
        Graev v. Commissioner|149 T.C. 485|dawson
        Gregory v. Helvering|293 U.S. 465|govinfo
        Helvering v. Horst|311 U.S. 112|courtlistener
        Higbee v. Commissioner|116 T.C. 438|courtlistener
        Holland v. United States|348 U.S. 121|govinfo
        INDOPCO, Inc. v. Commissioner|503 U.S. 79|govinfo
        James v. United States|366 U.S. 213|courtlistener
        Knetsch v. United States|364 U.S. 361|govinfo
        Loper Bright Enterprises v. Raimondo|603 U.S. 369|courtlistener
        Lucas v. Earl|281 U.S. 111|govinfo
        Mayo Foundation v. United States|562 U.S. 44|govinfo
        Moore v. United States|602 U.S. 572|courtlistener
        Neonatology Associates, P.A. v. Commissioner|115 T.C. 43|courtlistener
        New Colonial Ice Co. v. Helvering|292 U.S. 435|govinfo
        North American Oil Consolidated v. Burnet|286 U.S. 417|govinfo
        Old Colony Trust Co. v. Commissioner|279 U.S. 716|govinfo
        Porter v. Commissioner|132 T.C. 203|courtlistener
        Sanford v. Commissioner|50 T.C. 823|courtlistener
        Sego v. Commissioner|114 T.C. 604|courtlistener
        United States v. Boyle|469 U.S. 241|govinfo
        United States v. Correll|389 U.S. 299|govinfo
        United States v. Gilmore|372 U.S. 39|govinfo
        United States v. Kirby Lumber Co.|284 U.S. 1|govinfo
        United States v. Powell|379 U.S. 48|govinfo
        Upjohn Co. v. United States|449 U.S. 383|govinfo
        Vinatieri v. Commissioner|133 T.C. 392|courtlistener
        Welch v. Helvering|290 U.S. 111|govinfo
        """

    /// i: irs.gov, t: the Taxpayer Advocate Service.
    private static let letterPages = """
        CP01A|i:cp01a-notice
        CP05|i:cp05-notice
        CP05A|i:cp05a-notice
        CP06|i:cp06-cp06a-notice
        CP11|i:cp11-notice
        CP12|i:cp12-notice
        CP14|i:cp14-notice
        CP14H|i:cp14h-notice
        CP14I|i:cp14i-notice
        CP16|i:cp16-notice
        CP2000|i:cp2000-series-notice
        CP21A|i:cp21a-notice
        CP21B|i:cp21b-notice
        CP22A|i:cp22a-notice
        CP23|i:cp23-notice
        CP24|i:cp24-notice
        CP2501|i:cp2501-notice
        CP3219A|i:cp3219a-notice
        CP39|i:cp39-notice
        CP40|i:cp40-notice
        CP49|i:cp49-notice
        CP501|i:cp501-notice
        CP503|i:cp503-notice
        CP504|i:cp504-notice
        CP504B|i:cp504b-notice
        CP5071|i:cp5071-series-notice
        CP521|i:cp521-notice
        CP523|i:cp523-notice
        CP60|i:cp60-notice
        CP62|i:cp62-notice
        CP71C|i:cp71c-notice
        CP75|i:cp75-notice
        CP77|i:cp77-notice
        CP90|i:cp90-notice
        CP92|i:cp92-notice
        CP242|i:cp242-notice
        CP297|i:cp297-notice
        CP297A|i:cp297a-notice
        LT11|i:lt11-notice-or-letter-1058
        LT16|i:lt16-notice
        1058|t:letter-1058
        11|t:letter-11
        1277|t:letter-1277
        1278|t:letter-1278
        12C|i:letter-12c
        1802C|t:letter-1802c
        2202-B|t:letter-2202-b
        2682|t:letter-2682
        3171|t:letter-3171
        3172|t:letter-3172
        3177|t:letter-3177
        3193|t:letter-3193
        3210|t:letter-3210
        3219|t:letter-3219
        3288|t:letter-3288
        3573|t:letter-3573
        3820|t:letter-3820
        3846|t:letter-3846
        3886|t:letter-3886
        4380|t:letter-4380
        4383|t:letter-4383
        4388|t:letter-4388
        4389|t:letter-4389
        4390|t:letter-4390
        4439|t:letter-4439
        4440|t:letter-4440
        4800C|i:letter-4800c
        4837|t:letter-4837
        4993|t:letter-4993
        5071C|i:cp5071-series-notice
        5100|t:letter-5100
        5145|t:letter-5145
        5157|t:letter-5157
        5216C|t:letter-5216c
        525|t:letter-525
        5747C|i:letter-5747c
        5972C|t:letter-5972c
        913|t:letter-913
        915|t:letter-915
        965|t:letter-965
        966|t:letter-966
        """
}
