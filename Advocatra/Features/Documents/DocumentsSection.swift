// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// The documents of a client, or of one matter, and the ways to add one.
struct DocumentsSection: View {
    let model: AppModel
    let clientId: String
    let matterId: String?
    @State private var incoming: IncomingDocument?
    @State private var asking = false

    var body: some View {
        Section("Documents") {
            ForEach(documents) { document in
                NavigationLink {
                    DocumentView(model: model, document: document)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(document.description)
                        Text(
                            [document.type.title, document.taxYear.map(String.init), document.isKeptPrivate ? "Private" : nil].compactMap(\.self)
                                .joined(separator: " · ")
                        )
                        .font(.footnote).foregroundStyle(Color.quiet)
                        if let since = document.awaitingSignatureSince {
                            Label("Waiting for a signature since \(DayText.text(since))", systemImage: "hourglass")
                                .font(.footnote).foregroundStyle(Color.attention)
                        }
                    }
                }
            }
            AddPDFMenu(title: "Add a Document") { pdf, name in
                if let pdf {
                    incoming = IncomingDocument(pdf: pdf, name: name)
                } else {
                    model.saveError = AddPDFMenu.problem
                }
            }
            .sheet(item: $incoming) {
                DocumentForm(model: model, clientId: clientId, matterId: matterId, incoming: $0)
                    .presentationSizing(.page)
            }
            if model.records.practice.offersProtonMail {
                Button("Ask for Documents", systemImage: "envelope.badge.shield.half.filled") { asking = true }
                    .sheet(isPresented: $asking) { SecureMailView(model: model, clientId: clientId).presentationSizing(.page) }
            }
        }
    }

    private var documents: [CaseDocument] {
        if let matterId { model.records.documents(matterId: matterId) } else {
            model.records.documents(taxpayerId: clientId)
        }
    }
}

struct IncomingDocument: Identifiable, Equatable {
    let id = UUID()
    let pdf: Data
    var name: String
}

struct DocumentForm: View {
    let model: AppModel
    let clientId: String
    let incoming: IncomingDocument
    @State private var matterId: String?
    @State private var title: String
    @State private var type = CaseDocumentType.notice
    @State private var year = ""
    @State private var isPrivate = false
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, clientId: String, matterId: String?, incoming: IncomingDocument) {
        self.model = model
        self.clientId = clientId
        self.incoming = incoming
        _matterId = State(initialValue: matterId)
        _title = State(initialValue: incoming.name)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                Picker("Type", selection: $type) {
                    ForEach(CaseDocumentType.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Picker("Matter", selection: $matterId) {
                    Text("None").tag(String?.none)
                    ForEach(model.records.matters(taxpayerId: clientId)) { Text($0.heading).tag(Optional($0.id)) }
                }
                TextField("Tax year, if it has one", text: $year).keyboardType(.numberPad)
                PrivateSection(isPrivate: $isPrivate)
                if let problem { ProblemText(problem) }
                Section { PDFPreview(data: incoming.pdf).frame(height: 360) }
            }
            .myInfo(model)
            .navigationTitle("File Document")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Discard", role: .destructive) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
        }
    }

    private func save() {
        guard let years = TaxYears.parse(year), years.count <= 1 else {
            problem = "Write one tax year, like 2025."
            return
        }
        let saved = model.addDocument(
            pdf: incoming.pdf, title: title.trimmed.nilIfEmpty ?? type.title, type: type, clientId: clientId,
            matterId: matterId, taxYear: years.first, isPrivate: isPrivate)
        if saved {
            dismiss()
        } else {
            problem = model.saveError
            model.saveError = nil
        }
    }
}
