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

    static func contextRailVisible(width: CGFloat, status: MeetingStatus, factor: CGFloat) -> Bool {
        status == .completed && !isNarrow(width: width, factor: factor)
    }

    static func headerHorizontalPadding(width: CGFloat, factor: CGFloat) -> CGFloat {
        let base = isNarrow(width: width, factor: factor)
            ? MeetingPageMetrics.narrowHeaderPadding
            : MeetingPageMetrics.headerHorizontalPadding
        return base * factor
    }

    /// The reading column width the page may draw inside `available` points. Wide windows cap at
    /// the 760 point content column and narrow windows at the 624 point narrow column.
    static func contentColumnWidth(available: CGFloat, factor: CGFloat) -> CGFloat {
        let base = isNarrow(width: available, factor: factor)
            ? MeetingPageMetrics.narrowContentColumnWidth
            : MeetingPageMetrics.contentColumnWidth
        return min(available, base * factor)
    }

    static func playerCardWidth(available: CGFloat, factor: CGFloat) -> CGFloat {
        contentColumnWidth(available: available, factor: factor)
    }

    /// The processing banner caps at 960 points and the editable notes at 760 points, shrinking to
    /// the available width so neither clips down to the 520 point window minimum.
    static func processingBannerWidth(available: CGFloat, factor: CGFloat) -> CGFloat {
        min(max(available, 0), MeetingPageMetrics.processingBannerMaxWidth * factor)
    }

    static func processingNotesWidth(available: CGFloat, factor: CGFloat) -> CGFloat {
        min(max(available, 0), MeetingPageMetrics.processingNotesMaxWidth * factor)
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

// MARK: - 2. HEADER TEXT

enum MeetingHeaderText {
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
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateFormat = "d MMM yyyy 'at' HH:mm"
        return formatter.string(from: date)
    }

    /// The header duration line, such as `32 min`.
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
            ProgressStatusRow.transcription(processedSeconds: nil, totalSeconds: audioSeconds),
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

    static func actionBarTitle(status: MeetingStatus, documentMode: MeetingDocumentMode) -> String {
        switch status {
        case .recording: return "Live notes"
        case .processing: return "My notes"
        case .completed: return documentMode == .transcript ? "Transcript" : "Notes"
        case .noteOnly, .failed: return "Notes"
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

extension EnvironmentValues {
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
}


// MARK: - 20. ACTION BAR PATTERNS

/// The page-level action rows and footers from the Actions board: the same always-visible
/// pattern beside the meeting tabs, on the transcript tab and on the All meetings list.
enum MeetingActionBarPattern {
    static let notesPageActions = ["Template", "Regenerate summary", "Copy", "Export", "Ask"]
    static let notesCompactPageActions = ["Template", "Regenerate", "Copy", "Export", "Ask"]
    static let transcriptPageActions = ["Add to notes", "Copy", "Export", "Ask"]
    static let allMeetingsPageActions = ["New folder", "Move", "Copy notes", "Export", "Ask"]
    static let notesFooterActions = ["Copy notes", "Ask", "Actions"]
    static let transcriptFooterActions = ["Copy transcript", "Ask", "Actions"]
    static let allMeetingsFooterActions = ["Open meeting", "Ask", "Actions"]
    static let notesFooterKeys = ["⇧⌘C", "⌘J", "⌘K"]
    static let transcriptFooterKeys = ["⇧⌘C", "⌘J", "⌘K"]
    static let allMeetingsFooterKeys = ["↵", "⌘J", "⌘K"]
    static let notesFooterTitle = "Notes"
    static let transcriptFooterTitle = "Transcript"
    static let allMeetingsFooterTitle = "All meetings"
    static let savedStatusLabel = "Saved on this Mac"
    static let savingStatusLabel = "Saving"
    static let transcriptCardWidth: CGFloat = 792
    static let transcriptHeaderHeight: CGFloat = NotesEditorMetrics.cardHeaderHeight
    static let transcriptFindRowHeight: CGFloat = NotesEditorMetrics.transcriptFindRowHeight
    static let transcriptRowHeight: CGFloat = NotesEditorMetrics.transcriptRowHeight
    static let transcriptSpeakerColumnWidth: CGFloat = NotesEditorMetrics.transcriptSpeakerColumnWidth
    static let meetingsCardWidth: CGFloat = 792
    static let meetingsHeaderHeight: CGFloat = NotesEditorMetrics.cardHeaderHeight
    static let meetingsSearchRowHeight: CGFloat = NotesEditorMetrics.meetingsSearchRowHeight
    static let meetingsRowHeight: CGFloat = NotesEditorMetrics.meetingsRowHeight
    static let meetingsFooterHeight: CGFloat = NotesEditorMetrics.actionFooterHeight
    static let transcriptFooterHeight: CGFloat = NotesEditorMetrics.actionFooterHeight
    static let meetingsSearchPlaceholder = "Search meetings and folders…"
    static let meetingsSortLabel = "Last meeting"
    static let meetingsViewSegments = ["Grid", "List", "Panel"]
    static let transcriptFindPlaceholder = "Find in transcript"
    static let transcriptSpeakerFilter = "All speakers"
    static let transcriptFollowLabel = "Follow playback"

    /// The quote block an Add to notes action inserts: the excerpt and the same seek link.
    static func transcriptQuoteBlock(excerpt: String, timestamp: String, seconds: Int) -> String {
        "> \(excerpt) [\(timestamp)](#t=\(seconds))"
    }

    static func seekSeconds(timestamp: String) -> Int? {
        let parts = timestamp.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 || parts.count == 3 else { return nil }
        if parts.count == 2 { return parts[0] * 60 + parts[1] }
        return parts[0] * 3_600 + parts[1] * 60 + parts[2]
    }
}
