// SPDX-License-Identifier: AGPL-3.0-only
//
// Opens the demo practice at one screen, for screenshots. Debug builds only,
// and only when started with `-AdvocatraDemo <screen>`. It uses files of its
// own in the temporary folder and never opens the real ones.
#if DEBUG
import AdvocatraCore
import AdvocatraForms
import AdvocatraStorage
import SwiftUI

enum Demo {
    enum Screen: String, Hashable {
        case home, roadmap, client, matter, form, letter, agreement, invoice, services
        case clientRoadmap = "client-roadmap"
        case entries, filled, guide
        /// Shown as sheets, to look at them. They are not in the store.
        case settings, about, tips, sources, backup, stops, study, education, course
        case myInfo = "my-info"
        case binder, contact, duties, concern, policies, policy, lookup, conflict
        case recoveryCode = "recovery-code"
        case dutyLetter = "duty-letter"
        case emailToSign = "email-to-sign"
        case authorize, caf, identity
        case signAndSend = "sign-and-send"
        case askByText = "ask-by-text"
        case binderPages = "binder-pages"
        case yourPractice = "your-practice"
        case matterRoadmap = "matter-roadmap"
        case everyStop = "every-stop"
        case newMatter = "new-matter"

        var isSheet: Bool { [.settings, .about, .tips, .sources, .backup, .newMatter, .stops, .matterRoadmap, .everyStop, .course, .myInfo, .contact, .concern, .conflict, .recoveryCode, .emailToSign, .authorize, .caf, .identity, .signAndSend, .askByText, .yourPractice].contains(self) }
    }

    static let screen = UserDefaults.standard.string(forKey: "AdvocatraDemo").flatMap(Screen.init(rawValue:))
    static var isOn: Bool { screen != nil }

    static let store: PracticeStore = {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("DemoPractice", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        return PracticeStore(directory: folder)
    }()

    @MainActor static func addPapers(to model: AppModel) throws {
        let form = try DemoPractice.authorization(signed: true)
        let letter = try DemoPractice.letter()
        let papers: [(Data?, String, CaseDocumentType)] = [
            (placeholder("a scanned driver license"), "Driver license", .identification),
            (placeholder("a scanned letter from the IRS"), "Exam letter", .notice),
            (
                LetterRenderer.pdf(
                    text: letter.text,
                    signers: [
                        LetterSigner(name: form.client.name, caption: "Client", mark: form.clientMark),
                        LetterSigner(
                            name: DemoPractice.practice.name, caption: DemoPractice.practice.firmName,
                            mark: form.practitionerMark),
                    ]), "Engagement letter, signed 01/05/2027", .engagementLetter
            ),
            (
                Bundle.main.url(forResource: form.kind.blankName, withExtension: "pdf")
                    .flatMap { FormRenderer.pdf(form, blank: $0) },
                "Form 2848, signed 01/05/2027", .authorization
            ),
        ]
        for (pdf, title, type) in papers {
            guard let pdf else { throw CaseValidationError.invalidField("demo", "could not draw \(title)") }
            model.addDocument(
                pdf: pdf, title: title, type: type, clientId: DemoPractice.featuredClientId,
                matterId: type == .identification ? nil : DemoPractice.featuredMatterId, taxYear: nil)
        }
    }

    static let formDraftId = "demo-form"

    /// A payment plan request for the first client in collection.
    @MainActor static func addForm(to model: AppModel) throws {
        guard let matter = model.records.matters.first(where: { $0.category == .collection }),
            let client = model.records.taxpayer(matter.taxpayerId), let map = FormCatalog.form("f9465")?.map()
        else { throw CaseValidationError.invalidField("demo", "no form to begin") }
        let facts = FormFacts(client: client, matter: matter, practice: model.records.practice)
        model.save {
            $0.answer("collection-plan", true, matterId: matter.id)
            $0.answer("collection-periodic", false, matterId: matter.id)
            $0.save(
                FormDraft(
                    id: formDraftId, taxpayerId: client.id, matterId: matter.id, form: map.id, revision: map.revision,
                    values: map.prefilled(facts), changedAt: model.timestamp))
        }
    }

    @MainActor static func addPolicies(to model: AppModel) {
        guard screen == .policies || screen == .policy || Rehearsal.isOn else { return }
        model.save { $0.policies = DemoPractice.policies(for: $0.practice) }
        for kind in [PolicyKind.privacy, .conflicts] {
            if let pdf = PolicyPaper.pdf(kind, model: model) { _ = model.adopt(kind, pdf: pdf, title: kind.title, missing: []) }
        }
    }

    @MainActor static func addCertificate(to model: AppModel) {
        guard let course = model.records.education?.newestCourses.first else { return }
        _ = model.save(course, certificate: placeholder("a certificate of completion"))
    }

    static func placeholder(_ what: String) -> Data? {
        LetterRenderer.pdf(text: "Demo document. It stands for \(what).", signers: [])
    }

    /// Tells the screenshot script that the screen is up.
    static func markReady() {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? Data().write(to: folder.appendingPathComponent("demo-ready"))
    }
}

/// The app at the size of another iPad, or of one on its side, such as `-AdvocatraDemoCanvas 744x1133`. It is drawn
/// to fit the window, because a simulator cannot be turned from a script. Sheets keep to the real window.
struct DemoCanvas: ViewModifier {
    private static let size: CGSize? = {
        let numbers = (UserDefaults.standard.string(forKey: "AdvocatraDemoCanvas") ?? "").split(separator: "x").compactMap { Double($0) }
        return numbers.count == 2 ? CGSize(width: numbers[0], height: numbers[1]) : nil
    }()

    func body(content: Content) -> some View {
        if let size = Self.size {
            GeometryReader { window in
                content.frame(width: size.width, height: size.height)
                    .scaleEffect(min(window.size.width / size.width, window.size.height / size.height), anchor: .topLeading)
            }
        } else {
            content
        }
    }
}

extension View {
    func demoScreen(model: AppModel, path: Binding<NavigationPath>) -> some View {
        modifier(DemoScreens(model: model, path: path))
    }
}

private struct DemoScreens: ViewModifier {
    let model: AppModel
    @Binding var path: NavigationPath
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: Demo.Screen.self) { DemoDestination(model: model, screen: $0) }
            .sheet(isPresented: $isShown) {
                Group {
                    switch Demo.screen {
                    case .settings: SettingsView(model: model)
                    case .about: NavigationStack { Form { MakerSection() } }
                    case .tips: NavigationStack { TipJarView() }
                    case .authorize: AuthorizationGuide(model: model, clientId: DemoPractice.featuredClientId) { _ in }
                    case .yourPractice: NavigationStack { PracticeForm(model: model) }
                    case .caf: NavigationStack { CAFNumberGuide(model: model) }
                    case .identity: IdentityCheckView(model: model, clientId: DemoPractice.featuredClientId)
                    case .signAndSend: SignAndSendView(model: model, clientId: DemoPractice.featuredClientId, matterId: "walter-exam", form: "f12203", pdf: Data())
                    case .askByText: AskByTextView(model: model, clientId: DemoPractice.featuredClientId)
                    case .emailToSign:
                        EmailToSignView(
                            model: model, clientId: DemoPractice.featuredClientId, paper: "Form 2848", signer: "Walter Hensley", pdf: Data(),
                            hasTaxNumber: true, lacksHisSignature: false, sent: {})
                    case .backup: NavigationStack { BackupView(model: model) }
                    case .stops: NavigationStack { StopsView(category: .collection, current: "submitted") { _ in } }
                    case .matterRoadmap:
                        NavigationStack {
                            List {
                                if let matter = model.records.matter("walter-exam") { RoadmapSection(model: model, matter: matter) { _ in } }
                            }
                        }
                    case .everyStop:
                        NavigationStack { ClientRoadmapView(model: model, clientId: "tomas", everyStop: true) }
                    case .course: CourseForm(model: model, course: model.records.education?.newestCourses.first)
                    case .myInfo: MyInfoView(model: model)
                    case .recoveryCode: RecoveryCodeView(model: model, code: RecoveryCode(random: Data(count: 15)), isConfirming: true)
                    case .conflict: ConflictCheckView(model: model, clientId: DemoPractice.featuredClientId, isAboutSpouses: false) {}
                    case .concern:
                        ConcernForm(
                            model: model, clientId: DemoPractice.featuredClientId, matterId: DemoPractice.featuredMatterId,
                            concern: model.records.concern("concern1"))
                    case .contact:
                        ContactForm(
                            model: model, clientId: DemoPractice.featuredClientId, matterId: DemoPractice.featuredMatterId,
                            contact: model.records.correspondence(matterId: DemoPractice.featuredMatterId).first { !$0.asked.isEmpty })
                    case .sources: NavigationStack { ClientSourcesView(model: model) }
                    default: MatterForm(model: model, clientId: DemoPractice.featuredClientId, matter: nil)
                    }
                }
                .presentationSizing(.page)
            }
            .task {
                guard let screen = Demo.screen else { return }
                switch screen {
                case .home: break
                case _ where screen.isSheet: isShown = true
                case .client: path.append(ClientRoute(id: DemoPractice.featuredClientId))
                case .education: path.append(HomeRoute.education)
                case .study: path.append(ClientRoute(id: "study"))
                case .matter: path.append(MatterRoute(id: DemoPractice.featuredMatterId))
                default: path.append(screen)
                }
                // Long enough for the push and for PDFKit to draw a page.
                try? await Task.sleep(for: .seconds(4))
                Demo.markReady()
            }
    }
}

private struct DemoDutyLetter: View {
    let model: AppModel

    var body: some View {
        if let concern = model.records.concern("concern1"), let client = model.records.taxpayer(concern.taxpayerId) {
            ConcernLetterView(
                model: model,
                letter: ConcernLetter(
                    concern: concern, client: client, practice: model.records.practice,
                    matter: concern.matterId.flatMap(model.records.matter)?.heading, day: model.today),
                matterId: concern.matterId) { _ in }
        }
    }
}

private struct DemoBinder: View {
    let model: AppModel
    @State private var pdf: Data?

    var body: some View {
        Group { if let pdf { PDFPreview(data: pdf) } else { ProgressView() } }
            .task {
                let options = BinderOptions(audience: .outside, matterId: nil)
                pdf = await model.makeBinder(clientId: DemoPractice.featuredClientId, options: options)?.pdf
            }
    }
}

private struct DemoDestination: View {
    let model: AppModel
    let screen: Demo.Screen

    var body: some View {
        switch screen {
        case .roadmap: PracticeRoadmapView(model: model)
        case .clientRoadmap: ClientRoadmapView(model: model, clientId: DemoPractice.featuredClientId)
        case .form: paper(.authorization)
        case .letter: paper(.engagementLetter)
        case .agreement: AgreementView(model: model, agreementId: DemoPractice.featuredAgreementId)
        case .invoice: InvoiceView(model: model, invoiceId: DemoPractice.featuredInvoiceId)
        case .services: ServicesView(model: model)
        case .dutyLetter: DemoDutyLetter(model: model)
        case .lookup: LookUpView(query: "welch v. helvering")
        case .policies: PoliciesView(model: model)
        case .policy: PolicyView(model: model, kind: .wisp)
        case .duties: Circular230View(model: model)
        case .binder: BinderView(model: model, clientId: DemoPractice.featuredClientId, matterId: nil)
        case .binderPages: DemoBinder(model: model)
        case .entries: FormEditorView(model: model, draftId: Demo.formDraftId)
        case .guide: MatterView(model: model, matterId: "tomas-ia")
        case .filled: FormEditorView(model: model, draftId: Demo.formDraftId, shows: .page)
        case .home, .client, .matter, .settings, .about, .tips, .emailToSign, .authorize, .caf, .identity, .signAndSend, .askByText, .sources, .backup, .newMatter, .stops, .matterRoadmap, .everyStop, .study, .education, .course,
            .myInfo, .contact, .concern, .conflict, .recoveryCode, .yourPractice:
            EmptyView()
        }
    }

    @ViewBuilder private func paper(_ type: CaseDocumentType) -> some View {
        if let document = model.records.documents(taxpayerId: DemoPractice.featuredClientId).first(where: {
            $0.type == type
        }) {
            DocumentView(model: model, document: document)
        }
    }
}
#endif
