// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Sample Notes Preview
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
struct MuesliSampleNotesPreview: View {
    let content: SampleNotesContent

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing16) {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
                Text(content.title)
                    .font(MuesliTheme.title2())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: MuesliTheme.spacing8) {
                    if let date = content.date {
                        HStack(spacing: MuesliTheme.spacing4) {
                            MuesliStoredIcon(symbol: "calendar", size: MuesliTheme.glyphSmall)
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .accessibilityHidden(true)
                            Text(date)
                                .font(MuesliTheme.metadata())
                                .foregroundStyle(MuesliTheme.textSecondary)
                                .monospacedDigit()
                        }
                    }
                    avatarStack
                    Text(content.attendeeLine)
                        .font(MuesliTheme.metadata())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .lineLimit(2)
                }
            }
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .accessibilityHidden(true)
            section("Summary") {
                Text(content.summary)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !content.decisions.isEmpty {
                section("Decisions") {
                    VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                        ForEach(Array(content.decisions.enumerated()), id: \.offset) { index, decision in
                            HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing12) {
                                Text(String(format: "%02d", index + 1))
                                    .font(MuesliTheme.metadata())
                                    .monospacedDigit()
                                    .foregroundStyle(MuesliTheme.textTertiary)
                                    .frame(width: rem(18), alignment: .leading)
                                Text(decision)
                                    .font(MuesliTheme.callout())
                                    .foregroundStyle(MuesliTheme.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
            if !content.actionItems.isEmpty {
                section("Action items") {
                    VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                        ForEach(Array(content.actionItems.enumerated()), id: \.offset) { _, item in
                            HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
                                checkbox(isChecked: item.isChecked)
                                Text(item.title)
                                    .font(MuesliTheme.callout())
                                    .foregroundStyle(MuesliTheme.textPrimary)
                                    .lineLimit(1)
                                Spacer(minLength: MuesliTheme.spacing8)
                                if let owner = item.owner, !owner.isEmpty {
                                    Text(owner)
                                        .font(MuesliTheme.metadata())
                                        .foregroundStyle(MuesliTheme.textSecondary)
                                        .lineLimit(1)
                                }
                                if let due = item.due, !due.isEmpty {
                                    Text(due)
                                        .font(MuesliTheme.metadata())
                                        .monospacedDigit()
                                        .foregroundStyle(MuesliTheme.textTertiary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(MuesliTheme.spacing24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Sample notes: \(content.title)")
    }

    private var avatarStack: some View {
        HStack(spacing: rem(-6)) {
            ForEach(Array(content.attendees.prefix(3).enumerated()), id: \.offset) { _, name in
                MuesliAvatar(name: name, size: 22, fontSize: 9)
                    .overlay {
                        Circle().strokeBorder(MuesliTheme.backgroundRaised, lineWidth: 1)
                    }
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
            Text(title)
                .font(MuesliTheme.captionMedium())
                .foregroundStyle(MuesliTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func checkbox(isChecked: Bool) -> some View {
        RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
            .fill(isChecked ? MuesliTheme.accentSubtle : Color.clear)
            .frame(width: rem(14), height: rem(14))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.borderStrong, lineWidth: MuesliTheme.hairline)
            }
            .overlay {
                if isChecked {
                    MuesliStoredIcon(symbol: "check", size: MuesliTheme.glyphSmall)
                        .foregroundStyle(MuesliTheme.accentText)
                }
            }
            .accessibilityHidden(true)
    }
}
