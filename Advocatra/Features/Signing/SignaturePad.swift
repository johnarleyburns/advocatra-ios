// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SwiftUI

/// One person signs with a finger or a pencil. A client's ink goes into the PDF being
/// made and is not kept anywhere else.
struct SignaturePad: View {
    let name: String
    let statement: String
    /// Only for the practitioner's own: whether to keep it.
    var keeps: Binding<Bool>?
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
                if let keeps { Toggle("Keep my signature, to sign with one tap", isOn: keeps) }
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

/// A signature that is kept, as it will look on paper.
struct SignaturePicture: View {
    let signature: Signature

    var body: some View {
        Canvas { context, size in
            var path = Path()
            for stroke in signature.strokes(fitting: FormBox(x: 12, y: 8, width: size.width - 24, height: size.height - 16)) {
                guard let first = stroke.first else { continue }
                path.move(to: CGPoint(x: first.x, y: size.height - first.y))
                for point in stroke.dropFirst() { path.addLine(to: CGPoint(x: point.x, y: size.height - point.y)) }
            }
            context.stroke(path, with: .color(.black), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .frame(height: 72)
        .background(.white, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement()
        .accessibilityLabel("Your signature")
        .accessibilityAddTraits(.isImage)
    }
}
