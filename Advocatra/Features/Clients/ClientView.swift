// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

struct ClientView: View {
    let model: VaultFlowViewModel
    let clientId: String
    @State private var editing = false
    @State private var addingMatter = false
    @State private var confirmingDelete = false
    @State private var showsNumbers = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let client = model.records.taxpayer(clientId) {
            List {
                matters
                DocumentsSection(model: model, clientId: clientId, matterId: nil)
                details(client)
                if let notes = client.notes, !notes.isEmpty {
                    Section("Notes") { Text(notes).textSelection(.enabled) }
                }
                Section {
                    Button("Delete Client", role: .destructive) { confirmingDelete = true }
                }
            }
            .navigationTitle(client.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { Button("Edit") { editing = true } }
            }
            .sheet(isPresented: $editing) { ClientForm(model: model, client: client) }
            .sheet(isPresented: $addingMatter) { MatterForm(model: model, clientId: clientId, matter: nil) }
            .confirmationDialog(
                "Delete \(client.name)?", isPresented: $confirmingDelete, titleVisibility: .visible
            ) {
                Button("Delete Client and Everything Filed Under Them", role: .destructive) {
                    if model.save({ $0.deleteClient(clientId) }) { dismiss() }
                }
            } message: {
                Text("Their matters, tasks and documents go too. This cannot be undone.")
            }
        } else {
            ContentUnavailableView("This client was deleted", systemImage: "person.slash")
        }
    }

    private var matters: some View {
        Section("Matters") {
            ForEach(model.records.matters(taxpayerId: clientId)) { matter in
                NavigationLink(value: MatterRoute(id: matter.id)) { StandingLabel(matter: matter) }
            }
            Button("New Matter", systemImage: "plus") { addingMatter = true }
        }
    }

    @ViewBuilder private func details(_ client: Taxpayer) -> some View {
        Section("Details") {
            if let number = client.taxpayerIdNumber.flatMap({ TaxIdentifier($0, for: client.type) }) {
                numberRow(number)
            }
            if let number = client.employerIdNumber.flatMap({ TaxIdentifier($0, for: .business) }) {
                numberRow(number)
            }
            ForEach(client.phones, id: \.self) { phone in
                LabeledContent("Phone") {
                    if let url = URL(string: "tel:" + phone.filter { $0.isNumber || $0 == "+" }) {
                        Link(phone, destination: url)
                    } else {
                        Text(phone)
                    }
                }
            }
            ForEach(client.emails, id: \.self) { email in
                LabeledContent("Email") { Text(email).textSelection(.enabled) }
            }
            if let address = client.address, !address.isEmpty {
                LabeledContent("Address") { Text(address).multilineTextAlignment(.trailing) }
            }
        }
    }

    private func numberRow(_ number: TaxIdentifier) -> some View {
        Button {
            showsNumbers.toggle()
        } label: {
            LabeledContent(number.kind.rawValue) {
                Text(showsNumbers ? number.formatted : number.masked).monospacedDigit()
            }
        }
        .foregroundStyle(.primary)
        .accessibilityHint(showsNumbers ? "Hides the number" : "Shows the number")
    }
}
