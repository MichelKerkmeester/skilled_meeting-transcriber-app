// ───────────────────────────────────────────────────────────────
// MODULE: People Table Layout
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The People page as a Finder list: its columns and the order they give way in, the sort over
// the named voices while the unnamed ones stay pinned on top, the rows the table draws with the
// meetings a person folds out, and what each key does on it.
// MARK: - 1. IMPORTS
import AppKit
import Foundation
import TranscriberCore

// MARK: - 2. SORT
/// The columns of the People table, each one a sort.
enum PeopleSortKey: String, CaseIterable, Hashable {
    case name, email, source, meetings, lastMet, voice

    var title: String {
        switch self {
        case .name: return "Name"
        case .email: return "Email"
        case .source: return "Source"
        case .meetings: return "Meetings"
        case .lastMet: return "Last met"
        case .voice: return "Voice"
        }
    }
}

struct PeopleSort: Equatable {
    var announcement: String {
        guard let column = PeopleTable.columns.first(where: { $0.key == key }) else { return key.title }
        return TranscriberInlineTableLayout.sortChipLabel(columnTitle: column.title, style: column.sortStyle ?? .text,
                                                      ascending: ascending)
    }

    var key: PeopleSortKey
    var ascending: Bool

    /// The order the store has always returned people in, by name from A.
    static let standard = PeopleSort(key: .name, ascending: true)

    static let memory = TranscriberTableSortMemory(page: "people")

    static func load(_ memory: TranscriberTableSortMemory = Self.memory) -> PeopleSort {
        let stored: (key: PeopleSortKey, ascending: Bool) = memory.load(fallback: standard.key,
                                                                         fallbackAscending: standard.ascending)
        return PeopleSort(key: stored.key, ascending: stored.ascending)
    }

    func save(_ memory: TranscriberTableSortMemory = Self.memory) {
        memory.save(key, ascending: ascending)
    }
}

// MARK: - 3. TABLE
/// One cell of the People table: a person's id and the column. The name and the email edit.
typealias PeopleCell = TranscriberTableCell<String, PeopleSortKey>

enum PeopleTable {
    /// Name and the voice always show. Source, Email, Last met and then Meetings give way in a
    /// narrow window, as the Dictionary's Tags and Added do, so the name that edits and the voice
    /// that plays stay at every width.
    static let columns: [TranscriberTableColumn<PeopleSortKey>] = columnDefinitions(voiceMinWidth: voiceColumnMinWidth)

    /// The compact Voice form keeps the column set of the table before waveform bars were
    /// reserved. It is the fallback when the full form would take a column away.
    static let compactColumns: [TranscriberTableColumn<PeopleSortKey>] = columnDefinitions(voiceMinWidth: compactVoiceMinWidth)

    private static func columnDefinitions(voiceMinWidth: CGFloat) -> [TranscriberTableColumn<PeopleSortKey>] {
        [
            TranscriberTableColumn(key: .name, title: PeopleSortKey.name.title, minWidth: 170),
            TranscriberTableColumn(key: .email, title: PeopleSortKey.email.title, minWidth: 120, dropOrder: 2, wholeWidth: 180),
            TranscriberTableColumn(key: .source, title: PeopleSortKey.source.title, minWidth: 76, dropOrder: 1),
            TranscriberTableColumn(key: .meetings, title: PeopleSortKey.meetings.title, minWidth: 72,
                              dropOrder: 4, sortStyle: .number, alignsTrailing: true),
            TranscriberTableColumn(key: .lastMet, title: PeopleSortKey.lastMet.title, minWidth: 88,
                              dropOrder: 3, sortStyle: .date),
            TranscriberTableColumn(key: .voice, title: PeopleSortKey.voice.title, minWidth: voiceMinWidth,
                              sortStyle: .number),
        ]
    }

    /// The room the Email column keeps for its address in points before the zoom, so a short
    /// address shows whole even in a narrower column.
    static let emailWholeWidth: CGFloat = 180
    /// The least a long name keeps when it gives the Email column its width, in points before the zoom.
    static let readableNameWidth: CGFloat = 240
    /// The count label used to reserve Voice chrome, alongside the empty state.
    static let voiceWidthSample = "99 samples"
    static let voiceWidthSamples = [voiceWidthSample, "No voice yet"]

    /// The compact column floor and cell chrome used by the fallback layout.
    private static let compactVoiceMinWidth: CGFloat = 104
    private static let compactVoiceChromeWidth: CGFloat = 64
    private static let voiceSampleBarsWidth: CGFloat = 32

    /// The play button, its two gaps and the waveform, at the current zoom.
    private static var voiceChromeWidth: CGFloat {
        TranscriberTheme.glyphLarge + TranscriberTheme.spacing6 + rem(voiceSampleBarsWidth) + TranscriberTheme.spacing6
    }

    /// The full Voice cell, including its label and both cell insets, at the current zoom.
    static var voiceBarsWidth: CGFloat {
        voiceChromeWidth + TranscriberTableMeasurement.textWidth(voiceWidthSample, size: TranscriberInlineTableMetrics.headerLabelSize,
                                                                  weight: .medium)
            + 2 * rem(TranscriberInlineTableMetrics.cellInset)
    }

    /// The unzoomed form of the same token formula. The table applies the live scale once.
    private static let voiceColumnMinWidth: CGFloat = {
        let font = AppFonts.font(size: TranscriberInlineTableMetrics.headerLabelSize, weight: .medium)
        let labelWidth = ceil((voiceWidthSample as NSString).size(withAttributes: [.font: font]).width)
        return TranscriberTheme.fixed.glyphLarge + TranscriberTheme.fixed.spacing6 + TranscriberTheme.fixed.rem(voiceSampleBarsWidth)
            + TranscriberTheme.fixed.spacing6 + labelWidth + 2 * TranscriberInlineTableMetrics.cellInset
    }()

    private enum VoiceForm {
        case full, compact
    }

    /// The cells Tab walks: a person's name, then their email.
    static let editableColumns: [PeopleSortKey] = [.name, .email]

    /// The widest values the Meetings and Voice columns are sized for, whatever the current rows
    /// hold, so a count and the play button sit at one x in every row and on every visit instead
    /// of shifting between "1 sample" and "3 samples" or between a short and a long list.
    static let meetingsWidthSample = "9999"

    /// The preferred width of each column in points at the current zoom, measured from the
    /// header and every row in the current sections, not only the rows a lazy stack has drawn.
    /// While an address is being typed its typed text is measured in place of the stored one.
    static func measuredWidths(for items: [PeopleListItem],
                               editingEmail: (personID: String, text: String)? = nil) -> [PeopleSortKey: CGFloat] {
        widthMeasurements(for: items, editingEmail: editingEmail).full
    }

    /// Measure both Voice forms together, so a resize only shares the kept widths.
    private static func widthMeasurements(for items: [PeopleListItem],
                                          editingEmail: (personID: String, text: String)? = nil)
        -> (full: [PeopleSortKey: CGFloat], compact: [PeopleSortKey: CGFloat]) {
        let sortable: (PeopleSortKey) -> Bool = { key in
            columns.first { $0.key == key }?.isSortable ?? false
        }
        var names: [String] = []
        var emails: [String] = []
        var sources: [String] = []
        var meetings: [String] = [meetingsWidthSample]
        var lastMets: [String] = []
        var voices: [String] = voiceWidthSamples
        for item in items {
            switch item {
            case .person(let person):
                names.append(person.displayName)
                if let editingEmail, editingEmail.personID == person.personID {
                    emails.append(editingEmail.text.isEmpty ? "No email" : editingEmail.text)
                } else {
                    emails.append(person.email?.isEmpty == false ? (person.email ?? "") : "No email")
                }
                sources.append(sourceLabel(for: person))
                meetings.append("\(person.meetingCount)")
                lastMets.append(lastMetLabel(person.lastMetAt))
                voices.append(voiceLabel(person.sampleCount))
            case .voice(let voice):
                names.append(voice.speakerLabel)
                emails.append("")
                meetings.append("1")
                lastMets.append(lastMetLabel(voice.createdAt))
                voices.append(voiceLabel(1))
            }
        }
        let common: [PeopleSortKey: CGFloat] = [
            .name: TranscriberTableMeasurement.preferredWidth(
                header: PeopleSortKey.name.title, values: names,
                cellSize: TranscriberListMetrics.titleSize, cellWeight: .medium,
                sortable: sortable(.name), extra: 48),
            .email: TranscriberTableMeasurement.preferredWidth(
                header: PeopleSortKey.email.title, values: emails,
                cellSize: TranscriberListMetrics.titleSize, sortable: sortable(.email)),
            .source: TranscriberTableMeasurement.preferredWidth(
                header: PeopleSortKey.source.title, values: sources,
                cellSize: 11, cellWeight: .medium, sortable: sortable(.source), extra: 12),
            .meetings: TranscriberTableMeasurement.preferredWidth(
                header: PeopleSortKey.meetings.title, values: meetings,
                cellSize: TranscriberListMetrics.titleSize, sortable: sortable(.meetings)),
            .lastMet: TranscriberTableMeasurement.preferredWidth(
                header: PeopleSortKey.lastMet.title, values: lastMets,
                cellSize: TranscriberListMetrics.titleSize, sortable: sortable(.lastMet)),
        ]
        func voiceWidth(extra: CGFloat) -> CGFloat {
            TranscriberTableMeasurement.preferredWidth(
                header: PeopleSortKey.voice.title, values: voices,
                cellSize: 11, cellWeight: .medium, sortable: sortable(.voice), extra: extra)
        }
        var full = common
        var compact = common
        // `preferredWidth` adds the insets and scales `extra`, so the chrome returns to unzoomed points here.
        full[.voice] = max(voiceWidth(extra: voiceChromeWidth / TranscriberTheme.zoom.factor), voiceBarsWidth)
        compact[.voice] = voiceWidth(extra: compactVoiceChromeWidth)
        return (full, compact)
    }

    /// Where the meeting title starts, past the disclosure, monogram and the name cell's inset.
    static var meetingLineLeading: CGFloat {
        rem(disclosureSlotWidth) + rem(monogramSlotWidth)
            + 2 * TranscriberTheme.spacing4 + TranscriberTheme.spacing2
            + rem(TranscriberInlineTableMetrics.cellInset)
    }

    /// The width the Name column needs to draw an unnamed voice's meeting title whole, in points at
    /// the current zoom: the disclosure slot and the monogram, then the title.
    static func meetingLineWidth(_ title: String) -> CGFloat {
        meetingLineLeading + TranscriberTableMeasurement.textWidth(title, size: meetingLineTextSize)
    }

    /// The title may use the empty cells before Last met, but stops at that date's cell inset.
    static func meetingLineFrameWidth(dateLeading: CGFloat) -> CGFloat {
        max(dateLeading - rem(TranscriberInlineTableMetrics.cellInset) - meetingLineLeading, 0)
    }

    private static let meetingLineTextSize: CGFloat = 11
    /// The widths the row gives its disclosure and monogram. A row is a view on the main actor,
    /// so this plain arithmetic keeps its own copy of the two.
    private static let disclosureSlotWidth: CGFloat = 16
    private static let monogramSlotWidth: CGFloat = 22

    /// The measured cells of one set of rows: the preferred width of every column and the widest
    /// meeting title an unnamed voice draws in the Name column. Measuring sets every cell in type,
    /// so these are kept between the steps of a resize and measured again only when the rows, the
    /// open edit, the day, the zoom or the font change.
    struct Measurements: Equatable {
        let widths: [PeopleSortKey: CGFloat]
        let compactWidths: [PeopleSortKey: CGFloat]
        let titleWidth: CGFloat
        /// The width the address being typed needs to stand whole, or zero while none is typed.
        var typedEmailWidth: CGFloat = 0

        init(widths: [PeopleSortKey: CGFloat], titleWidth: CGFloat, typedEmailWidth: CGFloat = 0,
             compactWidths: [PeopleSortKey: CGFloat]? = nil) {
            self.widths = widths
            self.compactWidths = compactWidths ?? widths
            self.titleWidth = titleWidth
            self.typedEmailWidth = typedEmailWidth
        }
    }

    /// The cells these rows need, measured once.
    static func measure(for items: [PeopleListItem],
                        editingEmail: (personID: String, text: String)? = nil) -> Measurements {
        let titleWidth = items.compactMap { item -> CGFloat? in
            if case .voice(let voice) = item { return meetingLineWidth(voice.meetingTitle) }
            return nil
        }.max() ?? 0
        let emailSortable = columns.first { $0.key == .email }?.isSortable ?? false
        let typed = editingEmail.flatMap { edit -> String? in
            let drawn = items.contains { item in
                if case .person(let person) = item { return person.personID == edit.personID }
                return false
            }
            guard drawn else { return nil }
            return edit.text.isEmpty ? noEmailLabel : edit.text
        }
        let typedWidth = typed.map { text in
            TranscriberTableMeasurement.preferredWidth(
                header: PeopleSortKey.email.title, values: [text],
                cellSize: TranscriberListMetrics.titleSize, sortable: emailSortable)
        } ?? 0
        let widths = widthMeasurements(for: items, editingEmail: editingEmail)
        return Measurements(widths: widths.full, titleWidth: titleWidth,
                            typedEmailWidth: typedWidth, compactWidths: widths.compact)
    }

    /// The People columns at `tableWidth` from cells measured earlier. The Meetings column leaves
    /// whenever the Name column is too narrow for an unnamed voice's meeting title: a count is
    /// worth less than a whole title, and the columns can squeeze the name at widths where they
    /// all still fit. Sharing the width out is plain arithmetic, so a resize step re-runs only
    /// this and never sets a cell in type again.
    static func layout(measurements: Measurements, tableWidth: CGFloat, scale: CGFloat)
        -> TranscriberTableColumnLayout<PeopleSortKey> {
        let compact = compactLayout(measurements: measurements, tableWidth: tableWidth, scale: scale)
        let full = layout(measurements: measurements, tableWidth: tableWidth, scale: scale, form: .full)
        let keepsColumns = full.columns.map(\.key) == compact.columns.map(\.key)
        let requiredVoiceWidth = max(voiceBarsWidth, measurements.widths[.voice] ?? 0)
        // Full bars win only when every label fits without taking a column or squeezing the Voice cell.
        guard keepsColumns, (full.width(.voice) ?? 0) + 0.5 >= requiredVoiceWidth else { return compact }
        return full
    }

    /// The established column layout used when the full Voice cell does not fit.
    static func compactLayout(measurements: Measurements, tableWidth: CGFloat, scale: CGFloat)
        -> TranscriberTableColumnLayout<PeopleSortKey> {
        layout(measurements: measurements, tableWidth: tableWidth, scale: scale, form: .compact)
    }

    private static func layout(measurements: Measurements, tableWidth: CGFloat, scale: CGFloat, form: VoiceForm)
        -> TranscriberTableColumnLayout<PeopleSortKey> {
        let columnSet = form == .full ? columns : compactColumns
        let result = fittedLayout(columnSet, measurements: measurements, tableWidth: tableWidth, scale: scale, form: form)
        guard result.shows(.meetings),
              let name = result.width(.name), name < measurements.titleWidth else { return result }
        return fittedLayout(columnSet.filter { $0.key != .meetings && result.shows($0.key) },
                            measurements: measurements, tableWidth: tableWidth, scale: scale, form: form)
    }

    /// The row reads the form from the column definition, so every row makes the same choice.
    static func showsVoiceBars(layout: TranscriberTableColumnLayout<PeopleSortKey>) -> Bool {
        guard let column = layout.columns.first(where: { $0.key == .voice }) else { return false }
        return column.minWidth == voiceColumnMinWidth
    }

    /// The People columns at `tableWidth`, measured from these rows.
    static func layout(for items: [PeopleListItem], tableWidth: CGFloat, scale: CGFloat,
                       editingEmail: (personID: String, text: String)? = nil)
        -> TranscriberTableColumnLayout<PeopleSortKey> {
        layout(measurements: measure(for: items, editingEmail: editingEmail),
               tableWidth: tableWidth, scale: scale)
    }

    /// The Email column shows while it holds 180 points, and an address too long for it draws
    /// nothing there, so one long address never takes the column from everyone else. A typed
    /// address is never cut: the column holds it whole, or the field moves to the line under the
    /// name.
    private static func fittedLayout(_ shown: [TranscriberTableColumn<PeopleSortKey>], measurements: Measurements,
                                     tableWidth: CGFloat, scale: CGFloat, form: VoiceForm)
        -> TranscriberTableColumnLayout<PeopleSortKey> {
        var measured = form == .full ? measurements.widths : measurements.compactWidths
        let result = TranscriberInlineTableLayout.layout(shown, tableWidth: tableWidth, scale: scale,
                                                     measuredWidths: measured)
        guard shown.contains(where: { $0.key == .email }) else { return result }
        let need = max(measurements.typedEmailWidth, emailWholeWidth * scale).rounded(.down)
        if let width = result.width(.email), width >= need { return result }
        // A long address makes Email the greediest column, which the shared layout cuts first.
        // Asking only for what it needs lets the other columns give up their share instead.
        measured[.email] = min(measured[.email] ?? 0, need)
        if result.shows(.email) {
            let modest = TranscriberInlineTableLayout.layout(shown, tableWidth: tableWidth, scale: scale,
                                                         measuredWidths: measured)
            if let modestWidth = modest.width(.email), modestWidth >= need { return modest }
        }
        // A long name asks for most of the room too. It gives the address its width while it keeps
        // a readable width of its own, and no other column leaves for it.
        let firm = shown.map { column in
            var column = column
            if column.key == .email { column.minWidth = need / scale }
            return column
        }
        let shared = TranscriberInlineTableLayout.layout(firm, tableWidth: tableWidth, scale: scale,
                                                     measuredWidths: measured)
        let nameFloor = min(measured[.name] ?? 0, max(readableNameWidth * scale, measurements.titleWidth))
        if let sharedWidth = shared.width(.email), sharedWidth >= need,
           result.columns.allSatisfy({ shared.shows($0.key) }),
           (shared.width(.name) ?? 0) >= nameFloor.rounded(.down) {
            return TranscriberTableColumnLayout(columns: shown.filter { shared.shows($0.key) }, widths: shared.widths)
        }
        return TranscriberInlineTableLayout.layout(shown.filter { $0.key != .email },
                                               tableWidth: tableWidth, scale: scale,
                                               measuredWidths: measured)
    }

    /// Whether a resting address stands whole in an Email column of this width, in points at the
    /// current zoom. A cut address reads as another one, so the cell stays empty instead.
    static func showsRestingEmail(_ address: String, columnWidth: CGFloat) -> Bool {
        let inset = 2 * TranscriberInlineTableMetrics.cellInset * TranscriberTheme.zoom.factor
        // The half point absorbs the rounding of a shared width, so an exact fit is not refused.
        return TranscriberTableMeasurement.textWidth(address, size: TranscriberListMetrics.titleSize) + inset
            <= columnWidth + 0.5
    }

    /// The spare room the Needs a name hint keeps after its words.
    private static let groupHintSlack: CGFloat = 6

    /// The width the column heading and count need before the Needs a name hint can fit whole.
    static func groupHintFits(note: String, title: String, count: Int, width: CGFloat) -> Bool {
        let zoom = TranscriberTheme.zoom.factor
        let titleWidth = TranscriberTableMeasurement.textWidth(title.uppercased(), size: TranscriberInlineTableMetrics.headerLabelSize,
                                                           weight: .semibold)
            + CGFloat(title.count) * 0.6 * zoom
        let countWidth = TranscriberTableMeasurement.textWidth("\(count)", size: TranscriberInlineTableMetrics.headerLabelSize, weight: .medium)
        let noteWidth = TranscriberTableMeasurement.textWidth(note, size: TranscriberInlineTableMetrics.headerLabelSize)
        let chrome = (2 * TranscriberInlineTableMetrics.horizontalInset + 2 * TranscriberInlineTableMetrics.cellInset) * zoom
            + 2 * rem(TranscriberInlineTableMetrics.columnGap) + rem(groupHintSlack)
        return width >= titleWidth + countWidth + noteWidth + chrome
    }

    /// The rows of people in the chosen order. Names compare without case or accents, an empty
    /// email sorts last in both directions, and a tie falls back to the name and then the id, so
    /// the order never shifts between two reads of the same store.
    static func sorted(_ people: [PersonWithVoice], by sort: PeopleSort) -> [PersonWithVoice] {
        func byName(_ lhs: PersonWithVoice, _ rhs: PersonWithVoice) -> Bool {
            let order = lhs.displayName.compare(rhs.displayName, options: [.caseInsensitive, .diacriticInsensitive])
            if order != .orderedSame { return order == .orderedAscending }
            return lhs.personID < rhs.personID
        }
        return people.sorted { lhs, rhs in
            let order: ComparisonResult
            switch sort.key {
            case .name:
                order = lhs.displayName.compare(rhs.displayName, options: [.caseInsensitive, .diacriticInsensitive])
            case .email:
                switch (lhs.email?.isEmpty == false ? lhs.email : nil, rhs.email?.isEmpty == false ? rhs.email : nil) {
                case (nil, nil): order = .orderedSame
                // An empty email is not a value to sort by, so it stays at the end either way.
                case (nil, _): return false
                case (_, nil): return true
                case (let left?, let right?): order = left.compare(right, options: [.caseInsensitive])
                }
            case .source:
                order = compare(rank(lhs), rank(rhs))
            case .meetings:
                order = compare(lhs.meetingCount, rhs.meetingCount)
            case .lastMet:
                order = compare(lhs.lastMetAt, rhs.lastMetAt)
            case .voice:
                order = compare(lhs.sampleCount, rhs.sampleCount)
            }
            if order == .orderedSame { return byName(lhs, rhs) }
            return sort.ascending ? order == .orderedAscending : order == .orderedDescending
        }
    }

    private static func compare<Value: Comparable>(_ lhs: Value, _ rhs: Value) -> ComparisonResult {
        lhs < rhs ? .orderedAscending : (lhs > rhs ? .orderedDescending : .orderedSame)
    }

    /// Contacts first from A, as the strongest source of a name, then Calendar, Manual and Local,
    /// in the order the Source column reads them.
    private static func rank(_ person: PersonWithVoice) -> Int {
        if person.emailIsManual { return 2 }
        switch person.source {
        case .contacts: return 0
        case .calendar: return 1
        case .local: return 3
        }
    }

    /// The list sections in table order: the unnamed voices pinned above, newest first as the
    /// store reads them, then the people in the sort.
    static func sections(_ sections: [PeopleListSection], sort: PeopleSort) -> [PeopleListSection] {
        sections.map { section in
            guard section.id == "voices" else { return section }
            let people: [PersonWithVoice] = section.items.compactMap { if case .person(let person) = $0 { return person }; return nil }
            return PeopleListSection(id: section.id, title: section.title, items: sorted(people, by: sort).map(PeopleListItem.person))
        }
    }

    /// The group title over each section of the table. The named group keeps the name the list
    /// always gave it, Voices, because it holds the people with a confirmed voice.
    static func groupTitle(_ section: PeopleListSection) -> String {
        section.id == "unnamed" ? "Needs a name" : "Voices"
    }

    // MARK: - 4. CELL WORDS

    /// What a rename does, said where the name edits, since a new name reaches every meeting.
    static let renameNote = "Speaker names in every meeting follow the new name."

    /// What the Source column says.
    static func sourceLabel(_ source: MeetingPersonSource) -> String {
        switch source {
        case .contacts: return "Contacts"
        case .calendar: return "Calendar"
        case .local: return "Local"
        }
    }

    /// The Source chip of a person's row. The chip sits beside the email and says where that
    /// address came from, so a hand-set address reads Manual: it tells the reader no calendar
    /// sync will replace it, which Calendar or Local would not.
    static let manualSourceLabel = "Manual"

    static func sourceLabel(for person: PersonWithVoice) -> String {
        person.emailIsManual ? manualSourceLabel : sourceLabel(person.source)
    }

    /// The resting email cell and its placeholder while it edits.
    static let noEmailLabel = "No email"
    static let emailPlaceholder = "name@example.org"
    static let editEmailTitle = "Edit email"
    static let editEmailSubtitle = "Keeps the address separate from Contacts."

    /// Said under the address field of a person Contacts knows, where a typed address is easy to
    /// take for a change to the contact.
    static let contactsEmailNote = "Only this Mac uses the new address. Contacts stays unchanged. Clear the field to remove the override."

    static func emailNote(for person: PersonWithVoice, editing: Bool) -> String? {
        editing && person.namedByContacts ? contactsEmailNote : nil
    }

    /// A narrow table has no Email column, so the field takes its own line while it is edited.
    static func showsEmailLine(layout: TranscriberTableColumnLayout<PeopleSortKey>, editing: Bool) -> Bool {
        editing && !layout.shows(.email)
    }

    /// Where the email field, its correction and its note start. They stand under the Email column.
    /// A table without one starts them at the row's own edge, so the field spans the lit row and
    /// leaves no gap under the disclosure and the initials.
    static func emailLinesLeading(layout: TranscriberTableColumnLayout<PeopleSortKey>) -> CGFloat {
        guard layout.shows(.email) else { return 0 }
        return layout.columns.prefix { $0.key != .email }
            .reduce(CGFloat(0)) { $0 + (layout.width($1.key) ?? 0) + rem(TranscriberInlineTableMetrics.columnGap) }
    }

    /// Under a field whose value the store could not write. The text is fine, so Save stays live.
    static let saveFailedMessage = "Couldn't save on this Mac. Try Save again."
    static let emptyNameMessage = "A name can't be empty"

    /// The red edge belongs to a value that has to change, not to a save that can be tried again.
    static func marksField(_ message: String?) -> Bool {
        message != nil && message != saveFailedMessage
    }

    /// What saving a typed email does: nothing for the stored value, a clear for an empty field,
    /// a save for a well formed address, or the inline correction to show under the cell.
    enum EmailCommit: Equatable {
        case unchanged
        case save(String)
        case clear
        case invalid(String)
    }

    static func emailCommit(text: String, original: String) -> EmailCommit {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.lowercased() == original.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() { return .unchanged }
        if value.isEmpty { return .clear }
        guard MeetingPersonEmail.isValid(value) else { return .invalid(MeetingPersonEmail.formatMessage) }
        return .save(value.lowercased())
    }

    /// The Voice cell after the play button: "3 samples", or "No voice yet" for a person whose
    /// samples were all deleted.
    static func voiceLabel(_ samples: Int) -> String {
        samples == 0 ? "No voice yet" : PeopleListLogic.count(samples, "sample")
    }

    /// The Last met cell: "Today", or the day and short month, with the year when it is not this one.
    static func lastMetLabel(_ date: Date, now: Date = Date(), locale: Locale = .current,
                             timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        let style = Date.FormatStyle(locale: locale, timeZone: timeZone)
        if calendar.component(.year, from: date) == calendar.component(.year, from: now) {
            return date.formatted(style.day().month(.abbreviated))
        }
        return date.formatted(style.day().month(.abbreviated).year())
    }

    /// What VoiceOver reads for a person's row: every field in column order.
    static func accessibilityLabel(_ person: PersonWithVoice, now: Date = Date()) -> String {
        var parts = [person.displayName]
        if person.namedByContacts { parts.append("name from Contacts") }
        parts.append(person.email.map { "email \($0)" } ?? "no email")
        parts.append("source \(sourceLabel(for: person))")
        parts.append(PeopleListLogic.count(person.meetingCount, "meeting"))
        parts.append("last met \(lastMetLabel(person.lastMetAt, now: now))")
        parts.append(voiceLabel(person.sampleCount))
        return parts.joined(separator: ", ")
    }

    /// How an unnamed voice row draws at one column layout: the two-line name cell is always
    /// the speaker label plus meeting title, decorative bars follow the table's Voice form,
    /// and Play stays beside the name while a sample exists.
    struct UnnamedVoicePresentation: Equatable {
        let speakerLabel: String
        let meetingLine: String
        let showsMeetingLine: Bool
        let showsDecorativeBars: Bool
        let showsPlay: Bool
    }

    static func unnamedVoicePresentation(
        _ voice: UnnamedVoiceRow,
        layout: TranscriberTableColumnLayout<PeopleSortKey>
    ) -> UnnamedVoicePresentation {
        return UnnamedVoicePresentation(
            speakerLabel: voice.speakerLabel,
            meetingLine: voice.meetingTitle,
            showsMeetingLine: true,
            showsDecorativeBars: showsVoiceBars(layout: layout),
            showsPlay: layout.shows(.voice)
        )
    }

    /// What Rename does, or why it cannot: a name Contacts owns is set there.
    static let renameSubtitle = "Changes the local name on this Mac."
    static let contactsRenameSubtitle = "Contacts sets this name."

    static func renameSubtitle(for person: PersonWithVoice) -> String {
        person.namedByContacts ? contactsRenameSubtitle : renameSubtitle
    }

    /// The order of a person's row actions. The panel starts on the first one and gives it the
    /// Return cap, so it has to be what Return does on the row: the address of a person whose
    /// name Contacts owns, and Rename for everyone else.
    static func primaryFirst(_ actions: [TranscriberAction], for person: PersonWithVoice) -> [TranscriberAction] {
        guard person.namedByContacts,
              let index = actions.firstIndex(where: { $0.id == "edit-email" }) else { return actions }
        var ordered = actions
        ordered.insert(ordered.remove(at: index), at: 0)
        return ordered
    }

    /// Why Merge stays dimmed when no duplicate person shares a contact or email.
    static func mergeDisabledReason(candidateCount: Int) -> String? {
        candidateCount > 0 ? nil : "No matching duplicate found."
    }

    /// The separate destructive labels for a sample and for a voice. The sample row opens a page,
    /// so its caret says more follows and it takes no ellipsis.
    static let deleteSampleTitle = "Delete a sample"
    static let forgetVoiceTitle = "Forget voice…"

    /// The column a folded-out meeting date aligns under: Last met when the table shows it,
    /// otherwise the trailing edge.
    static func foldedMeetingDateColumn(layout: TranscriberTableColumnLayout<PeopleSortKey>) -> PeopleSortKey? {
        layout.shows(.lastMet) ? .lastMet : nil
    }

    /// Where the Last met column starts inside a row, measured from the row's first column, so a
    /// folded meeting's date starts at the same x as the person's Last met value. Measured from the
    /// leading edge, as the person row lays its columns out, so spare room after the last column
    /// never moves the date.
    static func foldedMeetingDateLeading(layout: TranscriberTableColumnLayout<PeopleSortKey>) -> CGFloat? {
        guard let column = foldedMeetingDateColumn(layout: layout) else { return nil }
        let order = layout.columns.map(\.key)
        guard let index = order.firstIndex(of: column) else { return nil }
        return order[..<index].reduce(0) { $0 + (layout.width($1) ?? 0) + rem(TranscriberInlineTableMetrics.columnGap) }
    }

    /// The name cell of a voice nobody named: "Who is Speaker 3?".
    static func unnamedTitle(_ voice: UnnamedVoiceRow) -> String {
        "Who is \(voice.speakerLabel)?"
    }

    static func unnamedAccessibilityLabel(_ voice: UnnamedVoiceRow, now: Date = Date()) -> String {
        "\(voice.speakerLabel), not named yet, heard in \(voice.meetingTitle), \(lastMetLabel(voice.createdAt, now: now))"
    }

    /// The action bar's normal count over everyone in the library.
    static func barDetail(people: Int, unnamed: Int) -> String {
        let count = PeopleListLogic.peopleCount(people)
        switch unnamed {
        case 0: return count
        case 1: return "\(count), 1 voice needs a name"
        default: return "\(count), \(unnamed) voices need a name"
        }
    }

    // MARK: - 5. FOLD OUT

    /// How many meetings fold out under a person before the show-more action.
    static let foldedMeetingLimit = 5
    /// How many more meetings each press of the show-more action folds out.
    static let foldedMeetingStep = 20

    /// The meetings shown under an open person and how many more there are.
    static func foldedMeetings(_ meetings: [PersonMeetingRow], total: Int,
                               limit: Int = foldedMeetingLimit) -> (shown: [PersonMeetingRow], more: Int) {
        let shown = Array(meetings.prefix(limit))
        return (shown, max(total - shown.count, 0))
    }

    /// "11 more meetings", the count the show-more action names in the date column.
    static func moreMeetingsLabel(_ count: Int) -> String {
        count == 1 ? "1 more meeting" : "\(count) more meetings"
    }

    /// The show-more action under the folded-out meetings: "Show 20 more", or the exact rest
    /// when fewer remain.
    static func showMoreLabel(remaining: Int) -> String {
        "Show \(min(foldedMeetingStep, max(remaining, 0))) more"
    }

    /// How many meetings fold out after one more press of the show-more action.
    static func nextFoldedLimit(current: Int) -> Int { current + foldedMeetingStep }

    // MARK: - 6. KEYS

    /// What a key does on the table.
    enum Outcome: Equatable {
        case moveUp, moveDown
        /// Return on a person: the name takes the caret, or the Contacts note shows for a locked name.
        case edit
        /// Return on an unnamed voice: its meeting opens, where the label is named.
        case openVoiceMeeting
        /// Space: the selected row's voice plays, or stops.
        case play
        case fold(open: Bool)
        case commitCell, escapeCell
        case clearQuery
        case toggleActions
        case itemMenu
        case action(TranscriberShortcut)
        case ignore
    }

    enum SelectedRow: Equatable {
        case person, voice, none
    }

    /// The table's keys, as Finder's list view uses them: Return edits the name, Space plays the
    /// voice as Quick Look would preview a file, and the right and left arrows fold a person's
    /// meetings out and in. While the name holds the keyboard, Return saves and Escape reverts.
    static func outcome(for command: TranscriberListCommand, cellFocused: Bool, selected: SelectedRow,
                        hasQuery: Bool, hasRows: Bool) -> Outcome {
        if cellFocused {
            switch command {
            case .activate: return .commitCell
            case .escape: return .escapeCell
            case .shortcut(let shortcut) where shortcut == PeopleShortcuts.actions: return .toggleActions
            default: return .ignore
            }
        }
        switch command {
        case .moveUp: return hasRows ? .moveUp : .ignore
        case .moveDown: return hasRows ? .moveDown : .ignore
        case .activate:
            switch selected {
            case .person: return .edit
            case .voice: return .openVoiceMeeting
            case .none: return .ignore
            }
        case .escape:
            return hasQuery ? .clearQuery : .ignore
        case .itemMenu:
            return hasRows ? .itemMenu : .ignore
        case .shortcut(let shortcut):
            if shortcut == PeopleShortcuts.play { return selected == .none ? .ignore : .play }
            if shortcut == .rightArrow { return selected == .person ? .fold(open: true) : .ignore }
            if shortcut == .leftArrow { return selected == .person ? .fold(open: false) : .ignore }
            if shortcut == PeopleShortcuts.actions { return .toggleActions }
            return .action(shortcut)
        }
    }

    static func playbackHint(available: Bool, playing: Bool, query: String, editing: Bool) -> String? {
        guard available, takesBareKeys(query: query, cellFocused: editing) else { return nil }
        return playing ? "Stop" : "Play"
    }

    /// Space plays only while the search field is empty, so a name with a space in it can still
    /// be typed, and the arrows fold only then, so they still move the caret in a query.
    static func takesBareKeys(query: String, cellFocused: Bool) -> Bool {
        query.isEmpty && !cellFocused
    }
}

/// The measured cells of the People table, kept until the rows, the open edit, the day, the zoom
/// or the font change. A window resize changes none of them, so each step shares the new table
/// width out over the cells already measured instead of setting every cell of every row in type
/// again. The day is part of the key because a Last met label reads "Today" only on its day.
@MainActor
final class PeopleTableWidthMemory {
    private struct Key: Equatable {
        let items: [PeopleListItem]
        let editingPersonID: String?
        let editingText: String?
        let factor: CGFloat
        let day: Date
        let font: String
    }

    private var key: Key?
    private var kept: PeopleTable.Measurements?
    /// How often the cells were measured. A resize that changes no row measures nothing new.
    private(set) var measurementsMade = 0

    func layout(for items: [PeopleListItem], tableWidth: CGFloat, scale: CGFloat,
                factor: CGFloat = TranscriberTheme.zoom.factor, now: Date = Date(),
                editingEmail: (personID: String, text: String)? = nil) -> TranscriberTableColumnLayout<PeopleSortKey> {
        let next = Key(items: items, editingPersonID: editingEmail?.personID, editingText: editingEmail?.text,
                       factor: factor, day: Calendar.current.startOfDay(for: now), font: AppFonts.family)
        let measurements: PeopleTable.Measurements
        if next == key, let existing = kept {
            measurements = existing
        } else {
            measurements = PeopleTable.measure(for: items, editingEmail: editingEmail)
            key = next
            kept = measurements
            measurementsMade += 1
        }
        return PeopleTable.layout(measurements: measurements, tableWidth: tableWidth, scale: scale)
    }
}
