// SPDX-License-Identifier: AGPL-3.0-only

/// Return preparation, or one of the kinds of IRS representation.
public enum MatterCategory: String, Codable, Sendable, CaseIterable {
    case returnPreparation = "return-preparation"
    case examination
    case collection
    case cdp
    case appeals
    case penalties
    case innocentSpouse = "innocent-spouse"
    case employmentTax = "employment-tax"
    case informationReporting = "information-reporting"
    case taxCourt = "tax-court"
    case other
}

extension MatterCategory {
    public var title: String {
        switch self {
        case .returnPreparation: "Return preparation"
        case .examination: "Examination"
        case .collection: "Collection"
        case .cdp: "Collection due process"
        case .appeals: "Appeals"
        case .penalties: "Penalties"
        case .innocentSpouse: "Innocent spouse"
        case .employmentTax: "Employment tax"
        case .informationReporting: "Information reporting"
        case .taxCourt: "Tax Court"
        case .other: "Other"
        }
    }
}

public enum MatterStatus: String, Codable, Sendable {
    case open
    case pending
    case closed
}

public struct TaxCourtDetails: Codable, Sendable, Equatable {
    public var court: String
    public var docketNumber: String?
    public var petitionDate: String?
    public var noticeOfDeficiencyDate: String?
    public var petitionDeadline: String?
    public var answerDate: String?
    public var assignedIrsCounsel: String?
    public var discoveryStatus: String?
    public var motions: [String]
    public var trialSession: String?
    public var settlementStatus: String?
    public var decision: String?
    public var appealInfo: String?

    public init(
        court: String = "United States Tax Court",
        docketNumber: String? = nil,
        petitionDate: String? = nil,
        noticeOfDeficiencyDate: String? = nil,
        petitionDeadline: String? = nil,
        answerDate: String? = nil,
        assignedIrsCounsel: String? = nil,
        discoveryStatus: String? = nil,
        motions: [String] = [],
        trialSession: String? = nil,
        settlementStatus: String? = nil,
        decision: String? = nil,
        appealInfo: String? = nil
    ) {
        self.court = court
        self.docketNumber = docketNumber
        self.petitionDate = petitionDate
        self.noticeOfDeficiencyDate = noticeOfDeficiencyDate
        self.petitionDeadline = petitionDeadline
        self.answerDate = answerDate
        self.assignedIrsCounsel = assignedIrsCounsel
        self.discoveryStatus = discoveryStatus
        self.motions = motions
        self.trialSession = trialSession
        self.settlementStatus = settlementStatus
        self.decision = decision
        self.appealInfo = appealInfo
    }
}

public struct Matter: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var taxpayerId: String
    public var category: MatterCategory
    public var matterType: String
    public var status: MatterStatus
    public var taxYears: [Int]
    public var openedDate: String
    public var closedDate: String?
    public var assignedPractitioner: String?
    public var notes: String?
    public var taxCourtDetails: TaxCourtDetails?
    /// The id of a `RoadmapStop`. Nil means the first stop.
    public var roadmapStop: String?
    /// The ids of the stops behind it, oldest first.
    public var roadmapPassed: [String]?
    /// What the practitioner answered in the form guide, by the id of the rule.
    public var formAnswers: [String: Bool]?
    /// How far each form is, by its id. A form that is not here is needed or begun.
    public var formStates: [String: FormState]?
    /// Both spouses owe or file, so forms name both. Nil is no.
    public var isJoint: Bool?

    /// `taxCourtDetails` is required whenever `category == .taxCourt` — so that
    /// a docketed case never lacks its docket block.
    public init(
        id: String,
        taxpayerId: String,
        category: MatterCategory,
        matterType: String,
        status: MatterStatus,
        taxYears: [Int] = [],
        openedDate: String,
        closedDate: String? = nil,
        assignedPractitioner: String? = nil,
        notes: String? = nil,
        taxCourtDetails: TaxCourtDetails? = nil,
        roadmapStop: String? = nil,
        roadmapPassed: [String]? = nil,
        formAnswers: [String: Bool]? = nil,
        formStates: [String: FormState]? = nil,
        isJoint: Bool? = nil
    ) throws {
        guard !matterType.isEmpty else {
            throw CaseValidationError.invalidField("matterType", "must not be empty")
        }
        if category == .taxCourt && taxCourtDetails == nil {
            throw CaseValidationError.invalidField(
                "taxCourtDetails",
                "required when category is \"tax-court\""
            )
        }
        self.id = id
        self.taxpayerId = taxpayerId
        self.category = category
        self.matterType = matterType
        self.status = status
        self.taxYears = taxYears
        self.openedDate = openedDate
        self.closedDate = closedDate
        self.assignedPractitioner = assignedPractitioner
        self.notes = notes
        self.taxCourtDetails = taxCourtDetails
        self.roadmapStop = roadmapStop
        self.roadmapPassed = roadmapPassed
        self.formAnswers = formAnswers
        self.formStates = formStates
        self.isJoint = isJoint
    }
}

extension Matter {
    /// "Form 1040, 2021-2023"
    public var heading: String {
        taxYears.isEmpty ? matterType : "\(matterType), \(TaxYears.text(taxYears))"
    }
}
