// SPDX-License-Identifier: AGPL-3.0-only
//
// What an enrolled agent owes to stay enrolled. The rules, read on 2026-12-27:
// - 31 CFR 10.6(d): when enrollment is renewed. 10.6(e): how many hours. 10.6(g): only full hours count.
// - IRS Publication 5186 (Rev. 2-2026): the same as tables, tested number by number.
// - irs.gov/tax-professionals/enrolled-agents/maintain-your-enrolled-agent-status: courses before the month of
//   enrollment do not count, extra ethics does not count as tax law, and the PTIN is renewed from mid-October to December 31.

/// By the last digit of the Social Security number. Only the group is kept, never the number.
public enum EnrollmentGroup: String, Codable, Sendable, CaseIterable {
    case zeroToThree = "0-3"
    case fourToSix = "4-6"
    case sevenToNine = "7-9"

    public var title: String {
        switch self {
        case .zeroToThree: "0, 1, 2 or 3"
        case .fourToSix: "4, 5 or 6"
        case .sevenToNine: "7, 8, 9 or no SSN"
        }
    }

    /// 10.6(d)(2)(ii) to (iv). Every third year after it is one too.
    private var firstRenewal: Int {
        switch self {
        case .zeroToThree: 2004
        case .fourToSix: 2005
        case .sevenToNine: 2006
        }
    }

    /// The renewal for the cycle that a year is part of. It takes effect on April 1 after the cycle's last year.
    func renewalYear(for year: Int) -> Int {
        let past = (year + 1 - firstRenewal) % 3
        return year + 1 + (3 - (past + 3) % 3) % 3
    }
}

public enum CESubject: String, Codable, Sendable, CaseIterable {
    case taxLaw = "tax-law"
    case update
    case ethics

    public var title: String {
        switch self {
        case .taxLaw: "Federal tax law"
        case .update: "Federal tax law update"
        case .ethics: "Ethics"
        }
    }
}

public struct CECourse: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var provider: String?
    public var programNumber: String?
    /// The day it was completed.
    public var day: String
    public var subject: CESubject
    public var hours: Int
    /// The PDF of the certificate, by the name of its file.
    public var certificate: String?

    public init(
        id: String, title: String, provider: String? = nil, programNumber: String? = nil, day: String, subject: CESubject,
        hours: Int, certificate: String? = nil
    ) {
        self.id = id
        self.title = title
        self.provider = provider
        self.programNumber = programNumber
        self.day = day
        self.subject = subject
        self.hours = hours
        self.certificate = certificate
    }
}

public struct CEYear: Sendable, Equatable, Identifiable {
    public let year: Int
    /// With the ethics in it.
    public let hoursNeeded: Int
    public let ethicsNeeded: Int
    public let taxHours: Int
    public let ethicsHours: Int
    public var id: Int { year }

    /// Extra ethics counts for nothing.
    public var hoursCounted: Int { taxHours + min(ethicsHours, ethicsNeeded) }
    public var ethicsMissing: Int { max(0, ethicsNeeded - ethicsHours) }
    public var hoursMissing: Int { max(hoursNeeded - hoursCounted, ethicsMissing) }
}

public struct CECycle: Sendable, Equatable {
    public let renewalYear: Int
    /// From the year of enrollment on.
    public let years: [CEYear]
    public let hoursNeeded: Int

    public var hoursCounted: Int { years.reduce(0) { $0 + $1.hoursCounted } }
    public var ethicsMissing: Int { years.reduce(0) { $0 + $1.ethicsMissing } }
    public var hoursMissing: Int { max(hoursNeeded - hoursCounted, ethicsMissing) }
    public var isComplete: Bool { hoursMissing == 0 && years.allSatisfy { $0.hoursMissing == 0 } }
    public var lastDay: String { "\(renewalYear - 1)-12-31" }
    /// 10.6(d)(2)(v). In 2026 the IRS page said October 1; the regulation and Publication 5186 say November 1.
    public var renewalOpens: String { "\(renewalYear - 1)-11-01" }
    public var renewalCloses: String { "\(renewalYear)-01-31" }
}

/// One thing that is still to do, and by when.
public struct CENeed: Sendable, Equatable, Identifiable {
    public enum Kind: Hashable, Sendable {
        /// Can no longer be made up by a course.
        case shortYear(Int)
        case shortCycle(Int)
        case yearHours(Int)
        case ptin(Int)
        case enrollment(Int)
        /// By the renewal year of the cycle.
        case cycleHours(Int)
    }

    public let kind: Kind
    public let text: String
    public let due: String
    public var id: Kind { kind }

    /// The time for it has passed for good.
    public var isLost: Bool {
        switch kind {
        case .shortYear, .shortCycle: true
        case .yearHours, .ptin, .enrollment, .cycleHours: false
        }
    }

    public func isOverdue(on today: String) -> Bool { due < today }
}

public struct CEStatus: Sendable, Equatable {
    public enum Standing: Sendable { case current, due, behind }

    public let standing: Standing
    /// Soonest first.
    public let needs: [CENeed]
    /// In one line, for the front page.
    public let headline: String
    /// The first one that can still be done.
    public var next: CENeed? { needs.first { !$0.isLost } }
}

public struct ContinuingEducation: Codable, Sendable, Equatable {
    public var enrolledOn: String
    public var group: EnrollmentGroup
    public var courses: [CECourse]
    /// Years whose April 1 a filed renewal takes effect on.
    public var renewalsFiled: [Int]
    /// Years for which the PTIN has been renewed.
    public var ptinYears: [Int]

    public init(
        enrolledOn: String, group: EnrollmentGroup, courses: [CECourse] = [], renewalsFiled: [Int] = [], ptinYears: [Int] = []
    ) {
        self.enrolledOn = enrolledOn
        self.group = group
        self.courses = courses
        self.renewalsFiled = renewalsFiled
        self.ptinYears = ptinYears
    }

    public var newestCourses: [CECourse] { courses.sorted { ($0.day, $0.id) > ($1.day, $1.id) } }
    public mutating func save(_ course: CECourse) { courses.replaceOrAppend(course) }
    public mutating func deleteCourse(_ id: String) { courses.removeAll { $0.id == id } }

    public mutating func markDone(_ kind: CENeed.Kind) {
        switch kind {
        case let .enrollment(year): if !renewalsFiled.contains(year) { renewalsFiled.append(year) }
        case let .ptin(year): if !ptinYears.contains(year) { ptinYears.append(year) }
        case .shortYear, .shortCycle, .yearHours, .cycleHours: break
        }
    }

    // MARK: Counting

    /// Courses count from the first day of the month of enrollment.
    public func counts(_ course: CECourse) -> Bool { course.day.prefix(7) >= enrolledOn.prefix(7) }

    private var enrolledYear: Int { Self.year(of: enrolledOn) }
    private static func year(of day: String) -> Int { Int(day.prefix(4)) ?? 0 }

    private func months(in year: Int) -> Int {
        guard year == enrolledYear else { return year > enrolledYear ? 12 : 0 }
        return 13 - (Int(enrolledOn.dropFirst(5).prefix(2)) ?? 1)
    }

    /// `today` leaves out courses entered for a later day.
    public func cycle(containing year: Int, today: String) -> CECycle {
        let renewal = group.renewalYear(for: year)
        let years = (renewal - 3...renewal - 1).filter { $0 >= enrolledYear }
        return CECycle(
            renewalYear: renewal,
            years: years.map { year in
                let taken = courses.filter { Self.year(of: $0.day) == year && $0.day <= today && counts($0) }
                let ethics = taken.filter { $0.subject == .ethics }.reduce(0) { $0 + $1.hours }
                return CEYear(
                    year: year,
                    // 10.6(e)(2)(ii) asks 16 of every year. The year of enrollment cannot owe more than its months do.
                    hoursNeeded: min(16, 2 * months(in: year)), ethicsNeeded: 2,
                    taxHours: taken.reduce(0) { $0 + $1.hours } - ethics, ethicsHours: ethics)
            },
            // 10.6(e)(2)(iii): two hours for each month enrolled, which for three whole years is the usual 72.
            hoursNeeded: years.reduce(0) { $0 + 2 * months(in: $1) })
    }

    /// Whoever enrolls after November 1 and before April 2 of a renewal period waits for the next one: 10.6(d)(2)(v).
    public func renews(in year: Int) -> Bool {
        enrolledOn <= "\(year - 1)-11-01"
    }

    // MARK: What is to do

    public func status(today: String) -> CEStatus {
        let year = Self.year(of: today)
        let now = cycle(containing: year, today: today)
        var needs: [CENeed] = []

        // The cycle that ended on December 31 matters until its renewal is filed.
        if now.renewalYear == year + 3, enrolledYear < year {
            let last = cycle(containing: year - 1, today: today)
            // Whoever enrolled too late to renew owes the hours all the same: IRS, FAQs on continuing education for enrolled agents, read 2027-01-01.
            if !renews(in: year) { needs += last.years.compactMap(short) }
            if renews(in: year), !renewalsFiled.contains(year) {
                needs += last.years.compactMap(short)
                if last.hoursMissing > last.years.reduce(0, { $0 + $1.hoursMissing }) {
                    let text = "The cycle that ended in \(year - 1) is \(last.hoursMissing) hours short"
                    needs.append(CENeed(kind: .shortCycle(year), text: text, due: last.lastDay))
                }
                needs.append(renewal(last))
            }
        }
        needs += now.years.filter { $0.year < year }.compactMap(short)
        if let current = now.years.first(where: { $0.year == year }) {
            let isLast = year == now.renewalYear - 1
            let missing = isLast ? max(now.hoursMissing - lost(now, before: year), current.hoursMissing) : current.hoursMissing
            if missing > 0 {
                needs.append(
                    CENeed(
                        kind: .yearHours(year), text: Self.hours(missing, ethics: current.ethicsMissing, "in \(year)"),
                        due: "\(year)-12-31"))
            }
            // 10.6(e)(2)(ii): every year has its own minimum. Hours of one year never count for another.
            for coming in now.years where coming.year > year && coming.hoursMissing > 0 {
                let text = "At least \(coming.hoursNeeded) hours in \(coming.year), \(coming.ethicsNeeded) of them ethics"
                needs.append(CENeed(kind: .yearHours(coming.year), text: text, due: "\(coming.year)-12-31"))
            }
            if !isLast, now.hoursMissing > 0 {
                // Without the ethics of years that have ended, which no course can make up.
                let gone = now.years.filter { $0.year < year }.reduce(0) { $0 + $1.ethicsMissing }
                let text = Self.hours(now.hoursMissing - gone, ethics: now.ethicsMissing - gone, "in the whole cycle")
                needs.append(CENeed(kind: .cycleHours(now.renewalYear), text: text, due: now.lastDay))
            }
        }
        if today >= now.renewalOpens, renews(in: now.renewalYear), !renewalsFiled.contains(now.renewalYear) {
            needs.append(renewal(now))
        }
        // "Between mid-October and December 31 each year", in the words of the IRS.
        if today >= "\(year)-10-15", !ptinYears.contains(year + 1) { needs.append(Self.ptin(year + 1)) }

        needs = needs.enumerated().sorted { ($0.element.due, $0.offset) < ($1.element.due, $1.offset) }.map(\.element)
        let soon = needs.filter { (CaseDay.days(from: today, to: $0.due) ?? 0) <= 92 }
        let first = needs.first { $0.isOverdue(on: today) } ?? soon.first
        return CEStatus(
            standing: soon.contains { $0.isOverdue(on: today) } ? .behind : soon.isEmpty ? .current : .due, needs: needs,
            headline: first?.text ?? "You are current")
    }

    /// Ethics of a year that has ended cannot be taken in a later one.
    private func lost(_ cycle: CECycle, before year: Int) -> Int {
        max(0, cycle.ethicsMissing - (cycle.years.first { $0.year == year }?.ethicsMissing ?? 0))
    }

    private func short(_ year: CEYear) -> CENeed? {
        guard year.hoursMissing > 0 else { return nil }
        let count = year.hoursMissing == 1 ? "1 hour" : "\(year.hoursMissing) hours"
        let ethics =
            year.ethicsMissing == 0
            ? "" : year.ethicsMissing == year.hoursMissing ? " of ethics" : ", \(year.ethicsMissing) of them ethics"
        let text = ethics.hasPrefix(" of") ? "\(year.year) ended \(count)\(ethics) short" : "\(year.year) ended \(count) short\(ethics)"
        return CENeed(kind: .shortYear(year.year), text: text, due: "\(year.year)-12-31")
    }

    private func renewal(_ cycle: CECycle) -> CENeed {
        CENeed(kind: .enrollment(cycle.renewalYear), text: "Renew your enrollment, Form 8554", due: cycle.renewalCloses)
    }

    private static func ptin(_ year: Int) -> CENeed {
        CENeed(kind: .ptin(year), text: "Renew your PTIN for \(year)", due: "\(year - 1)-12-31")
    }

    private static func hours(_ count: Int, ethics: Int, _ when: String) -> String {
        let hours = count == 1 ? "1 more hour" : "\(count) more hours"
        if ethics == count { return "\(hours) of ethics \(when)" }
        if ethics == 0 { return "\(hours) \(when)" }
        return when.hasPrefix("in ") ? "\(hours) \(when), \(ethics) of them ethics" : "\(hours), \(ethics) of them ethics, \(when)"
    }

    // MARK: Reminders

    /// Closer together towards the end, at most one a day. They are planned again whenever something is entered.
    public func reminders(today: String, from first: String) -> [DeadlineReminder] {
        let year = Self.year(of: today)
        let now = cycle(containing: year, today: today)
        var days: [String: [String]] = [:]
        func add(_ text: String, on dates: [String]) {
            for day in dates where day >= first { days[day, default: []].append(text) }
        }
        let status = status(today: today)
        if let hours = status.needs.first(where: { $0.kind == .yearHours(year) }) {
            add(hours.text, on: ["10-01", "11-01", "12-01", "12-15", "12-26", "12-30"].map { "\(year)-\($0)" })
        }
        if !ptinYears.contains(year + 1) {
            add(Self.ptin(year + 1).text, on: ["11-01", "12-01", "12-15", "12-26", "12-30"].map { "\(year)-\($0)" })
        }
        for cycle in [cycle(containing: year - 1, today: today), now]
        where renews(in: cycle.renewalYear) && !renewalsFiled.contains(cycle.renewalYear) {
            let next = cycle.renewalYear
            guard next - year <= 1 else { continue }
            add(
                renewal(cycle).text,
                on: ["\(next - 1)-11-01", "\(next - 1)-12-15", "\(next)-01-10", "\(next)-01-24", "\(next)-01-30"])
        }
        return days.sorted { $0.key < $1.key }.map { day, texts in
            var seen: Set<String> = []
            return DeadlineReminder(day: day, text: texts.filter { seen.insert($0).inserted }.joined(separator: ". "))
        }
    }
}
