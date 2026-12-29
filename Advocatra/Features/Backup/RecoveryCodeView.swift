// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraForms
import AdvocatraStorage
import SwiftUI

/// The code that opens the backups: to print, and to show that it was saved.
struct RecoveryCodeView: View {
    let model: AppModel
    let code: RecoveryCode
    /// Shown again later, it only has to be read.
    let isConfirming: Bool
    @State private var typed = ""
    @State private var isSaving = false
    @Environment(\.dismiss) private var dismiss

    private var matches: Bool {
        let last = String(code.text.dropLast(5)) + typed.filter { $0.isLetter || $0.isNumber }
        return RecoveryCode(typed: last) == code
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    // On one line if it fits, and never broken inside a group.
                    ViewThatFits(in: .horizontal) {
                        Text(code.text).lineLimit(1).fixedSize()
                        Text(code.text).font(.headline.monospaced()).lineLimit(1).fixedSize()
                        Text(code.text.replacingOccurrences(of: "-", with: "-\n"))
                    }
                    .font(.title2.monospaced().weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .center).padding(.vertical, 8).textSelection(.enabled)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(code.text.map(String.init).joined(separator: " "))
                    if let pdf = Self.pdf(code) { SharePDFButton(pdf: pdf, name: "Advocatra recovery code") }
                } footer: {
                    Text(
                        "This opens your backups on any device. Print it, or put it into a password manager. Keep it apart from this device and "
                            + "from the backups. Nobody can make it again for you, and neither can we.")
                }
                Section {
                    Text("iCloud Keychain also keeps it, if you use it. A new iPhone or iPad on your Apple Account then opens your backups by itself.")
                        .font(.subheadline)
                }
                if isConfirming {
                    Section {
                        TextField("The last 5 characters", text: $typed)
                            .textInputAutocapitalization(.characters).autocorrectionDisabled().font(.body.monospaced())
                        Button {
                            isSaving = true
                            Task {
                                if await model.codeWasSaved(code) { dismiss() }
                                isSaving = false
                            }
                        } label: {
                            if isSaving { ProgressView() } else { Text("I Saved It") }
                        }
                        .disabled(!matches || isSaving)
                    } header: {
                        Text("Show that you have it")
                    } footer: {
                        Text("Type them from your copy, not from this screen.")
                    }
                }
            }
            .navigationTitle("Recovery Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(isConfirming ? "Later" : "Done") { dismiss() }.disabled(isSaving) } }
        }
    }

    private static func pdf(_ code: RecoveryCode) -> Data? {
        LetterRenderer.pdf(
            text: """
                # Advocatra recovery code

                \(code.text)

                This code opens the backups of Advocatra. Whoever has it and a backup can read every client file, so keep it in a safe \
                place, apart from the device and from the backups.

                # On a new iPhone or iPad
                Install Advocatra, tap Restore from a Backup, and choose the file. If it asks, type this code.

                # Without Advocatra
                A backup is a ZIP file, locked in the public age format (age-encryption.org). On a computer: age -d BACKUP.zip.age > backup.zip \
                The passphrase is this code, in capitals and with its dashes.

                Code name: \(BackupKeys.name(of: code))
                """, signers: [], title: "Advocatra recovery code")
    }
}
