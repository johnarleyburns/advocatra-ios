// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct VaultFlowView: View {
    #if DEBUG
    @State private var model = VaultFlowViewModel(localStore: Demo.isOn ? Demo.store : .default)
    #else
    @State private var model = VaultFlowViewModel()
    #endif
    @State private var shield = PrivacyShield()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch model.stage {
            case .bootstrapping:
                ProgressView()
            case .createVault:
                NavigationStack { CreateVaultView(model: model) }
            case .locked:
                NavigationStack { UnlockVaultView(model: model) }
            case let .showRecoveryCode(code):
                NavigationStack { RecoveryCodeView(model: model, recoveryCode: code) }
            case .connected:
                HomeView(model: model)
            }
        }
        .task {
            #if DEBUG
            if Demo.isOn {
                do { try model.openDemo() } catch { fatalError("Demo: \(error)") }
                return
            }
            #endif
            await model.bootstrap()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                shield.hide()
                Task { await model.cameBack() }
            case .background:
                shield.show()
                model.leftTheScreen()
            default:
                if model.stage == .connected { shield.show() }
            }
        }
    }
}
