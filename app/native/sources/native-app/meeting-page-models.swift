// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Page Models
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Pure rules behind the approved meeting page: the column breakpoints, the notes reading
// metadata for decisions, action items and chapters, the following playback policy and the
// honest processing progress rows. The views and the tests read the same values.
import Foundation
import TranscriberCore
import SwiftUI

// MARK: - 1. PAGE LAYOUT

enum MeetingPageLayout {
    /// The narrow window rule: below 760 unzoomed points the page drops to one pane and hides the
    /// context rail. The threshold scales with the zoom like a CSS media query in rem.
    static func isNarrow(width: CGFloat, factor: CGFloat) -> Bool {
        width < MeetingPageMetrics.narrowBreakpoint * factor
    }

    static func isNarrow(width: CGFloat) -> Bool {
        isNarrow(width: width, factor: TranscriberTheme.zoom.factor)
    }

    /// Below 600 unzoomed points of height every page of a meeting tightens its header, its player
    /// or recording row and the gap above the notes, so the text keeps room to be read.
    static func isShort(height: CGFloat, factor: CGFloat) -> Bool {
        height < MeetingPageMetrics.shortPageHeight * factor
    }

    /// So little height that a finished page tightens past its short form, so its first heading
    /// and two lines of text stand on screen. Only twice the zoom leaves a window this little.
    static func isTight(height: CGFloat, factor: CGFloat) -> Bool {
        factor >= tightZoomFactor && isShort(height: height, factor: factor)
    }

    static let tightZoomFactor: CGFloat = 2

    /// Whether a finished page scrolls as a whole, because less than the floor is left under
    /// `documentTop`, where its document starts. A page not measured yet holds still.
    static func pageScrolls(viewport: CGFloat, documentTop: CGFloat, factor: CGFloat) -> Bool {
        viewport > 0 && documentTop > 0 && viewport - documentTop < MeetingPageMetrics.documentFloorHeight * factor
    }

    /// The narrowest page whose date line holds the folder beside the date and the length, with the
    /// people at its end.
    static let headerLineMinimumWidth: CGFloat = 480

    static func headerLineWraps(width: CGFloat, factor: CGFloat) -> Bool {
        width > 0 && width < headerLineMinimumWidth * factor
    }

    /// Whether the related meetings stand on the date line and not on a line of their own. A tight
    /// page does so, and a low page whose date line wraps, where a third line would push the notes
    /// out of sight. A thread needs its own line anyway.
    static func relatedJoinsDateLine(isTight: Bool, isLow: Bool, hasThread: Bool, relatedCount: Int) -> Bool {
        (isTight || isLow) && !hasThread && relatedCount > 0
    }

    /// Whether a screen recording stands as one line of the head and not as a card under the audio
    /// player. A short page has no height for both cards above its notes. An open video keeps the card,
    /// which holds it, and a page without an audio player has only the one card to begin with.
    static func screenRecordingJoinsHead(isShort: Bool, hasPlayerCard: Bool, hasScreenRecording: Bool,
                                         isOpen: Bool) -> Bool {
        isShort && hasPlayerCard && hasScreenRecording && !isOpen
    }

    static func contextRailVisible(width: CGFloat, status: MeetingStatus, factor: CGFloat) -> Bool {
        status == .completed && !isNarrow(width: width, factor: factor)
    }

    /// The side margin of the page and of its document: the gutter of every page, taken from the
    /// width of the page container. It is scaled already.
    static func headerHorizontalPadding(width: CGFloat, factor: CGFloat) -> CGFloat {
        TranscriberFluidLength.pageGutter.points(width: width, factor: factor)
    }

    /// The width of everything under the path row: the whole page up to the widest page, and a
    /// centred block of that width beyond it, so no part of a meeting grows without end.
    static func blockWidth(page: CGFloat, factor: CGFloat) -> CGFloat {
        min(page, TranscriberPageGrid.wideColumn * factor)
    }

    /// The reading column width the page may draw inside `available` points. Wide windows cap at
    /// the 760 point content column. A narrow window takes all but the page gutter on each side,
    /// so the text starts on the margin of the rows above it.
    static func contentColumnWidth(available: CGFloat, factor: CGFloat) -> CGFloat {
        guard !isNarrow(width: available, factor: factor) else {
            return max(available - 2 * headerHorizontalPadding(width: available, factor: factor), 0)
        }
        return min(available, MeetingPageMetrics.contentColumnWidth * factor)
    }

    /// The room the document is centred in. Beside the right column it gives up the gap between
    /// the two columns in place of its second gutter, so the text keeps the page gutter at its
    /// left edge and the column gap towards the rail.
    static func documentRoom(width: CGFloat, railWidth: CGFloat, factor: CGFloat) -> CGFloat {
        guard railWidth > 0 else { return max(width, 0) }
        let gutter = headerHorizontalPadding(width: width, factor: factor)
        let gap = TranscriberFluidLength.columnGap.points(width: width, factor: factor)
        return max(width - railWidth - gap + gutter, 0)
    }

    /// The finished page's column beside a rail of `railWidth`. The player, tabs and text take it,
    /// so none of them starts left of the title or touches the window edge.
    static func finishedColumnWidth(pageWidth: CGFloat, railWidth: CGFloat, factor: CGFloat) -> CGFloat {
        documentColumnWidth(available: documentRoom(width: pageWidth, railWidth: railWidth, factor: factor),
                            page: pageWidth, factor: factor)
    }

    /// Where the text of a meeting page starts, from the page's leading edge. The title, the date
    /// line, the player, the tabs, the notices and the text all stand on it. The column is centred
    /// in the room beside the right column and never closer to the edge than the page gutter.
    static func documentLeadingInset(width: CGFloat, railWidth: CGFloat, factor: CGFloat) -> CGFloat {
        let room = documentRoom(width: width, railWidth: railWidth, factor: factor)
        return max((room - documentColumnWidth(available: room, page: width, factor: factor)) / 2,
                   headerHorizontalPadding(width: width, factor: factor))
    }

    /// Where the title and the notes of a running recording start: the page margin, and never less
    /// than the room the whole block handle needs, so the plus and the grip stand beside the first
    /// line of a note at every zoom. Title and first line keep their one edge.
    static func recordingTextInset(width: CGFloat, factor: CGFloat) -> CGFloat {
        max(headerHorizontalPadding(width: width, factor: factor), notesHandleMargin(factor: factor))
    }

    /// The room the whole block handle needs left of the text, scaled once. The notes of a running
    /// recording leave at least this much, so the plus and the grip both show. Under it, as in the
    /// page gutter of a document, only the grip fits and the block menu starts with Insert below.
    static func notesHandleMargin(factor: CGFloat) -> CGFloat {
        NotesEditorMetrics.handleFullMargin * factor
    }

    /// The unzoomed room left of a text that starts at `inset`, which the block handles may use.
    static func handleRoom(inset: CGFloat, factor: CGFloat) -> CGFloat {
        guard factor > 0 else { return 0 }
        return min(max(inset / factor, 0), NotesEditorMetrics.handleOffset)
    }

    /// The leading edge of the page title in each state. A finished meeting follows its text, a
    /// meeting being processed follows its card, and a page of notes and a recording follow the notes.
    static func titleLeadingInset(status: MeetingStatus, width: CGFloat, railWidth: CGFloat,
                                  factor: CGFloat) -> CGFloat {
        let margin = headerHorizontalPadding(width: width, factor: factor)
        let available = max(width - 2 * margin, 0)
        switch status {
        case .completed:
            return documentLeadingInset(width: width, railWidth: railWidth, factor: factor)
        case .processing:
            return max((width - processingBannerWidth(available: available, factor: factor)) / 2, margin)
        case .noteOnly, .failed:
            return documentLeadingInset(width: width, railWidth: 0, factor: factor)
        case .recording:
            return recordingTextInset(width: width, factor: factor)
        }
    }

    /// The room the right column takes: the width of a side panel while it has something to show or
    /// may still get it, and none once loading ended without a row. It is scaled already.
    static func contextRailWidth(width: CGFloat, status: MeetingStatus, isKnownEmpty: Bool,
                                 factor: CGFloat) -> CGFloat {
        guard !isKnownEmpty, contextRailVisible(width: width, status: status, factor: factor) else { return 0 }
        return TranscriberFluidLength.sidePanel.points(width: width, factor: factor)
    }

    static func playerCardWidth(available: CGFloat, factor: CGFloat) -> CGFloat {
        contentColumnWidth(available: available, factor: factor)
    }

    /// The column of the notes document: the reading column, held inside the page gutter on both
    /// sides. The block grip hangs in that gutter. `page` is the width of the page container when
    /// `available` is only the room beside another column.
    static func documentColumnWidth(available: CGFloat, page: CGFloat? = nil, factor: CGFloat) -> CGFloat {
        let gutter = headerHorizontalPadding(width: page ?? available, factor: factor)
        let room = max(available - 2 * gutter, 0)
        return min(contentColumnWidth(available: available, factor: factor), room)
    }

    /// The text of a notes pane beside other panes: from `inset`, at most as wide as a reading
    /// column. The other side keeps the pane header's inset, so a narrow pane leaves the text as
    /// much width as it can.
    static func paneNotesColumnWidth(pane: CGFloat, inset: CGFloat, factor: CGFloat) -> CGFloat {
        let trailing = min(inset, MeetingPageMetrics.paneHeaderHorizontalPadding * factor)
        return min(max(pane - inset - trailing, 0), MeetingPageMetrics.contentColumnWidth * factor)
    }

    /// The processing banner caps at 960 points and shrinks to the available width, so it does not
    /// clip down to the 520 point window minimum.
    static func processingBannerWidth(available: CGFloat, factor: CGFloat) -> CGFloat {
        min(max(available, 0), MeetingPageMetrics.processingBannerMaxWidth * factor)
    }

    /// Unzoomed page width under which a finished page's bar has no room for the saved status
    /// beside the page name and its two lasting actions.
    static let savedStatusMinimumWidth: CGFloat = 480

    static func showsSavedStatus(width: CGFloat, factor: CGFloat) -> Bool {
        width <= 0 || width >= savedStatusMinimumWidth * factor
    }

    static func recordingFallsBackToSinglePane(width: CGFloat, factor: CGFloat) -> Bool {
        isNarrow(width: width, factor: factor)
    }

    static func transcriptFindBarWraps(width: CGFloat, factor: CGFloat) -> Bool {
        isNarrow(width: width, factor: factor)
    }

    /// The narrowest width the find controls need on one row: field, counter, arrows, speaker chip
    /// and the following indicator with their gaps.
    static func transcriptFindMinimumWidth(factor: CGFloat) -> CGFloat {
        let field = MeetingPageMetrics.transcriptSearchFieldWidth
        let counter = MeetingPageMetrics.railTalkTimeSize * 8
        let buttons = MeetingPageMetrics.transcriptFindButtonSize * 3
        let chip = MeetingPageMetrics.actionOwnerColumnWidth
        let following = MeetingPageMetrics.transcriptSpeakerColumnWidth
        let gaps = MeetingPageMetrics.transcriptFindGap * 5
        return (field + counter + buttons + chip + following + gaps) * factor
    }
}

/// Which meetings carry the Notes and Transcript tabs. Only a finished meeting has both documents.
/// A meeting being processed shows its notes under the progress card, a live meeting has its own
/// layout switch, and a note or a failed meeting has only the notes.
enum MeetingDocumentTabsPolicy {
    static func showsTabs(status: MeetingStatus) -> Bool {
        status == .completed
    }
}

// MARK: - 2. HEADER TEXT

enum MeetingHeaderText {
    /// Formatter construction loads ICU symbol tables, so the page keeps one for each locale and zone.
    private static let formatterLock = NSLock()
    nonisolated(unsafe) private static var formatters: [String: DateFormatter] = [:]

    /// The header metadata date and time, such as `9 Oct 2025 at 10:23`. Falls back to the stored
    /// start text when the value cannot be parsed.
    static func dateAndTime(
        startTime: String,
        locale: Locale = .current,
        timeZone: TimeZone = .current
    ) -> String {
        guard let date = MeetingBrowserLogic.parseDate(startTime) else {
            return MeetingBrowserLogic.formatStartTime(startTime, locale: locale, timeZone: timeZone)
        }
        let key = "\(locale.identifier)|\(timeZone.identifier)"
        formatterLock.lock()
        defer { formatterLock.unlock() }
        let formatter: DateFormatter
        if let cached = formatters[key] {
            formatter = cached
        } else {
            formatter = DateFormatter()
            formatter.locale = locale
            formatter.timeZone = timeZone
            formatter.dateFormat = "d MMM yyyy 'at' HH:mm"
            formatters[key] = formatter
        }
        return formatter.string(from: date)
    }

    /// The header duration line, such as `32m`.
    static func duration(seconds: Double) -> String? {
        MeetingsListFormatting.duration(seconds)
    }

    static func peopleCount(_ count: Int) -> String {
        count == 1 ? "1 person" : "\(count) people"
    }
}

// MARK: - 3. NOTES READING STRUCTURE

/// The reading metadata stored inside the notes markdown. Decisions are list items under the
/// Decisions heading with an optional trailing `[mm:ss]` source time. Action items are checkbox
/// items under the Action items heading with an optional trailing `{owner=Name, due=Label}`
/// metadata block. Chapter markers are lines that open with a `mm:ss` clock and a title, and the
/// reading surface hides them from the prose.
struct MeetingNotesStructure: Equatable {
    struct Decision: Equatable, Identifiable {
        let ordinal: Int
        let text: String
        let time: String?
        let line: Int

        var id: Int { line }

        var indexLabel: String {
            String(format: "%02d", ordinal)
        }
    }

    struct ActionItem: Equatable, Identifiable {
        let text: String
        let isDone: Bool
        let owner: String?
        let due: String?
        let line: Int

        var id: Int { line }
    }

    enum Section: Equatable {
        case decisions
        case actions
        case other
    }

    var decisions: [Decision] = []
    var actions: [ActionItem] = []
    var chapters: [ContextRailModel.Chapter] = []
    var chapterLines: Set<Int> = []

    var completedCount: Int { actions.filter(\.isDone).count }

    var completionLabel: String {
        "\(completedCount) of \(actions.count) complete"
    }

    var completionFraction: Double {
        guard !actions.isEmpty else { return 0 }
        return Double(completedCount) / Double(actions.count)
    }

    func decision(forLine line: Int) -> Decision? {
        decisions.first { $0.line == line }
    }

    func action(forLine line: Int) -> ActionItem? {
        actions.first { $0.line == line }
    }

    static func section(forHeading text: String) -> Section {
        let normalized = text
            .trimmingCharacters(in: CharacterSet(charactersIn: " #:*_"))
            .lowercased()
        switch normalized {
        case "decisions", "decision":
            return .decisions
        case "action items", "actions", "action item", "action":
            return .actions
        default:
            return .other
        }
    }

    static func parse(_ markdown: String) -> MeetingNotesStructure {
        var structure = MeetingNotesStructure()
        let normalized = markdown.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
        var section: Section = .other
        var inFence = false
        var decisionOrdinal = 0
        for (index, rawLine) in lines.enumerated() {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                inFence.toggle()
                continue
            }
            guard !inFence else { continue }
            if trimmed.hasPrefix("#") {
                if let chapter = ContextRailModel.chapter(inLine: trimmed) {
                    structure.chapters.append(chapter)
                    structure.chapterLines.insert(index)
                    continue
                }
                let heading = trimmed.drop(while: { $0 == "#" })
                section = Self.section(forHeading: String(heading))
                continue
            }
            if let chapter = ContextRailModel.chapter(inLine: trimmed), isMarkerLine(trimmed) {
                structure.chapters.append(chapter)
                structure.chapterLines.insert(index)
                continue
            }
            switch section {
            case .decisions:
                guard let body = listBody(in: rawLine) else { continue }
                let parsed = trailingTime(in: body)
                guard !parsed.text.isEmpty else { continue }
                decisionOrdinal += 1
                structure.decisions.append(
                    Decision(ordinal: decisionOrdinal, text: parsed.text, time: parsed.time, line: index)
                )
            case .actions:
                guard let item = checkboxItem(in: rawLine, line: index) else { continue }
                structure.actions.append(item)
            case .other:
                continue
            }
        }
        structure.chapters.sort { $0.seconds < $1.seconds }
        return structure
    }

    /// A chapter marker line starts with the clock, with or without leading list or heading
    /// punctuation, so an ordinary sentence that mentions a time never turns into a chapter.
    private static func isMarkerLine(_ line: String) -> Bool {
        var body = line
        while body.hasPrefix("#") { body = String(body.dropFirst()) }
        body = body.trimmingCharacters(in: .whitespaces)
        guard let first = body.first, first.isNumber else { return false }
        guard let space = body.firstIndex(where: { $0 == " " || $0 == "\t" }) else { return false }
        return ContextRailModel.clockSeconds(String(body[..<space])) != nil
    }

    static func listBody(in rawLine: String) -> String? {
        let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
        guard let first = trimmed.first else { return nil }
        if "-*+".contains(first) {
            let rest = trimmed.dropFirst()
            guard let next = rest.first, next == " " || next == "\t" else { return nil }
            return rest.trimmingCharacters(in: .whitespaces)
        }
        var index = trimmed.startIndex
        while index < trimmed.endIndex, trimmed[index].isNumber { index = trimmed.index(after: index) }
        if index > trimmed.startIndex, index < trimmed.endIndex, trimmed[index] == "." || trimmed[index] == ")" {
            let after = trimmed.index(after: index)
            guard after < trimmed.endIndex, trimmed[after] == " " || trimmed[after] == "\t" else { return nil }
            return trimmed[after...].trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    static func checkboxItem(in rawLine: String, line: Int) -> ActionItem? {
        guard let body = listBody(in: rawLine), body.hasPrefix("[") else { return nil }
        let chars = Array(body)
        guard chars.count >= 4, chars[2] == "]", chars[3] == " " || chars[3] == "\t" else { return nil }
        let mark = chars[1]
        guard mark == " " || mark == "x" || mark == "X" else { return nil }
        let remainder = String(chars.dropFirst(4)).trimmingCharacters(in: .whitespaces)
        let parsed = trailingMetadata(in: remainder)
        return ActionItem(text: parsed.text, isDone: mark != " ", owner: parsed.owner, due: parsed.due, line: line)
    }

    static func trailingTime(in body: String) -> (text: String, time: String?) {
        guard body.hasSuffix("]"), let open = body.lastIndex(of: "[") else { return (body, nil) }
        let token = String(body[body.index(after: open)..<body.index(before: body.endIndex)])
        guard let seconds = ContextRailModel.clockSeconds(token) else { return (body, nil) }
        let text = body[..<open].trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return (body, nil) }
        return (text, ContextRailModel.clockLabel(seconds: seconds, padMinutes: true))
    }

    static func trailingMetadata(in body: String) -> (text: String, owner: String?, due: String?) {
        guard body.hasSuffix("}"), let open = body.lastIndex(of: "{") else { return (body, nil, nil) }
        let inside = String(body[body.index(after: open)..<body.index(before: body.endIndex)])
        var owner: String?
        var due: String?
        for pair in inside.split(separator: ",") {
            let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { continue }
            let key = parts[0].trimmingCharacters(in: .whitespaces).lowercased()
            let value = parts[1].trimmingCharacters(in: .whitespaces)
            guard !value.isEmpty else { continue }
            if key == "owner" { owner = value }
            if key == "due" { due = value }
        }
        guard owner != nil || due != nil else { return (body, nil, nil) }
        let text = body[..<open].trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return (body, nil, nil) }
        return (text, owner, due)
    }

    /// The headings the reading surface gives their own row style, matched on the rendered text.
    static func actionItemsCompletionForHeading(_ text: String, in structure: MeetingNotesStructure) -> String? {
        guard section(forHeading: text) == .actions, !structure.actions.isEmpty else { return nil }
        return structure.completionLabel
    }
}

/// Whether a document draws times that point into a recording: a chapter line or a time link. A
/// page that does shows its player, which says so when the recording is not there.
enum MeetingSourceTimes {
    static func drawn(in notes: String) -> Bool {
        notes.contains("](#t=") || !ContextRailModel.chapters(fromNotes: notes).isEmpty
    }
}

// MARK: - 4. FOLLOWING PLAYBACK

enum TranscriptScrollMode: Equatable {
    case animated
    case jump
}

struct TranscriptFollowingState: Equatable {
    private(set) var isFollowing = true
    private(set) var isSuspended = false

    static let followingLabel = "Following playback"
    static let resumeLabel = "Resume following"

    mutating func manualScroll() {
        guard isFollowing else { return }
        isFollowing = false
        isSuspended = true
    }

    mutating func resume() {
        isFollowing = true
        isSuspended = false
    }

    /// A play state change starts following again from the active turn.
    mutating func playbackStarted() {
        resume()
    }

    func followsActiveTurn(isPlaying: Bool) -> Bool {
        isPlaying && isFollowing
    }

    var indicatorLabel: String {
        isSuspended ? Self.resumeLabel : Self.followingLabel
    }

    static func scrollMode(reduceMotion: Bool) -> TranscriptScrollMode {
        reduceMotion ? .jump : .animated
    }
}

// MARK: - 5. PROCESSING PROGRESS

enum MeetingProcessingBannerModel {
    static let title = ProgressStatusRow.processingTitle
    static let detail = ProgressStatusRow.processingDetail

    static func rows(
        audioSeconds: TimeInterval,
        transcriptExists: Bool,
        summaryState: ProgressStatusRow.SummaryState
    ) -> [ProgressStatusRow] {
        [
            ProgressStatusRow.recordingSaved(audioSeconds: audioSeconds),
            ProgressStatusRow.transcription(processedSeconds: nil, totalSeconds: audioSeconds, isDone: transcriptExists),
            ProgressStatusRow.summary(transcriptExists: transcriptExists, state: summaryState),
        ]
    }

    /// Where the summary stands in the processing run this page is showing.
    enum SummaryPipelineState: Equatable {
        case queued
        case summarizing
        case done
        case failed
    }

    /// Reads the summary step from the pipeline's own job state: a re-transcription reports
    /// its phase, and a confirmed stop reports its stage while the stop is in flight.
    static func summaryPipelineState(
        retranscriptionPhase: MeetingRetranscriptionProgress.Phase?,
        stage: MeetingProcessingStage?
    ) -> SummaryPipelineState {
        if let retranscriptionPhase {
            switch retranscriptionPhase {
            case .summarizing: return .summarizing
            case .completed: return .done
            case .failed: return .failed
            case .preparing, .transcribing, .diarizing, .cancelled: return .queued
            }
        }
        if stage == .summarizingNotes { return .summarizing }
        return .queued
    }

    /// The summary state a processing meeting shows: waiting until a transcript exists, then the
    /// queued state while the summary is queued and the summarizing state while it runs. Done is
    /// shown only when the pipeline reports that this run's summary finished.
    static func summaryState(
        transcriptExists: Bool,
        pipelineState: SummaryPipelineState
    ) -> ProgressStatusRow.SummaryState {
        guard transcriptExists else { return .queued }
        switch pipelineState {
        case .queued: return .queued
        case .summarizing: return .summarizing
        case .done: return .done
        case .failed: return .failed
        }
    }
}

/// What the page says about a second pass over the recording.
struct MeetingRetranscriptionNotice: Equatable {
    let style: TranscriberNotice.Style
    let title: String
    let message: String
    var rows: [ProgressStatusRow] = []

    static let runningTitle = "Transcribing again"
    static let stoppedTitle = "Transcription stopped"

    init(_ job: MeetingRetranscriptionProgress) {
        message = job.message
        switch job.phase {
        case .preparing, .transcribing, .diarizing, .summarizing:
            style = .progress
            title = Self.runningTitle
            rows = Self.rows(for: job)
        case .completed:
            style = .success
            title = "Done"
        case .cancelled:
            style = .info
            title = Self.stoppedTitle
        case .failed:
            style = .failure
            title = Self.stoppedTitle
        }
    }

    /// The transcription with the share the engine reports, then the summary written from it.
    private static func rows(for job: MeetingRetranscriptionProgress) -> [ProgressStatusRow] {
        let isDone = job.phase == .summarizing
        let share = min(max(job.fraction, 0), 1)
        let transcription = !isDone && share > 0
            ? ProgressStatusRow(id: "transcription", label: ProgressStatusRow.transcriptionLabel,
                                detail: "\(Int((share * 100).rounded())) percent", fraction: share, kind: .progress)
            : ProgressStatusRow.transcription(processedSeconds: nil, totalSeconds: 0, isDone: isDone)
        return [transcription, ProgressStatusRow.summary(transcriptExists: isDone, state: .summarizing)]
    }
}

// MARK: - 6. HEADER PERSON LINKS

enum MeetingHeaderPeople {
    /// The header stack shows up to three faces, then a +N overflow circle and the people count.
    static let visibleAvatars = 3

    static func overflowCount(_ count: Int) -> Int {
        max(count - visibleAvatars, 0)
    }

    static func avatarNames(_ names: [String]) -> [String] {
        Array(names.prefix(visibleAvatars))
    }
}

// MARK: - 7. RECORDING LAYOUT AND TRANSCRIPT SEEK

/// The per-status page rules: which states keep the editable manual notes pane and what the
/// action bar names them.
enum MeetingPageStatusPolicy {
    static func manualNotesEditable(status: MeetingStatus) -> Bool {
        status == .recording || status == .processing || status == .noteOnly || status == .failed
    }

    /// A recorded meeting has one name, whichever panes are open and in both capture modes.
    static func actionBarTitle(status: MeetingStatus, documentMode: MeetingDocumentMode) -> String {
        switch status {
        case .recording: return "Live meeting"
        case .processing, .noteOnly, .failed: return "My notes"
        case .completed: return documentMode == .transcript ? "Transcript" : "Notes"
        }
    }
}

/// The live recording layout chooser: notes only, side by side, or transcript only. The narrow
/// window falls back to one pane, keeping the chosen pane when one was chosen.
enum RecordingLayoutMode: String, CaseIterable, Hashable, Sendable {
    case notesOnly
    case sideBySide
    case transcriptOnly

    var title: String {
        switch self {
        case .notesOnly: return "Notes only"
        case .sideBySide: return "Side by side"
        case .transcriptOnly: return "Transcript only"
        }
    }

    var symbol: String {
        switch self {
        case .notesOnly: return "note.text"
        case .sideBySide: return "rectangle.split.2x1"
        case .transcriptOnly: return "text.alignleft"
        }
    }

    /// The layouts the path bar offers at this width: a narrow page shows one pane at a time.
    static func choices(width: CGFloat, factor: CGFloat) -> [RecordingLayoutMode] {
        MeetingPageLayout.recordingFallsBackToSinglePane(width: width, factor: factor)
            ? [.notesOnly, .transcriptOnly]
            : allCases
    }

    /// The name of a narrow page's segment, where each segment is one of the two panes.
    var paneTitle: String {
        self == .transcriptOnly ? "Transcript" : "Notes"
    }

    /// The layout a page actually draws at the given width: the narrow window never draws two panes.
    static func effective(_ mode: RecordingLayoutMode, width: CGFloat, factor: CGFloat) -> RecordingLayoutMode {
        guard MeetingPageLayout.recordingFallsBackToSinglePane(width: width, factor: factor) else { return mode }
        return mode == .transcriptOnly ? .transcriptOnly : .notesOnly
    }
}

/// One request from a decision, chapter or note time link to reveal a source time in the
/// transcript. The serial lets the same second be requested twice in a row.
struct TranscriptSeekRequest: Equatable {
    let serial: Int
    let seconds: TimeInterval
}

// MARK: - 7b. NEIGHBOURS

/// Which meeting stands above or below the open one.
enum MeetingPageOrder {
    /// The meeting `step` rows away, or nil at an end of the list.
    static func neighbour(of id: Int64, in order: [Int64], step: Int) -> Int64? {
        guard let index = order.firstIndex(of: id), order.indices.contains(index + step) else { return nil }
        return order[index + step]
    }

    /// The list's order when the meeting stands in it, and otherwise the whole library, which a
    /// meeting opened from search, Chat or a link belongs to. The list can be older than a delete,
    /// so a meeting the library no longer has is left out.
    static func order(containing id: Int64, listed: [Int64], library: [Int64]) -> [Int64] {
        guard listed.contains(id) else { return library }
        let known = Set(library)
        return listed.filter { $0 == id || known.contains($0) }
    }
}

// MARK: - 8. RENDER PREVIEW ENVIRONMENT

/// A player position the screenshot harness pins so a reference picture shows the approved
/// time, waveform and play state without a real recording. The running app never sets it.
struct MeetingPlayerRenderPreview: Equatable {
    var duration: TimeInterval = 1_920
    var currentTime: TimeInterval = 507
    var rate: Float = 1
    var isPlaying = false
    var peaks: [UInt8] = []
}

private struct MeetingPlayerRenderPreviewKey: EnvironmentKey {
    static let defaultValue: MeetingPlayerRenderPreview? = nil
}

private struct MeetingRecordingElapsedTextKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

/// The sound levels the screenshot harness pins, oldest first. The running app never sets them.
private struct MeetingRecordingRenderLevelsKey: EnvironmentKey {
    static let defaultValue: [CGFloat]? = nil
}

/// The initial document tab and find bar values the screenshot harness pins for the approved
/// transcript board. The running app never sets them.
struct MeetingTranscriptRenderFind: Equatable {
    var query: String
    var matchIndex: Int? = nil
}

private struct MeetingPageRenderDocumentModeKey: EnvironmentKey {
    static let defaultValue: MeetingDocumentMode? = nil
}

private struct MeetingTranscriptRenderFindKey: EnvironmentKey {
    static let defaultValue: MeetingTranscriptRenderFind? = nil
}

/// The person card index the screenshot harness opens on the approved Notes board. The running
/// app opens a card only on hover or a click.
struct MeetingPersonCardRender: Equatable {
    var personIndex: Int = 0
    /// The approved board copy the harness pins for the card's shared-meeting total.
    var meetingCount: Int? = nil
}

private struct MeetingPersonCardRenderKey: EnvironmentKey {
    static let defaultValue: MeetingPersonCardRender? = nil
}

private struct MeetingNotesEditorRenderKey: EnvironmentKey {
    static let defaultValue: NotesEditorRenderState? = nil
}

/// The render state of a live meeting's own notes editor, so a picture can pin its handle.
private struct MeetingManualNotesEditorRenderKey: EnvironmentKey {
    static let defaultValue: NotesEditorRenderState? = nil
}

/// The live pane a picture opens on a narrow page. A wide page keeps both panes.
private struct MeetingRecordingRenderPaneKey: EnvironmentKey {
    static let defaultValue: RecordingLayoutMode? = nil
}

/// The people count a picture draws with the keyboard ring. The running app never sets it.
private struct MeetingPageRenderRingsPeopleKey: EnvironmentKey {
    static let defaultValue = false
}

/// Every slot of the action bar a picture draws with the keyboard ring, for a gallery that
/// rings them all at once, which no keyboard focus can do. The running app never sets it.
private struct MeetingPageRenderRingsAllBarSlotsKey: EnvironmentKey {
    static let defaultValue = false
}

/// Opens a picture of a finished meeting on the person's own notes.
private struct MeetingPageRenderMyNotesKey: EnvironmentKey {
    static let defaultValue = false
}

/// Opens a picture of a finished meeting with its screen recording shown, as Show video leaves it.
private struct MeetingPageRenderScreenVideoKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var meetingRecordingRenderPane: RecordingLayoutMode? {
        get { self[MeetingRecordingRenderPaneKey.self] }
        set { self[MeetingRecordingRenderPaneKey.self] = newValue }
    }

    var meetingPageRenderRingsPeople: Bool {
        get { self[MeetingPageRenderRingsPeopleKey.self] }
        set { self[MeetingPageRenderRingsPeopleKey.self] = newValue }
    }

    var meetingPageRenderRingsAllBarSlots: Bool {
        get { self[MeetingPageRenderRingsAllBarSlotsKey.self] }
        set { self[MeetingPageRenderRingsAllBarSlotsKey.self] = newValue }
    }

    var meetingPageRenderShowsMyNotes: Bool {
        get { self[MeetingPageRenderMyNotesKey.self] }
        set { self[MeetingPageRenderMyNotesKey.self] = newValue }
    }

    var meetingPageRenderShowsScreenVideo: Bool {
        get { self[MeetingPageRenderScreenVideoKey.self] }
        set { self[MeetingPageRenderScreenVideoKey.self] = newValue }
    }

    var meetingPlayerRenderPreview: MeetingPlayerRenderPreview? {
        get { self[MeetingPlayerRenderPreviewKey.self] }
        set { self[MeetingPlayerRenderPreviewKey.self] = newValue }
    }

    /// The elapsed clock text a recording bar shows in the screenshot harness, so the approved
    /// timer value is drawn without waiting a live session's length.
    var meetingRecordingElapsedText: String? {
        get { self[MeetingRecordingElapsedTextKey.self] }
        set { self[MeetingRecordingElapsedTextKey.self] = newValue }
    }

    var meetingRecordingRenderLevels: [CGFloat]? {
        get { self[MeetingRecordingRenderLevelsKey.self] }
        set { self[MeetingRecordingRenderLevelsKey.self] = newValue }
    }

    var meetingPageRenderDocumentMode: MeetingDocumentMode? {
        get { self[MeetingPageRenderDocumentModeKey.self] }
        set { self[MeetingPageRenderDocumentModeKey.self] = newValue }
    }

    var meetingTranscriptRenderFind: MeetingTranscriptRenderFind? {
        get { self[MeetingTranscriptRenderFindKey.self] }
        set { self[MeetingTranscriptRenderFindKey.self] = newValue }
    }

    var meetingPersonCardRender: MeetingPersonCardRender? {
        get { self[MeetingPersonCardRenderKey.self] }
        set { self[MeetingPersonCardRenderKey.self] = newValue }
    }

    var meetingNotesEditorRender: NotesEditorRenderState? {
        get { self[MeetingNotesEditorRenderKey.self] }
        set { self[MeetingNotesEditorRenderKey.self] = newValue }
    }

    /// The render state of the live meeting's own notes editor, so a picture can pin its handle.
    var meetingManualNotesEditorRender: NotesEditorRenderState? {
        get { self[MeetingManualNotesEditorRenderKey.self] }
        set { self[MeetingManualNotesEditorRenderKey.self] = newValue }
    }
}


// MARK: - 20. PAGE ACTIONS

/// The actions beside the meeting tabs, each belonging to the open tab. Copy and Ask are page
/// actions that the header bar carries once, so they have no case here.
enum MeetingTabAction: String, CaseIterable, Sendable {
    case template
    case regenerate
    /// Starts the person's own notes beside a summary. The row carries it only while there are none.
    case addNotes = "add-notes"
    case addToNotes = "add-to-notes"
    case export

    static func actions(for mode: MeetingDocumentMode, offersAddNotes: Bool = false) -> [MeetingTabAction] {
        switch mode {
        case .notes: return offersAddNotes ? [.template, .regenerate, .addNotes, .export] : [.template, .regenerate, .export]
        case .transcript: return [.addToNotes, .export]
        }
    }

    /// A changed template renames Regenerate. No action has a shorter name, so a narrow row drops
    /// the glyphs or takes a second line and never cuts a word.
    func title(hasTemplateChange: Bool) -> String {
        switch self {
        case .template: return "Template"
        case .regenerate:
            return hasTemplateChange ? "Apply template" : "Regenerate summary"
        case .addNotes: return "Add notes"
        case .addToNotes: return "Add to notes"
        case .export: return "Export"
        }
    }

    var symbol: String {
        switch self {
        case .template: return "rectangle.split.3x1"
        case .regenerate: return "arrow.clockwise"
        case .addNotes, .addToNotes: return "plus"
        case .export: return "square.and.arrow.up"
        }
    }
}

/// One turn that Add to notes can quote, with its place in the recording when that is known.
struct TranscriptQuoteTurn: Equatable {
    let id: Int
    let text: String
    let offset: TimeInterval?
}

enum MeetingTranscriptExcerpt {
    /// The turn the button above the transcript quotes: the one that plays, else the match the find
    /// bar stands on. With neither there is no line the person means.
    static func quoted(playing: Int?, currentMatch: Int?, in messages: [TranscriptChatMessage],
                       offsets: [Int: TimeInterval]) -> TranscriptQuoteTurn? {
        for id in [playing, currentMatch].compactMap({ $0 }) {
            if let message = messages.first(where: { $0.id == id }), let turn = turn(message, offsets: offsets) { return turn }
        }
        return nil
    }

    static func turn(_ message: TranscriptChatMessage, offsets: [Int: TimeInterval]) -> TranscriptQuoteTurn? {
        let text = message.text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : TranscriptQuoteTurn(id: message.id, text: text, offset: offsets[message.id])
    }

    /// The note with the quote on a paragraph of its own at the end.
    static func appending(_ turn: TranscriptQuoteTurn, to notes: String) -> String {
        let quote: String
        if let offset = turn.offset {
            let seconds = max(Int(offset), 0)
            quote = quoteBlock(excerpt: turn.text, timestamp: ContextRailModel.clockLabel(seconds: TimeInterval(seconds), padMinutes: true),
                               seconds: seconds)
        } else {
            quote = "> \(turn.text)"
        }
        let base = notes.trimmingCharacters(in: .newlines)
        return (base.isEmpty ? "" : base + "\n\n") + quote + "\n"
    }

    /// The quote block Add to notes inserts: the excerpt and the same seek link.
    static func quoteBlock(excerpt: String, timestamp: String, seconds: Int) -> String {
        "> \(excerpt) [\(timestamp)](#t=\(seconds))"
    }
}
