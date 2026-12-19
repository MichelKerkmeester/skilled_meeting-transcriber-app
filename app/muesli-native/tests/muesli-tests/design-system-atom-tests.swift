// ───────────────────────────────────────────────────────────────
// MODULE: Design System Atom Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import Testing
@testable import MuesliNativeApp

/// The atom contract: one style or small view per control, sized from the shared ladder, with no
/// button or toggle style declared outside the design-system folder.
@Suite("Design system atoms")
struct DesignSystemAtomTests {
    static var appSourcesURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/muesli-native-app")
    }

    @Test("the button size ladder names the three control heights")
    func buttonSizes() {
        #expect(MuesliButtonStyle.Size.compact.minHeight == 22)
        #expect(MuesliButtonStyle.Size.regular.minHeight == 28)
        #expect(MuesliButtonStyle.Size.large.minHeight == 36)
        #expect(MuesliButtonStyle.Size.compact.minHeight == MuesliTheme.fixed.compactControlHeight)
        #expect(MuesliButtonStyle.Size.regular.minHeight == MuesliTheme.fixed.controlHeight)
        #expect(MuesliButtonStyle.Size.allCasesIfKnown == [.compact, .regular, .large])
    }

    @Test("a destructive role takes the destructive kind")
    func buttonRoleMapping() {
        #expect(MuesliButtonStyle.resolvedKind(.secondary, role: .destructive) == .destructive)
        #expect(MuesliButtonStyle.resolvedKind(.quiet, role: .destructive) == .destructive)
        #expect(MuesliButtonStyle.resolvedKind(.destructiveTinted, role: .destructive) == .destructiveTinted)
        #expect(MuesliButtonStyle.resolvedKind(.primary, role: nil) == .primary)
        #expect(MuesliButtonStyle.resolvedKind(.primary, role: .cancel) == .primary)
    }

    @Test("button state overlays read the shared neutral feedback tokens")
    func buttonOverlayTokens() throws {
        #expect(MuesliTheme.stateOverlayHover == 0.06)
        #expect(MuesliTheme.stateOverlayPressed == 0.11)
        let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/muesli-button-style.swift"), encoding: .utf8)
        #expect(source.contains("MuesliTheme.stateOverlayHover"))
        #expect(source.contains("MuesliTheme.stateOverlayPressed"))
        #expect(!source.contains("opacity(0.06)") && !source.contains("opacity(0.11)"))
    }

    @Test("the focus ring metrics scale once at every zoom")
    func focusRingScalesOnce() throws {
        #expect(MuesliMetrics.fixed.focusRingWidth == 2 && MuesliMetrics.fixed.focusRingGap == 2)
        #expect(MuesliMetrics(factor: 2).focusRingWidth == 4 && MuesliMetrics(factor: 2).focusRingGap == 4)
        for path in [
            "design-system/atoms/muesli-button-style.swift",
            "design-system/atoms/muesli-floating-glass-button-style.swift",
        ] {
            let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(!source.contains("m.rem(MuesliTheme.focusRing"), "\(path) scales the focus ring twice")
            #expect(source.contains("m.focusRingWidth") && source.contains("m.focusRingGap"))
        }
    }

    @Test("the icon button keeps a square target and the glyph ladder")
    func iconButtonSizes() {
        #expect(MuesliIconButtonStyle.Size.compact.side == 22)
        #expect(MuesliIconButtonStyle.Size.regular.side == 28)
        #expect(MuesliIconButtonStyle.Size.large.side == 36)
        #expect(MuesliIconButtonStyle.Size.compact.glyph == MuesliTheme.fixed.glyphSmall)
        #expect(MuesliIconButtonStyle.Size.regular.glyph == MuesliTheme.fixed.glyphMedium)
        #expect(MuesliIconButtonStyle.Size.large.glyph == MuesliTheme.fixed.glyphLarge)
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
        let file = Self.appSourcesURL.appendingPathComponent("design-system/atoms/muesli-switch-style.swift")
        let source = try String(contentsOf: file, encoding: .utf8)
        #expect(source.contains("trackOnHex = MuesliTheme.toggleAccentHex"))
        #expect(MuesliSwitchStyle.trackOnHex == MuesliTheme.toggleAccentHex)
        #expect(!FileManager.default.fileExists(atPath: Self.appSourcesURL.appendingPathComponent("muesli-switch-style.swift").path))
    }

    @Test("the field style covers a text editor and the badge carries a status dot")
    func fieldAndBadgeAtoms() throws {
        let field = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/muesli-field-style.swift"), encoding: .utf8)
        #expect(field.contains("func muesliEditor("))
        #expect(field.contains("func muesliField("))
        let badge = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/muesli-badge.swift"), encoding: .utf8)
        #expect(badge.contains("var dot: Color? = nil"))
        #expect(badge.contains("var drawsFill = true"))
        let models = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("models-list-layout.swift"), encoding: .utf8)
        #expect(!models.contains("struct ModelsStatusChip"))
    }


    @Test("field and editor validation keeps a label, correction and simultaneous focus and invalid edges")
    func fieldValidationStates() {
        let invalid = MuesliFieldValidation.playbackSpeed("0.3x")
        #expect(invalid.isInvalid)
        #expect(invalid.message == "Enter a number without the x, such as 1.25.")
        let corrected = MuesliFieldValidation.playbackSpeed("1.25")
        #expect(!corrected.isInvalid)
        #expect(corrected.confirmation == "Playback speed is 1.25×.")
        let emptyDraft = MuesliFieldValidation.draftNotes("  ")
        #expect(emptyDraft.isInvalid)
        #expect(emptyDraft.message == "Write at least one line before saving.")
        let draft = MuesliFieldValidation.draftNotes("Review the screenshots before Friday.")
        #expect(!draft.isInvalid && draft.confirmation == "Ready to save.")
        let simultaneous = MuesliFieldStyle.edges(chrome: .boxed, isFocused: true, isInvalid: true)
        #expect(simultaneous.count == 2)
        #expect(simultaneous.contains { $0.color == MuesliTheme.destructiveText && $0.width == 1 })
        #expect(simultaneous.contains { $0.color == MuesliTheme.accentText && $0.width == rem(2) })
        #expect(MuesliTheme.focusRingWidth == 2 && MuesliTheme.focusRingGap == 2)
        #expect(MuesliTheme.warningTintRest > 0)
    }

    @Test("the player button and the avatar use the atom styles")
    func movedAtoms() throws {
        let icon = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/muesli-icon-button.swift"), encoding: .utf8)
        #expect(icon.contains("struct MuesliPlayerButtonStyle"))
        let player = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("meeting-recording-player-view.swift"), encoding: .utf8)
        #expect(!player.contains("MeetingPlayButtonStyle"))
        let avatar = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/muesli-avatar.swift"), encoding: .utf8)
        #expect(avatar.contains("struct MuesliAvatar"))
    }

    @Test("the key cap preview and chip styles match the onboarding board metrics")
    func keyCapPreviewAndChip() throws {
        #expect(MuesliKeyCap.Metrics.previewHeight == 56)
        #expect(MuesliKeyCap.Metrics.previewCornerRadius == 8)
        #expect(MuesliKeyCap.Metrics.previewLipHeight == 3)
        #expect(MuesliKeyCap.Metrics.chipCornerRadius == 6)
        #expect(MuesliKeyCap.Metrics.chipVerticalPadding == 3)
        #expect(MuesliKeyCap.Metrics.chipHorizontalPadding == 6)
        let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/muesli-key-cap.swift"), encoding: .utf8)
        #expect(source.contains("case inline, preview, chip"))
        #expect(source.contains("rem(width ?? Metrics.previewDefaultWidth)"))
        #expect(source.contains("isPressed ? MuesliTheme.accent : MuesliTheme.surfacePrimary"))
        #expect(source.contains("MuesliShortcutHint"))
        #expect(source.contains("spaced ? shortcut.glyphs.joined(separator: \" \") : shortcut.label"))
        let field = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/muesli-field-style.swift"), encoding: .utf8)
        #expect(field.contains("MuesliFieldStyle.edges(chrome: chrome, isFocused: isFocused, isInvalid: isInvalid)"))
        #expect(field.contains("enum SetupMetrics"))
        #expect(field.contains("leadingSymbolSize"))
        #expect(field.contains("minHeight: minHeight.map"))
        #expect(MuesliFieldStyle.SetupMetrics.fieldHeight == 36)
        #expect(MuesliFieldStyle.SetupMetrics.leadingSymbolSize == 18)
        #expect(MuesliFieldStyle.SetupMetrics.horizontalPadding == 12)
        #expect(MuesliFieldStyle.SetupMetrics.contentSpacing == 8)
    }
}

private extension MuesliButtonStyle.Size {
    /// The three cases in declaration order, for the size ladder check.
    static var allCasesIfKnown: [MuesliButtonStyle.Size] {
        [.compact, .regular, .large]
    }
}
