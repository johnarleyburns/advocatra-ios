// SPDX-License-Identifier: AGPL-3.0-only
import LocalAuthentication

/// Face ID, Touch ID or the device's passcode, all asked for by iOS.
enum DeviceLock {
    /// False without a passcode, and then iOS cannot protect the files either.
    static var hasPasscode: Bool { LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) }

    static func ask(_ reason: String) async -> Bool {
        (try? await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) ?? false
    }
}
