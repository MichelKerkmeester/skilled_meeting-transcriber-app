// ───────────────────────────────────────────────────────────────
// MODULE: People Table
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The rows of the People table, built from the shared editable table parts: a person with the
// fold triangle, initials and a name that edits in place, an email that edits in place, then
// source, meetings, last met and a voice cell that plays, and the row of a voice nobody named yet.
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 2. ROW CHROME
private extension View {
    /// The 36 point row every People line shares: the table inset, the selection and hover plate
    /// and one click target, as the Dictionary's rows draw it.
    func peopleRowChrome(isSelected: Bool, isHovered: Bool, onHover: @escaping (Bool) -> Void,
                         onClick: @escaping () -> Void) -> some View {
        padding(.horizontal, rem(TranscriberInlineTableMetrics.horizontalInset))
            .frame(maxWidth: .infinity, minHeight: rem(TranscriberInlineTableMetrics.rowHeight), alignment: .leading)
            .background(TranscriberSelectionPlate(isSelected: isSelected, isHovering: isHovered,
                                             radius: rem(TranscriberInlineTableMetrics.rowRadius)))
            .contentShape(Rectangle())
            .simultaneousGesture(TapGesture().onEnded(onClick))
            .onHover(perform: onHover)
    }
}

/// A plain value in a cell: the metadata size, tabular figures and the cell inset, so it lines up
/// under its header.
private struct PeopleValueCell: View {
    let text: String
    var ink: Color = TranscriberTheme.textSecondary
    var font: Font = TranscriberTheme.font(size: TranscriberListMetrics.titleSize)
    /// Trailing for a count, so its digits right-align under the column's right-aligned header.
    var alignment: Alignment = .leading

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(ink)
            .monospacedDigit()
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
            .frame(maxWidth: .infinity, alignment: alignment)
    }
}

// MARK: - 3. PERSON ROW
/// One person as one table row. The name is a field at every moment, so a click puts the caret
/// in it, unless Contacts owns it: then it is plain text with a lock, and a click says where to
/// change it. The email is a field the same way: a typed address is kept as the person's own and
/// wins over the calendar's, while the calendar and contact addresses stay stored beneath it.
struct PeopleTableRow: View {
    let person: PersonWithVoice
    let layout: TranscriberTableColumnLayout<PeopleSortKey>
    let isSelected: Bool
    let isHovered: Bool
    let isExpanded: Bool
    let isPlaying: Bool
    let focus: FocusState<PeopleCell?>.Binding
    /// True while this name is the one being edited, drawn with its well before the field focuses.
    let isEditing: Bool
    let name: Binding<String>
    /// True while this email is the one being edited.
    var isEditingEmail = false
    let email: Binding<String>
    var searchTerms: [String] = []
    let onHover: (Bool) -> Void
    let onClick: () -> Void
    let onToggleFold: () -> Void
    let onPlay: () -> Void
    let onLockedName: () -> Void
    let onSubmit: () -> Void
    let onTab: (PeopleCell, Bool) -> Bool

    /// How far a folded-out meeting sits in, past the triangle and the initials, so its title
    /// lines up under the name.
    static var childIndent: CGFloat { TranscriberTableDisclosure.width + rem(4) + monogramSize + rem(6) }
    static var monogramSize: CGFloat { rem(22) }

    private var cell: PeopleCell { PeopleCell(row: person.personID, column: .name) }
    private var emailCell: PeopleCell { PeopleCell(row: person.personID, column: .email) }

    var body: some View {
        HStack(spacing: rem(TranscriberInlineTableMetrics.columnGap)) {
            ForEach(layout.columns) { column in
                cellView(column.key)
                    .frame(width: layout.width(column.key), alignment: column.alignment)
            }
            Spacer(minLength: 0)
        }
        .peopleRowChrome(isSelected: isSelected, isHovered: isHovered, onHover: onHover, onClick: onClick)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(PeopleTable.accessibilityLabel(person))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction(named: isExpanded ? "Hide meetings" : "Show meetings", onToggleFold)
        .accessibilityAction(named: isPlaying ? "Stop sample" : "Play sample", onPlay)
    }

    @ViewBuilder
    private func cellView(_ column: PeopleSortKey) -> some View {
        switch column {
        case .name:
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberTableDisclosure(isExpanded: isExpanded, label: "meetings of \(person.displayName)", onToggle: onToggleFold)
                PeopleMonogram(name: person.displayName, size: Self.monogramSize)
                    .padding(.trailing, PeopleTableMetrics.monogramTrailingInset)
                if person.namedByContacts {
                    lockedName
                } else {
                    TranscriberInlineTextCell(
                        placeholder: "Name",
                        text: name,
                        focus: focus,
                        focusValue: cell,
                        isEditing: isEditing,
                        isRowHovered: isHovered,
                        font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium),
                        restingText: TranscriberSearchHighlightLogic.attributed(person.displayName, terms: searchTerms),
                        accessibilityLabel: "Name",
                        onSubmit: onSubmit,
                        onTab: { onTab(cell, $0) }
                    )
                    .help(PeopleTable.renameNote)
                    .accessibilityHint(PeopleTable.renameNote)
                }
            }
        case .email:
            let editing = isEditingEmail || focus.wrappedValue == emailCell
            TranscriberInlineTextCell(
                placeholder: editing ? PeopleTable.emailPlaceholder : PeopleTable.noEmailLabel,
                text: email,
                focus: focus,
                focusValue: emailCell,
                isEditing: isEditingEmail,
                isRowHovered: isHovered,
                font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize),
                restingText: (person.email?.isEmpty == false)
                    ? emailResting(person.email ?? "") : nil,
                accessibilityLabel: "Email",
                onSubmit: onSubmit,
                onTab: { onTab(emailCell, $0) }
            )
            .help(person.email ?? PeopleTable.editEmailSubtitle)
            .accessibilityHint(PeopleTable.editEmailSubtitle)
        case .source:
            let source = PeopleTable.sourceLabel(for: person)
            TranscriberBadge(text: source, neutralInk: TranscriberTheme.textSecondary)
                .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
                .accessibilityLabel("Source \(source)")
        case .meetings:
            PeopleValueCell(text: "\(person.meetingCount)", ink: TranscriberTheme.textPrimary, alignment: .trailing)
                .accessibilityLabel(PeopleListLogic.count(person.meetingCount, "meeting"))
        case .lastMet:
            let date = PeopleTable.lastMetLabel(person.lastMetAt)
            PeopleValueCell(text: date)
                .accessibilityLabel("Last met \(date)")
        case .voice:
            PeopleVoiceCell(samples: person.sampleCount, isPlaying: isPlaying, label: person.displayName, onPlay: onPlay)
        }
    }

    /// The resting address in the secondary ink, with the shared search highlight on a match.
    private func emailResting(_ email: String) -> AttributedString {
        if !searchTerms.isEmpty { return TranscriberSearchHighlightLogic.attributed(email, terms: searchTerms) }
        var text = AttributedString(email)
        text.foregroundColor = TranscriberTheme.textSecondary
        return text
    }

    /// A name Contacts owns: plain text and a lock, and a click that says where to change it.
    private var lockedName: some View {
        Button(action: onLockedName) {
            HStack(spacing: TranscriberTheme.spacing6) {
                Text(TranscriberSearchHighlightLogic.attributed(person.displayName, terms: searchTerms))
                    .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                TranscriberIcon(.lockSimple, size: TranscriberTheme.glyphSmall, weight: .state)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
            .frame(minHeight: rem(TranscriberInlineTableMetrics.cellHeight))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("This name comes from Contacts")
        .accessibilityLabel("\(person.displayName), name from Contacts")
        .accessibilityHint("Says where to change it")
    }
}

// MARK: - 4. VOICE CELL
/// The voice of a row: a round play button, the sample drawn as bars and how many samples are
/// kept. A row with no sample left says so in the tertiary ink and has no button.
struct PeopleVoiceCell: View {
    let samples: Int
    let isPlaying: Bool
    let label: String
    /// Decorative sample bars draw while the row has room for them and give way before the
    /// speaker label or meeting title does.
    var showsBars = true
    let onPlay: () -> Void

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            if samples > 0 {
                Button(action: onPlay) {
                    TranscriberIcon((isPlaying) ? .stop : .play, size: TranscriberTheme.glyphSmall, weight: .state)
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .frame(width: rem(20), height: rem(20))
                        .background(TranscriberTheme.surfacePrimary, in: Circle())
                        .overlay { Circle().strokeBorder(TranscriberTheme.listBorder, lineWidth: 1) }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(isPlaying ? "Stop the voice sample" : "Play the voice sample")
                .accessibilityLabel(isPlaying ? "Stop sample of \(label)" : "Play sample of \(label)")
            }
            ViewThatFits(in: .horizontal) {
                if samples > 0, showsBars {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        PeopleSampleBars()
                            .frame(width: rem(32), height: rem(12))
                            .accessibilityHidden(true)
                        Text(PeopleTable.voiceLabel(samples))
                    }
                }
                Text(PeopleTable.voiceLabel(samples))
                Text(String(samples))
            }
            .font(TranscriberTheme.metadata())
            .foregroundStyle(samples > 0 ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
            .monospacedDigit()
            .lineLimit(1)
            .accessibilityLabel(PeopleTable.voiceLabel(samples))
        }
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
        .frame(minHeight: rem(TranscriberInlineTableMetrics.cellHeight))
    }
}

// MARK: - 5. UNNAMED VOICE ROW
/// A voice nobody named, pinned above the people: "Who is Speaker 3?", the meeting it was heard
/// in, which opens it to name the voice there, the day and a play button for its own sample.
struct PeopleVoiceTableRow: View {
    let voice: UnnamedVoiceRow
    let layout: TranscriberTableColumnLayout<PeopleSortKey>
    let isSelected: Bool
    let isHovered: Bool
    let isPlaying: Bool
    let onHover: (Bool) -> Void
    let onClick: () -> Void
    let onOpenMeeting: () -> Void
    let onPlay: () -> Void

    var body: some View {
        HStack(spacing: rem(TranscriberInlineTableMetrics.columnGap)) {
            ForEach(layout.columns) { column in
                cellView(column.key, layout: layout)
                    .frame(width: layout.width(column.key), alignment: column.alignment)
            }
            Spacer(minLength: 0)
        }
        .peopleRowChrome(isSelected: isSelected, isHovered: isHovered, onHover: onHover, onClick: onClick)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(PeopleTable.unnamedAccessibilityLabel(voice))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction(named: "Open meeting to name", onOpenMeeting)
        .accessibilityAction(named: isPlaying ? "Stop sample" : "Play sample", onPlay)
    }

    @ViewBuilder
    private func cellView(_ column: PeopleSortKey, layout: TranscriberTableColumnLayout<PeopleSortKey>) -> some View {
        let presentation = PeopleTable.unnamedVoicePresentation(voice, layout: layout)
        switch column {
        case .name:
            HStack(spacing: TranscriberTheme.spacing4) {
                Color.clear.frame(width: TranscriberTableDisclosure.width, height: 1)
                PeopleMonogram(name: "?", size: PeopleTableRow.monogramSize)
                    .padding(.trailing, TranscriberTheme.spacing2)
                VStack(alignment: .leading, spacing: 0) {
                    Text(presentation.speakerLabel)
                        .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                    if presentation.showsMeetingLine {
                        HStack(spacing: TranscriberTheme.spacing4) {
                            TranscriberStoredIcon(symbol: "calendar", size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .accessibilityHidden(true)
                            Text(presentation.meetingLine)
                                .font(TranscriberTheme.metadata())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Meeting \(presentation.meetingLine)")
                    }
                }
            }
        case .email:
            // The meeting title lives on the name cell's second line, so the Email column is
            // free for what it really is.
            Color.clear.frame(height: 1)
        case .source:
            // A voice has no source yet, and the empty cell still holds its width so the
            // columns after it line up with the people below.
            Color.clear.frame(height: 1)
        case .meetings:
            PeopleValueCell(text: "1", ink: TranscriberTheme.textPrimary, alignment: .trailing)
                .accessibilityLabel("1 meeting")
        case .lastMet:
            PeopleValueCell(text: PeopleTable.lastMetLabel(voice.createdAt))
        case .voice:
            PeopleVoiceCell(samples: 1, isPlaying: isPlaying, label: voice.speakerLabel,
                            showsBars: presentation.showsDecorativeBars, onPlay: onPlay)
        }
    }
}

// MARK: - PEOPLE TABLE METRICS
/// Local spacing for the people table monogram cells. The theme applies the window zoom when it
/// reads a length.
private enum PeopleTableMetrics {
    static var monogramTrailingInset: CGFloat { rem(2) }
}
