// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraVault
import SwiftUI

struct VaultConnectedView: View {
    @Bindable var model: VaultFlowViewModel
    @State private var showingCloudSync = false

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 48))
                .foregroundStyle(.green)
            Text("Vault connected")
                .font(.title2.bold())
            Text("Stored and decrypted entirely on this device. Nothing leaves your phone unless you turn on cloud sync.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            VStack(spacing: 0) {
                navigationRow("Taxpayers", model.records.taxpayers.count) {
                    CaseObjectPlaceholderView(title: "Taxpayers")
                }
                Divider()
                navigationRow("Matters", model.records.matters.count) {
                    CaseObjectPlaceholderView(title: "Matters")
                }
                Divider()
                navigationRow("Documents", model.records.documents.count) {
                    CaseObjectPlaceholderView(title: "Documents")
                }
                Divider()
                navigationRow("Correspondence", model.records.correspondence.count) {
                    CaseObjectPlaceholderView(title: "Correspondence")
                }
                Divider()
                navigationRow("Tasks", model.records.tasks.count) {
                    CaseObjectPlaceholderView(title: "Tasks")
                }
                Divider()
                navigationRow("Activity", model.records.activity.count) {
                    CaseObjectPlaceholderView(title: "Activity")
                }
            }
            .padding(.top, 8)
            if let message = model.cloudSyncResultMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
            }
        }
        .padding()
        .navigationTitle("Advocatra")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if model.isCloudSyncEnabled {
                    Button("Sync Now") {
                        Task { await model.syncNow() }
                    }
                    .disabled(model.isLoading)
                } else {
                    Button("Enable Cloud Sync") { showingCloudSync = true }
                }
            }
        }
        .sheet(isPresented: $showingCloudSync) {
            NavigationStack {
                SignInView(model: model)
            }
        }
    }

    @ViewBuilder
    private func navigationRow<Destination: View>(
        _ label: String,
        _ count: Int,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack {
                Text(label).foregroundStyle(.primary)
                Spacer()
                Text("\(count)").foregroundStyle(.secondary)
            }
            .padding(.vertical, 6)
        }
    }
}

/// A placeholder for each object type's real list/detail/form screens,
/// which ship as separate, later PRs (one per object type, in dependency
/// order -- see the plan this PR is step 1 of). Deliberately a single
/// reusable view rather than six near-empty files that will all be
/// replaced soon anyway.
struct CaseObjectPlaceholderView: View {
    let title: String

    var body: some View {
        ContentUnavailableView(
            "\(title) coming soon",
            systemImage: "hammer",
            description: Text("Full \(title.lowercased()) screens ship in a separate, upcoming PR.")
        )
        .navigationTitle(title)
    }
}

#Preview {
    NavigationStack {
        VaultConnectedView(model: VaultFlowViewModel())
    }
}
