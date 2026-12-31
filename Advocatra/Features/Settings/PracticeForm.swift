// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

struct PracticeForm: View {
    let model: AppModel
    @State private var practice: PracticeProfile
    @State private var isDrawing = false
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel) {
        self.model = model
        _practice = State(initialValue: model.records.practice)
    }

    var body: some View {
        Form {
            Section("You") {
                TextField("Your name, as the IRS knows it", text: $practice.name)
                TextField("Firm name, if you use one", text: $practice.firmName)
                TextField("Street\nCity, state and ZIP", text: $practice.address, axis: .vertical).lineLimit(2...4)
                TextField("Phone", text: $practice.phone).keyboardType(.phonePad)
                TextField("Fax", text: $practice.fax).keyboardType(.phonePad)
                TextField("Email", text: $practice.email)
                    .keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
            }
            Section {
                if let signature = practice.signature { SignaturePicture(signature: signature) }
                Button(practice.signature == nil ? "Draw Your Signature" : "Draw It Again", systemImage: "signature") { isDrawing = true }
                if practice.signature != nil { Button("Remove", role: .destructive) { practice.signature = nil } }
            } header: {
                Text("Your signature")
            } footer: {
                Text(
                    "Signs a paper with one tap, with the day's date, and only when you tap to sign that paper. It is kept with your records and in your "
                        + "backups. Clients' signatures are never kept.")
            }
            Section {
                TextField("Zelle tag, email or phone", text: optional($practice.zelle))
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                TextField("Such as Checks payable to...", text: optional($practice.paymentNote), axis: .vertical)
                    .lineLimit(1...4)
            } header: {
                Text("How clients pay you")
            } footer: {
                Text("Printed on every invoice. Use the Zelle tag or address of your business account.")
            }
            Section {
                Picker("Credential", selection: $practice.designation) {
                    ForEach(Designation.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                if practice.designation != .enrolledAgent {
                    TextField("State, such as TX", text: $practice.jurisdiction)
                        .textInputAutocapitalization(.characters)
                }
                TextField(
                    practice.designation == .enrolledAgent ? "Enrollment card number" : "License or bar number",
                    text: $practice.licenseNumber)
                TextField("CAF number", text: $practice.cafNumber)
                if practice.cafNumber.trimmed.isEmpty {
                    SourceRow(source: LawSource(label: "Get a CAF number", title: "In Tax Pro Account", url: TaxProAccount.page.url))
                }
                TextField("PTIN", text: $practice.ptin).textInputAutocapitalization(.characters)
            } header: {
                Text("For Forms 2848 and 8821")
            } footer: {
                Text("Without a CAF number the form says None, and the IRS then assigns one.")
            }
            .autocorrectionDisabled()
        }
        .sheet(isPresented: $isDrawing) {
            SignaturePad(name: practice.name, statement: "Sign the way you sign on paper.") { practice.signature = $0.forKeeping }
        }
        .navigationTitle("Your Practice")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { if model.save({ $0.practice = practice }) { dismiss() } }
            }
        }
    }

    private func optional(_ value: Binding<String?>) -> Binding<String> {
        Binding(get: { value.wrappedValue ?? "" }, set: { value.wrappedValue = $0.isEmpty ? nil : $0 })
    }
}

struct LetterTemplateForm: View {
    let model: AppModel
    @State private var text: String
    @State private var confirmingReset = false
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel) {
        self.model = model
        _text = State(initialValue: model.records.practice.letterTemplate ?? EngagementLetter.starterTemplate)
    }

    var body: some View {
        Form {
            Section {
                TextEditor(text: $text).frame(minHeight: 420)
            } footer: {
                Text(
                    "Advocatra fills in \(EngagementLetter.placeholders.joined(separator: ", ")). A line that starts "
                        + "with # is a heading. The starter text has not been reviewed by a lawyer.")
            }
            Button("Go Back to the Starter Text", role: .destructive) { confirmingReset = true }
        }
        .navigationTitle("Engagement Letter")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Replace your text?", isPresented: $confirmingReset, titleVisibility: .visible) {
            Button("Replace", role: .destructive) { text = EngagementLetter.starterTemplate }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    let own = text == EngagementLetter.starterTemplate ? nil : text
                    if model.save({ $0.practice.letterTemplate = own }) { dismiss() }
                }
                .disabled(text.trimmed.isEmpty)
            }
        }
    }
}
