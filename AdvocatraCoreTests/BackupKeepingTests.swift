// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct BackupKeepingTests {
    /// One backup every day for more than eight years.
    private func everyDay(from first: String, to last: String) -> [String] {
        var days = [first]
        while days.last! < last { days.append(CaseDay.adding(1, to: days.last!)!) }
        return days
    }

    @Test func recentDaysAndTheLastOfEachMonthStayForSevenYears() {
        let days = everyDay(from: "2027-01-05", to: "2035-03-10")
        let kept = Set(days).subtracting(BackupKeeping.expired(days, today: "2035-03-10"))
        #expect(kept.contains("2035-02-25") && !kept.contains("2035-02-24"), "the last 14")
        #expect(kept.contains("2035-02-28") && kept.contains("2028-03-31") && kept.contains("2030-06-30"))
        #expect(!kept.contains("2028-02-29"), "more than 7 years old")
        #expect(kept.count == 14 + 83)
    }

    @Test func nothingGoesBeforeItsTime() {
        #expect(BackupKeeping.expired(["2027-01-05", "2027-01-06"], today: "2027-01-06").isEmpty)
        #expect(BackupKeeping.expired([], today: "2027-01-06").isEmpty)
    }

    @Test func afterALongBreakTheNewestStay() {
        #expect(BackupKeeping.expired(["2027-01-05", "2027-01-06"], today: "2040-01-01").isEmpty)
    }

    @Test func eachDayHasOneFile() {
        #expect(BackupKeeping.fileName(on: "2027-01-05", isLocked: false) == "Advocatra 2027-01-05.zip")
        #expect(BackupKeeping.fileName(on: "2027-01-05", isLocked: true) == "Advocatra 2027-01-05.zip.age")
        var plan = BackupPlan(mark: Data(), folder: "Backups", key: "k")
        plan.made(on: "2027-01-05", contents: "a")
        plan.made(on: "2027-01-05", contents: "b")
        #expect(plan.days == ["2027-01-05"] && plan.contents == "b")
    }

    /// Files of the other kind have another name, so they are not this plan's to remove any more.
    @Test func theLockCanBeTurnedOffAndOn() {
        var plan = BackupPlan(mark: Data([1]), folder: "Backups", key: "k")
        plan.made(on: "2027-01-05", contents: "x")
        #expect(plan.isLocked && plan.locked(with: "other").days == ["2027-01-05"])
        let open = plan.locked(with: nil)
        #expect(!open.isLocked && open.key == nil && open.folder == "Backups" && open.days.isEmpty && open.contents == nil)
        #expect(open.locked(with: "k").isLocked)
    }

    @Test func aReminderComesAWeekAfterTheLastBackup() {
        #expect(BackupReminder.day(lastBackup: "2027-01-05", clientCount: 1, from: "2027-01-06") == "2027-01-12")
        #expect(BackupReminder.day(lastBackup: "2027-01-05", clientCount: 1, from: "2027-02-01") == "2027-02-01")
        #expect(BackupReminder.day(lastBackup: nil, clientCount: 1, from: "2027-01-06") == "2027-01-06")
        #expect(BackupReminder.day(lastBackup: nil, clientCount: 0, from: "2027-01-06") == nil)
    }

    @Test func nothingChangedIsNotOverdue() {
        #expect(BackupReminder.text(lastBackup: "2027-01-05", today: "2027-02-05", clientCount: 1, isCurrent: true) == nil)
        #expect(BackupReminder.text(lastBackup: "2027-01-05", today: "2027-02-05", clientCount: 1) == "Last backup 31 days ago")
    }
}
