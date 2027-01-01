// SPDX-License-Identifier: AGPL-3.0-only
//
// Everything the practice keeps, apart from the documents themselves. A list that an
// older build did not write decodes as empty, so older records always open.

public struct PracticeBilling: Codable, Sendable, Equatable {
    public var services: [Service]
    /// The last day on which the fees were published. Nil when they never were.
    public var feesLastPublished: String?
    public var engagements: [Engagement]
    public var timeEntries: [TimeEntry]
    public var retainers: [Retainer]
    public var invoices: [Invoice]
    public var payments: [Payment]
    /// The one that is running.
    public var timer: WorkTimer?

    public static let empty = PracticeBilling()

    public init(
        services: [Service] = [],
        feesLastPublished: String? = nil,
        engagements: [Engagement] = [],
        timeEntries: [TimeEntry] = [],
        retainers: [Retainer] = [],
        invoices: [Invoice] = [],
        payments: [Payment] = [],
        timer: WorkTimer? = nil
    ) {
        self.services = services
        self.feesLastPublished = feesLastPublished
        self.engagements = engagements
        self.timeEntries = timeEntries
        self.retainers = retainers
        self.invoices = invoices
        self.payments = payments
        self.timer = timer
    }

    private enum CodingKeys: String, CodingKey {
        case services, feesLastPublished, engagements, timeEntries, retainers, invoices, payments, timer
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        services = try container.decodeIfPresent([Service].self, forKey: .services) ?? []
        feesLastPublished = try container.decodeIfPresent(String.self, forKey: .feesLastPublished)
        engagements = try container.decodeIfPresent([Engagement].self, forKey: .engagements) ?? []
        timeEntries = try container.decodeIfPresent([TimeEntry].self, forKey: .timeEntries) ?? []
        retainers = try container.decodeIfPresent([Retainer].self, forKey: .retainers) ?? []
        invoices = try container.decodeIfPresent([Invoice].self, forKey: .invoices) ?? []
        payments = try container.decodeIfPresent([Payment].self, forKey: .payments) ?? []
        timer = try container.decodeIfPresent(WorkTimer.self, forKey: .timer)
    }
}

public struct PracticeRecords: Codable, Sendable, Equatable {
    public var taxpayers: [Taxpayer]
    public var matters: [Matter]
    public var documents: [CaseDocument]
    public var correspondence: [Correspondence]
    public var tasks: [CaseTask]
    public var activity: [ActivityLogEntry]
    public var billing: PracticeBilling
    public var practice: PracticeProfile
    public var forms: [FormDraft]
    /// Nil until the practitioner changes the list. Read it through `clientSources`.
    public var sources: [ClientSource]?
    /// Nil until the practitioner enters when they were enrolled.
    public var education: ContinuingEducation?
    public var concerns: [Concern]?
    public var duties: [DutyMark]?
    public var policies: PolicyBook?

    public static let empty = PracticeRecords()

    public init(
        taxpayers: [Taxpayer] = [],
        matters: [Matter] = [],
        documents: [CaseDocument] = [],
        correspondence: [Correspondence] = [],
        tasks: [CaseTask] = [],
        activity: [ActivityLogEntry] = [],
        billing: PracticeBilling = .empty,
        practice: PracticeProfile = .empty,
        forms: [FormDraft] = [],
        sources: [ClientSource]? = nil,
        education: ContinuingEducation? = nil,
        concerns: [Concern]? = nil,
        duties: [DutyMark]? = nil,
        policies: PolicyBook? = nil
    ) {
        self.taxpayers = taxpayers
        self.matters = matters
        self.documents = documents
        self.correspondence = correspondence
        self.tasks = tasks
        self.activity = activity
        self.billing = billing
        self.practice = practice
        self.forms = forms
        self.sources = sources
        self.education = education
        self.concerns = concerns
        self.duties = duties
        self.policies = policies
    }

    private enum CodingKeys: String, CodingKey {
        case taxpayers, matters, documents, correspondence, tasks, activity, billing, practice, forms, sources, education, concerns, duties, policies
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        taxpayers = try container.decodeIfPresent([Taxpayer].self, forKey: .taxpayers) ?? []
        matters = try container.decodeIfPresent([Matter].self, forKey: .matters) ?? []
        documents = try container.decodeIfPresent([CaseDocument].self, forKey: .documents) ?? []
        correspondence = try container.decodeIfPresent([Correspondence].self, forKey: .correspondence) ?? []
        tasks = try container.decodeIfPresent([CaseTask].self, forKey: .tasks) ?? []
        activity = try container.decodeIfPresent([ActivityLogEntry].self, forKey: .activity) ?? []
        billing = try container.decodeIfPresent(PracticeBilling.self, forKey: .billing) ?? .empty
        practice = try container.decodeIfPresent(PracticeProfile.self, forKey: .practice) ?? .empty
        forms = try container.decodeIfPresent([FormDraft].self, forKey: .forms) ?? []
        sources = try container.decodeIfPresent([ClientSource].self, forKey: .sources)
        education = try container.decodeIfPresent(ContinuingEducation.self, forKey: .education)
        concerns = try container.decodeIfPresent([Concern].self, forKey: .concerns)
        duties = try container.decodeIfPresent([DutyMark].self, forKey: .duties)
        policies = try container.decodeIfPresent(PolicyBook.self, forKey: .policies)
    }
}
