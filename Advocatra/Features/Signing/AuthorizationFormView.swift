// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import SwiftUI

/// Form 2848 or 8821 for one client.
struct AuthorizationFormView: View {
    let model: AppModel
    let client: Taxpayer
    let kind: AuthorizationKind
    @State private var rows: [Row] = []
    @State private var signerName = ""
    @State private var signerTitle = ""
    @State private var sendsCopies = true
    @State private var allowsProvider = false
    @State private var keepsPrior = false
    @Environment(\.dismiss) private var dismiss

    private struct Row: Identifiable {
        let id = UUID()
        var description: String
        var taxForm: String
        var years: String

        init(_ line: ActLine) {
            description = line.description
            taxForm = line.taxForm
            years = TaxYears.text(line.years)
        }

        var line: ActLine {
            ActLine(description: description.trimmed, taxForm: taxForm.trimmed, years: TaxYears.parse(years) ?? [])
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                ForEach($rows) { $row in
                    Section("Line 3") {
                        TextField("Matter, such as Income", text: $row.description)
                        TextField("Tax form, such as 1040", text: $row.taxForm)
                        TextField("Years, such as 2021-2023", text: $row.years).keyboardType(.numbersAndPunctuation)
                        if rows.count > 1 {
                            Button("Remove This Line", role: .destructive) { rows.removeAll { $0.id == row.id } }
                        }
                    }
                }
                if rows.count < 3 {
                    Section {
                        Button("Add a Line", systemImage: "plus") {
                            rows.append(Row(ActLine(description: "", taxForm: "", years: years)))
                        }
                        Button("Add Civil Penalties", systemImage: "plus") {
                            rows.append(Row(.civilPenalty(years: years)))
                        }
                    } footer: {
                        Text(
                            "Penalties on a listed return are covered. Others, such as the trust fund recovery "
                                + "penalty, need a line of their own.")
                    }
                }
                Section {
                    Toggle("Send me copies of notices", isOn: $sendsCopies)
                    Toggle("Access through an intermediate service provider", isOn: $allowsProvider)
                    Toggle("Keep earlier authorizations", isOn: $keepsPrior)
                } footer: {
                    if keepsPrior {
                        Text("Attach a copy of each earlier authorization that stays in effect.")
                    } else {
                        Text("Without this, the IRS revokes earlier ones for the same matters and years.")
                    }
                }
                if client.type == .business {
                    Section("Who signs for \(client.name)") {
                        TextField("Name", text: $signerName)
                        TextField("Title", text: $signerTitle)
                    }
                }
                Section {
                    ForEach(problems, id: \.self) { Label($0.rawValue, systemImage: "exclamationmark.triangle") }
                    NavigationLink("Review and Sign") { review }.disabled(!problems.isEmpty)
                }
            }
            .myInfo(model)
            .navigationTitle("\(kind.rawValue)")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear {
                guard rows.isEmpty else { return }
                rows = [Row(.suggested(for: matter))]
            }
        }
    }

    private var matter: Matter? {
        let open = model.records.matters(taxpayerId: client.id).filter { $0.status != .closed }
        return open.first { $0.category != .returnPreparation } ?? open.first
    }

    private var years: [Int] { rows.first?.line.years ?? [] }

    private var form: AuthorizationForm {
        var form = AuthorizationForm(
            kind: kind, client: client, practice: model.records.practice, lines: rows.map(\.line))
        form.signerName = signerName.trimmed
        form.signerTitle = signerTitle.trimmed
        form.sendsCopies = sendsCopies
        form.allowsIntermediateServiceProvider = allowsProvider
        form.keepsPriorAuthorizations = keepsPrior
        return form
    }

    private var problems: [AuthorizationForm.Problem] { form.problems(today: model.today) }

    private var review: some View {
        let form = form
        return SignAndFileView(
            model: model, clientId: client.id, matterId: matter?.id, title: kind.rawValue, type: .authorization,
            clientSigner: client.type == .business ? form.signerName : client.name,
            practitioner: kind == .form2848 ? form.practice.name : nil,
            statement: "You are signing IRS \(kind.rawValue), \(kind.title). Read the whole form first.",
            // Instructions for Form 2848 and Form 8821, "Electronic Signatures".
            note: "Signed on this screen, the IRS takes it only as an upload at IRS.gov/Submit2848 or "
                + "IRS.gov/Submit8821. To fax or mail it, share it unsigned, print it and sign in ink."
        ) { clientMark, practitionerMark in
            var signed = form
            signed.clientMark = clientMark
            signed.practitionerMark = practitionerMark
            return Bundle.main.url(forResource: kind.blankName, withExtension: "pdf")
                .flatMap { FormRenderer.pdf(signed, blank: $0) }
        }
    }
}
