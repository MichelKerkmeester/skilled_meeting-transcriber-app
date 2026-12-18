// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Field Style
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. MUESLI FIELD
/// The two inks of a field. They are named so a test can hold them apart: a plain native field
/// draws its own title in the value's color and weight, so an empty field would read as filled.
enum MuesliFieldStyle {
    /// How much chrome a field draws. A list screen's search bar and the action panel's filter
    /// are bare, as Raycast draws them: no fill and no edge, the bar's hairline is the boundary.
    /// A search field that sits in a page rather than a bar, such as the transcript's find field,
    /// is `search`: the boxed well and resting edge, with no focus ring, because a search field
    /// shows focus with its caret alone.
    enum Chrome { case boxed, bare, search }

    /// The edge a field draws, or nil when it draws none. Only a boxed form field strokes the
    /// 2 point focus ring.
    static func edge(chrome: Chrome, isFocused: Bool, isInvalid: Bool) -> (color: Color, width: CGFloat)? {
        switch chrome {
        case .bare:
            return nil
        case .search:
            return (isInvalid ? MuesliTheme.destructiveText : MuesliTheme.borderStrong, 1)
        case .boxed:
            if isFocused { return (MuesliTheme.accentText, rem(2)) }
            return (isInvalid ? MuesliTheme.destructiveText : MuesliTheme.borderStrong, 1)
        }
    }

    /// Typed text.
    static var valueColor: Color { MuesliTheme.textPrimary }
    /// The prompt an empty field shows: dimmer than typed text, and still legible as a label.
    static var placeholderColor: Color { MuesliTheme.textPlaceholder }
}

extension View {
    /// A native text field in Muesli chrome: a raised fill, a 3:1 edge, the medium radius, a 28 pt
    /// height and an accent focus ring, or no ring for a `search` or `bare` field. The system focus
    /// ring is always off. The native field stays inside, so input methods, undo and
    /// dictation keep working. Pass the field untitled, `TextField("", ...)`, with its text as
    /// `value`: the style draws the placeholder in the placeholder role while `value` is empty,
    /// and names the field for VoiceOver. A field with no placeholder, such as a number, passes
    /// nil and an `accessibilityLabel`. An invalid field draws its edge in the destructive role.
    /// `restingText` replaces the resting value's look, for a table cell that tints a search match.
    func muesliField(
        _ placeholder: String?,
        value: String,
        isFocused: Bool,
        isInvalid: Bool = false,
        leadingSymbol: String? = nil,
        trailingAligned: Bool = false,
        font: Font = MuesliTheme.body(),
        accessibilityLabel: String? = nil,
        chrome: MuesliFieldStyle.Chrome = .boxed,
        restingText: AttributedString? = nil
    ) -> some View {
        HStack(spacing: chrome == .bare ? rem(10) : MuesliTheme.spacing4) {
            if let leadingSymbol {
                MuesliStoredIcon(symbol: leadingSymbol, size: chrome == .bare ? MuesliTheme.glyphMedium : MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            ZStack(alignment: trailingAligned ? .trailing : .leading) {
                // AppKit draws a resting field's text in its cell, which sets the bundled font
                // heavier than SwiftUI text does. The style draws the resting text and the
                // placeholder itself and shows the native text only while the field edits.
                // A table cell may pass its resting value styled, with a search match tinted
                // or its own ink, which shows only while the field does not edit.
                if !isFocused, !value.isEmpty, let restingText {
                    Text(restingText)
                        .foregroundStyle(MuesliFieldStyle.valueColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                } else if !isFocused || value.isEmpty {
                    Text(value.isEmpty ? (placeholder ?? "") : value)
                        .foregroundStyle(value.isEmpty ? MuesliFieldStyle.placeholderColor : MuesliFieldStyle.valueColor)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                // The system focus ring never draws: a boxed field strokes its own ring and a
                // search field shows focus with its caret alone.
                self
                    .focusEffectDisabled()
                    .foregroundStyle(isFocused ? MuesliFieldStyle.valueColor : Color.clear)
                    .accessibilityLabel(accessibilityLabel ?? placeholder ?? "")
            }
        }
        .font(font)
        .padding(.horizontal, chrome == .bare ? 0 : MuesliTheme.spacing8)
        .frame(minHeight: rem(28))
        .background(chrome == .bare ? Color.clear : MuesliTheme.backgroundRaised,
                    in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay {
            if let edge = MuesliFieldStyle.edge(chrome: chrome, isFocused: isFocused, isInvalid: isInvalid) {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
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
    func muesliEditor(
        isFocused: Bool,
        isInvalid: Bool = false,
        chrome: MuesliFieldStyle.Chrome = .boxed
    ) -> some View {
        self
            .scrollContentBackground(.hidden)
            .font(MuesliTheme.body())
            .foregroundStyle(MuesliFieldStyle.valueColor)
            .focusEffectDisabled()
            .padding(MuesliTheme.spacing8)
            .frame(minHeight: rem(28))
            .background(chrome == .bare ? Color.clear : MuesliTheme.backgroundRaised,
                        in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .overlay {
                if let edge = MuesliFieldStyle.edge(chrome: chrome, isFocused: isFocused, isInvalid: isInvalid) {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                        .strokeBorder(edge.color, lineWidth: edge.width)
                        .allowsHitTesting(false)
                }
            }
    }
}
