// ───────────────────────────────────────────────────────────────
// MODULE: App Identity
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import MuesliCore

public enum AppIdentity {
    private static let defaultName = "Skilled Transcriber"

    /// The public fork repository, shared by About, exports and milestone share copy.
    static let repositoryURLString = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
    static let repositoryURL = URL(string: repositoryURLString)!

    /// The one product tagline, shown by onboarding and About.
    static let tagline = "Private meeting transcription and dictation for your Mac."

    static var bundleName: String {
        stringValue(for: "CFBundleName") ?? defaultName
    }

    static var displayName: String {
        // Outside a real app bundle, such as a test host or command-line tool, use the default.
        let bundle = Bundle.main.bundleURL
        let executableFolder = Bundle.main.executableURL?.deletingLastPathComponent().lastPathComponent
        guard bundle.pathExtension == "app", executableFolder == "MacOS" else { return defaultName }
        return stringValue(for: "CFBundleDisplayName") ?? bundleName
    }

    static var marketingVersion: String {
        stringValue(for: "CFBundleShortVersionString") ?? "0.0.0"
    }

    static var supportDirectoryName: String {
        // Keep legacy data paths independent of display-name capitalization.
        stringValue(for: "MuesliSupportDirectoryName") ?? (bundleName.hasPrefix("muesli")
            ? "Muesli" + bundleName.dropFirst(6)
            : (bundleName == defaultName ? "Muesli" : bundleName))
    }

    /// Public so App Intents (a separate module from the rest of the app)
    /// can resolve the *running* app identity's data directory — e.g.
    /// MuesliDev vs Muesli — instead of hardcoding the production default.
    public static var supportDirectoryURL: URL {
        MuesliPaths.defaultSupportDirectoryURL(appName: supportDirectoryName)
    }

    private static func stringValue(for key: String) -> String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String else {
            return nil
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
