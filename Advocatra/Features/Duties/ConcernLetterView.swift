// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import AdvocatraViews
import SwiftUI

/// The letter of a concern: the draft to change, then signing and filing.
struct ConcernLetterView: View {
    let model: AppModel
    let letter: ConcernLetter
    let matterId: String?
    let onFiled: (String) -> Void
    @State private var text: String
    @State private var signer: String
    @State private var signerTitle = ""

    init(model: AppModel, letter: ConcernLetter, matterId: String?, onFiled: @escaping (String) -> Void) {
        self.model = model
        self.letter = letter
        self.matterId = matterId
        self.onFiled = onFiled
        _text = State(initialValue: letter.draft)
        _signer = State(initialValue: letter.client.type == .business ? "" : letter.client.name)
    }

    var body: some View {
        let gaps = ConcernLetter.gaps(in: text)
        Form {
            Section {
                // Grows with the letter, so that none of it is out of sight.
                TextField("The letter", text: $text, axis: .vertical)
            } footer: {
                Text("Replace each [[gap]] with your own words. A line that starts with # is a heading. No lawyer has reviewed this text.")
            }
            if letter.signedByClient {
                Section {
                    TextField("Name", text: $signer)
                    if letter.client.type == .business { TextField("Title", text: $signerTitle) }
                } header: {
                    Text("Who signs")
                } footer: {
                    if letter.concern.kind == .conflict { Text("Each client it concerns signs a consent of their own, spouses too.") }
                }
            }
            Section {
                ForEach(gaps, id: \.self) { Label($0, systemImage: "exclamationmark.triangle") }
                NavigationLink("Review and Sign") { review }
                    .disabled(!gaps.isEmpty || text.trimmed.isEmpty || (letter.signedByClient && signer.trimmed.isEmpty))
            }
        }
        .myInfo(model)
        .navigationTitle(letter.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var review: some View {
        let practice = model.records.practice
        let (text, title) = (text, letter.title)
        let client = letter.signedByClient ? signer.trimmed : nil
        let caption = letter.client.type == .business ? [signerTitle.trimmed, letter.client.name].filter { !$0.isEmpty }.joined(separator: ", ") : "Client"
        return SignAndFileView(
            model: model, clientId: letter.client.id, matterId: matterId, title: title, type: .correspondence, clientSigner: client,
            practitioner: practice.name, statement: "By signing you accept the letter you have just read.", note: nil,
            isPrivate: letter.concern.isPrivate, onFiled: onFiled
        ) { clientMark, practitionerMark in
            LetterRenderer.pdf(
                text: text,
                signers: (client.map { [LetterSigner(name: $0, caption: caption, mark: clientMark)] } ?? [])
                    + [LetterSigner(name: practice.name, caption: practice.firmName, mark: practitionerMark)],
                title: title)
        }
    }
}

/// Before the work begins: who else among the clients has to do with this one.
struct ConflictCheckView: View {
    let model: AppModel
    let clientId: String
    /// Both spouses in one matter. Looking at the list does not settle that.
    let isAboutSpouses: Bool
    let onConflict: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let matches = ConflictSearch.matches(for: clientId, in: model.records)
        NavigationStack {
            List {
                Section {
                    if matches.isEmpty { Text("Nobody shares a name, number, address, phone or email with this client.") }
                    ForEach(matches) { match in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(match.client.name)
                            Text(match.reasons.joined(separator: ", ")).font(.footnote).foregroundStyle(Color.attention)
                            if let matter = model.records.matters(taxpayerId: match.id).first {
                                Text(matter.heading).font(.footnote).foregroundStyle(Color.quiet)
                            }
                        }
                    }
                } header: {
                    Text("Your other clients, present and former")
                } footer: {
                    Text("Only what is in your records. A business partner or a former spouse may have another name.")
                }
                Section("Ask yourself") {
                    Text("Is this client directly against another one?")
                    Text("Could what you owe to another client, a former client or somebody else hold you back?")
                    Text("Could an interest of your own?")
                    if isAboutSpouses { Text("You act for both spouses. Could one be better off if the other owes the tax?") }
                    SourceText("31 CFR 10.29(a)").font(.footnote)
                }
                Section {
                    if !isAboutSpouses {
                        Button("I Looked and Found No Conflict") {
                            if model.save({ $0.mark(.noConflict, taxpayerId: clientId, on: model.today, id: model.newId()) }) { dismiss() }
                        }
                    }
                    Button("Write Down the Conflict") {
                        onConflict()
                        dismiss()
                    }
                }
            }
            .navigationTitle("Conflict Check")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
