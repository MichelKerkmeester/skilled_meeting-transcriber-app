// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Today Overview
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The band at the top of the Meetings list: every meeting of the current local day as a small
// card in time order (recorded, live and coming up), a count line and a thin day line.
// MARK: - 1. IMPORTS
import AppKit
import EventKit
import SwiftUI
import TranscriberCore

// MARK: - 2. MODEL
enum TodayCardID: Hashable {
    case meeting(Int64)
    case event(String)
}

struct TodayCard: Identifiable, Equatable {
    enum Kind: Equatable {
        case recorded(MeetingStatus)
        case live
        case upcoming
    }

    let id: TodayCardID
    let kind: Kind
    let title: String
    let start: Date
    /// The start and the length of the recording, without its pauses. The day line reads `lineEnd`.
    let end: Date
    /// Where a recorded meeting ends on the clock, which its pauses move past `end`. The gap before a
    /// resumed session is no part of it, because other meetings can lie in there.
    var clockEnd: Date? = nil
    /// The calendar event behind an upcoming card, for its join and folder actions.
    var event: UnifiedCalendarEvent? = nil
    /// A recorded meeting brought in from an audio file, which the list marks with its own icon.
    var isAudioImport = false
    /// The length a recording without an end has saved, which its card reads while nothing runs
    /// it. Its `end` is the present moment, so it cannot tell that length.
    var storedLength: TimeInterval = 0

    /// Where the mark on the day line ends.
    var lineEnd: Date { max(end, clockEnd ?? end) }

    var statusLabel: String {
        switch kind {
        case .live: return "Recording"
        case .upcoming: return "Coming up"
        case .recorded(let status): return TodayOverviewLogic.statusLabel(for: status)
        }
    }
}

/// Where one card sits on the day line, as fractions of the drawn window.
struct TodaySpan: Equatable {
    let id: TodayCardID
    let start: Double
    let end: Double
    let kind: TodayCard.Kind
}

/// The next meeting after today, in two parts, so a tight header can cut the name and keep the time.
struct TodayNextLine: Equatable {
    static let prefix = "Next: "

    let title: String
    /// The day and time with the comma that joins them to the name, such as ", tomorrow 9:30".
    let time: String

    var words: String { Self.prefix + title }
    var line: String { words + time }
}

struct TodayOverview: Equatable {
    let day: Date
    let cards: [TodayCard]
    let recordedCount: Int
    let liveCount: Int
    let upcomingCount: Int
    let windowStart: Date
    let windowEnd: Date
    let nowFraction: Double
    let spans: [TodaySpan]
    /// The next calendar event after today, named when nothing more is coming up today.
    let next: TodayNextLine?

    var nextLine: String? { next?.line }

    var isEmpty: Bool { cards.isEmpty }

    var countLine: String {
        TodayOverviewLogic.countLine(recorded: recordedCount, live: liveCount, upcoming: upcomingCount)
    }

    var emptyLine: String { "Nothing today yet" }

    /// What the header says beside the date, in parts, so a tight header can let them leave whole
    /// one by one from the trailing end. Without a readable calendar an empty day only means that
    /// nothing was recorded, so the line claims no more than that.
    func statusParts(calendar access: CalendarAccessSnapshot?, interrupted: Int = 0) -> [String] {
        guard isEmpty else {
            return TodayOverviewLogic.countParts(recorded: recordedCount, live: liveCount - interrupted,
                                                 upcoming: upcomingCount, interrupted: interrupted)
        }
        return [access?.readable == false ? "Nothing recorded today" : emptyLine]
    }

    /// What the header says beside the date, as one line.
    func statusLine(calendar access: CalendarAccessSnapshot?, interrupted: Int = 0) -> String {
        statusParts(calendar: access, interrupted: interrupted).joined(separator: " · ")
    }

    /// What follows once no event is left today: the next one of the coming days, or that there
    /// is none, which only a readable calendar can tell.
    func closingLine(calendar access: CalendarAccessSnapshot?) -> String? {
        guard upcomingCount == 0 else { return nil }
        if let nextLine { return nextLine }
        return access?.readable == true && !isEmpty ? "No more meetings today" : nil
    }
}

// MARK: - 3. LOGIC
/// What the last calendar read could reach.
struct CalendarAccessSnapshot: Equatable, Sendable {
    var status: EKAuthorizationStatus
    /// A connected account answered, so its events arrive without any access from macOS.
    var accountReadable: Bool

    var readable: Bool { accountReadable || status == .fullAccess || status == .authorized }

    /// The row of the Today band while no calendar can be read: what is missing and the one
    /// button that mends it.
    var notice: CalendarAccessNotice? {
        guard !readable else { return nil }
        switch status {
        case .notDetermined:
            return CalendarAccessNotice(message: "Calendar access has not been given", action: "Allow access")
        case .writeOnly:
            return CalendarAccessNotice(message: "Calendar access only allows adding events", action: "Open System Settings")
        default:
            return CalendarAccessNotice(message: "Calendar access is off", action: "Open System Settings")
        }
    }
}

struct CalendarAccessNotice: Equatable {
    let message: String
    let action: String
}

/// How much room the Today band takes. A window that shows few rows, as at 150 percent zoom,
/// gets one row of cards with the finished group in the header, so the list keeps most of it.
enum TodayBandLayout {
    static let compactHeightThreshold: CGFloat = 620

    static func isCompact(height: CGFloat, factor: CGFloat) -> Bool {
        height < TranscriberMetrics(factor: factor).rem(compactHeightThreshold)
    }

    /// The page height from which two rows of cards still leave the list more than half of it.
    static let secondRowHeightThreshold: CGFloat = 860

    static func holdsSecondRow(height: CGFloat, factor: CGFloat) -> Bool {
        height >= TranscriberMetrics(factor: factor).rem(secondRowHeightThreshold)
    }

    /// What the list under the band keeps, in unzoomed points: its top room, a day head, one whole
    /// two-line row and the cue band.
    static let listLeastHeight: CGFloat = 8 + 30 + TranscriberListMetrics.avatarRowHeight + 24

    /// The height of the open finished rows with `room` for them: all of them where they fit, else
    /// as many whole rows as stand over the cue band, and never less than one.
    static func finishedRowsHeight(content: CGFloat, room: CGFloat, row: CGFloat, gap: CGFloat,
                                   cue: CGFloat) -> CGFloat {
        guard content > room + 0.5 else { return content }
        let rows = max(((room - cue + gap) / (row + gap)).rounded(.down), 1)
        return rows * (row + gap) - gap + cue
    }

    static func finishedRowLimit(isCompact: Bool) -> Int {
        isCompact ? 2 : TodayFinishedGroupLogic.expandedRowLimit
    }

    /// Whether the cards stand in one row that scrolls sideways: a third row of cards would push
    /// the list away, a second one does so on a page without the height for it, and the compact
    /// band has room for one row only, with cards of one width.
    static func usesStrip(cards: Int, columns: Int, isCompact: Bool, holdsSecondRow: Bool = true) -> Bool {
        isCompact || cards > (holdsSecondRow ? 2 : 1) * max(1, columns)
    }
}

/// The arithmetic of the card row that scrolls sideways: whole cards of one width, one gap apart.
enum TodayStripLogic {
    /// How many whole cards share the row. A quiet day keeps at least `slots` places, so one
    /// meeting does not stretch edge to edge, unless `places` gives the empty ones away. An
    /// unmeasured row takes one card per card.
    static func slots(viewport: CGFloat, cards: Int, minimum: CGFloat, gap: CGFloat, slots: Int,
                      factor: CGFloat) -> Int {
        TranscriberFluidLength.columns(width: viewport, column: minimum, gap: gap,
                                       limit: max(cards, slots), factor: factor)
    }

    /// The places the row is shared among: `slots`, or one for each card once places stand empty
    /// and a title would be cut in its `share`, which is a length as drawn.
    static func places(slots: Int, titles: [String], share: CGFloat, factor: CGFloat) -> Int {
        guard share > 0, !titles.isEmpty, titles.count < slots else { return slots }
        let metrics = TranscriberMetrics(factor: factor)
        let isCut = titles.contains { metrics.rem(cardWidth(holding: $0)) > share }
        return isCut ? titles.count : slots
    }

    /// The card width that holds `title` whole, in plain points: the title in the card's medium
    /// caption and the card's two side insets. The zoom only multiplies it, so one row gets one
    /// answer at every step.
    static func cardWidth(holding title: String) -> CGFloat {
        TodayHeaderLogic.textWidth(title, size: 12, weight: .medium) + 2 * TranscriberTheme.fixed.spacing12
    }

    /// The equal share of the row each of `shown` cards takes, in points as drawn. It rounds down,
    /// so the next card never shows a sliver at the far edge.
    static func cardWidth(viewport: CGFloat, shown: Int, gap: CGFloat) -> CGFloat {
        guard shown > 0 else { return 0 }
        return max(0, ((viewport - CGFloat(shown - 1) * gap) / CGFloat(shown)).rounded(.down))
    }

    /// The card at the leading edge that shows `target` whole among `shown`. The row stays where
    /// it is while the card is already in view and otherwise moves as little as it can.
    static func lead(showing target: Int, current: Int, shown: Int, cards: Int) -> Int {
        let last = max(0, cards - shown)
        let kept = min(last, max(0, current))
        if target < kept { return max(0, target) }
        if target >= kept + shown { return min(last, target - shown + 1) }
        return kept
    }

    static func contentWidth(cards: Int, card: CGFloat, spacing: CGFloat) -> CGFloat {
        CGFloat(cards) * card + CGFloat(max(0, cards - 1)) * spacing
    }

    static func hidesBefore(offset: CGFloat) -> Bool { offset > 0.5 }

    /// Nothing counts as hidden before the row has been measured.
    static func hidesAfter(offset: CGFloat, viewport: CGFloat, content: CGFloat) -> Bool {
        viewport > 0 && content - offset - viewport > 0.5
    }

    /// The card an arrow brings to the leading edge: one page of whole cards further or back.
    static func target(offset: CGFloat, stride: CGFloat, shown: Int, cards: Int, forward: Bool) -> Int {
        guard cards > 0, stride > 0 else { return 0 }
        let position = offset / stride
        let page = max(1, shown)
        let index = forward ? Int((position + 0.01).rounded(.down)) + page
            : Int((position - 0.01).rounded(.up)) - page
        return min(max(0, cards - page), max(0, index))
    }
}

/// The scroll state of the card row a fixture render settles, counted in cards: the card at the
/// leading edge and the most cards the row shows. The band turns the counts into points with its
/// measured stride, so the reading follows the zoom exactly once and one declaration serves both
/// zooms.
struct TodayStripRenderState: Equatable {
    var leadingCard: Int
    var visibleCards: Int
}

/// One way the last line of the recording card stands.
struct TodayLiveFooterForm: Hashable {
    var showsBadge = true
    var showsStopLabel = true
    var showsShortcut = false
}

enum TodayCardFooterLogic {
    /// The forms of the recording card's last line, the card taking the first that fits. The badge
    /// leaves first, because the time line already says live, then Stop loses its word, and the key
    /// cap stays to the last. A paused card keeps its badge, the one word on it that says Paused,
    /// and its key cap leaves before the word Stop does.
    static func liveForms(isPaused: Bool) -> [TodayLiveFooterForm] {
        let full = TodayLiveFooterForm(showsShortcut: true)
        if isPaused {
            return [full, TodayLiveFooterForm(), TodayLiveFooterForm(showsStopLabel: false, showsShortcut: true),
                    TodayLiveFooterForm(showsStopLabel: false)]
        }
        return [
            full,
            TodayLiveFooterForm(showsBadge: false, showsShortcut: true),
            TodayLiveFooterForm(showsBadge: false, showsStopLabel: false, showsShortcut: true),
            TodayLiveFooterForm(showsBadge: false, showsStopLabel: false),
        ]
    }
}

/// The width each one-row form of the band header needs, in plain points. Text measured as drawn
/// rounds to whole points at each size, so a near fit went one way at 100 percent and the other
/// at 150. The forms ask for these widths instead, which the zoom only multiplies.
enum TodayHeaderLogic {
    /// The gap between two words or two controls of the header.
    static let spacing: CGFloat = 10
    /// The least gap between the words and the controls, which the hint's own inset widens to
    /// the gap between two words.
    static let wordsGap: CGFloat = 6
    static let disclosureIconBox: CGFloat = 15

    /// How the date reads: the weekday and month in full, both shortened, or not at all.
    enum DateForm: Hashable {
        case full, short, none
    }

    /// What the next-meeting key draws as: the cap with its words, the bare cap, or nothing.
    /// The key itself works in every form.
    enum Hint: Hashable {
        case words, cap, none
    }

    /// One one-row form of the header: how the date reads, how many parts of the count line
    /// stay from the leading end, what the next-meeting hint draws and whether the name of the next
    /// meeting is cut.
    struct Form: Hashable {
        let date: DateForm
        let parts: Int
        let hint: Hint
        var shortensTitle = false
    }

    /// The one-row forms, widest first. The next-meeting hint is an action to click, so it stays as
    /// long as it can: the date shortens for it, then its words leave and the bare cap stands, and
    /// then the count line loses its parts from the trailing end. Only a header without any count
    /// drops the hint, and the date leaves last, because it stands nowhere else.
    ///
    /// The line that names the next meeting is no part to drop, since that meeting stands nowhere
    /// else. The counts leave before it, then its name is cut while the time stays whole, and where
    /// even that does not fit beside the date the header takes a second line. It only stands while
    /// nothing more is coming today, so there is no hint to weigh against it.
    static func forms(parts: Int, namesNext: Bool = false) -> [Form] {
        let counts = stride(from: parts, through: 0, by: -1)
        if namesNext {
            return counts.map { Form(date: .full, parts: $0, hint: .none) }
                + [Form(date: .full, parts: 0, hint: .none, shortensTitle: true)]
        }
        return counts.flatMap { [Form(date: .full, parts: $0, hint: .words),
                                 Form(date: .short, parts: $0, hint: .words),
                                 Form(date: .short, parts: $0, hint: .cap)] }
            + [Form(date: .short, parts: 0, hint: .none),
               Form(date: .none, parts: 0, hint: .cap)]
    }

    /// What stands before the name of the next meeting: the counts that are left.
    static func nextLead(_ parts: [String]) -> String {
        parts.isEmpty ? "" : parts.joined(separator: " · ") + " · "
    }

    static func rowWidth(date: String?, parts: [String], finished: String?, showsArrows: Bool,
                         shortcut: String?, hintWords: String?, showsFold: Bool,
                         next: TodayNextLine? = nil, shortensTitle: Bool = false) -> CGFloat {
        var words = [textWidth("Today", size: 14, weight: .semibold)]
        if let date { words.append(textWidth(date, size: 12)) }
        if let next {
            var name = textWidth(nextLead(parts) + next.words, size: 12)
            // A cut name still keeps enough of itself to say which meeting it is.
            if shortensTitle {
                name = min(name, textWidth(TodayNextLine.prefix, size: 12) + TranscriberListMetrics.leastTitleWidth)
            }
            words.append(name + textWidth(next.time, size: 12))
        } else if !parts.isEmpty {
            words.append(textWidth(parts.joined(separator: " · "), size: 12))
        }

        var controls: [CGFloat] = []
        let control = TranscriberBrowserMetrics.control
        if let finished {
            // Its side insets, the chevron's box and the label.
            controls.append(2 * 4 + disclosureIconBox + spacing + textWidth(finished, size: 12, weight: .medium))
        }
        if showsArrows { controls.append(2 * control) }
        if let shortcut {
            let cap = max(TranscriberKeyCap.Metrics.inlineMinWidth, textWidth(shortcut, size: 11, weight: .medium) + 2 * 5)
            let label = hintWords.map { 6 + textWidth($0, size: 12) } ?? 0
            controls.append(2 * 4 + cap + label)
        }
        if showsFold { controls.append(control) }

        return row(words) + wordsGap + row(controls)
    }

    private static func row(_ widths: [CGFloat]) -> CGFloat {
        widths.reduce(0, +) + CGFloat(max(0, widths.count - 1)) * spacing
    }

    fileprivate static func textWidth(_ text: String, size: CGFloat, weight: NSFont.Weight = .regular) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: AppFonts.font(size: size, weight: weight)]).width.rounded(.up)
    }
}

/// The running length the recording card shows.
enum TodayLiveClockLogic {
    /// The recorded time the sidebar's clock reads, so a pause or a late start never leaves one
    /// recording with two lengths. The time since the start stands in only where no recorded time
    /// is published, and not for a paused recording, whose length has stopped.
    static func clock(recorded: MeetingRecordedTime?, start: Date, now: Date, isPaused: Bool) -> String? {
        if let recorded { return recorded.clock(at: now) }
        guard !isPaused else { return nil }
        return MeetingsListFormatting.liveClock(now.timeIntervalSince(start)) ?? "00:00"
    }
}

/// The width of one mark on the day line.
enum TodayDayLineLogic {
    /// Where a card's mark ends, as a share of the drawn window. A recording without a running
    /// capture ends at the length it saved, so its mark stops there and runs under nothing later.
    /// The card that actually records keeps the span the overview gave it, which runs to now.
    static func endFraction(for card: TodayCard, recordingID: Int64?, spanEnd: Double,
                            windowStart: Date, windowEnd: Date) -> Double {
        guard TodayOverviewLogic.isInterrupted(card, recordingID: recordingID) else { return spanEnd }
        let length = windowEnd.timeIntervalSince(windowStart)
        guard length > 0 else { return spanEnd }
        let end = card.start.addingTimeInterval(card.storedLength)
        return min(1, max(0, end.timeIntervalSince(windowStart) / length))
    }

    /// A mark that runs into the next one stops a gap short of it, so two meetings that touch do
    /// not draw as one long bar. Meetings that overlap by more keep their length.
    static func markWidth(x: CGFloat, end: CGFloat, nextX: CGFloat?, minimum: CGFloat, gap: CGFloat) -> CGFloat {
        let width = max(minimum, end - x)
        guard let nextX, nextX > x + gap, end - nextX < gap, x + width > nextX - gap else { return width }
        return nextX - x - gap
    }
}

enum TodayOverviewLogic {
    /// A live recording older than this is a leftover, not a meeting of today.
    static let liveHorizon: TimeInterval = 24 * 3_600

    static func overview(
        meetings: [MeetingRecord],
        upcoming: [UnifiedCalendarEvent],
        knownAs names: [String: Set<String>] = [:],
        now: Date,
        calendar: Calendar,
        isStarting: Bool = false
    ) -> TodayOverview {
        let day = calendar.startOfDay(for: now)
        var cards: [TodayCard] = []
        var todaysMeetings: [MeetingRecord] = []

        for meeting in meetings {
            guard let start = MeetingBrowserLogic.parseDate(meeting.startTime) else { continue }
            if meeting.status == .recording {
                // Nothing is live before the first sound. The start notice above the band says so,
                // and the meeting still counts, so its calendar event does not ask to be joined again.
                if isStarting { todaysMeetings.append(meeting); continue }
                // A recording runs until it stops, so it counts as today while it is live.
                guard start <= now, now.timeIntervalSince(start) < liveHorizon else { continue }
                cards.append(TodayCard(id: .meeting(meeting.id), kind: .live, title: meeting.title,
                                       start: start, end: max(now, start),
                                       storedLength: max(0, meeting.durationSeconds)))
                todaysMeetings.append(meeting)
                continue
            }
            guard calendar.isDate(start, inSameDayAs: now) else { continue }
            cards.append(TodayCard(id: .meeting(meeting.id), kind: .recorded(meeting.status), title: meeting.title,
                                   start: start, end: start.addingTimeInterval(max(0, meeting.durationSeconds)),
                                   clockEnd: meeting.pauses.clockEnd(recorded: max(0, meeting.durationSeconds), from: start),
                                   isAudioImport: meeting.source == .audioImport))
            todaysMeetings.append(meeting)
        }

        let allNames = names.values.reduce(into: Set(upcoming.map(CalendarAnswers.key))) { $0.formUnion($1) }
        for event in upcoming where !event.isAllDay
            && calendar.isDate(event.startDate, inSameDayAs: now)
            && event.endDate > now
            && !todaysMeetings.contains(where: {
                // A calendar event someone already recorded or noted shows once, as its meeting.
                CalendarMeetings.isStored($0, for: event, knownAs: names[CalendarAnswers.key(event)] ?? [],
                                          among: allNames, at: now, calendar: calendar)
            }) {
            cards.append(TodayCard(id: .event(event.id), kind: .upcoming, title: event.title,
                                   start: event.startDate, end: event.endDate, event: event))
        }

        cards.sort { lhs, rhs in
            if lhs.start != rhs.start { return lhs.start < rhs.start }
            return order(lhs.id) < order(rhs.id)
        }

        let recorded = cards.filter { if case .recorded = $0.kind { return true }; return false }.count
        let live = cards.filter { $0.kind == .live }.count
        let coming = cards.filter { $0.kind == .upcoming }.count
        let window = dayWindow(cards: cards, now: now, day: day, calendar: calendar)
        let length = max(1, window.end.timeIntervalSince(window.start))
        func fraction(_ date: Date) -> Double {
            min(1, max(0, date.timeIntervalSince(window.start) / length))
        }
        let spans = cards.map { card in
            TodaySpan(id: card.id, start: fraction(card.start), end: fraction(card.lineEnd), kind: card.kind)
        }
        let next = coming == 0 ? nextEventLine(upcoming: upcoming, now: now, calendar: calendar) : nil

        return TodayOverview(
            day: day, cards: cards, recordedCount: recorded, liveCount: live, upcomingCount: coming,
            windowStart: window.start, windowEnd: window.end, nowFraction: fraction(now),
            spans: spans, next: next
        )
    }

    /// The parts of the count line, leaving out the parts that are zero.
    static func countParts(recorded: Int, live: Int, upcoming: Int, interrupted: Int = 0) -> [String] {
        var parts: [String] = []
        if recorded > 0 { parts.append("\(recorded) recorded") }
        if live > 0 { parts.append("\(live) live") }
        if interrupted > 0 { parts.append("\(interrupted) interrupted") }
        if upcoming > 0 { parts.append("\(upcoming) coming up") }
        return parts.isEmpty ? ["No meetings"] : parts
    }

    /// "3 recorded · 1 live · 1 coming up", leaving out the parts that are zero.
    static func countLine(recorded: Int, live: Int, upcoming: Int, interrupted: Int = 0) -> String {
        countParts(recorded: recorded, live: live, upcoming: upcoming, interrupted: interrupted)
            .joined(separator: " · ")
    }

    /// A recording without an end: its stored state says recording, and no capture runs for it.
    static func isInterrupted(_ card: TodayCard, recordingID: Int64?) -> Bool {
        card.kind == .live && card.id != recordingID.map(TodayCardID.meeting)
    }

    static func statusLabel(for status: MeetingStatus) -> String {
        switch status {
        case .completed: return "Notes ready"
        case .processing: return "Processing"
        case .recording: return "Recording"
        case .noteOnly: return "Note"
        case .failed: return "Failed"
        }
    }

    /// The hours the day line draws: the working day from 8:00 to 18:00, widened to whole hours
    /// so every card and the current time fit.
    static func dayWindow(cards: [TodayCard], now: Date, day: Date, calendar: Calendar) -> (start: Date, end: Date) {
        let defaultStart = calendar.date(bySettingHour: 8, minute: 0, second: 0, of: day) ?? day
        let defaultEnd = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day) ?? day.addingTimeInterval(18 * 3_600)
        let earliest = ([defaultStart, now] + cards.map(\.start)).min() ?? defaultStart
        let latest = ([defaultEnd, now] + cards.map(\.lineEnd)).max() ?? defaultEnd
        let startHour = calendar.dateInterval(of: .hour, for: earliest)?.start ?? earliest
        var endHour = calendar.dateInterval(of: .hour, for: latest)?.start ?? latest
        if endHour < latest { endHour = endHour.addingTimeInterval(3_600) }
        let dayStart = calendar.startOfDay(for: now)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400)
        return (max(startHour, dayStart), min(max(endHour, startHour.addingTimeInterval(3_600)), dayEnd))
    }

    /// "Next: Title, tomorrow 09:00" for the first event after today, or nil when there is none.
    static func nextEventLine(upcoming: [UnifiedCalendarEvent], now: Date, calendar: Calendar) -> TodayNextLine? {
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else { return nil }
        guard let next = upcoming
            .filter({ !$0.isAllDay && $0.startDate >= tomorrow })
            .min(by: { $0.startDate < $1.startDate }) else { return nil }
        let time = next.startDate.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(next.startDate, inSameDayAs: tomorrow) {
            return TodayNextLine(title: next.title, time: ", tomorrow \(time)")
        }
        let date = next.startDate.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        return TodayNextLine(title: next.title, time: ", \(date) \(time)")
    }

    private static func order(_ id: TodayCardID) -> String {
        switch id {
        case .meeting(let value): return "0-\(value)"
        case .event(let value): return "1-\(value)"
        }
    }
}

/// What an upcoming card offers on Return. With no recording running it is the join default
/// action from Settings. While a recording runs or starts no second one can begin, so the card
/// keeps the part of that default that does not record: a join default still opens the call
/// (Join only), and a transcribe-only default adds the event to the meetings instead.
enum TodayEventPrimary: Equatable {
    case join(MeetingJoinDefaultAction)
    case addToMeetings

    var label: String {
        switch self {
        case .join(let action): return action.buttonLabel
        case .addToMeetings: return "Add to meetings"
        }
    }

    static func resolve(
        hasMeetingURL: Bool,
        joinDefault: MeetingJoinDefaultAction,
        isRecordingBusy: Bool
    ) -> TodayEventPrimary {
        guard hasMeetingURL else { return .addToMeetings }
        let armed = joinDefault.resolved(hasJoinAndRecord: true, hasJoinOnly: true)
        guard isRecordingBusy else { return .join(armed) }
        switch armed {
        case .joinAndRecord, .joinOnly: return .join(.joinOnly)
        case .recordOnly: return .addToMeetings
        }
    }

    /// The other join actions the action panel lists beside the primary one. While a recording
    /// runs only Join only can start, so nothing that records is offered.
    static func alternatives(
        hasMeetingURL: Bool,
        joinDefault: MeetingJoinDefaultAction,
        isRecordingBusy: Bool
    ) -> [MeetingJoinDefaultAction] {
        guard hasMeetingURL else { return [] }
        let primary = resolve(hasMeetingURL: true, joinDefault: joinDefault, isRecordingBusy: isRecordingBusy)
        let candidates: [MeetingJoinDefaultAction] = isRecordingBusy
            ? [.joinOnly]
            : joinDefault.availableAlternatives(hasJoinAndRecord: true, hasJoinOnly: true)
        return candidates.filter { primary != .join($0) }
    }
}

// MARK: - 4. ENVIRONMENT
private struct MeetingsTodayNowKey: EnvironmentKey {
    static let defaultValue: Date? = nil
}

private struct MeetingsTodayFinishedExpandedKey: EnvironmentKey {
    static let defaultValue: Bool? = nil
}

private struct MeetingsTodayStripRenderKey: EnvironmentKey {
    static let defaultValue: TodayStripRenderState? = nil
}

extension EnvironmentValues {
    /// A fixed moment for the Today band and the day headers. Nil follows the clock; the
    /// screenshot reference sets it so its invented meetings fall on the drawn day.
    var meetingsTodayNow: Date? {
        get { self[MeetingsTodayNowKey.self] }
        set { self[MeetingsTodayNowKey.self] = newValue }
    }

    /// Whether the finished group draws open for a fixture render. Nil leaves the local
    /// expansion state in charge, as the app runs; the app never sets it.
    var meetingsTodayFinishedExpanded: Bool? {
        get { self[MeetingsTodayFinishedExpandedKey.self] }
        set { self[MeetingsTodayFinishedExpandedKey.self] = newValue }
    }

    /// The settled scroll state of the card row for a fixture render, in cards. Nil leaves the
    /// live scroll geometry in charge, as the app runs; the app never sets it.
    var meetingsTodayStripRender: TodayStripRenderState? {
        get { self[MeetingsTodayStripRenderKey.self] }
        set { self[MeetingsTodayStripRenderKey.self] = newValue }
    }
}

// MARK: - 5. BAND
/// The Today band, the full-width header of the Meetings list. Cards are clickable and keyboard
/// reachable: the band is the first section of the list selection, so the owner passes the
/// selected card and handles activation.
struct TodayOverviewBand: View {
    let overview: TodayOverview
    let now: Date
    let selection: TodayCardID?
    /// The meeting that really records. A live card with another id shows a Stop that is off.
    let recordingID: Int64?
    /// Whether that recording is paused, and the recorded time its clock reads.
    var isPaused = false
    var recordedTime: MeetingRecordedTime? = nil
    /// How many cards share one row at most: as many as fit the band, never more than the day has.
    var columns: Int = TodayOverviewBand.maximumColumns
    let rowAction: (TodayCard) -> TodayCardRowAction?
    /// Whether Command-T joins the next meeting now, or only selects a card.
    var joinsNext = false
    /// What Command-T runs, for a click on its hint. Nil leaves the hint as words.
    var onNextMeeting: (() -> Void)? = nil
    /// Whether the finished meetings are open below the active cards.
    var isFinishedExpanded = false
    /// Whether the disclosure itself is the selected keyboard stop.
    var isFinishedDisclosureSelected = false
    /// How an upcoming or live card records, with a switch in flight disabling its control.
    /// Nil leaves the card without the control, as a recorded meeting has.
    var captureMode: (TodayCard) -> TodayCardCaptureMode? = { _ in nil }
    var onSetCaptureMode: (TodayCard, MeetingCaptureMode) -> Void = { _, _ in }
    var menuSections: (TodayCard) -> [TranscriberActionSection] = { _ in [] }
    var onMenuSelect: (TodayCard) -> Void = { _ in }
    var onMenuClose: () -> Void = {}
    /// One row of cards and the finished group in the header, for a window with little height.
    var isCompact = false
    /// Whether the page is high enough for two rows of cards.
    var holdsSecondRow = true
    /// Folded, the band is the Up next line, or its header when no event is coming today.
    var isFolded = false
    var onToggleFold: (() -> Void)? = nil
    var upNext: AnyView? = nil
    var calendarAccess: CalendarAccessSnapshot? = nil
    var accessNotice: CalendarAccessNotice? = nil
    var onGrantAccess: () -> Void = {}
    var onDismissAccess: () -> Void = {}
    let onSelect: (TodayCardID) -> Void
    let onActivate: (TodayCardID) -> Void
    let onRunRowAction: (TodayCard, TodayCardRowAction) -> Void
    let onToggleFinished: () -> Void
    /// The most the band may take in points as drawn, so the list under it keeps its least height.
    /// Nil leaves the band at its own height.
    var maximumHeight: CGFloat? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The whole band, the finished rows as drawn and as long as they are. What the band takes
    /// beside the rows is the difference of the first two.
    @State private var bandHeight: CGFloat = 0
    @State private var finishedShownHeight: CGFloat = 0
    @State private var finishedContentHeight: CGFloat = 0
    /// How far the card row has been scrolled and how much of it shows.
    @State private var stripOffset: CGFloat = 0
    @State private var stripViewport: CGFloat = 0
    /// How wide the cards that stand without scrolling have their row.
    @State private var gridWidth: CGFloat = 0
    /// The card an arrow asked the row to bring to its leading edge.
    @State private var stripRequest: Int?
    @Environment(\.meetingsTodayStripRender) private var stripRenderPreset
    /// The scroll readings the fades and the arrows draw from: the fixture's settled state when
    /// one stands, otherwise the live scroll geometry. The counts turn into points with the same
    /// stride the arrows step by, so the reading scales with the zoom exactly once.
    private var settledStripOffset: CGFloat {
        guard let preset = stripRenderPreset else { return stripOffset }
        return CGFloat(preset.leadingCard) * stripStride
    }
    private var settledStripViewport: CGFloat {
        guard let preset = stripRenderPreset else { return stripViewport }
        return CGFloat(min(preset.visibleCards, stripShown)) * stripStride
    }
    /// How many whole cards the row shows at its measured width.
    private var stripShown: Int {
        let slots = TodayStripLogic.slots(viewport: stripViewport, cards: finishedGroup.active.count,
                                          minimum: Self.stripCardMinimumWidth, gap: TranscriberTheme.fixed.spacing8,
                                          slots: Self.minimumColumns, factor: TranscriberTheme.zoom.factor)
        return places(slots: slots, width: stripViewport, cards: finishedGroup.active)
    }
    /// Cards of one row share one width. Empty places give their room to them once a title would
    /// be cut, and each card still stops at its widest.
    private func places(slots: Int, width: CGFloat, cards: [TodayCard]) -> Int {
        let share = TodayStripLogic.cardWidth(viewport: width, shown: slots, gap: TranscriberTheme.spacing8)
        return TodayStripLogic.places(slots: slots, titles: cards.map(\.title),
                                      share: min(share, rem(Self.cardMaximumWidth)),
                                      factor: TranscriberTheme.zoom.factor)
    }
    private var stripCardSide: CGFloat {
        guard stripViewport > 0 else { return rem(Self.stripCardMinimumWidth) }
        return min(TodayStripLogic.cardWidth(viewport: stripViewport, shown: stripShown, gap: TranscriberTheme.spacing8),
                   rem(Self.cardMaximumWidth))
    }
    private var stripStride: CGFloat { stripCardSide + TranscriberTheme.spacing8 }

    private var finishedGroup: TodayFinishedGroup {
        TodayFinishedGroupLogic.group(overview, rowLimit: TodayBandLayout.finishedRowLimit(isCompact: isCompact))
    }

    /// An empty day has nothing to fold away.
    private var foldsAway: Bool { isFolded && !overview.isEmpty }

    /// Whether the band draws its cards and ends on the day line.
    private var showsDayLine: Bool { !overview.isEmpty && !foldsAway }

    /// The compact band and a day with nothing but finished meetings keep the disclosure in the
    /// header, so the day line follows at once.
    private var disclosureInHeader: Bool { isCompact || finishedGroup.active.isEmpty }

    private var interruptedCount: Int {
        overview.cards.filter { TodayOverviewLogic.isInterrupted($0, recordingID: recordingID) }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? TranscriberTheme.spacing2 : TranscriberTheme.spacing6) {
            if foldsAway, let upNext {
                upNext.environment(\.todayFoldControl, onToggleFold == nil ? nil : AnyView(foldButton))
            } else {
                header
            }
            if let accessNotice {
                TranscriberNotice(presentation: .bar, message: accessNotice.message, symbol: "calendar",
                                  actionTitle: accessNotice.action, action: onGrantAccess,
                                  dismissHelp: "Hide. Settings, Meetings turns it back on",
                                  onDismiss: onDismissAccess)
            }
            if showsDayLine {
                if !finishedGroup.active.isEmpty {
                    cards(finishedGroup.active)
                }
                if finishedGroup.showsDisclosure && (!disclosureInHeader || isFinishedExpanded) {
                    finishedSection
                }
                TodayDayLine(overview: overview, recordingID: recordingID, onPick: pickFromDayLine)
                    .padding(.top, MeetingsTodayOverviewMetrics.dayLineInset)
                    .padding(.bottom, MeetingsTodayOverviewMetrics.dayLineInset)
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.top, isCompact ? TranscriberTheme.spacing4 : TranscriberTheme.spacing12)
        // The day line brings its own air under the track. A band that ends on the header keeps
        // the same room below as above.
        .padding(.bottom, showsDayLine ? TranscriberTheme.spacing2
            : isCompact ? TranscriberTheme.spacing4 : TranscriberTheme.spacing12)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bandHeight = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Today")
    }

    /// The header gives up its parts in one order, each part whole: the date shortens, the hint of the
    /// next meeting keeps its cap without its words, the counts leave from the trailing end, and only
    /// then the hint and the date go. The Finished disclosure, the arrows and the fold caret
    /// stay whole, and no word is cut mid-word, except the name of a next meeting on a later day,
    /// which ends in an ellipsis so that its time stays. Each form asks for the width
    /// `TodayHeaderLogic` gives it, so one pane width picks one form at every zoom.
    private var header: some View {
        let parts = headerParts
        let next = overview.next
        return ViewThatFits(in: .horizontal) {
            ForEach(TodayHeaderLogic.forms(parts: parts.count, namesNext: next != nil), id: \.self) { form in
                headerRow(parts: Array(parts.prefix(form.parts)), date: form.date, hint: form.hint,
                          next: next, shortensTitle: form.shortensTitle)
            }
            twoLineHeader(parts: parts, next: next)
        }
        .frame(minHeight: rem(TranscriberBrowserMetrics.control))
    }

    /// The header of a page too narrow for one row: the name with the date, what still fits of the
    /// count and the fold caret, then the Finished disclosure, the next meeting of a later day, the
    /// arrows and the Command-T cap. No control runs past the page.
    private func twoLineHeader(parts: [String], next: TodayNextLine?) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            HStack(spacing: MeetingsTodayOverviewMetrics.headerSpacing) {
                ViewThatFits(in: .horizontal) {
                    headerText(parts, date: .full)
                    headerText(Array(parts.prefix(1)), date: .full)
                    headerText([], date: .full)
                    headerText(Array(parts.prefix(1)), date: .none)
                    headerText([], date: .none)
                }
                Spacer(minLength: 0)
                if !overview.isEmpty { foldButton }
            }
            if !overview.isEmpty || next != nil {
                HStack(spacing: MeetingsTodayOverviewMetrics.headerSpacing) {
                    if disclosureInHeader && !foldsAway && finishedGroup.showsDisclosure { finishedDisclosure }
                    if let next {
                        nextMeetingLine([], next, shortensTitle: true)
                            .layoutPriority(1)
                    }
                    Spacer(minLength: 0)
                    if !foldsAway { stripArrows }
                    // The hint keeps its words while the row under the name has room for them.
                    ViewThatFits(in: .horizontal) {
                        nextMeetingHint(showsWords: true)
                        nextMeetingHint(showsWords: false)
                    }
                }
            }
        }
    }

    /// The parts that may leave: the counts, then the word that nothing more is coming, so the
    /// trailing end leaves first. A named next meeting is not among them.
    private var headerParts: [String] {
        var parts = overview.statusParts(calendar: calendarAccess, interrupted: interruptedCount)
        if overview.next == nil, let closing = overview.closingLine(calendar: calendarAccess) { parts.append(closing) }
        return parts
    }

    private func dayText(_ form: TodayHeaderLogic.DateForm) -> String? {
        switch form {
        case .full: overview.day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        case .short: overview.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        case .none: nil
        }
    }

    private func headerRow(parts: [String], date: TodayHeaderLogic.DateForm, hint: TodayHeaderLogic.Hint,
                           next: TodayNextLine?, shortensTitle: Bool) -> some View {
        let showsControls = !overview.isEmpty
        let showsFinished = showsControls && disclosureInHeader && !foldsAway && finishedGroup.showsDisclosure
        let showsHint = showsControls && hint != .none
            && TodayFinishedGroupLogic.showsNextMeetingHint(upcomingCount: overview.upcomingCount)
        let width = TodayHeaderLogic.rowWidth(
            date: dayText(date), parts: parts,
            finished: showsFinished ? finishedGroup.disclosureLabel : nil,
            showsArrows: showsControls && !foldsAway && showsStripArrows,
            shortcut: showsHint ? MeetingsBottomEdge.todayShortcut.label : nil,
            hintWords: showsHint && hint == .words
                ? TodayFinishedGroupLogic.commandTitle(joins: joinsNext).lowercased() : nil,
            showsFold: showsControls && onToggleFold != nil,
            next: next, shortensTitle: shortensTitle)
        return HStack(spacing: 0) {
            headerText(parts, date: date, next: next, shortensTitle: shortensTitle)
                .layoutPriority(1)
            Spacer(minLength: rem(TodayHeaderLogic.wordsGap))
            if showsControls {
                HStack(spacing: MeetingsTodayOverviewMetrics.headerSpacing) {
                    if showsFinished { finishedDisclosure }
                    if !foldsAway { stripArrows }
                    if hint != .none { nextMeetingHint(showsWords: hint == .words) }
                    foldButton
                }
            }
        }
        .frame(idealWidth: rem(width), maxWidth: .infinity, alignment: .leading)
    }

    private func headerText(_ parts: [String], date: TodayHeaderLogic.DateForm, next: TodayNextLine? = nil,
                            shortensTitle: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MeetingsTodayOverviewMetrics.headerSpacing) {
            Text("Today")
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .fixedSize()
            if let day = dayText(date) {
                Text(day)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityLabel(dayText(.full) ?? day)
            }
            if let next {
                nextMeetingLine(parts, next, shortensTitle: shortensTitle)
            } else if !parts.isEmpty {
                Text(parts.joined(separator: " · "))
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    /// The next meeting after the counts, as one line to read and to hear. Only the name gives way,
    /// with its tail, so the day and the time always read whole.
    private func nextMeetingLine(_ parts: [String], _ next: TodayNextLine, shortensTitle: Bool) -> some View {
        let lead = TodayHeaderLogic.nextLead(parts)
        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(lead + next.words)
                .lineLimit(1)
                .truncationMode(.tail)
                .fixedSize(horizontal: !shortensTitle, vertical: false)
            Text(next.time)
                .fixedSize(horizontal: true, vertical: false)
        }
        .font(TranscriberTheme.caption())
        .foregroundStyle(TranscriberTheme.textSecondary)
        .help(next.line)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(lead + next.line)
    }

    @ViewBuilder
    private func nextMeetingHint(showsWords: Bool) -> some View {
        if TodayFinishedGroupLogic.showsNextMeetingHint(upcomingCount: overview.upcomingCount) {
            nextMeetingControl(showsWords: showsWords)
        }
    }

    @ViewBuilder
    private func nextMeetingControl(showsWords: Bool) -> some View {
        let title = TodayFinishedGroupLogic.commandTitle(joins: joinsNext)
        let content = HStack(spacing: TranscriberTheme.spacing6) {
            TranscriberShortcutHint(shortcut: MeetingsBottomEdge.todayShortcut)
            if showsWords {
                Text(title.lowercased())
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
            }
        }
        if let onNextMeeting {
            Button(action: onNextMeeting) {
                content
                    .padding(.horizontal, TranscriberTheme.spacing4)
                    .frame(height: rem(TranscriberBrowserMetrics.control))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.cornerSmall)))
            .fixedSize()
            .help(title)
            .accessibilityLabel(title.lowercased())
        } else {
            content
                .fixedSize()
                .help(title)
        }
    }

    /// Whether the card row hides cards on either side.
    private var stripHides: (before: Bool, after: Bool) {
        let content = TodayStripLogic.contentWidth(cards: finishedGroup.active.count, card: stripCardSide,
                                                   spacing: TranscriberTheme.spacing8)
        return (TodayStripLogic.hidesBefore(offset: settledStripOffset),
                TodayStripLogic.hidesAfter(offset: settledStripOffset, viewport: settledStripViewport, content: content))
    }

    private var showsStripArrows: Bool {
        TodayBandLayout.usesStrip(cards: finishedGroup.active.count, columns: min(columns, Self.maximumColumns),
                                  isCompact: isCompact, holdsSecondRow: holdsSecondRow)
            && (stripHides.before || stripHides.after)
    }

    /// The two ways along the card row by click, while part of it is out of sight.
    @ViewBuilder
    private var stripArrows: some View {
        if showsStripArrows {
            let hidden = stripHides
            HStack(spacing: 0) {
                stripArrow(.caretLeft, title: "Earlier cards", isEnabled: hidden.before, forward: false)
                stripArrow(.caretRight, title: "Later cards", isEnabled: hidden.after, forward: true)
            }
        }
    }

    private func stripArrow(_ icon: TranscriberPhosphorName, title: String, isEnabled: Bool, forward: Bool) -> some View {
        Button {
            stripRequest = TodayStripLogic.target(
                offset: settledStripOffset, stride: stripStride, shown: stripShown,
                cards: finishedGroup.active.count, forward: forward)
        } label: {
            TranscriberIcon(icon, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(isEnabled ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                .frame(width: rem(TranscriberBrowserMetrics.control), height: rem(TranscriberBrowserMetrics.control))
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.cornerSmall), disabledPlate: false))
        .disabled(!isEnabled)
        .help(title)
        .accessibilityLabel(title)
    }

    /// The soft edge of the card row on each side that hides cards: a fade from the page ground to
    /// clear, laid over the viewport. The leading fade is as wide as the card's side inset, so it
    /// ends where the resting card's text starts, and the trailing fade keeps 24 points. The row
    /// rests on whole cards, so the fade is the sign that more follow. Only the sides that hide
    /// cards draw it, from the live scroll geometry, and it takes no clicks.
    private func stripFade(cards: Int) -> some View {
        let content = TodayStripLogic.contentWidth(cards: cards, card: stripCardSide,
                                                   spacing: TranscriberTheme.spacing8)
        let before = TodayStripLogic.hidesBefore(offset: settledStripOffset)
        let after = TodayStripLogic.hidesAfter(offset: settledStripOffset, viewport: settledStripViewport, content: content)
        let ground = TranscriberTheme.backgroundBase
        return HStack(spacing: 0) {
            LinearGradient(colors: [before ? ground : .clear, .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: TranscriberTheme.spacing12)
            Spacer(minLength: 0)
            LinearGradient(colors: [.clear, after ? ground : .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: TranscriberTheme.spacing24)
        }
        .allowsHitTesting(false)
    }

    /// A mark of the day line selects its card. A finished meeting opens the group first, and one
    /// the group does not list opens as the meeting itself.
    private func pickFromDayLine(_ id: TodayCardID) {
        guard finishedGroup.finished.contains(where: { $0.id == id }) else { return onSelect(id) }
        guard finishedGroup.expandedRows.contains(where: { $0.id == id }) else { return onActivate(id) }
        if !isFinishedExpanded { onToggleFinished() }
        onSelect(id)
    }

    @ViewBuilder
    private var foldButton: some View {
        if let onToggleFold {
            Button(action: onToggleFold) {
                TranscriberIcon(isFolded ? .caretDown : .caretUp, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: rem(TranscriberBrowserMetrics.control), height: rem(TranscriberBrowserMetrics.control))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.cornerSmall)))
            .help(TodayFinishedGroupLogic.foldTitle(isFolded: isFolded))
            .accessibilityLabel(TodayFinishedGroupLogic.foldTitle(isFolded: isFolded))
            .accessibilityIdentifier("meetings.today.fold")
        }
    }

    /// Up to two rows of cards edge to edge. More of them, or a second row the page has no height for,
    /// stand in one row that scrolls sideways and follows the selected card.
    @ViewBuilder
    private func cards(_ cards: [TodayCard]) -> some View {
        let columns = min(self.columns, Self.maximumColumns)
        if TodayBandLayout.usesStrip(cards: cards.count, columns: columns, isCompact: isCompact, holdsSecondRow: holdsSecondRow) {
            ScrollViewReader { reader in
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
                        ForEach(cards) { card in
                            cardView(card).frame(width: stripCardSide).id(card.id)
                        }
                    }
                    .scrollTargetLayout()
                    .onGeometryChange(for: CGFloat.self) { -$0.frame(in: .named(Self.stripSpace)).minX } action: { stripOffset = $0 }
                }
                .scrollTargetBehavior(.viewAligned)
                .coordinateSpace(.named(Self.stripSpace))
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { stripViewport = $0 }
                .overlay { stripFade(cards: cards.count) }
                .scrollIndicators(.never)
                .fixedSize(horizontal: false, vertical: true)
                .onChange(of: selection, initial: true) { settleStrip(cards, with: reader) }
                // A new width holds another number of cards, so the row settles on whole ones again.
                .onChange(of: stripViewport) { settleStrip(cards, with: reader) }
                .onChange(of: stripRequest) { _, index in
                    guard let index, cards.indices.contains(index) else { return }
                    withAnimation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion)) {
                        reader.scrollTo(cards[index].id, anchor: .leading)
                    }
                    stripRequest = nil
                }
            }
        } else {
            let slots = max(1, min(columns, max(cards.count, Self.minimumColumns)))
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(maximum: rem(Self.cardMaximumWidth)),
                                                   spacing: TranscriberTheme.spacing8, alignment: .top),
                               count: places(slots: slots, width: gridWidth, cards: cards)),
                alignment: .leading,
                spacing: TranscriberTheme.spacing8
            ) {
                ForEach(cards) { card in
                    cardView(card).id(card.id)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { gridWidth = $0 }
        }
    }

    /// Brings the selected card, else the recording or next one, into the row with a whole card
    /// at the leading edge.
    private func settleStrip(_ cards: [TodayCard], with reader: ScrollViewProxy) {
        if let preset = stripRenderPreset, cards.indices.contains(preset.leadingCard) {
            // A fixture render settles the row on its own leading card, so the drawn position
            // and the readings the fades and arrows draw from agree.
            reader.scrollTo(cards[preset.leadingCard].id, anchor: .leading)
            return
        }
        let target = selection ?? TodayFinishedGroupLogic.recordingCard(in: cards, recordingID: recordingID)?.id ?? nextCardID
        guard let target, let index = cards.firstIndex(where: { $0.id == target }), stripViewport > 0 else { return }
        // Without a selection the recording or next card rests amid what comes before and after it.
        let current = selection == nil ? index - (stripShown - 1) / 2
            : stripStride > 0 ? Int((stripOffset / stripStride).rounded()) : 0
        let lead = TodayStripLogic.lead(showing: index, current: current, shown: stripShown, cards: cards.count)
        reader.scrollTo(cards[lead].id, anchor: .leading)
    }

    private func cardView(_ card: TodayCard) -> some View {
        let sections = menuSections(card)
        return TodayCardView(
            card: card,
            now: now,
            isNext: card.id == nextCardID,
            isSelected: selection == card.id,
            isRecordingActive: recordingID != nil,
            ownsRecording: recordingID.map { card.id == .meeting($0) } ?? false,
            isPaused: isPaused,
            recordedTime: recordedTime,
            rowAction: rowAction(card),
            isCompact: isCompact,
            showsReturnShortcut: TodayCardActionLogic.showsReturnShortcut(
                on: card.id, selection: selection, nextCardID: nextCardID
            ),
            captureMode: captureMode(card),
            onSetCaptureMode: { onSetCaptureMode(card, $0) },
            onSelect: { onSelect(card.id) },
            onActivate: { onActivate(card.id) },
            onRunRowAction: { onRunRowAction(card, $0) }
        )
        .transcriberItemContextMenu(
            itemID: Self.menuItemID(card.id),
            title: card.title,
            sections: sections,
            isEnabled: !sections.isEmpty,
            cornerRadius: TranscriberCardStyle.inset.radius,
            onSelect: { onMenuSelect(card) },
            onClose: onMenuClose
        )
    }

    /// The registry id of a card, matching the Meetings list's keyboard open path.
    static func menuItemID(_ id: TodayCardID) -> String {
        switch id {
        case .meeting(let id): return "today-meeting-\(id)"
        case .event(let id): return "today-event-\(id)"
        }
    }

    /// The quiet finished section below the active grid: one disclosure and, when open, the
    /// capped compact rows with the quiet line that points at the meetings list below.
    private var finishedSection: some View {
        VStack(alignment: .leading, spacing: MeetingsTodayOverviewMetrics.finishedSectionSpacing) {
            // The disclosure belongs to the cards above it, so it keeps the band's left text line
            // at every width while the rows it opens stand with the list.
            if !disclosureInHeader {
                finishedDisclosure
                    .frame(maxWidth: MeetingsTodayOverviewMetrics.finishedColumnWidth, alignment: .leading)
            }
            if isFinishedExpanded {
                fittedFinishedRows
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { finishedShownHeight = $0 }
                // These are list rows, so their plates stand where the plates of the list below
                // stand: no wider than the list and centred with it.
                .frame(maxWidth: MeetingsTodayOverviewMetrics.finishedColumnWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // The plates reach past the band's own inset, to where the list draws its plates.
        .padding(.horizontal, -MeetingsTodayOverviewMetrics.finishedRowOutset)
        .animation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion), value: isFinishedExpanded)
    }

    /// The open finished rows. Where the band has no room for all of them they scroll, resting on
    /// whole rows over "More below", and the row the keys stand on stays in sight.
    @ViewBuilder
    private var fittedFinishedRows: some View {
        if let height = finishedRowsCap {
            ScrollViewReader { reader in
                SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                                    cue: .words(leadingInset: Self.finishedTitleInset),
                                    keepsSystemScroller: true) {
                    finishedRows
                }
                .frame(height: height)
                .onChange(of: selection, initial: true) { _, id in
                    if let id, finishedGroup.expandedRows.contains(where: { $0.id == id }) { reader.scrollTo(id) }
                }
            }
        } else {
            finishedRows
        }
    }

    /// The height the finished rows are held to, nil where they all fit.
    private var finishedRowsCap: CGFloat? {
        guard let maximumHeight, finishedContentHeight > 0, finishedShownHeight > 0 else { return nil }
        let room = maximumHeight - (bandHeight - finishedShownHeight)
        guard finishedContentHeight > room + 0.5 else { return nil }
        return TodayBandLayout.finishedRowsHeight(
            content: finishedContentHeight, room: room, row: rem(TranscriberListMetrics.rowHeight),
            gap: MeetingsTodayOverviewMetrics.finishedSectionSpacing, cue: TranscriberTheme.spacing24)
    }

    /// A row draws only where it stands whole, which outside a scroll view is always.
    private var finishedRows: some View {
        VStack(alignment: .leading, spacing: MeetingsTodayOverviewMetrics.finishedSectionSpacing) {
            ForEach(finishedGroup.expandedRows) { card in
                TranscriberListRow(
                    icon: TodayFinishedGroupLogic.rowIcon(for: card),
                    title: card.title,
                    accessories: TodayFinishedGroupLogic.rowAccessories(for: card),
                    isSelected: selection == card.id,
                    accessibilityHint: "Open meeting",
                    onSelect: { onSelect(card.id) },
                    onActivate: { onActivate(card.id) }
                )
                .accessibilityLabel(TodayFinishedGroupLogic.rowAccessibilityLabel(for: card))
                .modifier(SidebarWholeRow())
                .id(card.id)
            }
            if let overflow = finishedGroup.overflowLine {
                Text(overflow)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.leading, Self.finishedTitleInset)
                    .padding(.trailing, MeetingsTodayOverviewMetrics.overflowTrailingInset)
                    .padding(.top, MeetingsTodayOverviewMetrics.overflowTopInset)
                    .accessibilityLabel(overflow)
                    .modifier(SidebarWholeRow())
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { finishedContentHeight = $0 }
    }

    private var finishedDisclosure: some View {
        Button(action: onToggleFinished) {
            HStack(spacing: MeetingsTodayOverviewMetrics.finishedDisclosureSpacing) {
                TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .rotationEffect(.degrees(isFinishedExpanded ? 90 : 0))
                    .frame(width: MeetingsTodayOverviewMetrics.disclosureIconBox,
                           height: MeetingsTodayOverviewMetrics.disclosureIconBox)
                Text(finishedGroup.disclosureLabel)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if !disclosureInHeader { Spacer(minLength: 0) }
            }
            .padding(.horizontal, disclosureInHeader ? TranscriberTheme.spacing4 : MeetingsTodayOverviewMetrics.disclosureHorizontalInset)
            .fixedSize(horizontal: disclosureInHeader, vertical: false)
            .frame(maxWidth: disclosureInHeader ? nil : .infinity,
                   minHeight: disclosureInHeader ? rem(TranscriberBrowserMetrics.control) : TranscriberTheme.controlHeight, alignment: .leading)
            .background(TranscriberSelectionPlate(isSelected: isFinishedDisclosureSelected, radius: MeetingsTodayOverviewMetrics.disclosureCorner))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, shape: .rounded(MeetingsTodayOverviewMetrics.disclosureCorner),
                                  compresses: false))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TodayFinishedGroupLogic.disclosureAccessibilityLabel(finishedCount: finishedGroup.finishedCount))
        .accessibilityValue(TodayFinishedGroupLogic.disclosureAccessibilityValue(isExpanded: isFinishedExpanded))
        .accessibilityHint(TodayFinishedGroupLogic.disclosureAccessibilityHint(isExpanded: isFinishedExpanded))
        .accessibilityAddTraits(isFinishedDisclosureSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onToggleFinished)
    }

    /// Where a finished row's title starts: the shared list row's 10 point inset, 15 point icon
    /// and 10 point gap. The disclosure chevron takes the icon's slot, so the "Finished" label,
    /// the row titles and the overflow line start at one left edge.
    private static var finishedTitleInset: CGFloat { rem(10 + 15 + 10) }

    static let maximumColumns = 8
    static let cardMinimumWidth: CGFloat = 136
    /// The narrowest card of the row that scrolls sideways, wide enough for its Stop or Join and
    /// for the time beside the capture mode signs.
    static let stripCardMinimumWidth: CGFloat = 176
    /// The widest a card grows, so a very wide window keeps a meeting a card and not a banner.
    static let cardMaximumWidth: CGFloat = 360
    private static let stripSpace = "today-strip"
    /// A quiet day keeps cards at a fifth of the band while their titles fit it, so one meeting
    /// does not stretch edge to edge.
    static let minimumColumns = 5

    /// The first meeting still to come, which takes the brighter edge.
    private var nextCardID: TodayCardID? {
        overview.cards.first { $0.kind == .upcoming }?.id
    }

    /// The cards a row holds at a band width: as many as keep each card readable. The owner
    /// passes no more than the day has, so a day of five fills one row edge to edge.
    static func columns(forWidth width: CGFloat) -> Int {
        let inner = width - 2 * 16
        let fit = Int(((inner + 8) / (cardMinimumWidth + 8)).rounded(.down))
        return max(1, min(maximumColumns, fit))
    }
}

/// The capture mode a Today card shows, and whether a live switch is still being applied.
struct TodayCardCaptureMode: Equatable {
    var mode: MeetingCaptureMode
    var isSwitching = false
    var notice: String? = nil
}

/// One meeting of the day: a time line, the title and a footer with its state. Recorded ones are
/// muted, the live one is edged in coral with Stop, and upcoming ones name their Return action.
/// Upcoming and live cards carry the capture mode control at the end of the time line, clear of
/// the footer's action and its key cap.
private struct TodayCardView: View {
    let card: TodayCard
    let now: Date
    var isNext = false
    let isSelected: Bool
    let isRecordingActive: Bool
    /// Whether this card's meeting is the one that records, so its Stop stops this meeting.
    let ownsRecording: Bool
    var isPaused = false
    var recordedTime: MeetingRecordedTime? = nil
    let rowAction: TodayCardRowAction?
    var isCompact = false
    var showsReturnShortcut = true
    var captureMode: TodayCardCaptureMode? = nil
    var onSetCaptureMode: (MeetingCaptureMode) -> Void = { _ in }
    let onSelect: () -> Void
    let onActivate: () -> Void
    let onRunRowAction: (TodayCardRowAction) -> Void
    @State private var isHovering = false
    @State private var isRowHovering = false
    /// Where the card's own controls stand, so a click on one never counts as a click on the card.
    @State private var controlFrames: [TodayCardHitTarget: CGRect] = [:]
    @State private var width: CGFloat = 0

    private var isInterrupted: Bool { card.kind == .live && !ownsRecording }
    /// The card of the meeting that records, the only coral one.
    private var isLive: Bool { card.kind == .live && ownsRecording }
    private var isLivePaused: Bool { isLive && isPaused }
    /// An interrupted meeting records nothing, so there is no mode to switch.
    private var shownCaptureMode: TodayCardCaptureMode? { isInterrupted ? nil : captureMode }

    /// A card this wide has room for the larger mode signs. The cards of one band share a width.
    private var captureSize: MeetingCaptureModeSwitch.Size {
        width >= rem(MeetingsTodayOverviewMetrics.wideCardWidth) ? .compact : .mini
    }

    /// The compact card closes its footer around a lower button, so the list under the band
    /// starts higher.
    private var footerHeight: CGFloat {
        isCompact ? TranscriberTheme.compactControlHeight : TranscriberTheme.controlHeight
    }

    /// Every card keeps this height for its time line, with or without the mode signs.
    private var timeLineHeight: CGFloat {
        let segment = captureSize == .compact ? MeetingCaptureModeSwitchMetrics.iconCompactSegment
            : MeetingCaptureModeSwitchMetrics.iconMiniSegment
        return rem(segment.height + 2 * MeetingCaptureModeSwitchMetrics.inset)
    }

    var body: some View {
        TranscriberCard(style: .inset, inset: 0, fill: cardFill, border: borderColor) {
            VStack(alignment: .leading, spacing: MeetingsTodayOverviewMetrics.cardTextSpacing) {
                timeLine
                    .frame(height: timeLineHeight)
                Text(card.title)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(card.kind == .recorded(.processing) ? TranscriberTheme.textSecondary
                        : TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                footer
                    .frame(height: footerHeight, alignment: .leading)
                    // The focus ring of the footer's button reaches 4 past its face and must clear
                    // the title's descenders. The full card's bottom inset gives up what this adds,
                    // so only the compact card grows, which has no inset to spare under its ring.
                    .padding(.top, TranscriberTheme.spacing4)
            }
            .padding(.horizontal, MeetingsTodayOverviewMetrics.cardHorizontalInset)
            .padding(.top, isCompact ? TranscriberTheme.spacing4 : TranscriberTheme.spacing8)
            .padding(.bottom, TranscriberTheme.spacing4)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .contentShape(RoundedRectangle(cornerRadius: TranscriberCardStyle.inset.radius))
        .onTapGesture(count: 2, perform: onActivate)
        // The gesture runs beside the buttons inside the card, so the place of the click decides.
        .simultaneousGesture(SpatialTapGesture().onEnded {
            if case .select = TodayCardHitRouting.resolve(target: hitTarget($0.location), rowAction: resolvedRowAction) {
                onSelect()
            }
        })
        .coordinateSpace(.named(Self.hitSpace))
        .onHover { isHovering = $0 }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onActivate)
        .accessibilityActions {
            if let row = visibleRowAction {
                Button(row.accessibilityName) {
                    runRowAction(row)
                }
            }
            if let captureMode = shownCaptureMode, !captureMode.isSwitching {
                Button(MeetingCaptureModeControl.switchTitle(from: captureMode.mode)) {
                    onSetCaptureMode(captureMode.mode.toggled)
                }
            }
        }
    }

    /// The row action the band resolved, or the card's own state when no owner supplied one.
    private var resolvedRowAction: TodayCardRowAction {
        rowAction ?? TodayCardActionLogic.resolve(
            kind: card.kind,
            hasMeetingURL: card.event?.meetingURL != nil,
            joinDefault: .fallback,
            isRecordingBusy: isRecordingActive
        )
    }

    /// The row action that may run now: a recorded card has none and a Stop row needs its
    /// own meeting to record, so an interrupted card cannot stop another meeting or finalize nothing.
    private var visibleRowAction: TodayCardRowAction? {
        let row = resolvedRowAction
        guard row.action != .none, isRowEnabled(row) else { return nil }
        return row
    }

    private static let hitSpace = "today-card"

    /// The part of the card a click landed on. A control that is off or gone belongs to the body.
    private func hitTarget(_ location: CGPoint) -> TodayCardHitTarget {
        if visibleRowAction != nil, controlFrames[.actionRow]?.contains(location) == true { return .actionRow }
        if shownCaptureMode != nil, controlFrames[.captureMode]?.contains(location) == true { return .captureMode }
        return .body
    }

    private func isRowEnabled(_ row: TodayCardRowAction) -> Bool {
        row.action != .stop || ownsRecording
    }

    private func runRowAction(_ row: TodayCardRowAction) {
        switch TodayCardHitRouting.resolve(target: .actionRow, rowAction: row) {
        case .run:
            onRunRowAction(row)
        case .select:
            onSelect()
        case .switchCaptureMode:
            break
        }
    }

    /// A running recording's clock ticks each second, as the sidebar's does. Every other time
    /// line stands with the band's own minute.
    @ViewBuilder
    private var timeLine: some View {
        if isLive, !isLivePaused, recordedTime != nil {
            SwiftUI.TimelineView(.periodic(from: .now, by: 1)) { context in
                timeRow(at: context.date)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            timeRow(at: now)
        }
    }

    /// The time, then the capture mode control at the far end. A narrow upcoming card drops the
    /// end time before the control would push the start time out.
    @ViewBuilder
    private func timeRow(at date: Date) -> some View {
        if let captureMode = shownCaptureMode {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing4) {
                ViewThatFits(in: .horizontal) {
                    timeLabel(timeText(at: date)).fixedSize()
                    timeLabel(compactTimeText(at: date)).fixedSize()
                    timeLabel(compactTimeText(at: date))
                }
                .layoutPriority(1)
                Spacer(minLength: 0)
                MeetingCaptureModeSwitch(mode: captureMode.mode, size: captureSize, notice: captureMode.notice,
                                         onSelect: { mode in
                    if case .switchCaptureMode = TodayCardHitRouting.resolve(target: .captureMode,
                                                                             rowAction: resolvedRowAction) {
                        onSetCaptureMode(mode)
                    }
                })
                    .disabled(captureMode.isSwitching)
                    // The control keeps its room before the time text takes the line, so a long
                    // time drops to its compact form instead of pushing the switch out of the card.
                    .layoutPriority(2)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.hitSpace)) } action: { controlFrames[.captureMode] = $0 }
            }
        } else {
            timeLabel(timeText(at: date))
        }
    }

    private func timeLabel(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.caption())
            .monospacedDigit()
            .foregroundStyle(isLivePaused ? TranscriberTheme.warningText
                : isLive ? TranscriberTheme.destructiveText : TranscriberTheme.textTertiary)
            .lineLimit(1)
            .truncationMode(.tail)
    }

    private var accessibilityLabel: String {
        var parts = [card.title, accessibilityTime,
                     isInterrupted ? "Interrupted" : isLivePaused ? TranscriberRecordingBarLogic.pausedLabel : card.statusLabel]
        if let captureMode = shownCaptureMode { parts.append(captureMode.mode.label) }
        return parts.joined(separator: ", ")
    }

    @ViewBuilder
    private var footer: some View {
        switch card.kind {
        case .live where isInterrupted:
            TranscriberBadge(text: "Interrupted", tone: .warning)
        case .live:
            ViewThatFits(in: .horizontal) {
                ForEach(TodayCardFooterLogic.liveForms(isPaused: isLivePaused), id: \.self) { form in
                    liveFooter(form, rowAction: resolvedRowAction)
                }
            }
        case .upcoming:
            if resolvedRowAction.action != .none {
                // The key cap leaves first on a narrow card, so the word, the face, Return and
                // the help stay inside the card at every width.
                ViewThatFits(in: .horizontal) {
                    rowButton(resolvedRowAction, showsLabel: true,
                              showsShortcut: showsReturnShortcut, leadsFooter: true)
                    rowButton(resolvedRowAction, showsLabel: true,
                              showsShortcut: false, leadsFooter: true)
                }
            }
        case .recorded(let status):
            TranscriberBadge(text: card.statusLabel, tone: status == .processing ? .warning : (status == .failed ? .destructive : .neutral),
                        neutralInk: TranscriberTheme.textSecondary)
        }
    }

    private func liveFooter(_ form: TodayLiveFooterForm, rowAction: TodayCardRowAction) -> some View {
        // The tight row gives a paused card its badge and Stop word before the key cap.
        HStack(spacing: TranscriberTheme.spacing2) {
            if form.showsBadge {
                TranscriberBadge(text: "● " + TranscriberRecordingBarLogic.stateLabel(isPaused: isLivePaused),
                                 tone: isLivePaused ? .warning : .destructive)
                    .fixedSize()
            }
            rowButton(rowAction, showsLabel: form.showsStopLabel, showsShortcut: form.showsShortcut,
                      leadsFooter: !form.showsBadge)
        }
    }

    /// The action row is the one control of the footer that stops or joins, with its word and key
    /// cap as its click target. Stop draws a bordered compact button, and the next card and the
    /// selected one draw theirs as high as the footer. The others appear once the pointer is on the
    /// card. The card's named action reads `spokenShortcut` in words while the visible row stays
    /// hidden from VoiceOver, so one action is read per card and the row is not read twice. A button that leads the footer hangs its face
    /// into the card's inset, so its word stands on the line of the time and the title whether or
    /// not the face is drawn. One that follows the badge stays clear of it.
    private func rowButton(_ row: TodayCardRowAction, showsLabel: Bool, showsShortcut: Bool,
                           leadsFooter: Bool) -> some View {
        let showsFace = row.action == .stop || isNext || isSelected || isHovering
        // Stop keeps the compact face in either footer, with the regular click area.
        let size: TranscriberControlSize = isCompact || row.action == .stop ? .compact : .regular
        return Button { runRowAction(row) } label: {
            rowLabel(row, showsLabel: showsLabel, showsShortcut: showsShortcut)
        }
        .buttonStyle(.transcriber(showsFace ? .secondary : .quiet, size: size, extendsHitArea: true))
        .onHover { isRowHovering = $0 }
        // The click area reaches past the face, so the card must count it as the row's as well.
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .named(Self.hitSpace))
        } action: {
            let outset = TranscriberButtonStyle.hitOutset(size: size, extendsHitArea: true)
            controlFrames[.actionRow] = $0.insetBy(dx: -rem(outset), dy: -rem(outset))
        }
        .offset(x: leadsFooter ? -rowInset(row) : 0)
        .help(row.helpText)
        .accessibilityHidden(true)
    }

    /// Stop shares its line with the badge and its key cap, so its face is tighter than the others.
    private func rowInset(_ row: TodayCardRowAction) -> CGFloat {
        row.action == .stop ? MeetingsTodayOverviewMetrics.stopLabelInset : MeetingsTodayOverviewMetrics.rowLabelInset
    }

    private func rowLabel(_ row: TodayCardRowAction, showsLabel: Bool, showsShortcut: Bool) -> some View {
        HStack(spacing: row.action == .stop ? TranscriberTheme.spacing2 : TranscriberTheme.spacing4) {
            if row.action == .stop {
                // The coral stop glyph on the secondary face. Stop is filled red only in the
                // recording bar; here the glyph carries the state beside the word.
                TranscriberIcon(.stop, size: TranscriberTheme.glyphSmall, weight: .state)
                    .foregroundStyle(TranscriberTheme.destructiveText)
                    .accessibilityHidden(true)
            }
            if showsLabel {
                Text(row.label)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .fixedSize()
            }
            if showsShortcut {
                TranscriberShortcutHint(shortcut: row.shortcut)
            }
        }
        .padding(.horizontal, rowInset(row))
    }

    private var fill: Color {
        // The selected card draws the hover fill even while it records; the coral edge still
        // marks it as the live one.
        if isSelected { return TranscriberTheme.backgroundHover }
        if isLive { return TranscriberTheme.recording.opacity(0.08) }
        return TranscriberTheme.backgroundBase
    }

    private var cardFill: Color {
        if isHovering && !isSelected && !isRowHovering { return TranscriberTheme.backgroundHover }
        return fill
    }

    private var borderColor: Color {
        if isLive { return TranscriberTheme.recording.opacity(0.45) }
        if isSelected { return TranscriberTheme.textTertiary }
        return isNext ? TranscriberTheme.borderStrong : TranscriberTheme.listBorder
    }

    private func liveClock(at date: Date) -> String? {
        TodayLiveClockLogic.clock(recorded: recordedTime, start: card.start, now: date, isPaused: isLivePaused)
    }

    private func timeText(at date: Date) -> String {
        let start = card.start.formatted(date: .omitted, time: .shortened)
        switch card.kind {
        case .upcoming:
            return "\(start) to \(card.end.formatted(date: .omitted, time: .shortened))"
        case .live:
            // Nothing runs an interrupted recording, so it reads the length it saved, as its row does.
            if isInterrupted { return Self.timeText(start, length: card.storedLength) }
            guard let clock = liveClock(at: date) else { return start }
            return isLivePaused ? "\(start) · \(clock)" : "\(start) · live \(clock)"
        case .recorded:
            return Self.timeText(start, length: card.end.timeIntervalSince(card.start))
        }
    }

    /// The start and the length, or the start alone for a meeting with no recorded second.
    private static func timeText(_ start: String, length: TimeInterval) -> String {
        guard let duration = MeetingsListFormatting.shortDuration(length) else { return start }
        return "\(start) · \(duration)"
    }

    /// The start alone, or for the live card the start and its minutes, when the full line
    /// would crowd the capture mode control.
    private func compactTimeText(at date: Date) -> String {
        let start = card.start.formatted(date: .omitted, time: .shortened)
        switch card.kind {
        case .live:
            if isInterrupted { return Self.timeText(start, length: card.storedLength) }
            guard let clock = liveClock(at: date) else { return start }
            return isLivePaused ? clock : "live \(clock)"
        case .upcoming, .recorded:
            return start
        }
    }

    /// The countdown the card no longer draws stays in what VoiceOver reads.
    private var accessibilityTime: String {
        let time = timeText(at: now)
        guard card.kind == .upcoming,
              let until = MeetingBrowserLogic.timeUntilLabel(start: card.start, end: card.end, now: now) else { return time }
        return "\(time), \(until)"
    }
}

/// The thin line under the cards: one mark per meeting across the drawn hours and the current
/// time as a coral tick. A mark names its meeting on hover and picks its card on a click.
private struct TodayDayLine: View {
    let overview: TodayOverview
    let recordingID: Int64?
    let onPick: (TodayCardID) -> Void

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let marks = marks(across: width)
            ZStack(alignment: .leading) {
                Capsule().fill(TranscriberTheme.listHairline).frame(height: MeetingsTodayOverviewMetrics.dayTrackHeight)
                ForEach(marks, id: \.card.id) { mark in
                    Capsule()
                        .fill(color(of: mark.card))
                        .frame(width: mark.width, height: MeetingsTodayOverviewMetrics.dayTrackHeight)
                        .offset(x: mark.x)
                }
                Capsule()
                    .fill(TranscriberTheme.recording)
                    .frame(width: MeetingsTodayOverviewMetrics.nowTickWidth,
                           height: MeetingsTodayOverviewMetrics.dayLineHeight)
                    .offset(x: min(max(0, overview.nowFraction * width - MeetingsTodayOverviewMetrics.nowTickWidth / 2),
                                   width - MeetingsTodayOverviewMetrics.nowTickWidth))
            }
            .frame(height: MeetingsTodayOverviewMetrics.dayLineHeight)
            // The targets are taller than the line and take no room of their own.
            .overlay(alignment: .leading) {
                ZStack(alignment: .leading) {
                    ForEach(marks, id: \.card.id) { mark in
                        let target = max(mark.width, TranscriberTheme.spacing24)
                        Color.clear
                            .frame(width: target, height: TranscriberTheme.spacing24)
                            .contentShape(Rectangle())
                            .help("\(mark.card.title), \(mark.card.start.formatted(date: .omitted, time: .shortened))")
                            .onTapGesture { onPick(mark.card.id) }
                            .offset(x: mark.x - (target - mark.width) / 2)
                    }
                }
                .frame(width: width, alignment: .leading)
            }
        }
        .frame(height: MeetingsTodayOverviewMetrics.dayLineHeight)
        .accessibilityHidden(true)
    }

    private struct Mark {
        let card: TodayCard
        let x: CGFloat
        let width: CGFloat
    }

    /// The spans stand in the order of the cards.
    private func marks(across width: CGFloat) -> [Mark] {
        let spans = overview.spans
        return spans.indices.compactMap { index in
            guard index < overview.cards.count else { return nil }
            let card = overview.cards[index]
            let x = spans[index].start * width
            let nextX = index + 1 < spans.count ? spans[index + 1].start * width : nil
            let end = TodayDayLineLogic.endFraction(for: card, recordingID: recordingID,
                                                    spanEnd: spans[index].end,
                                                    windowStart: overview.windowStart,
                                                    windowEnd: overview.windowEnd) * width
            return Mark(card: card, x: x,
                        width: TodayDayLineLogic.markWidth(x: x, end: end, nextX: nextX,
                                                           minimum: MeetingsTodayOverviewMetrics.dayMarkMinimum,
                                                           gap: MeetingsTodayOverviewMetrics.dayMarkGap))
        }
    }

    private func color(of card: TodayCard) -> Color {
        if TodayOverviewLogic.isInterrupted(card, recordingID: recordingID) { return TranscriberTheme.transcribing }
        switch card.kind {
        case .live: return TranscriberTheme.recording
        case .upcoming: return TranscriberTheme.borderStrong
        case .recorded:
            // Processing and failed spans draw in full Iron. A finished meeting is settled, so it
            // draws one step quieter, still clear of the hairline track, which slate is not.
            return TodayFinishedGroupLogic.isFinished(card) ? TranscriberTheme.listIron.opacity(0.6) : TranscriberTheme.onAccent
        }
    }
}

// MARK: - 6. FORMATTING
enum MeetingsListFormatting {
    /// The length of a recording, "25m" or "1h 05m"; nil for a meeting with no recorded second,
    /// such as a note.
    static func duration(_ seconds: Double) -> String? { recordingLength(seconds) }

    /// The same length in the compact places, so one form reads on every surface.
    static func shortDuration(_ seconds: Double) -> String? { recordingLength(seconds) }
}

// MARK: - 7. MEETINGS TODAY OVERVIEW METRICS
/// Local lengths for the Today band, its cards and the finished section. The theme applies the
/// window zoom when it reads a length.
private enum MeetingsTodayOverviewMetrics {
    static var dayLineInset: CGFloat { TranscriberTheme.spacing2 }
    static var headerSpacing: CGFloat { rem(TodayHeaderLogic.spacing) }
    static var finishedSectionSpacing: CGFloat { rem(2) }
    static var finishedColumnWidth: CGFloat {
        rem(TranscriberPageGrid.wideColumn - 2 * TranscriberPageGrid.listPlateInset)
    }
    /// How far the finished rows reach past the band's side inset, to the plate edge of the list.
    static var finishedRowOutset: CGFloat { TranscriberTheme.spacing16 - rem(TranscriberPageGrid.listPlateInset) }
    static var overflowTrailingInset: CGFloat { rem(10) }
    static var overflowTopInset: CGFloat { rem(2) }
    static var finishedDisclosureSpacing: CGFloat { rem(TodayHeaderLogic.spacing) }
    static var disclosureHorizontalInset: CGFloat { rem(10) }
    static var cardTextSpacing: CGFloat { TranscriberTheme.spacing2 }
    static var cardHorizontalInset: CGFloat { TranscriberTheme.spacing12 }
    /// The side room inside the face of the row button, which a button that leads the footer hangs back.
    static var rowLabelInset: CGFloat { TranscriberTheme.spacing8 }
    static var stopLabelInset: CGFloat { TranscriberTheme.spacing2 }
    static let wideCardWidth: CGFloat = 180
    static var disclosureIconBox: CGFloat { rem(TodayHeaderLogic.disclosureIconBox) }
    static var disclosureCorner: CGFloat { rem(7) }
    /// The day line: its hairline track, the marks on it and the taller tick that says now.
    static var dayLineHeight: CGFloat { rem(10) }
    static var dayTrackHeight: CGFloat { rem(4) }
    static var dayMarkMinimum: CGFloat { rem(4) }
    static var dayMarkGap: CGFloat { rem(1) }
    static var nowTickWidth: CGFloat { rem(2) }
}
