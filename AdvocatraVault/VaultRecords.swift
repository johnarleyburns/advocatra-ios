// SPDX-License-Identifier: AGPL-3.0-only
//
// The full decrypted contents of a vault's "records" snapshot, typed —
// mirrors packages/vault/src/records.ts's VaultRecordsSchema field for
// field, and emptyVaultRecordsJson's shape in VaultSnapshot.swift exactly.
// This is the first thing in AdvocatraVault to depend on AdvocatraCore:
// before this, nothing on this platform decoded a snapshot into real
// case-model objects (Taxpayer/Matter/CaseTask/...), only opaque Data or
// array-length counts (VaultRecordsSummary).
import AdvocatraCore

public struct VaultBilling: Codable, Sendable, Equatable {
    public var feeSchedules: [FeeSchedule]
    public var engagements: [Engagement]
    public var timeEntries: [TimeEntry]
    public var retainers: [Retainer]
    public var invoices: [Invoice]
    public var payments: [Payment]

    public static let empty = VaultBilling()

    public init(
        feeSchedules: [FeeSchedule] = [],
        engagements: [Engagement] = [],
        timeEntries: [TimeEntry] = [],
        retainers: [Retainer] = [],
        invoices: [Invoice] = [],
        payments: [Payment] = []
    ) {
        self.feeSchedules = feeSchedules
        self.engagements = engagements
        self.timeEntries = timeEntries
        self.retainers = retainers
        self.invoices = invoices
        self.payments = payments
    }

    private enum CodingKeys: String, CodingKey {
        case feeSchedules, engagements, timeEntries, retainers, invoices, payments
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        feeSchedules = try container.decodeIfPresent([FeeSchedule].self, forKey: .feeSchedules) ?? []
        engagements = try container.decodeIfPresent([Engagement].self, forKey: .engagements) ?? []
        timeEntries = try container.decodeIfPresent([TimeEntry].self, forKey: .timeEntries) ?? []
        retainers = try container.decodeIfPresent([Retainer].self, forKey: .retainers) ?? []
        invoices = try container.decodeIfPresent([Invoice].self, forKey: .invoices) ?? []
        payments = try container.decodeIfPresent([Payment].self, forKey: .payments) ?? []
    }
}

public struct VaultRecords: Codable, Sendable, Equatable {
    public var taxpayers: [Taxpayer]
    public var matters: [Matter]
    public var documents: [CaseDocument]
    public var correspondence: [Correspondence]
    public var tasks: [CaseTask]
    public var activity: [ActivityLogEntry]
    public var billing: VaultBilling

    public static let empty = VaultRecords()

    public init(
        taxpayers: [Taxpayer] = [],
        matters: [Matter] = [],
        documents: [CaseDocument] = [],
        correspondence: [Correspondence] = [],
        tasks: [CaseTask] = [],
        activity: [ActivityLogEntry] = [],
        billing: VaultBilling = .empty
    ) {
        self.taxpayers = taxpayers
        self.matters = matters
        self.documents = documents
        self.correspondence = correspondence
        self.tasks = tasks
        self.activity = activity
        self.billing = billing
    }

    private enum CodingKeys: String, CodingKey {
        case taxpayers, matters, documents, correspondence, tasks, activity, billing
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        taxpayers = try container.decodeIfPresent([Taxpayer].self, forKey: .taxpayers) ?? []
        matters = try container.decodeIfPresent([Matter].self, forKey: .matters) ?? []
        documents = try container.decodeIfPresent([CaseDocument].self, forKey: .documents) ?? []
        correspondence = try container.decodeIfPresent([Correspondence].self, forKey: .correspondence) ?? []
        tasks = try container.decodeIfPresent([CaseTask].self, forKey: .tasks) ?? []
        activity = try container.decodeIfPresent([ActivityLogEntry].self, forKey: .activity) ?? []
        billing = try container.decodeIfPresent(VaultBilling.self, forKey: .billing) ?? .empty
    }
}
