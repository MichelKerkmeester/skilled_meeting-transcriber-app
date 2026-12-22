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

    var finishedCount: Int { finished.count }
    var showsDisclosure: Bool { !finished.isEmpty }
    var disclosureLabel: String { TodayFinishedGroupLogic.disclosureLabel(finishedCount: finishedCount) }
    /// The most recent finished rows that fit beside the active cards when expanded.
    var expandedRows: [TodayCard] { TodayFinishedGroupLogic.expandedRows(from: finished) }
    /// How many finished meetings stay only in the meetings list below.
    var overflowCount: Int { TodayFinishedGroupLogic.overflowCount(finishedCount: finishedCount) }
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

    static func group(_ overview: TodayOverview) -> TodayFinishedGroup {
        group(cards: overview.cards)
    }

    static func group(cards: [TodayCard]) -> TodayFinishedGroup {
        TodayFinishedGroup(
            active: cards.filter { !isFinished($0) },
            finished: cards.filter { isFinished($0) }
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

    /// The row's trailing time and length, in the order and style of the meetings list rows.
    static func rowAccessories(for card: TodayCard) -> [TranscriberListAccessory] {
        var accessories: [TranscriberListAccessory] = [.text(rowTimeText(for: card))]
        if let duration = MeetingsListFormatting.shortDuration(card.end.timeIntervalSince(card.start)) {
            accessories.append(.text(duration))
        }
        return accessories
    }

    /// Where Command-T lands: the live card first, else the next active card that has not
    /// ended, else the latest finished meeting opened from the disclosure, else the last card
    /// of the band so a day of only ended active cards still lands on its latest item.
    static func commandTarget(overview: TodayOverview, now: Date) -> TodayCommandTarget? {
        if let live = overview.cards.first(where: { $0.kind == .live }) {
            return TodayCommandTarget(cardID: live.id, expandsFinished: false)
        }
        let group = TodayFinishedGroupLogic.group(overview)
        if let next = group.active.first(where: { $0.end > now }) {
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
}

// MARK: - 4. COMMAND-T TARGET
/// One Command-T destination in the Today band: the card it selects and whether that card
/// sits behind the finished disclosure and needs the group opened before the row is a stop.
struct TodayCommandTarget: Equatable {
    let cardID: TodayCardID
    let expandsFinished: Bool
}
