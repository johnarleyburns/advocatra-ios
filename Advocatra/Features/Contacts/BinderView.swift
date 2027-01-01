// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import AdvocatraViews
import SwiftUI

/// Chooses what goes into a client's binder. Nothing leaves the app before the finished PDF has been shown.
struct BinderView: View {
    let model: AppModel
    let clientId: String
    @State private var options: BinderOptions
    @State private var chosen: Set<String> = []
    @State private var finished: Finished?
    @State private var isMaking = false
    @State private var failed = false

    private struct Finished: Identifiable, Hashable {
        let id = UUID()
        let pdf: Data
        let missing: [String]
        let isForOutsider: Bool
    }

    init(model: AppModel, clientId: String, matterId: String?) {
        self.model = model
        self.clientId = clientId
        _options = State(initialValue: BinderOptions(audience: .outside, matterId: matterId))
    }

    var body: some View {
        // A private paper cannot be chosen for a binder that goes to others.
        let documents = model.records.documents(taxpayerId: clientId).reversed().filter { options.audience == .ownFile || !$0.isKeptPrivate }
        let gaps = Binder.gaps(clientId: clientId, in: model.records)
        ListColumns {
            Section {
                Picker("For", selection: $options.audience) {
                    Text("IRS or Others").tag(BinderOptions.Audience.outside)
                    Text("My Own File").tag(BinderOptions.Audience.ownFile)
                }
                .pickerStyle(.segmented)
                Picker("Matter", selection: $options.matterId) {
                    Text("All").tag(String?.none)
                    ForEach(model.records.matters(taxpayerId: clientId)) { Text($0.heading).tag(Optional($0.id)) }
                }
                Toggle("Whole SSN and EIN", isOn: $options.showsFullNumbers)
            } header: {
                Text("Binder")
            } footer: {
                // 31 CFR 10.20(a)(1) and 26 U.S.C. 7525(a). See Binder.swift.
                Text(
                    options.audience == .outside
                        ? "Calls, notes and papers, without your private entries, notes, tasks and fees. When the IRS lawfully asks for records, "
                            + "Circular 230 has you hand them over promptly, unless you believe in good faith that they are privileged. "
                            + "Read the binder before you share it."
                        : "Everything on this client, private entries too. Keep it to yourself.")
            }
            let left = Binder.leftOut(clientId: clientId, options: current, in: model.records)
            if !left.isEmpty {
                Section("Not in it") { ForEach(left, id: \.self) { Label($0, systemImage: "eye.slash") } }
            }
            Section {
                Button {
                    Task { await make() }
                } label: {
                    if isMaking { ProgressView() } else { Label("Make the Binder", systemImage: "books.vertical") }
                }
                .disabled(isMaking)
                if failed { ProblemText("The binder could not be made.") }
            }
        } trailing: {
            if !documents.isEmpty {
                Section("Papers") {
                    ForEach(documents) { document in
                        Toggle(isOn: isChosen(document.id)) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(document.description)
                                Text(
                                    [document.type.title, document.taxYear.map(String.init), document.isKeptPrivate ? "Private" : nil]
                                        .compactMap(\.self).joined(separator: " · ")
                                )
                                .font(.footnote).foregroundStyle(document.isKeptPrivate ? Color.problem : Color.quiet)
                            }
                        }
                    }
                }
            }
            if !gaps.isEmpty {
                Section {
                    ForEach(gaps, id: \.self) { Label($0, systemImage: "circle.dashed") }
                } header: {
                    Text("Not on file yet")
                } footer: {
                    Text("Easy to overlook, and the first things somebody asks for.")
                }
            }
        }
        .myInfo(model)
        .navigationTitle("Client Binder")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if chosen.isEmpty { suggest() } }
        .onChange(of: options.audience) { suggest() }
        .onChange(of: options.matterId) { suggest() }
        .navigationDestination(item: $finished) { binder in
            PDFPreview(data: binder.pdf)
                .ignoresSafeArea(edges: .bottom)
                .safeAreaBar(edge: .top, spacing: 0) {
                    if !binder.missing.isEmpty {
                        Label("Not in it, because the file could not be opened: \(binder.missing.joined(separator: ", "))", systemImage: "exclamationmark.triangle")
                            .font(.footnote).padding(.horizontal).padding(.vertical, 8).frame(maxWidth: .infinity)
                    }
                }
                .myInfo(model)
                .navigationTitle(binder.isForOutsider ? "Client Binder" : "My Own File")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) { SharePDFButton(pdf: binder.pdf, name: "Client binder \(model.today)") }
                }
        }
    }

    private var current: BinderOptions {
        var options = options
        options.documentIds = Array(chosen)
        return options
    }

    private func suggest() {
        chosen = Set(
            Binder.suggested(clientId: clientId, matterId: options.matterId, audience: options.audience, in: model.records).map(\.id))
    }

    private func isChosen(_ id: String) -> Binding<Bool> {
        Binding(get: { chosen.contains(id) }, set: { if $0 { chosen.insert(id) } else { chosen.remove(id) } })
    }

    private func make() async {
        isMaking = true
        defer { isMaking = false }
        let result = await model.makeBinder(clientId: clientId, options: current)
        failed = result == nil
        finished = result.map { Finished(pdf: $0.pdf, missing: $0.missing, isForOutsider: options.audience == .outside) }
    }
}

/// Something sent here from another app: whose is it, and what is it?
struct ArrivedDocumentView: View {
    let model: AppModel
    let document: IncomingDocument
    @State private var search = ""
    @State private var clientId: String?
    @State private var kind = Kind.contact
    @Environment(\.dismiss) private var dismiss

    private var waiting: [CaseDocument] { model.records.documents.filter { $0.awaitingSignatureSince != nil } }

    private enum Kind: String, CaseIterable {
        case contact = "Email or Letter"
        case document = "Document"
    }

    var body: some View {
        if let clientId {
            switch kind {
            case .contact: ContactForm(model: model, clientId: clientId, matterId: nil, contact: nil, paper: document) { model.arrived = nil }
            case .document: DocumentForm(model: model, clientId: clientId, matterId: nil, incoming: document)
            }
        } else {
            NavigationStack {
                List {
                    Section {
                        Picker("File as", selection: $kind) {
                            ForEach(Kind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        LabeledContent("File", value: document.name)
                    }
                    if !waiting.isEmpty {
                        Section("Is it a signed copy?") {
                            ForEach(waiting) { paper in
                                Button {
                                    if model.fileSigned(document.pdf, for: paper.id) { dismiss() }
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(model.records.taxpayer(paper.taxpayerId)?.name ?? "")
                                        Text(paper.description).font(.footnote).foregroundStyle(Color.quiet)
                                    }
                                }
                                .foregroundStyle(.primary)
                            }
                        }
                    }
                    Section("Whose is it?") {
                        ForEach(model.records.clients(matching: search) + model.records.studyClients(matching: search)) { client in
                            Button(client.name) { clientId = client.id }.foregroundStyle(.primary)
                        }
                    }
                }
                .searchable(text: $search, prompt: "Clients")
                .navigationTitle("File It")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Discard", role: .destructive) { dismiss() } } }
            }
            .interactiveDismissDisabled()
        }
    }
}
