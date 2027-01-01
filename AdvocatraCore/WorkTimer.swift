// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

/// The timer on a matter. Only the moment it began is kept, so it goes on when the app is closed or the device starts again.
public struct WorkTimer: Codable, Sendable, Equatable {
    public var matterId: String
    /// Seconds since 1970.
    public var startedAt: Int

    public init(matterId: String, start: Date) {
        self.matterId = matterId
        startedAt = Int(start.timeIntervalSince1970)
    }

    public var start: Date { Date(timeIntervalSince1970: TimeInterval(startedAt)) }

    /// In hundredths, and not rounded up to a quarter: how he bills is for him to say. Nil when the clock was set back.
    public func hours(at now: Date) -> Double? {
        let seconds = Int(now.timeIntervalSince1970) - startedAt
        guard seconds >= 0 else { return nil }
        return Double(max(seconds / 36, 1)) / 100
    }
}

extension PracticeRecords {
    /// One at a time, and none for a study client. False when it did not start.
    @discardableResult
    public mutating func startTimer(matterId: String, at now: Date) -> Bool {
        guard billing.timer == nil, let matter = matter(matterId), !isStudy(matter.taxpayerId) else { return false }
        billing.timer = WorkTimer(matterId: matterId, start: now)
        return true
    }

    public mutating func stopTimer() { billing.timer = nil }

    /// The fee agreements on which time for a matter can go: its own first, then those for the client as a whole.
    public func agreements(matterId: String) -> [Engagement] {
        guard let client = matter(matterId)?.taxpayerId else { return [] }
        let all = engagements(taxpayerId: client)
        return all.filter { $0.matterId == matterId } + all.filter { $0.matterId == nil }
    }

    /// On the matter's own agreements.
    public func hours(matterId: String) -> Double {
        let own = Set(billing.engagements.filter { $0.matterId == matterId }.map(\.id))
        return billing.timeEntries.filter { own.contains($0.engagementId) }.reduce(0) { $0 + $1.durationHours }
    }
}
