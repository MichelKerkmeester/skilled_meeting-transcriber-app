// ───────────────────────────────────────────────────────────────
// MODULE: Design System Atom Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// The atom contract: one style or small view per control, sized from the shared ladder, with no
/// button or toggle style declared outside the design-system folder.
@Suite("Design system atoms")
struct DesignSystemAtomTests {
    static var appSourcesURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app")
    }

    @Test("the button size ladder names the three control heights")
    func buttonSizes() {
        #expect(TranscriberButtonStyle.Size.compact.minHeight == 22)
        #expect(TranscriberButtonStyle.Size.regular.minHeight == 28)
        #expect(TranscriberButtonStyle.Size.large.minHeight == 36)
        #expect(TranscriberButtonStyle.Size.compact.minHeight == TranscriberTheme.fixed.compactControlHeight)
        #expect(TranscriberButtonStyle.Size.regular.minHeight == TranscriberTheme.fixed.controlHeight)
        #expect(TranscriberButtonStyle.Size.allCasesIfKnown == [.compact, .regular, .large])
    }

    @Test("a destructive role takes the destructive kind")
    func buttonRoleMapping() {
        #expect(TranscriberButtonStyle.resolvedKind(.secondary, role: .destructive) == .destructive)
        #expect(TranscriberButtonStyle.resolvedKind(.quiet, role: .destructive) == .destructive)
        #expect(TranscriberButtonStyle.resolvedKind(.destructiveTinted, role: .destructive) == .destructiveTinted)
        #expect(TranscriberButtonStyle.resolvedKind(.primary, role: nil) == .primary)
        #expect(TranscriberButtonStyle.resolvedKind(.primary, role: .cancel) == .primary)
    }

    @Test("button state overlays read the shared neutral feedback tokens")
    func buttonOverlayTokens() throws {
        #expect(TranscriberTheme.stateOverlayHover == 0.06)
        #expect(TranscriberTheme.stateOverlayPressed == 0.11)
        let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/button-style.swift"), encoding: .utf8)
        #expect(source.contains("TranscriberTheme.stateOverlayHover"))
        #expect(source.contains("TranscriberTheme.stateOverlayPressed"))
        #expect(!source.contains("opacity(0.06)") && !source.contains("opacity(0.11)"))
    }

    @Test("the focus ring metrics scale once at every zoom")
    func focusRingScalesOnce() throws {
        #expect(TranscriberMetrics.fixed.focusRingWidth == 2 && TranscriberMetrics.fixed.focusRingGap == 2)
        #expect(TranscriberMetrics(factor: 2).focusRingWidth == 4 && TranscriberMetrics(factor: 2).focusRingGap == 4)
        for path in [
            "design-system/atoms/button-style.swift",
            "design-system/atoms/floating-glass-button-style.swift",
        ] {
            let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(!source.contains("m.rem(TranscriberTheme.focusRing"), "\(path) scales the focus ring twice")
            #expect(source.contains("m.focusRingWidth") && source.contains("m.focusRingGap"))
        }
    }

    @Test("the icon button keeps a square target and the glyph ladder")
    func iconButtonSizes() {
        #expect(TranscriberIconButtonStyle.Size.compact.side == 22)
        #expect(TranscriberIconButtonStyle.Size.regular.side == 28)
        #expect(TranscriberIconButtonStyle.Size.large.side == 36)
        #expect(TranscriberIconButtonStyle.Size.compact.glyph == TranscriberTheme.fixed.glyphSmall)
        #expect(TranscriberIconButtonStyle.Size.regular.glyph == TranscriberTheme.fixed.glyphMedium)
        #expect(TranscriberIconButtonStyle.Size.large.glyph == TranscriberTheme.fixed.glyphLarge)
    }

    @Test("no button or toggle style is declared outside the design system")
    func stylesLiveInTheDesignSystem() throws {
        let folder = Self.appSourcesURL
        let paths = try FileManager.default.subpathsOfDirectory(atPath: folder.path)
            .filter { $0.hasSuffix(".swift") && !$0.hasPrefix("design-system/") }
        let pattern = try NSRegularExpression(pattern: #"^\s*(?:private |fileprivate |public |internal )?(?:final )?struct \w+\s*:\s*(?:Primitive)?(?:ButtonStyle|ToggleStyle)"#, options: [.anchorsMatchLines])
        var offenders: [String] = []
        for path in paths {
            let source = try String(contentsOf: folder.appendingPathComponent(path), encoding: .utf8)
            if pattern.firstMatch(in: source, range: NSRange(source.startIndex..., in: source)) != nil {
                offenders.append(path)
            }
        }
        #expect(offenders.isEmpty, "\(offenders)")
    }

    @Test("the switch atom sits in the atoms folder and reads the toggle accent")
    func switchAtomLocation() throws {
        let file = Self.appSourcesURL.appendingPathComponent("design-system/atoms/switch-style.swift")
        let source = try String(contentsOf: file, encoding: .utf8)
        #expect(source.contains("trackOnHex = TranscriberTheme.toggleAccentHex"))
        #expect(TranscriberSwitchStyle.trackOnHex == TranscriberTheme.toggleAccentHex)
        #expect(!FileManager.default.fileExists(atPath: Self.appSourcesURL.appendingPathComponent("switch-style.swift").path))
    }

    @Test("the field style covers a text editor and the badge carries a status dot")
    func fieldAndBadgeAtoms() throws {
        let field = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/field-style.swift"), encoding: .utf8)
        #expect(field.contains("func transcriberEditor("))
        #expect(field.contains("func transcriberField("))
        let badge = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/badge.swift"), encoding: .utf8)
        #expect(badge.contains("var dot: Color? = nil"))
        #expect(badge.contains("var drawsFill = true"))
        let models = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("models-list-layout.swift"), encoding: .utf8)
        #expect(!models.contains("struct ModelsStatusChip"))
    }


    @Test("field and editor validation keeps a label, correction and simultaneous focus and invalid edges")
    func fieldValidationStates() {
        let invalid = TranscriberFieldValidation.playbackSpeed("0.3x")
        #expect(invalid.isInvalid)
        #expect(invalid.message == "Enter a number without the x, such as 1.25.")
        let corrected = TranscriberFieldValidation.playbackSpeed("1.25")
        #expect(!corrected.isInvalid)
        #expect(corrected.confirmation == "Playback speed is 1.25×.")
        let emptyDraft = TranscriberFieldValidation.draftNotes("  ")
        #expect(emptyDraft.isInvalid)
        #expect(emptyDraft.message == "Write at least one line before saving.")
        let draft = TranscriberFieldValidation.draftNotes("Review the screenshots before Friday.")
        #expect(!draft.isInvalid && draft.confirmation == "Ready to save.")
        let simultaneous = TranscriberFieldStyle.edges(chrome: .boxed, isFocused: true, isInvalid: true)
        #expect(simultaneous.count == 2)
        #expect(simultaneous.contains { $0.color == TranscriberTheme.destructiveText && $0.width == 1 })
        #expect(simultaneous.contains { $0.color == TranscriberTheme.accentText && $0.width == rem(2) })
        #expect(TranscriberTheme.focusRingWidth == 2 && TranscriberTheme.focusRingGap == 2)
        #expect(TranscriberTheme.warningTintRest > 0)
    }

    @Test("the player button and the avatar use the atom styles")
    func movedAtoms() throws {
        let icon = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/icon-button.swift"), encoding: .utf8)
        #expect(icon.contains("struct TranscriberPlayerButtonStyle"))
        let player = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("meeting-recording-player-view.swift"), encoding: .utf8)
        #expect(!player.contains("MeetingPlayButtonStyle"))
        let avatar = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/avatar.swift"), encoding: .utf8)
        #expect(avatar.contains("struct TranscriberAvatar"))
    }

    @Test("the key cap preview and chip styles match the onboarding board metrics")
    func keyCapPreviewAndChip() throws {
        #expect(TranscriberKeyCap.Metrics.previewHeight == 56)
        #expect(TranscriberKeyCap.Metrics.previewCornerRadius == 8)
        #expect(TranscriberKeyCap.Metrics.previewLipHeight == 3)
        #expect(TranscriberKeyCap.Metrics.chipCornerRadius == 6)
        #expect(TranscriberKeyCap.Metrics.chipVerticalPadding == 3)
        #expect(TranscriberKeyCap.Metrics.chipHorizontalPadding == 6)
        let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/key-cap.swift"), encoding: .utf8)
        #expect(source.contains("case inline, preview, chip"))
        #expect(source.contains("rem(width ?? Metrics.previewDefaultWidth)"))
        #expect(source.contains("isPressed ? TranscriberTheme.accent : TranscriberTheme.surfacePrimary"))
        #expect(source.contains("TranscriberShortcutHint"))
        #expect(source.contains("spaced ? shortcut.glyphs.joined(separator: \" \") : shortcut.label"))
        let field = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/field-style.swift"), encoding: .utf8)
        #expect(field.contains("TranscriberFieldStyle.edges(chrome: chrome, isFocused: isFocused, isInvalid: isInvalid)"))
        #expect(field.contains("enum SetupMetrics"))
        #expect(field.contains("leadingSymbolSize"))
        #expect(field.contains("minHeight: minHeight.map"))
        #expect(TranscriberFieldStyle.SetupMetrics.fieldHeight == 36)
        #expect(TranscriberFieldStyle.SetupMetrics.leadingSymbolSize == 18)
        #expect(TranscriberFieldStyle.SetupMetrics.horizontalPadding == 12)
        #expect(TranscriberFieldStyle.SetupMetrics.contentSpacing == 8)
    }
}

private extension TranscriberButtonStyle.Size {
    /// The three cases in declaration order, for the size ladder check.
    static var allCasesIfKnown: [TranscriberButtonStyle.Size] {
        [.compact, .regular, .large]
    }
}
