// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Field Style
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. TRANSCRIBER FIELD
/// The two inks of a field. They are named so a test can hold them apart: a plain native field
/// draws its own title in the value's color and weight, so an empty field would read as filled.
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
        static let fieldHeight: CGFloat = 36
        static let leadingSymbolSize: CGFloat = 18
        static let horizontalPadding: CGFloat = 12
        static let contentSpacing: CGFloat = 8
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
            if isFocused { return (TranscriberTheme.accentText, rem(2)) }
            return (isInvalid ? TranscriberTheme.destructiveText : TranscriberTheme.borderStrong, 1)
        }
    }

    /// Typed text.
    static var valueColor: Color { TranscriberTheme.textPrimary }
    /// The prompt an empty field shows: dimmer than typed text, and still legible as a label.
    static var placeholderColor: Color { TranscriberTheme.textPlaceholder }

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
        font: Font = TranscriberTheme.body(),
        accessibilityLabel: String? = nil,
        chrome: TranscriberFieldStyle.Chrome = .boxed,
        restingText: AttributedString? = nil,
        leadingSymbolSize: CGFloat? = nil,
        leadingSymbolInk: Color? = nil,
        contentSpacing: CGFloat? = nil,
        minHeight: CGFloat? = nil,
        horizontalPadding: CGFloat? = nil
    ) -> some View {
        transcriberFieldChrome(self, placeholder: placeholder, value: value, isFocused: isFocused,
                          isInvalid: isInvalid, leadingSymbol: leadingSymbol, trailingAligned: trailingAligned,
                          font: font, accessibilityLabel: accessibilityLabel, chrome: chrome, restingText: restingText,
                          leadingSymbolSize: leadingSymbolSize, leadingSymbolInk: leadingSymbolInk,
                          contentSpacing: contentSpacing, minHeight: minHeight, horizontalPadding: horizontalPadding)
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
        font: Font = TranscriberTheme.body(),
        accessibilityLabel: String? = nil,
        chrome: TranscriberFieldStyle.Chrome = .boxed,
        restingText: AttributedString? = nil
    ) -> some View {
        transcriberFieldChrome(self, placeholder: placeholder, value: value, isFocused: isFocused,
                          isInvalid: isInvalid, leadingSymbol: leadingSymbol, trailingAligned: trailingAligned,
                          font: font, accessibilityLabel: accessibilityLabel, chrome: chrome, restingText: restingText)
    }

    private func transcriberFieldChrome<Field: View>(
        _ field: Field,
        placeholder: String?,
        value: String,
        isFocused: Bool,
        isInvalid: Bool,
        leadingSymbol: String?,
        trailingAligned: Bool,
        font: Font,
        accessibilityLabel: String?,
        chrome: TranscriberFieldStyle.Chrome,
        restingText: AttributedString?,
        leadingSymbolSize: CGFloat? = nil,
        leadingSymbolInk: Color? = nil,
        contentSpacing: CGFloat? = nil,
        minHeight: CGFloat? = nil,
        horizontalPadding: CGFloat? = nil
    ) -> some View {
        HStack(spacing: contentSpacing.map { rem($0) } ?? (chrome == .bare ? rem(10) : TranscriberTheme.spacing4)) {
            if let leadingSymbol {
                TranscriberStoredIcon(symbol: leadingSymbol,
                                 size: leadingSymbolSize.map { rem($0) } ?? (chrome == .bare ? TranscriberTheme.glyphMedium : TranscriberTheme.glyphSmall))
                    .foregroundStyle(leadingSymbolInk ?? TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            ZStack(alignment: trailingAligned ? .trailing : .leading) {
                // AppKit draws a resting field's text in its cell, which sets the bundled font
                // heavier than SwiftUI text does. The style draws the resting text and the
                // placeholder itself and shows the native text only while the field edits.
                // A table cell may pass its resting value styled, with its search match built by
                // TranscriberSearchHighlight or its own ink, which shows only while the field does not edit.
                if !isFocused, !value.isEmpty, let restingText {
                    Text(restingText)
                        .foregroundStyle(TranscriberFieldStyle.valueColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                } else if !isFocused || value.isEmpty {
                    Text(value.isEmpty ? (placeholder ?? "") : value)
                        .foregroundStyle(value.isEmpty ? TranscriberFieldStyle.placeholderColor : TranscriberFieldStyle.valueColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                // The system focus ring never draws: a boxed field strokes its own ring and a
                // search field shows focus with its caret alone.
                field
                    .focusEffectDisabled()
                    .foregroundStyle(isFocused ? TranscriberFieldStyle.valueColor : Color.clear)
                    .accessibilityLabel(accessibilityLabel ?? placeholder ?? "")
            }
        }
        .font(font)
        .padding(.horizontal, chrome == .bare ? 0 : (horizontalPadding.map { rem($0) } ?? TranscriberTheme.spacing8))
        .frame(minHeight: minHeight.map { rem($0) } ?? rem(28))
        .background(chrome == .bare ? Color.clear : TranscriberTheme.backgroundRaised,
                    in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay {
            ForEach(Array(TranscriberFieldStyle.edges(chrome: chrome, isFocused: isFocused, isInvalid: isInvalid).enumerated()), id: \.offset) { _, edge in
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .strokeBorder(edge.color, lineWidth: edge.width)
                    .allowsHitTesting(false)
            }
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
        self
            .scrollContentBackground(.hidden)
            .font(TranscriberTheme.body())
            .foregroundStyle(TranscriberFieldStyle.valueColor)
            .focusEffectDisabled()
            .padding(TranscriberTheme.spacing8)
            .frame(minHeight: rem(28))
            .background(chrome == .bare ? Color.clear : TranscriberTheme.backgroundRaised,
                        in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .overlay {
                ForEach(Array(TranscriberFieldStyle.edges(chrome: chrome, isFocused: isFocused, isInvalid: isInvalid).enumerated()), id: \.offset) { _, edge in
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .strokeBorder(edge.color, lineWidth: edge.width)
                        .allowsHitTesting(false)
                }
            }
    }
}
