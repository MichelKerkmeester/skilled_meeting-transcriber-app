// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Sample Notes Preview
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The reading-type sample notes card of the Templates preview: title, date, avatar stack and
// attendee names, then Summary, numbered Decisions and Action items with check boxes, owners
// and dates. It draws invented sample content only, so no real meeting is ever shown.
// MARK: - 1. IMPORTS
import Foundation
import SwiftUI

// MARK: - 2. CONTENT
/// One action item of a sample notes card.
struct SampleNotesActionItem: Equatable {
    let title: String
    let owner: String?
    let due: String?
    var isChecked = false
}

/// The invented content of one sample notes card.
struct SampleNotesContent: Equatable {
    let title: String
    let date: String?
    let attendees: [String]
    let summary: String
    let decisions: [String]
    let actionItems: [SampleNotesActionItem]

    /// "Dara Venn, Juno Merin and Ivo Fen": attendees in reading order with a final and.
    var attendeeLine: String {
        switch attendees.count {
        case 0: return "No attendees noted"
        case 1: return attendees[0]
        case 2: return "\(attendees[0]) and \(attendees[1])"
        default: return attendees.dropLast().joined(separator: ", ") + " and \(attendees[attendees.count - 1])"
        }
    }
}

// MARK: - 3. VIEW
/// The reading-type sample notes card. A raised card that names the sample meeting, shows its
/// date and people, then the Summary paragraph, numbered Decisions and checkbox Action items.
struct TranscriberSampleNotesPreview: View {
    let content: SampleNotesContent

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                Text(content.title)
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: TranscriberTheme.spacing8) {
                    if let date = content.date {
                        HStack(spacing: TranscriberTheme.spacing4) {
                            TranscriberStoredIcon(symbol: "calendar", size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .accessibilityHidden(true)
                            Text(date)
                                .font(TranscriberTheme.metadata())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                                .monospacedDigit()
                        }
                    }
                    TranscriberDecorativeAvatarStack(names: content.attendees)
                    Text(content.attendeeLine)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(2)
                }
            }
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .accessibilityHidden(true)
            section("Summary") {
                Text(content.summary)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !content.decisions.isEmpty {
                section("Decisions") {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                        ForEach(Array(content.decisions.enumerated()), id: \.offset) { index, decision in
                            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
                                Text(String(format: "%02d", index + 1))
                                    .font(TranscriberTheme.metadata())
                                    .monospacedDigit()
                                    .foregroundStyle(TranscriberTheme.textTertiary)
                                    .frame(width: rem(18), alignment: .leading)
                                Text(decision)
                                    .font(TranscriberTheme.callout())
                                    .foregroundStyle(TranscriberTheme.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
            if !content.actionItems.isEmpty {
                section("Action items") {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                        ForEach(Array(content.actionItems.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                                checkbox(isChecked: item.isChecked)
                                Text(item.title)
                                    .font(TranscriberTheme.callout())
                                    .foregroundStyle(TranscriberTheme.textPrimary)
                                    .lineLimit(1)
                                Spacer(minLength: TranscriberTheme.spacing8)
                                if let owner = item.owner, !owner.isEmpty {
                                    Text(owner)
                                        .font(TranscriberTheme.metadata())
                                        .foregroundStyle(TranscriberTheme.textSecondary)
                                        .lineLimit(1)
                                }
                                if let due = item.due, !due.isEmpty {
                                    Text(due)
                                        .font(TranscriberTheme.metadata())
                                        .monospacedDigit()
                                        .foregroundStyle(TranscriberTheme.textTertiary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(TranscriberTheme.spacing24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Sample notes: \(content.title)")
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            Text(title)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func checkbox(isChecked: Bool) -> some View {
        RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
            .fill(isChecked ? TranscriberTheme.accentSubtle : Color.clear)
            .frame(width: rem(14), height: rem(14))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.borderStrong, lineWidth: TranscriberTheme.hairline)
            }
            .overlay {
                if isChecked {
                    TranscriberStoredIcon(symbol: "check", size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.accentText)
                }
            }
            .accessibilityHidden(true)
    }
}
