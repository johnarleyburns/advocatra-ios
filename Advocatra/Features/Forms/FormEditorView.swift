// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import AdvocatraViews
import SwiftUI

/// Any official form: its entries as a list, and the page they go on.
/// Nothing is added up. Every total is typed in.
struct FormEditorView: View {
    let model: AppModel
    @State private var draftId: String?
    /// Set when the form is begun as this screen opens.
    private let starting: (form: FormInfo, matterId: String)?
    @State private var map: FormMap?
    @State private var values: [String: String] = [:]
    @State private var shows = Side.entries
    @State private var search = ""
    @State private var result: FormFiller.Result?
    @State private var notice: String?
    @State private var isHandling = false
    @State private var width: CGFloat = 0
    @FocusState private var focus: String?
    /// The client list was put away for this screen, and comes back after it.
    @State private var hidList = false
    @State private var hasMadeRoom = false
    @Environment(\.clientList) private var clientList
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Side: String, CaseIterable {
        case entries = "Entries"
        case page = "Form"
    }

    /// Entries that belong under one heading.
    private struct Block: Identifiable {
        let id: Int
        let title: String
        var fields: [FormField]
    }

    init(model: AppModel, draftId: String, shows: Side = .entries) {
        self.model = model
        starting = nil
        _draftId = State(initialValue: draftId)
        _shows = State(initialValue: shows)
    }

    init(model: AppModel, starting form: FormInfo, matterId: String) {
        self.model = model
        starting = (form, matterId)
        _draftId = State(initialValue: nil)
        _shows = State(initialValue: .entries)
    }

    /// Room for the entries and the page at once.
    private var isWide: Bool { width >= Self.wide }
    private static let wide: CGFloat = 740
    private var showsPage: Bool { isWide || shows == .page }

    private var draft: FormDraft? { draftId.flatMap { model.records.form($0) } }
    private var info: FormInfo? { draft.flatMap { FormCatalog.form($0.form) } }

    var body: some View {
        Group {
            if let map, let info {
                HStack(spacing: 0) {
                    if isWide || shows == .entries {
                        entries(map, info).frame(maxWidth: isWide ? min(400, width * 0.42) : .infinity)
                    }
                    if showsPage {
                        if let result {
                            PDFPreview(data: result.pdf)
                        } else {
                            ContentUnavailableView("The form could not be made", systemImage: "doc")
                        }
                    }
                }
            } else {
                ContentUnavailableView("This form could not be opened", systemImage: "doc")
            }
        }
        .safeAreaBar(edge: .top, spacing: 0) {
            if !isWide {
                Picker("Show", selection: $shows) {
                    ForEach(Side.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
            self.width = width
            makeRoom()
        }
        .myInfo(model)
        .navigationTitle(info?.name ?? "Form")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { HelpButton(model: model, topic: .form) }
            if let result, let info, showsPage {
                ToolbarItem(placement: .primaryAction) { SharePDFButton(pdf: result.pdf, name: info.name) }
                ToolbarItem(placement: .bottomBar) { Button("Save to Documents") { file(result.pdf, info) } }
                ToolbarItem(placement: .bottomBar) { Button("Sign and Send") { isHandling = true } }
            }
        }
        .alert(notice ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK") {}
        }
        .sheet(isPresented: $isHandling) {
            if let draft {
                SignAndSendView(model: model, clientId: draft.taxpayerId, matterId: draft.matterId, form: draft.form, pdf: result?.pdf)
                    .presentationSizing(.page)
            }
        }
        .onAppear(perform: load)
        .onChange(of: shows) {
            focus = nil
            save()
            make(map, info)
        }
        .onChange(of: focus) {
            save()
            // Beside the entries, the page follows as soon as one is finished.
            if isWide { make(map, info) }
        }
        .onChange(of: scenePhase) { save() }
        .onDisappear {
            save()
            if hidList, clientList?.wrappedValue == .detailOnly { clientList?.wrappedValue = .all }
        }
    }

    /// An upright iPad has room for the entries and the page once the client list is away. It is done one time,
    /// so whoever brings the list back keeps it.
    private func makeRoom() {
        guard !hasMadeRoom, width > 0, let clientList else { return }
        // The first width can be that of the whole screen, so having room now settles nothing.
        guard !isWide, clientList.wrappedValue != .detailOnly else { return }
        hasMadeRoom = true
        hidList = true
        // After this layout pass, which would undo it.
        Task { withAnimation(reduceMotion ? nil : .default) { clientList.wrappedValue = .detailOnly } }
    }

    private func entries(_ map: FormMap, _ info: FormInfo) -> some View {
        List {
            Section {
                Text(info.title).font(.headline)
                LabeledContent("Revision", value: map.revision)
                if let draft, draft.revision != map.revision {
                    Label(
                        "Begun on the \(draft.revision) revision. Check every entry.", systemImage: "exclamationmark.triangle")
                }
                ForEach(crowded(map)) { field in
                    Label("Too long for its box: \(field.label)", systemImage: "exclamationmark.triangle")
                }
            } footer: {
                Text("Advocatra adds nothing up and sends nothing. Tap Sign and Send on the form's page to see who signs, how, and where it goes.")
            }
            Section {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(Color.quiet).accessibilityHidden(true)
                    TextField("Find an entry", text: $search).autocorrectionDisabled()
                    if !search.isEmpty {
                        Button("Clear", systemImage: "xmark.circle.fill") { search = "" }
                            .labelStyle(.iconOnly).buttonStyle(.borderless).foregroundStyle(Color.quiet)
                    }
                }
            }
            ForEach(blocks(map)) { block in
                Section(block.title) {
                    ForEach(block.fields) { field in row(field, map) }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func crowded(_ map: FormMap) -> [FormField] {
        map.fields.filter { result?.crowded.contains($0.id) == true }
    }

    private func blocks(_ map: FormMap) -> [Block] {
        let words = search.lowercased().split(whereSeparator: \.isWhitespace)
        var blocks: [Block] = []
        for field in map.fields {
            let text = "\(field.label) \(field.heading ?? "")".lowercased()
            guard words.allSatisfy({ text.contains($0) }), let page = field.boxes.first?.page else { continue }
            let title = "Page \(page + 1)" + (field.heading.map { ". \($0)" } ?? "")
            if blocks.last?.title == title {
                blocks[blocks.count - 1].fields.append(field)
            } else {
                blocks.append(Block(id: blocks.count, title: title, fields: [field]))
            }
        }
        return blocks
    }

    @ViewBuilder private func row(_ field: FormField, _ map: FormMap) -> some View {
        switch field.kind {
        case .check:
            Toggle(
                field.label,
                isOn: Binding(
                    get: { values[field.id] != nil },
                    set: {
                        map.set(field.id, $0 ? "1" : "", in: &values)
                        save()
                        if isWide { make(map, info) }
                    }))
        case .choice:
            Picker(field.label, selection: binding(field, map)) {
                Text("None").tag("")
                ForEach(field.options ?? [], id: \.self) { Text($0).tag($0) }
            }
        case .text:
            VStack(alignment: .leading, spacing: 4) {
                Text(field.label).font(.footnote).foregroundStyle(Color.quiet)
                TextField("Empty", text: binding(field, map), axis: field.lines == true ? .vertical : .horizontal)
                    .focused($focus, equals: field.id)
                    .autocorrectionDisabled()
                    .accessibilityLabel(field.label)
                if let max = field.max, let count = values[field.id]?.count, count > max {
                    ProblemText("The form has room for \(max) characters.").font(.footnote)
                }
            }
        }
    }

    private func binding(_ field: FormField, _ map: FormMap) -> Binding<String> {
        Binding(get: { values[field.id] ?? "" }, set: { map.set(field.id, $0, in: &values) })
    }

    private func load() {
        guard map == nil else { return }
        if draftId == nil, let starting { draftId = model.startForm(starting.form, matterId: starting.matterId) }
        guard let draft = draftId.flatMap({ model.records.form($0) }), let info = FormCatalog.form(draft.form) else { return }
        values = draft.values
        map = info.map()
        make(map, info)
    }

    private func make(_ map: FormMap?, _ info: FormInfo?) {
        guard let map, let info, let blank = info.blank else { return }
        result = FormFiller.fill(map, values: values, title: info.name, blank: blank)
    }

    private func save() {
        guard map != nil, var draft, draft.values != values else { return }
        draft.values = values
        draft.changedAt = model.timestamp
        model.save { $0.save(draft) }
    }

    private func file(_ pdf: Data, _ info: FormInfo) {
        guard let draft else { return }
        let filed = model.addDocument(
            pdf: pdf, title: "\(info.name), prepared \(CaseDay.american(model.today))", type: .form, clientId: draft.taxpayerId,
            matterId: draft.matterId, taxYear: nil)
        notice = filed ? "Saved to the client's documents." : model.saveError
        model.saveError = nil
    }
}
