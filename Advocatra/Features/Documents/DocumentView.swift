// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import PDFKit
import SwiftUI

struct DocumentView: View {
    let model: AppModel
    let document: CaseDocument
    @State private var pdf: Data?
    @State private var failed = false
    @State private var confirmingDelete = false
    @State private var sending = false
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    private var current: CaseDocument { model.records.documents.first { $0.id == document.id } ?? document }

    var body: some View {
        Group {
            if let pdf {
                if let since = current.awaitingSignatureSince {
                    VStack(spacing: 0) {
                        PDFPreview(data: pdf)
                        waiting(since)
                    }
                } else {
                    PDFPreview(data: pdf).ignoresSafeArea(edges: .bottom)
                }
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
            if pdf != nil, model.records.practice.offersProtonMail {
                ToolbarItem(placement: .secondaryAction) {
                    Button("Send Securely", systemImage: "envelope.badge.shield.half.filled") { sending = true }
                }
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
        .sheet(isPresented: $sending) {
            if let pdf {
                SecureMailView(model: model, clientId: document.taxpayerId, paper: (document.description, pdf)).presentationSizing(.page)
            }
        }
        .task {
            pdf = model.pdf(of: document)
            failed = pdf == nil
        }
    }

    private func waiting(_ since: String) -> some View {
        VStack(spacing: 12) {
            if let problem { ProblemText(problem) }
            Label("Waiting for a signature since \(DayText.text(since))", systemImage: "hourglass")
                .font(.footnote).foregroundStyle(Color.attention)
            AddPDFMenu(title: "File the Signed Copy") { signed, _ in
                guard let signed else { return problem = AddPDFMenu.problem }
                if model.fileSigned(signed, for: document.id) {
                    dismiss()
                } else {
                    problem = model.saveError
                    model.saveError = nil
                }
            }
            .buttonStyle(.bordered)
        }
        .padding()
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
