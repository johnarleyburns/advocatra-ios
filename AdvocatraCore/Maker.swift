// SPDX-License-Identifier: AGPL-3.0-only

/// Who made the app and what he does, because somebody who uses it may need him (owner, 2026-12-29).
///
/// This is advertising of an enrolled agent. 31 CFR 10.30(a)(1) forbids misleading claims, the word "certified" and
/// anything that sounds like employment by the IRS, and names the description below as an acceptable one.
public enum Maker {
    public static let name = "John Arley Burns, EA"
    /// He practices under his own name, without a firm (owner, 2026-12-29).
    public static let place = "Texas"
    public static let credential = "Enrolled to practice before the Internal Revenue Service"
    public static let services =
        "I made Advocatra for my own practice. I represent taxpayers before the IRS in audits, appeals, collection and penalty matters, "
        + "and I prepare tax returns."
    public static let invitation = "Need help with an IRS matter, or a colleague to take on a case? Write to me."
    public static let caution =
        "Please leave Social Security numbers and documents out of a first email. Writing to me does not make you a client."
    public static let email = "info@parso.guru"
    public static let emailLink = "mailto:info@parso.guru?subject=IRS%20matter"
    public static let website = "https://parso.guru/"
}

/// The tip jar (owner, 2026-12-29). Prices are in `marketing/app-details.json`, and the App Store tells the app what they are.
public enum Tip: String, CaseIterable, Sendable {
    case small = "guru.parso.advocatra.tip.small"
    case medium = "guru.parso.advocatra.tip.medium"
    case large = "guru.parso.advocatra.tip.large"

    public var title: String {
        switch self {
        case .small: "Small Tip"
        case .medium: "Medium Tip"
        case .large: "Large Tip"
        }
    }

    public static let explanation =
        "Advocatra is free, with every feature. A tip helps to pay for its development. It unlocks nothing, and is paid once."
}
