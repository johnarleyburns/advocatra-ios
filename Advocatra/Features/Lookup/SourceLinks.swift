// SPDX-License-Identifier: AGPL-3.0-only
import AdvocatraCore
import AdvocatraViews
import SafariServices
import SwiftUI
import UIKit

/// Text in which every form, publication, section and case can be tapped.
struct SourceText: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View { Text(linked) }

    private var linked: AttributedString {
        var result = AttributedString()
        var rest = text.startIndex
        for found in LawSources.find(in: text) {
            result += AttributedString(text[rest..<found.range.lowerBound])
            var link = AttributedString(text[found.range])
            link.link = URL(string: found.source.url)
            result += link
            rest = found.range.upperBound
        }
        return result + AttributedString(text[rest...])
    }
}

/// A short citation that opens, for a row that does something else when it is tapped.
struct SourceButton: View {
    let citation: String
    var title: String?
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let url = LawSources.source(for: citation).flatMap({ URL(string: $0.url) }) {
            Button(title ?? citation) { openURL(url) }.buttonStyle(.borderless).accessibilityHint("Opens the source")
        } else {
            Text(title ?? citation).foregroundStyle(Color.quiet)
        }
    }
}

struct SourceRow: View {
    let source: LawSource
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let url = URL(string: source.url) { openURL(url) }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(source.label)
                if let title = source.title { Text(title).font(.footnote).foregroundStyle(Color.quiet) }
                Text(source.publisher).font(.caption).foregroundStyle(Color.quiet)
            }
        }
        .accessibilityAddTraits(.isLink)
    }
}

/// Finds a form, a section or a case by its number or name, and opens it.
struct LookUpView: View {
    @State private var query: String

    init(query: String = "") { _query = State(initialValue: query) }

    var body: some View {
        let results = LawSources.lookUp(query)
        List {
            if results.isEmpty {
                Section {
                    ForEach(["2848", "Pub 463", "IRC 162", "1.162-5", "Welch v. Helvering", "IRM 5.8.5", "CP2000"], id: \.self) { example in
                        Button(example) { query = example }
                    }
                } header: {
                    Text("Try")
                } footer: {
                    Text("Also a docket number of the Tax Court, such as 8039-16, or words of a title.")
                }
            } else {
                Section { ForEach(results) { SourceRow(source: $0) } } footer: {
                    Text(
                        "These open the public pages of the IRS, the government and the courts. The page sees what you open, and nothing about your "
                            + "clients. Check that a case is still good law.")
                }
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Form, section or case")
        .autocorrectionDisabled()
        .navigationTitle("Look It Up")
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension View {
    /// Web links open over the app, in Safari's own view, so that one tap goes back to the same place.
    /// Safari loads the page, not Advocatra.
    func opensLinksHere() -> some View {
        environment(
            \.openURL,
            OpenURLAction { url in
                guard url.scheme == "https", let top = FrontScreen.top else { return .systemAction }
                InAppSafari.open(url, over: top)
                return .handled
            })
    }
}

/// What is in front of everything else.
@MainActor enum FrontScreen {
    static var top: UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController, !next.isBeingDismissed { top = next }
        return top
    }

    static func tell(_ title: String, _ message: String, done: @escaping () -> Void) {
        guard let top else { return done() }
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in done() })
        top.present(alert, animated: true)
    }
}

@MainActor private enum InAppSafari {
    static func open(_ url: URL, over top: UIViewController) {
        // DAWSON's search has no address for a search, so what to look for goes along on the clipboard.
        if url.path() == "/search/opinion", let words = url.fragment(percentEncoded: false) { UIPasteboard.general.string = words }
        let safari = SFSafariViewController(url: url)
        safari.modalPresentationStyle = .pageSheet
        top.present(safari, animated: true)
    }
}

struct OpensSource: ViewModifier {
    let citation: String
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        if let url = LawSources.source(for: citation).flatMap({ URL(string: $0.url) }) {
            content.accessibilityAction(named: "Open the source") { openURL(url) }
        } else {
            content
        }
    }
}
