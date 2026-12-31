// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// The two ways to be allowed to talk with the IRS about a client, and where this one stands.
struct AuthorizationGuide: View {
    let model: AppModel
    let clientId: String
    let onForm: (AuthorizationKind) -> Void
    @State private var isChecking = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if let client = model.records.taxpayer(clientId) {
                    status(client)
                    if TaxProAccount.canRequest(for: client.type) { online(client) }
                    form(client)
                }
            }
            .myInfo(model)
            .navigationTitle("Client Authorization")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            .sheet(isPresented: $isChecking) { IdentityCheckView(model: model, clientId: clientId).presentationSizing(.page) }
        }
    }

    @ViewBuilder private func status(_ client: Taxpayer) -> some View {
        if client.isStudy {
            Section { Label("An invented client. Do not send the IRS anything for them.", systemImage: "graduationcap") }
        }
        switch model.records.authorization(of: clientId) {
        case .missing: EmptyView()
        case .requested(let day):
            Section {
                Label("Requested on \(DayText.text(day)). The client has not approved it yet.", systemImage: "hourglass")
                    .foregroundStyle(Color.attention)
                Button("The Client Approved It", systemImage: "checkmark") { model.save { $0.approvedOnline(clientId, on: model.today) } }
                Button("Remove the Request", role: .destructive) { model.save { $0.clearOnline(clientId) } }
            } footer: {
                Text("Tax Pro Account shows whether it was approved. Look there before you call the IRS.")
            }
        case .approved(let day):
            Section {
                Label("Approved online, noted on \(DayText.text(day))", systemImage: "checkmark.circle.fill")
                Button("It No Longer Applies", role: .destructive) { model.save { $0.clearOnline(clientId) } }
            }
        case .signedForm:
            Section { Label("A signed form is under Documents", systemImage: "checkmark.circle.fill") }
        }
    }

    private func online(_ client: Taxpayer) -> some View {
        Section {
            NumberedSteps(TaxProAccount.requestSteps)
            SourceRow(source: TaxProAccount.page)
            ShareLink(item: TaxProAccount.clientMessage(practitioner: model.records.practice.name)) {
                Label("Send the Client Instructions", systemImage: "paperplane")
            }
            if model.records.authorization(of: clientId) == .missing {
                Button("I Sent the Request", systemImage: "checkmark") { model.save { $0.requestedOnline(clientId, on: model.today) } }
            }
        } header: {
            Text("Online, without paper")
        } footer: {
            Text(
                "Covers their Form 1040 income tax and some penalties. For other taxes, or more powers such as signing a return, use Form 2848. "
                    + "A new request replaces earlier authorizations for the same matters and years.")
        }
    }

    private func form(_ client: Taxpayer) -> some View {
        Section {
            ForEach(AuthorizationKind.allCases) { kind in
                Button("\(kind.rawValue), \(kind.title)", systemImage: "doc.text") {
                    dismiss()
                    onForm(kind)
                }
            }
            Button("Check Their Identity", systemImage: "person.text.rectangle") { isChecking = true }
            SourceRow(source: TaxProAccount.upload)
        } header: {
            Text(TaxProAccount.canRequest(for: client.type) ? "Or with a signed form" : "With a signed form")
        } footer: {
            Text(
                "Signed on a screen, the IRS takes it only as an upload. Signed in ink, you can also mail or fax it. If you do not know the client "
                    + "and they sign from somewhere else, the IRS wants you to check their photo ID first.")
        }
    }
}

/// What the number is, how to get it, and a place to write it down.
struct CAFNumberGuide: View {
    let model: AppModel
    @State private var number = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section { NumberedSteps(TaxProAccount.cafSteps) } footer: { Text(SetupReminder.cafNumber.about) }
            Section { SourceRow(source: TaxProAccount.page) }
            Section("Your CAF number") {
                TextField("CAF number", text: $number).textInputAutocapitalization(.characters).autocorrectionDisabled()
                Button("Save") { if model.save({ $0.practice.cafNumber = number.trimmed }) { dismiss() } }.disabled(number.trimmed.isEmpty)
            }
        }
        .navigationTitle("CAF Number")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if number.isEmpty { number = model.records.practice.cafNumber } }
    }
}

private struct NumberedSteps: View {
    let steps: [String]
    init(_ steps: [String]) { self.steps = steps }

    var body: some View {
        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
            Label {
                Text(step)
            } icon: {
                Image(systemName: "\(index + 1).circle").accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
