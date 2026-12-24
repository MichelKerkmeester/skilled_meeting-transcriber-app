// ───────────────────────────────────────────────────────────────
// MODULE: Transcript Bubble
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Purpose: The one message bubble look shared by the live transcript and the
// finished meeting's Transcript tab: its fill, its hairline, its corner and its
// hover copy button.

// MARK: - 1. IMPORTS
import AppKit
import SwiftUI

// MARK: - 2. BUBBLE STYLE
/// The colors of a transcript bubble. Your own lines take the faint accent tint and sit on the
/// right; everyone else's take the chip fill and sit on the left, as in a message thread.
enum TranscriptBubbleStyle {
    static func fill(isUser: Bool, isPartial: Bool) -> Color {
        if isPartial {
            return isUser ? TranscriberTheme.accent.opacity(TranscriberTheme.opacityFaint) : TranscriberTheme.surfacePrimary.opacity(TranscriberTheme.opacityMedium)
        }
        return isUser ? TranscriberTheme.accent.opacity(TranscriberTheme.accentTintRest) : TranscriberTheme.surfacePrimary
    }

    static func border(isUser: Bool, isPartial: Bool) -> Color {
        if isPartial { return TranscriberTheme.surfaceBorder }
        return isUser ? TranscriberTheme.accent.opacity(TranscriberTheme.opacityLight) : TranscriberTheme.surfaceBorder
    }

    /// The room left on the far side of a bubble, so a long line never runs the full width and
    /// your lines and theirs stay on their own sides.
    static func gutter(_ m: TranscriberMetrics) -> CGFloat { m.rem(gutterWidth) }
    private static let gutterWidth: CGFloat = 40
}

// MARK: - 3. BUBBLE SURFACE
extension View {
    /// Draws the content as a transcript bubble: padding, a fill, a hairline and the small corner.
    /// A line still being heard takes a dashed hairline.
    func transcriptBubbleSurface<Fill: View>(
        isUser: Bool,
        isPartial: Bool,
        metrics m: TranscriberMetrics,
        @ViewBuilder fill: () -> Fill
    ) -> some View {
        self
            .padding(.horizontal, m.spacing8)
            .padding(.vertical, m.spacing6)
            .background(fill())
            .clipShape(RoundedRectangle(cornerRadius: m.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: m.cornerSmall)
                    .strokeBorder(
                        TranscriptBubbleStyle.border(isUser: isUser, isPartial: isPartial),
                        // The dash pattern belongs to the hairline stroke, so it stays unscaled with it.
                        style: StrokeStyle(lineWidth: 1, dash: isPartial ? [4, 3] : [])
                    )
            }
    }

    /// The bubble surface on its plain fill.
    func transcriptBubbleSurface(isUser: Bool, isPartial: Bool, metrics m: TranscriberMetrics) -> some View {
        transcriptBubbleSurface(isUser: isUser, isPartial: isPartial, metrics: m) {
            TranscriptBubbleStyle.fill(isUser: isUser, isPartial: isPartial)
        }
    }
}

// MARK: - 4. COPY BUTTON
/// Copies one bubble's words. It shows while the pointer is over the bubble and keeps its place
/// when hidden, so hovering never moves the text beside it.
struct TranscriptBubbleCopyButton: View {
    let text: String
    let isVisible: Bool
    let metrics: TranscriberMetrics
    @State private var didCopy = false

    var body: some View {
        Button(action: copy) {
            TranscriberIcon((didCopy) ? .check : .copy, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(didCopy ? TranscriberTheme.successText : TranscriberTheme.textSecondary)
                .frame(width: metrics.controlHeight, height: metrics.controlHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Copy message")
        .opacity(isVisible ? 1 : 0)
        .allowsHitTesting(isVisible)
        .accessibilityHidden(!isVisible)
    }

    private func copy() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(trimmed, forType: .string)
        didCopy = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            didCopy = false
        }
    }
}

/// Caps a bubble at the reading measure while letting a short line keep its own width. A
/// plain maxWidth frame would stretch every bubble to the cap, so this layout only narrows
/// the width it offers the text and reports back the size the text actually needs.
private struct TranscriptBubbleMeasureLayout: Layout {
    let maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let width = proposal.width.map { min($0, maxWidth) } ?? maxWidth
        return child.sizeThatFits(ProposedViewSize(width: width, height: proposal.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}

struct TranscriptBubbleMeasure: ViewModifier {
    let maxWidth: CGFloat

    func body(content: Content) -> some View {
        TranscriptBubbleMeasureLayout(maxWidth: maxWidth) { content }
    }
}
