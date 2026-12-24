// ───────────────────────────────────────────────────────────────
// MODULE: Today Finished Group
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pure rule behind the Today band's finished section: which recorded meetings are
// settled enough to fold behind one quiet disclosure, the capped rows it opens to, and
// where Command-T lands when no live or unended card is left.
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. SPLIT
/// One day of Today cards split into the full-size active cards and the finished meetings
/// behind the disclosure. Both lists keep the overview's time order.
struct TodayFinishedGroup: Equatable {
    let active: [TodayCard]
    let finished: [TodayCard]
    /// How many finished rows the open group lists, fewer in the compact band.
    var rowLimit = TodayFinishedGroupLogic.expandedRowLimit

    var finishedCount: Int { finished.count }
    var showsDisclosure: Bool { !finished.isEmpty }
    var disclosureLabel: String { TodayFinishedGroupLogic.disclosureLabel(finishedCount: finishedCount) }
    /// The most recent finished rows that fit beside the active cards when expanded.
    var expandedRows: [TodayCard] { TodayFinishedGroupLogic.expandedRows(from: finished, limit: rowLimit) }
    /// How many finished meetings stay only in the meetings list below.
    var overflowCount: Int { TodayFinishedGroupLogic.overflowCount(finishedCount: finishedCount, limit: rowLimit) }
    /// The quiet line under the capped rows, or nil when every finished meeting fits.
    var overflowLine: String? { TodayFinishedGroupLogic.overflowLine(overflowCount: overflowCount) }
}

// MARK: - 3. LOGIC
enum TodayFinishedGroupLogic {
    /// More finished meetings than this would push the meetings list off screen, so the
    /// expanded group lists the most recent rows and points at the list below for the rest.
    static let expandedRowLimit = 5

    /// Finished means settled: completed notes or a note-only meeting. Processing and failed
    /// meetings keep the full card because they may still need attention.
    static func isFinished(_ kind: TodayCard.Kind) -> Bool {
        guard case .recorded(let status) = kind else { return false }
        switch status {
        case .completed, .noteOnly: return true
        case .recording, .processing, .failed: return false
        }
    }

    static func isFinished(_ card: TodayCard) -> Bool {
        isFinished(card.kind)
    }

    static func group(_ overview: TodayOverview, rowLimit: Int = expandedRowLimit) -> TodayFinishedGroup {
        group(cards: overview.cards, rowLimit: rowLimit)
    }

    static func group(cards: [TodayCard], rowLimit: Int = expandedRowLimit) -> TodayFinishedGroup {
        TodayFinishedGroup(
            active: cards.filter { !isFinished($0) },
            finished: cards.filter { isFinished($0) },
            rowLimit: rowLimit
        )
    }

    /// "Finished (N)": the count is every finished meeting, not only the capped rows.
    static func disclosureLabel(finishedCount: Int) -> String {
        "Finished (\(finishedCount))"
    }

    /// VoiceOver names the disclosure with the count and its state.
    static func disclosureAccessibilityLabel(finishedCount: Int) -> String {
        "Finished, \(finishedCount) \(finishedCount == 1 ? "meeting" : "meetings")"
    }

    static func disclosureAccessibilityValue(isExpanded: Bool) -> String {
        isExpanded ? "expanded" : "collapsed"
    }

    static func disclosureAccessibilityHint(isExpanded: Bool) -> String {
        isExpanded ? "Hide finished meetings" : "Show finished meetings"
    }

    /// The words of the control that folds the whole band, on the button and in Actions.
    static func foldTitle(isFolded: Bool) -> String {
        isFolded ? "Show today\u{2019}s meetings" : "Hide today\u{2019}s meetings"
    }

    /// The expansion after a click, Return, Space or the VoiceOver default action.
    static func toggledExpansion(isExpanded: Bool) -> Bool {
        !isExpanded
    }

    /// The finished rows an expanded disclosure shows: the most recent `limit` in time order.
    static func expandedRows(from finished: [TodayCard], limit: Int = TodayFinishedGroupLogic.expandedRowLimit) -> [TodayCard] {
        guard limit > 0 else { return [] }
        return Array(finished.suffix(limit))
    }

    static func overflowCount(finishedCount: Int, limit: Int = TodayFinishedGroupLogic.expandedRowLimit) -> Int {
        max(0, finishedCount - limit)
    }

    /// The capped rows are the most recent ones, so the rest are always the earlier meetings.
    static func overflowLine(overflowCount: Int) -> String? {
        overflowCount > 0 ? "\(overflowCount) earlier in the meetings list below" : nil
    }

    /// What VoiceOver reads for one expanded finished row, in reading order: title, time,
    /// duration when the meeting has one, then the state.
    static func rowAccessibilityLabel(for card: TodayCard) -> String {
        var parts = [card.title, rowTimeText(for: card)]
        if let duration = MeetingsListFormatting.shortDuration(card.end.timeIntervalSince(card.start)) {
            parts.append(duration)
        }
        parts.append(card.statusLabel)
        return parts.joined(separator: ", ")
    }

    static func rowTimeText(for card: TodayCard) -> String {
        card.start.formatted(date: .omitted, time: .shortened)
    }

    /// The row's icon, the one the same meeting shows in the meetings list below, so the two
    /// rows read as one meeting. Every row here is finished, so the icon carries the kind of
    /// meeting and no status badge is needed.
    static func rowIcon(for card: TodayCard) -> TranscriberListIcon {
        if case .recorded(.noteOnly) = card.kind { return .symbol("note.text") }
        return .symbol(card.isAudioImport ? "square.and.arrow.down" : "waveform")
    }

    /// The row's time and length in the fixed trailing columns of the meetings list rows, so
    /// both line up with the list below. A meeting without a length keeps the column's place.
    static func rowAccessories(for card: TodayCard) -> [TranscriberListAccessory] {
        let length = MeetingsListFormatting.shortDuration(card.end.timeIntervalSince(card.start))
        return [.column(rowTimeText(for: card), .time), .column(length ?? "", .length)]
    }

    /// Where Command-T lands: the card of the meeting that records first, else the next active
    /// card that has not ended and is no left-over recording, else the latest finished meeting opened from the disclosure, else the last card
    /// of the band so a day of only ended active cards still lands on its latest item.
    static func commandTarget(overview: TodayOverview, now: Date, recordingID: Int64?) -> TodayCommandTarget? {
        if let live = recordingCard(in: overview.cards, recordingID: recordingID) {
            return TodayCommandTarget(cardID: live.id, expandsFinished: false)
        }
        let group = TodayFinishedGroupLogic.group(overview)
        if let next = group.active.first(where: { $0.end > now && $0.kind != .live }) {
            return TodayCommandTarget(cardID: next.id, expandsFinished: false)
        }
        if let latestFinished = group.finished.last {
            return TodayCommandTarget(cardID: latestFinished.id, expandsFinished: true)
        }
        if let last = overview.cards.last {
            return TodayCommandTarget(cardID: last.id, expandsFinished: false)
        }
        return nil
    }

    /// The card of the meeting that really records, never a left-over recording status.
    static func recordingCard(in cards: [TodayCard], recordingID: Int64?) -> TodayCard? {
        recordingID.flatMap { id in cards.first { $0.id == .meeting(id) } }
    }

    /// The event Command-T joins in one press: the next one, when it has a call to join and
    /// nothing records. Nil means Command-T selects a card instead.
    static func joinTarget(next: TodayCard?, rowAction: (TodayCard) -> TodayCardRowAction, isRecordingBusy: Bool) -> TodayCard? {
        guard !isRecordingBusy, let next, case .join = rowAction(next).action else { return nil }
        return next
    }

    /// The event Command-T joins at a place whose band a search or a person hides. A folder and
    /// Unfiled show no events, so the key joins nothing there with or without words.
    static func joinTargetBesideSearch(at location: MeetingsFolderLocation, meetings: [MeetingRecord],
                                       events: [UnifiedCalendarEvent], knownAs names: [String: Set<String>] = [:],
                                       now: Date, calendar: Calendar = .current,
                                       rowAction: (TodayCard) -> TodayCardRowAction, isRecordingBusy: Bool) -> TodayCard? {
        let scope = MeetingsListLogic.todayBandScope(at: location, query: "", filtersPerson: false)
        guard scope == .library else { return nil }
        let overview = TodayOverviewLogic.overview(meetings: meetings, upcoming: scope.events(events), knownAs: names,
                                                   now: now, calendar: calendar)
        return joinTarget(next: overview.cards.first { $0.kind == .upcoming }, rowAction: rowAction, isRecordingBusy: isRecordingBusy)
    }

    static func commandTitle(joins: Bool) -> String { joins ? "Join next meeting" : "Next meeting" }

    /// The header names a next meeting only while one follows. The key still works without the
    /// hint and selects a card.
    static func showsNextMeetingHint(upcomingCount: Int) -> Bool { upcomingCount > 0 }
}

// MARK: - 4. COMMAND-T TARGET
/// One Command-T destination in the Today band: the card it selects and whether that card
/// sits behind the finished disclosure and needs the group opened before the row is a stop.
struct TodayCommandTarget: Equatable {
    let cardID: TodayCardID
    let expandsFinished: Bool
}
