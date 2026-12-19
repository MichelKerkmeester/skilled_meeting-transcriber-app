// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Decision Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A numbered decision in the notes reading surface: a tertiary index, the decision text and an
// optional source-time link that seeks the turn where it was made. A hairline closes the row.
import SwiftUI

// MARK: - 1. DECISION ROW

struct MuesliDecisionRow: View {
    let index: String
    let text: String
    var time: String? = nil
    var highlightTerms: [String] = []
    var onSeek: (() -> Void)? = nil

    init(index: String, text: String, time: String? = nil, highlightTerms: [String] = [],
         onSeek: (() -> Void)? = nil) {
        self.index = index
        self.text = text
        self.time = time
        self.highlightTerms = highlightTerms
        self.onSeek = onSeek
    }

    var body: some View {
        HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
            Text(index)
                .font(MuesliTheme.font(size: MeetingPageMetrics.decisionIndexSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(MeetingPageMetrics.decisionIndexWidth), alignment: .leading)
            Text(MuesliSearchHighlightLogic.highlighted(AttributedString(text), terms: highlightTerms))
                .font(MuesliTheme.font(size: MeetingPageMetrics.decisionTextSize))
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let time {
                if let onSeek {
                    MuesliTimeLink(time: time, verb: .seek, action: onSeek)
                } else {
                    MuesliTimeLink(time: time, verb: .seek)
                }
            }
        }
        .padding(.vertical, MuesliTheme.spacing6)
        .frame(minHeight: rem(MeetingPageMetrics.decisionRowMinHeight))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
    }
}
