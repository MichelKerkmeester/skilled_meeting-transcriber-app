// ───────────────────────────────────────────────────────────────
// MODULE: Design System Convention Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

/// The design-system convention suite. Raw layout and type literals are counted per main-window
/// source file and compared with `design-system-baseline.tsv`, so a count may fall but never rise.
/// Look-alike recipes and private style declarations are hard failures from day one. Every
/// remaining plain-button allowlist entry carries a reason and the suite prints the allowlist size.
@Suite("Design system conventions")
struct DesignSystemConventionTests {
    /// The same exempt prefixes the UI polish suite uses, plus the design-system files themselves.
    static let exemptPrefixes: [String] = [
        "notch-", "accessibility-permission-guide", "computer-use-question.swift",
        "models-view.swift", "control-styles.swift", "theme.swift",
        "accent-palette.swift", "floating-",
        "dictation-indicator", "recording-indicator", "insights-share-view.swift",
    ]

    struct Rule {
        let name: String
        let pattern: String
        let zeroPattern: String?
    }

    static let rules: [Rule] = [
        Rule(name: "font", pattern: #"(\.font\(\.system\(size:|TranscriberTheme\.font\(size: *[0-9])"#, zeroPattern: nil),
        Rule(name: "radius", pattern: #"cornerRadius: *(rem\()?[0-9]"#, zeroPattern: nil),
        Rule(name: "padding", pattern: #"\.padding\((\.[a-zA-Z]+, *)?(rem\()?[0-9]"#, zeroPattern: nil),
        Rule(name: "spacing", pattern: #"spacing: *(rem\()?[0-9]"#, zeroPattern: #"spacing:\s*(rem\()?0\b"#),
        Rule(name: "color", pattern: #"Color\(hex:|Color\((white|red):|Color\.(white|black)|NSColor\."#, zeroPattern: nil),
        Rule(name: "shorthandColor", pattern: #"(^|[^A-Za-z0-9_])\.(black|white)\b"#, zeroPattern: nil),
        Rule(name: "prefixedRem", pattern: #"(^|[^A-Za-z0-9_])(?:-rem\([0-9]|rem\(-[0-9])"#, zeroPattern: nil),
        Rule(name: "radiusArgument", pattern: #"(^|[^A-Za-z0-9_])radius: *-?(rem\(-?)?[0-9]"#, zeroPattern: nil),
        Rule(name: "plain", pattern: #"\.buttonStyle\(\.plain\)"#, zeroPattern: nil),
        Rule(name: "divider", pattern: #"\bDivider\(\)"#, zeroPattern: nil),
    ]

    static var repo: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    static var sources: URL { repo.appendingPathComponent("native/sources/native-app") }
    static var baselineURL: URL { URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("design-system-baseline.tsv") }

    /// The design-system tier folders share the main-window scan, so a component moved into the
    /// design system stays counted by the raw-literal ratchet instead of falling out of it.
    static let designSystemTierPrefixes: [String] = [
        "design-system/atoms/", "design-system/molecules/", "design-system/organisms/",
    ]

    static func mainWindowSources() throws -> [String: String] {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { path in
            guard path.hasSuffix(".swift") else { return false }
            if path.hasPrefix("design-system/"),
               !designSystemTierPrefixes.contains(where: { path.hasPrefix($0) }) {
                return false
            }
            let name = (path as NSString).lastPathComponent
            return !exemptPrefixes.contains { name.hasPrefix($0) }
        }.sorted()
        var result: [String: String] = [:]
        for path in paths {
            result[path] = try String(contentsOf: sources.appendingPathComponent(path), encoding: .utf8)
        }
        return result
    }

    static func scan(_ sources: [String: String]) throws -> [String: [String: Int]] {
        let compiled = try rules.map { rule in
            (rule.name, try NSRegularExpression(pattern: rule.pattern),
             try rule.zeroPattern.map { try NSRegularExpression(pattern: $0) })
        }
        var counts: [String: [String: Int]] = [:]
        for (file, text) in sources {
            for line in text.components(separatedBy: "\n") {
                let range = NSRange(line.startIndex..., in: line)
                for (name, regex, zeroRegex) in compiled {
                    guard regex.firstMatch(in: line, range: range) != nil else { continue }
                    if let zeroRegex, zeroRegex.firstMatch(in: line, range: range) != nil { continue }
                    counts[name, default: [:]][file, default: 0] += 1
                }
            }
        }
        return counts
    }

    static func loadBaseline() throws -> [String: [String: Int]] {
        var baseline: [String: [String: Int]] = [:]
        let text = try String(contentsOf: baselineURL, encoding: .utf8)
        for line in text.components(separatedBy: "\n") where !line.isEmpty && !line.hasPrefix("#") && !line.hasPrefix("rule\t") {
            let parts = line.components(separatedBy: "\t")
            guard parts.count == 3, let count = Int(parts[2]) else { continue }
            baseline[parts[0], default: [:]][parts[1]] = count
        }
        return baseline
    }

    static func baselineViolations(_ counts: [String: [String: Int]], baseline: [String: [String: Int]]) -> [String] {
        var findings: [String] = []
        for (rule, files) in counts.sorted(by: { $0.key < $1.key }) {
            for (file, count) in files.sorted(by: { $0.key < $1.key }) {
                let allowed = baseline[rule]?[file] ?? 0
                if count > allowed {
                    findings.append("\(rule) \(file): \(count) > baseline \(allowed)")
                }
            }
        }
        return findings
    }

    struct AllowlistEntry {
        let rule: String
        let file: String
        let reason: String
    }

    /// Chromeless `.buttonStyle(.plain)` sites stay only where the control draws its own pointer and
    /// focus behaviour. Every entry names a durable reason.
    static let allowlist: [AllowlistEntry] = [
        AllowlistEntry(rule: "plain", file: "about-view.swift", reason: "chromeless hit area on a custom page control"),
        AllowlistEntry(rule: "plain", file: "activity-feed-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "activity-list-layout.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "chat-popover-chrome.swift", reason: "chromeless hit area inside custom chat chrome"),
        AllowlistEntry(rule: "plain", file: "chat-settings-inspector.swift", reason: "chromeless hit area inside custom chat chrome"),
        AllowlistEntry(rule: "plain", file: "claude-logo-shape.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "dictation-formatting-settings-view.swift", reason: "chromeless hit area on a custom page control"),
        AllowlistEntry(rule: "plain", file: "dictionary-browser-views.swift", reason: "chromeless hit area inside a custom table or row cell"),
        AllowlistEntry(rule: "plain", file: "dictionary-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "failed-dictations-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "feature-tour-view.swift", reason: "chromeless hit area on a custom page control"),
        AllowlistEntry(rule: "plain", file: "granola-import-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "iphone-bridge-card.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "live-transcript-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "local-storage-usage-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "meeting-chat-view.swift", reason: "chromeless hit area inside custom chat chrome"),
        AllowlistEntry(rule: "plain", file: "meeting-detail-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "meeting-notes-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "meeting-participants-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "meeting-screen-source-picker.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "meeting-speaker-assignment-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "meeting-templates-manager-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "meeting-templates-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/date-field.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/form-parts.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/attachment.swift", reason: "chromeless hit area on the remove button that draws its own glyph"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/attachment-preview.swift", reason: "chromeless hit area on the remove button that draws its own glyph"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/disclosure.swift", reason: "chromeless hit area on the disclosure trigger that draws its own chevron"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/source-passage.swift", reason: "chromeless hit area on the passage row that draws its own surface and edge"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/person-card.swift", reason: "chromeless hit area on the person card trigger that draws its own ring"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/search-bar.swift", reason: "chromeless hit area on the search clear button that draws its own hover glyph"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/section-header.swift", reason: "chromeless hit area on the disclosure header that draws its own chevron"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/segmented-control.swift", reason: "chromeless hit area on a custom segmented control that draws its own track and indicator"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/side-panel.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/recording-indicator-picker.swift", reason: "chromeless hit area on a custom radio row that draws its own selection and focus"),
        AllowlistEntry(rule: "plain", file: "design-system/molecules/toolbar-tabs.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/meetings-folder-browser.swift", reason: "chromeless hit area inside a custom table or row cell"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/action-panel.swift", reason: "chromeless hit area inside the shared action panel rows and tip"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/editable-table.swift", reason: "chromeless hit area inside a custom table or row cell"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/item-context-menu.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "meetings-view.swift", reason: "chromeless hit area on the removable person filter chip"),
        AllowlistEntry(rule: "plain", file: "onboarding-view.swift", reason: "chromeless hit area on a selectable card that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "people-table.swift", reason: "chromeless hit area inside a custom table or row cell"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/quill-answer-panel.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "search-results-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "settings-page.swift", reason: "chromeless hit area on a custom page control"),
        AllowlistEntry(rule: "plain", file: "shortcuts-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "transcript-bubble.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
    ]

    // MARK: - Look-alike recipes

    static func windowLines(around lineIndex: Int, in lines: [String], before: Int, after: Int) -> [String] {
        let lower = max(0, lineIndex - before)
        let upper = min(lines.count, lineIndex + after + 1)
        return Array(lines[lower..<upper])
    }

    static func badgeRecipeSites(in sources: [String: String]) -> [(file: String, line: Int)] {
        var sites: [(String, Int)] = []
        for (file, text) in sources.sorted(by: { $0.key < $1.key }) {
            let lines = text.components(separatedBy: "\n")
            for (index, line) in lines.enumerated() where line.contains("surfacePrimary") {
                let window = windowLines(around: index, in: lines, before: 8, after: 8).joined(separator: "\n")
                let wider = windowLines(around: index, in: lines, before: 12, after: 24).joined(separator: "\n")
                guard window.contains("cornerRadius: TranscriberTheme.cornerSmall"),
                      window.contains("font(size: 11") else { continue }
                if wider.contains("Button(action") || wider.contains("buttonStyle") || wider.contains("onHover") { continue }
                sites.append((file, index + 1))
            }
        }
        return sites
    }

    static func cardRecipeSites(in sources: [String: String]) -> [(file: String, line: Int)] {
        var sites: [(String, Int)] = []
        let largeRadius = try? NSRegularExpression(pattern: #"cornerRadius:\s*rem\((1[4-9]|[2-9][0-9])\)"#)
        for (file, text) in sources.sorted(by: { $0.key < $1.key }) {
            if file == "custom-panel.swift" { continue }
            let lines = text.components(separatedBy: "\n")
            for (index, line) in lines.enumerated() where line.contains("backgroundRaised") {
                let window = windowLines(around: index, in: lines, before: 6, after: 10).joined(separator: "\n")
                guard window.contains("strokeBorder") || window.contains(".stroke(") else { continue }
                let hasLarge = window.contains("cornerLarge")
                    || (largeRadius?.firstMatch(in: window, range: NSRange(window.startIndex..., in: window)) != nil)
                guard hasLarge, !window.contains("floats") else { continue }
                sites.append((file, index + 1))
            }
        }
        return sites
    }

    static func privateStyleSites(in sources: [String: String]) -> [(file: String, line: Int)] {
        var sites: [(String, Int)] = []
        guard let regex = try? NSRegularExpression(pattern: #"struct\s+\w+\s*:\s*(Primitive)?(ButtonStyle|ToggleStyle)"#) else { return [] }
        for (file, text) in sources.sorted(by: { $0.key < $1.key }) {
            for (index, line) in text.components(separatedBy: "\n").enumerated() {
                if regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil {
                    sites.append((file, index + 1))
                }
            }
        }
        return sites
    }

    // MARK: - Tests

    @Test("raw values never rise above the baseline")
    func ratchetHolds() throws {
        let sources = try Self.mainWindowSources()
        let counts = try Self.scan(sources)
        let baseline = try Self.loadBaseline()
        let findings = Self.baselineViolations(counts, baseline: baseline)
        let totals = counts.mapValues { $0.values.reduce(0, +) }
        print("DESIGN-SYSTEM-CONVENTION raw_totals=\(totals.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " "))")
        print("DESIGN-SYSTEM-CONVENTION baseline_files=\(baseline.values.map { $0.count }.reduce(0, +)) allowlist_entries=\(Self.allowlist.count)")
        #expect(findings.isEmpty, "\(findings.joined(separator: "; "))")
    }

    @Test("the design-system tier sources stay in the ratchet scan and baseline")
    func designSystemTierSourcesStayCounted() throws {
        let sources = try Self.mainWindowSources()
        let baseline = try Self.loadBaseline()
        let counts = try Self.scan(sources)
        for path in [
            "design-system/organisms/sort-chip.swift",
            "design-system/organisms/date-field.swift",
            "design-system/organisms/editable-table.swift",
        ] {
            #expect(sources[path] != nil, "\(path) left the scan")
        }
        #expect(counts["plain"]?["design-system/organisms/editable-table.swift"] == 3)
        #expect((counts["spacing"]?["design-system/organisms/editable-table.swift"] ?? 0) == 0)
        #expect(baseline["plain"]?["design-system/organisms/editable-table.swift"] == 3)
        #expect(baseline["plain"]?["design-system/organisms/date-field.swift"] == 4)
        #expect(!sources.keys.contains { $0.hasPrefix("design-system/tokens/") })
        #expect(!sources.keys.contains("design-system/components-screen.swift"))
    }

    @Test("the extended rules catch shorthand colors, signed rem calls and radius arguments")
    func extendedRulesCatchLiteralForms() throws {
        let planted = ["planted.swift": """
        .shadow(color: .black.opacity(0.8), radius: rem(25), y: rem(18))
        .padding(.trailing, -rem(4))
        .padding(rem(-3))
        .background(TranscriberSelectionPlate(isSelected: true, radius: rem(7)))
        """]
        let counts = try Self.scan(planted)
        #expect(counts["shorthandColor"]?["planted.swift"] == 1)
        #expect(counts["prefixedRem"]?["planted.swift"] == 2)
        #expect(counts["radiusArgument"]?["planted.swift"] == 2)
    }

    @Test("adding one raw corner radius fails the ratchet and removing it passes")
    func ratchetCatchesPlantedRadius() throws {
        let baseline = try Self.loadBaseline()
        let current = try Self.scan(try Self.mainWindowSources())
        #expect(Self.baselineViolations(current, baseline: baseline).isEmpty)
        var planted = current
        let file = "about-view.swift"
        planted["radius", default: [:]][file, default: 0] += 1
        #expect(!Self.baselineViolations(planted, baseline: baseline).isEmpty)
        planted["radius"]?[file] = current["radius"]?[file] ?? 0
        #expect(Self.baselineViolations(planted, baseline: baseline).isEmpty)
    }

    @Test("no private button or toggle style lives outside the design system")
    func noPrivateStyles() throws {
        let sources = try Self.mainWindowSources()
        let all = try Self.allSources().filter { !$0.key.hasPrefix("design-system/") }
        let sites = Self.privateStyleSites(in: all)
        #expect(sites.isEmpty, "\(sites.map { "\($0.file):\($0.line)" }.joined(separator: ", "))")
        #expect(!sources.isEmpty)
    }

    @Test("a planted card recipe fails the convention")
    func cardRecipeCaught() throws {
        let planted = ["planted.swift": """
        struct Planted: View {
            var body: some View {
                Text("Card")
                    .padding(16)
                    .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge))
                    .overlay { RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge).strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1) }
            }
        }
        """]
        #expect(!Self.cardRecipeSites(in: planted).isEmpty)
        let pageSources = try Self.mainWindowSources().filter { !$0.key.hasPrefix("design-system/") }
        let live = Self.cardRecipeSites(in: pageSources)
        #expect(live.isEmpty, "\(live.map { "\($0.file):\($0.line)" }.joined(separator: ", "))")
    }

    @Test("a planted badge recipe fails the convention")
    func badgeRecipeCaught() throws {
        let planted = ["planted.swift": """
        struct PlantedBadge: View {
            var body: some View {
                HStack(spacing: 3) {
                    Text("Active").font(TranscriberTheme.font(size: 11, weight: .medium))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            }
        }
        """]
        #expect(!Self.badgeRecipeSites(in: planted).isEmpty)
        let pageSources = try Self.mainWindowSources().filter { !$0.key.hasPrefix("design-system/") }
        let live = Self.badgeRecipeSites(in: pageSources)
        #expect(live.isEmpty, "\(live.map { "\($0.file):\($0.line)" }.joined(separator: ", "))")
    }

    @Test("every remaining plain button is allowlisted with a reason")
    func plainButtonAllowlist() throws {
        let baseline = try Self.loadBaseline()
        var allowedFiles = Set<String>()
        for entry in Self.allowlist {
            #expect(!entry.reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(entry.file) has no reason")
            if entry.rule == "plain" { allowedFiles.insert(entry.file) }
        }
        let plainFiles = Set((baseline["plain"] ?? [:]).keys)
        let missing = plainFiles.subtracting(allowedFiles)
        #expect(missing.isEmpty, "plain buttons without an allowlist reason: \(missing.sorted())")
        let stale = allowedFiles.subtracting(plainFiles)
        print("DESIGN-SYSTEM-CONVENTION allowlist_entries=\(Self.allowlist.count) allowlist_plain_files=\(allowedFiles.count) plain_sites=\(baseline["plain"]?.values.reduce(0, +) ?? 0) stale=\(stale.count)")
    }

    @Test("every rule report is printed with its baseline count")
    func reportsRuleCounts() throws {
        let counts = try Self.scan(try Self.mainWindowSources())
        let baseline = try Self.loadBaseline()
        for rule in Self.rules {
            let current = counts[rule.name]?.values.reduce(0, +) ?? 0
            let allowed = baseline[rule.name]?.values.reduce(0, +) ?? 0
            print("DESIGN-SYSTEM-CONVENTION \(rule.name): current=\(current) baseline=\(allowed)")
            #expect(current <= allowed, "\(rule.name) rose above its baseline")
        }
    }

    static func allSources() throws -> [String: String] {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }.sorted()
        var result: [String: String] = [:]
        for path in paths { result[path] = try String(contentsOf: sources.appendingPathComponent(path), encoding: .utf8) }
        return result
    }
}
