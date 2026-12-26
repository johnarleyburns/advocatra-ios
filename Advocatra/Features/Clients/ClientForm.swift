// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

struct ClientForm: View {
    let model: VaultFlowViewModel
    let client: Taxpayer?
    @State private var type: TaxpayerType
    @State private var name: String
    @State private var number: String
    @State private var employerNumber: String
    @State private var address: String
    @State private var phone: String
    @State private var email: String
    @State private var notes: String
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: VaultFlowViewModel, client: Taxpayer?) {
        self.model = model
        self.client = client
        _type = State(initialValue: client?.type ?? .individual)
        _name = State(initialValue: client?.name ?? "")
        _number = State(initialValue: client?.taxpayerIdNumber ?? "")
        _employerNumber = State(initialValue: client?.employerIdNumber ?? "")
        _address = State(initialValue: client?.address ?? "")
        _phone = State(initialValue: client?.phones.first ?? "")
        _email = State(initialValue: client?.emails.first ?? "")
        _notes = State(initialValue: client?.notes ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $type) {
                        Text("Individual").tag(TaxpayerType.individual)
                        Text("Business").tag(TaxpayerType.business)
                    }
                    .pickerStyle(.segmented)
                    TextField(type == .individual ? "Full name" : "Legal name", text: $name)
                        .textInputAutocapitalization(.words)
                } footer: {
                    if type == .individual {
                        Text("Spouses are two clients: each needs a Form 2848 of their own, even for a joint return.")
                    }
                }
                Section("Taxpayer number") {
                    TextField(type == .individual ? "SSN or ITIN" : "EIN", text: $number)
                        .keyboardType(.numbersAndPunctuation)
                    if type == .individual {
                        TextField("EIN, if they have one", text: $employerNumber)
                            .keyboardType(.numbersAndPunctuation)
                    }
                }
                .autocorrectionDisabled()
                Section("Contact") {
                    TextField("Phone", text: $phone).keyboardType(.phonePad)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Street\nCity, state and ZIP", text: $address, axis: .vertical).lineLimit(2...4)
                }
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical).lineLimit(3...10)
                }
                if let problem { Text(problem).foregroundStyle(.red) }
            }
            .navigationTitle(client == nil ? "New Client" : "Edit Client")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(!name.isEmpty)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(name.trimmed.isEmpty)
                }
            }
        }
    }

    private func save() {
        problem = nil
        var main: String?
        if !number.trimmed.isEmpty {
            guard let read = TaxIdentifier(number, for: type) else {
                problem = "A taxpayer number has nine digits."
                return
            }
            main = read.digits
        }
        var employer: String?
        if type == .individual, !employerNumber.trimmed.isEmpty {
            guard let read = TaxIdentifier(employerNumber, for: .business) else {
                problem = "An EIN has nine digits."
                return
            }
            employer = read.digits
        }
        let saved = model.save { records in
            records.save(
                try Taxpayer(
                    id: client?.id ?? model.newId(), type: type, name: name.trimmed, taxpayerIdNumber: main,
                    employerIdNumber: employer, address: address.trimmed.nilIfEmpty,
                    phones: [phone.trimmed].filter { !$0.isEmpty } + (client?.phones.dropFirst() ?? []),
                    emails: [email.trimmed].filter { !$0.isEmpty } + (client?.emails.dropFirst() ?? []),
                    representationAuthorization: client?.representationAuthorization, notes: notes.trimmed.nilIfEmpty))
        }
        if saved {
            dismiss()
        } else {
            problem = model.saveError
            model.saveError = nil
        }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
