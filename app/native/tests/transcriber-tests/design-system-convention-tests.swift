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
        "control-styles.swift", "theme.swift",
        "accent-palette.swift", "floating-",
        "dictation-indicator", "recording-indicator", "insights-share-view.swift",
    ]

    /// Main-window files whose name starts with an exempt prefix. They draw in a page, so they
    /// stay in the scan.
    static let scannedDespitePrefix: Set<String> = [
        "recording-indicator-picker.swift", "recording-indicator-style-picker.swift",
        "floating-glass-button-style.swift",
    ]

    /// Surfaces that stay at actual size at every zoom: the notch, the floating panels, the
    /// indicator, the guides and the exported picture. They read `TranscriberTheme.fixed`.
    static let floatingPrefixes: [String] = [
        "notch-", "floating-", "accessibility-permission-guide", "computer-use-question.swift",
        "dictation-indicator", "recording-indicator", "recording-island", "insights-share-view.swift",
    ]

    /// Which files a rule reads.
    enum Scope {
        case mainWindow, floating
    }

    struct Rule {
        let name: String
        let pattern: String
        var zeroPattern: String? = nil
        var scope: Scope = .mainWindow
        /// Path prefixes the rule leaves out, for the one file that owns what the rule counts.
        var skips: [String] = []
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
        // A theme length already follows the zoom, so scaling it again squares the factor. The
        // scan adds the named lengths that hold a scaled value, see `ScaledNames`. An avatar takes
        // plain points and scales them itself.
        Rule(name: "doubleScale", pattern: #"(\brem\([^)]*|\bfont\(size: *[^),]*)TranscriberTheme\.(spacing|corner|glyph|control|focusRing|page)|\bTranscriberAvatar\([^)]*size: *rem\("#),
        Rule(name: "focusRing", pattern: #"\.(strokeBorder|stroke)\(TranscriberTheme\.accentText\b"#, skips: ["design-system/atoms/focus-ring.swift"]),
        // Glows inside the overlay artwork are drawing, not elevation.
        Rule(name: "shadow", pattern: #"\.shadow\("#, skips: ["overlay-artwork/"]),
        Rule(name: "duration", pattern: #"\.(ease[A-Za-z]+|linear|spring|smooth|snappy|bouncy)\([^)]*\b(duration|response): *[0-9]"#, skips: ["overlay-artwork/"]),
        Rule(name: "opacity", pattern: #"\.opacity\([^()]*\b0?\.[0-9]"#, skips: ["overlay-artwork/"]),
        Rule(name: "controlHeight", pattern: #"\b(height|minHeight): *(m\.)?rem\((22|28|36)\)"#),
        // A corner held by a named constant instead of a theme corner. The token folder owns the
        // values, so it is left out.
        Rule(name: "cornerConstant", pattern: #"\b(let|var) \w*[Cc]orner\w*(: *CGFloat)? *(=|\{) *(rem\()?[1-9]"#, skips: ["design-system/tokens/"]),
        Rule(name: "floatingLiveToken", pattern: #"((^|[^A-Za-z0-9_.])rem\([0-9A-Za-z]|TranscriberTheme\.(spacing[0-9]|corner[A-Z]|glyph(Small|Medium|Large|Display)|controlHeight|compactControlHeight|largeControlHeight|focusRing|page(Top|Inset|MaxWidth|WideMaxWidth)|font\(|textStyle\(|(title[123]|headline|reading|body|callout|caption|sectionHeading|metadata|paneTitle|inlineCode)[A-Za-z]*\(\)))"#, scope: .floating),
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

    private static func isMainWindowSource(_ path: String) -> Bool {
        guard path.hasSuffix(".swift") else { return false }
        if path.hasPrefix("design-system/"),
           !designSystemTierPrefixes.contains(where: { path.hasPrefix($0) }) {
            return false
        }
        let name = (path as NSString).lastPathComponent
        return scannedDespitePrefix.contains(name) || !exemptPrefixes.contains { name.hasPrefix($0) }
    }

    private static func isFloatingSource(_ path: String) -> Bool {
        let name = (path as NSString).lastPathComponent
        return !scannedDespitePrefix.contains(name) && floatingPrefixes.contains { name.hasPrefix($0) }
    }

    static func mainWindowSources() throws -> [String: String] {
        try allSources().filter { isMainWindowSource($0.key) }
    }

    /// The files of the surfaces that keep actual size.
    static func floatingSources() throws -> [String: String] {
        try allSources().filter { isFloatingSource($0.key) }
    }

    private static func lineDeclaresType(_ line: String) -> Bool {
        line.contains("enum") || line.contains("struct") || line.contains("class")
            || line.contains("extension") || line.contains("actor")
    }

    /// Named lengths that already hold a scaled value, so a size passed through a constant counts
    /// as scaled twice, the same as one written out. It reads the one-line form
    /// `var name: CGFloat { rem(13) }`, with its owner for use elsewhere and bare in its own file.
    struct ScaledNames {
        var members: Set<String> = []
        var locals: [String: Set<String>] = [:]

        init(in sources: [String: String]) throws {
            let owner = try NSRegularExpression(pattern: #"^\s*(?:@\w+\s+)*(?:(?:private|fileprivate|public|internal|final|nonisolated)\s+)*(?:enum|struct|class|extension|actor)\s+([A-Za-z0-9_]+)"#)
            let length = try NSRegularExpression(pattern: #"\bvar (\w+): CGFloat \{ *(?:return +)?(?:(?:m|metrics)\.)?(?:rem\(|(?:TranscriberTheme|m)\.(?:spacing|corner|glyph|control|focusRing|page))"#)
            for (file, text) in sources {
                var current = ""
                for line in text.components(separatedBy: "\n") {
                    if DesignSystemConventionTests.lineDeclaresType(line), let name = Self.firstGroup(owner, in: line) { current = name }
                    if line.contains("CGFloat"), let name = Self.firstGroup(length, in: line) {
                        members.insert("\(current).\(name)")
                        locals[file, default: []].insert(name)
                    }
                }
            }
        }

        private static func firstGroup(_ regex: NSRegularExpression, in line: String) -> String? {
            guard let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
                  let range = Range(match.range(at: 1), in: line) else { return nil }
            return String(line[range])
        }

        private static let call = try? NSRegularExpression(pattern: #"(?:\brem\(|\bfont\(size: *)([^)]*)"#)
        private static let word = try? NSRegularExpression(pattern: #"[A-Za-z_]\w*(?:\.\w+)*"#)

        /// Whether a line scales one of the names a second time.
        func scaledTwice(_ line: String, file: String) -> Bool {
            guard let call = Self.call, let word = Self.word else { return false }
            for match in call.matches(in: line, range: NSRange(line.startIndex..., in: line)) {
                guard let range = Range(match.range(at: 1), in: line) else { continue }
                let argument = String(line[range])
                for found in word.matches(in: argument, range: NSRange(argument.startIndex..., in: argument)) {
                    guard let wordRange = Range(found.range, in: argument) else { continue }
                    let name = String(argument[wordRange])
                    if members.contains(name) { return true }
                    let bare = name.hasPrefix("Self.") ? String(name.dropFirst(5)) : name
                    if locals[file]?.contains(bare) == true { return true }
                }
            }
            return false
        }
    }

    /// A cheap necessary condition for a rule, so a line that lacks a literal every match needs
    /// skips the regular expression. A false answer can only mean the rule cannot match.
    private static func couldMatch(_ line: String, rule: String) -> Bool {
        switch rule {
        case "font": return line.contains(".font(")
        case "radius": return line.contains("cornerRadius:")
        case "padding": return line.contains(".padding(")
        case "spacing": return line.contains("spacing:")
        case "color": return line.contains("Color")
        case "shorthandColor": return line.contains(".black") || line.contains(".white")
        case "prefixedRem": return line.contains("rem(")
        case "radiusArgument": return line.contains("radius:")
        case "plain": return line.contains(".buttonStyle(.plain)")
        case "divider": return line.contains("Divider()")
        case "doubleScale":
            return line.contains("rem(") || line.contains("font(size:") || line.contains("TranscriberAvatar(")
        case "focusRing": return line.contains("accentText")
        case "shadow": return line.contains(".shadow(")
        case "duration": return line.contains("duration:") || line.contains("response:")
        case "opacity": return line.contains(".opacity(")
        case "controlHeight": return line.contains("eight:") && line.contains("rem(")
        case "cornerConstant": return line.contains("orner")
        case "floatingLiveToken": return line.contains("rem(") || line.contains("TranscriberTheme.")
        default: return true
        }
    }

    /// Counts the matching lines of every rule of one scope. `named` adds the scaled lengths that
    /// other files declare, and defaults to those of the scanned files.
    static func scan(_ sources: [String: String], scope: Scope = .mainWindow, named: ScaledNames? = nil) throws -> [String: [String: Int]] {
        let compiled = try rules.filter { $0.scope == scope }.map { rule in
            (rule, try NSRegularExpression(pattern: rule.pattern),
             try rule.zeroPattern.map { try NSRegularExpression(pattern: $0) })
        }
        let scaled = try named ?? ScaledNames(in: sources)
        var counts: [String: [String: Int]] = [:]
        for (file, text) in sources {
            let active = compiled.filter { entry in !entry.0.skips.contains { file.hasPrefix($0) } }
            for line in text.components(separatedBy: "\n") {
                let range = NSRange(line.startIndex..., in: line)
                for (rule, regex, zeroRegex) in active {
                    guard couldMatch(line, rule: rule.name) else { continue }
                    var isHit = regex.firstMatch(in: line, range: range) != nil
                    if isHit, let zeroRegex, zeroRegex.firstMatch(in: line, range: range) != nil { isHit = false }
                    if !isHit, rule.name == "doubleScale" { isHit = scaled.scaledTwice(line, file: file) }
                    if isHit { counts[rule.name, default: [:]][file, default: 0] += 1 }
                }
            }
        }
        return counts
    }

    private static let countsCache: Result<[String: [String: Int]], Error> = Result {
        try computeCurrentCounts()
    }

    /// Today's counts of both scopes over the app's own sources. The sources do not change during
    /// a run, so the several tests that ask for the ratchet share one read and one scan.
    static func currentCounts() throws -> [String: [String: Int]] {
        try countsCache.get()
    }

    private static func computeCurrentCounts() throws -> [String: [String: Int]] {
        let all = try allSources()
        let named = try ScaledNames(in: all)
        let mainWindow = try scan(all.filter { isMainWindowSource($0.key) }, named: named)
        let floating = try scan(all.filter { isFloatingSource($0.key) }, scope: .floating, named: named)
        var counts = mainWindow.merging(floating) { first, _ in first }
        counts[doubleScaleRule] = doubleScaleCounts(all)
        counts.merge(freeLengthCounts(all)) { first, _ in first }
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
        AllowlistEntry(rule: "plain", file: "chat-popover-chrome.swift", reason: "chromeless hit area inside custom chat chrome"),
        AllowlistEntry(rule: "plain", file: "chat-settings-inspector.swift", reason: "chromeless hit area inside custom chat chrome"),
        AllowlistEntry(rule: "plain", file: "claude-logo-shape.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "dictionary-browser-views.swift", reason: "chromeless hit area inside a custom table or row cell"),
        AllowlistEntry(rule: "plain", file: "dictionary-view.swift", reason: "chromeless hit area on a custom row or picker cell"),
        AllowlistEntry(rule: "plain", file: "failed-dictations-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "feature-tour-view.swift", reason: "chromeless hit area on a custom page control"),
        AllowlistEntry(rule: "plain", file: "iphone-bridge-card.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "live-transcript-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "local-storage-usage-view.swift", reason: "chromeless hit area on a custom control that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "meeting-chat-view.swift", reason: "chromeless hit area inside custom chat chrome"),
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
        AllowlistEntry(rule: "plain", file: "design-system/organisms/meetings-folder-browser.swift", reason: "chromeless hit area inside a custom table or row cell"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/action-panel.swift", reason: "chromeless hit area inside the shared action panel rows and tip"),
        AllowlistEntry(rule: "plain", file: "design-system/organisms/editable-table.swift", reason: "chromeless hit area inside a custom table or row cell"),
        AllowlistEntry(rule: "plain", file: "meetings-view.swift", reason: "chromeless hit area on the removable person filter chip"),
        AllowlistEntry(rule: "plain", file: "onboarding-view.swift", reason: "chromeless hit area on a selectable card that draws its own chrome"),
        AllowlistEntry(rule: "plain", file: "people-table.swift", reason: "chromeless hit area inside a custom table or row cell"),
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

    // MARK: - Unstyled buttons

    /// The lines where a button drawn from a bare string names no style, so it takes the system's
    /// look and the system's size at every zoom. The button's expression is its line, the lines
    /// indented under it and the braces that close its closures.
    static func unstyledStringButtons(in source: String) -> [Int] {
        let lines = source.components(separatedBy: "\n")
        func indent(_ line: String) -> Int { line.prefix { $0 == " " }.count }
        return lines.indices.filter { index in
            // Only the system's own button: a helper named after one, as `formButton`, sets its style.
            guard lines[index].range(of: #"\bButton\(""#, options: .regularExpression) != nil else { return false }
            let own = indent(lines[index])
            var expression = lines[index]
            for line in lines[(index + 1)...] {
                let closes = line.trimmingCharacters(in: .whitespaces).hasPrefix("}")
                guard indent(line) > own || (closes && indent(line) == own) else { break }
                expression += "\n" + line
            }
            return !expression.contains(".buttonStyle(")
        }.map { $0 + 1 }
    }

    // MARK: - Double scaling

    /// A length that already follows the zoom must not be scaled again: at 150 percent it would
    /// draw at 2.25 times its size. The rule finds the calls `rem()` and `font(size:)` (with
    /// `nativeFont` and `TranscriberTextFont`, which scale too) whose argument is a `rem()` call, or
    /// names a length that is one, directly or through other constants. Names are resolved by their
    /// declarations: `Type.name` anywhere, also inside a longer chain of nested types, and a bare
    /// `name`, `Self.name` or `self.name` within the file that declares it.
    static let doubleScaleRule = "scaledTwice"

    /// The files that draw Insights and every part it uses. They stay at zero.
    static let insightsSources = [
        "insights-view.swift",
        "design-system/organisms/achievement-card.swift", "design-system/organisms/action-bar.swift",
        "design-system/organisms/bar-chart.swift", "design-system/organisms/calendar-heatmap.swift",
        "design-system/organisms/card.swift", "design-system/organisms/donut-chart.swift",
        "design-system/molecules/list-row.swift", "design-system/molecules/notice.swift",
        "design-system/molecules/segmented-control.swift", "design-system/molecules/sparkline.swift",
        "design-system/molecules/stat-strip.swift",
    ]

    struct LengthDeclaration {
        let owner: String
        let name: String
        let expression: String
        let file: String
    }

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // The patterns are literals, so a failure here is a mistake in this file.
        try! NSRegularExpression(pattern: pattern)
    }

    private static func groups(_ pattern: NSRegularExpression, in text: String) -> [[String]] {
        let source = text as NSString
        return pattern.matches(in: text, range: NSRange(location: 0, length: source.length)).map { match in
            (0..<match.numberOfRanges).map { index in
                let range = match.range(at: index)
                return range.location == NSNotFound ? "" : source.substring(with: range)
            }
        }
    }

    private static func uncommented(_ text: String) -> [String] {
        text.components(separatedBy: "\n").map { line in
            guard let comment = line.range(of: "//") else { return line }
            return String(line[..<comment.lowerBound])
        }
    }

    static func lengthDeclarations(in sources: [String: String]) -> [LengthDeclaration] {
        let type = regex(#"^\s*(?:(?:private|fileprivate|public|internal|final|indirect|@MainActor)\s+)*(?:enum|struct|class|extension|actor)\s+([A-Z][\w.]*)"#)
        let computed = regex(#"\bvar\s+(\w+)\s*:\s*CGFloat\s*\{(.*)$"#)
        let stored = regex(#"\b(?:let|var)\s+(\w+)(?:\s*:\s*CGFloat)?\s*=(?!=)\s*(.*)$"#)
        var declarations: [LengthDeclaration] = []
        for (file, text) in sources {
            let lines = uncommented(text)
            var owners: [(name: String, depth: Int)] = []
            var depth = 0
            for (index, line) in lines.enumerated() {
                if lineDeclaresType(line), let found = groups(type, in: line).first { owners.append((found[1], depth)) }
                if line.contains("CGFloat"), let found = groups(computed, in: line).first {
                    var body = found[2]
                    var open = 1 + body.filter { $0 == "{" }.count - body.filter { $0 == "}" }.count
                    var next = index + 1
                    while open > 0, next < lines.count {
                        body += " " + lines[next]
                        open += lines[next].filter { $0 == "{" }.count - lines[next].filter { $0 == "}" }.count
                        next += 1
                    }
                    declarations.append(LengthDeclaration(owner: owners.last?.name ?? "", name: found[1], expression: body, file: file))
                } else if (line.contains("let") || line.contains("var")) && line.contains("="),
                          let found = groups(stored, in: line).first {
                    // A stored value counts only as a length expression, never as the result of
                    // some other call that merely took a length. A value written over several
                    // lines is read whole.
                    let value = wholeValue(found[2], after: index, in: lines)
                    if hasDirectRem(value) || !value.contains("(") {
                        declarations.append(LengthDeclaration(owner: owners.last?.name ?? "", name: found[1], expression: value, file: file))
                    }
                }
                depth += line.filter { $0 == "{" }.count - line.filter { $0 == "}" }.count
                while let last = owners.last, depth <= last.depth, line.contains("}") { owners.removeLast() }
            }
        }
        return declarations
    }

    /// A stored value with its continuation lines: the lines after it while the value is empty,
    /// still open or ends in an operator, and those that start with one.
    private static func wholeValue(_ start: String, after index: Int, in lines: [String]) -> String {
        var value = start.trimmingCharacters(in: .whitespaces)
        var next = index + 1
        while next < lines.count {
            let line = lines[next].trimmingCharacters(in: .whitespaces)
            let open = value.filter { "([".contains($0) }.count > value.filter { ")]".contains($0) }.count
            let dangling = value.isEmpty || "?:+-*/=,".contains(value.last!)
            let continued = ["?", ":", "+ ", "- ", "* ", "/ ", "&&", "||"].contains { line.hasPrefix($0) }
            guard open || dangling || continued else { break }
            value = value.isEmpty ? line : value + " " + line
            next += 1
        }
        return value
    }

    /// Whether a `rem()` call is the value itself or one of its arms or terms, not only the
    /// argument of some other call. `max`, `min` and `CGFloat` pass a length through.
    private static func hasDirectRem(_ value: String) -> Bool {
        var calls: [Bool] = []
        var word = ""
        for character in value {
            if character == "(" {
                if word == "rem", !calls.contains(true) { return true }
                calls.append(!["", "max", "min", "CGFloat"].contains(word))
            } else if character == ")" {
                _ = calls.popLast()
            }
            word = character.isLetter || character.isNumber || character == "_" ? word + String(character) : ""
        }
        return false
    }

    struct ScaledLengths {
        var qualified: Set<String> = []
        var local: [String: Set<String>] = [:]
        /// Every declared `file/Type.name`, so a type's own member hides a namesake elsewhere in the file.
        var declared: Set<String> = []

        static let remCall = DesignSystemConventionTests.regex(#"(?<![\w])rem\("#)
        static let qualifiedName = DesignSystemConventionTests.regex(#"(?<![\w.])(?:[A-Z]\w*|metrics)(?:\.\w+)+"#)
        static let ownName = DesignSystemConventionTests.regex(#"(?<![\w.])[Ss]elf\."#)
        static let bareName = DesignSystemConventionTests.regex(#"(?<![\w.])([a-z]\w*)\b(?![\w.(:])"#)

        func isScaled(_ expression: String, in file: String, owner: String? = nil) -> Bool {
            if Self.remCall.firstMatch(in: expression, range: NSRange(expression.startIndex..., in: expression)) != nil { return true }
            // Each owner and member pair of a chain, so `Outer.Inner.name` resolves as `Inner.name`.
            let throughType = DesignSystemConventionTests.groups(Self.qualifiedName, in: expression).contains { found in
                let parts = found[0].components(separatedBy: ".").map { $0 == "metrics" ? "TranscriberMetrics" : $0 }
                return zip(parts, parts.dropFirst()).contains { qualified.contains("\($0).\($1)") }
            }
            let own = Self.ownName.stringByReplacingMatches(
                in: expression, range: NSRange(expression.startIndex..., in: expression), withTemplate: "")
            return throughType || DesignSystemConventionTests.groups(Self.bareName, in: own).contains { found in
                if let owner, declared.contains("\(file)/\(owner).\(found[1])") { return qualified.contains("\(owner).\(found[1])") }
                return local[file]?.contains(found[1]) == true
            }
        }
    }

    static func scaledNames(in sources: [String: String]) -> ScaledLengths {
        let declarations = lengthDeclarations(in: sources)
        var names = ScaledLengths()
        names.declared = Set(declarations.map { "\($0.file)/\($0.owner).\($0.name)" })
        var grew = true
        while grew {
            grew = false
            for declaration in declarations
            where names.isScaled(declaration.expression, in: declaration.file, owner: declaration.owner) {
                let added = names.qualified.insert("\(declaration.owner).\(declaration.name)").inserted
                let addedHere = names.local[declaration.file, default: []].insert(declaration.name).inserted
                grew = grew || added || addedHere
            }
        }
        return names
    }

    /// The text of a call's first argument, or of all of them for `rem`, from just after its `(`.
    private static func argument(in text: [Character], from start: Int, firstOnly: Bool) -> String {
        var depth = 1
        var index = start
        var result = ""
        while index < text.count {
            let character = text[index]
            if character == "(" || character == "[" { depth += 1 }
            if character == ")" || character == "]" { depth -= 1 }
            if depth == 0 || (firstOnly && depth == 1 && character == ",") { break }
            result.append(character)
            index += 1
        }
        return result
    }

    /// Double-scaled calls per file.
    static func doubleScaleCounts(_ sources: [String: String]) -> [String: Int] {
        let names = scaledNames(in: sources)
        let call = regex(#"(?<![\w])(?<!func )(rem\(|(?:font|nativeFont|TranscriberTextFont)\(\s*size:)"#)
        var counts: [String: Int] = [:]
        for (file, text) in sources {
            let code = uncommented(text).joined(separator: "\n")
            let characters = Array(code)
            for match in call.matches(in: code, range: NSRange(code.startIndex..., in: code)) {
                guard let range = Range(match.range, in: code) else { continue }
                let start = code.distance(from: code.startIndex, to: range.upperBound)
                let isRem = code[range] == "rem("
                if names.isScaled(argument(in: characters, from: start, firstOnly: !isRem), in: file) {
                    counts[file, default: 0] += 1
                }
            }
        }
        return counts
    }

    // MARK: - Free lengths

    /// A length is named by a role: a theme token, a ladder step, a fluid length or a constant of
    /// its component. These three rules count the numbers that have no name. `freeRem` is a
    /// number inside `rem()` or a theme's `metric()`, `freeFont` a font size written at the call,
    /// and `barePoints` a number in `frame`, `padding`, `offset` or a spacing that no zoom mapper
    /// wraps. Corner radii, border widths and hairlines of one point or less stay numbers. Unlike
    /// the line rules they count every number, over every file, also the surfaces that keep actual
    /// size, which take their roles from `TranscriberTheme.fixed`.
    static let freeRemRule = "freeRem"
    static let freeFontRule = "freeFont"
    static let barePointRule = "barePoints"

    /// The token folder owns the values, the component gallery only lays out samples and the
    /// overlay artwork is drawing.
    static let lengthExemptPrefixes = ["design-system/tokens/", "design-system/components-screen.swift", "overlay-artwork/"]

    /// The one-line declaration that names a number, so its own line is left out.
    private static let namedLength = regex(#"(?m)^[ \t]*(?:(?:private|fileprivate|public|internal|nonisolated)[ \t]+)*(?:static[ \t]+(?:let|var)[ \t]+\w+|var[ \t]+\w+[ \t]*:[ \t]*CGFloat[ \t]*\{).*$"#)
    private static let edgeLength = regex(#"\b(?:cornerRadius|radius|lineWidth): *-?(?:(?:[A-Za-z_]\w*\.)*rem\([^()]*\)|[0-9]+(?:\.[0-9]+)?)"#)
    private static let zoomCall = regex(#"(?<![A-Za-z0-9_])(?<!func )(?:rem|metric)\("#)
    private static let fontSizeCall = regex(#"(?<![A-Za-z0-9_])(?<!func )(?:font|nativeFont|unscaledFont|TranscriberTextFont|systemFont|boldSystemFont|monospacedSystemFont|monospacedDigitSystemFont|system)\(\s*(?:size|ofSize):"#)
    private static let boxCall = regex(#"\.(?:frame|padding|offset)\("#)
    private static let gapLength = regex(#"(?<![A-Za-z0-9_])(?:spacing|horizontalSpacing|verticalSpacing|minLength):\s*-?([0-9]+(?:\.[0-9]+)?)(?![A-Za-z0-9_.])"#)
    private static let number = regex(#"(?<![A-Za-z0-9_.$])([0-9][0-9_]*(?:\.[0-9]+)?)(?![A-Za-z0-9_])"#)

    /// One file's code as UTF-16 units, from which counted parts are blanked so that no number
    /// counts twice.
    private struct LengthCode {
        var units: [UInt16]

        mutating func blank(_ range: Range<Int>) {
            for index in range where units[index] != 10 { units[index] = 32 }
        }

        /// The ranges of one group of every match inside `range`, in units of the whole file. Only
        /// a slice around the range is searched, with room for a lookbehind.
        func matches(_ regex: NSRegularExpression, group: Int = 0, in range: Range<Int>? = nil) -> [Range<Int>] {
            let range = range ?? 0..<units.count
            let lower = max(range.lowerBound - 8, 0)
            let upper = min(range.upperBound + 1, units.count)
            let slice = String(utf16CodeUnits: Array(units[lower..<upper]), count: upper - lower)
            let searched = NSRange(location: range.lowerBound - lower, length: range.count)
            return regex.matches(in: slice, options: [.withTransparentBounds], range: searched).map { match -> Range<Int> in
                let found = match.range(at: group)
                return found.location + lower..<found.location + lower + found.length
            }
        }

        /// Where the call that opened just before `start` closes, or where its first argument ends.
        func end(from start: Int, firstOnly: Bool) -> Int {
            var depth = 1
            var index = start
            while index < units.count {
                let unit = units[index]
                if unit == 40 || unit == 91 { depth += 1 }
                if unit == 41 || unit == 93 { depth -= 1 }
                if depth == 0 || (firstOnly && depth == 1 && unit == 44) { break }
                index += 1
            }
            return index
        }

        /// The numbers that stand as a length in `range`: not a factor and not a hairline.
        func lengths(in range: Range<Int>) -> [Int] {
            let whitespace: Set<UInt16> = [9, 10, 13, 32]
            let opening = Set("?:(,+-[".utf16)
            let closing = Set(":),+-]?".utf16)
            return matches(DesignSystemConventionTests.number, in: range).compactMap { match -> Int? in
                let start = match.lowerBound
                var before = start - 1
                while before >= range.lowerBound, whitespace.contains(units[before]) { before -= 1 }
                if before >= range.lowerBound, !opening.contains(units[before]) { return nil }
                var after = match.upperBound
                while after < range.upperBound, whitespace.contains(units[after]) { after += 1 }
                if after < range.upperBound, !closing.contains(units[after]) { return nil }
                let digits = String(utf16CodeUnits: Array(units[match]), count: match.count)
                guard let value = Double(digits.replacingOccurrences(of: "_", with: "")), value > 1 else { return nil }
                return start
            }
        }
    }

    /// The free numbers of one file, by rule.
    static func freeLengths(in source: String) -> [String: Int] {
        var code = LengthCode(units: Array(uncommented(source).joined(separator: "\n").utf16))
        for pattern in [namedLength, edgeLength] {
            for match in code.matches(pattern) { code.blank(match) }
        }
        var fonts = 0
        // Font sizes first, so a number inside a font size call counts once.
        for match in code.matches(fontSizeCall) {
            let start = match.upperBound
            let argument = start..<code.end(from: start, firstOnly: true)
            for call in code.matches(zoomCall, in: argument) {
                let inner = call.upperBound..<code.end(from: call.upperBound, firstOnly: false)
                fonts += code.lengths(in: inner).count
                code.blank(inner)
            }
            fonts += code.lengths(in: argument).count
            code.blank(argument)
        }
        var zoomed = 0
        for match in code.matches(zoomCall) {
            let start = match.upperBound
            let argument = start..<code.end(from: start, firstOnly: false)
            zoomed += code.lengths(in: argument).count
            code.blank(argument)
        }
        var bare = Set<Int>()
        for match in code.matches(boxCall) {
            let start = match.upperBound
            bare.formUnion(code.lengths(in: start..<code.end(from: start, firstOnly: false)))
        }
        for value in code.matches(gapLength, group: 1) {
            let digits = String(utf16CodeUnits: Array(code.units[value]), count: value.count)
            if (Double(digits) ?? 0) > 1 { bare.insert(value.lowerBound) }
        }
        return [freeFontRule: fonts, freeRemRule: zoomed, barePointRule: bare.count].filter { $0.value > 0 }
    }

    static func freeLengthCounts(_ sources: [String: String]) -> [String: [String: Int]] {
        var counts: [String: [String: Int]] = [:]
        for (file, text) in sources where !lengthExemptPrefixes.contains(where: { file.hasPrefix($0) }) {
            for (rule, count) in freeLengths(in: text) { counts[rule, default: [:]][file] = count }
        }
        return counts
    }

    // MARK: - Tests

    @Test("free numbers are counted by kind, and named ones, radii and borders are not")
    func freeLengthsCounted() {
        let planted = """
        Text("a").frame(width: rem(30), height: rem(compact ? 22 : 26))
            .font(TranscriberTheme.font(size: 13))
            .font(.system(size: rem(11)))
            .padding(.horizontal, 8)
            .offset(x: -6, y: isOn ? 3 : 0)
        VStack(spacing: 7) { Spacer(minLength: theme.metric(24)) }
        """
        #expect(Self.freeLengths(in: planted) == ["freeRem": 4, "freeFont": 2, "barePoints": 4])
    }

    @Test("a named number, a corner, a border, a hairline and a factor are not free")
    func namedLengthsAccepted() {
        let fine = """
        static let width: CGFloat = 320
        private var gap: CGFloat { rem(20) }
        .frame(width: Self.width, height: TranscriberTheme.controlHeight)
        .frame(maxWidth: .infinity, minHeight: 1)
        .padding(.top, size * 0.5)
        RoundedRectangle(cornerRadius: rem(6)).strokeBorder(color, lineWidth: rem(2))
        VStack(spacing: 0) {}
        // .padding(40)
        """
        #expect(Self.freeLengths(in: fine).isEmpty)
    }

    @Test("the token folder is not scanned for free numbers")
    func freeLengthScope() {
        let line = ".padding(12)"
        let counts = Self.freeLengthCounts([
            "design-system/tokens/a.swift": line, "notch-a.swift": line,
        ])
        #expect(counts == ["barePoints": ["notch-a.swift": 1]])
    }

    @Test("raw values never rise above the baseline")
    func ratchetHolds() throws {
        let counts = try Self.currentCounts()
        let baseline = try Self.loadBaseline()
        let findings = Self.baselineViolations(counts, baseline: baseline)
        let totals = counts.mapValues { $0.values.reduce(0, +) }
        print("DESIGN-SYSTEM-CONVENTION raw_totals=\(totals.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " "))")
        print("DESIGN-SYSTEM-CONVENTION baseline_files=\(baseline.values.map { $0.count }.reduce(0, +)) allowlist_entries=\(Self.allowlist.count)")
        #expect(findings.isEmpty, "\(findings.joined(separator: "; "))")
    }

    @Test("no length in the app is scaled twice")
    func nothingIsScaledTwice() throws {
        let counts = try Self.currentCounts()
        #expect(counts["doubleScale", default: [:]].isEmpty)
        let scaled = counts[Self.doubleScaleRule, default: [:]]
        #expect(scaled.isEmpty, "\(scaled)")
    }

    /// The switch scales itself with the zoom, so a zoomed control size on it squares the factor.
    @Test("no switch takes a control size that follows the zoom")
    func switchesAreSizedOnce() throws {
        let pattern = #"\.toggleStyle\(\.transcriber(Compact)?Switch\)(\s*\.[a-zA-Z]+\([^\n]*\))*?\s*\.controlSize\(TranscriberTheme\.controlSize"#
        let planted = "Toggle(\"\", isOn: on)\n    .toggleStyle(.transcriberSwitch)\n    .labelsHidden()\n    .controlSize(TranscriberTheme.controlSize(.mini))"
        #expect(planted.range(of: pattern, options: .regularExpression) != nil)
        let found = try Self.allSources().filter { $0.value.range(of: pattern, options: .regularExpression) != nil }.keys.sorted()
        #expect(found.isEmpty, "\(found)")
    }

    @Test("a planted double scale is caught in both forms, direct and through a named constant")
    func doubleScaleCaught() {
        let planted = [
            "metrics.swift": """
            enum PlantedMetrics {
                static var gap: CGFloat { TranscriberTheme.spacing8 }
                static var titleSize: CGFloat { rem(15) }
                static var aliasSize: CGFloat { titleSize }
                static let plainSize: CGFloat = 13
            }
            enum TranscriberTheme {
                static var spacing8: CGFloat { metrics.spacing8 }
            }
            struct TranscriberMetrics {
                var spacing8: CGFloat { rem(8) }
            }
            """,
            "planted.swift": """
            .padding(rem(TranscriberTheme.spacing8))
            .frame(width: rem(PlantedMetrics.gap))
            .font(TranscriberTheme.font(size: PlantedMetrics.titleSize, weight: .medium))
            .font(TranscriberTheme.font(size: narrow ? PlantedMetrics.plainSize : PlantedMetrics.aliasSize))
            .font(TranscriberTheme.font(size: rem(12)))
            .font(TranscriberTheme.font(size: PlantedMetrics.plainSize))
            .padding(rem(PlantedMetrics.plainSize))
            .frame(height: TranscriberTheme.spacing8)
            // .padding(rem(TranscriberTheme.spacing8))
            """,
        ]
        #expect(Self.doubleScaleCounts(planted) == ["planted.swift": 5])
    }

    @Test("a named constant is caught in every form it can be declared and read", arguments: [
        ("Self.name", "static var a: CGFloat { rem(12) }\n.font(TranscriberTheme.font(size: Self.a))"),
        ("self.name", "var a: CGFloat { rem(12) }\n.font(TranscriberTheme.font(size: self.a))"),
        ("a let over several lines", "let size = stacked\n    ? rem(12)\n    : rem(13)\n.font(TranscriberTheme.font(size: size))"),
        ("a ternary let", "let size = stacked ? rem(12) : rem(13)\n.font(TranscriberTheme.font(size: size))"),
        ("a nested type", "enum Outer {\n    enum Inner {\n        static var a: CGFloat { rem(12) }\n    }\n}\n.font(TranscriberTheme.font(size: Outer.Inner.a))"),
        ("a stored var", "var a: CGFloat = rem(12)\n.font(TranscriberTheme.font(size: a))"),
        ("a bounded length", "let a = max(rem(12), 4)\n.padding(rem(a))"),
    ])
    func doubleScaleNamedFormsCaught(form: String, source: String) {
        #expect(Self.doubleScaleCounts(["planted.swift": "struct Planted {\n\(source)\n}"]) == ["planted.swift": 1], "\(form)")
    }

    @Test("a type's own unscaled member hides a scaled namesake elsewhere in the file")
    func doubleScaleOwnMemberWins() {
        let source = """
        enum Base {
            static let width: CGFloat = 268
            static let total: CGFloat = width + 4
        }
        struct Metrics {
            var width: CGFloat { rem(Base.width) }
            var all: CGFloat { rem(Base.total) }
        }
        """
        #expect(Self.doubleScaleCounts(["planted.swift": source]).isEmpty)
    }

    @Test("a length another call merely took does not mark its result as scaled")
    func doubleScaleIgnoresTakenLengths() {
        let source = "let a = measure(rem(12))\nlet same = a == rem(2)\n.font(TranscriberTheme.font(size: a))"
        #expect(Self.doubleScaleCounts(["planted.swift": source]).isEmpty)
    }

    @Test("Insights and every part it uses scale each length exactly once")
    func insightsScalesOnce() throws {
        let sources = try Self.allSources()
        let counts = Self.doubleScaleCounts(sources)
        let baseline = try Self.loadBaseline()
        for file in Self.insightsSources {
            #expect(sources[file] != nil, "\(file) moved")
            #expect(counts[file] == nil, "\(file) scales \(counts[file] ?? 0) lengths twice")
            #expect(baseline[Self.doubleScaleRule]?[file] == nil, "\(file) has a double-scale allowance")
        }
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

    /// One line per new rule that must count, with the scope that reads it.
    private static let plantedViolations: [(rule: String, scope: Scope, line: String)] = [
        ("doubleScale", .mainWindow, ".padding(rem(TranscriberTheme.spacing8))"),
        ("doubleScale", .mainWindow, "TranscriberAvatar(name: name, size: rem(18))"),
        ("focusRing", .mainWindow, "Circle().strokeBorder(TranscriberTheme.accentText, lineWidth: rem(2))"),
        ("shadow", .mainWindow, ".shadow(color: TranscriberTheme.shadow, radius: rem(8))"),
        ("duration", .mainWindow, "withAnimation(.easeOut(duration: 0.2)) { isOpen = true }"),
        ("opacity", .mainWindow, ".fill(TranscriberTheme.textPrimary.opacity(isHovered ? 0.06 : 0))"),
        ("controlHeight", .mainWindow, ".frame(minHeight: rem(28))"),
        ("cornerConstant", .mainWindow, "static let tileCorner: CGFloat = 10"),
        ("floatingLiveToken", .floating, ".padding(TranscriberTheme.spacing8)"),
    ]

    @Test("each closed hole catches one planted violation and fails without a baseline row")
    func closedHolesCatchPlantedViolations() throws {
        for planted in Self.plantedViolations {
            let counts = try Self.scan(["planted.swift": planted.line], scope: planted.scope)
            #expect(counts[planted.rule]?["planted.swift"] == 1, "\(planted.rule) missed: \(planted.line)")
            #expect(!Self.baselineViolations(counts, baseline: [:]).isEmpty)
        }
    }

    @Test("a size that is already scaled counts when it passes through a named constant")
    func doubleScaleSeesNamedConstants() throws {
        let planted = ["metrics.swift": """
        enum PlantedMetrics {
            static var titleSize: CGFloat { rem(13) }
            static let plainSize: CGFloat = 13
        }
        """, "view.swift": """
        Text("a").font(TranscriberTheme.font(size: PlantedMetrics.titleSize, weight: .medium))
        Text("b").font(TranscriberTheme.font(size: PlantedMetrics.plainSize))
        Text("c").padding(rem(PlantedMetrics.plainSize))
        Text("d").frame(height: rem(PlantedMetrics.titleSize))
        """, "local.swift": """
        private var chipSize: CGFloat { rem(11) }
        Text("e").font(TranscriberTheme.font(size: chipSize))
        """]
        let counts = try Self.scan(planted)["doubleScale"] ?? [:]
        #expect(counts == ["view.swift": 2, "local.swift": 1])
    }

    @Test("correct code passes the new rules")
    func newRulesAcceptCorrectCode() throws {
        let mainWindow = try Self.scan(["fine.swift": """
        .padding(TranscriberTheme.spacing8)
        .frame(minHeight: TranscriberTheme.controlHeight)
        .frame(height: rem(NotesEditorMetrics.taskRowHeight) + TranscriberTheme.spacing4)
        .transcriberElevation(.overlay)
        .opacity(isActive ? 1 : 0)
        .font(TranscriberTheme.font(size: MeetingPageMetrics.titleSize))
        """])
        for rule in ["doubleScale", "focusRing", "shadow", "duration", "opacity", "controlHeight"] {
            #expect(mainWindow[rule] == nil, "\(rule) counts correct code")
        }
        let floating = try Self.scan(["fine.swift": ".padding(TranscriberTheme.fixed.spacing8)"], scope: .floating)
        #expect(floating.isEmpty)
    }

    @Test("the Models page and both indicator pickers are in the scan")
    func formerlySkippedFilesAreScanned() throws {
        let sources = try Self.mainWindowSources()
        for path in ["models-view.swift", "recording-indicator-style-picker.swift",
                     "design-system/organisms/recording-indicator-picker.swift"] {
            #expect(sources[path] != nil, "\(path) left the scan")
        }
        #expect(try Self.floatingSources()["notch-indicator-controller.swift"] != nil)
    }

    @Test("adding one raw corner radius fails the ratchet and removing it passes")
    func ratchetCatchesPlantedRadius() throws {
        let baseline = try Self.loadBaseline()
        let current = try Self.currentCounts()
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

    @Test("App formatting draws no button in the system's own look")
    func appFormattingButtonsAreStyled() throws {
        let source = try #require(try Self.allSources()["dictation-formatting-settings-view.swift"])
        let unstyled = Self.unstyledStringButtons(in: source)
        #expect(unstyled.isEmpty, "unstyled buttons on lines \(unstyled)")
        let planted = """
        HStack {
            Button("Add app…") { add() }
                .fixedSize()
            Button("Skip") { skip() }
                .buttonStyle(.transcriber(.quiet))
            formButton("Remove") { remove() }
        }
        """
        #expect(Self.unstyledStringButtons(in: planted) == [2])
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
        let counts = try Self.currentCounts()
        let baseline = try Self.loadBaseline()
        for name in Self.rules.map(\.name) + [Self.doubleScaleRule] {
            let current = counts[name]?.values.reduce(0, +) ?? 0
            let allowed = baseline[name]?.values.reduce(0, +) ?? 0
            print("DESIGN-SYSTEM-CONVENTION \(name): current=\(current) baseline=\(allowed)")
            #expect(current <= allowed, "\(name) rose above its baseline")
        }
    }

    private static let allSourcesCache: Result<[String: String], Error> = Result {
        let paths = try FileManager.default.subpathsOfDirectory(atPath: sources.path).filter { $0.hasSuffix(".swift") }.sorted()
        var result: [String: String] = [:]
        for path in paths { result[path] = try String(contentsOf: sources.appendingPathComponent(path), encoding: .utf8) }
        return result
    }

    static func allSources() throws -> [String: String] {
        try allSourcesCache.get()
    }
}
