// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct DeadlineRemindersTests {
    private func records(due: [String?], status: CaseTaskStatus = .open) throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t1", type: .individual, name: "Zed Example"))
        records.save(
            try Matter(
                id: "m1", taxpayerId: "t1", category: .examination, matterType: "Office audit", status: .open,
                taxYears: [2023], openedDate: "2027-01-05"))
        for (index, day) in due.enumerated() {
            records.save(
                try CaseTask(id: "k\(index)", matterId: "m1", title: "Call Zed Example", dueDate: day, status: status))
        }
        return records
    }

    @Test func aDeadlineIsRemindedAWeekBeforeTheDayBeforeAndOnItsDay() throws {
        let plan = DeadlineReminders.plan(for: try records(due: ["2027-03-10"]), from: "2027-01-05")
        #expect(
            plan == [
                DeadlineReminder(day: "2027-03-03", text: "1 due in 7 days"),
                DeadlineReminder(day: "2027-03-09", text: "1 due tomorrow"),
                DeadlineReminder(day: "2027-03-10", text: "1 due today"),
            ])
    }

    @Test func oneDayGetsOneReminderForEverythingSoonestFirst() throws {
        let plan = DeadlineReminders.plan(
            for: try records(due: ["2027-03-17", "2027-03-10", "2027-03-11", "2027-03-10"]), from: "2027-03-10")
        #expect(plan.first == DeadlineReminder(day: "2027-03-10", text: "2 due today, 1 due tomorrow, 1 due in 7 days"))
        #expect(Set(plan.map(\.day)).count == plan.count)
    }

    @Test func daysThatHavePassedAreLeftOut() throws {
        let plan = DeadlineReminders.plan(for: try records(due: ["2027-03-10", "2027-03-01"]), from: "2027-03-10")
        #expect(plan.map(\.day) == ["2027-03-10"])
    }

    @Test func onlyOpenWorkWithARealDayIsReminded() throws {
        #expect(DeadlineReminders.plan(for: try records(due: [nil, "soon"]), from: "2027-01-05").isEmpty)
        #expect(DeadlineReminders.plan(for: try records(due: ["2027-03-10"], status: .done), from: "2027-01-05").isEmpty)
        var closed = try records(due: ["2027-03-10"])
        closed.close(matterId: "m1", on: "2027-02-01", entryId: "a1", at: "2027-02-01T12:00:00Z")
        #expect(DeadlineReminders.plan(for: closed, from: "2027-01-05").isEmpty)
    }

    @Test func noClientOrTaskIsNamed() throws {
        let plan = DeadlineReminders.plan(for: try records(due: ["2027-03-10"]), from: "2027-01-05")
        #expect(!plan.contains { $0.text.contains("Zed") || $0.text.contains("Call") })
    }

    @Test func theSoonestAreKeptWhenThereAreMoreThanAPhoneHolds() throws {
        let days = (1...28).flatMap { day in ["2027-0\(1 + day % 3)-\(day < 10 ? "0" : "")\(day)", "2027-06-\(day < 10 ? "0" : "")\(day)"] }
        let plan = DeadlineReminders.plan(for: try records(due: days), from: "2027-01-01")
        #expect(plan.count == DeadlineReminders.limit)
        #expect(plan.map(\.day) == plan.map(\.day).sorted())
        #expect((plan.last?.day ?? "") < "2027-06-28")
    }

    @Test func countingDaysCrossesMonthsAndLeapDays() {
        #expect(CaseDay.adding(-7, to: "2028-03-05") == "2028-02-27")
        #expect(CaseDay.adding(1, to: "2027-12-31") == "2028-01-01")
        #expect(CaseDay.adding(1, to: "soon") == nil)
    }

    @Test func aProfileFromBeforeRemindersOpensWithThemOff() throws {
        #expect(PracticeProfile.empty.remindersOn == nil)
        var profile = PracticeProfile.empty
        profile.remindersOn = true
        #expect(try JSONDecoder().decode(PracticeProfile.self, from: JSONEncoder().encode(profile)) == profile)
    }
}
