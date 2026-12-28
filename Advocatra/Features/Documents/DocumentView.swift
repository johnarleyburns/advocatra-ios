// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import CoreTransferable
import PDFKit
import SwiftUI
import UniformTypeIdentifiers

struct DocumentView: View {
    let model: AppModel
    let document: CaseDocument
    @State private var pdf: Data?
    @State private var failed = false
    @State private var confirmingDelete = false
    @Environment(\.dismiss) private var dismiss

    private var current: CaseDocument { model.records.documents.first { $0.id == document.id } ?? document }

    var body: some View {
        Group {
            if let pdf {
                PDFPreview(data: pdf).ignoresSafeArea(edges: .bottom)
            } else if failed {
                ContentUnavailableView(
                    "This document could not be opened", systemImage: "doc.badge.exclamationmark",
                    description: Text("Its file is missing or was changed. A backup may still have it."))
            } else {
                ProgressView()
            }
        }
        .myInfo(model)
        .navigationTitle(document.description)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let pdf {
                ToolbarItem(placement: .primaryAction) { SharePDFButton(pdf: pdf, name: document.description) }
            }
            ToolbarItem(placement: .secondaryAction) {
                Toggle(
                    "Private", systemImage: "eye.slash",
                    isOn: Binding(
                        get: { current.isKeptPrivate },
                        set: { on in
                            var changed = current
                            changed.isPrivate = on ? true : nil
                            model.save { $0.save(changed) }
                        }))
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Delete", systemImage: "trash", role: .destructive) { confirmingDelete = true }
            }
        }
        .confirmationDialog("Delete this document?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete Document", role: .destructive) {
                if model.save({ $0.deleteDocument(document.id) }) { dismiss() }
            }
        } message: {
            Text("This cannot be undone. Backups made earlier still have it.")
        }
        .task {
            pdf = model.pdf(of: document)
            failed = pdf == nil
        }
    }
}

struct PDFPreview: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = PDFDocument(data: data)
        context.coordinator.shown = data
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        guard context.coordinator.shown != data else { return }
        view.document = PDFDocument(data: data)
        context.coordinator.shown = data
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator { var shown: Data? }
}

/// Mail, Files, Print and the rest. What is shared is no longer protected.
struct SharePDFButton: View {
    let pdf: Data
    let name: String

    var body: some View {
        ShareLink(item: SharedPDF(data: pdf, name: name), preview: SharePreview(name, image: Image(systemName: "doc")))
    }
}

struct SharedPDF: Transferable {
    let data: Data
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { $0.data }
            .suggestedFileName { file in
                file.name.map { "/:\\".contains($0) ? "-" : String($0) }.joined() + ".pdf"
            }
    }
}
