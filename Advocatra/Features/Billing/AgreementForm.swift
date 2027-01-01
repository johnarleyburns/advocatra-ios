// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// How one piece of work is paid for: a fixed fee, by the hour, or pro bono.
struct AgreementForm: View {
    let model: AppModel
    let clientId: String
    let agreement: Engagement?
    @State private var pricing: EngagementPricingType
    @State private var title: String
    @State private var matterId: String?
    @State private var services: [String]
    @State private var amount: String
    @State private var problem: String?
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel, clientId: String, agreement: Engagement?, matterId: String? = nil) {
        self.model = model
        self.clientId = clientId
        self.agreement = agreement
        let matter = matterId.flatMap(model.records.matter) ?? model.records.matters(taxpayerId: clientId).first { $0.status != .closed }
        _pricing = State(initialValue: agreement?.pricingType ?? .flat)
        _title = State(initialValue: agreement?.description ?? matter?.heading ?? "")
        _matterId = State(initialValue: agreement == nil ? matter?.id : agreement?.matterId)
        _services = State(initialValue: agreement?.services ?? [])
        _amount = State(
            initialValue: (agreement?.committedAmountCents ?? agreement?.hourlyRateCentsPerHour).map(Cents.plain) ?? "")
    }

    private var catalog: [Service] { model.records.billing.services }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Paid", selection: $pricing) {
                        Text("Fixed").tag(EngagementPricingType.flat)
                        Text("Hourly").tag(EngagementPricingType.hourly)
                        Text("Pro bono").tag(EngagementPricingType.proBono)
                    }
                    .pickerStyle(.segmented)
                    TextField("What it is for", text: $title)
                    Picker("Matter", selection: $matterId) {
                        Text("None").tag(String?.none)
                        ForEach(model.records.matters(taxpayerId: clientId)) { Text($0.heading).tag(Optional($0.id)) }
                    }
                }
                Section {
                    ForEach(catalog) { service in
                        Button {
                            toggle(service)
                        } label: {
                            HStack {
                                Image(systemName: services.contains(service.name) ? "checkmark.circle.fill" : "circle")
                                LabeledContent(service.name, value: service.priceText)
                            }
                        }
                        .foregroundStyle(.primary)
                        .accessibilityAddTraits(services.contains(service.name) ? .isSelected : [])
                    }
                    ForEach(services.filter { name in !catalog.contains { $0.name == name } }, id: \.self) { name in
                        Label(name, systemImage: "checkmark.circle.fill")
                    }
                } header: {
                    Text("Included services")
                } footer: {
                    if catalog.isEmpty { Text("Add your services in Settings to pick them here.") }
                }
                if pricing != .proBono {
                    Section(pricing == .flat ? "Fixed fee" : "Rate per hour") {
                        TextField("Amount in dollars", text: $amount).keyboardType(.decimalPad)
                    }
                }
                if let problem { ProblemText(problem) }
            }
            .myInfo(model)
            .navigationTitle(agreement == nil ? "New Fee Agreement" : "Edit Fee Agreement")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: pricing) { suggestAmount() }
            .onChange(of: matterId) { old, new in title = Suggestion.next(title, was: heading(old), now: heading(new)) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(title.trimmed.isEmpty)
                }
            }
        }
    }

    private func heading(_ id: String?) -> String? { id.flatMap { model.records.matter($0)?.heading } }

    private func toggle(_ service: Service) {
        if let index = services.firstIndex(of: service.name) {
            services.remove(at: index)
        } else {
            services.append(service.name)
        }
        suggestAmount()
    }

    /// The catalog's prices added up, or the highest hourly rate. It can be changed.
    private func suggestAmount() {
        let chosen = catalog.filter { services.contains($0.name) }
        let cents =
            pricing == .flat
            ? chosen.filter { $0.pricing == .flat }.reduce(0) { $0 + $1.amountCents }
            : chosen.filter { $0.pricing == .hourly }.map(\.amountCents).max() ?? 0
        if cents > 0 { amount = Cents.plain(cents) }
    }

    private func save() {
        var cents: Int?
        if pricing != .proBono {
            guard let read = Cents.parse(amount), read > 0 else {
                problem = "Write the amount like 250 or 250.50. For free work, choose Pro bono."
                return
            }
            cents = read
        }
        let saved = model.save { records in
            records.save(
                try Engagement(
                    id: agreement?.id ?? model.newId(), taxpayerId: clientId, matterId: matterId, taxYear: agreement?.taxYear,
                    description: title.trimmed, services: services, pricingType: pricing,
                    committedAmountCents: pricing == .flat ? cents : nil,
                    hourlyRateCentsPerHour: pricing == .hourly ? cents : nil, status: agreement?.status ?? .active,
                    createdAt: agreement?.createdAt ?? model.today, acceptedAt: agreement?.acceptedAt))
        }
        if saved {
            dismiss()
        } else {
            problem = model.saveError
            model.saveError = nil
        }
    }
}
