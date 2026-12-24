// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Decision Row
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// A numbered decision in the notes reading surface: a tertiary index, the decision text and an
// optional source-time link that seeks the turn where it was made. A hairline closes the row.
import SwiftUI

// MARK: - 1. DECISION ROW

struct TranscriberDecisionRow: View {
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
        HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
            // The number and its gap fill one task column, so these words start where task words do.
            // The mark stands on the first line of the words, as a task's box does.
            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing6) {
                Text(index)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.decisionIndexSize, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: rem(MeetingPageMetrics.decisionIndexWidth), alignment: .leading)
                Text(TranscriberSearchHighlightLogic.highlighted(AttributedString(text), terms: highlightTerms))
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.decisionTextSize))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let time {
                if let onSeek {
                    TranscriberTimeLink(time: time, verb: .seek, action: onSeek)
                } else {
                    TranscriberTimeLink(time: time, verb: .seek)
                }
            }
        }
        .padding(.vertical, TranscriberTheme.spacing6)
        .frame(minHeight: rem(MeetingPageMetrics.decisionRowMinHeight))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }
}
