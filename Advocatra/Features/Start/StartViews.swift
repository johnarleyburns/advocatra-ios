// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

struct WelcomeView: View {
    let model: AppModel
    @State private var restoring = false

    var body: some View {
        ContentUnavailableView {
            Label("Welcome to Advocatra", systemImage: "folder.badge.person.crop")
        } description: {
            Text(
                "Your client files stay on this device, encrypted by iOS behind your passcode. There is no account. "
                    + "Set up a backup in Settings once you have added a client.")
            if let message = model.errorMessage { Text(message).foregroundStyle(.red) }
        } actions: {
            Button("Start") { model.start() }.buttonStyle(.borderedProminent)
            Button("Restore from a Backup") { restoring = true }
        }
        .sheet(isPresented: $restoring) { RestoreView(model: model) }
    }
}

struct LockedView: View {
    let model: AppModel

    var body: some View {
        ContentUnavailableView {
            Label("Advocatra Is Locked", systemImage: "lock")
        } description: {
            if let message = model.errorMessage { Text(message).foregroundStyle(.red) }
        } actions: {
            Button("Unlock") { Task { await model.open() } }
                .buttonStyle(.borderedProminent)
                .disabled(model.isLoading)
        }
    }
}

/// The records are there, but cannot be read. Nothing is thrown away, and a backup brings them back.
struct DamagedView: View {
    let model: AppModel
    @State private var restoring = false

    var body: some View {
        ContentUnavailableView {
            Label("Your Records Cannot Be Opened", systemImage: "exclamationmark.triangle")
        } description: {
            Text(
                "The file is damaged, or a newer version of Advocatra wrote it. Update the app first if you can. Otherwise restore your last "
                    + "backup: the damaged file is kept.")
        } actions: {
            Button("Try Again") { Task { await model.open() } }.buttonStyle(.borderedProminent)
            Button("Restore from a Backup") { restoring = true }
        }
        .sheet(isPresented: $restoring) { RestoreView(model: model) }
    }
}

/// iOS encrypts files with the help of the passcode, so without one they are not protected.
struct NoPasscodeView: View {
    let model: AppModel

    var body: some View {
        ContentUnavailableView {
            Label("Set a Passcode First", systemImage: "lock.trianglebadge.exclamationmark")
        } description: {
            Text(
                "Client files are protected by this device's passcode. Turn one on in the Settings app, under Face ID or "
                    + "Touch ID & Passcode. Then come back.")
        } actions: {
            Button("Try Again") { Task { await model.open() } }.buttonStyle(.borderedProminent)
        }
    }
}
