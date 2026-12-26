// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct CaseDayTests {
    private var chicago: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Chicago")!
        return calendar
    }

    private func task(due: String?, status: CaseTaskStatus = .open) throws -> CaseTask {
        try CaseTask(id: "k", matterId: "m", title: "Reply", dueDate: due, status: status)
    }

    /// 8 pm on January 4 in Chicago is already January 5 in UTC.
    @Test func todayIsTheDayWhereThePhoneIs() {
        let evening = ISO8601DateFormatter().date(from: "2027-01-05T02:00:00Z")!
        #expect(CaseDay.string(from: evening, calendar: chicago) == "2027-01-04")
    }

    @Test func aTaskIsNotOverdueOnTheDayItIsDue() throws {
        let due = try task(due: "2027-01-05")
        #expect(!isTaskOverdue(due, today: "2027-01-04"))
        #expect(!isTaskOverdue(due, today: "2027-01-05"))
        #expect(isTaskOverdue(due, today: "2027-01-06"))
    }

    @Test func doneOrUndatedTasksAreNeverOverdue() throws {
        #expect(!isTaskOverdue(try task(due: "2020-01-01", status: .done), today: "2027-01-05"))
        #expect(!isTaskOverdue(try task(due: nil), today: "2027-01-05"))
    }

    @Test func daysBetweenCrossesMonthsAndLeapDays() {
        #expect(CaseDay.days(from: "2027-12-30", to: "2028-01-02") == 3)
        #expect(CaseDay.days(from: "2028-02-28", to: "2028-03-01") == 2)
        #expect(CaseDay.days(from: "2027-01-05", to: "2027-01-01") == -4)
        #expect(CaseDay.days(from: "soon", to: "2027-01-01") == nil)
    }

    @Test func dayAndDateRoundTrip() throws {
        let date = try #require(CaseDay.date(from: "2027-03-14", calendar: chicago))
        #expect(CaseDay.string(from: date, calendar: chicago) == "2027-03-14")
        #expect(CaseDay.date(from: "2027-13-40", calendar: chicago) == nil)
    }

    @Test func formsShowTheDayAsMonthDayYear() {
        #expect(CaseDay.american("2027-01-05") == "01/05/2027")
    }
}
