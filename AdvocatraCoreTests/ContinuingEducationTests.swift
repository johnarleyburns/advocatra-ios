// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct ContinuingEducationTests {
    private func education(
        _ enrolled: String, _ group: EnrollmentGroup, _ courses: [(String, CESubject, Int)] = [], renewals: [Int] = [],
        ptins: [Int] = []
    ) -> ContinuingEducation {
        ContinuingEducation(
            enrolledOn: enrolled, group: group,
            courses: courses.enumerated().map {
                CECourse(id: "c\($0.offset)", title: "Course", day: $0.element.0, subject: $0.element.1, hours: $0.element.2)
            }, renewalsFiled: renewals, ptinYears: ptins)
    }

    /// Every number of the chart for new enrollees in IRS Publication 5186 (Rev. 2-2026).
    @Test func firstCycleHoursMatchPublication5186() {
        let firstYears: [(EnrollmentGroup, Int)] = [(.sevenToNine, 2024), (.zeroToThree, 2025), (.fourToSix, 2026)]
        for (group, first) in firstYears {
            for (index, year) in (first...first + 2).enumerated() {
                for month in 1...12 {
                    let day = "\(year)-\(month < 10 ? "0" : "")\(month)-15"
                    let cycle = education(day, group).cycle(containing: year, today: day)
                    #expect(cycle.hoursNeeded == 72 - 24 * index - 2 * (month - 1), "\(day)")
                    #expect(cycle.renewalYear == first + 3)
                }
            }
        }
    }

    /// Questions 2 and 3 of the IRS page on EA continuing education.
    @Test func ethicsIsTwoHoursForEveryYearEvenAPartOfOne() {
        let may = education("2025-05-10", .sevenToNine).cycle(containing: 2025, today: "2025-05-10")
        #expect(may.hoursNeeded == 40)
        #expect(may.years.map(\.ethicsNeeded) == [2, 2])
        let november = education("2025-11-20", .fourToSix).cycle(containing: 2025, today: "2025-11-20")
        #expect(november.hoursNeeded == 4)
        #expect(november.years.map(\.ethicsNeeded) == [2])
    }

    @Test func theDatesOfTheRenewalFollowTheLastDigit() {
        // The table of Publication 5186.
        for (group, renewal) in [(EnrollmentGroup.sevenToNine, 2027), (.zeroToThree, 2028), (.fourToSix, 2029)] {
            let cycle = education("2015-06-01", group).cycle(containing: 2026, today: "2026-12-27")
            #expect(cycle.renewalYear == renewal)
            #expect(cycle.renewalOpens == "\(renewal - 1)-11-01")
            #expect(cycle.renewalCloses == "\(renewal)-01-31")
            #expect(cycle.years.map(\.year) == [renewal - 3, renewal - 2, renewal - 1])
            #expect(cycle.hoursNeeded == 72)
            #expect(cycle.years.map(\.hoursNeeded) == [16, 16, 16])
        }
    }

    @Test func extraEthicsDoesNotStandInForTaxHours() {
        let all = education("2015-06-01", .sevenToNine, [
            ("2024-05-01", .taxLaw, 22), ("2024-06-01", .ethics, 10), ("2025-05-01", .update, 22), ("2025-06-01", .ethics, 2),
            ("2026-05-01", .taxLaw, 20), ("2026-06-01", .ethics, 2),
        ]).cycle(containing: 2026, today: "2026-12-27")
        #expect(all.hoursCounted == 70)
        #expect(all.hoursMissing == 2)
        #expect(!all.isComplete)
    }

    @Test func taxHoursDoNotStandInForEthics() {
        let cycle = education("2015-06-01", .sevenToNine, [("2026-05-01", .taxLaw, 72)]).cycle(containing: 2026, today: "2026-12-27")
        #expect(cycle.years[2].hoursMissing == 2)
        #expect(cycle.years[2].ethicsMissing == 2)
        #expect(cycle.hoursMissing == 6)
    }

    @Test func coursesBeforeTheMonthOfEnrollmentAndAfterTodayDoNotCount() {
        let cycle = education("2026-05-20", .fourToSix, [
            ("2026-04-30", .taxLaw, 8), ("2026-05-02", .taxLaw, 3), ("2026-07-01", .taxLaw, 5),
        ]).cycle(containing: 2026, today: "2026-06-01")
        #expect(cycle.hoursCounted == 3)
    }

    @Test func aFullYearWithEnoughHoursIsCurrentAndSaysWhatTheCycleStillNeeds() {
        let status = education("2015-06-01", .zeroToThree, [
            ("2025-05-01", .taxLaw, 14), ("2025-06-01", .ethics, 2), ("2026-05-01", .taxLaw, 14), ("2026-06-01", .ethics, 2),
        ], ptins: [2027]).status(today: "2026-12-27")
        #expect(status.standing == .current)
        #expect(status.needs.map(\.kind) == [.yearHours(2027), .cycleHours(2028)])
        #expect(status.needs[1].text == "40 more hours in the whole cycle, 2 of them ethics")
        #expect(status.needs[0].due == "2027-12-31")
    }

    @Test func theLastYearAsksForEverythingTheCycleStillNeeds() {
        let status = education("2015-06-01", .sevenToNine, [
            ("2024-05-01", .taxLaw, 14), ("2024-06-01", .ethics, 2), ("2025-05-01", .taxLaw, 14), ("2025-06-01", .ethics, 2),
        ]).status(today: "2026-12-27")
        #expect(status.standing == .due)
        #expect(
            status.needs.map(\.text) == [
                "40 more hours in 2026, 2 of them ethics", "Renew your PTIN for 2027", "Renew your enrollment, Form 8554",
            ])
        #expect(status.needs.map(\.due) == ["2026-12-31", "2026-12-31", "2027-01-31"])
        #expect(status.headline == "40 more hours in 2026, 2 of them ethics")
    }

    @Test func aYearThatEndedShortStaysOnThePageUntilItsRenewalIsFiled() {
        let short = education("2015-06-01", .sevenToNine, [("2024-05-01", .taxLaw, 72)])
        let status = short.status(today: "2027-01-10")
        #expect(status.standing == .behind)
        #expect(status.needs.contains { $0.kind == .shortYear(2025) && $0.text == "2025 ended 16 hours short, 2 of them ethics" })
        #expect(status.needs.contains { $0.kind == .enrollment(2027) })
        // The front page says what is wrong, then what can be done about something next.
        #expect(status.headline == "2024 ended 2 hours of ethics short")
        #expect(status.next?.kind == .enrollment(2027))
        var filed = short
        filed.renewalsFiled = [2027]
        filed.ptinYears = [2027]
        #expect(!filed.status(today: "2027-01-10").needs.contains { $0.kind == .shortYear(2025) || $0.kind == .enrollment(2027) })
    }

    @Test func aCycleCanEndShortThoughEveryYearHadItsSixteen() {
        let status = education("2015-06-01", .sevenToNine, (2024...2026).flatMap {
            [("\($0)-05-01", CESubject.taxLaw, 14), ("\($0)-06-01", .ethics, 2)]
        }).status(today: "2027-01-10")
        #expect(status.standing == .behind)
        #expect(status.needs[0].kind == .shortCycle(2027))
        #expect(status.needs[0].text == "The cycle that ended in 2026 is 24 hours short")
    }

    @Test func aRenewalNotFiledInTimeIsOverdue() {
        let status = education("2015-06-01", .sevenToNine).status(today: "2027-02-03")
        #expect(status.needs.first { $0.kind == .enrollment(2027) }?.isOverdue(on: "2027-02-03") == true)
        #expect(status.standing == .behind)
    }

    /// 31 CFR 10.6(d)(2)(v).
    @Test func enrollingInsideTheRenewalPeriodWaitsForTheNextOne() {
        for day in ["2026-11-02", "2026-12-20", "2027-01-15", "2027-04-01"] {
            let needs = education(day, .sevenToNine).status(today: max(day, "2026-12-27")).needs
            #expect(!needs.contains { $0.kind == .enrollment(2027) }, "\(day)")
        }
        let before = education("2026-11-01", .sevenToNine).status(today: "2026-12-27").needs
        #expect(before.contains { $0.kind == .enrollment(2027) })
    }

    @Test func theFirstYearAsksForNoMoreThanItsMonths() {
        let year = education("2026-12-20", .fourToSix).cycle(containing: 2026, today: "2026-12-27").years[0]
        #expect(year.hoursNeeded == 2)
        #expect(year.ethicsNeeded == 2)
        let status = education("2026-12-20", .fourToSix, ptins: [2027]).status(today: "2026-12-27")
        #expect(status.needs[0].text == "2 more hours of ethics in 2026")
    }

    @Test func remindersComeUntilItIsDone() {
        let open = education("2015-06-01", .fourToSix)
        let plan = open.reminders(today: "2026-10-20", from: "2026-10-21")
        #expect(plan.map(\.day) == ["2026-11-01", "2026-12-01", "2026-12-15", "2026-12-26", "2026-12-30"])
        #expect(plan[0].text == "16 more hours in 2026, 2 of them ethics. Renew your PTIN for 2027")
        let done = education("2015-06-01", .fourToSix, [("2026-01-05", .taxLaw, 14), ("2026-01-06", .ethics, 2)], ptins: [2027])
        #expect(done.reminders(today: "2026-10-20", from: "2026-10-21").isEmpty)
    }

    @Test func remindersOfTheRenewalComeWhileItIsOpen() {
        let last = education("2015-06-01", .sevenToNine, [
            ("2024-01-05", .taxLaw, 22), ("2024-01-06", .ethics, 2), ("2025-01-05", .taxLaw, 22), ("2025-01-06", .ethics, 2),
            ("2026-01-05", .taxLaw, 22), ("2026-01-06", .ethics, 2),
        ], ptins: [2027])
        let plan = last.reminders(today: "2026-10-20", from: "2026-10-21")
        #expect(plan.map(\.day) == ["2026-11-01", "2026-12-15", "2027-01-10", "2027-01-24", "2027-01-30"])
        #expect(plan[0].text == "Renew your enrollment, Form 8554")
        #expect(plan.count + DeadlineReminders.limit + 1 <= 64)
    }

    @Test func itIsKeptWithTheRecordsAndOlderRecordsOpen() throws {
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: Data("{}".utf8)).education == nil)
        var records = PracticeRecords.empty
        records.education = education("2026-05-20", .fourToSix, [("2026-07-01", .update, 5)], renewals: [2029], ptins: [2027])
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records)) == records)
    }

    /// The owner, 2026-12-28: with this year done, only the end of the cycle showed, as if everything could wait for it.
    @Test func everyComingYearOfTheCycleHasItsOwnMinimum() {
        let status = education("2026-11-10", .fourToSix, [("2026-11-20", .taxLaw, 2), ("2026-12-05", .ethics, 2)], ptins: [2027])
            .status(today: "2026-12-28")
        #expect(
            status.needs.map { "\($0.text) | \($0.due)" } == [
                "At least 16 hours in 2027, 2 of them ethics | 2027-12-31",
                "At least 16 hours in 2028, 2 of them ethics | 2028-12-31",
                "48 more hours in the whole cycle, 4 of them ethics | 2028-12-31",
            ])
        #expect(status.standing == .current && status.next?.kind == .yearHours(2027))
    }

    /// Hours beyond the minimum of a year count for the cycle, and not for the next year.
    @Test func moreThanEnoughInOneYearDoesNotReplaceTheNext() {
        let status = education("2015-06-01", .fourToSix, [("2026-02-01", .taxLaw, 60), ("2026-02-02", .ethics, 2)], renewals: [2026], ptins: [2027])
            .status(today: "2026-12-28")
        #expect(status.needs.filter { $0.text.hasPrefix("At least 16 hours") }.map(\.kind) == [.yearHours(2027), .yearHours(2028)])
    }

    @Test func aCertificateIsOneOfTheFilesOfThePractice() throws {
        var before = PracticeRecords.empty
        before.save(try Taxpayer(id: "t", type: .individual, name: "Zed Example"))
        before.save(
            CaseDocument(
                id: "d", taxpayerId: "t", type: .notice, description: "Letter", fileRef: "letter",
                uploadedAt: "2027-01-05T00:00:00Z"))
        before.education = education("2015-06-01", .fourToSix, [("2026-01-05", .taxLaw, 6), ("2026-01-05", .ethics, 2)])
        // One certificate for a course that went in as two.
        before.education?.courses[0].certificate = "paper"
        before.education?.courses[1].certificate = "paper"
        #expect(before.fileRefs == ["letter", "paper"])
        #expect(try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(before)) == before)

        var after = before
        after.education?.deleteCourse("c0")
        #expect(after.documentRefsMissing(since: before).isEmpty)
        after.education?.deleteCourse("c1")
        #expect(after.documentRefsMissing(since: before) == ["paper"])
        #expect(after.fileRefs == ["letter"])
    }

    @Test func aCourseFromBeforeCertificatesOpens() throws {
        let old = Data(#"{"id":"c","title":"Basis","day":"2026-01-05","subject":"tax-law","hours":2}"#.utf8)
        #expect(try JSONDecoder().decode(CECourse.self, from: old).certificate == nil)
    }

    @Test func coursesAreSavedAndDeletedNewestFirst() {
        var education = education("2015-06-01", .fourToSix, [("2026-01-05", .taxLaw, 1), ("2026-03-05", .ethics, 2)])
        #expect(education.newestCourses.map(\.id) == ["c1", "c0"])
        education.save(CECourse(id: "c0", title: "Changed", day: "2026-04-05", subject: .taxLaw, hours: 4))
        #expect(education.newestCourses.map(\.title) == ["Changed", "Course"])
        education.deleteCourse("c0")
        #expect(education.courses.count == 1)
    }
}
