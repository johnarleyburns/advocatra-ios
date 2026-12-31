// SPDX-License-Identifier: AGPL-3.0-only

/// What has to happen before a paper goes to the client for a signature.
public enum BeforeSending: Equatable, Sendable {
    case send
    /// The practitioner signs first. His date comes with the signature.
    case sign
    /// He may have to sign in ink later. Instructions for Form 2848: signed on a screen, it can only be uploaded, not faxed or mailed. He may
    /// sign before the client does.
    case ask

    public static func next(practitionerSigns: Bool, hasSigned: Bool, goesToIRS: Bool) -> BeforeSending {
        guard practitionerSigns, !hasSigned else { return .send }
        return goesToIRS ? .ask : .sign
    }
}
