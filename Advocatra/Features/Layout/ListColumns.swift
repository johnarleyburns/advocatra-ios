// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

extension EnvironmentValues {
    /// Whether the client list stands beside what is open. Nil on a phone, where it never does.
    @Entry var clientList: Binding<NavigationSplitViewVisibility>?
}

/// One list on a phone. Where there is room for it, the second half stands beside the first.
struct ListColumns<Leading: View, Trailing: View>: View {
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing
    @State private var width: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if width >= 640, !textSize.isAccessibilitySize {
                HStack(spacing: 0) {
                    List { leading }
                    List { trailing }
                }
            } else {
                List {
                    leading
                    trailing
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}
