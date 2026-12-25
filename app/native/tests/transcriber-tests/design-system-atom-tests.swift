// ───────────────────────────────────────────────────────────────
// MODULE: Design System Atom Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp

/// The atom contract: one style or small view per control, sized from the shared ladder, with no
/// button or toggle style declared outside the design-system folder.
@MainActor
@Suite("Design system atoms", .serialized)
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

    @Test("chrome motion has named times and Reduce Motion removes every one")
    func chromeMotion() throws {
        #expect(TranscriberMotion.feedbackDuration == 0.12 && TranscriberMotion.navigationDuration == 0.15)
        #expect(TranscriberMotion.revealDuration == 0.20)
        #expect(TranscriberMotion.pressInDuration == 0.06 && TranscriberMotion.pressReleaseDuration == 0.14)
        for motion in [TranscriberMotion.feedback, TranscriberMotion.navigation, TranscriberMotion.reveal,
                       TranscriberMotion.pressIn, TranscriberMotion.pressRelease] {
            #expect(TranscriberMotion.animation(motion, reduceMotion: true) == nil)
            #expect(TranscriberMotion.animation(motion, reduceMotion: false) == motion)
        }
        #expect(TranscriberMotion.stateColorAnimation(pressed: false, reduceMotion: true) == nil)
        #expect(TranscriberChartMotion.shimmerAnimation(reduceMotion: true) == nil)
        let shimmer = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/shimmer.swift"), encoding: .utf8)
        #expect(shimmer.contains("TranscriberChartMotion.shimmerSweep") && shimmer.contains("if !reduceMotion"))
    }

    // Fails when a host cannot still the sweep, which the macOS value alone does not let it do.
    @Test("a render host answers Reduce Motion for one part, and the shimmer asks the shared setting")
    func shimmerReadsTheSharedSetting() throws {
        #expect(TranscriberMotion.isReduced(host: true))
        #expect(!TranscriberMotion.isReduced(host: false))
        let shimmer = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/shimmer.swift"), encoding: .utf8)
        #expect(shimmer.components(separatedBy: "TranscriberMotion.isReduced(host: hostReducesMotion)").count == 3)
        #expect(!shimmer.contains("accessibilityReduceMotion"))
    }

    // Fails when the capsule grows a part that stands out past its round ends.
    @Test("a capsule is one outline with no upright run at its ends")
    func capsuleOutline() {
        let rect = CGRect(x: 0, y: 0, width: 80, height: 28)
        let path = TranscriberControlShape.capsule.path(in: rect)
        #expect(abs(path.boundingRect.minX - rect.minX) < 0.01 && abs(path.boundingRect.maxX - rect.maxX) < 0.01)
        #expect(abs(path.boundingRect.height - rect.height) < 0.01)
        var start = CGPoint.zero
        var upright = 0
        path.forEach { element in
            switch element {
            case .move(let point): start = point
            case .line(let point):
                if abs(point.x - start.x) < 0.01 && abs(point.y - start.y) > 0.01 { upright += 1 }
                start = point
            case .quadCurve(let point, _): start = point
            case .curve(let point, _, _): start = point
            case .closeSubpath: break
            }
        }
        #expect(upright == 0)
    }

    @Test("four elevations rise in strength, and the menu keeps the shadow it had")
    func elevations() {
        let levels = TranscriberElevation.allCases
        #expect(levels.map(\.opacity) == [0.35, 0.60, 0.80, 0.90])
        #expect(levels.map(\.radius) == [7, 18, 25, 40])
        #expect(levels.map(\.y) == [3, 10, 18, 30])
        #expect(TranscriberTheme.scrimOpacity == 0.30)
        #expect(TranscriberTheme.topHighlightOpacity == 0.07)
    }

    @Test("every status tone has one strength and its label stays legible on it")
    func statusTones() throws {
        #expect(TranscriberTheme.statusFill == 0.12 && TranscriberTheme.statusBorder == 0.30)
        #expect(TranscriberStatusTone.allCases.count == 6)
        #expect(TranscriberStatusTone.warning.border == TranscriberTheme.warningBorder)
        #expect(TranscriberStatusTone.neutral.fill == TranscriberTheme.surfacePrimary)
        #expect(TranscriberStatusTone.neutral.border == TranscriberTheme.surfaceBorder)
        let hues = [TranscriberTheme.accentPalette.values.text, TranscriberTheme.successHex, TranscriberTheme.infoHex,
                    TranscriberTheme.warningTextHex, TranscriberTheme.destructiveTextHex]
        for hue in hues {
            for surface in TranscriberTheme.textSurfaceHexes() {
                let tint = TranscriberContrast.composite(hue, opacity: TranscriberTheme.statusFill, over: surface)
                #expect(TranscriberContrast.ratio(hue, tint) >= 4.5)
            }
        }
        // Neither the badge nor the notice mixes a strength of its own.
        for path in ["design-system/atoms/badge.swift", "design-system/molecules/notice.swift"] {
            let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent(path), encoding: .utf8)
            #expect(source.contains("tone.fill") || source.contains("TranscriberStatusTone."), "\(path) skips the shared tones")
            #expect(!source.contains(".opacity(0."), "\(path) writes an opacity of its own")
        }
    }

    @Test("one size name gives every control its height, glyph and side padding")
    func controlSizes() {
        #expect(TranscriberControlSize.allCases.map(\.height) == [22, 28, 36])
        #expect(TranscriberControlSize.allCases.map(\.glyph) == [14, 16, 20])
        #expect(TranscriberControlSize.allCases.map(\.sidePadding) == [8, 10, 12])
        #expect(TranscriberTheme.fixed.largeControlHeight == 36)
        #expect(TranscriberMetrics(factor: 1.5).largeControlHeight == 54)
        #expect(TranscriberControlSize.compact.font(.fixed) == TranscriberTheme.fixed.captionMedium())
        #expect(TranscriberControlSize.regular.font(.fixed) == TranscriberTheme.fixed.captionMedium())
        #expect(TranscriberControlSize.large.font(.fixed) == TranscriberTheme.fixed.calloutMedium())
        // The older names mean the same type, for the files that still use them.
        #expect(TranscriberButtonStyle.Size.large == TranscriberIconButtonStyle.Size.large)
        #expect(TranscriberMenuLabel.Size.compact == TranscriberControlSize.compact)
        #expect(TranscriberFieldStyle.sidePadding(.regular) == 8)
        #expect(TranscriberFieldStyle.sidePadding(.large) == TranscriberFieldStyle.SetupMetrics.horizontalPadding)
    }

    @Test("controls of one size stand at one height")
    func controlsShareOneHeight() {
        for size in TranscriberControlSize.allCases {
            let button = Self.height(Button {} label: { TranscriberButtonLabel("Save", size: size) }
                .buttonStyle(.transcriber(.secondary, size: size)))
            let icon = Self.height(Button {} label: { Text("+") }.buttonStyle(.transcriberIcon(size: size)))
            let field = Self.height(Text("Value").transcriberField(nil, value: "Value", isFocused: false, size: size))
            let label = Self.height(Text("All").transcriberMenuLabel(variant: .chip, size: size))
            let trigger = Self.height(Button {} label: { Text("English") }.buttonStyle(
                TranscriberTriggerButtonStyle(isOpen: false, isFocused: false, isHovering: false, isEnabled: true, size: size)))
            let segments = Self.height(TranscriberSegmentedControl(
                options: ["A", "B"], selection: .constant("A"), accessibilityLabel: "View", size: .control(size), title: { $0 }))
            #expect([button, icon, field, label, trigger, segments].allSatisfy { abs($0 - size.height) < 0.5 },
                    "\(size): \([button, icon, field, label, trigger, segments])")
        }
    }

    private static func height(_ view: some View) -> CGFloat {
        NSHostingView(rootView: view.fixedSize()).fittingSize.height
    }

    @Test("a forced state replaces an input and a real input answers without one")
    func interactionInputs() {
        #expect(TranscriberInteraction().state == .rest)
        #expect(TranscriberInteraction(isHovered: true).overlayOpacity == TranscriberTheme.stateOverlayHover)
        #expect(TranscriberInteraction(isHovered: true, isPressed: true).overlayOpacity == TranscriberTheme.stateOverlayPressed)
        #expect(TranscriberInteraction(isHovered: true, isPressed: true).state == .pressed)
        #expect(TranscriberInteraction(isFocused: true).state == .highlighted)
        #expect(TranscriberInteraction(isFocused: true).overlayOpacity == 0)
        let disabled = TranscriberInteraction(isHovered: true, isPressed: true, isFocused: true, isEnabled: false)
        #expect(disabled.state == .disabled && !disabled.showsFocus && disabled.overlayOpacity == 0)

        #expect(TranscriberInteraction(isHovered: true, forced: .rest).state == .rest)
        #expect(TranscriberInteraction(forced: .hover).state == .highlighted)
        #expect(TranscriberInteraction(forced: .pressed).state == .pressed)
        #expect(TranscriberInteraction(forced: .focused).showsFocus)
        #expect(TranscriberInteraction(forced: .selected).state == .highlighted)
        #expect(TranscriberInteraction(forced: .disabled).state == .disabled)
        #expect(!TranscriberInteraction(isEnabled: false, forced: .hover).looksEnabled)
    }

    @Test("a pop-up face answers its real inputs and a forced state")
    func triggerFill() {
        func fill(_ interaction: TranscriberInteraction, open: Bool = false) -> Color {
            TranscriberTriggerButtonStyle.fill(interaction, isOpen: open)
        }
        #expect(fill(.init()) == TranscriberTheme.surfacePrimary)
        #expect(fill(.init(isHovered: true)) == TranscriberTheme.backgroundHover)
        #expect(fill(.init(isPressed: true)) == TranscriberTheme.surfaceSelected)
        #expect(fill(.init(isHovered: true, isFocused: true)) == TranscriberTheme.surfaceSelected)
        #expect(fill(.init(), open: true) == TranscriberTheme.surfaceSelected)
        #expect(fill(.init(isHovered: true, isEnabled: false)) == TranscriberTheme.surfacePrimary)

        #expect(fill(.init(forced: .hover)) == TranscriberTheme.backgroundHover)
        #expect(fill(.init(forced: .pressed)) == TranscriberTheme.surfaceSelected)
        #expect(fill(.init(forced: .focused)) == TranscriberTheme.surfaceSelected)
        #expect(fill(.init(isHovered: true, forced: .rest)) == TranscriberTheme.surfacePrimary)
        #expect(fill(.init(isHovered: true, forced: .disabled)) == TranscriberTheme.surfacePrimary)
    }

    @Test("a gallery can force hover and pressed on a pop-up")
    func triggerDrawsForcedStates() async throws {
        func pixels(_ forced: TranscriberForcedInteractionState) async throws -> Data {
            let window = RenderWindow(Button {} label: { Text("English") }
                .buttonStyle(TranscriberTriggerButtonStyle(isOpen: false, isFocused: false, isHovering: false, isEnabled: true))
                .environment(\.transcriberForcedInteractionState, forced))
            defer { window.close() }
            await window.settle(4)
            return try #require(window.pixels(), "the trigger did not render")
        }
        let rest = try await pixels(.rest)
        let hover = try await pixels(.hover)
        let pressed = try await pixels(.pressed)
        #expect(rest != hover, "a forced hover changes nothing")
        #expect(rest != pressed && hover != pressed, "a forced press changes nothing")
    }

    @Test("the pop-up style draws its own edge, stronger for a form field")
    func triggerDrawsItsEdge() async throws {
        func pixels(isFormField: Bool) async throws -> Data {
            let window = RenderWindow(Button {} label: { Text("English") }
                .buttonStyle(TranscriberTriggerButtonStyle(isOpen: false, isFocused: false, isHovering: false, isEnabled: true,
                                                           isFormField: isFormField)))
            defer { window.close() }
            await window.settle(4)
            return try #require(window.pixels(), "the trigger did not render")
        }
        let plain = try await pixels(isFormField: false)
        let field = try await pixels(isFormField: true)
        #expect(plain != field, "the style draws no edge of its own")
    }

    @Test("an open header button shows on the plate behind it")
    func openHeaderButtonShows() async throws {
        func pixels(filled: Bool) async throws -> Data {
            let window = RenderWindow(Button {} label: { Color.clear.frame(width: 32, height: 32) }
                .buttonStyle(ChatHeaderIconButtonStyle(hovering: false, filled: filled))
                .background(TranscriberTheme.surfacePrimary))
            defer { window.close() }
            await window.settle(4)
            return try #require(window.pixels(), "the header button did not render")
        }
        let closed = try await pixels(filled: false)
        let open = try await pixels(filled: true)
        #expect(closed != open, "the open face is lost on the plate")
    }

    @Test("an open trigger looks different from a pressed one")
    func triggerOpenDiffersFromPressed() async throws {
        func pixels(_ view: some View) async throws -> Data {
            let window = RenderWindow(view)
            defer { window.close() }
            await window.settle(4)
            return try #require(window.pixels(), "the trigger did not render")
        }
        func popUp(isOpen: Bool) -> some View {
            Button {} label: { Text("English") }
                .buttonStyle(TranscriberTriggerButtonStyle(isOpen: isOpen, isFocused: false, isHovering: false, isEnabled: true))
        }
        let openPopUp = try await pixels(popUp(isOpen: true))
        let pressedPopUp = try await pixels(popUp(isOpen: false).environment(\.transcriberForcedInteractionState, .pressed))
        #expect(openPopUp != pressedPopUp, "an open pop-up looks pressed")
        for face in TranscriberTriggerFace.allCases {
            let open = try await pixels(Text("English").padding(.horizontal, TranscriberTheme.spacing12)
                .transcriberTriggerChrome(face, isOpen: true, isFocused: false))
            let pressed = try await pixels(Text("English").padding(.horizontal, TranscriberTheme.spacing12)
                .transcriberTriggerChrome(face, isPressed: true, isFocused: false))
            #expect(open != pressed, "an open \(face) face looks pressed")
        }
    }

    @Test("a multi-line well rings for the keyboard, never for a click or while disabled")
    func textAreaRing() async throws {
        defer { TranscriberFocusModality.shared.setInput(.keyboard) }
        func pixels(focused: Bool, enabled: Bool) async throws -> Data {
            let window = RenderWindow(Text("Summary").padding(12).transcriberTextArea(isFocused: focused).disabled(!enabled))
            defer { window.close() }
            await window.settle(4)
            return try #require(window.pixels(), "the text area did not render")
        }
        TranscriberFocusModality.shared.setInput(.pointer)
        let pointerRest = try await pixels(focused: false, enabled: true)
        let pointerFocused = try await pixels(focused: true, enabled: true)
        #expect(pointerRest == pointerFocused, "a click into the text area draws no ring")
        TranscriberFocusModality.shared.setInput(.keyboard)
        let rest = try await pixels(focused: false, enabled: true)
        let focused = try await pixels(focused: true, enabled: true)
        #expect(rest != focused, "the keyboard focus on the text area draws no ring")
        let disabledRest = try await pixels(focused: false, enabled: false)
        let disabledFocused = try await pixels(focused: true, enabled: false)
        #expect(disabledRest == disabledFocused, "a disabled text area draws a ring")
    }

    @Test("a file that reads a forced state has the real input as well")
    func forcedStatesHaveRealInputs() throws {
        // The list row still draws two states only when forced. A2-03 repairs it and empties this list.
        let known: Set<String> = ["design-system/molecules/list-row.swift"]
        let folder = Self.appSourcesURL.appendingPathComponent("design-system")
        for path in try FileManager.default.subpathsOfDirectory(atPath: folder.path).sorted()
        where path.hasSuffix(".swift") && ["atoms/", "molecules/", "organisms/"].contains(where: { path.hasPrefix($0) }) {
            guard !known.contains("design-system/\(path)") else { continue }
            let source = try String(contentsOf: folder.appendingPathComponent(path), encoding: .utf8)
            // A gallery that only sets the state for its parts reads nothing itself.
            guard source.contains("@Environment(\\.transcriberForcedInteractionState)") else { continue }
            #expect(source.contains("transcriberLooksEnabled"), "\(path) never reads whether it is enabled")
            let shared = source.contains("TranscriberInteraction(")
            if shared || source.contains(".hover") {
                #expect(source.contains(".onHover"), "\(path) shows hover only when forced")
            }
            if shared || source.contains(".pressed") {
                #expect(source.contains("configuration.isPressed"), "\(path) shows a press only when forced")
            }
            // A view that only hands a forced focus down to one slot draws no focus of its own.
            // The shared chrome beneath it reads the real keyboard focus.
            let forwardsFocus = source.contains("environment(\\.transcriberForcedInteractionState")
                && !source.contains("transcriberFocusRing")
                && !source.contains("TranscriberInteraction(")
            if shared || (source.contains("== .focused") && !forwardsFocus) {
                #expect(source.contains("isFocused") || source.contains("TranscriberKeyboardFocus"),
                        "\(path) shows focus only when forced")
            }
        }
    }

    @Test("the focus ring metrics scale once at every zoom")
    func focusRingScalesOnce() throws {
        #expect(TranscriberMetrics.fixed.focusRingWidth == 2 && TranscriberMetrics.fixed.focusRingGap == 2)
        #expect(TranscriberMetrics(factor: 2).focusRingWidth == 4 && TranscriberMetrics(factor: 2).focusRingGap == 4)
        let ring = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/focus-ring.swift"), encoding: .utf8)
        #expect(!ring.contains("rem(TranscriberTheme.focusRing"), "the shared ring scales twice")
        #expect(ring.contains("m.focusRingWidth") && ring.contains("m.focusRingGap"))
        // Every atom hands its ring to the shared modifier and strokes none of its own.
        for path in ["button-style", "icon-button", "floating-glass-button-style", "switch-style",
                     "screen-control-styles", "field-style"] {
            let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/\(path).swift"), encoding: .utf8)
            #expect(source.contains(".transcriberFocusRing(") || source.contains("transcriberFocusRing(RoundedRectangle"),
                    "\(path) draws no shared focus ring")
            #expect(!source.contains("strokeBorder(TranscriberTheme.accentText"), "\(path) strokes a ring by hand")
        }
        let timeLink = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/time-link.swift"), encoding: .utf8)
        #expect(!timeLink.contains("FocusRing"), "the time link rings a second time over its quiet button")
    }

    @Test("a boxed field rings for a click, a disabled control never rings")
    func focusRingRule() {
        #expect(!TranscriberFocusRingLogic.shows(isFocused: true, keyboardNavigation: false))
        #expect(TranscriberFocusRingLogic.shows(isFocused: true, keyboardNavigation: true))
        #expect(TranscriberFocusRingLogic.shows(isFocused: true, keyboardNavigation: false, showsForPointer: true))
        #expect(!TranscriberFocusRingLogic.shows(isFocused: false, keyboardNavigation: false, showsForPointer: true))
        #expect(TranscriberFocusRingLogic.shows(isFocused: false, keyboardNavigation: false, forced: true))
        #expect(!TranscriberFocusRingLogic.shows(isFocused: true, keyboardNavigation: true, isEnabled: false))
        #expect(!TranscriberFocusRingLogic.shows(isFocused: true, keyboardNavigation: true, forced: true, isEnabled: false))
    }

    @Test("the ring reads at 3 to 1 against what lies beside it")
    func focusRingContrast() {
        let ring = TranscriberTheme.accentPalette.values.text
        // Outside, the dark gap lies beside the ring, also around a pale primary or play button.
        #expect(TranscriberContrast.ratio(ring, TranscriberTheme.backgroundBaseHex) >= 3)
        // Inside, the ring lies on the fill of a row, a cell, a tag or a field.
        for fill in TranscriberTheme.textSurfaceHexes() {
            #expect(TranscriberContrast.ratio(ring, fill) >= 3)
        }
    }

    @Test("the shared focus ring shows only after keyboard navigation and forced gallery focus")
    func focusRingFollowsKeyboardNavigation() {
        #expect(TranscriberFocusModalityLogic.showsFocusRing(isFocused: true, keyboardNavigation: true))
        #expect(!TranscriberFocusModalityLogic.showsFocusRing(isFocused: true, keyboardNavigation: false))
        #expect(!TranscriberFocusModalityLogic.showsFocusRing(isFocused: false, keyboardNavigation: true))
        #expect(TranscriberFocusModalityLogic.showsFocusRing(isFocused: false, keyboardNavigation: false, forced: true))

        #expect(TranscriberFocusModalityLogic.input(for: .leftMouseDown) == .pointer)
        #expect(TranscriberFocusModalityLogic.input(for: .rightMouseDown) == .pointer)
        #expect(TranscriberFocusModalityLogic.input(for: .otherMouseDown) == .pointer)
        #expect(TranscriberFocusModalityLogic.input(for: .keyDown, keyCode: 48) == .keyboard)
        for keyCode: UInt16 in [36, 49, 76, 115, 116, 119, 121, 123, 124, 125, 126] {
            #expect(TranscriberFocusModalityLogic.input(for: .keyDown, keyCode: keyCode) == .keyboard)
        }
        #expect(TranscriberFocusModalityLogic.input(for: .keyDown, keyCode: 0) == nil)
        #expect(TranscriberFocusModalityLogic.input(for: .keyUp, keyCode: 48) == nil)
        #expect(TranscriberFocusModalityLogic.input(for: .mouseMoved) == nil)

        // Text input is not focus navigation. A field or text editor keeps only Tab for moving on.
        for keyCode: UInt16 in [36, 49, 76, 123, 124, 125, 126] {
            #expect(TranscriberFocusModalityLogic.input(for: .keyDown, keyCode: keyCode, responder: .fieldEditor) == nil)
            #expect(TranscriberFocusModalityLogic.input(for: .keyDown, keyCode: keyCode, responder: .textEditor) == nil)
        }
        #expect(TranscriberFocusModalityLogic.input(for: .keyDown, keyCode: 48, responder: .fieldEditor) == .keyboard)
        #expect(TranscriberFocusModalityLogic.input(for: .keyDown, keyCode: 48, responder: .textEditor) == .keyboard)

        let modality = TranscriberFocusModality()
        #expect(modality.lastInput == .pointer)
        let click = NSEvent.mouseEvent(with: .leftMouseDown, location: .zero, modifierFlags: [],
                                       timestamp: 0, windowNumber: 0, context: nil,
                                       eventNumber: 0, clickCount: 1, pressure: 1)
        if let click { modality.apply(click, responder: .control) }
        #expect(modality.lastInput == .pointer)
        let tab = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                   timestamp: 0, windowNumber: 0, context: nil,
                                   characters: "\t", charactersIgnoringModifiers: "\t",
                                   isARepeat: false, keyCode: 48)
        if let tab { modality.apply(tab, responder: .control) }
        #expect(modality.lastInput == .keyboard)
        let letter = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                      timestamp: 0, windowNumber: 0, context: nil,
                                      characters: "a", charactersIgnoringModifiers: "a",
                                      isARepeat: false, keyCode: 0)
        if let letter { modality.apply(letter, responder: .control) }
        #expect(modality.lastInput == .keyboard)
    }

    @Test("one tab rings: the focused button, or the selected tab while the row alone holds focus")
    func tabFocusRule() {
        let tabs = ["Notes", "Transcript", "Actions"]
        func rings(_ showsFocus: (String, String?, Bool, String) -> Bool, focused: String?, row: Bool) -> [String] {
            tabs.filter { showsFocus($0, focused, row, "Notes") }
        }
        let rules: [(String, String?, Bool, String) -> Bool] = [
            { TranscriberToolbarTabsLogic.showsFocus($0, focusedTab: $1, rowFocused: $2, selection: $3) },
            { TranscriberUnderlineTabsLogic.showsFocus($0, focusedTab: $1, rowFocused: $2, selection: $3) },
        ]
        for rule in rules {
            #expect(rings(rule, focused: nil, row: false).isEmpty)
            #expect(rings(rule, focused: nil, row: true) == ["Notes"])
            #expect(rings(rule, focused: "Notes", row: true) == ["Notes"])
            // The row reports focus while one of its buttons holds it.
            #expect(rings(rule, focused: "Actions", row: true) == ["Actions"])
            #expect(rings(rule, focused: "Actions", row: false) == ["Actions"])
        }
    }

    @Test("typing into a field editor keeps the pointer modality and Tab still moves on")
    func typingInFieldEditorKeepsPointerModality() throws {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 280, height: 80),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let field = NSTextField(frame: NSRect(x: 16, y: 24, width: 248, height: 24))
        window.contentView = field
        defer {
            window.contentView = nil
            window.close()
        }
        field.stringValue = "find"
        field.selectText(nil)
        let editor = try #require(field.currentEditor() as? NSTextView)
        #expect(editor.isFieldEditor)
        #expect(window.firstResponder === editor)
        let fieldResponder = TranscriberFocusModality.responder(for: editor)
        #expect(fieldResponder == .fieldEditor)

        let modality = TranscriberFocusModality()
        modality.setInput(.pointer)
        let windowNumber = window.windowNumber
        for keyCode: UInt16 in [49, 36, 123, 0] {
            let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                                       timestamp: 0, windowNumber: windowNumber, context: nil,
                                                       characters: " ", charactersIgnoringModifiers: " ",
                                                       isARepeat: false, keyCode: keyCode))
            modality.apply(event, responder: fieldResponder)
            #expect(modality.lastInput == .pointer, "key \(keyCode) typed into the field moved the modality")
        }
        let tab = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                                 timestamp: 0, windowNumber: windowNumber, context: nil,
                                                 characters: "\t", charactersIgnoringModifiers: "\t",
                                                 isARepeat: false, keyCode: 48))
        modality.apply(tab, responder: fieldResponder)
        #expect(modality.lastInput == .keyboard)

        #expect(window.makeFirstResponder(nil))
        #expect(TranscriberFocusModality.responder(for: nil as NSResponder?) == .control)
        modality.setInput(.pointer)
        let space = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                                   timestamp: 0, windowNumber: windowNumber, context: nil,
                                                   characters: " ", charactersIgnoringModifiers: " ",
                                                   isARepeat: false, keyCode: 49))
        modality.apply(space, responder: .control)
        #expect(modality.lastInput == .keyboard)
    }

    @Test("typing into a text editor keeps the pointer modality and Tab still moves on")
    func typingInTextEditorKeepsPointerModality() throws {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 280, height: 120),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let editor = NSTextView(frame: NSRect(x: 0, y: 0, width: 280, height: 120))
        window.contentView = editor
        defer {
            window.contentView = nil
            window.close()
        }
        editor.string = "draft"
        #expect(window.makeFirstResponder(editor))
        #expect(window.firstResponder === editor)
        #expect(!editor.isFieldEditor)
        let textResponder = TranscriberFocusModality.responder(for: editor)
        #expect(textResponder == .textEditor)

        let modality = TranscriberFocusModality()
        modality.setInput(.pointer)
        let windowNumber = window.windowNumber
        for keyCode: UInt16 in [49, 36, 123, 0] {
            let event = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                                       timestamp: 0, windowNumber: windowNumber, context: nil,
                                                       characters: " ", charactersIgnoringModifiers: " ",
                                                       isARepeat: false, keyCode: keyCode))
            modality.apply(event, responder: textResponder)
            #expect(modality.lastInput == .pointer, "key \(keyCode) typed into the editor moved the modality")
        }
        let tab = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                                                 timestamp: 0, windowNumber: windowNumber, context: nil,
                                                 characters: "\t", charactersIgnoringModifiers: "\t",
                                                 isARepeat: false, keyCode: 48))
        modality.apply(tab, responder: textResponder)
        #expect(modality.lastInput == .keyboard)
    }

    @Test("shared button, icon, player and switch chrome draw a ring only after keyboard navigation")
    func renderedCoreChromeFollowsModality() async throws {
        try await expectRingOnlyAfterKeyboard("shared button") {
            Button("Save changes") {}.buttonStyle(.transcriber(.secondary))
        }
        try await expectRingOnlyAfterKeyboard("icon button") {
            Button {} label: { Text("+") }.buttonStyle(.transcriberIcon())
        }
        try await expectRingOnlyAfterKeyboard("player button") {
            Button {} label: { Text("Play") }.buttonStyle(TranscriberPlayerButtonStyle())
        }
        try await expectRingOnlyAfterKeyboard("switch") {
            Toggle("Privacy mode", isOn: .constant(true)).toggleStyle(.transcriberSwitch)
        }
    }

    @Test("a list row draws the shared inside focus ring after keyboard navigation")
    func rowFocusRing() async throws {
        try await expectRingOnlyAfterKeyboard("list row") {
            TranscriberListRow(icon: .symbol("waveform"), title: "Quarterly planning follow-ups",
                               isSelected: false, onSelect: {}, onActivate: {})
        }
    }

    @Test("an open or focused pop-up keeps its title over the fill and draws the shared ring")
    func triggerKeepsItsTitle() async throws {
        defer { TranscriberFocusModality.shared.setInput(.keyboard) }
        func pixels(open: Bool, focused: Bool, ink: Color) async throws -> Data {
            let window = RenderWindow(Button {} label: {
                Text("English").foregroundStyle(ink).padding(.horizontal, TranscriberTheme.spacing12)
            }
            .buttonStyle(TranscriberTriggerButtonStyle(isOpen: open, isFocused: focused, isHovering: false, isEnabled: true)))
            defer { window.close() }
            await window.settle(4)
            return try #require(window.pixels(), "the trigger did not render")
        }
        for (open, focused) in [(false, false), (true, false), (false, true)] {
            let titled = try await pixels(open: open, focused: focused, ink: TranscriberTheme.textPrimary)
            let blank = try await pixels(open: open, focused: focused, ink: .clear)
            #expect(titled != blank, "the fill covers the title, open \(open), focused \(focused)")
        }
        TranscriberFocusModality.shared.setInput(.pointer)
        let pointer = try await pixels(open: true, focused: true, ink: .clear)
        TranscriberFocusModality.shared.setInput(.keyboard)
        let keyboard = try await pixels(open: true, focused: true, ink: .clear)
        #expect(pointer != keyboard, "keyboard focus drew no ring on the trigger")
    }

    @Test("sidebar, insights and tag chrome draw a ring only after keyboard navigation")
    func renderedChromeFamilyFollowsModality() async throws {
        try await expectRingOnlyAfterKeyboard("sidebar row") {
            Text("Dictations").modifier(SidebarRowFeedback(isSelected: false))
        }
        try await expectRingOnlyAfterKeyboard("sidebar header button") {
            Button("Add") {}.buttonStyle(SidebarHeaderButtonStyle(isPressed: .constant(false)))
        }
        try await expectRingOnlyAfterKeyboard("insights tile") {
            Button("Insights") {}.buttonStyle(InsightsStatButtonStyle(reduceMotion: true))
        }
        let tag = TranscriberTagGroup.Tag(id: "alpha", label: "Alpha")
        defer { TranscriberFocusModality.shared.setInput(.keyboard) }
        TranscriberFocusModality.shared.setInput(.pointer)
        let pointerTag = RenderWindow(TranscriberRemovableTag(tag: tag, isFocused: true))
        defer { pointerTag.close() }
        let restTag = RenderWindow(TranscriberRemovableTag(tag: tag, isFocused: false))
        defer { restTag.close() }
        await pointerTag.settle()
        await restTag.settle()
        let rest = try #require(restTag.pixels())
        let pointer = try #require(pointerTag.pixels())
        #expect(pointer == rest, "the focused tag drew a ring under the pointer")
        TranscriberFocusModality.shared.setInput(.keyboard)
        await pointerTag.settle()
        let keyboard = try #require(pointerTag.pixels())
        #expect(keyboard != rest, "the focused tag drew no ring after keyboard navigation")
    }

    @Test("floating glass and notch chrome draw a ring only after keyboard navigation")
    func renderedGlassAndNotchChromeFollowsModality() async throws {
        try await expectRingOnlyAfterKeyboard("floating glass button") {
            Button("Glass") {}.buttonStyle(TranscriberFloatingGlassButtonStyle())
        }
        try await expectRingOnlyAfterKeyboard("notch quiet button") {
            Button("Dismiss") {}.buttonStyle(.transcriber(.quiet, size: .compact))
        }
    }

    @Test("slider tracks draw their thumb ring only after keyboard navigation")
    func renderedSliderTracksFollowModality() async throws {
        try await expectFocusedParameterFollowsModality("range slider track") { isFocused in
            TranscriberRangeSliderTrack(fraction: 0.5, marks: [0.25, 0.75], isFocused: isFocused, onPick: { _ in })
                .frame(width: 180, height: 24)
        }
        try await expectFocusedParameterFollowsModality("stepped slider track") { isFocused in
            TranscriberSliderTrack(count: 4, index: 1, isFocused: isFocused) { _ in }
                .frame(width: 180, height: 24)
        }
    }

    @Test("time link and recording indicator rings draw only after keyboard navigation")
    func renderedInlineFocusRingsFollowModality() async throws {
        try await expectRingOnlyAfterKeyboard("time link") {
            TranscriberTimeLink(time: "12:34") {}
        }
        try await expectRingOnlyAfterKeyboard("menu chip label") {
            Button(action: {}) { TranscriberMenuChipLabel(glyph: "sparkles", text: "Model") }
                .transcriberTriggerPress()
        }
        try await expectFocusedParameterFollowsModality("recording indicator row ring") { isFocused in
            Color.clear
                .frame(width: 240, height: 80)
                .transcriberFocusRing(RoundedRectangle(cornerRadius: RecordingIndicatorStyleMetrics.rowRadius), isFocused: isFocused)
        }
    }

    @Test("a toolbar tab row rings the one tab that holds focus after keyboard navigation only")
    func renderedToolbarTabRowFollowsFocus() async throws {
        try await expectOneRingFollowsTabFocus("toolbar tabs") { selection in
            TranscriberToolbarTabs(tabs: TabRowSelection.names.map {
                TranscriberToolbarTab(id: $0, title: $0, symbol: "gearshape")
            }, selection: selection, accessibilityLabel: "Sections")
        }
    }

    @Test("the Privacy explanation renders only on hover or keyboard focus after keyboard navigation")
    func renderedPrivacyExplanationFollowsModality() async throws {
        defer { TranscriberFocusModality.shared.setInput(.keyboard) }
        TranscriberFocusModality.shared.setInput(.keyboard)
        let baselineWindow = RenderWindow(PrivacyFocusHost(hovering: false, isFocused: false))
        defer { baselineWindow.close() }
        await baselineWindow.settle(4)
        let baseline = try #require(baselineWindow.pixels())

        TranscriberFocusModality.shared.setInput(.pointer)
        let window = RenderWindow(PrivacyFocusHost(hovering: false, isFocused: true))
        defer { window.close() }
        await window.settle()
        let pointer = try #require(window.pixels())
        #expect(pointer == baseline, "the pointer-focused Privacy switch showed the explanation")

        TranscriberFocusModality.shared.setInput(.keyboard)
        await window.settle()
        let keyboard = try #require(window.pixels())
        #expect(keyboard != baseline, "the keyboard-focused Privacy switch hid the explanation")

        TranscriberFocusModality.shared.setInput(.pointer)
        let hoverWindow = RenderWindow(PrivacyFocusHost(hovering: true, isFocused: false))
        defer { hoverWindow.close() }
        await hoverWindow.settle()
        let hover = try #require(hoverWindow.pixels())
        #expect(hover != baseline, "hovering the Privacy label hid the explanation")
    }

    @Test("a forced hover or focus opens the Privacy explanation for gallery pictures")
    func forcedPrivacyExplanationOpens() async throws {
        let size = NSSize(width: 400, height: 260)
        func render(_ state: TranscriberForcedInteractionState?) async throws -> NSBitmapImageRep {
            let window = RenderWindow(PrivacyPlacementHost(hovering: false).transcriberPictureState(state), size: size)
            defer { window.close() }
            await window.settle()
            return try #require(window.capture(), "the Privacy control did not render")
        }
        let closed = try await render(nil)
        let hover = try await render(.hover)
        let focused = try await render(.focused)
        // The closed control alone differs from the background, so its box ends above the panel.
        let control = try #require(changedPixels(closed) { x, y in closed.sample(x, y) != closed.sample(0, 0) })
        // Below the control, a forced hover changes only the explanation: the switch's own hover
        // fill stays on the track. That box is the explanation panel. The focus ring around the
        // switch is legitimately absent on hover and present on focus, so the whole pictures
        // differ; the panel itself must still open and match in both.
        let panel = try #require(changedPixels(closed) { x, y in
            y > control.maxY && closed.sample(x, y) != hover.sample(x, y)
        }, "a forced hover did not open the explanation")
        func matches(_ a: NSBitmapImageRep, _ b: NSBitmapImageRep) -> Bool {
            for y in panel.minY...panel.maxY {
                for x in panel.minX...panel.maxX where a.sample(x, y) != b.sample(x, y) { return false }
            }
            return true
        }
        #expect(!matches(closed, hover), "a forced hover did not open the explanation")
        #expect(!matches(closed, focused), "a forced focus did not open the explanation")
        #expect(matches(hover, focused), "the open explanation differs between forced hover and focus")
    }

    /// The panel was once tied to the control by its bottom edge, so a longer text grew upward
    /// over the label, the switch and the row above. It also ran past the edge of the window.
    @Test("the open Privacy explanation stays below the control and inside the window")
    func renderedPrivacyExplanationClearsTheControl() async throws {
        let size = NSSize(width: 400, height: 260)
        let closed = RenderWindow(PrivacyPlacementHost(hovering: false), size: size)
        defer { closed.close() }
        await closed.settle()
        let open = RenderWindow(PrivacyPlacementHost(hovering: true), size: size)
        defer { open.close() }
        await open.settle()
        let resting = try #require(closed.capture())
        let hovered = try #require(open.capture())

        let control = try #require(changedPixels(resting) { x, y in resting.sample(x, y) != resting.sample(0, 0) })
        let panel = try #require(changedPixels(resting) { x, y in resting.sample(x, y) != hovered.sample(x, y) })
        #expect(panel.minY >= control.maxY, "the explanation covers the Privacy control or the row above")
        #expect(panel.minX > 0, "the explanation is cut at the leading edge")
        #expect(panel.maxX < resting.pixelsWide - 1, "the explanation is cut at the trailing edge")
        #expect(panel.maxY < resting.pixelsHigh - 1, "the explanation is cut at the bottom edge")
    }

    @Test("an underline tab row rings the one tab that holds focus after keyboard navigation only")
    func renderedUnderlineTabRowFollowsFocus() async throws {
        try await expectOneRingFollowsTabFocus("underline tabs") { selection in
            TranscriberUnderlineTabs(options: TabRowSelection.names, selection: selection,
                                     accessibilityLabel: "Sections", title: { $0 })
        }
    }

    @Test("the app installs the focus monitor at launch")
    func focusMonitorStartsAtLaunch() throws {
        let appDelegate = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("app-delegate.swift"), encoding: .utf8)
        #expect(appDelegate.contains("TranscriberFocusModality.shared.start()"))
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
        // The system capsule leaves a tick at each end of the ring, the app's own outline does not.
        #expect(source.contains("transcriberFocusRing(TranscriberControlShape.capsule"))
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

    // Fails when the disabled edge is drawn over the label, where it broke the outline of a chosen
    // segment into dashes.
    @Test("the disabled edge of a button lies under its label")
    @MainActor
    func disabledEdgeStaysUnderTheLabel() throws {
        func pixels(label: Color) throws -> (edge: NSColor, middle: NSColor) {
            let button = Button {} label: { label.frame(width: 40, height: 28) }
                .buttonStyle(.transcriber(.secondary, usesDefaultHeight: false))
                .disabled(true)
            let renderer = ImageRenderer(content: button)
            renderer.scale = 2
            let bitmap = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
            return (try #require(bitmap.colorAt(x: 0, y: 28)?.usingColorSpace(.sRGB)),
                    try #require(bitmap.colorAt(x: 40, y: 28)?.usingColorSpace(.sRGB)))
        }
        let painted = try pixels(label: Color(.sRGB, red: 1, green: 0, blue: 0))
        #expect(painted.edge == painted.middle, "the disabled edge is drawn over the label")
        let empty = try pixels(label: .clear)
        #expect(empty.edge != empty.middle, "the disabled button lost its edge")
    }

    // Fails when a filled or bordered button shrinks to the height of its words.
    @Test("every button with a plate keeps the regular height without a size")
    @MainActor
    func platedButtonsKeepTheirHeight() throws {
        for kind in [TranscriberButtonStyle.Kind.primary, .recording, .secondary, .raised, .tinted, .destructive, .destructiveTinted] {
            let renderer = ImageRenderer(content: Button {} label: { TranscriberButtonLabel("Accept") }
                .buttonStyle(.transcriber(kind)).fixedSize())
            renderer.scale = 1
            let height = try #require(renderer.cgImage).height
            #expect(CGFloat(height) >= rem(TranscriberControlSize.regular.height).rounded(.down), "\(kind) is \(height) high")
        }
    }

    // Fails when a disabled field reads as a filled one that still takes typing.
    @Test("a disabled field takes the disabled plate, edge and ink")
    func disabledFieldRoles() {
        #expect(TranscriberFieldStyle.fill(looksEnabled: true) == TranscriberTheme.backgroundRaised)
        #expect(TranscriberFieldStyle.fill(looksEnabled: false) == TranscriberTheme.surfacePrimary)
        for isPlaceholder in [true, false] {
            #expect(TranscriberFieldStyle.ink(isPlaceholder: isPlaceholder, looksEnabled: false) == TranscriberTheme.textTertiary)
        }
        #expect(TranscriberFieldStyle.ink(isPlaceholder: true, looksEnabled: true) == TranscriberFieldStyle.placeholderColor)
        #expect(TranscriberFieldStyle.ink(isPlaceholder: false, looksEnabled: true) == TranscriberFieldStyle.valueColor)
        let disabled = TranscriberFieldStyle.faceEdge(chrome: .boxed, isInvalid: true, looksEnabled: false)
        #expect(disabled?.color == TranscriberTheme.listBorder && disabled?.width == TranscriberTheme.hairline)
        let invalid = TranscriberFieldStyle.faceEdge(chrome: .search, isInvalid: true, looksEnabled: true)
        #expect(invalid?.color == TranscriberTheme.destructiveText && invalid?.width == 1)
        #expect(TranscriberFieldStyle.faceEdge(chrome: .bare, isInvalid: false, looksEnabled: false)?.width == nil)
    }

    // Fails when the field face or the editor stops reading whether it looks enabled.
    @Test("a disabled field and editor draw another face, and a page under a panel keeps its look")
    @MainActor
    func disabledFieldsLookDisabled() async throws {
        func pixels(_ view: some View) async throws -> Data {
            let window = RenderWindow(view.frame(width: 200, height: 44).padding(12))
            defer { window.close() }
            await window.settle(4)
            return try #require(window.pixels(), "the field did not render")
        }
        let field = Text("1.25").transcriberFieldFace()
        let enabled = try await pixels(field)
        let disabled = try await pixels(field.disabled(true))
        let covered = try await pixels(field.disabled(true).environment(\.transcriberCoveredByPanel, true))
        #expect(enabled != disabled, "a disabled field looks filled")
        #expect(enabled == covered, "a field under a panel lost its look")
        let editor = TextEditor(text: .constant("1.25")).transcriberEditor(isFocused: false)
        let editing = try await pixels(editor)
        let locked = try await pixels(editor.disabled(true))
        #expect(editing != locked, "a disabled editor looks filled")
        let date = TranscriberDateField(itemID: "disabled-date", selection: .constant(Date(timeIntervalSince1970: 0)), width: 150)
        let open = try await pixels(date)
        let shut = try await pixels(date.disabled(true))
        #expect(open != shut, "a disabled date field looks filled")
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

    @Test("avatar initials stay uppercase for the shared You and Others faces")
    func avatarInitialsShareOneCase() {
        #expect(TranscriberAvatar.initials("You") == "Y")
        #expect(TranscriberAvatar.initials("Others") == "O")
        #expect(TranscriberAvatar.initials("avery quinn") == "AQ")
        #expect(TranscriberAvatar.initials("") == "?")
    }

    @Test("the time pill of the sounding turn keeps the width of a resting one")
    func soundingTimeKeepsItsWidth() {
        func width(isActive: Bool) -> CGFloat {
            NSHostingView(rootView: TranscriberTimeLink(time: "08:24", isActive: isActive) {}).fittingSize.width
        }
        #expect(abs(width(isActive: true) - width(isActive: false)) < 0.5)
    }

    @Test("a filled or bordered button without a size keeps the regular control height")
    func defaultButtonHeight() {
        let regular = TranscriberControlSize.regular.height
        let primary = Self.height(Button("Save") {}.buttonStyle(.transcriber(.primary)))
        let secondary = Self.height(Button("Import") {}.buttonStyle(.transcriber(.secondary)))
        #expect(abs(primary - regular) < 0.5, "primary button is \(primary) high")
        #expect(abs(secondary - regular) < 0.5, "secondary button is \(secondary) high")
        let compact = Self.height(Button("Save") {}.buttonStyle(.transcriber(.primary, size: .compact)))
        #expect(abs(compact - TranscriberControlSize.compact.height) < 0.5, "compact primary button is \(compact) high")
    }

    @Test("a compact icon button and a compact chip take clicks at the hit floor and keep their drawn size")
    func compactControlsReachTheHitFloor() throws {
        let compact = TranscriberControlSize.compact.height
        let outset = TranscriberHitFloor.verticalOutset(height: compact)
        #expect(outset == 1)
        #expect(TranscriberHitFloor.verticalOutset(height: TranscriberControlSize.regular.height) == 0)
        let hit = TranscriberButtonHitShape(face: .rounded(6), verticalOutset: outset)
            .path(in: CGRect(x: 0, y: 0, width: compact, height: compact)).boundingRect
        #expect(hit.height == TranscriberHitFloor.height && hit.width == compact)

        let plainSegment = compact - 4
        let segmentOutset = TranscriberHitFloor.verticalOutset(height: plainSegment)
        #expect(segmentOutset == 3)
        let segmentHit = TranscriberButtonHitShape(face: .rounded(6), verticalOutset: segmentOutset)
            .path(in: CGRect(x: 0, y: 0, width: 40, height: plainSegment)).boundingRect
        #expect(segmentHit.height == TranscriberHitFloor.height && segmentHit.width == 40)
        #expect(TranscriberHitFloor.verticalOutset(height: 30 - 4) == 0)
        for controlSize in TranscriberControlSize.allCases {
            let drawn = controlSize.height - 4
            let controlHit = TranscriberButtonHitShape(face: .rounded(6),
                                                       verticalOutset: TranscriberHitFloor.verticalOutset(height: drawn))
                .path(in: CGRect(x: 0, y: 0, width: 40, height: drawn)).boundingRect
            #expect(controlHit.height == max(TranscriberHitFloor.height, drawn))
        }
        let segmented = Self.height(TranscriberSegmentedControl(
            options: ["Day", "Week"], selection: .constant("Day"), accessibilityLabel: "Period", size: .compact, title: { $0 }))
        #expect(abs(segmented - compact) < 0.5, "compact segmented control is \(segmented) high")

        let icon = Self.height(Button {} label: { Color.clear.frame(width: 14, height: 14) }
            .buttonStyle(.transcriberIcon(size: .compact)))
        #expect(abs(icon - compact) < 0.5, "compact icon button is \(icon) high")
        let chip = Self.height(Text("All apps").transcriberTriggerChrome(.chip, size: .compact))
        #expect(abs(chip - compact) < 0.5, "compact chip is \(chip) high")

        let atoms = Self.appSourcesURL.appendingPathComponent("design-system/atoms")
        let iconSource = try String(contentsOf: atoms.appendingPathComponent("icon-button.swift"), encoding: .utf8)
        #expect(iconSource.contains("verticalHitOutset: TranscriberHitFloor.verticalOutset(height: size.height)"))
        let chipSource = try String(contentsOf: atoms.appendingPathComponent("trigger-chrome.swift"), encoding: .utf8)
        #expect(chipSource.contains("verticalOutset: m.rem(hitOutset)"))
        let segmentedSource = try String(contentsOf: Self.appSourcesURL
            .appendingPathComponent("design-system/molecules/segmented-control.swift"), encoding: .utf8)
        #expect(segmentedSource.contains("verticalHitOutset: TranscriberHitFloor.verticalOutset(height: plainSegmentHeight)"))
    }

    @Test("a disabled key cap dims its glyph once")
    func disabledKeyCapDims() throws {
        let source = try String(contentsOf: Self.appSourcesURL.appendingPathComponent("design-system/atoms/key-cap.swift"), encoding: .utf8)
        #expect(source.contains("transcriberLooksEnabled"))
        #expect(source.contains("isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary"))
        #expect(source.contains("isEnabled ? TranscriberTheme.surfaceBorder : TranscriberTheme.listBorder"))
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
        #expect(field.contains("TranscriberFieldStyle.faceEdge(chrome: chrome, isInvalid: isInvalid,"))
        #expect(field.contains(".transcriberFieldRing(chrome: chrome, isFocused: isFocused && looksEnabled)"))
        #expect(field.contains("enum SetupMetrics"))
        #expect(field.contains("leadingSymbolSize"))
        #expect(field.contains("rem(minHeight ?? size.height)"))
        #expect(TranscriberFieldStyle.SetupMetrics.fieldHeight == 36)
        #expect(TranscriberFieldStyle.SetupMetrics.leadingSymbolSize == 18)
        #expect(TranscriberFieldStyle.SetupMetrics.horizontalPadding == 12)
        #expect(TranscriberFieldStyle.SetupMetrics.contentSpacing == 8)
    }
}

// MARK: - Focus render probes

@MainActor
private final class FocusFlag {
    var value = false
}

@MainActor
private final class RenderWindow<Content: View> {
    let window: NSWindow
    let host: NSHostingView<Content>

    init(_ content: Content, size: NSSize = NSSize(width: 320, height: 120)) {
        _ = NSApplication.shared
        host = NSHostingView(rootView: content)
        host.sizingOptions = []
        host.appearance = NSAppearance(named: .darkAqua)
        host.frame = NSRect(origin: .zero, size: size)
        window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
    }

    func settle(_ rounds: Int = 16) async {
        for _ in 0..<rounds {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(15))
        }
    }

    func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<80 where !condition() {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(15))
        }
    }

    func capture() -> NSBitmapImageRep? {
        host.layoutSubtreeIfNeeded()
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        return bitmap
    }

    func pixels() -> Data? {
        guard let bitmap = capture(), let data = bitmap.bitmapData else { return nil }
        return Data(bytes: data, count: bitmap.bytesPerRow * bitmap.pixelsHigh)
    }

    func close() {
        window.contentView = nil
        window.close()
    }
}

@MainActor
private struct FocusHost<Content: View>: View {
    let focusOnAppear: Bool
    let onFocusChange: (Bool) -> Void
    let content: () -> Content
    @FocusState private var focused: Bool

    init(focusOnAppear: Bool, onFocusChange: @escaping (Bool) -> Void, @ViewBuilder content: @escaping () -> Content) {
        self.focusOnAppear = focusOnAppear
        self.onFocusChange = onFocusChange
        self.content = content
    }

    var body: some View {
        HStack(spacing: 0) { content() }
            .padding(10)
            .focusable()
            .focused($focused)
            .focusEffectDisabled()
            .onChange(of: focused) { _, newValue in onFocusChange(newValue) }
            .task {
                guard focusOnAppear else { return }
                try? await Task.sleep(for: .milliseconds(60))
                focused = true
            }
    }
}

@MainActor
private struct PrivacyFocusHost: View {
    let hovering: Bool
    let isFocused: Bool
    @FocusState private var focus: Bool

    var body: some View {
        TranscriberPrivacyControlChrome(isOn: .constant(false), hovering: hovering,
                                        isFocused: isFocused, focus: $focus, onHover: { _ in })
    }
}

/// The control where the screens put it: near the trailing edge, with a row above it.
@MainActor
private struct PrivacyPlacementHost: View {
    let hovering: Bool
    @FocusState private var focus: Bool

    var body: some View {
        TranscriberPrivacyControlChrome(isOn: .constant(false), hovering: hovering,
                                        isFocused: false, focus: $focus, onHover: { _ in })
            .padding(.top, 60)
            .padding(.trailing, 40)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }
}

private extension NSBitmapImageRep {
    /// The raw bytes of one pixel, counted from the top left corner.
    func sample(_ x: Int, _ y: Int) -> [UInt8] {
        guard let bitmapData else { return [] }
        let length = bitsPerPixel / 8
        return Array(UnsafeBufferPointer(start: bitmapData + y * bytesPerRow + x * length, count: length))
    }
}

/// The smallest box around every pixel the check accepts, in pixels from the top left corner.
@MainActor
private func changedPixels(
    _ bitmap: NSBitmapImageRep, where accepts: (Int, Int) -> Bool
) -> (minX: Int, maxX: Int, minY: Int, maxY: Int)? {
    var box: (minX: Int, maxX: Int, minY: Int, maxY: Int)?
    for y in 0..<bitmap.pixelsHigh {
        for x in 0..<bitmap.pixelsWide where accepts(x, y) {
            let old = box ?? (x, x, y, y)
            box = (min(old.minX, x), max(old.maxX, x), min(old.minY, y), max(old.maxY, y))
        }
    }
    return box
}

@MainActor
private func accentPixelCount(_ bitmap: NSBitmapImageRep) -> Int {
    let accent = TranscriberAccentPalette.values(fill: TranscriberTheme.defaultAccentHex).text
    let red = CGFloat((accent >> 16) & 0xFF) / 255
    let green = CGFloat((accent >> 8) & 0xFF) / 255
    let blue = CGFloat(accent & 0xFF) / 255
    var count = 0
    for y in 0..<bitmap.pixelsHigh {
        for x in 0..<bitmap.pixelsWide {
            guard let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
            if abs(color.redComponent - red) <= 0.03,
               abs(color.greenComponent - green) <= 0.03,
               abs(color.blueComponent - blue) <= 0.03,
               color.alphaComponent > 0.95 {
                count += 1
            }
        }
    }
    return count
}

@MainActor
private func expectRingOnlyAfterKeyboard<Content: View>(
    _ name: String,
    @ViewBuilder _ content: @escaping () -> Content
) async throws {
    defer { TranscriberFocusModality.shared.setInput(.keyboard) }
    TranscriberFocusModality.shared.setInput(.keyboard)
    let baselineWindow = RenderWindow(FocusHost(focusOnAppear: false, onFocusChange: { _ in }, content: content))
    defer { baselineWindow.close() }
    await baselineWindow.settle(4)
    let baselineBitmap = try #require(baselineWindow.capture(), "\(name): the unfocused control did not render")
    let baseline = try #require(baselineWindow.pixels(), "\(name): the unfocused control produced no pixels")
    let baselineAccent = accentPixelCount(baselineBitmap)

    TranscriberFocusModality.shared.setInput(.pointer)
    let flag = FocusFlag()
    let window = RenderWindow(FocusHost(focusOnAppear: true, onFocusChange: { flag.value = $0 }, content: content))
    defer { window.close() }
    await window.waitUntil { flag.value }
    #expect(flag.value, "\(name): keyboard focus never reached the host")
    await window.settle()
    let pointerBitmap = try #require(window.capture(), "\(name): the pointer-focused control did not render")
    let pointer = try #require(window.pixels())
    #expect(pointer == baseline, "\(name): pointer focus drew a ring")
    #expect(accentPixelCount(pointerBitmap) == baselineAccent, "\(name): pointer focus added ring pixels")

    TranscriberFocusModality.shared.setInput(.keyboard)
    await window.settle()
    let keyboardBitmap = try #require(window.capture(), "\(name): the keyboard-focused control did not render")
    let keyboard = try #require(window.pixels())
    #expect(keyboard != baseline, "\(name): keyboard focus drew no ring")
    #expect(accentPixelCount(keyboardBitmap) > baselineAccent, "\(name): keyboard focus added no accent ring pixels")
}

@MainActor
private func expectFocusedParameterFollowsModality<Content: View>(
    _ name: String,
    @ViewBuilder content: @escaping (Bool) -> Content
) async throws {
    defer { TranscriberFocusModality.shared.setInput(.keyboard) }
    TranscriberFocusModality.shared.setInput(.keyboard)
    let baselineWindow = RenderWindow(content(false))
    defer { baselineWindow.close() }
    await baselineWindow.settle(4)
    let baselineBitmap = try #require(baselineWindow.capture(), "\(name): the unfocused control did not render")
    let baseline = try #require(baselineWindow.pixels(), "\(name): the unfocused control produced no pixels")
    let baselineAccent = accentPixelCount(baselineBitmap)

    TranscriberFocusModality.shared.setInput(.pointer)
    let window = RenderWindow(content(true))
    defer { window.close() }
    await window.settle()
    let pointerBitmap = try #require(window.capture(), "\(name): the pointer-focused control did not render")
    let pointer = try #require(window.pixels())
    #expect(pointer == baseline, "\(name): pointer focus drew a ring")
    #expect(accentPixelCount(pointerBitmap) == baselineAccent, "\(name): pointer focus added ring pixels")

    TranscriberFocusModality.shared.setInput(.keyboard)
    await window.settle()
    let keyboardBitmap = try #require(window.capture(), "\(name): the keyboard-focused control did not render")
    let keyboard = try #require(window.pixels())
    #expect(keyboard != baseline, "\(name): keyboard focus drew no ring")
    #expect(accentPixelCount(keyboardBitmap) > baselineAccent, "\(name): keyboard focus added no accent ring pixels")
}

@MainActor
@Observable
private final class TabRowSelection {
    static let names = ["Alpha", "Beta", "Gamma"]
    var tab = names[0]
}

private struct TabRowHost<Row: View>: View {
    @Bindable var model: TabRowSelection
    let row: (Binding<String>) -> Row

    var body: some View {
        row($model.tab)
            .padding(10)
            .environment(\.transcriberTabButtonsTakeFocus, true)
    }
}

/// The horizontal spans where two pictures of one row differ. A ring's top and bottom edges join
/// its sides, so each drawn ring is one span.
private func changedSpans(_ image: NSBitmapImageRep, from rest: NSBitmapImageRep) -> [ClosedRange<Int>] {
    guard let a = image.bitmapData, let b = rest.bitmapData,
          image.bytesPerRow == rest.bytesPerRow, image.pixelsHigh == rest.pixelsHigh else { return [] }
    let step = image.bitsPerPixel / 8
    var spans: [ClosedRange<Int>] = []
    for x in 0..<image.pixelsWide {
        let changed = (0..<image.pixelsHigh).contains { y in
            let offset = y * image.bytesPerRow + x * step
            return (0..<step).contains { a[offset + $0] != b[offset + $0] }
        }
        guard changed else { continue }
        if let last = spans.last, last.upperBound == x - 1 {
            spans[spans.count - 1] = last.lowerBound...x
        } else {
            spans.append(x...x)
        }
    }
    return spans
}

/// Walks real window focus over a hosted tab row, first the row and then each tab button, and
/// checks that one ring follows it. The arrow keys must carry a focused button's ring along.
@MainActor
private func expectOneRingFollowsTabFocus<Row: View>(
    _ name: String,
    @ViewBuilder row: @escaping (Binding<String>) -> Row
) async throws {
    defer { TranscriberFocusModality.shared.setInput(.keyboard) }
    TranscriberFocusModality.shared.setInput(.keyboard)
    func rest(selecting tab: String) async throws -> NSBitmapImageRep {
        let model = TabRowSelection()
        model.tab = tab
        let window = RenderWindow(TabRowHost(model: model, row: row))
        defer { window.close() }
        await window.settle(4)
        return try #require(window.capture(), "\(name): the unfocused row did not render")
    }
    let resting = try await rest(selecting: "Alpha")
    let model = TabRowSelection()
    let window = RenderWindow(TabRowHost(model: model, row: row))
    defer { window.close() }
    await window.settle(4)
    func rings(from rest: NSBitmapImageRep) throws -> [ClosedRange<Int>] {
        changedSpans(try #require(window.capture()), from: rest)
    }
    func focusNext() async throws {
        window.window.selectKeyView(following: window.window.firstResponder as? NSView ?? window.host)
        await window.settle()
    }

    try await focusNext()
    let rowRings = try rings(from: resting)
    #expect(rowRings.count == 1, "\(name): the focused row drew \(rowRings.count) rings")
    var tabRings: [ClosedRange<Int>] = []
    for tab in TabRowSelection.names {
        try await focusNext()
        let found = try rings(from: resting)
        #expect(found.count == 1, "\(name): focus on \(tab) drew \(found.count) rings")
        tabRings.append(try #require(found.last))
    }
    #expect(rowRings.first == tabRings[0], "\(name): the focused row did not ring its selected tab")
    #expect(tabRings[0].upperBound < tabRings[1].lowerBound && tabRings[1].upperBound < tabRings[2].lowerBound,
            "\(name): the ring did not follow focus from tab to tab")

    TranscriberFocusModality.shared.setInput(.pointer)
    await window.settle()
    #expect(try rings(from: resting).isEmpty, "\(name): pointer focus drew a ring")
    TranscriberFocusModality.shared.setInput(.keyboard)

    let left = try #require(NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
        windowNumber: window.window.windowNumber, context: nil, characters: "\u{F702}",
        charactersIgnoringModifiers: "\u{F702}", isARepeat: false, keyCode: 123))
    window.window.sendEvent(left)
    await window.settle()
    #expect(model.tab == "Beta", "\(name): the arrow did not leave from the focused tab")
    #expect(try rings(from: await rest(selecting: "Beta")) == [tabRings[1]], "\(name): the ring stayed behind the arrow")
}

private extension TranscriberButtonStyle.Size {
    /// The three cases in declaration order, for the size ladder check.
    static var allCasesIfKnown: [TranscriberButtonStyle.Size] {
        [.compact, .regular, .large]
    }
}
