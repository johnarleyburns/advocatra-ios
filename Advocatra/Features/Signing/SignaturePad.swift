// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// One person signs with a finger or a pencil. The ink goes into the PDF being
/// made and is not kept anywhere else.
struct SignaturePad: View {
    let name: String
    let statement: String
    let done: (Signature) -> Void
    @State private var strokes: [[SignaturePoint]] = []
    @State private var drawing = false
    @Environment(\.dismiss) private var dismiss

    private var signature: Signature { Signature(strokes: strokes) }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView { Text(statement).font(.subheadline).foregroundStyle(Color.quiet).frame(maxWidth: .infinity, alignment: .leading) }
                    .scrollBounceBehavior(.basedOnSize)
                GeometryReader { pad in
                    Canvas { context, size in
                        var path = Path()
                        for stroke in strokes {
                            guard let first = stroke.first else { continue }
                            path.move(to: CGPoint(x: first.x * size.width, y: first.y * size.width))
                            for point in stroke.dropFirst() {
                                path.addLine(to: CGPoint(x: point.x * size.width, y: point.y * size.width))
                            }
                        }
                        context.stroke(
                            path, with: .color(.black), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                        var rule = Path()
                        rule.move(to: CGPoint(x: 16, y: size.height * 0.78))
                        rule.addLine(to: CGPoint(x: size.width - 16, y: size.height * 0.78))
                        context.stroke(rule, with: .color(.gray.opacity(0.5)))
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .local)
                            .onChanged { touch in
                                let point = SignaturePoint(
                                    x: min(max(touch.location.x, 0), pad.size.width) / pad.size.width,
                                    y: min(max(touch.location.y, 0), pad.size.height) / pad.size.width)
                                if drawing {
                                    strokes[strokes.count - 1].append(point)
                                } else {
                                    strokes.append([point])
                                    drawing = true
                                }
                            }
                            .onEnded { _ in drawing = false }
                    )
                }
                .frame(height: 200)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).stroke(.separator) }
                .accessibilityLabel("Signature of \(name)")
                .accessibilityValue(signature.isBlank ? "Empty" : "Signed")
                .accessibilityHint("Draw with one finger. You can also print the paper and scan it once it is signed.")
                .accessibilityAddTraits(.allowsDirectInteraction)
                Text(name).font(.headline)
            }
            .padding()
            .navigationTitle("Sign")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button("Clear") { strokes = [] }.disabled(strokes.isEmpty)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sign") {
                        done(signature)
                        dismiss()
                    }
                    .disabled(signature.isBlank)
                }
            }
        }
    }
}
