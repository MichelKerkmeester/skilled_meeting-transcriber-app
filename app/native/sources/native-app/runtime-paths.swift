// ───────────────────────────────────────────────────────────────
// MODULE: Runtime Paths
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

struct RuntimePaths {
    let repoRoot: URL
    let menuIcon: URL?
    let appIcon: URL?
    let bundlePath: URL?

    static func resolve() throws -> RuntimePaths {
        if let bundleResource = Bundle.main.resourceURL {
            return RuntimePaths(
                repoRoot: bundleResource,
                menuIcon: bundleResource.appendingPathComponent("menu_m_template.png"),
                appIcon: bundleResource.appendingPathComponent("app.icns"),
                bundlePath: Bundle.main.bundleURL
            )
        }

        // Dev fallback: search up for assets
        let fileManager = FileManager.default
        var searchURL = URL(fileURLWithPath: fileManager.currentDirectoryPath)
        for _ in 0..<8 {
            let candidate = searchURL.appendingPathComponent("assets/app.icns")
            if fileManager.fileExists(atPath: candidate.path) {
                return RuntimePaths(
                    repoRoot: searchURL,
                    menuIcon: searchURL.appendingPathComponent("assets/menu_m_template.png"),
                    appIcon: candidate,
                    bundlePath: nil
                )
            }
            searchURL.deleteLastPathComponent()
        }

        throw NSError(domain: "TranscriberRuntime", code: 1, userInfo: [
            NSLocalizedDescriptionKey: "Could not locate app bundle or repo root.",
        ])
    }
}
