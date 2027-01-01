// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing
@testable import AdvocatraCore

/// Time from the matter itself, with a timer (owner, 2026-12-31).
struct WorkTimerTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func practice() throws -> PracticeRecords {
        var records = PracticeRecords.empty
        records.save(try Taxpayer(id: "t", type: .individual, name: "Ada Example"))
        for id in ["m", "n"] {
            records.save(try Matter(id: id, taxpayerId: "t", category: .examination, matterType: "Audit", status: .open, openedDate: "2027-01-05"))
        }
        for (id, matter) in [("whole", nil), ("mine", "m"), ("other", "n")] as [(String, String?)] {
            records.save(try Engagement(id: id, taxpayerId: "t", matterId: matter, description: id, pricingType: .hourly, hourlyRateCentsPerHour: 20_000, status: .active, createdAt: "2027-01-05"))
        }
        return records
    }

    @Test func itCountsWholeHundredthsOfAnHour() {
        let timer = WorkTimer(matterId: "m", start: start)
        #expect(timer.hours(at: start.addingTimeInterval(90 * 60)) == 1.5)
        #expect(timer.hours(at: start.addingTimeInterval(20 * 60)) == 0.33)
        #expect(timer.hours(at: start.addingTimeInterval(59)) == 0.01)
        #expect(timer.hours(at: start.addingTimeInterval(5)) == 0.01)
        // The clock was set back: no guess.
        #expect(timer.hours(at: start.addingTimeInterval(-60)) == nil)
    }

    @Test func onlyOneRunsAndItIsStillThereAfterTheAppWasClosed() throws {
        var records = try practice()
        var started = records.startTimer(matterId: "m", at: start)
        #expect(started)
        started = records.startTimer(matterId: "n", at: start.addingTimeInterval(60))
        #expect(!started)
        let again = try JSONDecoder().decode(PracticeRecords.self, from: JSONEncoder().encode(records))
        #expect(again == records)
        #expect(again.billing.timer == WorkTimer(matterId: "m", start: start))
    }

    @Test func itGoesOnlyWhenTheTimeIsSaved() throws {
        var records = try practice()
        records.startTimer(matterId: "m", at: start)
        let entry = try TimeEntry(id: "e", engagementId: "mine", date: "2027-01-15", durationHours: 0.5, description: "Call", rateAtEntryCentsPerHour: 20_000)
        records.save(entry)
        #expect(records.billing.timer != nil, "time written by hand leaves it running")
        records.stopTimer()
        #expect(records.billing.timer == nil)
        #expect(records.hours(matterId: "m") == 0.5)
        #expect(records.hours(matterId: "n") == 0)
    }

    @Test func aDeletedMatterTakesItsTimerAlong() throws {
        var records = try practice()
        records.startTimer(matterId: "m", at: start)
        records.deleteMatter("n")
        #expect(records.billing.timer != nil)
        records.deleteMatter("m")
        #expect(records.billing.timer == nil)
    }

    @Test func theAgreementOfTheMatterComesFirstAndThatOfAnotherNever() throws {
        #expect(try practice().agreements(matterId: "m").map(\.id) == ["mine", "whole"])
    }

    @Test func aStudyClientHasNoTimer() throws {
        var records = PracticeRecords.empty
        var study = try Taxpayer(id: "s", type: .individual, name: "Study")
        study.study = true
        records.save(study)
        records.save(try Matter(id: "x", taxpayerId: "s", category: .examination, matterType: "Audit", status: .open, openedDate: "2027-01-05"))
        let started = records.startTimer(matterId: "x", at: start)
        #expect(!started)
    }
}
