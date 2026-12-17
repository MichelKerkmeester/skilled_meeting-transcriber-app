// ───────────────────────────────────────────────────────────────
// MODULE: App Release Version Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

@Suite("App release version")
struct AppReleaseVersionTests {
    @Test("build script defaults the bundle to the newest prerelease release, 0.1.1.0")
    func buildScriptDefaultsPrereleaseBundleVersion() throws {
        let script = try Self.source("scripts/build_native_app.sh")
        #expect(script.contains("DEFAULT_APP_VERSION=\"0.1.1.0\""))
        #expect(script.contains("APP_VERSION=\"${MUESLI_BUILD_VERSION:-$DEFAULT_APP_VERSION}\""))
        #expect(script.contains("APP_BUNDLE_VERSION=\"${MUESLI_BUNDLE_VERSION:-$APP_VERSION}\""))
        #expect(script.contains("APP_SHORT_VERSION=\"${MUESLI_SHORT_VERSION:-$APP_VERSION}\""))
        #expect(script.contains("<key>CFBundleVersion</key>"))
        #expect(script.contains("<string>$APP_BUNDLE_VERSION</string>"))
        #expect(script.contains("<key>CFBundleShortVersionString</key>"))
        #expect(script.contains("<string>$APP_SHORT_VERSION</string>"))
    }

    @Test("About, diagnostics, sync and app scripts read the version from the bundle")
    func readersTakeVersionFromTheBundle() throws {
        let about = try Self.source("muesli-native/sources/muesli-native-app/about-view.swift")
        #expect(about.contains("CFBundleShortVersionString"))
        let identity = try Self.source("muesli-native/sources/muesli-native-app/app-identity.swift")
        #expect(identity.contains("stringValue(for: \"CFBundleShortVersionString\")"))
        let diagnostics = try Self.source("muesli-native/sources/muesli-native-app/diagnostic-incident.swift")
        #expect(diagnostics.contains("sanitizedBundleValue(\"CFBundleShortVersionString\", in: bundle)"))
        #expect(diagnostics.contains("sanitizedBundleValue(\"CFBundleVersion\", in: bundle)"))
        let sync = try Self.source("muesli-native/sources/muesli-native-app/muesli-icloud-sync-engine.swift")
        #expect(sync.contains("info?[\"CFBundleShortVersionString\"]"))
        #expect(sync.contains("info?[\"CFBundleVersion\"]"))
        let dmg = try Self.source("scripts/create_dmg.sh")
        #expect(dmg.contains("CFBundleShortVersionString"))
        let verify = try Self.source("scripts/verify_update_flow.sh")
        #expect(verify.contains("CFBundleShortVersionString"))
        #expect(verify.contains("CFBundleVersion"))
    }

    @Test("the four-part prerelease version parses and compares numerically")
    func fourPartPrereleaseVersionParses() throws {
        let release = try #require(MarketingVersion("0.1.0.0"))
        let shorter = try #require(MarketingVersion("0.1"))
        let next = try #require(MarketingVersion("0.1.1.0"))
        #expect(release == shorter)
        #expect(release < next)
    }

    private static var appRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private static func source(_ relativePath: String) throws -> String {
        try String(contentsOf: appRoot.appendingPathComponent(relativePath), encoding: .utf8)
    }
}
