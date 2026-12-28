// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import SwiftUI

/// Calls, letters and meetings of one matter, and the report made from them.
struct ContactLogSection: View {
    let model: AppModel
    let matterId: String
    @State private var adding = false
    @State private var editing: Correspondence?

    var body: some View {
        Section("Calls and letters") {
            ForEach(model.records.correspondence(matterId: matterId)) { contact in
                Button {
                    editing = contact
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(contact.summary).foregroundStyle(Color.primary).lineLimit(3)
                        Text([contact.title, DayText.text(contact.date), contact.party].compactMap(\.self).joined(separator: " · "))
                            .font(.footnote).foregroundStyle(Color.secondary)
                    }
                }
                .swipeActions {
                    Button("Delete", role: .destructive) { model.save { $0.deleteCorrespondence(contact.id) } }
                }
            }
            Button("Log a Call or Letter", systemImage: "plus") { adding = true }
            NavigationLink {
                ActivityReportView(model: model, matterId: matterId)
            } label: {
                Label("Activity Report", systemImage: "doc.text")
            }
        }
        .sheet(isPresented: $adding) { ContactForm(model: model, matterId: matterId, contact: nil) }
        .sheet(item: $editing) { ContactForm(model: model, matterId: matterId, contact: $0) }
    }
}

private struct ContactForm: View {
    let model: AppModel
    let matterId: String
    let contact: Correspondence?
    @State private var method: CorrespondenceMethod
    @State private var direction: CorrespondenceDirection
    @State private var date: Date
    @State private var party: String
    @State private var summary: String
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, matterId: String, contact: Correspondence?) {
        self.model = model
        self.matterId = matterId
        self.contact = contact
        _method = State(initialValue: contact?.method ?? .phone)
        _direction = State(initialValue: contact?.direction ?? .outbound)
        _date = State(initialValue: contact.flatMap { CaseDay.date(from: $0.date, calendar: .current) } ?? Date())
        _party = State(initialValue: contact?.party ?? "")
        _summary = State(initialValue: contact?.summary ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Kind", selection: $method) {
                        ForEach(CorrespondenceMethod.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    if method != .inPerson {
                        Picker("Direction", selection: $direction) {
                            Text("From me").tag(CorrespondenceDirection.outbound)
                            Text("To me").tag(CorrespondenceDirection.inbound)
                        }
                        .pickerStyle(.segmented)
                    }
                    DatePicker("Day", selection: $date, displayedComponents: .date)
                }
                Section {
                    TextField("With whom", text: $party)
                    TextField("What was said or sent", text: $summary, axis: .vertical).lineLimit(3...12)
                } footer: {
                    Text("For a call to the IRS, write down the name and ID number the employee gives you. This goes into the activity report.")
                }
            }
            .myInfo(model)
            .navigationTitle(contact == nil ? "Log a Call or Letter" : "Edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(summary.trimmed.isEmpty)
                }
            }
        }
    }

    private func save() {
        let saved = model.save { records in
            records.save(
                try Correspondence(
                    id: contact?.id ?? model.newId(), matterId: matterId, direction: direction, method: method,
                    date: CaseDay.string(from: date, calendar: .current), summary: summary.trimmed,
                    relatedDocumentIds: contact?.relatedDocumentIds ?? [], party: party.trimmed.nilIfEmpty))
        }
        if saved { dismiss() }
    }
}

private struct ActivityReportView: View {
    let model: AppModel
    let matterId: String

    var body: some View {
        let pdf = ActivityReport.text(for: matterId, in: model.records, on: model.today, calendar: .current)
            .flatMap { LetterRenderer.pdf(text: $0, signers: [], title: "Activity report") }
        Group {
            if let pdf {
                PDFPreview(data: pdf)
            } else {
                ContentUnavailableView("The report could not be made", systemImage: "doc")
            }
        }
        .myInfo(model)
        .navigationTitle("Activity Report")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let pdf {
                ToolbarItem(placement: .primaryAction) { SharePDFButton(pdf: pdf, name: "Activity report") }
            }
        }
    }
}
