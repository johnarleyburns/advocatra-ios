// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import SwiftUI

struct LetterForm: View {
    let model: AppModel
    let client: Taxpayer
    @State private var matterId: String?
    @State private var services = ""
    @State private var years = ""
    @State private var fee = ""
    @State private var signerName = ""
    @State private var signerTitle = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Matter", selection: $matterId) {
                        Text("None").tag(String?.none)
                        ForEach(model.records.matters(taxpayerId: client.id)) {
                            Text($0.heading).tag(Optional($0.id))
                        }
                    }
                }
                Section("What you will do") {
                    TextField("Services", text: $services, axis: .vertical).lineLimit(3...12)
                    TextField("Tax years", text: $years).keyboardType(.numbersAndPunctuation)
                }
                Section("Fee") {
                    TextField("Such as $500, due when the return is ready", text: $fee, axis: .vertical).lineLimit(2...8)
                }
                if client.type == .business {
                    Section("Who signs for \(client.name)") {
                        TextField("Name", text: $signerName)
                        TextField("Title", text: $signerTitle)
                    }
                }
                Section {
                    ForEach(problems, id: \.self) { Label($0, systemImage: "exclamationmark.triangle") }
                    NavigationLink("Review and Sign") { review }.disabled(!problems.isEmpty)
                } footer: {
                    Text("The wording comes from your letter in Settings.")
                }
            }
            .myInfo(model)
            .navigationTitle("Engagement Letter")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(!services.isEmpty)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear {
                guard matterId == nil else { return }
                matterId = model.records.matters(taxpayerId: client.id).first { $0.status != .closed }?.id
            }
            .onChange(of: matterId) { suggest() }
        }
    }

    private var letter: EngagementLetter {
        EngagementLetter(
            template: model.records.practice.letterTemplate ?? EngagementLetter.starterTemplate, client: client,
            practice: model.records.practice, services: services.trimmed, years: TaxYears.parse(years) ?? [],
            fee: fee.trimmed, day: model.today)
    }

    private var problems: [String] {
        var found = letter.problems
        if TaxYears.parse(years) == nil { found = ["Write the years like 2023 or 2021-2023."] }
        if client.type == .business, signerName.trimmed.isEmpty { found.append("Say who signs for the business.") }
        return found
    }

    private var review: some View {
        let letter = letter
        let practice = model.records.practice
        let isBusiness = client.type == .business
        let name = isBusiness ? signerName.trimmed : client.name
        let caption =
            isBusiness ? [signerTitle.trimmed, client.name].filter { !$0.isEmpty }.joined(separator: ", ") : "Client"
        return SignAndFileView(
            model: model, clientId: client.id, matterId: matterId, title: "Engagement letter", type: .engagementLetter,
            clientSigner: name, practitioner: practice.name,
            statement: "By signing you accept the engagement letter you have just read.", note: nil
        ) { clientMark, practitionerMark in
            LetterRenderer.pdf(
                text: letter.text,
                signers: [
                    LetterSigner(name: name, caption: caption, mark: clientMark),
                    LetterSigner(name: practice.name, caption: practice.firmName, mark: practitionerMark),
                ])
        }
    }

    /// A first draft for the practitioner to change.
    private func suggest() {
        guard let matter = matterId.flatMap({ model.records.matter($0) }) else { return }
        years = TaxYears.text(matter.taxYears)
        if fee.isEmpty, let agreed = model.records.engagements(taxpayerId: client.id).first(where: { $0.matterId == matter.id }) {
            fee = agreed.feeText
        }
        if services.isEmpty {
            services =
                matter.category == .returnPreparation
                ? "Prepare your \(matter.matterType)."
                : "Represent you before the IRS in this matter: \(matter.matterType)."
        }
    }
}
