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
    /// The row every People line shares: the table inset, the selection and hover plate and one
    /// click target, as the Dictionary's rows draw it. A one-line row is 36 points high and a row
    /// with a second line asks for more, in plain points.
    func peopleRowChrome(isSelected: Bool, isHovered: Bool, minHeight: CGFloat = TranscriberInlineTableMetrics.rowHeight,
                         onHover: @escaping (Bool) -> Void, onClick: @escaping () -> Void) -> some View {
        padding(.horizontal, rem(TranscriberInlineTableMetrics.horizontalInset))
            .frame(maxWidth: .infinity, minHeight: rem(minHeight), alignment: .leading)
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
    /// Why the typed name was not saved, drawn inside the row's own plate.
    var nameError: String? = nil
    /// True while this email is the one being edited.
    var isEditingEmail = false
    let email: Binding<String>
    /// The correction under this person's email, drawn inside the row's own plate.
    var emailError: String? = nil
    var searchTerms: [String] = []
    /// The search query, so the lit range is the one the list filter matched.
    var searchQuery: String = ""
    /// True on a picture's keyboard-focused row, which draws the shared ring without opening an edit.
    var isKeyboardFocused = false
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

    /// True while the address is being typed, in its column or on its own line.
    private var editsEmail: Bool { isEditingEmail || focus.wrappedValue == emailCell }

    var body: some View {
        fields
            .peopleRowChrome(isSelected: isSelected, isHovered: isHovered, onHover: onHover, onClick: onClick)
            .transcriberFocusRing(RoundedRectangle(cornerRadius: rem(TranscriberInlineTableMetrics.rowRadius)),
                                  isFocused: isKeyboardFocused, placement: .inside)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(PeopleTable.accessibilityLabel(person))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityHint(PeopleListLogic.primaryLabel(for: .person(person)) ?? "")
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
                        isInvalid: PeopleTable.marksField(nameError),
                        font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium),
                        restingText: highlightedText(person.displayName),
                        accessibilityLabel: "Name",
                        onSubmit: onSubmit,
                        onTab: { onTab(cell, $0) }
                    )
                    // The whole name leads, since a long one is cut in its cell.
                    .help("\(person.displayName). \(PeopleTable.renameNote)")
                    .accessibilityHint(PeopleTable.renameNote)
                }
            }
        case .email:
            emailField
        case .source:
            let source = PeopleTable.sourceLabel(for: person)
            TranscriberBadge(text: source, neutralInk: TranscriberTheme.textSecondary)
                .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
                .accessibilityLabel("Source \(source)")
        case .meetings:
            PeopleValueCell(text: "\(person.meetingCount)", alignment: .trailing)
                .accessibilityLabel(PeopleListLogic.count(person.meetingCount, "meeting"))
        case .lastMet:
            let date = PeopleTable.lastMetLabel(person.lastMetAt)
            PeopleValueCell(text: date)
                .accessibilityLabel("Last met \(date)")
        case .voice:
            PeopleVoiceCell(samples: person.sampleCount, isPlaying: isPlaying, label: person.displayName,
                            showsBars: PeopleTable.showsVoiceBars(layout: layout),
                            forcesFocus: isKeyboardFocused, onPlay: onPlay)
        }
    }

    /// The shared search highlight with the range the list filter actually matched, or the plain
    /// resting ink when there is no search.
    private func highlightedText(_ text: String) -> AttributedString {
        if !searchQuery.isEmpty { return PeopleListLogic.highlighted(text, query: searchQuery) }
        if !searchTerms.isEmpty { return TranscriberSearchHighlightLogic.attributed(text, terms: searchTerms) }
        return AttributedString(text)
    }

    private var emailField: some View {
        TranscriberInlineTextCell(
            placeholder: editsEmail ? PeopleTable.emailPlaceholder : PeopleTable.noEmailLabel,
            text: email,
            focus: focus,
            focusValue: emailCell,
            isEditing: isEditingEmail,
            isRowHovered: isHovered,
            isInvalid: PeopleTable.marksField(emailError),
            font: TranscriberTheme.font(size: TranscriberListMetrics.titleSize),
            restingText: restingEmail,
            accessibilityLabel: "Email",
            onSubmit: onSubmit,
            onTab: { onTab(emailCell, $0) }
        )
        .help(person.email ?? PeopleTable.editEmailSubtitle)
        .accessibilityHint(PeopleTable.editEmailSubtitle)
    }

    /// The cells of the row and what stands under it, in one container. While the address is typed
    /// the email field stands in its column, or on a line of its own under the row when the table
    /// has no Email column. A long address is enough to drop the column, so the field moves between the
    /// two places and is never built anew. Under it stand the correction and, for a Contacts
    /// person, what the address does.
    private var fields: some View {
        let ownLine = PeopleTable.showsEmailLine(layout: layout, editing: editsEmail)
        let note = PeopleTable.emailNote(for: person, editing: editsEmail)
        // Email keeps its turn after the name with or without its column, so no view changes places
        // in the row's order.
        let columns = PeopleTable.columns.filter { layout.shows($0.key) || ($0.key == .email && ownLine) }
        return TranscriberTableRowLayout(spacing: rem(TranscriberInlineTableMetrics.columnGap)) {
            ForEach(columns) { column in
                let movesUnder = ownLine && column.key == .email
                cellView(column.key)
                    .frame(width: layout.width(column.key), alignment: column.alignment)
                    .frame(maxWidth: movesUnder ? .infinity : nil, alignment: .leading)
                    // Under the row, VoiceOver reads the address after the cells and the name's error.
                    .accessibilitySortPriority(movesUnder ? -1 : 0)
                    .transcriberTableRowPlace(movesUnder
                        ? TranscriberTableRowPlace(line: 2, leading: PeopleTable.emailLinesLeading(layout: layout), fills: true,
                                                   below: emailError == nil && note == nil ? TranscriberTheme.spacing6 : 0)
                        : TranscriberTableRowPlace(minHeight: rem(TranscriberInlineTableMetrics.rowHeight)))
            }
            if let nameError {
                errorLine(nameError, field: "Name")
                    .font(TranscriberTheme.caption())
                    .transcriberTableRowPlace(TranscriberTableRowPlace(line: 1, leading: nameLeading, fills: true,
                                                                       below: TranscriberTheme.spacing6))
            }
            if let emailError {
                errorLine(emailError, field: "Email")
                    .font(TranscriberTheme.caption())
                    .accessibilitySortPriority(-2)
                    .transcriberTableRowPlace(TranscriberTableRowPlace(
                        line: 3, leading: PeopleTable.emailLinesLeading(layout: layout), fills: true,
                        above: ownLine ? TranscriberTheme.spacing4 : 0,
                        below: note == nil ? TranscriberTheme.spacing6 : 0))
            }
            if let note {
                Text(note)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
                    .font(TranscriberTheme.caption())
                    .accessibilitySortPriority(-3)
                    .transcriberTableRowPlace(TranscriberTableRowPlace(
                        line: 4, leading: PeopleTable.emailLinesLeading(layout: layout), fills: true,
                        above: ownLine || emailError != nil ? TranscriberTheme.spacing4 : 0,
                        below: TranscriberTheme.spacing6))
            }
        }
    }

    /// Why a value was not saved, on the left line of its field's text.
    private func errorLine(_ message: String, field: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing4) {
            TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state)
                .accessibilityHidden(true)
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(TranscriberTheme.destructiveText)
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(field) error: \(message)")
    }

    /// Where the name's cell starts, past the disclosure and the initials.
    private var nameLeading: CGFloat {
        TranscriberTableDisclosure.width + Self.monogramSize + PeopleTableMetrics.monogramTrailingInset
            + TranscriberTheme.spacing4 * 2
    }

    /// What the Email cell shows at rest: nil for no address, which draws the placeholder, and
    /// nothing at all for an address the column cannot hold whole. The help and VoiceOver keep it.
    private var restingEmail: AttributedString? {
        guard let address = person.email, !address.isEmpty else { return nil }
        if let width = layout.width(.email), !PeopleTable.showsRestingEmail(address, columnWidth: width) {
            return AttributedString()
        }
        return emailResting(address)
    }

    /// The resting address in the secondary ink, with the shared search highlight on a match.
    private func emailResting(_ email: String) -> AttributedString {
        if !searchQuery.isEmpty { return PeopleListLogic.highlighted(email, query: searchQuery) }
        if !searchTerms.isEmpty { return TranscriberSearchHighlightLogic.attributed(email, terms: searchTerms) }
        var text = AttributedString(email)
        text.foregroundColor = TranscriberTheme.textSecondary
        return text
    }

    /// A name Contacts owns: plain text and a lock, and a click that says where to change it. The
    /// lock yields before the name truncates, so a whole name always reads first.
    private var lockedName: some View {
        Button(action: onLockedName) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    lockedNameText
                        .fixedSize(horizontal: true, vertical: false)
                    TranscriberIcon(.lockSimple, size: TranscriberTheme.glyphSmall, weight: .line)
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .accessibilityHidden(true)
                }
                lockedNameText
            }
            .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
            .frame(minHeight: rem(TranscriberInlineTableMetrics.cellHeight))
            .contentShape(Rectangle())
        }
        .buttonStyle(PeopleLockedNameStyle())
        .help("\(person.displayName). This name comes from Contacts.")
        .accessibilityLabel("\(person.displayName), name from Contacts")
        .accessibilityHint("Says where to change it")
    }

    private var lockedNameText: some View {
        Text(highlightedText(person.displayName))
            .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium))
            .lineLimit(1)
    }
}

// MARK: - 4. VOICE CELL
/// The voice of a row: a round play button, the sample drawn as bars and how many samples are
/// kept. A row with no sample left says so in the tertiary ink and has no button.
struct PeopleVoiceCell: View {
    let samples: Int
    let isPlaying: Bool
    let label: String
    /// Decorative sample bars draw in the full table form. The compact form keeps Play and the
    /// count when bars would cost a column.
    var showsBars = true
    /// True on a picture's keyboard-focused row, which rings the play button alone.
    var forcesFocus = false
    let onPlay: () -> Void

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            if samples > 0 {
                playButton
            }
            sampleLabel
                .font(TranscriberTheme.metadata())
                .foregroundStyle(samples > 0 ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                .monospacedDigit()
                .lineLimit(1)
                .accessibilityLabel(PeopleTable.voiceLabel(samples))
        }
        .padding(.horizontal, rem(TranscriberInlineTableMetrics.cellInset))
        .frame(minHeight: rem(TranscriberInlineTableMetrics.cellHeight))
    }

    /// The full form keeps the label-only candidate out of the fit chain, so a longer count cannot
    /// displace the bars. The compact form is chosen once by the table and stays identical on every row.
    @ViewBuilder
    private var sampleLabel: some View {
        if samples > 0, showsBars {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    bars
                    Text(PeopleTable.voiceLabel(samples))
                }
                HStack(spacing: TranscriberTheme.spacing6) {
                    bars
                    Text(String(samples))
                }
                Text(String(samples))
            }
        } else {
            Text(PeopleTable.voiceLabel(samples))
        }
    }

    private var bars: some View {
        PeopleSampleBars(isPlaying: isPlaying)
            .frame(width: PeopleTableMetrics.sampleBarsWidth, height: PeopleTableMetrics.sampleBarsHeight)
            .fixedSize()
            .accessibilityHidden(true)
    }

    private var playButton: some View {
        Button(action: onPlay) {
            TranscriberIcon((isPlaying) ? .stop : .play, size: TranscriberTheme.glyphSmall, weight: .state)
                .foregroundStyle(TranscriberTheme.textPrimary)
                .frame(width: TranscriberTheme.glyphLarge, height: TranscriberTheme.glyphLarge)
                .background(TranscriberTheme.surfacePrimary, in: Circle())
                .overlay { Circle().strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1) }
        }
        .buttonStyle(PeoplePlayButtonStyle())
        .transcriberPictureState(forcesFocus ? .focused : nil)
        .help(isPlaying ? "Stop the voice sample" : "Play the voice sample")
        .accessibilityLabel(isPlaying ? "Stop sample of \(label)" : "Play sample of \(label)")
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
    var isKeyboardFocused = false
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
        }
        .peopleRowChrome(isSelected: isSelected, isHovered: isHovered, minHeight: TranscriberListMetrics.avatarRowHeight,
                         onHover: onHover, onClick: onClick)
        .transcriberFocusRing(RoundedRectangle(cornerRadius: rem(TranscriberInlineTableMetrics.rowRadius)),
                              isFocused: isKeyboardFocused, placement: .inside)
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
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    Text(presentation.speakerLabel)
                        .font(TranscriberTheme.font(size: TranscriberListMetrics.titleSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                    if presentation.showsMeetingLine {
                        // No glyph leads it, so the title starts on the line of the names.
                        let line = Text(presentation.meetingLine)
                            .font(TranscriberTheme.metadata())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help(presentation.meetingLine)
                            .accessibilityLabel("Meeting \(presentation.meetingLine)")
                        // Empty neighbouring cells lend their room, while Last met keeps its own inset.
                        if let dateLeading = PeopleTable.foldedMeetingDateLeading(layout: layout) {
                            line.frame(width: PeopleTable.meetingLineFrameWidth(dateLeading: dateLeading), alignment: .leading)
                        } else {
                            line
                        }
                    }
                }
                // A person's name sits inside its cell's inset, so an unnamed voice starts there too.
                .padding(.leading, rem(TranscriberInlineTableMetrics.cellInset))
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
            PeopleValueCell(text: "1", alignment: .trailing)
                .accessibilityLabel("1 meeting")
        case .lastMet:
            PeopleValueCell(text: PeopleTable.lastMetLabel(voice.createdAt))
        case .voice:
            PeopleVoiceCell(samples: 1, isPlaying: isPlaying, label: voice.speakerLabel,
                            showsBars: presentation.showsDecorativeBars,
                            forcesFocus: isKeyboardFocused, onPlay: onPlay)
        }
    }
}

// MARK: - PEOPLE TABLE METRICS
/// Local spacing for the people table monogram cells. The theme applies the window zoom when it
/// reads a length.
private enum PeopleTableMetrics {
    static var sampleBarsWidth: CGFloat { rem(32) }
    static var sampleBarsHeight: CGFloat { rem(12) }
    static var monogramTrailingInset: CGFloat { rem(2) }
}
