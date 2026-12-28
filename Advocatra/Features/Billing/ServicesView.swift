// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// The catalog of what the practice does and what it costs.
struct ServicesView: View {
    let model: AppModel
    @State private var adding = false
    @State private var editing: Service?
    @State private var confirmingPublish = false

    var body: some View {
        ListColumns {
            Section {
                ForEach(model.records.billing.services) { service in
                    Button {
                        editing = service
                    } label: {
                        LabeledContent(service.name, value: service.priceText)
                    }
                    .foregroundStyle(.primary)
                    .swipeActions {
                        Button("Delete", role: .destructive) {
                            model.save { $0.billing.services.removeAll { $0.id == service.id } }
                        }
                    }
                }
                Button("Add a Service", systemImage: "plus") { adding = true }
            } footer: {
                Text("Changing a price here never changes what was agreed with a client.")
            }
        } trailing: {
            Section {
                LabeledContent(
                    "Last published", value: model.records.billing.feesLastPublished.map(DayText.text) ?? "Never")
                Button("I Published These Fees Today") { confirmingPublish = true }
            } header: {
                Text("Published fees")
            } footer: {
                // 31 CFR 10.30(b)(2).
                SourceText(
                    "If you advertise your fees, Circular 230 (31 CFR 10.30) lets you charge no more than that for at "
                        + "least 30 days after you last published them. Advocatra then holds price rises back. "
                        + "Charging less, or nothing, is always fine.")
            }
        }
        .navigationTitle("Services and Fees")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $adding) { ServiceForm(model: model, service: nil) }
        .sheet(item: $editing) { ServiceForm(model: model, service: $0) }
        .confirmationDialog("Published today?", isPresented: $confirmingPublish, titleVisibility: .visible) {
            Button("Yes, Hold These Fees for 30 Days") {
                model.save { $0.billing.feesLastPublished = model.today }
            }
        }
    }
}

private struct ServiceForm: View {
    let model: AppModel
    let service: Service?
    @State private var name: String
    @State private var pricing: ServicePricing
    @State private var amount: String
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, service: Service?) {
        self.model = model
        self.service = service
        _name = State(initialValue: service?.name ?? "")
        _pricing = State(initialValue: service?.pricing ?? .flat)
        _amount = State(initialValue: service.map { Cents.plain($0.amountCents) } ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Service, such as Form 1040 with Schedule C", text: $name, axis: .vertical)
                Picker("Priced", selection: $pricing) {
                    Text("Fixed fee").tag(ServicePricing.flat)
                    Text("By the hour").tag(ServicePricing.hourly)
                }
                TextField("Amount in dollars", text: $amount).keyboardType(.decimalPad)
                if let problem { Text(problem).foregroundStyle(.red) }
            }
            .navigationTitle(service == nil ? "New Service" : "Edit Service")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(name.trimmed.isEmpty)
                }
            }
        }
    }

    private func save() {
        guard let cents = Cents.parse(amount), cents > 0 else {
            problem = "Write the amount like 250 or 250.50."
            return
        }
        let edited = Service(id: service?.id ?? model.newId(), name: name.trimmed, pricing: pricing, amountCents: cents)
        if model.save({ try $0.save(edited, today: model.today) }) {
            dismiss()
        } else {
            problem = model.saveError
            model.saveError = nil
        }
    }
}
