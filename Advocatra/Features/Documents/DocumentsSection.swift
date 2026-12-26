// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// The documents of a client, or of one matter, and the ways to add one.
struct DocumentsSection: View {
    let model: VaultFlowViewModel
    let clientId: String
    let matterId: String?
    @State private var scanning = false
    @State private var scanned: [UIImage]?
    @State private var importing = false
    @State private var picking = false
    @State private var picked: [PhotosPickerItem] = []
    @State private var incoming: IncomingDocument?

    var body: some View {
        Section("Documents") {
            ForEach(documents) { document in
                NavigationLink {
                    DocumentView(model: model, document: document)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(document.description)
                        Text(
                            [document.type.title, document.taxYear.map(String.init)].compactMap(\.self)
                                .joined(separator: " · ")
                        )
                        .font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            Menu("Add a Document", systemImage: "plus") {
                if DocumentScanner.isAvailable {
                    Button("Scan", systemImage: "doc.viewfinder") { scanning = true }
                }
                Button("Photos", systemImage: "photo") { picking = true }
                Button("Files", systemImage: "folder") { importing = true }
            }
            // On the row, not the section: a section hands its modifiers to every row in it.
            .fullScreenCover(isPresented: $scanning) {
                // Two sheets cannot change places at once, so the next one waits for the camera to go.
                if let images = scanned { receive(PDFMaker.pdf(from: images), name: "") }
                scanned = nil
            } content: {
                DocumentScanner { images in
                    scanned = images
                    scanning = false
                }
                .ignoresSafeArea()
            }
            .photosPicker(isPresented: $picking, selection: $picked, matching: .images)
            .onChange(of: picked) { _, items in
                guard !items.isEmpty else { return }
                picked = []
                Task {
                    var images: [UIImage] = []
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                            images.append(image)
                        }
                    }
                    receive(images.count == items.count ? PDFMaker.pdf(from: images) : nil, name: "")
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf, .image]) { result in
                guard case let .success(url) = result else { return }
                let mayRead = url.startAccessingSecurityScopedResource()
                defer { if mayRead { url.stopAccessingSecurityScopedResource() } }
                receive(
                    (try? Data(contentsOf: url)).flatMap { PDFMaker.pdf(from: $0) },
                    name: url.deletingPathExtension().lastPathComponent)
            }
            .sheet(item: $incoming) {
                DocumentForm(model: model, clientId: clientId, matterId: matterId, incoming: $0)
            }
        }
    }

    private var documents: [CaseDocument] {
        if let matterId { model.records.documents(matterId: matterId) } else {
            model.records.documents(taxpayerId: clientId)
        }
    }

    private func receive(_ pdf: Data?, name: String) {
        if let pdf {
            incoming = IncomingDocument(pdf: pdf, name: name)
        } else {
            model.saveError = "That could not be read as a PDF or a picture."
        }
    }
}

struct IncomingDocument: Identifiable {
    let id = UUID()
    let pdf: Data
    let name: String
}

struct DocumentForm: View {
    let model: VaultFlowViewModel
    let clientId: String
    let incoming: IncomingDocument
    @State private var matterId: String?
    @State private var title: String
    @State private var type = CaseDocumentType.notice
    @State private var year = ""
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: VaultFlowViewModel, clientId: String, matterId: String?, incoming: IncomingDocument) {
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
                if let problem { Text(problem).foregroundStyle(.red) }
                Section { PDFPreview(data: incoming.pdf).frame(height: 360) }
            }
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
            matterId: matterId, taxYear: years.first)
        if saved {
            dismiss()
        } else {
            problem = model.saveError
            model.saveError = nil
        }
    }
}
