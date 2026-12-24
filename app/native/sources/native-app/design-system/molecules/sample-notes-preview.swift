// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Sample Notes Preview
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The reading-type sample notes card of the Templates page: title, date, avatar stack and
// attendee names, then Summary, numbered Decisions and Action items with check boxes, owners
// and dates. It draws invented sample content only, so no real meeting is ever shown. A card
// with several samples offers the choice beside its caption.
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

/// What a section of the card draws under its heading. The three kinds the model fills keep their
/// own drawing, and any other line of a layout reads as text.
enum SampleNotesBlock: Equatable {
    case text(String)
    case decisions([String])
    case actionItems([SampleNotesActionItem])
}

/// One section of the card, in the order the template lists them. A section without a heading is
/// text that stands before the first one, and a heading without blocks names a section only.
struct SampleNotesSection: Equatable {
    let heading: String?
    var blocks: [SampleNotesBlock] = []
}

/// The invented content of one sample notes card.
struct SampleNotesContent: Equatable {
    let title: String
    let date: String?
    let attendees: [String]
    let sections: [SampleNotesSection]
    /// A line above the sections that says what the card cannot show, or nil.
    var note: String? = nil

    /// The first paragraph, which on the sample meeting's own card is its summary.
    var summary: String {
        for case .text(let text) in sections.flatMap(\.blocks) { return text }
        return ""
    }

    var decisions: [String] {
        for case .decisions(let decisions) in sections.flatMap(\.blocks) { return decisions }
        return []
    }

    var actionItems: [SampleNotesActionItem] {
        for case .actionItems(let items) in sections.flatMap(\.blocks) { return items }
        return []
    }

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

extension SampleNotesContent {
    /// The sample meeting in its three known sections and the order of the notes page, as a card
    /// with no template draws it.
    init(title: String, date: String?, attendees: [String], summary: String, decisions: [String],
         actionItems: [SampleNotesActionItem]) {
        var sections = [SampleNotesSection(heading: "Summary", blocks: [.text(summary)])]
        if !actionItems.isEmpty {
            sections.append(SampleNotesSection(heading: "Action items", blocks: [.actionItems(actionItems)]))
        }
        if !decisions.isEmpty {
            sections.append(SampleNotesSection(heading: "Decisions", blocks: [.decisions(decisions)]))
        }
        self.init(title: title, date: date, attendees: attendees, sections: sections)
    }
}

/// The sample meetings a card can be drawn from, and the one it draws.
struct SampleNotesChoice {
    let options: [String]
    let selection: Binding<String>
    let title: (String) -> String
}

// MARK: - 3. VIEW
/// The reading-type sample notes card. A raised card that names the sample meeting, shows its
/// date and people, then the sections in the order given: paragraphs, numbered Decisions and
/// checkbox Action items.
struct TranscriberSampleNotesPreview: View {
    let content: SampleNotesContent
    var choice: SampleNotesChoice? = nil
    /// What VoiceOver adds after the notes, such as where the sample comes from.
    var notesHint: String? = nil
    /// The small line above the title that says the meeting is invented.
    static let caption = "Sample meeting"
    /// The column the number of a decision stands in.
    private static let decisionNumberWidth: CGFloat = 18
    /// The least room the faces and names keep beside the date.
    private static let peopleMinimumWidth: CGFloat = 180

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
            captionRow
            // The notes read as one element. The sample choice stays outside it, or its
            // segments could not be reached.
            notes
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Sample notes: \(content.title)")
                .accessibilityHint(notesHint ?? "")
        }
        .padding(TranscriberTheme.spacing24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var captionRow: some View {
        if let choice {
            // Side by side while the card has the room, stacked when zoom or a narrow window takes it,
            // and the choices one under the other where even the switch is wider than the card.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing12) {
                    captionText
                    Spacer(minLength: 0)
                    sampleSwitch(choice)
                }
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    captionText
                    sampleSwitch(choice)
                }
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    captionText
                    sampleChoices(choice)
                }
            }
        } else {
            captionText
        }
    }

    private var captionText: some View {
        Text(Self.caption)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
    }

    private func sampleSwitch(_ choice: SampleNotesChoice) -> some View {
        TranscriberSegmentedControl(
            options: choice.options,
            selection: choice.selection,
            accessibilityLabel: Self.caption,
            selectedKind: .tinted,
            size: .control(.regular),
            title: choice.title
        )
    }

    private func sampleChoices(_ choice: SampleNotesChoice) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            ForEach(choice.options, id: \.self) { option in
                let isSelected = choice.selection.wrappedValue == option
                Button { choice.selection.wrappedValue = option } label: {
                    TranscriberButtonLabel(choice.title(option))
                }
                .buttonStyle(.transcriber(isSelected ? .tinted : .quiet, size: .regular))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing20) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                Text(content.title)
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                // The date takes a line of its own in a card too narrow to hold it beside the people.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        dateLabel
                        people
                            .frame(minWidth: rem(Self.peopleMinimumWidth), idealWidth: rem(Self.peopleMinimumWidth),
                                   maxWidth: .infinity, alignment: .leading)
                    }
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                        dateLabel
                        people
                    }
                }
            }
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .accessibilityHidden(true)
            if let note = content.note {
                Text(note)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(content.sections.enumerated()), id: \.offset) { _, part in
                if let heading = part.heading {
                    section(heading) {
                        // A heading alone takes no room for the blocks it has not.
                        if !part.blocks.isEmpty { blocks(part.blocks) }
                    }
                } else {
                    blocks(part.blocks)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var dateLabel: some View {
        if let date = content.date {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberStoredIcon(symbol: "calendar", size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
                Text(date)
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .fixedSize()
        }
    }

    private var people: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberDecorativeAvatarStack(names: content.attendees)
            Text(content.attendeeLine)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func blocks(_ blocks: [SampleNotesBlock]) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .text(let text): paragraph(text)
                case .decisions(let decisions): decisionList(decisions)
                case .actionItems(let items): actionList(items)
                }
            }
        }
    }

    private func paragraph(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func decisionList(_ decisions: [String]) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            ForEach(Array(decisions.enumerated()), id: \.offset) { index, decision in
                HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
                    Text(String(format: "%02d", index + 1))
                        .font(TranscriberTheme.metadata())
                        .monospacedDigit()
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .frame(width: rem(Self.decisionNumberWidth), alignment: .leading)
                    Text(decision)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// The tasks with owner and date in the chips the notes draw. The chips stand beside the words
    /// while those keep their least room, and under them in a narrow card. The room is the same for
    /// every row, so all rows of a list agree.
    private func actionList(_ items: [SampleNotesActionItem]) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                    NotesTickFace(isOn: item.isChecked)
                        .accessibilityHidden(true)
                        .alignmentGuide(.firstTextBaseline) {
                            $0[VerticalAlignment.center] + rem(TranscriberActionItemRowLogic.checkboxAboveBaseline)
                        }
                    if Self.hugsOwner(item), let owner = item.owner {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                                taskText(item)
                                    .frame(minWidth: rem(TranscriberActionItemRowLogic.wordsMinWidth),
                                           idealWidth: rem(TranscriberActionItemRowLogic.wordsMinWidth),
                                           maxWidth: .infinity, alignment: .leading)
                                ownerChip(owner, isDone: item.isChecked)
                            }
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                taskText(item)
                                    .frame(idealWidth: rem(TranscriberActionItemRowLogic.wordsMinWidth),
                                           maxWidth: .infinity, alignment: .leading)
                                ownerChip(owner, isDone: item.isChecked)
                            }
                        }
                    } else if Self.showsChips(item) {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                                taskText(item)
                                    .frame(minWidth: rem(TranscriberActionItemRowLogic.wordsMinWidth),
                                           idealWidth: rem(TranscriberActionItemRowLogic.wordsMinWidth),
                                           maxWidth: .infinity, alignment: .leading)
                                TranscriberTaskChips(owner: item.owner, due: item.due, isDone: item.isChecked, reservesTime: false,
                                                     ownerTakesFullName: true)
                            }
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                // A long task must not count as its one line, or this shape never fits.
                                taskText(item)
                                    .frame(idealWidth: rem(TranscriberActionItemRowLogic.wordsMinWidth),
                                           maxWidth: .infinity, alignment: .leading)
                                TranscriberTaskChips(owner: item.owner, due: item.due, isDone: item.isChecked, reservesTime: false,
                                                     ownerTakesFullName: true)
                            }
                            // Narrower still, the owner and the date stand one under the other.
                            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                                taskText(item)
                                TranscriberTaskChips(owner: item.owner, isDone: item.isChecked, reservesTime: false,
                                                     keepsEmptyColumns: false, ownerTakesFullName: true)
                                TranscriberTaskChips(due: item.due, isDone: item.isChecked, reservesTime: false,
                                                     keepsEmptyColumns: false)
                            }
                        }
                    } else {
                        taskText(item)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// A task with neither an owner nor a date draws its words alone.
    static func showsChips(_ item: SampleNotesActionItem) -> Bool {
        !(item.owner ?? "").isEmpty || !(item.due ?? "").isEmpty
    }

    /// A task with an owner and no date keeps no column for one, so its chip is as wide as the name.
    static func hugsOwner(_ item: SampleNotesActionItem) -> Bool {
        !(item.owner ?? "").isEmpty && (item.due ?? "").isEmpty
    }

    /// The owner chip of the notes, without the least width that keeps a column there.
    private func ownerChip(_ name: String, isDone: Bool) -> some View {
        TranscriberTaskChips(owner: name, isDone: isDone, reservesTime: false, keepsEmptyColumns: false,
                             ownerTakesFullName: true, ownerHugsName: true)
    }

    private func taskText(_ item: SampleNotesActionItem) -> some View {
        Text(item.title)
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .alignmentGuide(.firstTextBaseline) {
                Self.rowBaseline(first: $0[.firstTextBaseline], last: $0[.lastTextBaseline], height: $0.height)
            }
    }

    /// The baseline the box and the chips of a task stand on, as on the notes page: halfway
    /// between the two when the words take exactly two lines, else the first. With n lines the
    /// baselines lie (n - 1) of n parts of the height apart, so two lines read as about a half
    /// and three as about two thirds.
    static func rowBaseline(first: CGFloat, last: CGFloat, height: CGFloat) -> CGFloat {
        guard height > 0, last > first, (last - first) / height < 0.6 else { return first }
        return (first + last) / 2
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            Text(title)
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }
}
