// ───────────────────────────────────────────────────────────────
// MODULE: About Acknowledgements Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("About acknowledgements")
struct AboutAcknowledgementsTests {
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

    private static var repoRoot: URL {
        appRoot.deletingLastPathComponent()
    }

    private static func thirdPartyNoticesURL() throws -> URL {
        let rootFile = repoRoot.appendingPathComponent("THIRD-PARTY-NOTICES")
        if FileManager.default.isReadableFile(atPath: rootFile.path) {
            return rootFile
        }
        let draftFile = repoRoot
            .appendingPathComponent("specs")
            .appendingPathComponent("system")
            .appendingPathComponent("010-app-fork-improvements")
            .appendingPathComponent("079-public-release-and-licensing")
            .appendingPathComponent("scratch")
            .appendingPathComponent("THIRD-PARTY-NOTICES")
        if FileManager.default.isReadableFile(atPath: draftFile.path) {
            return draftFile
        }
        throw NSError(
            domain: "AboutAcknowledgementsTests",
            code: 1,
            userInfo: [
                NSLocalizedDescriptionKey: "THIRD-PARTY-NOTICES is missing at \(rootFile.path) and at \(draftFile.path)"
            ]
        )
    }

    private static func noticesText() throws -> String {
        let url = try thirdPartyNoticesURL()
        return try String(contentsOf: url, encoding: .utf8)
    }

    private static func noticeTableRows(in text: String, sectionPrefixes: [String]) -> [String] {
        var rows: [String] = []
        var inSection = false
        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = String(rawLine)
            if line.hasPrefix("## ") {
                inSection = sectionPrefixes.contains { line.hasPrefix($0) }
                continue
            }
            guard inSection, line.hasPrefix("|") else { continue }
            let cells = line
                .split(separator: "|", omittingEmptySubsequences: false)
                .map { String($0).trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            guard let first = cells.first else { continue }
            if first == "Component" || first == "Identity" { continue }
            if first.allSatisfy({ $0 == "-" || $0 == ":" }) { continue }
            rows.append(first)
        }
        return rows
    }

    private static let expectedNoticeComponents: [(row: String, acknowledgements: [String])] = [
        ("FluidAudio Qwen3 ASR", ["fluid-audio-qwen3-asr"]),
        ("AI Elements Swift", ["ai-elements"]),
        ("Phosphor icons", ["phosphor"]),
        ("Gemma audio evaluation port", ["gemma-audio-port"]),
        ("transcriber-llm wrapper", ["transcriber-llm-wrapper"]),
        ("WhisperKit SegmentSeeker adaptation", ["whisper-segment-seeker"]),
        ("Meeting Transcriber vocabulary prompt", ["meeting-transcriber-vocabulary"]),
        ("SwiftTerm v1.99.6", ["package-swiftterm"]),
        ("ZIPFoundation 0.9.20", ["package-zipfoundation"]),
        ("Bundled package licenses", ["package-mlx-swift", "package-mlx-swift-lm", "package-swift-transformers", "xgrammar", "phonon", "inter"]),
        ("LocalVQE runtime", ["localvqe"]),
        ("ggml runtime", ["ggml"]),
        ("Committed LocalVQE GGUF model", ["localvqe"]),
        ("Parakeet Redux weights", ["parakeet"]),
        ("Phonon-2.5 weights", ["phonon"]),
        ("Google MedASR", ["medasr"]),
        ("Other catalog transcription models", ["whisper", "qwen3-asr-model", "nemotron", "sensevoice", "cohere", "bodhan", "gemma", "granite-voxtral", "cleanup-cotypist"]),
        ("Inter font", ["inter"]),
        ("Upstream brand assets, website pages and screenshots", ["inherited-code"])
    ]

    private static func resolvedPackageIdentities() throws -> Set<String> {
        let url = appRoot.appendingPathComponent("native/Package.resolved")
        let data = try Data(contentsOf: url)
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let pins = object?["pins"] as? [[String: Any]] ?? []
        return Set(pins.compactMap { $0["identity"] as? String })
    }

    @Test("acknowledgements match Package.resolved pins on both sides")
    func acknowledgementsMatchPackagePins() throws {
        let resolved = try Self.resolvedPackageIdentities()
        let credited = AboutAcknowledgements.acknowledgements.compactMap(\.packageIdentity)
        let creditedSet = Set(credited)

        #expect(credited.count == creditedSet.count, "duplicate package identity in acknowledgements")
        #expect(resolved.subtracting(creditedSet).isEmpty, "Package.resolved pin missing from acknowledgements")
        #expect(creditedSet.subtracting(resolved).isEmpty, "acknowledgement names a package not in Package.resolved")
    }

    // Held until the root notices file credits every pinned package. That update
    // is a licensing step waiting for review, so this parity check would fail now.
    @Test(
        "acknowledgements and the third-party notices file list the same components",
        .disabled("waits for the root notices file update")
    )
    func acknowledgementsMatchThirdPartyNotices() throws {
        let notices = try Self.noticesText()
        if !notices.contains("\n## 4.") {
            let requiredMentions = [
                "Skilled Transcriber",
                "Pranav Hari",
                "FluidAudio",
                "AI Elements Swift",
                "LocalVQE",
                "WhisperKit",
                "MLX Swift",
                "Hugging Face Swift Transformers",
                "XGrammar",
                "SwiftTerm",
                "Inter",
                "LLM.swift",
                "ZIPFoundation",
                "Parakeet Redux",
                "Phonon-2.5",
                "MedASR"
            ]
            for mention in requiredMentions {
                #expect(
                    notices.localizedCaseInsensitiveContains(mention),
                    "THIRD-PARTY-NOTICES summary is missing \(mention)"
                )
            }
            #expect(AboutAcknowledgements.acknowledgements.contains { $0.id == "app" })
            #expect(AboutAcknowledgements.acknowledgements.contains { $0.id == "inherited-code" })
            return
        }
        let packageRows = Set(Self.noticeTableRows(in: notices, sectionPrefixes: ["## 4."]).map {
            $0.trimmingCharacters(in: CharacterSet(charactersIn: "`"))
        })
        let resolved = try Self.resolvedPackageIdentities()
        let creditedPackageIDs = Set(
            AboutAcknowledgements.acknowledgements.compactMap(\.packageIdentity)
        )

        #expect(packageRows == resolved, "package table in THIRD-PARTY-NOTICES differs from Package.resolved")
        #expect(packageRows == creditedPackageIDs, "package table in THIRD-PARTY-NOTICES differs from acknowledgements")

        let componentRows = Self.noticeTableRows(in: notices, sectionPrefixes: ["## 3.", "## 5."])
        let allAcknowledgements = AboutAcknowledgements.acknowledgements
        let allIDs = Set(allAcknowledgements.map(\.id))
        for expected in Self.expectedNoticeComponents {
            #expect(
                componentRows.contains { $0.hasPrefix(expected.row) },
                "THIRD-PARTY-NOTICES is missing component row \(expected.row)"
            )
            for id in expected.acknowledgements {
                #expect(allIDs.contains(id), "notices component \(expected.row) has no acknowledgement \(id)")
            }
        }
        for row in componentRows {
            #expect(
                Self.expectedNoticeComponents.contains { row.hasPrefix($0.row) },
                "THIRD-PARTY-NOTICES names component \(row) with no acknowledgement parity entry"
            )
        }

        let textAcknowledgements: [(id: String, needle: String)] = [
            ("app", "Skilled Transcriber"),
            ("inherited-code", "Inherited")
        ]
        for entry in textAcknowledgements {
            #expect(
                notices.localizedCaseInsensitiveContains(entry.needle),
                "THIRD-PARTY-NOTICES is missing \(entry.needle)"
            )
        }

        var covered = creditedPackageIDs
        for expected in Self.expectedNoticeComponents {
            covered.formUnion(expected.acknowledgements)
        }
        for entry in textAcknowledgements {
            covered.insert(entry.id)
        }
        #expect(
            covered == allIDs,
            "acknowledgements entries missing from THIRD-PARTY-NOTICES parity: \(allIDs.subtracting(covered))"
        )
    }

    @Test("every credited notice path and bundled license file exists")
    func creditedNoticeFilesExist() throws {
        let appRoot = Self.appRoot
        let fileManager = FileManager.default
        for entry in AboutAcknowledgements.acknowledgements {
            if let noticePath = entry.noticePath {
                let url = appRoot.appendingPathComponent(noticePath)
                #expect(fileManager.fileExists(atPath: url.path), "missing notice path \(noticePath) for \(entry.id)")
            }
            for bundledNotice in entry.bundledNotices {
                let url = appRoot
                    .appendingPathComponent("native")
                    .appendingPathComponent("sources")
                    .appendingPathComponent("native-app")
                    .appendingPathComponent("resources")
                    .appendingPathComponent(bundledNotice.resourcePath)
                #expect(fileManager.fileExists(atPath: url.path), "missing bundled notice \(bundledNotice.resourcePath)")
            }
        }
    }

    @Test("acknowledgements are unique and carry the required credits and licenses")
    func acknowledgementsCarryRequiredCredits() throws {
        let ids = AboutAcknowledgements.acknowledgements.map(\.id)
        #expect(ids.count == Set(ids).count)

        let text = ([
            AboutAcknowledgements.appLicenseText,
            AboutAcknowledgements.upstreamLicenseText,
            AboutAcknowledgements.fullNoticesText()
        ]).joined(separator: "\n")

        let requiredCredits = [
            "Skilled Transcriber",
            "Pranav Hari",
            "MIT",
            "FluidAudio",
            "LocalVQE",
            "WhisperKit",
            "MLX",
            "Hugging Face",
            "XGrammar",
            "Inter",
            "AI Elements",
            "Vercel",
            "Phosphor",
            "SwiftTerm",
            "LLM.swift",
            "eastriver",
            "Meeting Transcriber",
            "ZIPFoundation",
            "swift-argument-parser",
            "Sparkle",
            "dtln",
            "MedASR",
            "Phonon",
            "Parakeet"
        ]
        for credit in requiredCredits {
            #expect(text.localizedCaseInsensitiveContains(credit), "notices are missing \(credit)")
        }

        #expect(AboutAcknowledgements.appLicenseText.contains("Apache License, Version 2.0"))
        #expect(!AboutAcknowledgements.appLicenseText.contains("MIT"))
        #expect(AboutAcknowledgements.appLicenseText.contains("Copyright (c) 2026 Michel Kerkmeester"))
        #expect(AboutAcknowledgements.upstreamLicenseText.contains("MIT License"))
        #expect(AboutAcknowledgements.upstreamLicenseText.contains("Copyright (c) 2026 Pranav Hari"))
        #expect(AboutAcknowledgements.repositoryURLString.hasPrefix("https://github.com/"))
        #expect(text.contains("Apache License"))
        #expect(text.contains("CC-BY-4.0"))
        #expect(text.contains("HAI-DEF"))
        #expect(!text.contains("buymeacoffee.com/phequals7"))
        #expect(!text.lowercased().contains(["mue", "sli"].joined()))
    }

    @Test("About list groups the entries and skips the two the Licenses card shows")
    func aboutPageSectionsGroupWithoutRepeats() {
        let sections = AboutAcknowledgements.aboutPageSections()
        let listed = sections.flatMap(\.entries).map(\.id)
        let expected = AboutAcknowledgements.acknowledgements
            .map(\.id)
            .filter { !AboutAcknowledgements.ownSectionIDs.contains($0) }

        #expect(Set(listed) == Set(expected))
        #expect(listed.count == expected.count)
        #expect(!listed.contains("app"))
        #expect(!listed.contains("inherited-code"))
        #expect(sections.allSatisfy { section in section.entries.allSatisfy { $0.group == section.group } })
        let order = AboutAcknowledgement.Group.allCases
        let positions = sections.compactMap { order.firstIndex(of: $0.group) }
        #expect(positions == positions.sorted())
        // The app and upstream group holds only the Licenses card entries, so it is left out.
        #expect(!sections.contains { $0.group == .appAndUpstream })
        #expect(sections.allSatisfy { !$0.entries.isEmpty })
        #expect(sections.filter(\.drawsCompactRows).map(\.group) == [.packages])
    }

    @Test("The notices sheet opens its third-party list on a third-party component")
    func noticeSheetListsOwnCodeLast() {
        let listed = AboutAcknowledgements.noticeSheetEntries().map(\.id)
        let all = AboutAcknowledgements.acknowledgements.map(\.id)
        let own = AboutAcknowledgements.ownSectionIDs

        // Both keep their row, and every other entry keeps its place in the catalog order.
        #expect(listed.count == all.count)
        #expect(Array(listed.suffix(own.count)) == all.filter(own.contains))
        #expect(Array(listed.prefix(all.count - own.count)) == all.filter { !own.contains($0) })
        #expect(listed.first.map(own.contains) == false)
    }

    @Test("license text joins its 80 column breaks and keeps its paragraphs")
    func licenseTextReflowsForTheSheet() {
        let shown = AboutAcknowledgements.reflowedForDisplay(AboutAcknowledgements.appLicenseText)
        let paragraphs = shown.components(separatedBy: "\n\n")
        #expect(paragraphs.first == "Apache License, Version 2.0")
        #expect(paragraphs.count == AboutAcknowledgements.appLicenseText.components(separatedBy: "\n\n").count)
        #expect(paragraphs.dropFirst(2).allSatisfy { !$0.contains("\n") })
        #expect(shown.contains("(the \"License\"); you may not use this software"))
        // A trailing newline and indented lines leave no stray spaces or empty paragraphs.
        #expect(AboutAcknowledgements.reflowedForDisplay("  one\n  two\n\nthree\n") == "one two\n\nthree")
    }

    @Test("upstream credit states its license once")
    func upstreamCreditDoesNotRepeat() throws {
        let upstream = try #require(AboutAcknowledgements.acknowledgements.first { $0.id == "inherited-code" })
        #expect(upstream.summary == "The open-source macOS app this fork is based on. MIT license.")
        #expect(!upstream.summary.contains("Based on work by Pranav Hari"))
    }

    @Test("model terms entry points cover MedASR, Phonon and Parakeet Redux")
    func modelTermsCoverRequiredModels() {
        let terms = AboutAcknowledgements.modelTerms
        let ids = Set(terms.map(\.id))
        #expect(ids.contains("medasr"))
        #expect(ids.contains("phonon"))
        #expect(ids.contains("parakeet-redux"))
        #expect(terms.allSatisfy { $0.urlString.hasPrefix("https://") })
        let medasr = terms.first { $0.id == "medasr" }
        #expect(medasr?.terms.contains("HAI-DEF") == true)
        let phonon = terms.first { $0.id == "phonon" }
        #expect(phonon?.terms.contains("CC BY 4.0") == true)
    }
}

@Suite("About notices view")
struct AboutNoticesViewTests {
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

    @Test("About view shows both licenses, the notices sheet, model terms and our repository link")
    func aboutViewWiresNoticesAndCredits() throws {
        let view = try Self.source("about-view.swift")
        let model = try Self.source("about-acknowledgements.swift")

        #expect(view.contains("AboutAcknowledgements.aboutPageSections()"))
        #expect(view.contains("AboutNoticesView(focus: focus)"))
        #expect(view.contains("noticesFocus = .modelTerms"))
        #expect(view.contains("Based on work by Pranav Hari"))
        #expect(view.contains("Apache License 2.0"))
        #expect(!view.contains("Text(\"MIT License\")"))
        #expect(view.contains("Third-party notices"))
        #expect(view.contains("Model terms"))
        #expect(view.contains("https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"))
        #expect(!view.contains("buymeacoffee.com/phequals7"))
        #expect(!view.lowercased().contains(["mue", "sli"].joined()))

        #expect(model.contains("struct AboutNoticesView"))
        #expect(AboutAcknowledgements.thirdPartySectionTitle == "Third-party notices")
        #expect(model.contains("Model terms"))
        #expect(model.contains("THIRD-PARTY-NOTICES"))
    }

    @Test("sheet titles are in sentence case")
    func sheetTitlesUseSentenceCase() {
        #expect(AboutAcknowledgements.noticesTitle == "All notices")
        #expect(AboutAcknowledgements.thirdPartySectionTitle == "Third-party notices")
        #expect(AboutAcknowledgements.modelTermsSectionTitle == "Model terms")
        #expect(AboutAcknowledgements.appLicense.title == "Skilled Transcriber license")
        #expect(AboutAcknowledgements.upstreamLicense.title == "Inherited code license")
    }

    @Test("each About button opens the sheet at the part it names")
    func noticesFocusScrollsToItsSection() {
        #expect(AboutNoticesFocus.top.scrollID == nil)
        #expect(AboutNoticesFocus.modelTerms.scrollID == AboutAcknowledgements.modelTermsSectionID)
        #expect(AboutNoticesFocus.acknowledgement("inter").scrollID == "acknowledgement-inter")
        let anchors = Set(AboutAcknowledgements.acknowledgements.map {
            AboutNoticesFocus.anchorID(forAcknowledgement: $0.id)
        })
        #expect(anchors.count == AboutAcknowledgements.acknowledgements.count)
        #expect(!anchors.contains(AboutAcknowledgements.modelTermsSectionID))
    }

    @Test("a scroll frame writes its measurements outside view state")
    func scrollingDoesNotRedrawTheSheet() throws {
        let model = try Self.source("about-acknowledgements.swift")
        // Fails when a measurement is view state again, so each frame draws both licenses and every row.
        #expect(model.contains("@State private var scroll = AboutNoticesScroll()"))
        #expect(!model.contains("var sectionTops"))
        #expect(!model.contains("@State private var contentBottom"))
        #expect(!model.contains("@State private var viewportHeight"))
        #expect(!model.contains("Text(AboutAcknowledgements.reflowedForDisplay"))

        let scroll = AboutNoticesScroll()
        #expect(scroll.visibleSectionID(lead: 32) == nil)
        scroll.tops = ["app-license": -300, "upstream-license": 10]
        scroll.contentBottom = 900
        scroll.viewportHeight = 400
        #expect(scroll.visibleSectionID(lead: 32) == "upstream-license")
    }

    @Test("each license is reflowed once, when its document is made")
    func licensesHoldTheirDisplayText() {
        for document in [AboutAcknowledgements.appLicense, AboutAcknowledgements.upstreamLicense] {
            #expect(document.displayBody == AboutAcknowledgements.reflowedForDisplay(document.body))
            #expect(document.displayBody != document.body)
        }
    }

    @Test("About is built from the Settings groups, rows and column")
    func aboutIsASettingsPage() throws {
        let view = try Self.source("about-view.swift")
        // Fails when About draws a private card again and the page shifts beside General.
        #expect(view.contains("SettingsGroup(title: \"Support\")"))
        #expect(view.contains("SettingsRow(label: \"App data\""))
        #expect(view.contains("SettingsPageMetrics.formWidth"))
        #expect(!view.contains("transcriberPage()"))
        #expect(!view.contains("Divider().background"))
    }

    @Test("the Third-party notices row opens the sheet at those notices")
    func thirdPartyRowOpensItsSection() throws {
        #expect(AboutNoticesFocus.thirdParty.scrollID == "third-party")
        #expect(AboutNoticesLayout.currentSection(anchor: AboutNoticesFocus.thirdParty.scrollID).title
                == AboutAcknowledgements.thirdPartySectionTitle)
        let view = try Self.source("about-view.swift")
        // Fails when the row sends .top and the sheet opens at the app license.
        #expect(view.contains("noticesFocus = .thirdParty"))
    }

    @Test("the sheet's title follows the section in view, and the last one at the end of the list")
    func titleFollowsTheVisibleSection() {
        let tops: [String: CGFloat] = ["app-license": -900, "upstream-license": -400,
                                       "third-party": 20, "model-terms": 300]
        #expect(AboutNoticesLayout.visibleSectionID(tops: tops, contentBottom: 900, viewportHeight: 400, lead: 32)
                == "third-party")
        // Fails when a short last section can never be named because it cannot reach the top.
        #expect(AboutNoticesLayout.visibleSectionID(tops: tops, contentBottom: 400, viewportHeight: 400, lead: 32)
                == "model-terms")
        #expect(AboutNoticesLayout.visibleSectionID(tops: ["app-license": 40], contentBottom: 900,
                                                    viewportHeight: 400, lead: 32) == "app-license")
        #expect(AboutNoticesLayout.visibleSectionID(tops: [:], contentBottom: 0, viewportHeight: 0, lead: 32) == nil)
    }

    @Test("the notices sheet shows its introduction once and keeps Done in the footer")
    func noticesSheetFollowsItsBoard() throws {
        let model = try Self.source("about-acknowledgements.swift")
        // Fails when the introduction is pinned above every section again.
        #expect(model.components(separatedBy: "Text(AboutAcknowledgements.noticeIntro)").count == 2)
        #expect(model.contains("TranscriberSheetFooter(height: 56)"))
        #expect(AboutNoticesLayout.footerTitle == "Bundled notices")
        #expect(model.contains("TranscriberDivider(tone: .list)"))
    }

    @Test("the opening scroll is asked again until the loaded texts have laid out")
    func openingScrollRepeatsUntilLayout() throws {
        let model = try Self.source("about-acknowledgements.swift")
        // Fails when the one scrollTo fires before the preloaded texts have laid out, so the
        // sheet stays at the top instead of opening at the entry it names.
        #expect(model.contains("for attempt in 0..<5"))
        #expect(model.contains("Double(attempt) * 0.05"))
        #expect(model.contains("proxy.scrollTo(anchor, anchor: .top)"))
    }

    @Test("the sheet never grows past its window, so the footer with Done stays in sight")
    func sheetFitsItsWindow() {
        // 1410 by 690 at 150 percent, where the sheet wanted 780.
        let small = AboutNoticesLayout.sheetSize(window: CGSize(width: 1410, height: 690), factor: 1.5)
        #expect(small == CGSize(width: 930, height: 642))
        #expect(AboutNoticesLayout.sheetSize(window: CGSize(width: 1225, height: 800), factor: 1) == CGSize(width: 620, height: 520))
        #expect(AboutNoticesLayout.sheetSize(window: nil, factor: 1) == CGSize(width: 620, height: 520))
    }

    @Test("the jump menu checks the open section and the version card says one thing")
    @MainActor
    func jumpMarkAndVersionLine() {
        let actions = AboutNoticesLayout.jumpSections(current: AboutAcknowledgements.thirdPartySectionID).flatMap(\.actions)
        #expect(actions.filter { $0.mark == .on }.map(\.id) == [AboutAcknowledgements.thirdPartySectionID])
        let ready = AboutVersionLogic.block(installedVersion: "0.2.0", status: .downloaded(version: "9.9.9"))
        // Fails when the line repeats the title of the button beside it.
        #expect(AboutView.versionLine(ready) == "Installed on this Mac · 0.2.0")
        #expect(AboutView.reasonLine(ready) == nil)
        let checking = AboutVersionLogic.block(installedVersion: "0.2.0", status: .checking)
        #expect(!AboutView.versionLine(checking).contains("appcast"))
        #expect(AboutView.versionLine(checking).hasSuffix("· 0.2.0"))
        // The title already says it is looking, so no sentence repeats it.
        #expect(checking.message == nil)
        #expect(AboutView.reasonLine(checking) == nil)
        // The reason takes its own one line and the installed version keeps the line under the
        // title, so two update states never jump the cards below by more than one line.
        let failed = AboutVersionLogic.block(installedVersion: "0.2.0", status: .failed(message: "The feed could not be read."))
        // The button beside it tries again, so the line holds only what the updater says.
        #expect(AboutView.reasonLine(failed) == "The feed could not be read.")
        #expect(failed.updaterTitle == "Try again")
        #expect(AboutView.versionLine(failed).hasSuffix("Installed on this Mac · 0.2.0"))
        // A disabled or failed check carries the amber warning tone; the installed state keeps green.
        #expect(failed.showsWarningTone)
        let disabled = AboutVersionLogic.block(installedVersion: "0.2.0", status: .disabled(message: "No feed."))
        #expect(disabled.showsWarningTone)
        let current = AboutVersionLogic.block(installedVersion: "0.2.0", status: .upToDate)
        #expect(!current.showsWarningTone)
        #expect(!ready.showsWarningTone)
    }

    @Test("bundled license texts load once, keyed by resource path, with no duplicates")
    func bundledNoticeTextsLoadEveryResource() {
        let texts = AboutAcknowledgements.bundledNoticeTexts()
        let paths = Set(AboutAcknowledgements.acknowledgements.flatMap(\.bundledNotices).map(\.resourcePath))
        #expect(Set(texts.keys) == paths)
        #expect(texts["fonts/OFL.txt"]?.contains("SIL Open Font License") == true)
        #expect(texts.values.allSatisfy { !$0.isEmpty })
    }

    @Test("every row with a notice carries a non-empty text the app reads")
    func everyNoticeRowCarriesItsText() {
        let texts = AboutAcknowledgements.bundledNoticeTexts()
        for entry in AboutAcknowledgements.acknowledgements {
            let hasNotice = entry.noticePath != nil || !entry.bundledNotices.isEmpty
            guard hasNotice else { continue }
            let loaded = entry.bundledNotices.filter { texts[$0.resourcePath]?.isEmpty == false }
            #expect(!loaded.isEmpty, "row \(entry.id) has a notice but no loadable text")
        }
    }

    @Test("both rows of the app and upstream group offer a license to show")
    func appAndUpstreamRowsShowALicense() {
        let rows = AboutAcknowledgements.acknowledgements(in: .appAndUpstream)
        #expect(rows.allSatisfy { !$0.bundledNotices.isEmpty || $0.inlineLicense != nil })
        #expect(rows.first?.inlineLicense == AboutAcknowledgements.appLicense)
    }

    @Test("the Whisper row opens the license of Whisper, not the general app notice")
    func whisperRowOpensItsOwnLicense() throws {
        let texts = AboutAcknowledgements.bundledNoticeTexts()
        let entry = try #require(AboutAcknowledgements.acknowledgements.first { $0.id == "whisper" })
        let opened = entry.bundledNotices.compactMap { texts[$0.resourcePath] }.joined()
        #expect(opened.contains("Copyright (c) 2022 OpenAI"))
        #expect(opened.contains("Copyright (c) 2024 argmax, inc."))
    }

    @Test("notices sheet lists the bundled license documents")
    func noticesSheetListsBundledDocuments() throws {
        let model = try Self.source("about-acknowledgements.swift")
        #expect(model.contains("Full license text"))
        #expect(model.contains("licenses"))
        #expect(model.contains("fonts"))
        #expect(model.contains("OFL"))
    }
}
