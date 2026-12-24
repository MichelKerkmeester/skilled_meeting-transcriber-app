// ───────────────────────────────────────────────────────────────
// MODULE: About Tagline Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("About tagline")
struct AboutTaglineTests {
    private static var appRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    @Test("About tagline equals the picked public tagline and is shown under the title")
    func taglineMatchesPickedCopy() throws {
        let picked = "Private meeting transcription and dictation for your Mac."
        #expect(AboutView.tagline == picked)
        let about = try String(
            contentsOf: Self.appRoot
                .appendingPathComponent("native")
                .appendingPathComponent("sources")
                .appendingPathComponent("native-app")
                .appendingPathComponent("about-view.swift"),
            encoding: .utf8
        )
        // The heading is the one every Settings section wears, with the tagline under it.
        #expect(about.contains("SettingsPaneTitle(title: \"About \\(appName)\")"))
        #expect(about.contains("Text(Self.tagline)"))
    }

    @Test("onboarding welcome shows the approved setup subtitle")
    func onboardingShowsApprovedSubtitle() throws {
        #expect(AppIdentity.tagline == AboutView.tagline)
        let onboarding = try String(
            contentsOf: Self.appRoot
                .appendingPathComponent("native")
                .appendingPathComponent("sources")
                .appendingPathComponent("native-app")
                .appendingPathComponent("onboarding-view.swift"),
            encoding: .utf8
        )
        #expect(onboarding.contains("Turn conversations into notes and dictate into any app on your Mac."))
        #expect(!onboarding.contains("Local-first dictation and meeting transcription for macOS."))
    }
}
