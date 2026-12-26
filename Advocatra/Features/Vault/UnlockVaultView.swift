// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct UnlockVaultView: View {
    @Bindable var model: VaultFlowViewModel

    var body: some View {
        Form {
            Section {
                Button("Unlock with Face ID or Passcode", systemImage: "faceid") {
                    Task { await model.unlockWithDevice() }
                }
                .disabled(model.isLoading)
            }
            Section("Or with your passphrase") {
                SecureField("Passphrase", text: $model.passphrase)
                    .textContentType(.password)
            }
            Section("Or with your recovery code") {
                TextField("XXXXX-XXXXX-XXXXX-XXXXX-XXXXX", text: $model.recoveryCodeInput)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.characters)
                    #endif
            }
            if let errorMessage = model.errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
            Section {
                Button {
                    Task { await model.unlockVault() }
                } label: {
                    if model.isLoading { ProgressView() } else { Text("Unlock") }
                }
                .disabled(model.isLoading || (model.passphrase.isEmpty && model.recoveryCodeInput.isEmpty))
            }
        }
        .navigationTitle("Unlock Vault")
    }
}
