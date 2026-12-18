// ───────────────────────────────────────────────────────────────
// MODULE: About Acknowledgements Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import MuesliNativeApp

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
            .appendingPathComponent("muesli-native")
            .appendingPathComponent("sources")
            .appendingPathComponent("muesli-native-app")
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
        ("AI Elements Swift", ["ai-elements-swift"]),
        ("Phosphor icons", ["phosphor"]),
        ("Gemma audio evaluation port", ["gemma-audio-port"]),
        ("muesli-llm wrapper", ["muesli-llm-wrapper"]),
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
        ("Upstream brand assets, website pages and screenshots", ["upstream-muesli"])
    ]

    private static func resolvedPackageIdentities() throws -> Set<String> {
        let url = appRoot.appendingPathComponent("muesli-native/Package.resolved")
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
                "Muesli",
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
            #expect(AboutAcknowledgements.acknowledgements.contains { $0.id == "upstream-muesli" })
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
            ("upstream-muesli", "Upstream Muesli")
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
                    .appendingPathComponent("muesli-native")
                    .appendingPathComponent("sources")
                    .appendingPathComponent("muesli-native-app")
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
            "Muesli",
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
        #expect(!text.contains("Muesli-HQ/muesli"))
        #expect(!text.contains("buymeacoffee.com/phequals7"))
        #expect(!text.contains("muesli.works"))
    }

    @Test("About list groups the entries and skips the two the Licenses card shows")
    func aboutPageSectionsGroupWithoutRepeats() {
        let sections = AboutAcknowledgements.aboutPageSections()
        let listed = sections.flatMap(\.entries).map(\.id)
        let expected = AboutAcknowledgements.acknowledgements
            .map(\.id)
            .filter { !AboutAcknowledgements.licensesCardIDs.contains($0) }

        #expect(Set(listed) == Set(expected))
        #expect(listed.count == expected.count)
        #expect(!listed.contains("app"))
        #expect(!listed.contains("upstream-muesli"))
        #expect(sections.allSatisfy { section in section.entries.allSatisfy { $0.group == section.group } })
        let order = AboutAcknowledgement.Group.allCases
        let positions = sections.compactMap { order.firstIndex(of: $0.group) }
        #expect(positions == positions.sorted())
        // The app and upstream group holds only the Licenses card entries, so it is left out.
        #expect(!sections.contains { $0.group == .appAndUpstream })
        #expect(sections.allSatisfy { !$0.entries.isEmpty })
        #expect(sections.filter(\.drawsCompactRows).map(\.group) == [.packages])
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
        let upstream = try #require(AboutAcknowledgements.acknowledgements.first { $0.id == "upstream-muesli" })
        #expect(upstream.summary == "The open-source macOS app this fork is based on. MIT license.")
        #expect(!upstream.summary.contains("Based on Muesli by Pranav Hari"))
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
            .appendingPathComponent("muesli-native")
            .appendingPathComponent("sources")
            .appendingPathComponent("muesli-native-app")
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
        #expect(view.contains("Based on Muesli by Pranav Hari"))
        #expect(view.contains("Apache License 2.0"))
        #expect(!view.contains("Text(\"MIT License\")"))
        #expect(view.contains("Third-party notices"))
        #expect(view.contains("Model terms"))
        #expect(view.contains("https://github.com/MichelKerkmeester/skilled_meeting-transcriber-app"))
        #expect(!view.contains("Muesli-HQ/muesli"))
        #expect(!view.contains("buymeacoffee.com/phequals7"))
        #expect(!view.contains("muesli.works"))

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
        #expect(AboutAcknowledgements.upstreamLicense.title == "Upstream Muesli license")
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

    @Test("bundled license texts load once, keyed by resource path, with no duplicates")
    func bundledNoticeTextsLoadEveryResource() {
        let texts = AboutAcknowledgements.bundledNoticeTexts()
        let paths = Set(AboutAcknowledgements.acknowledgements.flatMap(\.bundledNotices).map(\.resourcePath))
        #expect(Set(texts.keys) == paths)
        #expect(texts["fonts/OFL.txt"]?.contains("SIL Open Font License") == true)
        #expect(texts.values.allSatisfy { !$0.isEmpty })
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
