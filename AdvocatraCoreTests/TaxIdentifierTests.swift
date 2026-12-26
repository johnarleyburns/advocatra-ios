// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import AdvocatraCore

@Suite struct TaxIdentifierTests {
    @Test func anIndividualsNumberIsAnSSNUnlessItStartsWithNine() {
        #expect(TaxIdentifier("000-12-3456", for: .individual)?.kind == .ssn)
        #expect(TaxIdentifier("900701234", for: .individual)?.kind == .itin)
    }

    @Test func aBusinessNumberIsAnEIN() {
        #expect(TaxIdentifier("00 1234567", for: .business)?.kind == .ein)
        #expect(TaxIdentifier("001234567", for: .business)?.formatted == "00-1234567")
    }

    @Test func anythingButNineDigitsIsRefused() {
        #expect(TaxIdentifier("12345678", for: .individual) == nil)
        #expect(TaxIdentifier("1234567890", for: .individual) == nil)
        #expect(TaxIdentifier("12345678a", for: .individual) == nil)
        #expect(TaxIdentifier("", for: .business) == nil)
    }

    @Test func theMaskShowsOnlyTheLastFour() {
        #expect(TaxIdentifier("000123456", for: .individual)?.formatted == "000-12-3456")
        #expect(TaxIdentifier("000123456", for: .individual)?.masked == "•••-••-3456")
        #expect(TaxIdentifier("001234567", for: .business)?.masked == "••-•••4567")
    }
}
