// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Context Rail
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The right rail of a finished meeting page: People with talk time, Chapters in playback order
// and the other meetings in the same folder. The model is pure and read-only, derived from the
// meeting's speakers, notes markers and folder siblings, so the rail adds no stored fields.
import Foundation
import SwiftUI

// MARK: - 1. CONTEXT RAIL MODEL

struct ContextRailModel: Equatable {
    struct Person: Identifiable, Equatable {
        let name: String
        let seconds: TimeInterval

        var id: String { name }

        var timeLabel: String {
            ContextRailModel.clockLabel(seconds: seconds, padMinutes: true)
        }
    }

    struct Chapter: Identifiable, Equatable {
        let title: String
        let seconds: TimeInterval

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

    var folderTitle: String? = nil
    var people: [Person] = []
    var chapters: [Chapter] = []
    var related: [Related] = []
    var relatedFallback = false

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
        people.sorted { left, right in
            if left.seconds != right.seconds { return left.seconds > right.seconds }
            return left.name.localizedCaseInsensitiveCompare(right.name) == .orderedAscending
        }
    }

    var relatedTitle: String {
        guard let folderTitle, !folderTitle.isEmpty else { return "Related meetings" }
        return "In \(folderTitle)"
    }

    var showsFolderLink: Bool {
        folderTitle?.isEmpty == false && !related.isEmpty
    }

    var isEmpty: Bool {
        people.isEmpty && chapters.isEmpty && related.isEmpty
    }

    static func activeChapterID(in chapters: [Chapter], at seconds: TimeInterval) -> Chapter.ID? {
        guard seconds >= 0 else { return nil }
        return chapters.last { $0.seconds <= seconds }?.id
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
    static func clockSeconds(_ token: String) -> TimeInterval? {
        let parts = token.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2 || parts.count == 3 else { return nil }
        var values: [Int] = []
        for part in parts {
            guard part.count <= 2, part.allSatisfy(\.isNumber), let value = Int(part) else { return nil }
            values.append(value)
        }
        if values.count == 2 {
            guard values[1] < 60 else { return nil }
            return TimeInterval(values[0] * 60 + values[1])
        }
        guard values[1] < 60, values[2] < 60 else { return nil }
        return TimeInterval(values[0] * 3600 + values[1] * 60 + values[2])
    }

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
        let minutes = max(Int((seconds / 60).rounded()), 0)
        if minutes >= 60 {
            let hours = minutes / 60
            let rest = minutes % 60
            return rest == 0 ? "\(hours)h" : "\(hours)h \(rest)m"
        }
        return "\(minutes)m"
    }

    static func parseStart(_ raw: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: raw) { return date }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: raw)
    }

    /// Builds the related rows from stored sibling meetings, keeping at most two and filling the
    /// folder-relative date and duration labels.
    static func relatedRows(
        from siblings: [(meetingID: Int64, title: String, startTime: String, durationSeconds: Double)],
        calendar: Calendar = .current
    ) -> [Related] {
        siblings.prefix(2).map { sibling in
            Related(meetingID: sibling.meetingID, title: sibling.title,
                    whenLabel: relativeDayLabel(for: sibling.startTime, calendar: calendar),
                    durationLabel: durationLabel(seconds: sibling.durationSeconds))
        }
    }
}

// MARK: - 3. CONTEXT RAIL VIEW

struct TranscriberContextRail: View {
    let model: ContextRailModel
    var activeChapterID: ContextRailModel.Chapter.ID? = nil
    var onSeekChapter: (ContextRailModel.Chapter) -> Void = { _ in }
    var onOpenRelated: (ContextRailModel.Related) -> Void = { _ in }
    var onOpenFolder: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: rem(MeetingPageMetrics.railSectionSpacing)) {
            if !model.people.isEmpty { peopleSection }
            if !model.chapters.isEmpty { chaptersSection }
            if !model.related.isEmpty { relatedSection }
        }
        .padding(.horizontal, rem(MeetingPageMetrics.railPaddingHorizontal))
        .padding(.vertical, rem(MeetingPageMetrics.railPaddingVertical))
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

    // MARK: - People

    private var peopleSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("People")
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railHeadingSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: 0)
                if model.hasTalkTime {
                    Text("Talk time")
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
            }
            .padding(.bottom, rem(MeetingPageMetrics.railHeadingGap))
            ForEach(model.peopleSortedByTalkTime) { person in
                personRow(person)
            }
        }
    }

    private func personRow(_ person: ContextRailModel.Person) -> some View {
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
            Text(person.timeLabel)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.railTalkTimeSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        }
        .frame(height: rem(MeetingPageMetrics.railPersonRowHeight))
        .accessibilityElement(children: .combine)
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
            HStack(alignment: .firstTextBaseline) {
                Text("Chapters")
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railHeadingSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: 0)
                Text("\(model.chapters.count)")
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            .padding(.bottom, rem(MeetingPageMetrics.railHeadingGap))
            ForEach(model.chapters) { chapter in
                chapterRow(chapter)
            }
        }
    }

    private func chapterRow(_ chapter: ContextRailModel.Chapter) -> some View {
        let isActive = chapter.id == activeChapterID
        return Button {
            onSeekChapter(chapter)
        } label: {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.play, size: rem(MeetingPageMetrics.railChapterGlyphSize), weight: .state)
                    .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary)
                Text(chapter.title)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railChapterNameSize))
                    .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: TranscriberTheme.spacing8)
                Text(chapter.timeLabel)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(isActive ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
            }
            .padding(.horizontal, rem(MeetingPageMetrics.railChapterPaddingX))
            .frame(height: rem(MeetingPageMetrics.railChapterRowHeight))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isActive ? TranscriberTheme.backgroundRaised : Color.clear,
                        in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet))
        .help("Seek to \(chapter.timeLabel) \(chapter.title)")
        .accessibilityLabel("\(chapter.title), \(chapter.timeLabel)")
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: - In folder

    private var relatedSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(model.relatedTitle)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.railHeadingSize, weight: .semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Spacer(minLength: 0)
                if model.showsFolderLink, let onOpenFolder {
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
            .padding(.bottom, rem(MeetingPageMetrics.railHeadingGap))
            ForEach(model.related) { related in
                TranscriberListRow(
                    icon: .symbol("waveform"),
                    title: related.title,
                    accessories: [.text(related.whenLabel), .text(related.durationLabel)],
                    titleInk: TranscriberTheme.textPrimary,
                    isSelected: false,
                    accessibilityHint: "Open meeting",
                    onSelect: { onOpenRelated(related) },
                    onActivate: { onOpenRelated(related) }
                )
                .frame(minHeight: rem(MeetingPageMetrics.railRelatedRowHeight))
            }
        }
    }
}
