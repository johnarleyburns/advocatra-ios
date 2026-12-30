// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct MakerTests {
    /// 31 CFR 10.30(a)(1): an enrolled agent may not say "certified", or sound like an employee of the IRS.
    @Test func theCredentialIsDescribedInTheWordsOfCircular230() {
        #expect(Maker.credential == "Enrolled to practice before the Internal Revenue Service")
        let everything = [Maker.name, Maker.credential, Maker.services, Maker.invitation, Maker.caution].joined(separator: " ").lowercased()
        for word in ["certified", "irs agent", "licensed by the irs", "guarantee", "best", "years of experience"] {
            #expect(!everything.contains(word), "\(word)")
        }
    }

    /// He practices under his own name (owner, 2026-12-29).
    @Test func thereIsNoFirmNameBesideHis() {
        #expect(Maker.place == "Texas")
        #expect(![Maker.name, Maker.credential, Maker.services, Maker.invitation, Maker.caution].joined().contains("Consulting"))
    }

    @Test func aFirstEmailIsNoPlaceForPrivateNumbers() throws {
        #expect(Maker.caution.contains("Social Security numbers"))
        let link = try #require(URL(string: Maker.emailLink))
        #expect(link.scheme == "mailto")
        #expect(Maker.emailLink == "mailto:info@parso.guru?subject=IRS%20matter")
    }

    @Test func aTipUnlocksNothingAndSaysSo() {
        #expect(Tip.allCases.map(\.rawValue) == [
            "guru.parso.advocatra.tip.small", "guru.parso.advocatra.tip.medium", "guru.parso.advocatra.tip.large",
        ])
        #expect(Tip.explanation.contains("free"))
        #expect(Tip.explanation.contains("unlocks nothing"))
    }
}
