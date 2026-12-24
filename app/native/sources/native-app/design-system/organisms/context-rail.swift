// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Context Rail
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The right rail of a finished meeting page: People with talk time, Chapters in playback order,
// the meetings with the same people and the other meetings in the folder. The model is pure and
// read-only, derived from the meeting's speakers, notes markers and siblings, so the rail adds no
// stored fields.
import Foundation
import SwiftUI
import TranscriberCore

// MARK: - 1. CONTEXT RAIL MODEL

struct ContextRailModel: Equatable {
    struct Person: Identifiable, Equatable {
        let name: String
        let seconds: TimeInterval
        /// The stored transcript label behind the name, so an unnamed speaker can be named here.
        var label: String? = nil

        var id: String { name }

        /// False while the row still shows the numbered label of an unknown voice.
        var isNamed: Bool { !SpeakerNameLayer.isGenericSpeakerLabel(name) }

        var timeLabel: String {
            ContextRailModel.clockLabel(seconds: seconds, padMinutes: true)
        }
    }

    struct Chapter: Identifiable, Equatable {
        let title: String
        let seconds: TimeInterval
        /// Where the chapter begins in the recording, when its time is one on the clock.
        var place: TimeInterval? = nil

        var id: String { "\(Int(seconds))|\(title)" }

        var timeLabel: String {
            ContextRailModel.clockLabel(seconds: seconds, padMinutes: true)
        }
    }

    struct Related: Identifiable, Equatable {
        let meetingID: Int64
        let title: String
        let whenLabel: String
        let durationLabel: String

        var id: Int64 { meetingID }
    }

    /// A titled run of other meetings, the way the rail and the narrow page's menu list them.
    struct RelatedGroup: Identifiable, Equatable {
        enum Kind: Equatable, Sendable { case people, folder }

        let kind: Kind
        let title: String
        let rows: [Related]

        var id: String { kind == .people ? "people" : "folder" }
    }

    /// One stored meeting before its labels are made.
    typealias Sibling = (meetingID: Int64, title: String, startTime: String, durationSeconds: Double)

    /// The rows shown at first, and how many more each Show more adds.
    static let relatedFirstPage = 5
    static let relatedPageStep = 10

    var folderTitle: String? = nil
    var people: [Person] = []
    var chapters: [Chapter] = []
    /// The other meetings of the folder that share nobody with this one, newest first.
    var related: [Related] = []
    /// The meetings that share a person with this one, newest first.
    var shared: [Related] = []

    /// The longest talk time, or zero when the meeting stored no speaker durations.
    var longestTalkSeconds: TimeInterval {
        people.map(\.seconds).max() ?? 0
    }

    var hasTalkTime: Bool { longestTalkSeconds > 0 }

    /// The share of the longest talk time for the meter, or nil when no durations exist, so the
    /// meter hides instead of drawing an empty bar.
    func talkFraction(for person: Person) -> CGFloat? {
        guard longestTalkSeconds > 0 else { return nil }
        let fraction = person.seconds / longestTalkSeconds
        return CGFloat(min(max(fraction, 0), 1))
    }

    var peopleSortedByTalkTime: [Person] {
        // Without a measured voice the order of the transcript says more than the alphabet.
        guard hasTalkTime else { return people }
        return people.sorted { left, right in
            if left.seconds != right.seconds { return left.seconds > right.seconds }
            return left.name.localizedCaseInsensitiveCompare(right.name) == .orderedAscending
        }
    }

    static let sharedTitle = "With the same people"

    var relatedTitle: String {
        guard let folderTitle, !folderTitle.isEmpty else { return "Related meetings" }
        return "In \(folderTitle)"
    }

    var relatedCount: Int { shared.count + related.count }

    /// The groups inside one limit: the shared people come first and the folder fills what is
    /// left. The folder keeps its heading without rows, because the heading opens the folder.
    func relatedGroups(limit: Int) -> [RelatedGroup] {
        let first = Array(shared.prefix(max(limit, 0)))
        var groups: [RelatedGroup] = []
        if !first.isEmpty { groups.append(RelatedGroup(kind: .people, title: Self.sharedTitle, rows: first)) }
        if !related.isEmpty {
            groups.append(RelatedGroup(kind: .folder, title: relatedTitle,
                                       rows: Array(related.prefix(max(limit - first.count, 0)))))
        }
        return groups
    }

    var showsFolderLink: Bool {
        folderTitle?.isEmpty == false && !related.isEmpty
    }

    var isEmpty: Bool {
        people.isEmpty && chapters.isEmpty && relatedCount == 0
    }

    static func activeChapterID(in chapters: [Chapter], at seconds: TimeInterval) -> Chapter.ID? {
        guard seconds >= 0 else { return nil }
        return chapters.last { ($0.place ?? $0.seconds) <= seconds }?.id
    }

    // MARK: - 2. DERIVATION

    /// Groups the stored speaker durations by the name each speaker shows under, drops speakers
    /// with no positive duration from the meter, and sorts the rows by talk time descending.
    static func people(from durations: [(name: String, seconds: TimeInterval)]) -> [Person] {
        var totals: [String: TimeInterval] = [:]
        for entry in durations {
            let name = entry.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { continue }
            totals[name, default: 0] += max(entry.seconds, 0)
        }
        return totals.map { Person(name: $0.key, seconds: $0.value) }
            .sorted { left, right in
                if left.seconds != right.seconds { return left.seconds > right.seconds }
                return left.name.localizedCaseInsensitiveCompare(right.name) == .orderedAscending
            }
    }

    /// The people of a meeting whose voices were not measured: every speaker of the transcript in
    /// the order they first talk, without a time. A label that covers a group names nobody.
    static func people(fromSpeakers labels: [String], names: [String: String]) -> [Person] {
        let groups: Set<String> = ["others", "multiple speakers", "unknown speaker"]
        var seen = Set<String>()
        return labels.compactMap { label in
            guard names[label] != nil || !groups.contains(label.lowercased()) else { return nil }
            let name = names[label] ?? label
            return seen.insert(name).inserted ? Person(name: name, seconds: 0, label: label) : nil
        }
    }

    /// Chapters come from source-time marker lines in the notes: a line that starts with a
    /// `mm:ss` clock time and a title, with or without a heading marker. The reading surface
    /// hides these lines, so the rail is the one place the outline appears. Lines inside a code
    /// fence never count.
    static func chapters(fromNotes notes: String) -> [Chapter] {
        var found: [Chapter] = []
        var inFence = false
        for rawLine in notes.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("```") || line.hasPrefix("~~~") {
                inFence.toggle()
                continue
            }
            guard !inFence, !line.isEmpty, let marker = chapter(inLine: line) else { continue }
            found.append(marker)
        }
        return found.sorted { $0.seconds < $1.seconds }
    }

    static func chapter(inLine line: String) -> Chapter? {
        var body = line.trimmingCharacters(in: .whitespaces)
        while body.hasPrefix("#") { body = String(body.dropFirst()) }
        body = body.trimmingCharacters(in: .whitespaces)
        guard let space = body.firstIndex(where: { $0 == " " || $0 == "\t" }) else { return nil }
        let token = String(body[..<space])
        guard let seconds = clockSeconds(token) else { return nil }
        let title = body[space...].trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return nil }
        return Chapter(title: title, seconds: seconds)
    }

    /// Seconds for a `mm:ss` or `hh:mm:ss` clock token, or nil when the token is not one.
    static func clockSeconds(_ token: String) -> TimeInterval? { NotesClock.seconds(token) }

    /// `mm:ss` with either field padded to two digits, or `h:mm:ss` past an hour.
    static func clockLabel(seconds: TimeInterval, padMinutes: Bool = false) -> String {
        let total = max(Int(seconds.rounded()), 0)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return padMinutes ? String(format: "%02d:%02d", minutes, secs) : String(format: "%d:%02d", minutes, secs)
    }

    /// The folder-relative day label a related meeting row shows, such as `Tue 7`.
    static func relativeDayLabel(for rawStart: String, calendar: Calendar = .current) -> String {
        guard let date = parseStart(rawStart) else { return "" }
        let parts = calendar.dateComponents([.weekday, .day], from: date)
        let names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let weekday = parts.weekday.map { names[($0 - 1) % 7] } ?? ""
        guard let day = parts.day else { return weekday }
        return weekday.isEmpty ? "\(day)" : "\(weekday) \(day)"
    }

    static func durationLabel(seconds: Double) -> String {
        MeetingsListFormatting.recordingLength(seconds) ?? ""
    }

    static func parseStart(_ raw: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: raw) { return date }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: raw)
    }

    /// Builds the related rows from stored sibling meetings with their date and duration labels.
    /// How many show is the caller's choice.
    static func relatedRows(from siblings: [Sibling], calendar: Calendar = .current) -> [Related] {
        siblings.map { sibling in
            Related(meetingID: sibling.meetingID, title: sibling.title,
                    whenLabel: relativeDayLabel(for: sibling.startTime, calendar: calendar),
                    durationLabel: sibling.durationSeconds > 0 ? durationLabel(seconds: sibling.durationSeconds) : "")
        }
    }

    /// The two groups of other meetings without doubles and without the open meeting. A meeting
    /// in the folder that also shares a person stands with the people.
    static func relatedRows(
        shared: [Sibling], folder: [Sibling], openMeetingID: Int64, calendar: Calendar = .current
    ) -> (shared: [Related], folder: [Related]) {
        var seen: Set<Int64> = [openMeetingID]
        let people = shared.filter { seen.insert($0.meetingID).inserted }
        let siblings = folder.filter { seen.insert($0.meetingID).inserted }
        return (relatedRows(from: people, calendar: calendar), relatedRows(from: siblings, calendar: calendar))
    }
}

// MARK: - 3. CONTEXT RAIL VIEW

struct TranscriberContextRail: View {
    let model: ContextRailModel
    var activeChapterID: ContextRailModel.Chapter.ID? = nil
    /// False when there is no recording to play: the chapters keep their titles and times, without
    /// the play triangle.
    var playsChapters = true
    var onSeekChapter: (ContextRailModel.Chapter) -> Void = { _ in }
    var onOpenRelated: (ContextRailModel.Related) -> Void = { _ in }
    var onOpenFolder: (() -> Void)? = nil
    /// The person card and commands of a named row, or nil when the page knows nobody by that name.
    var personLink: (ContextRailModel.Person) -> TranscriberPersonLink? = { _ in nil }
    /// The speaker picker of an unnamed row, empty when the page cannot name it.
    var speakerSections: (ContextRailModel.Person) -> [TranscriberActionSection] = { _ in [] }
    @State private var relatedLimit = ContextRailModel.relatedFirstPage

    var body: some View {
        // The window cuts a long rail, so it rests on whole rows and says that more follow.
        SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                            cue: .words(leadingInset: rem(MeetingPageMetrics.railPaddingHorizontal)),
                            keepsSystemScroller: true) {
            VStack(alignment: .leading, spacing: rem(MeetingPageMetrics.railSectionSpacing)) {
                if !model.people.isEmpty { peopleSection }
                if !model.chapters.isEmpty {
                    if !model.people.isEmpty { sectionRule }
                    chaptersSection
                }
                if model.relatedCount > 0 {
                    if !model.people.isEmpty || !model.chapters.isEmpty { sectionRule }
                    relatedSection
                }
            }
            .padding(.horizontal, rem(MeetingPageMetrics.railPaddingHorizontal))
            .padding(.vertical, rem(MeetingPageMetrics.railPaddingVertical))
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onChange(of: model.shared + model.related) { _, _ in relatedLimit = ContextRailModel.relatedFirstPage }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(width: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Meeting context")
    }

    /// Between two parts of the rail, as wide as the plates of its rows.
    private var sectionRule: some View {
        TranscriberDivider(tone: .list)
            .padding(.horizontal, -rem(MeetingPageMetrics.railPlateOutset))
            .accessibilityHidden(true)
    }

    /// The one heading line of every part, with its figure or its way on centred at the end.
    private func heading<Accessory: View>(_ title: String, @ViewBuilder accessory: () -> Accessory) -> some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
            Text(title)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.railHeadingSize, weight: .semibold))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .truncationMode(.tail)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            accessory()
        }
        .frame(height: rem(MeetingPageMetrics.railHeadingHeight))
    }

    // MARK: - People

    private var peopleSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            heading("People") {
                if model.hasTalkTime {
                    Text("Talk time")
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
            }
            .padding(.bottom, rem(MeetingPageMetrics.railHeadingGap))
            // A heading leaves with its first row, so none stands alone over "More below".
            .modifier(SidebarWholeRow(room: rem(MeetingPageMetrics.railPersonRowHeight)))
            ForEach(model.peopleSortedByTalkTime) { person in
                personRow(person)
                    .padding(.horizontal, -rem(MeetingPageMetrics.railPlateOutset))
                    .modifier(SidebarWholeRow())
            }
        }
    }

    /// A named person opens the person card and an unnamed speaker opens the speaker picker. A row
    /// with neither stays plain text.
    @ViewBuilder
    private func personRow(_ person: ContextRailModel.Person) -> some View {
        if person.isNamed, let link = personLink(person) {
            TranscriberMenuTrigger(itemID: "rail.person.\(person.id)", title: person.name, sections: link.actions,
                                   width: MeetingPageMetrics.personCardWidth, header: AnyView(link.card()),
                                   help: "Show \(person.name)", variant: .list, kind: .quiet) {
                personLabel(person)
            }
            .accessibilityValue(model.hasTalkTime ? person.timeLabel : "")
        } else if !person.isNamed, !speakerSections(person).isEmpty {
            TranscriberMenuTrigger(itemID: "rail.speaker.\(person.id)", title: "Who is \(person.name)?",
                                   sections: speakerSections(person), keepsSectionTitles: true,
                                   placeholder: "Search people…", queryLabel: "Search people",
                                   emptyMessage: "No matching people",
                                   help: "Choose who \(person.name) is", kind: .quiet) {
                personLabel(person)
            }
            .accessibilityValue(model.hasTalkTime ? person.timeLabel : "")
        } else {
            personLabel(person)
                .accessibilityElement(children: .combine)
        }
    }

    private func personLabel(_ person: ContextRailModel.Person) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberAvatar(name: person.name, size: MeetingPageMetrics.railPersonAvatarSize,
                         fontSize: MeetingPageMetrics.railPersonAvatarFontSize)
            Text(person.name)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.railPersonNameSize))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
            Spacer(minLength: TranscriberTheme.spacing8)
            if let fraction = model.talkFraction(for: person) {
                talkMeter(fraction)
            }
            if model.hasTalkTime {
                Text(person.timeLabel)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railTalkTimeSize, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, rem(MeetingPageMetrics.railPlateOutset))
        .frame(height: rem(MeetingPageMetrics.railPersonRowHeight))
        .contentShape(Rectangle())
    }

    private func talkMeter(_ fraction: CGFloat) -> some View {
        let width = MeetingPageMetrics.railTalkMeterWidth
        let filled = max(width * fraction, fraction > 0 ? MeetingPageMetrics.railTalkMeterHeight : 0)
        return ZStack(alignment: .leading) {
            Capsule()
                .fill(TranscriberTheme.surfacePrimary)
            Capsule()
                .fill(TranscriberTheme.accentText)
                .frame(width: rem(filled))
        }
        .frame(width: rem(width), height: rem(MeetingPageMetrics.railTalkMeterHeight))
        .accessibilityHidden(true)
    }

    // MARK: - Chapters

    private var chaptersSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            heading("Chapters") {
                Text("\(model.chapters.count)")
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            .padding(.bottom, rem(MeetingPageMetrics.railHeadingGap))
            .modifier(SidebarWholeRow(room: rem(MeetingPageMetrics.railChapterRowHeight)))
            ForEach(model.chapters) { chapter in
                chapterRow(chapter)
                    .padding(.horizontal, -rem(MeetingPageMetrics.railPlateOutset))
                    .modifier(SidebarWholeRow())
            }
        }
    }

    private func chapterRow(_ chapter: ContextRailModel.Chapter) -> some View {
        let isActive = chapter.id == activeChapterID
        return Button {
            onSeekChapter(chapter)
        } label: {
            HStack(spacing: TranscriberTheme.spacing10) {
                // The wave marks the chapter at the playhead, as the time of a playing turn does.
                Group {
                    if playsChapters {
                        TranscriberIcon(isActive ? .waveform : .play, size: rem(MeetingPageMetrics.railChapterGlyphSize),
                                        weight: isActive ? .line : .state)
                    } else {
                        // The box stays, so the titles keep their left line.
                        Color.clear.frame(height: rem(MeetingPageMetrics.railChapterGlyphSize))
                    }
                }
                .frame(width: rem(MeetingPageMetrics.railGlyphBox))
                .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                Text(chapter.title)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railChapterNameSize))
                    .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: TranscriberTheme.spacing8)
                // The time stays without a recording: it still says where in the meeting the chapter was.
                Text(chapter.timeLabel)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
            }
            .padding(.horizontal, rem(MeetingPageMetrics.railPlateOutset))
            .frame(height: rem(MeetingPageMetrics.railChapterRowHeight))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isActive ? TranscriberTheme.backgroundRaised : Color.clear,
                        in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help(playsChapters ? "Seek to \(chapter.timeLabel) \(chapter.title)" : "Show \(chapter.title) in the transcript")
        .accessibilityLabel("\(chapter.title), \(chapter.timeLabel)")
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: - Other meetings

    private var relatedSection: some View {
        VStack(alignment: .leading, spacing: rem(MeetingPageMetrics.railSectionSpacing)) {
            ForEach(model.relatedGroups(limit: relatedLimit)) { relatedGroup($0) }
            if model.relatedCount > relatedLimit {
                Button { relatedLimit += ContextRailModel.relatedPageStep } label: {
                    TranscriberButtonLabel("Show more", size: .compact)
                }
                .buttonStyle(.transcriber(.quiet, size: .compact))
                .help("Show more related meetings")
                .modifier(SidebarWholeRow())
            }
        }
    }

    private func relatedGroup(_ group: ContextRailModel.RelatedGroup) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            heading(group.title) {
                if group.kind == .folder, model.showsFolderLink, let onOpenFolder {
                    Button(action: onOpenFolder) {
                        TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                            .frame(width: TranscriberTheme.spacing24, height: TranscriberTheme.spacing24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.transcriber(.quiet))
                    .help("Open \(model.folderTitle ?? "folder")")
                    .accessibilityLabel("Open \(model.folderTitle ?? "folder")")
                }
            }
            .padding(.bottom, group.rows.isEmpty ? 0 : rem(MeetingPageMetrics.railHeadingGap))
            .modifier(SidebarWholeRow(room: group.rows.isEmpty ? 0 : rem(MeetingPageMetrics.railRelatedRowHeight)))
            ForEach(group.rows) { related in
                TranscriberListRow(
                    icon: .symbol("waveform"),
                    title: related.title,
                    accessories: [related.whenLabel, related.durationLabel].filter { !$0.isEmpty }.map { .text($0) },
                    titleInk: TranscriberTheme.textPrimary,
                    isSelected: false,
                    accessibilityHint: "Open meeting",
                    horizontalInset: MeetingPageMetrics.railPlateOutset,
                    onSelect: { onOpenRelated(related) },
                    onActivate: { onOpenRelated(related) }
                )
                .frame(minHeight: rem(MeetingPageMetrics.railRelatedRowHeight))
                .padding(.horizontal, -rem(MeetingPageMetrics.railPlateOutset))
                .modifier(SidebarWholeRow())
            }
        }
    }
}
