// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI

/// In Settings: connects Claude, OpenAI or Gemini with the owner's own key.
struct AssistantSettingsView: View {
    @State private var model = AssistantModel()
    @State private var service = AssistantService.claude
    @State private var key = ""

    var body: some View {
        Form {
            if let connected = model.service, let version = model.version {
                Section {
                    LabeledContent("Connected", value: connected.name)
                    Picker("Model", selection: Binding(get: { version }, set: { model.choose($0) })) {
                        ForEach(model.versions) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.navigationLink)
                } footer: {
                    Text(
                        "Open a matter and tap Ask an Assistant. You see what is sent before you send it. "
                            + "\(connected.company) charges your account there.")
                }
                if let warning = connected.warning {
                    Section { Label(warning, systemImage: "exclamationmark.triangle").font(.subheadline) }
                }
                Section {
                    Button("Disconnect", role: .destructive) { model.disconnect() }
                } footer: {
                    Text("This deletes the key from this device. To make it invalid, delete it at \(connected.name) too.")
                }
            } else {
                Section {
                    Picker("Service", selection: $service) {
                        ForEach(AssistantService.allCases) { Text($0.name).tag($0) }
                    }
                    Link("Get a Key from \(service.name)", destination: service.keyPage)
                } footer: {
                    Text(
                        "An assistant can suggest what to do next on a matter. Everything else works without one, and nothing "
                            + "is sent until you ask. You need an API key and credit there, which is separate from a "
                            + "ChatGPT, Claude or Gemini subscription.")
                }
                if let warning = service.warning {
                    Section { Label(warning, systemImage: "exclamationmark.triangle").font(.subheadline) }
                }
                Section {
                    SecureField("API key", text: $key)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        Task {
                            await model.connect(service, key: key)
                            if model.service != nil { key = "" }
                        }
                    } label: {
                        if model.isWorking { ProgressView() } else { Text("Connect") }
                    }
                    .disabled(key.isEmpty || model.isWorking)
                } footer: {
                    Text(
                        "The key stays in this device's Keychain, is in no backup, and goes only to \(service.company). "
                            + "Connecting sends nothing about a client.")
                }
            }
            if let problem = model.problem { ProblemText(problem) }
        }
        .navigationTitle("Assistant")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// On a matter: a question, exactly what goes out with it, and the answer.
struct AskAssistantView: View {
    let model: AppModel
    let matterId: String
    @State private var assistant = AssistantModel()
    @State private var question = MatterBrief.suggestions[0]
    @State private var includesNotes = false
    @State private var answer: MatterAnswer?
    @State private var added: Set<String> = []
    @State private var asking: Task<Void, Never>?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if let service = assistant.service {
                    ask(service)
                } else {
                    Section {
                        NavigationLink("Connect an Assistant") { AssistantSettingsView() }
                    } footer: {
                        Text("With your own key from Claude, OpenAI or Gemini. Advocatra has no assistant of its own.")
                    }
                }
            }
            .myInfo(model)
            .navigationTitle("Ask About This Matter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            // Back from connecting one.
            .onAppear { if assistant.service == nil { assistant = AssistantModel() } }
            .onDisappear { if answer == nil, assistant.service != nil { asking?.cancel() } }
        }
    }

    @ViewBuilder private func ask(_ service: AssistantService) -> some View {
        let brief = MatterBrief.text(
            matterId: matterId, question: question, includesNotes: includesNotes, in: model.records, today: model.today)
        Section {
            TextField("Your question", text: $question, axis: .vertical).lineLimit(1...6)
            Menu("Suggestions") {
                ForEach(MatterBrief.suggestions, id: \.self) { text in Button(text) { question = text } }
            }
            Toggle("Include tasks, notes, calls and letters", isOn: $includesNotes)
        }
        if let answer {
            Section {
                SourceText(answer.answer).textSelection(.enabled)
            } header: {
                Text("Answer from \(service.name)")
            } footer: {
                Text("It can be wrong. Check every rule and form before you rely on it, and take deadlines from the letter.")
            }
            if !answer.tasks.isEmpty {
                Section("Suggested tasks") {
                    ForEach(answer.tasks, id: \.self) { task in
                        Button { add(task) } label: {
                            Label(task, systemImage: added.contains(task) ? "checkmark.circle.fill" : "plus.circle")
                        }
                        .disabled(added.contains(task))
                        .accessibilityHint("Adds it to the matter")
                    }
                }
            }
        }
        if let problem = assistant.problem { ProblemText(problem) }
        if let brief {
            Section {
                Button {
                    asking = Task {
                        added = []
                        answer = await assistant.ask(brief)
                    }
                } label: {
                    if assistant.isWorking {
                        HStack {
                            Text("Waiting for \(service.name)")
                            Spacer()
                            ProgressView()
                        }
                    } else {
                        Text("Send to \(service.company)")
                    }
                }
                .disabled(question.trimmed.isEmpty || assistant.isWorking)
            } footer: {
                // 26 CFR 301.7216-1(b)(3)(i), 301.7216-2 and 301.7216-3(a); Rev. Proc. 2013-14 for clients with a Form 1040. Read on 2027-01-01.
                SourceText(
                    "Names, numbers and addresses that Advocatra knows are taken out. Read the text below: details can still "
                        + "show whose case it is. Taking out names does not change what it is. What you learned to prepare a return is tax return "
                        + "information (26 CFR 301.7216-1), and a preparer needs the client's signed consent before giving it to another company, unless "
                        + "an exception in 26 CFR 301.7216-2 applies. For a Form 1040, the consent has to be worded as in Rev. Proc. 2013-14. Advocatra "
                        + "cannot decide this for you.")
            }
            Section("Exactly what is sent") {
                Text(brief).font(.footnote.monospaced()).textSelection(.enabled)
            }
        }
    }

    private func add(_ title: String) {
        let saved = model.save {
            $0.save(try CaseTask(id: model.newId(), matterId: matterId, title: title, dueDate: nil, status: .open))
        }
        if saved { added.insert(title) }
    }
}
