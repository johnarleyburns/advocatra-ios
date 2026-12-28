// SPDX-License-Identifier: AGPL-3.0-only

/// Named `CaseTask`, not `Task`, because
/// `Task` is Swift's own concurrency type.
public enum CaseTaskStatus: String, Codable, Sendable {
    case open
    case done
}

public struct CaseTask: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var matterId: String
    public var title: String
    public var dueDate: String?
    public var status: CaseTaskStatus
    public var assignedTo: String?
    public var reminderDate: String?
    /// The concern that made this task. It goes and is done with it.
    public var concernId: String?

    public init(
        id: String,
        matterId: String,
        title: String,
        dueDate: String? = nil,
        status: CaseTaskStatus,
        assignedTo: String? = nil,
        reminderDate: String? = nil,
        concernId: String? = nil
    ) throws {
        guard !title.isEmpty else {
            throw CaseValidationError.invalidField("title", "must not be empty")
        }
        self.id = id
        self.matterId = matterId
        self.title = title
        self.dueDate = dueDate
        self.status = status
        self.assignedTo = assignedTo
        self.reminderDate = reminderDate
        self.concernId = concernId
    }
}
