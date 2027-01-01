// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct RootView: View {
    #if DEBUG
    @State private var model = Rehearsal.isOn ? Rehearsal.model() : AppModel(store: Demo.isOn ? Demo.store : .default)
    #else
    @State private var model = AppModel()
    #endif
    @State private var shield = PrivacyShield()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch model.stage {
            case .loading:
                ProgressView()
            case .welcome:
                WelcomeView(model: model)
            case .noPasscode:
                NoPasscodeView(model: model)
            case .locked:
                LockedView(model: model)
            case .damaged:
                DamagedView(model: model)
            case .open:
                HomeView(model: model)
                    #if DEBUG
                    .modifier(DemoCanvas())
                    #endif
            }
        }
        .task {
            #if DEBUG
            if Rehearsal.isOn { return await Rehearsal.run(model) }
            if Demo.isOn {
                do { try model.openDemo() } catch { fatalError("Demo: \(error)") }
                return
            }
            #endif
            await model.open()
        }
        .task { await TipJar.watch() }
        .opensLinksHere()
        .onOpenURL { model.receive($0) }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                let wasAway = model.lockIfLongAway()
                shield.hide()
                if wasAway { Task { await model.open() } }
            case .background:
                shield.show()
                model.leftTheScreen()
            default:
                if model.stage == .open { shield.show() }
            }
        }
    }
}
