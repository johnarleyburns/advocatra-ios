// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import AdvocatraCore

@Suite struct TaxYearsTests {
    @Test func readsListsAndRanges() {
        #expect(TaxYears.parse("2021, 2023") == [2021, 2023])
        #expect(TaxYears.parse("2021-2023 2025") == [2021, 2022, 2023, 2025])
        #expect(TaxYears.parse("2023,2021, 2023") == [2021, 2023])
        #expect(TaxYears.parse("2021 – 2022") == [2021, 2022])
        #expect(TaxYears.parse("  ") == [])
    }

    @Test func refusesWhatIsNotAYear() {
        #expect(TaxYears.parse("all years") == nil)
        #expect(TaxYears.parse("21") == nil)
        #expect(TaxYears.parse("2025-2021") == nil)
        #expect(TaxYears.parse("2021-") == nil)
    }

    @Test func writesRunsAsRanges() {
        #expect(TaxYears.text([2021, 2022, 2023, 2025]) == "2021-2023, 2025")
        #expect(TaxYears.text([2021, 2022]) == "2021, 2022")
        #expect(TaxYears.text([]) == "")
    }
}
