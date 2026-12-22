// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Today Overview
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The band at the top of the Meetings list: every meeting of the current local day as a small
// card in time order (recorded, live and coming up), a count line and a thin day line.
// MARK: - 1. IMPORTS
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
    let end: Date
    /// The calendar event behind an upcoming card, for its join and folder actions.
    var event: UnifiedCalendarEvent? = nil
    /// A recorded meeting brought in from an audio file, which the list marks with its own icon.
    var isAudioImport = false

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
    let nextLine: String?

    var isEmpty: Bool { cards.isEmpty }

    var countLine: String {
        TodayOverviewLogic.countLine(recorded: recordedCount, live: liveCount, upcoming: upcomingCount)
    }

    var emptyLine: String { "Nothing today yet" }
}

// MARK: - 3. LOGIC
enum TodayOverviewLogic {
    /// A live recording older than this is a leftover, not a meeting of today.
    static let liveHorizon: TimeInterval = 24 * 3_600

    static func overview(
        meetings: [MeetingRecord],
        upcoming: [UnifiedCalendarEvent],
        now: Date,
        calendar: Calendar
    ) -> TodayOverview {
        let day = calendar.startOfDay(for: now)
        var cards: [TodayCard] = []
        var todaysMeetings: [MeetingRecord] = []

        for meeting in meetings {
            guard let start = MeetingBrowserLogic.parseDate(meeting.startTime) else { continue }
            if meeting.status == .recording {
                // A recording runs until it stops, so it counts as today while it is live.
                guard start <= now, now.timeIntervalSince(start) < liveHorizon else { continue }
                cards.append(TodayCard(id: .meeting(meeting.id), kind: .live, title: meeting.title,
                                       start: start, end: max(now, start)))
                todaysMeetings.append(meeting)
                continue
            }
            guard calendar.isDate(start, inSameDayAs: now) else { continue }
            cards.append(TodayCard(id: .meeting(meeting.id), kind: .recorded(meeting.status), title: meeting.title,
                                   start: start, end: start.addingTimeInterval(max(0, meeting.durationSeconds)),
                                   isAudioImport: meeting.source == .audioImport))
            todaysMeetings.append(meeting)
        }

        for event in upcoming where !event.isAllDay
            && calendar.isDate(event.startDate, inSameDayAs: now)
            && event.endDate > now
            && !isRecorded(event, among: todaysMeetings) {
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
            TodaySpan(id: card.id, start: fraction(card.start), end: fraction(card.end), kind: card.kind)
        }
        let nextLine = coming == 0 ? nextEventLine(upcoming: upcoming, now: now, calendar: calendar) : nil

        return TodayOverview(
            day: day, cards: cards, recordedCount: recorded, liveCount: live, upcomingCount: coming,
            windowStart: window.start, windowEnd: window.end, nowFraction: fraction(now),
            spans: spans, nextLine: nextLine
        )
    }

    /// "3 recorded · 1 live · 1 coming up", leaving out the parts that are zero.
    static func countLine(recorded: Int, live: Int, upcoming: Int) -> String {
        var parts: [String] = []
        if recorded > 0 { parts.append("\(recorded) recorded") }
        if live > 0 { parts.append("\(live) live") }
        if upcoming > 0 { parts.append("\(upcoming) coming up") }
        return parts.isEmpty ? "No meetings" : parts.joined(separator: " · ")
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
        let latest = ([defaultEnd, now] + cards.map(\.end)).max() ?? defaultEnd
        let startHour = calendar.dateInterval(of: .hour, for: earliest)?.start ?? earliest
        var endHour = calendar.dateInterval(of: .hour, for: latest)?.start ?? latest
        if endHour < latest { endHour = endHour.addingTimeInterval(3_600) }
        let dayStart = calendar.startOfDay(for: now)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400)
        return (max(startHour, dayStart), min(max(endHour, startHour.addingTimeInterval(3_600)), dayEnd))
    }

    /// "Next: Title, tomorrow 09:00" for the first event after today, or nil when there is none.
    static func nextEventLine(upcoming: [UnifiedCalendarEvent], now: Date, calendar: Calendar) -> String? {
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else { return nil }
        guard let next = upcoming
            .filter({ !$0.isAllDay && $0.startDate >= tomorrow })
            .min(by: { $0.startDate < $1.startDate }) else { return nil }
        let time = next.startDate.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(next.startDate, inSameDayAs: tomorrow) {
            return "Next: \(next.title), tomorrow \(time)"
        }
        let date = next.startDate.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        return "Next: \(next.title), \(date) \(time)"
    }

    /// A calendar event someone already recorded or noted shows once, as its meeting.
    private static func isRecorded(_ event: UnifiedCalendarEvent, among meetings: [MeetingRecord]) -> Bool {
        let identity = event.resolvedCalendarOccurrence.identityKey
        return meetings.contains { meeting in
            meeting.calendarEventID == event.id || meeting.calendarOccurrence?.identityKey == identity
        }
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
}

// MARK: - 5. BAND
/// The Today band, the full-width header of the Meetings list. Cards are clickable and keyboard
/// reachable: the band is the first section of the list selection, so the owner passes the
/// selected card and handles activation.
struct TodayOverviewBand: View {
    let overview: TodayOverview
    let now: Date
    let selection: TodayCardID?
    let isRecordingActive: Bool
    /// How many cards share one row at most: as many as fit the band, never more than the day has.
    var columns: Int = TodayOverviewBand.maximumColumns
    let rowAction: (TodayCard) -> TodayCardRowAction?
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
    let onSelect: (TodayCardID) -> Void
    let onActivate: (TodayCardID) -> Void
    let onRunRowAction: (TodayCard, TodayCardRowAction) -> Void
    let onToggleFinished: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var finishedGroup: TodayFinishedGroup {
        TodayFinishedGroupLogic.group(overview)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.bottom, TranscriberTheme.spacing8)
            if overview.isEmpty {
                HStack(spacing: TranscriberTheme.spacing6) {
                    Text(overview.emptyLine)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    if let next = overview.nextLine {
                        Text("· \(next)")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .lineLimit(1)
                    }
                }
                .accessibilityElement(children: .combine)
            } else {
                if !finishedGroup.active.isEmpty {
                    cardStrip(finishedGroup.active)
                }
                if finishedGroup.showsDisclosure {
                    finishedSection
                        .padding(.top, finishedGroup.active.isEmpty ? 0 : rem(8))
                }
                TodayDayLine(overview: overview)
                    .padding(.top, MeetingsTodayOverviewMetrics.dayLineTopInset)
                    .padding(.bottom, MeetingsTodayOverviewMetrics.dayLineBottomInset)
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Today")
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: MeetingsTodayOverviewMetrics.headerSpacing) {
            Text("Today")
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(overview.day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textTertiary)
            if !overview.isEmpty {
                Text(overview.countLine)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .lineLimit(1)
                if let next = overview.nextLine {
                    Text("· \(next)")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: rem(8))
            if !overview.isEmpty {
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberShortcutHint(shortcut: MeetingsBottomEdge.todayShortcut)
                    Text("next meeting")
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(1)
                }
                .fixedSize()
            }
        }
    }

    /// One row of up to five cards, then another row of five, so a busy day never runs off the
    /// edge and every active card stays in view for the keyboard.
    private func cardStrip(_ cards: [TodayCard]) -> some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: TranscriberTheme.spacing8, alignment: .top),
                           count: max(1, min(columns, Self.maximumColumns, max(cards.count, Self.minimumColumns)))),
            alignment: .leading,
            spacing: TranscriberTheme.spacing8
        ) {
            ForEach(cards) { card in
                let sections = menuSections(card)
                TodayCardView(
                    card: card,
                    now: now,
                    isNext: card.id == nextCardID,
                    isSelected: selection == card.id,
                    isRecordingActive: isRecordingActive,
                    rowAction: rowAction(card),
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
                    onSelect: { onMenuSelect(card) },
                    onClose: onMenuClose
                )
                .id(card.id)
            }
        }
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
            finishedDisclosure
            if isFinishedExpanded {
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
                }
            }
        }
        .animation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion), value: isFinishedExpanded)
    }

    private var finishedDisclosure: some View {
        Button(action: onToggleFinished) {
            HStack(spacing: MeetingsTodayOverviewMetrics.finishedDisclosureSpacing) {
                TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .rotationEffect(.degrees(isFinishedExpanded ? 90 : 0))
                    .frame(width: rem(15), height: rem(15))
                Text(finishedGroup.disclosureLabel)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, MeetingsTodayOverviewMetrics.disclosureHorizontalInset)
            .frame(maxWidth: .infinity, minHeight: TranscriberTheme.controlHeight, alignment: .leading)
            .background(TranscriberSelectionPlate(isSelected: isFinishedDisclosureSelected, radius: rem(7)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, shape: .rounded(rem(7)), compresses: false))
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
    static let cardMinimumWidth: CGFloat = 132
    /// A quiet day keeps cards at a fifth of the band, so one meeting does not stretch edge to edge.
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
    let rowAction: TodayCardRowAction?
    var showsReturnShortcut = true
    var captureMode: TodayCardCaptureMode? = nil
    var onSetCaptureMode: (MeetingCaptureMode) -> Void = { _ in }
    let onSelect: () -> Void
    let onActivate: () -> Void
    let onRunRowAction: (TodayCardRowAction) -> Void
    @State private var isHovering = false
    @State private var isRowHovering = false

    private var isLive: Bool { card.kind == .live }
    private var isRecorded: Bool { if case .recorded = card.kind { return true }; return false }

    var body: some View {
        TranscriberCard(style: .raised, inset: 0, fill: cardFill, border: borderColor) {
            VStack(alignment: .leading, spacing: MeetingsTodayOverviewMetrics.cardTextSpacing) {
                timeLine
                Text(card.title)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                footer
                    .padding(.top, MeetingsTodayOverviewMetrics.cardFooterTopInset)
            }
            .padding(.horizontal, MeetingsTodayOverviewMetrics.cardHorizontalInset)
            .padding(.vertical, TranscriberTheme.spacing8)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .opacity(isRecorded && !isSelected ? 0.75 : 1)
        .contentShape(RoundedRectangle(cornerRadius: TranscriberCardStyle.raised.radius))
        .onTapGesture(count: 2, perform: onActivate)
        .simultaneousGesture(TapGesture().onEnded {
            if case .select = TodayCardHitRouting.resolve(target: .body, rowAction: resolvedRowAction) {
                onSelect()
            }
        })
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
            if let captureMode, !captureMode.isSwitching {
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

    /// The row action that may run now: a recorded card has none and a Stop row waits for a
    /// live recording so a stale card cannot finalize nothing.
    private var visibleRowAction: TodayCardRowAction? {
        let row = resolvedRowAction
        guard row.action != .none, isRowEnabled(row) else { return nil }
        return row
    }

    private func isRowEnabled(_ row: TodayCardRowAction) -> Bool {
        row.action != .stop || isRecordingActive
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

    /// The time, then the capture mode control at the far end. A narrow upcoming card drops the
    /// end time before the control would push the start time out.
    @ViewBuilder
    private var timeLine: some View {
        if let captureMode {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing4) {
                ViewThatFits(in: .horizontal) {
                    timeLabel(timeText).fixedSize()
                    timeLabel(compactTimeText).fixedSize()
                    timeLabel(compactTimeText)
                }
                .layoutPriority(1)
                Spacer(minLength: 0)
                MeetingCaptureModeSwitch(mode: captureMode.mode, size: .mini, notice: captureMode.notice,
                                         onSelect: { mode in
                    if case .switchCaptureMode = TodayCardHitRouting.resolve(target: .captureMode,
                                                                             rowAction: resolvedRowAction) {
                        onSetCaptureMode(mode)
                    }
                })
                    .disabled(captureMode.isSwitching)
            }
        } else {
            timeLabel(timeText)
        }
    }

    private func timeLabel(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.caption())
            .monospacedDigit()
            .foregroundStyle(isLive ? TranscriberTheme.destructiveText : TranscriberTheme.textTertiary)
            .lineLimit(1)
            .truncationMode(.tail)
    }

    private var accessibilityLabel: String {
        var parts = [card.title, accessibilityTime, card.statusLabel]
        if let captureMode { parts.append(captureMode.mode.label) }
        return parts.joined(separator: ", ")
    }

    @ViewBuilder
    private var footer: some View {
        switch card.kind {
        case .live:
            // A narrow card first shortens the badge, then drops the word Stop and keeps its key
            // cap, so nothing wraps and the cap never stands alone while a word could fit.
            ViewThatFits(in: .horizontal) {
                liveFooter(badge: "● Recording", showsStopLabel: true, rowAction: resolvedRowAction)
                liveFooter(badge: "● Live", showsStopLabel: true, rowAction: resolvedRowAction)
                liveFooter(badge: "● Live", showsStopLabel: false, rowAction: resolvedRowAction)
            }
        case .upcoming:
            if resolvedRowAction.action != .none {
                rowButton(resolvedRowAction, showsLabel: true,
                          showsShortcut: showsReturnShortcut)
            }
        case .recorded(let status):
            TranscriberBadge(text: card.statusLabel, tone: status == .processing ? .warning : (status == .failed ? .destructive : .neutral),
                        neutralInk: TranscriberTheme.textSecondary)
        }
    }

    private func liveFooter(badge: String, showsStopLabel: Bool, rowAction: TodayCardRowAction) -> some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            TranscriberBadge(text: badge, tone: .destructive)
                .fixedSize()
            rowButton(rowAction, showsLabel: showsStopLabel)
        }
    }

    /// The action row is the one control of the footer that stops or joins: a quiet button with
    /// the shared hover and pressed fills, carrying its word and key cap as its click target.
    /// The card's named action reads `spokenShortcut` in words while the visible row stays
    /// hidden from VoiceOver, so one action is read per card and the row is not read twice.
    private func rowButton(_ row: TodayCardRowAction, showsLabel: Bool, showsShortcut: Bool = true) -> some View {
        Button {
            runRowAction(row)
        } label: {
            HStack(spacing: TranscriberTheme.spacing4) {
                if showsLabel {
                    Text(row.label)
                        .font(TranscriberTheme.metadataRegular())
                        .foregroundStyle(TranscriberTheme.listAsh)
                        .lineLimit(1)
                        .fixedSize()
                }
                if showsShortcut {
                    TranscriberShortcutHint(shortcut: row.shortcut)
                }
            }
            .padding(.horizontal, TranscriberTheme.spacing4)
            .padding(.vertical, MeetingsTodayOverviewMetrics.rowButtonVerticalInset)
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.cornerSmall)))
        .offset(x: -rem(4))
        .onHover { isRowHovering = $0 && isRowEnabled(row) }
        .disabled(!isRowEnabled(row))
        .help(row.helpText)
        .accessibilityHidden(true)
    }

    private var fill: Color {
        if isLive { return TranscriberTheme.recording.opacity(0.08) }
        return isSelected ? TranscriberTheme.backgroundHover : TranscriberTheme.backgroundBase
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

    private var timeText: String {
        let start = card.start.formatted(date: .omitted, time: .shortened)
        switch card.kind {
        case .upcoming:
            return "\(start) to \(card.end.formatted(date: .omitted, time: .shortened))"
        case .live:
            let minutes = max(0, Int(now.timeIntervalSince(card.start) / 60))
            return "\(start) · live \(minutes)m"
        case .recorded:
            guard let duration = MeetingsListFormatting.shortDuration(card.end.timeIntervalSince(card.start)) else { return start }
            return "\(start) · \(duration)"
        }
    }

    /// The start alone, or for the live card the start and its minutes, when the full line
    /// would crowd the capture mode control.
    private var compactTimeText: String {
        let start = card.start.formatted(date: .omitted, time: .shortened)
        switch card.kind {
        case .live:
            let minutes = max(0, Int(now.timeIntervalSince(card.start) / 60))
            return "live \(minutes)m"
        case .upcoming, .recorded:
            return start
        }
    }

    /// The countdown the card no longer draws stays in what VoiceOver reads.
    private var accessibilityTime: String {
        guard card.kind == .upcoming,
              let until = MeetingBrowserLogic.timeUntilLabel(start: card.start, end: card.end, now: now) else { return timeText }
        return "\(timeText), \(until)"
    }
}

/// The thin line under the cards: one mark per meeting across the drawn hours and the current
/// time as a coral tick.
private struct TodayDayLine: View {
    let overview: TodayOverview

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(TranscriberTheme.listHairline).frame(height: rem(4))
                ForEach(Array(overview.spans.enumerated()), id: \.offset) { _, span in
                    Capsule()
                        .fill(spanColor(span.kind))
                        .frame(width: max(rem(4), (span.end - span.start) * width), height: rem(4))
                        .offset(x: span.start * width)
                }
                Capsule()
                    .fill(TranscriberTheme.recording)
                    .frame(width: rem(2), height: rem(10))
                    .offset(x: min(max(0, overview.nowFraction * width - rem(1)), width - rem(2)))
            }
            .frame(height: rem(10))
        }
        .frame(height: rem(10))
        .accessibilityHidden(true)
    }

    private func spanColor(_ kind: TodayCard.Kind) -> Color {
        switch kind {
        case .live: return TranscriberTheme.recording
        case .upcoming: return TranscriberTheme.borderStrong
        case .recorded:
            // Processing and failed spans draw in full Iron. A finished meeting is settled, so it
            // draws one step quieter, still clear of the hairline track, which slate is not.
            return TodayFinishedGroupLogic.isFinished(kind) ? TranscriberTheme.listIron.opacity(0.6) : TranscriberTheme.onAccent
        }
    }
}

// MARK: - 6. FORMATTING
enum MeetingsListFormatting {
    /// "25 min" or "1 h 5 min"; nil for a meeting with no recorded length, such as a note.
    static func duration(_ seconds: Double) -> String? {
        let minutes = Int((seconds / 60).rounded())
        guard seconds >= 30 else { return nil }
        if minutes < 60 { return "\(max(1, minutes)) min" }
        let remainder = minutes % 60
        return remainder == 0 ? "\(minutes / 60) h" : "\(minutes / 60) h \(remainder) min"
    }

    /// "25m" or "1h 5m", the compact length a list accessory and a Today card show.
    static func shortDuration(_ seconds: Double) -> String? {
        let minutes = Int((seconds / 60).rounded())
        guard seconds >= 30 else { return nil }
        if minutes < 60 { return "\(max(1, minutes))m" }
        let remainder = minutes % 60
        return remainder == 0 ? "\(minutes / 60)h" : "\(minutes / 60)h \(remainder)m"
    }
}

// MARK: - 7. MEETINGS TODAY OVERVIEW METRICS
/// Local lengths for the Today band, its cards and the finished section. The theme applies the
/// window zoom when it reads a length.
private enum MeetingsTodayOverviewMetrics {
    static var dayLineTopInset: CGFloat { rem(10) }
    static var dayLineBottomInset: CGFloat { rem(2) }
    static var headerSpacing: CGFloat { rem(10) }
    static var finishedSectionSpacing: CGFloat { rem(2) }
    static var overflowTrailingInset: CGFloat { rem(10) }
    static var overflowTopInset: CGFloat { rem(2) }
    static var finishedDisclosureSpacing: CGFloat { rem(10) }
    static var disclosureHorizontalInset: CGFloat { rem(10) }
    static var cardTextSpacing: CGFloat { rem(3) }
    static var cardFooterTopInset: CGFloat { rem(2) }
    static var cardHorizontalInset: CGFloat { rem(10) }
    static var rowButtonVerticalInset: CGFloat { rem(1) }
}
