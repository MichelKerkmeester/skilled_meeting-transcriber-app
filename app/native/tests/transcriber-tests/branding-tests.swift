// ───────────────────────────────────────────────────────────────
// MODULE: Fork Branding Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

private func joinedParts(_ parts: String...) -> String { parts.joined() }

@Suite("ForkBranding")
struct ForkBrandingTests {
    @Test("export footer names the app and links the GitHub repository")
    func exportFooterUsesTheAppName() {
        let footer = MeetingExportBranding.markdownFooter
        let repository = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
        #expect(MeetingExportBranding.websiteURL.absoluteString == repository)
        #expect(MeetingExportBranding.websiteURL == AppIdentity.repositoryURL)
        #expect(footer.contains("alt=\"\(AppIdentity.displayName) logo\""))
        #expect(footer.contains("Exported with \(AppIdentity.displayName)"))
        #expect(footer.contains(repository))
        #expect(!footer.contains(joinedParts("skilled", "transcriber.com")))
        #expect(!footer.lowercased().contains(joinedParts("mue", "sli")))

        let notes = "Notes stay intact."
        #expect(MeetingExportBranding.removingFooter(from: notes + footer) == notes)
        #expect(MeetingExportBranding.removingFooter(from: notes) == notes)
    }

    @Test("a footer an earlier version wrote comes off, and other endings stay")
    func earlierExportFootersComeOff() {
        func footer(_ name: String, link: String? = nil, logo: String = "iVBORw0KGgo=", size: Int = 24) -> String {
            """


            ---

            <img src="data:image/png;base64,\(logo)" alt="\(name) logo" width="\(size)" height="\(size)" />

            [Exported with \(link ?? name)](https://earlier.example.com)
            """
        }
        // The name, the website and the logo of an earlier version all differ from the present ones.
        let notes = "Notes\n\n---\n\nWith a rule of their own."
        #expect(MeetingExportBranding.removingFooter(from: notes + footer("Earlier Name")) == notes)
        #expect(MeetingExportBranding.removingFooter(from: notes + footer("earlier", link: "Earlier")) == notes)
        #expect(MeetingExportBranding.removingFooter(from: notes + MeetingExportBranding.markdownFooter) == notes)

        for kept in [footer("One", link: "Another"), footer("Photo", size: 300), footer("Name") + "\n\nMore notes", footer("Name", logo: "not base64!")] {
            #expect(MeetingExportBranding.removingFooter(from: notes + kept) == notes + kept)
        }
    }

    @Test("milestone share copy and support links point at the fork")
    func milestoneBrandingAndSupportLinks() throws {
        let repository = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
        let message = ContributionSocialShare.message(wordCount: 31_000)
        #expect(message.contains(AppIdentity.displayName))
        #expect(message.contains(repository))
        #expect(!message.lowercased().contains(joinedParts("mue", "sli")))
        #expect(!message.contains(joinedParts("skilled", "transcriber.com")))
        #expect(AppIdentity.repositoryURLString == repository)
        #expect(AppIdentity.tagline == "Private meeting transcription and dictation for your Mac.")
        #expect(ContributionSocialShare.shareURL == AppIdentity.repositoryURL)

        #expect(ContributionMilestoneAction.githubStar.supportURL?.absoluteString == repository)
        #expect(ContributionMilestoneAction.buyMeCoffee.supportURL?.absoluteString == "https://www.buymeacoffee.com/michelkerkmeester")
        #expect(ContributionMilestoneAction.tweetAboutTranscriber.supportURL == nil)
        #expect(ContributionMilestoneAction.postOnLinkedIn.supportURL == nil)

        let prompt = ContributionMilestonePolicy.prompt(
            kind: .meetings,
            total: 25,
            nextMilestone: 25,
            githubStarClicked: false,
            buyMeCoffeeClicked: false,
            dismissedThisLaunch: false
        )
        #expect(prompt?.message.contains(AppIdentity.displayName) == true)
        #expect(prompt?.message.lowercased().contains(joinedParts("mue", "sli")) == false)
    }
}

@Suite("ForkVisibleBrand")
struct ForkVisibleBrandTests {
    private static var bannedStrings: [(file: String, strings: [String])] {
        let removedAction = joinedParts("Don", "ate")
        let formerName = joinedParts("mue", "sli")
        return [
            ("about-view.swift", [formerName, "Disable anonymous analytics", "Telemetry" + "Deck", removedAction]),
            ("app-delegate.swift", [formerName]),
            ("onboarding-view.swift", [formerName, "Local-first dictation and meeting transcription for macOS.", "Record in Skilled Transcriber"]),
            ("settings-view.swift", [formerName, "Skilled Transcriber Pro Cleanup", "Only affects Skilled Transcriber", "CLI Skilled Transcriber detected", "Skilled Transcriber runs the file", "Skilled Transcriber's support folder", "Skilled Transcriber-managed HTTP headers", "open Skilled Transcriber.", "Remove Skilled Transcriber's local copy"]),
            ("insights-share-view.swift", [formerName, joinedParts("skilled", "transcriber.com")]),
            ("meeting-export-branding.swift", [formerName]),
            ("contribution-milestone-prompt.swift", [formerName]),
            ("dashboard-root-view.swift", [formerName]),
        ]
    }

    private static let requiredStrings: [(file: String, strings: [String])] = [
        ("about-view.swift", ["AppIdentity.displayName", "Based on work by Pranav Hari", "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app", "https://www.buymeacoffee.com/michelkerkmeester"]),
        ("app-delegate.swift", ["AppIdentity.displayName"]),
        ("onboarding-view.swift", ["Welcome to \\(AppIdentity.displayName)", "Turn conversations into notes and dictate into any app on your Mac.", "What will you use it for?"]),
        ("onboarding-window-controller.swift", ["Welcome to \\(AppIdentity.displayName)"]),
        ("settings-view.swift", ["AppIdentity.displayName", "Pro Cleanup uses its trained cleanup instructions", "Override the detected Claude Code CLI", "App-managed HTTP headers cannot be overridden", "Only affects the app", "Covers the app window"]),
        ("settings-section-list.swift", ["AppIdentity.displayName", "Override the detected Claude Code CLI"]),
        ("local-storage-usage-view.swift", ["AppIdentity.displayName"]),
        ("insights-share-view.swift", ["AppIdentity.displayName", "AppIdentity.repositoryURL"]),
        ("meeting-export-branding.swift", ["AppIdentity.displayName", "AppIdentity.repositoryURL"]),
        ("contribution-milestone-prompt.swift", ["AppIdentity.displayName", "AppIdentity.repositoryURL"]),
        ("dashboard-root-view.swift", ["Tweet about \\(AppIdentity.displayName)", "Post about \\(AppIdentity.displayName) on LinkedIn"]),
        ("notch-indicator-controller.swift", ["NotchInstructionLogic.reviewLead", "Open \\(AppIdentity.displayName) home"]),
        ("design-system/organisms/notch-instruction.swift", ["Review needed"]),
        ("meeting-split-service.swift", ["Close \\(AppIdentity.displayName), copy the database"]),
    ]

    /// Files whose literal brand text is a legal notice, the app-name fallback or About,
    /// which the 079 About lane owns.
    private static let literalBrandAllowed: Set<String> = [
        "about-acknowledgements.swift", "about-view.swift", "app-identity.swift",
    ]

    @Test("visible surfaces use the app identity and drop old copy")
    func visibleSurfacesUseNewBrand() throws {
        for entry in Self.bannedStrings {
            let source = try Self.source(entry.file)
            for banned in entry.strings {
                #expect(source.range(of: banned, options: banned == joinedParts("mue", "sli") ? .caseInsensitive : []) == nil, "\(entry.file) still contains \(banned)")
            }
        }
        for entry in Self.requiredStrings {
            let source = try Self.source(entry.file)
            for required in entry.strings {
                #expect(source.contains(required), "\(entry.file) is missing \(required)")
            }
        }
    }

    @Test("app sources interpolate the name and carry no unverified domain")
    func appSourcesInterpolateNameAndDomain() throws {
        let folder = Self.appRoot
            .appendingPathComponent("native")
            .appendingPathComponent("sources")
            .appendingPathComponent("native-app")
        let paths = try FileManager.default.subpathsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".swift") }
            .sorted()
        let bannedDomain = joinedParts("skilled", "transcriber.com")
        var hardCoded: [String] = []
        var domains: [String] = []
        for path in paths {
            let source = try String(contentsOf: folder.appendingPathComponent(path), encoding: .utf8)
            if source.contains(bannedDomain) { domains.append(path) }
            guard !Self.literalBrandAllowed.contains((path as NSString).lastPathComponent) else { continue }
            for line in source.components(separatedBy: "\n") {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                guard !trimmed.hasPrefix("//"), !trimmed.hasPrefix("/*"), !trimmed.hasPrefix("*") else { continue }
                if line.contains("Skilled Transcriber") { hardCoded.append("\(path): \(trimmed)") }
            }
        }
        #expect(domains.isEmpty, "Unverified domain remains in: \(domains)")
        #expect(hardCoded.isEmpty, "Hard-coded brand name remains in: \(hardCoded)")
    }

    private static var appRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private static func source(_ file: String) throws -> String {
        let url = appRoot
            .appendingPathComponent("native")
            .appendingPathComponent("sources")
            .appendingPathComponent("native-app")
            .appendingPathComponent(file)
        return try String(contentsOf: url, encoding: .utf8)
    }
}

@Suite("ForkSponsorRemoval")
struct ForkSponsorRemovalTests {
    private static var appRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    @Test("network analytics vendor and setting are removed")
    func telemetryVendorAndSettingRemoved() throws {
        let vendor = joinedParts("Telemetry", "Deck")
        let package = try String(contentsOf: Self.appRoot.appendingPathComponent("native/Package.swift"), encoding: .utf8)
        #expect(!package.contains(vendor))
        let telemetry = try String(contentsOf: Self.appRoot.appendingPathComponent("native/sources/native-app/telemetry-privacy.swift"), encoding: .utf8)
        #expect(!telemetry.contains(vendor))
        #expect(!telemetry.contains("URLSession"))
        let settings = try String(contentsOf: Self.appRoot.appendingPathComponent("native/sources/native-app/settings-definitions.swift"), encoding: .utf8)
        #expect(!settings.contains("anonymousAnalyticsDefinition"))
        #expect(!settings.contains("disable_anonymous_analytics"))
        #expect(ProductAnalytics.emitter.token() == nil)
    }

    @Test("sponsor material is absent and legal attribution stays")
    func sponsorMaterialAbsentAndLegalKept() throws {
        let readme = try String(contentsOf: Self.appRoot.appendingPathComponent("README.md"), encoding: .utf8)
        #expect(readme.contains("Skilled Transcriber"))
        #expect(readme.contains("Based on work by Pranav Hari"))
        #expect(readme.contains("FluidAudio"))
        #expect(readme.contains("LocalVQE"))
        #expect(readme.contains("WhisperKit"))
        #expect(readme.contains("Hugging Face"))
        #expect(readme.contains("Inter"))
        #expect(readme.contains("Phonon"))
        #expect(readme.contains("MedASR"))
        #expect(readme.contains("CC BY 4.0"))
        let bannedSponsor = [
            joinedParts("assets/", "sponsors"),
            joinedParts("trend", "shift.io"),
            joinedParts("grep", "tile"),
            joinedParts("code", "rabbit"),
            joinedParts("jarvis", "labs"),
            joinedParts("telemetry", "deck.com"),
            joinedParts("supporting ", "development"),
            joinedParts("buymeacoffee.com/", "phequals7"),
        ]
        for banned in bannedSponsor {
            #expect(!readme.contains(banned), "README still contains \(banned)")
        }
        let license = try String(contentsOf: Self.appRoot.appendingPathComponent("LICENSE"), encoding: .utf8)
        #expect(license.contains("MIT License"))
        #expect(license.contains("Copyright (c) 2026 Pranav Hari"))
        let notice = try String(contentsOf: Self.appRoot.appendingPathComponent("NOTICE"), encoding: .utf8)
        #expect(notice.contains("FluidAudio"))
        #expect(notice.contains("Apache License"))
        let dco = try String(contentsOf: Self.appRoot.appendingPathComponent("DCO"), encoding: .utf8)
        #expect(dco.contains("Developer Certificate of Origin"))
        #expect(dco.contains("Version 1.1"))
    }
}
