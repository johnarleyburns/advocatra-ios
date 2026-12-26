// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct CreateVaultView: View {
    @Bindable var model: VaultFlowViewModel
    @State private var restoring = false

    var body: some View {
        Form {
            Section {
                Text(
                    "Your client files are encrypted on this phone with a passphrase. Nobody can "
                        + "reset it. If you lose both the passphrase and the recovery code on the "
                        + "next screen, the files are gone."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Section("Vault passphrase") {
                SecureField("Passphrase", text: $model.passphrase)
                    .textContentType(.newPassword)
                SecureField("Confirm passphrase", text: $model.passphraseConfirmation)
                    .textContentType(.newPassword)
            }
            if let errorMessage = model.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            Section {
                Button {
                    Task { await model.createVault() }
                } label: {
                    if model.isLoading { ProgressView() } else { Text("Create Vault") }
                }
                .disabled(model.isLoading || model.passphrase.isEmpty)
            }
            Section("Moving from another phone?") {
                Button("Restore from a Backup") { restoring = true }.disabled(model.isLoading)
            }
        }
        .navigationTitle("Set Up Vault")
        .sheet(isPresented: $restoring) { RestoreView(model: model) }
    }
}
