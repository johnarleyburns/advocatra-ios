// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import Observation
import StoreKit
import SwiftUI

/// Tips through the App Store. The only file that uses StoreKit. Nothing in the app asks whether somebody has tipped, and the App
/// Store is asked for the prices only when this page is opened.
@MainActor @Observable
final class TipJar {
    enum State: Equatable { case loading, ready, unavailable }

    private(set) var state = State.loading
    private(set) var prices: [Tip: String] = [:]
    private(set) var isBuying = false
    private(set) var problem: String?
    private(set) var isWaiting = false
    private var products: [Tip: Product] = [:]

    static let thankedKey = "HasTipped"

    func load() async {
        #if DEBUG
        if Demo.isOn {
            prices = [.small: "$4.99", .medium: "$19.99", .large: "$49.99"]
            state = .ready
            return
        }
        #endif
        state = .loading
        let found = (try? await Product.products(for: Tip.allCases.map(\.rawValue))) ?? []
        for product in found {
            guard let tip = Tip(rawValue: product.id) else { continue }
            products[tip] = product
            prices[tip] = product.displayPrice
        }
        state = products.isEmpty ? .unavailable : .ready
    }

    func give(_ tip: Tip, purchase: PurchaseAction) async {
        guard let product = products[tip], !isBuying else { return }
        isBuying = true
        problem = nil
        isWaiting = false
        defer { isBuying = false }
        do {
            switch try await purchase(product) {
            case .success(.verified(let transaction)): await Self.thank(for: transaction)
            case .success(.unverified): problem = "The App Store could not confirm this tip."
            case .pending: isWaiting = true
            case .userCancelled: break
            @unknown default: break
            }
        } catch {
            problem = "The tip did not go through. Nothing in Advocatra depends on it."
        }
    }

    /// Tips that were approved later, or that the app was closed on. The App Store offers them until they are finished.
    static func watch() async {
        for await result in StoreKit.Transaction.updates {
            if case .verified(let transaction) = result, Tip(rawValue: transaction.productID) != nil { await thank(for: transaction) }
        }
    }

    private static func thank(for transaction: StoreKit.Transaction) async {
        if transaction.revocationDate == nil { UserDefaults.standard.set(true, forKey: thankedKey) }
        await transaction.finish()
    }
}

struct TipJarView: View {
    @State private var jar = TipJar()
    @AppStorage(TipJar.thankedKey) private var hasTipped = false
    @Environment(\.purchase) private var purchase

    var body: some View {
        Form {
            Section {
                switch jar.state {
                case .loading: ProgressView().frame(maxWidth: .infinity)
                case .unavailable:
                    Text("The App Store has no tips to offer right now.")
                    Button("Try Again") { Task { await jar.load() } }
                case .ready:
                    ForEach(Tip.allCases.filter { jar.prices[$0] != nil }, id: \.self) { tip in
                        Button {
                            Task { await jar.give(tip, purchase: purchase) }
                        } label: {
                            LabeledContent(tip.title, value: jar.prices[tip] ?? "")
                        }
                        .disabled(jar.isBuying)
                    }
                }
                if let problem = jar.problem { ProblemText(problem) }
                if jar.isWaiting { Text("Your tip is waiting for approval.") }
            } footer: {
                Text(Tip.explanation)
            }
            if hasTipped {
                Section { Label("Thank you for supporting Advocatra.", systemImage: "heart.fill") }
            }
        }
        .navigationTitle("Tip Jar")
        .navigationBarTitleDisplayMode(.inline)
        .task { await jar.load() }
    }
}
