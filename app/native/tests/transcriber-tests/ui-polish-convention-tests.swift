// ───────────────────────────────────────────────────────────────
// MODULE: UI Polish Convention Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing

@Suite("UI polish conventions")
struct UIPolishConventionTests {
    /// The views that keep a look of their own or that the shared roles do not govern. The notch,
    /// the floating panels and the permission guides draw a fixed surface,
    /// the Models page is owned by work in flight, the recording and dictation indicators scale
    /// with their own surface, and the style files are where the roles live. The share card is an
    /// exported image, so it keeps the type ramp of the card it draws.
    private static let exempt: Set<String> = [
        "notch-",
        "accessibility-permission-guide",
        "computer-use-question.swift",
        "models-view.swift",
        "control-styles.swift",
        "theme.swift",
        "accent-palette.swift",
        "segmented-control.swift",
        "floating-",
        "dictation-indicator",
        "recording-indicator",
        "insights-share-view.swift",
    ]

    /// A line is selected either by a literal substring or by a regular expression.
    private enum Needle {
        case text(String)
        case pattern(String)
    }

    /// Reads every view in the app target except the exempt files and returns each line that still
    /// matches, so a failure can name the site instead of only the view.
    private static func offenders(
        _ needle: Needle,
        exempt: Set<String> = UIPolishConventionTests.exempt
    ) throws -> [(file: String, line: Int, text: String)] {
        let expression: NSRegularExpression
        switch needle {
        case .text(let literal):
            expression = try NSRegularExpression(pattern: NSRegularExpression.escapedPattern(for: literal))
        case .pattern(let pattern):
            expression = try NSRegularExpression(pattern: pattern)
        }
        var found: [(file: String, line: Int, text: String)] = []
        for (name, lines) in try sources(exempt: exempt) {
            for (offset, text) in lines.enumerated() {
                let range = NSRange(text.startIndex..., in: text)
                guard expression.firstMatch(in: text, range: range) != nil else { continue }
                found.append((file: name, line: offset + 1, text: text.trimmingCharacters(in: .whitespaces)))
            }
        }
        return found
    }

    /// Every view in the app target except the exempt files, as lines, sorted by path. The
    /// reader walks subfolders so a file moved into a tier folder, such as the design system's
    /// tokens, stays under every rule; a file is exempt by its own name, whatever folder holds it.
    private static func sources(
        exempt: Set<String> = UIPolishConventionTests.exempt
    ) throws -> [(name: String, lines: [String])] {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
        let paths = try FileManager.default.subpathsOfDirectory(atPath: folder.path)
            .filter { path in
                guard path.hasSuffix(".swift") else { return false }
                let name = (path as NSString).lastPathComponent
                return !exempt.contains { name.hasPrefix($0) }
            }
            .sorted()
        return try paths.map { path in
            let source = try String(contentsOf: folder.appendingPathComponent(path), encoding: .utf8)
            return (name: path, lines: source.components(separatedBy: "\n"))
        }
    }

    /// One record per site, so the log count matches the number of places still to change.
    private func report(_ hits: [(file: String, line: Int, text: String)]) {
        for hit in hits {
            Issue.record("\(hit.file):\(hit.line): \(hit.text)")
        }
    }

    @Test("Main window buttons use the Skilled Transcriber button styles")
    func mainWindowButtonsUseTranscriberStyles() throws {
        report(try Self.offenders(.text(".borderedProminent")))
        report(try Self.offenders(.text(".buttonStyle(.bordered)")))
    }

    @Test("Accent glyphs use the accent text role")
    func accentGlyphsUseAccentText() throws {
        report(try Self.offenders(.text(".foregroundStyle(TranscriberTheme.accent)")))
        report(try Self.offenders(.text(".foregroundColor(TranscriberTheme.accent)")))
    }

    @Test("State text uses the theme text roles")
    func stateTextUsesThemeTextRoles() throws {
        // Raw hues stay for fills, dots and waveforms. Text and glyphs that carry a state
        // take the roles, so every state reads at its contrast in every appearance.
        for needle in [
            ".foregroundStyle(.orange)",
            ".foregroundStyle(.red)",
            ".foregroundStyle(Color.orange)",
            ".foregroundStyle(Color.red)",
            "Color.accentColor",
            "Color.primary.opacity("
        ] {
            report(try Self.offenders(.text(needle)))
        }
    }

    @Test("Text and glyphs never take a raw state hue or the raw accent, even inside a condition")
    func foregroundsUseTextRoles() throws {
        // The raw hues are fills, dots and waveforms. Success green, for one, reads at 1.9:1 on
        // white, so a label or a meaningful glyph takes its text role. A hue that only appears in
        // one branch of a condition still lands on screen, so the whole call is judged.
        report(try Self.offenders(
            .pattern(#"\.foreground(Style|Color)\([^)]*TranscriberTheme\.(success|transcribing|recording|accent)(?![A-Za-z])"#)))
    }

    @Test("No accent glow shadows")
    func noAccentGlowShadows() throws {
        report(try Self.offenders(.text(".shadow(color: TranscriberTheme.accent")))
    }

    @Test("Empty states use the Skilled Transcriber empty state")
    func emptyStatesUseTranscriberEmptyState() throws {
        report(try Self.offenders(.text("ContentUnavailableView")))
    }

    @Test("The Dictionary primary action uses the app primary button")
    func dictionaryPrimaryActionUsesAppButton() throws {
        report(try Self.offenders(.text("DictionaryPrimaryButtonStyle")))
    }

    @Test("Selection never changes font weight")
    func selectionKeepsFontWeight() throws {
        report(try Self.offenders(
            .pattern(#"(isSelected|selected|isActive|isCurrent)\s*\?\s*\.(semibold|bold|medium|regular)\s*:\s*\.(semibold|bold|medium|regular)"#)))
    }

    @Test("Main window text uses the theme text ramp")
    func mainWindowTextUsesThemeTextRamp() throws {
        // `.secondary` resolves against whatever the host surface happens to be, so the same
        // caption changes tone from page to card and drops below the contrast the roles hold.
        report(try Self.offenders(.text(".foregroundStyle(.secondary)")))
        report(try Self.offenders(.text(".foregroundColor(.secondary)")))
    }

    @Test("Main window text is 11 pt or larger")
    func mainWindowTextUsesTheMetadataSizeFloor() throws {
        // A themed size only ever sizes text, so any use below the metadata role is a site to raise.
        // A view that follows or skips the zoom reads the same sizes through its own metrics.
        report(try Self.offenders(.pattern(#"(TranscriberTheme|\bm|metrics)\.font\(size:\s*(8|9|10)\b"#)))
        // A system size also sizes an SF Symbol. Only a line that also draws text is judged, so a
        // glyph that is deliberately smaller than the label beside it keeps its own size.
        report(try Self.offenders(.pattern(#"^(?=.*Text\().*\.font\(\.system\(size:\s*rem\((8|9|10)\)"#)))
    }

    @Test("Main window text fields use the Skilled Transcriber field style")
    func textFieldsUseTranscriberField() throws {
        report(try Self.offenders(.text(".textFieldStyle(.roundedBorder)")))
    }

    @Test("A Skilled Transcriber field leaves its native field untitled, so only the style draws the placeholder")
    func transcriberFieldsDrawTheirOwnPlaceholder() throws {
        // A plain native field draws its title in the value's color and weight, so a titled
        // field under the style shows an empty field as filled. The style draws the prompt in
        // the placeholder role instead, and the native field must stay silent.
        for (name, lines) in try Self.sources() {
            for (offset, text) in lines.enumerated() where text.contains(".transcriberField(") {
                let field = lines[max(0, offset - 6)..<offset].last { $0.contains("TextField(") }
                guard let field else {
                    Issue.record("\(name):\(offset + 1): no TextField within six lines above the field style")
                    continue
                }
                if !field.contains(#"TextField("""#) {
                    Issue.record("\(name):\(offset + 1): \(field.trimmingCharacters(in: .whitespaces))")
                }
            }
        }
    }

    @Test("Glyphs use the Phosphor icon components, never a new system symbol")
    func glyphsUsePhosphorIcons() throws {
        // System-owned glyphs stay: App Shortcuts (outside this folder), apple.logo and the
        // translator fallback. Everything else draws a Phosphor glyph through TranscriberIcon or
        // TranscriberStoredIcon, so a new SF Symbol call fails the gate.
        let allowed: Set<String> = ["icon.swift", "theme.swift"]
        for needle in [Needle.text("Image(systemName:"), Needle.text("NSImage(systemSymbolName:")] {
            let hits = try Self.offenders(needle, exempt: allowed)
                .filter { !$0.text.contains("apple.logo") }
            report(hits)
        }
    }

    @Test("A glyph that carries meaning passes its label to the icon, never a trailing accessibility label")
    func glyphLabelsGoThroughTheIcon() throws {
        // The icon hides its glyph from VoiceOver, and a hidden element stays hidden whatever
        // label is chained after it, so the meaning is lost. The icon's `label` exposes it.
        // Floating and notch views are checked too: their status glyphs speak the same way.
        for (name, lines) in try Self.sources(exempt: ["icon.swift"]) {
            for (offset, text) in lines.enumerated() {
                let trimmed = text.trimmingCharacters(in: .whitespaces)
                guard trimmed.hasPrefix("TranscriberIcon(") || trimmed.hasPrefix("TranscriberStoredIcon(") else { continue }
                let indent = text.prefix { $0 == " " }.count
                var chain = [trimmed]
                for next in lines.dropFirst(offset + 1) {
                    let nextTrimmed = next.trimmingCharacters(in: .whitespaces)
                    guard nextTrimmed.hasPrefix("."), next.prefix(while: { $0 == " " }).count > indent else { break }
                    chain.append(nextTrimmed)
                }
                if chain.contains(where: { $0.contains(".accessibilityLabel(") }) {
                    Issue.record("\(name):\(offset + 1): pass the label to the icon: \(trimmed)")
                }
            }
        }
    }

    @Test("A search field never draws a focus ring: one with a magnifying glass is bare or search chrome")
    func searchFieldsDrawNoFocusRing() throws {
        // A field that searches shows focus with its caret alone. The boxed chrome strokes a
        // focus ring, so a field behind a magnifying glass must pass bare or search chrome. The
        // shared search field is the one place that forwards its caller's chrome choice, which
        // defaults to bare, so it draws the picked style for both plain and picker fields.
        for (name, lines) in try Self.sources() {
            for (offset, text) in lines.enumerated() where text.contains(".transcriberField(") {
                let call = lines[offset..<min(lines.count, offset + 3)].joined(separator: " ")
                guard call.contains(#"leadingSymbol: "magnifyingglass""#) else { continue }
                if name == "design-system/molecules/search-bar.swift", call.contains("chrome: chrome") { continue }
                if !call.contains("chrome: .bare") && !call.contains("chrome: .search") {
                    Issue.record("\(name):\(offset + 1): a search field keeps the boxed focus ring")
                }
            }
        }
    }
}
