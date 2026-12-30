// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

struct SettingsView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Practice") {
                    NavigationLink("Your Details") { PracticeForm(model: model) }
                    NavigationLink("Engagement Letter Text") { LetterTemplateForm(model: model) }
                    NavigationLink("Firm Policies") { PoliciesView(model: model) }
                    NavigationLink("Services and Fees") { ServicesView(model: model) }
                    NavigationLink("Client Sources") { ClientSourcesView(model: model) }
                    NavigationLink("Continuing Education") { EducationView(model: model) }
                    NavigationLink("Assistant") { AssistantSettingsView() }
                    NavigationLink("Export for Saldima") { LedgerExportView(model: model) }
                }
                RemindersSection(model: model)
                Section("Backup") {
                    NavigationLink { BackupView(model: model) } label: {
                        LabeledContent("Backup", value: model.lastBackup.map(DayText.text) ?? "Never")
                    }
                }
                SecuritySection(model: model)
                MakerSection()
                Section {
                    NavigationLink("Tip Jar") { TipJarView() }
                    LabeledContent("Version", value: Self.version)
                    // App Review Guideline 5.1.1(i): the policy has to be easy to find in the app.
                    Link("Privacy Policy", destination: URL(string: "https://johnarleyburns.github.io/advocatra-ios/privacy.html")!)
                    Link("Terms", destination: URL(string: "https://johnarleyburns.github.io/advocatra-ios/terms.html")!)
                    Link("Support", destination: URL(string: "https://johnarleyburns.github.io/advocatra-ios/support.html")!)
                    Link("Source Code", destination: URL(string: "https://github.com/johnarleyburns/advocatra-ios")!)
                } header: {
                    Text("About")
                } footer: {
                    Text("Advocatra never files anything or sends anything to the IRS, and is not affiliated with it.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { HelpButton(model: model, topic: .settings) } }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }

    private static var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] ?? "") (\(info?["CFBundleVersion"] ?? ""))"
    }
}

/// The calling card of whoever made the app.
struct MakerSection: View {
    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text(Maker.name).font(.headline)
                Text(Maker.credential).font(.subheadline)
                Text(Maker.place).font(.subheadline).foregroundStyle(Color.quiet)
            }
            .accessibilityElement(children: .combine)
            Text(Maker.services)
            Text(Maker.invitation)
            Link(destination: URL(string: Maker.emailLink)!) { Label(Maker.email, systemImage: "envelope") }
                .accessibilityLabel("Write to \(Maker.email)")
            Link(destination: URL(string: Maker.website)!) { Label("parso.guru", systemImage: "safari") }
                .accessibilityLabel("Website of \(Maker.name)")
        } header: {
            Text("Who Makes Advocatra")
        } footer: {
            Text(Maker.caution)
        }
    }
}

/// The lock of the app itself. The files are encrypted by iOS either way.
private struct SecuritySection: View {
    let model: AppModel

    var body: some View {
        Section {
            Toggle(
                "Lock with Face ID or Passcode",
                isOn: Binding(get: { model.hasAppLock }, set: { on in Task { await model.setAppLock(on) } }))
        } header: {
            Text("Security")
        } footer: {
            Text(
                "iOS encrypts your files and keeps them closed while the device is locked. This also asks who you are when you "
                    + "open Advocatra, or come back after 2 minutes.")
        }
    }
}
