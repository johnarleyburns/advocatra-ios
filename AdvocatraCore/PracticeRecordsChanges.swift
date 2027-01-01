// SPDX-License-Identifier: AGPL-3.0-only

/// What the screens ask of the records, and the only ways they change them.
extension PracticeRecords {
    // MARK: Reading

    public func taxpayer(_ id: String) -> Taxpayer? { taxpayers.first { $0.id == id } }
    public func matter(_ id: String) -> Matter? { matters.first { $0.id == id } }

    /// Every real client, or those whose name or matters contain the text, by name.
    public func clients(matching text: String) -> [Taxpayer] { people(matching: text).filter { !$0.isStudy } }

    /// The invented ones, kept apart.
    public func studyClients(matching text: String) -> [Taxpayer] { people(matching: text).filter(\.isStudy) }

    /// Fees make somebody a real client.
    public func canBeStudy(clientId: String) -> Bool {
        !billing.engagements.contains { $0.taxpayerId == clientId }
            && !billing.invoices.contains { $0.taxpayerId == clientId }
            && !billing.retainers.contains { $0.taxpayerId == clientId }
    }

    func isStudy(_ clientId: String) -> Bool { taxpayer(clientId)?.isStudy == true }

    private func people(matching text: String) -> [Taxpayer] {
        let wanted = text.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return
            taxpayers
            .filter { client in
                wanted.isEmpty || client.name.lowercased().contains(wanted)
                    || matters(taxpayerId: client.id).contains { $0.matterType.lowercased().contains(wanted) }
                    || source(of: client.id)?.name.lowercased().contains(wanted) == true
            }
            .sorted { ($0.name.lowercased(), $0.id) < ($1.name.lowercased(), $1.id) }
    }

    /// Open matters first, then the newest.
    public func matters(taxpayerId: String) -> [Matter] {
        matters.filter { $0.taxpayerId == taxpayerId }.sorted {
            let closed = ($0.status == .closed, $1.status == .closed)
            if closed.0 != closed.1 { return !closed.0 }
            return ($0.openedDate, $0.id) > ($1.openedDate, $1.id)
        }
    }

    /// Open tasks of matters that are not closed: soonest first, undated last.
    /// Those of a study client come only when asked for by client or matter.
    public func openTasks(taxpayerId: String? = nil, matterId: String? = nil) -> [CaseTask] {
        let live = Set(
            matters.filter {
                $0.status != .closed && (taxpayerId == nil || $0.taxpayerId == taxpayerId)
                    && (matterId == nil || $0.id == matterId)
                    && (taxpayerId != nil || matterId != nil || !isStudy($0.taxpayerId))
            }.map(\.id))
        return tasks.filter { $0.status == .open && live.contains($0.matterId) }.sorted {
            ($0.dueDate ?? "9999", $0.title, $0.id) < ($1.dueDate ?? "9999", $1.title, $1.id)
        }
    }

    /// What was marked done, the latest date first, so that a slip can be undone.
    public func doneTasks(matterId: String) -> [CaseTask] {
        tasks.filter { $0.status == .done && $0.matterId == matterId }.sorted { ($0.dueDate ?? "", $0.id) > ($1.dueDate ?? "", $1.id) }
    }

    public mutating func reopenTask(_ id: String) {
        for index in tasks.indices where tasks[index].id == id { tasks[index].status = .open }
    }

    /// Newest first. Two on one day keep the order in which they were added.
    public func correspondence(matterId: String) -> [Correspondence] { newestContacts { $0.matterId == matterId } }

    /// Of all the client's matters, and of none.
    public func correspondence(taxpayerId: String) -> [Correspondence] {
        let theirs = Set(matters.filter { $0.taxpayerId == taxpayerId }.map(\.id))
        return newestContacts { contact in contact.matterId.map(theirs.contains) ?? (contact.taxpayerId == taxpayerId) }
    }

    private func newestContacts(_ wanted: (Correspondence) -> Bool) -> [Correspondence] {
        correspondence.enumerated().filter { wanted($0.element) }
            .sorted { ($0.element.date, $0.element.time ?? "", $0.offset) > ($1.element.date, $1.element.time ?? "", $1.offset) }
            .map(\.element)
    }

    /// Newest first.
    public func activity(matterId: String) -> [ActivityLogEntry] {
        activity.enumerated().filter { $0.element.matterId == matterId }
            .sorted { ($0.element.timestamp, $0.offset) > ($1.element.timestamp, $1.offset) }
            .map(\.element)
    }

    /// Newest first.
    public func documents(taxpayerId: String) -> [CaseDocument] { newest { $0.taxpayerId == taxpayerId } }
    public func documents(matterId: String) -> [CaseDocument] { newest { $0.matterId == matterId } }

    private func newest(_ wanted: (CaseDocument) -> Bool) -> [CaseDocument] {
        documents.filter(wanted).sorted { ($0.uploadedAt, $0.id) > ($1.uploadedAt, $1.id) }
    }

    /// Every file these records need: what a backup holds, and what may not be deleted.
    public var fileRefs: Set<String> {
        Set(documents.map(\.fileRef)).union((education?.courses ?? []).compactMap(\.certificate))
            .union((policies?.adopted ?? []).map(\.fileRef))
    }

    /// Files that `earlier` pointed to and these records no longer do.
    public func documentRefsMissing(since earlier: PracticeRecords) -> [String] {
        earlier.fileRefs.subtracting(fileRefs).sorted()
    }

    // MARK: Changing

    public mutating func save(_ client: Taxpayer) {
        var client = client
        if client.isStudy, !canBeStudy(clientId: client.id) { client.study = nil }
        taxpayers.replaceOrAppend(client)
    }
    public mutating func save(_ document: CaseDocument) { documents.replaceOrAppend(document) }
    public mutating func save(_ task: CaseTask) { tasks.replaceOrAppend(task) }

    /// Each kind of matter has its own stops, so a matter that changes kind
    /// starts at the first one.
    public mutating func save(_ matter: Matter) {
        var matter = matter
        if let old = self.matter(matter.id), old.category != matter.category {
            matter.roadmapStop = nil
            matter.roadmapPassed = nil
            matter.formAnswers = nil
            matter.formStates = nil
        }
        matters.replaceOrAppend(matter)
    }

    public mutating func move(matterId: String, to stop: RoadmapStop, entryId: String, at timestamp: String) {
        guard let index = matters.firstIndex(where: { $0.id == matterId }),
            Roadmap.current(of: matters[index]) != stop
        else { return }
        let passed = (matters[index].roadmapPassed ?? []) + [Roadmap.current(of: matters[index]).id]
        var seen: Set<String> = [stop.id]
        // The latest time counts, and a stop it goes back to is no longer behind it.
        matters[index].roadmapPassed = passed.reversed().filter { seen.insert($0).inserted }.reversed()
        matters[index].roadmapStop = stop.id
        log("Moved to \(stop.title)", type: "roadmap", matterId, entryId, timestamp)
    }

    public mutating func close(matterId: String, on day: String, entryId: String, at timestamp: String) {
        guard let index = matters.firstIndex(where: { $0.id == matterId }) else { return }
        matters[index].status = .closed
        matters[index].closedDate = day
        log("Closed", type: "status", matterId, entryId, timestamp)
    }

    public mutating func reopen(matterId: String, entryId: String, at timestamp: String) {
        guard let index = matters.firstIndex(where: { $0.id == matterId }) else { return }
        matters[index].status = .open
        matters[index].closedDate = nil
        log("Reopened", type: "status", matterId, entryId, timestamp)
    }

    public mutating func deleteDocument(_ id: String) {
        documents.removeAll { $0.id == id }
        for index in correspondence.indices { correspondence[index].relatedDocumentIds.removeAll { $0 == id } }
        for index in (concerns ?? []).indices { concerns?[index].documentIds.removeAll { $0 == id } }
    }

    public mutating func save(_ contact: Correspondence) { correspondence.replaceOrAppend(contact) }
    public mutating func deleteCorrespondence(_ id: String) { correspondence.removeAll { $0.id == id } }
    public mutating func deleteTask(_ id: String) { tasks.removeAll { $0.id == id } }

    /// Documents and the record of calls and letters stay with the client: they outlive the matter they
    /// were filed under.
    public mutating func deleteMatter(_ id: String) {
        let owner = matter(id)?.taxpayerId
        matters.removeAll { $0.id == id }
        tasks.removeAll { $0.matterId == id }
        if billing.timer?.matterId == id { billing.timer = nil }
        for index in correspondence.indices where correspondence[index].matterId == id {
            correspondence[index].matterId = nil
            correspondence[index].taxpayerId = owner
        }
        activity.removeAll { $0.matterId == id }
        for index in (concerns ?? []).indices where concerns?[index].matterId == id { concerns?[index].matterId = nil }
        duties?.removeAll { $0.matterId == id }
        for index in documents.indices where documents[index].matterId == id { documents[index].matterId = nil }
        for index in forms.indices where forms[index].matterId == id { forms[index].matterId = nil }
    }

    public mutating func deleteClient(_ id: String) {
        for matter in matters(taxpayerId: id) { deleteMatter(matter.id) }
        correspondence.removeAll { $0.matterId == nil && $0.taxpayerId == id }
        concerns?.removeAll { $0.taxpayerId == id }
        duties?.removeAll { $0.taxpayerId == id }
        documents.removeAll { $0.taxpayerId == id }
        forms.removeAll { $0.taxpayerId == id }
        let invoices = Set(billing.invoices.filter { $0.taxpayerId == id }.map(\.id))
        let engagements = Set(billing.engagements.filter { $0.taxpayerId == id }.map(\.id))
        billing.payments.removeAll { invoices.contains($0.invoiceId) }
        billing.timeEntries.removeAll { engagements.contains($0.engagementId) }
        billing.invoices.removeAll { $0.taxpayerId == id }
        billing.engagements.removeAll { $0.taxpayerId == id }
        billing.retainers.removeAll { $0.taxpayerId == id }
        taxpayers.removeAll { $0.id == id }
    }

    mutating func log(
        _ text: String, type: String, _ matterId: String, _ entryId: String, _ timestamp: String
    ) {
        activity.append(
            ActivityLogEntry(
                id: entryId, matterId: matterId, timestamp: timestamp, actor: "practitioner", type: type,
                description: text))
    }
}

extension Array where Element: Identifiable {
    mutating func replaceOrAppend(_ element: Element) {
        if let index = firstIndex(where: { $0.id == element.id }) {
            self[index] = element
        } else {
            append(element)
        }
    }
}
