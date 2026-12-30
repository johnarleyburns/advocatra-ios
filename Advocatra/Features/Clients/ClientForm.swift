// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

struct ClientForm: View {
    let model: AppModel
    let client: Taxpayer?
    /// Gets the id of a client that was just added.
    let added: (String) -> Void
    @State private var type: TaxpayerType
    @State private var isStudy: Bool
    @State private var name: String
    @State private var number: String
    @State private var employerNumber: String
    @State private var address: String
    @State private var phone: String
    @State private var email: String
    @State private var notes: String
    @State private var sourceId: String?
    @State private var birthDate: String
    @State private var spouseName: String
    @State private var spouseNumber: String
    @State private var spouseBirthDate: String
    @State private var spousePhone: String
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, client: Taxpayer?, added: @escaping (String) -> Void = { _ in }) {
        self.model = model
        self.added = added
        self.client = client
        _type = State(initialValue: client?.type ?? .individual)
        _isStudy = State(initialValue: client?.isStudy ?? false)
        _name = State(initialValue: client?.name ?? "")
        _number = State(initialValue: client?.taxpayerIdNumber ?? "")
        _employerNumber = State(initialValue: client?.employerIdNumber ?? "")
        _address = State(initialValue: client?.address ?? "")
        _phone = State(initialValue: client?.phones.first ?? "")
        _email = State(initialValue: client?.emails.first ?? "")
        _birthDate = State(initialValue: client?.birthDate.map(CaseDay.american) ?? "")
        _spouseName = State(initialValue: client?.spouse?.name ?? "")
        _spouseNumber = State(initialValue: client?.spouse?.taxpayerIdNumber ?? "")
        _spouseBirthDate = State(initialValue: client?.spouse?.birthDate.map(CaseDay.american) ?? "")
        _spousePhone = State(initialValue: client?.spouse?.phone ?? "")
        _sourceId = State(initialValue: client?.sourceId)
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
                    if type == .individual {
                        TextField("Date of birth, MM/DD/YYYY", text: $birthDate).keyboardType(.numbersAndPunctuation)
                    }
                }
                Section {
                    Toggle("Study Client", isOn: $isStudy).disabled(!mayBeStudy)
                } footer: {
                    Text(
                        mayBeStudy
                            ? "An invented client to practice on. It has matters, a roadmap and forms like any other, and stays out of "
                                + "your deadlines, the practice roadmap and billing. Use made-up names and numbers."
                            : "This client has fees, so they are a real client.")
                }
                if !isStudy {
                    Section {
                        Picker("Source", selection: $sourceId) {
                            Text("Not set").tag(String?.none)
                            ForEach(model.records.clientSources) { Text($0.name).tag(String?.some($0.id)) }
                        }
                        NavigationLink("Edit the List of Sources") { ClientSourcesView(model: model) }
                    } footer: {
                        Text("Who sent them to you.")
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
                if type == .individual {
                    Section {
                        TextField("Full name", text: $spouseName).textInputAutocapitalization(.words)
                        TextField("SSN or ITIN", text: $spouseNumber).keyboardType(.numbersAndPunctuation)
                        TextField("Date of birth, MM/DD/YYYY", text: $spouseBirthDate).keyboardType(.numbersAndPunctuation)
                        TextField("Phone", text: $spousePhone).keyboardType(.phonePad)
                    } header: {
                        Text("Spouse, for forms")
                    } footer: {
                        Text(
                            "If you represent both, add the spouse as a client too: each needs a Form 2848 of their own, "
                                + "even for a joint return.")
                    }
                    .autocorrectionDisabled()
                }
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical).lineLimit(3...10)
                }
                if let problem { ProblemText(problem) }
            }
            .myInfo(model)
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

    private var mayBeStudy: Bool { client.map { model.records.canBeStudy(clientId: $0.id) } ?? true }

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
        var born: String?
        var spouse: Spouse?
        if type == .individual {
            born = CaseDay.read(birthDate)
            let spouseBorn = CaseDay.read(spouseBirthDate)
            guard birthDate.trimmed.isEmpty || born != nil, spouseBirthDate.trimmed.isEmpty || spouseBorn != nil else {
                problem = "Write a date of birth like 03/08/1970."
                return
            }
            let spouseTaxId = TaxIdentifier(spouseNumber, for: .individual)
            guard spouseNumber.trimmed.isEmpty || spouseTaxId != nil else {
                problem = "A taxpayer number has nine digits."
                return
            }
            if !spouseName.trimmed.isEmpty {
                spouse = Spouse(
                    name: spouseName.trimmed, taxpayerIdNumber: spouseTaxId?.digits, birthDate: spouseBorn,
                    phone: spousePhone.trimmed.nilIfEmpty)
            } else if !(spouseNumber + spouseBirthDate + spousePhone).trimmed.isEmpty {
                problem = "Add the spouse's name."
                return
            }
        }
        let id = client?.id ?? model.newId()
        let saved = model.save { records in
            records.save(
                try Taxpayer(
                    id: id, type: type, name: name.trimmed, taxpayerIdNumber: main,
                    employerIdNumber: employer, address: address.trimmed.nilIfEmpty,
                    phones: [phone.trimmed].filter { !$0.isEmpty } + (client?.phones.dropFirst() ?? []),
                    emails: [email.trimmed].filter { !$0.isEmpty } + (client?.emails.dropFirst() ?? []),
                    representationAuthorization: client?.representationAuthorization, notes: notes.trimmed.nilIfEmpty,
                    birthDate: born, spouse: spouse, sourceId: isStudy ? nil : sourceId,
                    study: isStudy ? true : nil, secureMailPassword: client?.secureMailPassword))
        }
        if saved {
            dismiss()
            if client == nil { added(id) }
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
