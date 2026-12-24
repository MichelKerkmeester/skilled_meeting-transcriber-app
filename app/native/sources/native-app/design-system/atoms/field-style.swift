// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Field Style
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Hands a field the lengths of its surface, zoomed in the window and actual size on a floating
/// one, and whether it looks enabled, which a View extension cannot read for itself.
private struct TranscriberFieldContextReader<Content: View>: View {
    @ViewBuilder let content: (TranscriberMetrics, Bool) -> Content
    @Environment(\.transcriberZoomExempt) private var exempt
    @Environment(\.transcriberLooksEnabled) private var looksEnabled

    var body: some View { content(exempt ? .fixed : .live, looksEnabled) }
}

// MARK: - 1. TRANSCRIBER FIELD
/// The inks and the face of a field. The two inks are named so a test can hold them apart: a plain
/// native field draws its own title in the value's color and weight, so an empty field would read
/// as filled.
enum TranscriberFieldStyle {
    /// How much chrome a field draws. A list screen's search bar and the action panel's filter
    /// are bare, as Raycast draws them: no fill and no edge, the bar's hairline is the boundary.
    /// A search field that sits in a page rather than a bar, such as the transcript's find field,
    /// is `search`: the boxed well and resting edge, with no focus ring, because a search field
    /// shows focus with its caret alone.
    enum Chrome { case boxed, bare, search }

    /// The approved onboarding name field: taller than the default so the 18 point leading glyph
    /// and 14 point value sit centred, with the shared focus ring drawn by the boxed chrome.
    enum SetupMetrics {
        static let fieldHeight: CGFloat = TranscriberControlSize.large.height
        static let leadingSymbolSize: CGFloat = 18
        static let horizontalPadding: CGFloat = TranscriberControlSize.large.sidePadding
        static let contentSpacing: CGFloat = 8
    }

    /// The room beside the text. A regular field keeps the 8 points of a compact control, so its
    /// value has the most room in a narrow form.
    static func sidePadding(_ size: TranscriberControlSize) -> CGFloat {
        size == .large ? size.sidePadding : TranscriberControlSize.compact.sidePadding
    }

    /// The edge a field draws, or nil when it draws none. Only a boxed form field strokes the
    /// 2 point focus ring.
    static func edge(chrome: Chrome, isFocused: Bool, isInvalid: Bool) -> (color: Color, width: CGFloat)? {
        switch chrome {
        case .bare:
            return nil
        case .search:
            return (isInvalid ? TranscriberTheme.destructiveText : TranscriberTheme.borderStrong, 1)
        case .boxed:
            if isFocused { return (TranscriberTheme.accentText, TranscriberTheme.focusRingWidth) }
            return (isInvalid ? TranscriberTheme.destructiveText : TranscriberTheme.borderStrong, 1)
        }
    }

    /// Typed text.
    static var valueColor: Color { TranscriberTheme.textPrimary }
    /// The prompt an empty field shows: dimmer than typed text, and still legible as a label.
    static var placeholderColor: Color { TranscriberTheme.textPlaceholder }

    /// The ink of the resting words. A disabled field takes the one disabled ink for its value and
    /// its prompt alike, so it never reads as a filled field that takes typing.
    static func ink(isPlaceholder: Bool, looksEnabled: Bool) -> Color {
        guard looksEnabled else { return TranscriberTheme.textTertiary }
        return isPlaceholder ? placeholderColor : valueColor
    }

    /// The fill of a field's face. Disabled takes the plate a disabled button takes.
    static func fill(looksEnabled: Bool) -> Color {
        looksEnabled ? TranscriberTheme.backgroundRaised : TranscriberTheme.surfacePrimary
    }

    /// The edge under the focus ring: the resting or invalid edge of the chrome, and for a disabled
    /// field the hairline a disabled button draws. A bare field draws none either way.
    static func faceEdge(chrome: Chrome, isInvalid: Bool, looksEnabled: Bool) -> (color: Color, width: CGFloat)? {
        guard let resting = edge(chrome: chrome, isFocused: false, isInvalid: isInvalid) else { return nil }
        guard looksEnabled else { return (color: TranscriberTheme.listBorder, width: TranscriberTheme.hairline) }
        return resting
    }

    /// The edges a field draws at once: a focused invalid boxed field keeps its two point
    /// accentText focus ring and its one point destructiveText invalid edge together.
    static func edges(chrome: Chrome, isFocused: Bool, isInvalid: Bool) -> [(color: Color, width: CGFloat)] {
        guard let base = edge(chrome: chrome, isFocused: isFocused, isInvalid: isInvalid) else { return [] }
        if chrome == .boxed, isFocused, isInvalid {
            return [(TranscriberTheme.destructiveText, TranscriberTheme.hairline), base]
        }
        return [base]
    }
}

/// The validation copy and rules of the shared field and editor states: one correction message
/// per invalid state, linked to the input, and the corrected confirmation that replaces it.
enum TranscriberFieldValidation {
    struct State: Equatable {
        let isInvalid: Bool
        let message: String?
        let confirmation: String?
    }

    static let playbackSpeedInvalid = "Enter a number without the x, such as 1.25."
    static let draftNotesInvalid = "Write at least one line before saving."
    static let draftNotesCorrected = "Ready to save."

    /// Validates a numeric playback speed written without the x suffix, keeping trailing
    /// alignment and naming the correction until a valid value is entered.
    static func playbackSpeed(_ raw: String) -> State {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        if trimmed.hasSuffix("x") || trimmed.hasSuffix("X") {
            return State(isInvalid: true, message: playbackSpeedInvalid, confirmation: nil)
        }
        if let value = Double(trimmed), value > 0 {
            return State(isInvalid: false, message: nil, confirmation: "Playback speed is \(trimmed)×.")
        }
        return State(isInvalid: true, message: playbackSpeedInvalid, confirmation: nil)
    }

    /// Validates required draft notes: an empty or whitespace-only draft names the correction
    /// while a written line confirms the draft is ready to save.
    static func draftNotes(_ text: String) -> State {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return State(isInvalid: true, message: draftNotesInvalid, confirmation: nil)
        }
        return State(isInvalid: false, message: nil, confirmation: draftNotesCorrected)
    }
}

extension View {
    /// A native text field in Transcriber chrome: a raised fill, a 3:1 edge, the medium radius, a 28 pt
    /// height and an accent focus ring, or no ring for a `search` or `bare` field. The system focus
    /// ring is always off. The native field stays inside, so input methods, undo and
    /// dictation keep working. Pass the field untitled, `TextField("", ...)`, with its text as
    /// `value`: the style draws the placeholder in the placeholder role while `value` is empty,
    /// and names the field for VoiceOver. A field with no placeholder, such as a number, passes
    /// nil and an `accessibilityLabel`. An invalid field draws its edge in the destructive role.
    /// `restingText` replaces the resting value's look, for a table cell whose search match was
    /// built with `TranscriberSearchHighlightLogic.attributed`, the shared search highlight.
    func transcriberField(
        _ placeholder: String?,
        value: String,
        isFocused: Bool,
        isInvalid: Bool = false,
        leadingSymbol: String? = nil,
        trailingAligned: Bool = false,
        font: Font? = nil,
        accessibilityLabel: String? = nil,
        chrome: TranscriberFieldStyle.Chrome = .boxed,
        restingText: AttributedString? = nil,
        leadingSymbolSize: CGFloat? = nil,
        leadingSymbolInk: Color? = nil,
        contentSpacing: CGFloat? = nil,
        minHeight: CGFloat? = nil,
        horizontalPadding: CGFloat? = nil,
        shortPlaceholder: String? = nil,
        size: TranscriberControlSize = .regular
    ) -> some View {
        transcriberFieldChrome(self, placeholder: placeholder, value: value, isFocused: isFocused,
                          isInvalid: isInvalid, leadingSymbol: leadingSymbol, trailingAligned: trailingAligned,
                          font: font, accessibilityLabel: accessibilityLabel, chrome: chrome, restingText: restingText,
                          leadingSymbolSize: leadingSymbolSize, leadingSymbolInk: leadingSymbolInk,
                          contentSpacing: contentSpacing, minHeight: minHeight, horizontalPadding: horizontalPadding,
                          shortPlaceholder: shortPlaceholder, size: size)
    }

    /// The same field chrome around an AppKit-backed picker field, which draws its own native
    /// text and keeps the shared focus ring and clear button.
    func transcriberPickerField(
        _ placeholder: String?,
        value: String,
        isFocused: Bool,
        isInvalid: Bool = false,
        leadingSymbol: String? = nil,
        trailingAligned: Bool = false,
        font: Font? = nil,
        accessibilityLabel: String? = nil,
        chrome: TranscriberFieldStyle.Chrome = .boxed,
        restingText: AttributedString? = nil,
        shortPlaceholder: String? = nil,
        size: TranscriberControlSize = .regular
    ) -> some View {
        transcriberFieldChrome(self, placeholder: placeholder, value: value, isFocused: isFocused,
                          isInvalid: isInvalid, leadingSymbol: leadingSymbol, trailingAligned: trailingAligned,
                          font: font, accessibilityLabel: accessibilityLabel, chrome: chrome, restingText: restingText,
                          shortPlaceholder: shortPlaceholder, size: size)
    }

    private func transcriberFieldChrome<Field: View>(
        _ field: Field,
        placeholder: String?,
        value: String,
        isFocused: Bool,
        isInvalid: Bool,
        leadingSymbol: String?,
        trailingAligned: Bool,
        font: Font?,
        accessibilityLabel: String?,
        chrome: TranscriberFieldStyle.Chrome,
        restingText: AttributedString?,
        leadingSymbolSize: CGFloat? = nil,
        leadingSymbolInk: Color? = nil,
        contentSpacing: CGFloat? = nil,
        minHeight: CGFloat? = nil,
        horizontalPadding: CGFloat? = nil,
        shortPlaceholder: String? = nil,
        size: TranscriberControlSize
    ) -> some View {
        TranscriberFieldContextReader { m, looksEnabled in
            // A field that looks disabled draws its resting words even if it still holds the focus.
            let edits = isFocused && looksEnabled
            let content = HStack(spacing: contentSpacing.map { m.rem($0) } ?? (chrome == .bare ? m.spacing10 : m.spacing4)) {
                if let leadingSymbol {
                    TranscriberStoredIcon(symbol: leadingSymbol,
                                     size: leadingSymbolSize.map { m.rem($0) } ?? (chrome == .bare ? m.glyphMedium : m.glyphSmall))
                        .foregroundStyle(looksEnabled ? leadingSymbolInk ?? TranscriberTheme.textTertiary
                                                      : TranscriberTheme.textTertiary)
                        .accessibilityHidden(true)
                }
                ZStack(alignment: trailingAligned ? .trailing : .leading) {
                    // AppKit draws a resting field's text in its cell, which sets the bundled font
                    // heavier than SwiftUI text does. The style draws the resting text and the
                    // placeholder itself and shows the native text only while the field edits.
                    // A table cell may pass its resting value styled, with its search match built by
                    // TranscriberSearchHighlight or its own ink, which shows only while the field does not edit.
                    if !edits, !value.isEmpty, let restingText {
                        // The runs of a styled value carry their own colors, which would stay bright
                        // over the disabled ink, so a disabled field keeps the words alone.
                        Text(looksEnabled ? restingText : AttributedString(String(restingText.characters)))
                            .foregroundStyle(TranscriberFieldStyle.ink(isPlaceholder: false, looksEnabled: looksEnabled))
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    } else if !edits || value.isEmpty {
                        // A placeholder too long for the field draws its short form instead, so a
                        // narrow layout shortens at a word boundary and never cuts a word mid-letter.
                        if value.isEmpty, let shortPlaceholder, shortPlaceholder != placeholder {
                            ViewThatFits(in: .horizontal) {
                                fieldRestingText(placeholder ?? "",
                                                 ink: TranscriberFieldStyle.ink(isPlaceholder: true, looksEnabled: looksEnabled))
                                fieldRestingText(shortPlaceholder,
                                                 ink: TranscriberFieldStyle.ink(isPlaceholder: true, looksEnabled: looksEnabled))
                            }
                        } else {
                            fieldRestingText(value.isEmpty ? (placeholder ?? "") : value,
                                             ink: TranscriberFieldStyle.ink(isPlaceholder: value.isEmpty,
                                                                            looksEnabled: looksEnabled))
                        }
                    }
                    // The system focus ring never draws: a boxed field strokes its own ring and a
                    // search field shows focus with its caret alone.
                    field
                        .focusEffectDisabled()
                        .foregroundStyle(edits ? TranscriberFieldStyle.valueColor : Color.clear)
                        .accessibilityLabel(accessibilityLabel ?? placeholder ?? "")
                }
            }
            .font(font ?? m.body())
            if chrome == .bare {
                // A bare field draws no face of its own; the bar's hairline is its boundary.
                content
                    .frame(minHeight: m.rem(minHeight ?? size.height))
            } else {
                // The one field face, so a native field and a field that draws its own text read as
                // one kind of control. A search field shows focus with its caret alone.
                content.transcriberFieldFace(isFocused: isFocused, isInvalid: isInvalid,
                                             showsRing: chrome == .boxed,
                                             horizontalPadding: horizontalPadding, minHeight: minHeight, size: size)
            }
        }
    }

    /// The resting text of a field: one line that truncates at the tail and stays hidden from
    /// VoiceOver, which names the field through its accessibility label.
    private func fieldRestingText(_ text: String, ink: Color) -> some View {
        Text(text)
            .foregroundStyle(ink)
            .lineLimit(1)
            .truncationMode(.tail)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

extension View {
    /// The one face of a form field: the raised fill, the 3:1 edge, the medium radius, the regular
    /// height and the shared ring outside a gap, with the destructive edge on an invalid value.
    /// A native field wears it through `transcriberField`; content that draws its own text, such as
    /// an AppKit-backed key field or a menu trigger's label, wears it directly, so every field in a
    /// form reads as one kind of control. The ring follows the focus of the view it wraps unless
    /// `isFocused` names it, and shows for the pointer too, because a click places the caret in a
    /// field; a control that opens a panel instead passes `showsForPointer: false` and rings for
    /// the keyboard alone.
    func transcriberFieldFace(isFocused: Bool? = nil, isInvalid: Bool = false,
                              showsRing: Bool = true, showsForPointer: Bool = true,
                              horizontalPadding: CGFloat? = nil, minHeight: CGFloat? = nil,
                              size: TranscriberControlSize = .regular) -> some View {
        modifier(TranscriberFieldFaceModifier(isFocused: isFocused, isInvalid: isInvalid, showsRing: showsRing,
                                              showsForPointer: showsForPointer, horizontalPadding: horizontalPadding,
                                              minHeight: minHeight, size: size))
    }
}

/// The one field face as a modifier, so it can read the focus of the view it wraps and the zoom
/// exemption of a floating surface.
private struct TranscriberFieldFaceModifier: ViewModifier {
    var isFocused: Bool?
    var isInvalid: Bool
    var showsRing: Bool
    var showsForPointer: Bool
    var horizontalPadding: CGFloat?
    var minHeight: CGFloat?
    var size: TranscriberControlSize
    @Environment(\.isFocused) private var environmentFocused
    @Environment(\.transcriberZoomExempt) private var exempt
    @Environment(\.transcriberLooksEnabled) private var looksEnabled

    func body(content: Content) -> some View {
        let m = exempt ? TranscriberMetrics.fixed : .live
        let faced = content
            .padding(.horizontal, m.rem(horizontalPadding ?? TranscriberFieldStyle.sidePadding(size)))
            .frame(minHeight: m.rem(minHeight ?? size.height))
            .background(TranscriberFieldStyle.fill(looksEnabled: looksEnabled),
                        in: RoundedRectangle(cornerRadius: m.cornerMedium))
            .overlay {
                // The resting or invalid edge stays under the shared ring, as on a native field.
                if let edge = TranscriberFieldStyle.faceEdge(chrome: .boxed, isInvalid: isInvalid,
                                                             looksEnabled: looksEnabled) {
                    RoundedRectangle(cornerRadius: m.cornerMedium)
                        .strokeBorder(edge.color, lineWidth: edge.width)
                        .allowsHitTesting(false)
                }
            }
        if showsRing {
            faced.transcriberFocusRing(RoundedRectangle(cornerRadius: m.cornerMedium),
                                       isFocused: looksEnabled && (isFocused ?? environmentFocused),
                                       placement: .outside, showsForPointer: showsForPointer)
        } else {
            faced
        }
    }
}

private extension View {
    /// The ring of a boxed field. A click places the caret there, so it shows for the pointer too.
    /// It stands outside, past a gap, so the coral edge of a wrong value stays visible under it.
    /// A search or bare field shows focus with its caret alone and never takes this branch.
    @ViewBuilder
    func transcriberFieldRing(chrome: TranscriberFieldStyle.Chrome, isFocused: Bool,
                              radius: CGFloat = TranscriberTheme.cornerMedium) -> some View {
        if chrome == .boxed {
            transcriberFocusRing(RoundedRectangle(cornerRadius: radius),
                                 isFocused: isFocused, placement: .outside, showsForPointer: true)
        } else {
            self
        }
    }
}


extension View {
    /// The same field chrome around a `TextEditor`, so a multiline editor draws the raised fill,
    /// the 3:1 edge, the medium radius and the accent focus ring every single-line field uses.
    /// The native editor stays inside, so input methods, undo and dictation keep working.
    func transcriberEditor(
        isFocused: Bool,
        isInvalid: Bool = false,
        chrome: TranscriberFieldStyle.Chrome = .boxed
    ) -> some View {
        modifier(TranscriberEditorChromeModifier(isFocused: isFocused, isInvalid: isInvalid, chrome: chrome))
    }
}

/// The editor chrome as a modifier, so it can read whether the editor looks enabled.
private struct TranscriberEditorChromeModifier: ViewModifier {
    var isFocused: Bool
    var isInvalid: Bool
    var chrome: TranscriberFieldStyle.Chrome
    @Environment(\.transcriberLooksEnabled) private var looksEnabled

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .font(TranscriberTheme.body())
            .foregroundStyle(TranscriberFieldStyle.ink(isPlaceholder: false, looksEnabled: looksEnabled))
            .focusEffectDisabled()
            .padding(TranscriberTheme.spacing8)
            .frame(minHeight: TranscriberTheme.controlHeight)
            .background(chrome == .bare ? Color.clear : TranscriberFieldStyle.fill(looksEnabled: looksEnabled),
                        in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .overlay {
                if let edge = TranscriberFieldStyle.faceEdge(chrome: chrome, isInvalid: isInvalid,
                                                             looksEnabled: looksEnabled) {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .strokeBorder(edge.color, lineWidth: edge.width)
                        .allowsHitTesting(false)
                }
            }
            .transcriberFieldRing(chrome: chrome, isFocused: isFocused && looksEnabled)
    }
}
