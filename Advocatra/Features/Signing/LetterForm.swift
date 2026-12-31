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
    /// What was suggested for the matter chosen before, to tell it from his own words.
    @State private var suggested: (services: String?, fee: String?)
    @State private var isPreparation = true
    @State private var state: String?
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
                    Picker("Kind of work", selection: $isPreparation) {
                        Text("Preparing returns").tag(true)
                        Text("Representation").tag(false)
                    }
                    TextField("Services", text: $services, axis: .vertical).lineLimit(3...12)
                    TextField("Tax years", text: $years).keyboardType(.numbersAndPunctuation)
                }
                Section {
                    Picker("Client's state", selection: $state) {
                        Text("Choose").tag(String?.none)
                        ForEach(Jurisdiction.all) { Text($0.name).tag(Optional($0.code)) }
                    }
                    if let reminder = letter.clientState?.reminder(for: model.records.practice.designation, preparesReturns: isPreparation) {
                        Label(reminder, systemImage: "exclamationmark.triangle")
                    }
                } footer: {
                    Text(
                        letter.practiceState.map { "The letter names this state's tax agency. The law of \($0.nameInText), where you practice, governs it." }
                            ?? "Your address has no state yet. Add it in Settings, under Your Details, because its law governs the letter.")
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
                if state == nil { state = Jurisdiction.inAddress(client.address ?? "")?.code }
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
            fee: fee.trimmed, day: model.today, isPreparation: isPreparation, clientState: state.flatMap(Jurisdiction.with(code:)))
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

    /// A first draft for the practitioner to change. With another matter it changes too, but never his own words.
    private func suggest() {
        let matter = matterId.flatMap { model.records.matter($0) }
        if let matter {
            years = TaxYears.text(matter.taxYears)
            isPreparation = matter.category == .returnPreparation
        }
        let new = (
            services: matter.map(EngagementLetter.suggestedServices),
            fee: matter.flatMap { matter in model.records.engagements(taxpayerId: client.id).first { $0.matterId == matter.id }?.feeText }
        )
        services = Suggestion.next(services, was: suggested.services, now: new.services)
        fee = Suggestion.next(fee, was: suggested.fee, now: new.fee)
        suggested = new
    }
}
