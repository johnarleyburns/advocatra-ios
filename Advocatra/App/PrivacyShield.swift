// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraViews
import SwiftUI
import UIKit

/// Covers the whole screen, open sheets included, while the app is not in
/// front, so that the app switcher's picture never shows a client.
@MainActor
final class PrivacyShield {
    private var window: UIWindow?

    func show() {
        guard window == nil,
            let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        else { return }
        let cover = UIWindow(windowScene: scene)
        cover.windowLevel = .alert + 1
        cover.rootViewController = UIHostingController(rootView: ShieldView())
        cover.isHidden = false
        window = cover
    }

    func hide() {
        window?.isHidden = true
        window = nil
    }
}

private struct ShieldView: View {
    var body: some View {
        Image(systemName: "lock.shield")
            .font(.largeTitle)
            .foregroundStyle(Color.quiet)
            .accessibilityLabel("Advocatra")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemBackground))
            .ignoresSafeArea()
    }
}
