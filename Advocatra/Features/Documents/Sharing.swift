// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import SwiftUI
import UIKit

/// Mail, Files, Print and the rest. What is shared is no longer protected.
struct SharePDFButton: View {
    let pdf: Data
    let name: String
    @State private var shared: SharedPDF?
    @State private var failed = false

    var body: some View {
        Button("Share", systemImage: "square.and.arrow.up") {
            shared = SharedPDF(pdf, name: name)
            failed = shared == nil
        }
        .sheet(item: $shared) { file in
            ShareSheet(items: [file.url]) { _ in shared = nil }
                .presentationDetents([.medium, .large])
                .onDisappear { file.remove() }
        }
        .alert("The PDF could not be prepared", isPresented: $failed) {
        } message: {
            Text("Is this device full?")
        }
    }
}

/// A finished file with a name, for the time that another app needs to take it. Mail refused what SwiftUI's own share link promised to
/// make later (owner, 2026-12-29).
struct SharedPDF: Identifiable {
    let id = UUID()
    let url: URL
    private static let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Shared", isDirectory: true)

    init?(_ pdf: Data, name: String) {
        let place = Self.folder.appendingPathComponent(id.uuidString, isDirectory: true)
        let safe = name.map { "/:\\".contains($0) ? "-" : String($0) }.joined()
        url = place.appendingPathComponent(safe + ".pdf")
        do {
            try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
            // Encrypted, but another app may still be reading it when the screen locks.
            try pdf.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            return nil
        }
    }

    func remove() { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

    /// What was left when the app was closed in the middle.
    static func cleanUp() { try? FileManager.default.removeItem(at: folder) }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    /// Whether it went anywhere.
    let done: (Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, completed, _, _ in done(completed) }
        return sheet
    }

    func updateUIViewController(_ sheet: UIActivityViewController, context: Context) {}
}
