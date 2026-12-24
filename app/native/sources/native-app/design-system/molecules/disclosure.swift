// ───────────────────────────────────────────────────────────────
// MODULE: Disclosure
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// Progressive disclosure for tool activity, provider summaries, or sources.
/// This component does not invent reasoning or infer execution state.
public struct TranscriberDisclosure<Content: View>: View {
    private let title: String
    private let icon: TranscriberPhosphorName?
    private let content: Content
    /// A page passes its own scale, such as `{ rem($0) }`, and gets the 28 point page row. Nil
    /// keeps the chat theme's lengths and the row of a chat disclosure.
    private let metric: ((CGFloat) -> CGFloat)?
    @State private var isExpanded: Bool
    @Environment(\.chatTheme) private var theme

    public init(
        title: String,
        icon: TranscriberPhosphorName? = nil,
        initiallyExpanded: Bool = false,
        metric: ((CGFloat) -> CGFloat)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.content = content()
        self.metric = metric
        _isExpanded = State(initialValue: initiallyExpanded)
    }

    public var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            // The theme font reaches the content, so the expanded text scales with the zoom
            // instead of keeping the system's default size.
            content.padding(.top, theme.spacing8).font(theme.callout())
        } label: {
            HStack(spacing: theme.spacing6) {
                if let icon { TranscriberPhosphorIcon(icon, size: theme.glyphSmall).accessibilityHidden(true) }
                Text(title).font(theme.caption(.medium))
            }
            // The style's row inks the label, so the pointer can brighten it on hover.
        }
        .disclosureGroupStyle(TranscriberDisclosureStyle(metric: metric, labelInk: theme.muted))
    }
}

/// Shared disclosure trigger matching the upstream trailing-chevron disclosures.
struct TranscriberDisclosureStyle: DisclosureGroupStyle {
    /// A page passes its own scale, such as `{ rem($0) }`, and gets a 28 point row. Nil keeps the
    /// chat theme's lengths and the row of a chat disclosure.
    var metric: ((CGFloat) -> CGFloat)? = nil
    /// The resting ink of the label, for a component whose label draws no ink of its own. Nil
    /// leaves the label's own and inherited ink alone.
    var labelInk: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            TranscriberDisclosureRow(label: configuration.label, isExpanded: configuration.isExpanded,
                                     metric: metric, labelInk: labelInk,
                                     toggle: { configuration.isExpanded.toggle() })
            if configuration.isExpanded { configuration.content }
        }
    }
}

/// The trigger row of a disclosure. It owns its hover and focus state, because a style value
/// cannot hold state of its own. The row brightens label and caret under the pointer, so the
/// control changes on hover, and keeps the inside ring while the keyboard rests on it.
private struct TranscriberDisclosureRow<Label: View>: View {
    /// Between the label and its caret, and the caret, in unzoomed points. A generic type holds
    /// no stored statics, so these are computed.
    private static var gap: CGFloat { 8 }
    private static var caretGlyph: CGFloat { 14 }
    /// The least height of a chat disclosure's row, such as Reasoning or Tool use.
    private static var chatRowHeight: CGFloat { 24 }

    let label: Label
    let isExpanded: Bool
    let metric: ((CGFloat) -> CGFloat)?
    let labelInk: Color?
    let toggle: () -> Void
    @State private var isHovered = false
    @FocusState private var focused: Bool
    @Environment(\.chatTheme) private var theme

    private func length(_ points: CGFloat) -> CGFloat { (metric ?? theme.metric)(points) }

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: length(Self.gap)) {
                labelContent
                TranscriberPhosphorIcon(.caretDown, size: length(Self.caretGlyph))
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .foregroundStyle(isHovered ? TranscriberTheme.textPrimary : theme.muted)
            }
            .frame(minHeight: length(metric == nil ? Self.chatRowHeight : TranscriberControlSize.regular.height))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focused($focused)
        .focusEffectDisabled()
        .transcriberFocusRing(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall),
                              isFocused: focused, placement: .inside)
        .onHover { isHovered = $0 }
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
    }

    /// The label with the row's ink. Hover brightens it to the primary ink. At rest the row
    /// applies the ink it was given; a label that keeps its own ink keeps it either way, because
    /// the innermost ink wins.
    @ViewBuilder
    private var labelContent: some View {
        if isHovered {
            label.foregroundStyle(TranscriberTheme.textPrimary)
        } else if let labelInk {
            label.foregroundStyle(labelInk)
        } else {
            label
        }
    }
}
