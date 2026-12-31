// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

struct ClientView: View {
    let model: AppModel
    let clientId: String
    @State private var editing = false
    @State private var addingMatter = false
    @State private var confirmingDelete = false
    @State private var showsNumbers = false
    @State private var writingLetter = false
    @State private var addingAgreement = false
    @State private var authorization: AuthorizationKind?
    @State private var authorizing = false
    @State private var checkingIdentity = false
    /// Opened once the guide is gone: two sheets cannot change places at the same time.
    @State private var nextForm: AuthorizationKind?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let client = model.records.taxpayer(clientId) {
            ListColumns {
                if client.isStudy {
                    Section {
                        Label("Study client", systemImage: "graduationcap").foregroundStyle(RoadmapLine.appeals.color)
                    } footer: {
                        Text("Invented, for practice. Not in your deadlines, the practice roadmap or billing.")
                    }
                }
                onboarding
                matters
                if !client.isStudy { billing }
                paperwork
            } trailing: {
                ConcernsSection(model: model, clientId: clientId, matterId: nil)
                ContactLogSection(model: model, clientId: clientId, matterId: nil)
                DocumentsSection(model: model, clientId: clientId, matterId: nil)
                if Self.hasDetails(client) { details(client) }
                if let notes = client.notes, !notes.isEmpty {
                    Section("Notes") { SourceText(notes).textSelection(.enabled) }
                }
                Section {
                    Button("Delete Client", role: .destructive) { confirmingDelete = true }
                }
            }
            .myInfo(model)
            .navigationTitle(client.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .client(clientId)) }
                ToolbarItem(placement: .primaryAction) { Button("Edit") { editing = true } }
            }
            .sheet(isPresented: $editing) { ClientForm(model: model, client: client).presentationSizing(.page) }
            .sheet(isPresented: $addingAgreement) {
                AgreementForm(model: model, clientId: clientId, agreement: nil).presentationSizing(.page)
            }
            .sheet(isPresented: $writingLetter) { LetterForm(model: model, client: client).presentationSizing(.page) }
            .sheet(isPresented: $checkingIdentity) { IdentityCheckView(model: model, clientId: clientId).presentationSizing(.page) }
            .sheet(isPresented: $authorizing) {
                authorization = nextForm
                nextForm = nil
            } content: {
                AuthorizationGuide(model: model, clientId: clientId) { nextForm = $0 }.presentationSizing(.page)
            }
            .sheet(item: $authorization) {
                AuthorizationFormView(model: model, client: client, kind: $0).presentationSizing(.page)
            }
            .sheet(isPresented: $addingMatter) {
                MatterForm(model: model, clientId: clientId, matter: nil).presentationSizing(.page)
            }
            .confirmationDialog(
                "Delete \(client.name)?", isPresented: $confirmingDelete, titleVisibility: .visible
            ) {
                Button("Delete Client and Everything Filed Under Them", role: .destructive) {
                    if model.save({ $0.deleteClient(clientId) }) { dismiss() }
                }
            } message: {
                Text(keepWarning + "Their matters, tasks, documents, calls and concerns go too. This cannot be undone. Backups made before still hold them.")
            }
        } else {
            ContentUnavailableView("This client was deleted", systemImage: "person.slash")
        }
    }

    /// 10.29(c) of Circular 230.
    private var keepWarning: String {
        switch Circular230.keepUntil(clientId: clientId, in: model.records) {
        case .whileOpen: "Written consents to a conflict of interest must be kept for 36 months after the work has ended. "
        case let .day(day) where day >= model.today: "Written consents to a conflict of interest must be kept until \(DayText.text(day)). "
        default: ""
        }
    }

    @ViewBuilder private var onboarding: some View {
        let steps = Onboarding.steps(for: clientId, in: model.records)
        if !steps.allSatisfy(\.isDone) {
            Section("Before you start") {
                ForEach(steps) { step in
                    let label = Label(step.kind.rawValue, systemImage: step.isDone ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(step.isDone ? Color.quiet : .primary)
                        .accessibilityValue(step.isDone ? "Done" : "To do")
                    if step.isDone {
                        label
                    } else {
                        Button { begin(step.kind) } label: { label }
                    }
                }
            }
        }
    }

    private func begin(_ step: Onboarding.Kind) {
        switch step {
        case .details: editing = true
        case .matter: addingMatter = true
        case .letter: writingLetter = true
        case .authorization: authorizing = true
        case .identification: checkingIdentity = true
        }
    }

    private var billing: some View {
        Section("Fees") {
            let owed = model.records.outstandingCents(taxpayerId: clientId)
            if owed > 0 { LabeledContent("Owes you", value: Cents.text(owed)) }
            ForEach(model.records.engagements(taxpayerId: clientId)) { agreement in
                NavigationLink {
                    AgreementView(model: model, agreementId: agreement.id)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(agreement.description)
                        Text(Self.terms(agreement)).font(.footnote).foregroundStyle(Color.quiet)
                    }
                }
            }
            Button("New Fee Agreement", systemImage: "plus") { addingAgreement = true }
        }
    }

    private static func terms(_ agreement: Engagement) -> String {
        switch agreement.pricingType {
        case .flat: "Fixed, \(Cents.text(agreement.committedAmountCents ?? 0))"
        case .hourly: "\(Cents.text(agreement.hourlyRateCentsPerHour ?? 0)) per hour"
        case .proBono: "Pro bono"
        case .retainer: "Retainer"
        }
    }

    private var paperwork: some View {
        Section("Letters and forms") {
            Button("Engagement Letter", systemImage: "signature") { writingLetter = true }
            Button("Client Authorization", systemImage: "person.badge.key") { authorizing = true }
            ForEach(AuthorizationKind.allCases) { kind in
                Button("\(kind.rawValue), \(kind.title)", systemImage: "doc.text") { authorization = kind }
            }
        }
    }

    private var matters: some View {
        Section {
            ForEach(model.records.matters(taxpayerId: clientId)) { matter in
                NavigationLink(value: MatterRoute(id: matter.id)) {
                    VStack(alignment: .leading, spacing: 6) {
                        StandingLabel(matter: matter)
                        if matter.status != .closed { MatterTrack(matter: matter) }
                    }
                }
            }
            if model.records.matters(taxpayerId: clientId).contains(where: { $0.status != .closed }) {
                NavigationLink { ClientRoadmapView(model: model, clientId: clientId) } label: {
                    Label("Whole Roadmap", systemImage: "map")
                }
            }
            Button("New Matter", systemImage: "plus") { addingMatter = true }
        } header: {
            Text("Matters and roadmap")
        } footer: {
            if model.records.matters(taxpayerId: clientId).isEmpty {
                Text(
                    "A matter is what you help them with, such as a collection case for 2019-2022 or a return. It holds the "
                        + "tax years and puts the client on the roadmap.")
            }
        }
    }

    /// An empty section would be a heading over nothing.
    private static func hasDetails(_ client: Taxpayer) -> Bool {
        client.taxpayerIdNumber != nil || client.employerIdNumber != nil || client.sourceId != nil || client.birthDate != nil
            || client.spouse != nil || !client.phones.isEmpty || !client.emails.isEmpty || client.address?.isEmpty == false
    }

    @ViewBuilder private func details(_ client: Taxpayer) -> some View {
        Section("Details") {
            if let number = client.taxpayerIdNumber.flatMap({ TaxIdentifier($0, for: client.type) }) {
                numberRow(number)
            }
            if let number = client.employerIdNumber.flatMap({ TaxIdentifier($0, for: .business) }) {
                numberRow(number)
            }
            if let source = model.records.source(of: clientId) { LabeledContent("Source", value: source.name) }
            if let born = client.birthDate { LabeledContent("Date of birth", value: CaseDay.american(born)) }
            if let spouse = client.spouse {
                LabeledContent("Spouse", value: spouse.name)
                if let number = spouse.taxpayerIdNumber.flatMap({ TaxIdentifier($0, for: .individual) }) {
                    numberRow(number, of: "Spouse's ")
                }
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

    private func numberRow(_ number: TaxIdentifier, of whom: String = "") -> some View {
        Button {
            showsNumbers.toggle()
        } label: {
            LabeledContent(whom + number.kind.rawValue) {
                Text(showsNumbers ? number.formatted : number.masked).monospacedDigit()
            }
        }
        .foregroundStyle(.primary)
        .accessibilityHint(showsNumbers ? "Hides the number" : "Shows the number")
    }
}
