// ───────────────────────────────────────────────────────────────
// MODULE: IPhone Bridge Links
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

enum IPhoneBridgeLinks {
    static let iOSSyncDeepLinkURL = syncDeepLinkURL(bundleIdentifier: Bundle.main.bundleIdentifier)

    static func syncDeepLinkURL(bundleIdentifier: String?) -> URL {
        let scheme = bundleIdentifier?.hasPrefix("com.muesli.dev") == true
            ? "mueslidev"
            : "muesli"
        return URL(string: "\(scheme)://sync?source=mac_bridge")!
    }
}
