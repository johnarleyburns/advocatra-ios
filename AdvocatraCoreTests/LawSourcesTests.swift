// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import AdvocatraCore

@Suite struct LawSourcesTests {
    private func found(_ text: String) -> [String] { LawSources.find(in: text).map { "\(text[$0.range]) -> \($0.source.url)" } }

    /// Every address was opened on 2026-12-28.
    @Test(arguments: [
        ("Form 2848", "https://www.irs.gov/pub/irs-pdf/f2848.pdf"),
        ("Form 433-A (OIC)", "https://www.irs.gov/pub/irs-pdf/f433aoi.pdf"),
        ("Form W-2", "https://www.irs.gov/pub/irs-pdf/fw2.pdf"),
        ("Form 1120-S", "https://www.irs.gov/pub/irs-pdf/f1120s.pdf"),
        ("Schedule C", "https://www.irs.gov/pub/irs-pdf/f1040sc.pdf"),
        ("Schedule K-1 (Form 1065)", "https://www.irs.gov/pub/irs-pdf/f1065sk1.pdf"),
        ("Publication 5708", "https://www.irs.gov/pub/irs-pdf/p5708.pdf"),
        ("Pub. 17", "https://www.irs.gov/pub/irs-pdf/p17.pdf"),
        ("IRC § 162(a)", "https://uscode.house.gov/us/usc/t26/s162"),
        ("26 U.S.C. 6107(b)", "https://uscode.house.gov/us/usc/t26/s6107"),
        ("section 199A", "https://uscode.house.gov/us/usc/t26/s199A"),
        ("15 U.S.C. 6803(d)", "https://uscode.house.gov/us/usc/t15/s6803"),
        ("26 CFR 1.6695-2(b)", "https://www.ecfr.gov/current/title-26/section-1.6695-2#p-1.6695-2(b)"),
        ("Treas. Reg. § 1.162-5", "https://www.ecfr.gov/current/title-26/section-1.162-5"),
        ("31 CFR 10.29(b)(3)", "https://www.ecfr.gov/current/title-31/section-10.29#p-10.29(b)(3)"),
        ("section 10.21", "https://www.ecfr.gov/current/title-31/section-10.21"),
        ("Circular 230", "https://www.irs.gov/pub/irs-pdf/pcir230.pdf"),
        ("16 CFR 314.4(c)(6)", "https://www.ecfr.gov/current/title-16/section-314.4#p-314.4(c)(6)"),
        ("Rev. Proc. 2024-40", "https://www.irs.gov/pub/irs-drop/rp-24-40.pdf"),
        ("Notice 2024-7", "https://www.irs.gov/pub/irs-drop/n-24-07.pdf"),
        ("Rev. Rul. 2023-14", "https://www.irs.gov/pub/irs-drop/rr-23-14.pdf"),
        ("IRM 4.10.3.2", "https://www.irs.gov/irm/part4/irm_04-010-003"),
        ("IRM 5.8.5", "https://www.irs.gov/irm/part5/irm_05-008-005r"),
        ("CP2000", "https://www.irs.gov/individuals/understanding-your-cp2000-series-notice"),
        ("CP14", "https://www.irs.gov/individuals/understanding-your-cp14-notice"),
        ("Letter 3172", "https://www.taxpayeradvocate.irs.gov/notices/letter-3172/"),
        ("Welch v. Helvering", "https://www.govinfo.gov/link/usreports/290/111"),
        ("290 U.S. 111", "https://www.govinfo.gov/link/usreports/290/111"),
        ("Cohan v. Commissioner", "https://www.courtlistener.com/c/F.2d/39/540/"),
        ("116 T.C. 438", "https://www.courtlistener.com/c/T.C./116/438/"),
        ("Docket No. 8039-16", "https://dawson.ustaxcourt.gov/case-detail/8039-16"),
        ("docket 10647-21L", "https://dawson.ustaxcourt.gov/case-detail/10647-21"),
        ("T.C. Memo. 2024-12", "https://dawson.ustaxcourt.gov/search/opinion#T.C.%20Memo.%202024-12"),
    ]) func aCitationOpensItsOfficialPage(citation: String, url: String) {
        #expect(found("See \(citation), and more.") == ["\(citation) -> \(url)"])
    }

    @Test func severalInOneSentence() {
        #expect(found("Forms 2848 and 8821 go with Form 433-F.").count == 3)
        #expect(
            found("Welch vs Helvering, 290 U.S. 111, 115 (1933), on § 162.").map { String($0.prefix { $0 != "-" }) } == [
                "Welch vs Helvering ", "290 U.S. 111 ", "§ 162 ",
            ])
    }

    /// A wrong link is worse than none.
    @Test(arguments: [
        "Texas Form 01-137", "Form 99999", "Line 162 of the form", "He paid 290 US dollars", "section 8", "Call 512-555-0142", "In 2024-25",
        "Invoice 1040", "Rev. Rul. 59-60", "Letter 1153", "IRM 99.1.1", "a letter from 2023", "Schedule a call",
    ]) func whatIsNotKnownIsLeftAlone(text: String) {
        #expect(found(text).isEmpty)
    }

    @Test func everySourceNamesWhereItIs() {
        for case let source in LawSources.lookUp("welch") + LawSources.lookUp("162") + LawSources.lookUp("10.34") {
            #expect(!source.publisher.isEmpty && source.url.hasPrefix("https://"))
        }
    }

    @Test(arguments: [
        ("2848", "Form 2848"), ("162", "IRC § 162"), ("1.162-5", "26 CFR 1.162-5"), ("10.34(d)", "31 CFR 10.34(d)"),
        ("welch vs helvering", "Welch v. Helvering, 290 U.S. 111"), ("welch", "Welch v. Helvering, 290 U.S. 111"),
        ("290 us 111", "Welch v. Helvering, 290 U.S. 111"), ("8039-16", "Docket 8039-16"), ("pub 463", "Publication 463"),
        ("irc 6672", "IRC § 6672"), ("power of attorney declaration", "Form 2848"), ("cp2000", "CP2000"), ("schedule se", "Form 1040 (Schedule SE)"),
        ("w-2", "Form W-2"), ("letter 1058", "Letter 1058"), ("16 CFR 314.3(a)", "16 CFR 314.3(a)"),
    ]) func typingItFindsIt(query: String, label: String) {
        #expect(LawSources.lookUp(query).contains { $0.label == label }, "\(LawSources.lookUp(query).prefix(5).map(\.label))")
    }

    @Test func aSearchThatFindsNothingOffersTheOpinions() {
        #expect(LawSources.lookUp("").isEmpty)
        let last = LawSources.lookUp("Zzyzx v. Commissioner").last
        #expect(last?.url == "https://dawson.ustaxcourt.gov/search/opinion#Zzyzx%20v.%20Commissioner")
    }

    /// What the app itself says has to lead somewhere.
    @Test func whatTheAppCitesCanBeOpened() {
        var records = PracticeRecords.empty
        records.practice.name = "Zed"
        for kind in PolicyKind.allCases { #expect(LawSources.source(for: kind.basis) != nil, "\(kind.basis)") }
        for kind in ConcernKind.allCases { #expect(LawSources.source(for: kind.section) != nil) }
        for question in Circular230.yearlyQuestions { #expect(LawSources.source(for: question.section) != nil) }
        let letters = Set(MatterCategory.allCases.flatMap { Roadmap.stops(for: $0) }.flatMap(\.letters))
        let open = letters.filter { !LawSources.find(in: $0).isEmpty }
        // The IRS has no page of its own for the others.
        #expect(open.count > 75, "\(open.count) of \(letters.count)")
        for form in FormCatalog.all where form.state == nil && form.source.contains("irs-pdf") {
            #expect(LawSources.source(for: form.name)?.url == form.source, "\(form.name)")
        }
    }

    @Test func theTablesAreWhole() {
        #expect(LawSources.products.count > 2_300)
        for item in LawSources.cases { #expect(LawSources.find(in: item.name).count == 1, "\(item.name)") }
    }
}
