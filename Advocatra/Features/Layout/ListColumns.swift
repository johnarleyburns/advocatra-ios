// SPDX-License-Identifier: AGPL-3.0-only
import SwiftUI

/// One list on a phone. Where there is room for it, the second half stands beside the first.
struct ListColumns<Leading: View, Trailing: View>: View {
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing
    @State private var width: CGFloat = 0

    var body: some View {
        Group {
            if width >= 700 {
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
