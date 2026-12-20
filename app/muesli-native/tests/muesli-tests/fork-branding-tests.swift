// ───────────────────────────────────────────────────────────────
// MODULE: Fork Branding Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

private func joinedParts(_ parts: String...) -> String { parts.joined() }

@Suite("ForkBranding")
struct ForkBrandingTests {
    @Test("export footer names the app and links the GitHub repository, and removes legacy footers")
    func exportFooterUsesNewBrandAndStripsLegacy() {
        let footer = MeetingExportBranding.markdownFooter
        let repository = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
        #expect(MeetingExportBranding.websiteURL.absoluteString == repository)
        #expect(MeetingExportBranding.websiteURL == AppIdentity.repositoryURL)
        #expect(footer.contains("alt=\"\(AppIdentity.displayName) logo\""))
        #expect(footer.contains("Exported with \(AppIdentity.displayName)"))
        #expect(footer.contains(repository))
        #expect(!footer.contains(joinedParts("skilled", "transcriber.com")))
        #expect(!footer.contains("Exported with muesli"))

        let legacy = footer
            .replacingOccurrences(of: "alt=\"\(AppIdentity.displayName) logo\"", with: "alt=\"muesli logo\"")
            .replacingOccurrences(of: "Exported with \(AppIdentity.displayName)", with: "Exported with muesli")
            .replacingOccurrences(of: MeetingExportBranding.websiteURL.absoluteString, with: "https://muesli.works")
        let notes = "Notes stay intact."
        #expect(MeetingExportBranding.removingFooter(from: notes + legacy) == notes)
        #expect(MeetingExportBranding.removingFooter(from: notes + footer) == notes)
        #expect(MeetingExportBranding.removingFooter(from: notes) == notes)
    }

    @Test("milestone share copy and support links point at the fork")
    func milestoneBrandingAndSupportLinks() throws {
        let repository = "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"
        let message = ContributionSocialShare.message(wordCount: 31_000)
        #expect(message.contains(AppIdentity.displayName))
        #expect(message.contains(repository))
        #expect(!message.lowercased().contains("muesli"))
        #expect(!message.contains(joinedParts("skilled", "transcriber.com")))
        #expect(AppIdentity.repositoryURLString == repository)
        #expect(AppIdentity.tagline == "Private meeting transcription and dictation for your Mac.")
        #expect(ContributionSocialShare.shareURL == AppIdentity.repositoryURL)

        #expect(ContributionMilestoneAction.githubStar.supportURL?.absoluteString == repository)
        #expect(ContributionMilestoneAction.buyMeCoffee.supportURL?.absoluteString == "https://www.buymeacoffee.com/michelkerkmeester")
        #expect(ContributionMilestoneAction.tweetAboutMuesli.supportURL == nil)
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
        #expect(prompt?.message.contains("muesli") == false)
    }
}

@Suite("ForkVisibleBrand")
struct ForkVisibleBrandTests {
    private static var bannedStrings: [(file: String, strings: [String])] {
        let removedAction = joinedParts("Don", "ate")
        return [
            ("about-view.swift", ["Share muesli", "muesli is checking", "Installing muesli", "muesli may relaunch", "muesli is up to date", "Disable anonymous analytics", "Telemetry" + "Deck", removedAction]),
            ("app-delegate.swift", ["What's New in muesli", "muesli-hq.github.io/muesli", "Please quit muesli", "replace muesli manually"]),
            ("onboarding-view.swift", ["Welcome to muesli", "bring muesli forward", "What will you use muesli for", "Record in muesli", "Need to add muesli manually", "muesli could not check", "muesli receives a dedicated API key", "Restart muesli or retry", "Bring your meetings into muesli", "accessibilityLabel(\"muesli\")", "Local-first dictation and meeting transcription for macOS.", "Record in Skilled Transcriber"]),
            ("settings-view.swift", ["muesli Pro Cleanup", "Skilled Transcriber Pro Cleanup", "relaunch muesli", "Open muesli there", "Only affects muesli", "Only affects Skilled Transcriber", "CLI muesli detected", "CLI Skilled Transcriber detected", "muesli runs the file", "Skilled Transcriber runs the file", "muesli's support folder", "Skilled Transcriber's support folder", "muesli-managed HTTP headers", "Skilled Transcriber-managed HTTP headers", "open muesli.", "open Skilled Transcriber.", "Restart muesli", "Remove muesli's local copy", "Remove Skilled Transcriber's local copy"]),
            ("insights-share-view.swift", ["Preview of your muesli activity", "muesli activity", "muesli.works", "Text(\"muesli\")", "accessibilityLabel(\"muesli\")", joinedParts("skilled", "transcriber.com")]),
            ("meeting-export-branding.swift", ["websiteURL = URL(string: \"https://muesli.works\")", "Exported with muesli]", "NSAttributedString(string: \"Exported with muesli\"", "alt=\"muesli logo\""]),
            ("contribution-milestone-prompt.swift", ["muesli.works", "with muesli", "If muesli has been"]),
            ("dashboard-root-view.swift", ["muesli milestone", "Tweet about muesli", "Post about muesli on LinkedIn"]),
        ]
    }

    private static let requiredStrings: [(file: String, strings: [String])] = [
        ("about-view.swift", ["AppIdentity.displayName", "Based on Muesli by Pranav Hari", "https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app", "https://www.buymeacoffee.com/michelkerkmeester"]),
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
                #expect(!source.contains(banned), "\(entry.file) still contains \(banned)")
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
            .appendingPathComponent("muesli-native")
            .appendingPathComponent("sources")
            .appendingPathComponent("muesli-native-app")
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
            .appendingPathComponent("muesli-native")
            .appendingPathComponent("sources")
            .appendingPathComponent("muesli-native-app")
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
        let package = try String(contentsOf: Self.appRoot.appendingPathComponent("muesli-native/Package.swift"), encoding: .utf8)
        #expect(!package.contains(vendor))
        let telemetry = try String(contentsOf: Self.appRoot.appendingPathComponent("muesli-native/sources/muesli-native-app/telemetry-privacy.swift"), encoding: .utf8)
        #expect(!telemetry.contains(vendor))
        #expect(!telemetry.contains("URLSession"))
        let settings = try String(contentsOf: Self.appRoot.appendingPathComponent("muesli-native/sources/muesli-native-app/muesli-settings-definitions.swift"), encoding: .utf8)
        #expect(!settings.contains("anonymousAnalyticsDefinition"))
        #expect(!settings.contains("disable_anonymous_analytics"))
        #expect(ProductAnalytics.emitter.token() == nil)
    }

    @Test("sponsor material is absent and legal attribution stays")
    func sponsorMaterialAbsentAndLegalKept() throws {
        let readme = try String(contentsOf: Self.appRoot.appendingPathComponent("README.md"), encoding: .utf8)
        #expect(readme.contains("Skilled Transcriber"))
        #expect(readme.contains("Based on Muesli by Pranav Hari"))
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
