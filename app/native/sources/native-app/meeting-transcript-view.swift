// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Transcript View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The transcript of a finished meeting: its turns, the find bar, the speaker filter and the state
// that follows the player.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

// MARK: - 2. TRANSCRIPT CHAT MESSAGE
struct TranscriptChatMessage: Identifiable, Equatable {
    let id: Int
    let timestamp: String?
    let speaker: String?
    let text: String
    /// The ordinal of the stored line this message was read from, when one line can give
    /// several turns; nil when the message is the line itself.
    var sourceLine: Int? = nil

    var isUser: Bool {
        speaker?.localizedCaseInsensitiveCompare("You") == .orderedSame
    }

    static func messages(from transcript: String, startingAt firstID: Int = 0) -> [TranscriptChatMessage] {
        let normalized = transcript.replacingOccurrences(of: "\r\n", with: "\n")
        let rawLines = normalized
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)

        var messages: [TranscriptChatMessage] = []
        for rawLine in rawLines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            let parsed = parseLine(line, id: firstID + messages.count)
            messages.append(parsed)
        }

        return messages
    }

    private static func parseLine(_ line: String, id: Int) -> TranscriptChatMessage {
        if line.hasPrefix("["),
           let timestampEnd = line.firstIndex(of: "]") {
            let timestamp = String(line[line.index(after: line.startIndex)..<timestampEnd])
            let remainderStart = line.index(after: timestampEnd)
            let remainder = line[remainderStart...]
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let speakerText = splitSpeakerAndText(remainder)
            return TranscriptChatMessage(
                id: id,
                timestamp: timestamp.isEmpty ? nil : timestamp,
                speaker: speakerText.speaker,
                text: speakerText.text
            )
        }

        let speakerText = splitSpeakerAndText(line)
        return TranscriptChatMessage(
            id: id,
            timestamp: nil,
            speaker: speakerText.speaker,
            text: speakerText.text
        )
    }

    private static func splitSpeakerAndText(_ text: String) -> (speaker: String?, text: String) {
        guard let separator = text.firstIndex(of: ":") else {
            return (nil, text)
        }

        let candidate = text[..<separator].trimmingCharacters(in: .whitespacesAndNewlines)
        guard isLikelySpeakerLabel(candidate) else {
            return (nil, text)
        }

        let bodyStart = text.index(after: separator)
        let body = text[bodyStart...].trimmingCharacters(in: .whitespacesAndNewlines)
        return (candidate, body.isEmpty ? text : body)
    }

    static func isLikelySpeakerLabel(_ label: String) -> Bool {
        guard !label.isEmpty, label.count <= 32 else { return false }
        if label.localizedCaseInsensitiveCompare("You") == .orderedSame { return true }
        if label.localizedCaseInsensitiveCompare("Others") == .orderedSame { return true }
        if label.localizedCaseInsensitiveCompare("Multiple speakers") == .orderedSame { return true }
        if label.localizedCaseInsensitiveCompare("Unknown speaker") == .orderedSame { return true }
        if label.range(of: #"^Speaker\s+\d+$"#, options: [.regularExpression, .caseInsensitive]) != nil {
            return true
        }
        // In-room speakers from microphone diarization; unnumbered when not attributable.
        if label.range(of: #"^Local speaker(\s+\d+)?$"#, options: [.regularExpression, .caseInsensitive]) != nil {
            return true
        }
        return false
    }
}

extension TranscriptChatMessage {
    /// The first line of a transcript always opens a turn, and after that a turn
    /// opens only when the speaker changes, so a run of lines from one speaker
    /// carries a single header instead of repeating it line by line.
    static func startsSpeakerTurn(at index: Int, in messages: [TranscriptChatMessage]) -> Bool {
        guard index > 0, index < messages.count else { return index == 0 }
        return messages[index].speaker != messages[index - 1].speaker
    }
}

// MARK: - 3. TRANSCRIPT FIND
/// The counting, filtering and stepping rules behind the find bar, kept free of
/// view state so they can be checked without a rendered transcript.
enum TranscriptFind {
    /// Where Command F should send the reader, by the page that is open.
    enum CommandFTarget: Equatable {
        case transcriptFind
        case settingsSearch
        case globalSearch
    }

    /// Whether an open meeting has a find field that can answer Command F.
    static func offersFind(status: MeetingStatus, transcript: String) -> Bool {
        // A meeting being processed shows a waiting state where the find field would be.
        status != .recording && status != .processing && !transcript.isEmpty
    }

    static func commandFTarget(meetingOpen: Bool, settingsOpen: Bool = false, shift: Bool) -> CommandFTarget {
        // Shift makes the shortcut mean the window-wide search no matter where the reader is.
        if shift { return .globalSearch }
        if settingsOpen { return .settingsSearch }
        return meetingOpen ? .transcriptFind : .globalSearch
    }

    static func visibleMessages(_ messages: [TranscriptChatMessage], speaker: String?) -> [TranscriptChatMessage] {
        guard let speaker else { return messages }
        return messages.filter { $0.speaker == speaker }
    }

    /// Speakers are listed in the order they first talk, so the menu mirrors the transcript.
    static func speakers(in messages: [TranscriptChatMessage]) -> [String] {
        var seen = Set<String>()
        var ordered: [String] = []
        for message in messages {
            guard let speaker = message.speaker, seen.insert(speaker).inserted else { continue }
            ordered.append(speaker)
        }
        return ordered
    }

    static func matchIDs(in messages: [TranscriptChatMessage], query: String, speaker: String?) -> [Int] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return messages
            .filter { message in
                guard speaker == nil || message.speaker == speaker else { return false }
                return message.text.range(of: trimmed, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }
            .map(\.id)
    }

    /// One step through the matches in either direction, wrapping at both ends.
    /// A reader who has not stepped yet starts at the first match going forward and
    /// at the last one going backward, which is what the arrow beside the counter promises.
    static func step(from index: Int?, count: Int, forward: Bool) -> Int? {
        guard count > 0 else { return nil }
        guard let index else { return forward ? 0 : count - 1 }
        let next = forward ? index + 1 : index - 1
        if next < 0 { return count - 1 }
        if next >= count { return 0 }
        return next
    }

    static func counterLabel(index: Int?, count: Int) -> String {
        guard count > 0 else { return "No matches" }
        return "\((index ?? 0) + 1) of \(count)"
    }
}

// MARK: - 4. MEETING TRANSCRIPT VIEW

/// Places a transcript line inside the saved recording. A line stamped `mm:ss` is already a
/// meeting-relative offset. A line stamped with a clock time such as `HH:mm:ss` sits at the
/// distance between two clocks on the meeting's day.
enum TranscriptPlayback {
    /// Seconds into the recording for a transcript time, or nil when it cannot be placed. The line
    /// carries a clock time and the recording stood still in every pause.
    static func offset(
        lineTime: String,
        meetingStart: Date,
        pauses: MeetingPauses = MeetingPauses(),
        recordingDuration: TimeInterval,
        calendar: Calendar
    ) -> TimeInterval? {
        guard let lineSecond = TranscriptTimeBase.seconds(ofStamp: lineTime) else { return nil }
        let start = calendar.dateComponents([.hour, .minute, .second], from: meetingStart)
        let startSecond = (start.hour ?? 0) * 3600 + (start.minute ?? 0) * 60 + (start.second ?? 0)
        var delta = TimeInterval(lineSecond - startSecond)
        // A line stamped earlier in the day belongs to the previous evening, which only a
        // meeting that ran across midnight can produce.
        if delta < 0 { delta += 86_400 }
        delta = pauses.recordedSeconds(forClock: delta, from: meetingStart)
        guard delta >= 0, delta <= recordingDuration else { return nil }
        return delta
    }

    /// Seconds into the recording for a time the notes name. The notes take their times from the
    /// transcript, on the clock or from zero. Most times fit the recording in one reading only. Around
    /// midnight a time can fit both, and then the lines it was taken from decide.
    static func place(ofSourceTime seconds: TimeInterval, in meeting: MeetingRecord, calendar: Calendar = .current) -> TimeInterval {
        guard meeting.durationSeconds > 0, seconds < 86_400,
              let start = MeetingBrowserLogic.parseDate(meeting.startTime) else { return seconds }
        let clock = (Int(seconds) - TranscriptTimeBase.secondOfDay(start, in: calendar.timeZone) + 86_400) % 86_400
        let place = meeting.pauses.recordedSeconds(forClock: TimeInterval(clock), from: start)
        guard place <= meeting.durationSeconds + 2 else { return seconds }
        guard seconds <= meeting.durationSeconds else { return place }
        // Each session of a resumed meeting has its own reading, so the one with this very time goes first.
        let sessions = TranscriptTimeBase.sessions(of: meeting.rawTranscript).map { session in
            session.components(separatedBy: "\n")
                .compactMap { TranscriptTimeBase.seconds(ofLine: $0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        }
        guard meeting.source != .audioImport,
              let stamps = sessions.first(where: { $0.contains(Int(seconds)) }) ?? sessions.first(where: { !$0.isEmpty }),
              !TranscriptTimeBase.countsFromZero(stamps: stamps, start: start, pauses: meeting.pauses,
                                                 recordedLength: meeting.durationSeconds, timeZone: calendar.timeZone)
        else { return seconds }
        return place
    }

    /// Seconds into the recording for every line that has a place in it, by message. Text that
    /// counts from 00:00:00 is read as it stands, one session at a time: a resumed meeting can hold
    /// one session on the clock and one that a pass wrote.
    static func offsets(
        in messages: [TranscriptChatMessage], meetingStart: Date?, pauses: MeetingPauses = MeetingPauses(),
        recordedLength: TimeInterval = 0, isImported: Bool = false, calendar: Calendar = .current
    ) -> [Int: TimeInterval] {
        var offsets: [Int: TimeInterval] = [:]
        offsets.reserveCapacity(messages.count)
        let sessions = messages.split { $0.timestamp == nil && TranscriptTimeBase.isResumeMark($0.text) }
        for session in sessions {
            let stamps = session.compactMap { $0.timestamp.flatMap { TranscriptTimeBase.seconds(ofStamp: $0) } }
            let fromZero = isImported || meetingStart.map {
                TranscriptTimeBase.countsFromZero(stamps: stamps, start: $0, pauses: pauses,
                                                  recordedLength: recordedLength, timeZone: calendar.timeZone)
            } ?? false
            for message in session {
                guard let timestamp = message.timestamp else { continue }
                if let relative = relativeOffset(timestamp) {
                    offsets[message.id] = relative
                } else if fromZero {
                    offsets[message.id] = TranscriptTimeBase.seconds(ofStamp: timestamp).map(TimeInterval.init)
                } else if let meetingStart {
                    offsets[message.id] = offset(lineTime: timestamp, meetingStart: meetingStart, pauses: pauses,
                                                 recordingDuration: .infinity, calendar: calendar)
                }
            }
        }
        return offsets
    }

    /// The time a turn shows: `00:05` or `1:02:03` into the recording. A line without a place in
    /// it shows none, because its stored clock time would read as a length.
    static func timeLabel(_ timestamp: String?, offset: TimeInterval?) -> String? {
        guard let timestamp, let seconds = offset ?? relativeOffset(timestamp) else { return nil }
        return ContextRailModel.clockLabel(seconds: seconds, padMinutes: true)
    }

    /// Seconds for a meeting-relative `mm:ss` timestamp such as `08:24`, or nil when the text
    /// is not one. A clock time with hours keeps the clock arithmetic instead.
    static func relativeOffset(_ text: String) -> TimeInterval? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        var values: [Int] = []
        for part in parts {
            guard part.count <= 2, part.allSatisfy(\.isNumber), let value = Int(part) else { return nil }
            values.append(value)
        }
        guard values[1] < 60 else { return nil }
        return TimeInterval(values[0] * 60 + values[1])
    }

    /// The message id being spoken at a playback time: the last line whose offset is at or before it.
    static func activeLineID(at time: TimeInterval, lines: [(id: Int, offset: TimeInterval)]) -> Int? {
        lines.last { $0.offset <= time }?.id
    }
}

struct MeetingTranscriptView: View {
    /// Unzoomed width the find field shrinks to before the speaker chip wraps.
    static let findFieldNarrowWidth: CGFloat = 200
    /// Unzoomed column widths under which the time and speaker columns draw narrower, and under
    /// which the speaker stands above the words, because the words would have no room beside them.
    /// The second lies under the column of the smallest window at 150 percent.
    nonisolated static let compactGutterWidth: CGFloat = 480
    nonisolated static let stackedSpeakerWidth: CGFloat = 288

    /// A column of zero was not measured yet and keeps the full three columns.
    nonisolated static func turnLayout(columnWidth: CGFloat, factor: CGFloat) -> TranscriberTranscriptTurn.Layout {
        guard columnWidth > 0 else { return .gutter }
        if columnWidth < stackedSpeakerWidth * factor { return .stacked }
        return columnWidth < compactGutterWidth * factor ? .compactGutter : .gutter
    }

    let transcript: String
    var citationRange: NSRange? = nil
    var speakerNames: MeetingSpeakerNamesModel?
    // The words a search opened the meeting with, shown in the find bar so the reader
    // can step through the rest of the matches.
    var presetFindQuery: String?
    var findFocusRequest: Int = 0
    /// The recording's transport, shared with the player in the header above, and where the
    /// meeting started, which turns a clock line into a place in that recording.
    var playback: MeetingPlaybackModel? = nil
    var meetingStart: Date? = nil
    var pauses = MeetingPauses()
    /// The stored length and an import tell whether the times count from 00:00:00.
    var recordedLength: TimeInterval = 0
    var isImported = false
    /// True while the page around the transcript scrolls as a whole. The list then shows every
    /// line, and the page brings a target into view.
    var scrollsWithPage = false
    /// A source time a decision, chapter or note time link asked the transcript to reveal.
    var seekRequest: TranscriptSeekRequest? = nil
    /// The people picker each row's speaker opens, or nil when the page offers none.
    var speakerSections: ((TranscriptChatMessage) -> [TranscriberActionSection])? = nil
    /// Receives the turn Add to notes above the transcript would quote, or nil.
    var onQuoteTurn: (TranscriptQuoteTurn?) -> Void = { _ in }
    /// Quotes one row in the notes.
    var onAddToNotes: ((TranscriptQuoteTurn) -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.meetingPlayerRenderPreview) private var playerPreview
    @Environment(\.meetingTranscriptRenderFind) private var renderFind
    @State private var messages: [TranscriptChatMessage]
    @State private var columnWidth: CGFloat = 0
    /// Read once per transcript, because parsing a clock time for every line on every render would
    /// run at the playback clock's own rate.
    @State private var lineOffsets: [Int: TimeInterval] = [:]
    @State private var findQuery = ""
    @State private var findSpeaker: String?
    @State private var findIndex: Int?
    /// The rows that hold the query, read once per change of the query, the speaker or the text.
    @State private var matchIDs: [Int] = []
    @State private var pendingRenderFindIndex: Int?
    @State private var following = TranscriptFollowingState()
    @State private var activeTurnID: Int?
    @State private var programmaticScrollUntil: Date = .distantPast
    @FocusState private var findFocused: Bool
    @State private var listHeight: CGFloat = 0
    /// The row the page around the list was last asked to show.
    @State private var pageTarget: (id: Int, serial: Int, animated: Bool)?

    init(
        transcript: String,
        citationRange: NSRange? = nil,
        speakerNames: MeetingSpeakerNamesModel? = nil,
        presetFindQuery: String? = nil,
        findFocusRequest: Int = 0,
        playback: MeetingPlaybackModel? = nil,
        meetingStart: Date? = nil,
        pauses: MeetingPauses = MeetingPauses(),
        recordedLength: TimeInterval = 0,
        isImported: Bool = false,
        scrollsWithPage: Bool = false,
        seekRequest: TranscriptSeekRequest? = nil,
        speakerSections: ((TranscriptChatMessage) -> [TranscriberActionSection])? = nil,
        onQuoteTurn: @escaping (TranscriptQuoteTurn?) -> Void = { _ in },
        onAddToNotes: ((TranscriptQuoteTurn) -> Void)? = nil
    ) {
        self.speakerSections = speakerSections
        self.onQuoteTurn = onQuoteTurn
        self.onAddToNotes = onAddToNotes
        self.transcript = transcript
        self.citationRange = citationRange
        self.speakerNames = speakerNames
        self.presetFindQuery = presetFindQuery
        self.findFocusRequest = findFocusRequest
        self.playback = playback
        self.meetingStart = meetingStart
        self.pauses = pauses
        self.recordedLength = recordedLength
        self.isImported = isImported
        self.scrollsWithPage = scrollsWithPage
        self.seekRequest = seekRequest
        let parsed = TranscriptTurns.cachedTurns(from: transcript)
        _messages = State(initialValue: parsed)
        _lineOffsets = State(initialValue: TranscriptPlayback.offsets(
            in: parsed, meetingStart: meetingStart, pauses: pauses, recordedLength: recordedLength, isImported: isImported))
    }

    var body: some View {
        ScrollViewReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                if !messages.isEmpty {
                    findBar(proxy: proxy)
                        .background {
                            // Command F reaches the field on a page scrolled past it too.
                            if findFocusRequest > 0 { MeetingPageRevealer(serial: findFocusRequest) }
                        }
                }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if messages.isEmpty {
                            Text("No transcript available")
                                .font(TranscriberTheme.body())
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .frame(maxWidth: TranscriberTheme.readingWidth, alignment: .leading)
                                .padding(TranscriberTheme.spacing24)
                        } else {
                            let shownMessages = TranscriptFind.visibleMessages(messages, speaker: findSpeaker)
                            let cited = citedMessageID
                            let active = effectiveActiveTurnID
                            ForEach(shownMessages) { message in
                                transcriptTurn(message, cited: cited, active: active)
                                    .background {
                                        if let pageTarget, pageTarget.id == message.id {
                                            MeetingPageRevealer(serial: pageTarget.serial, animated: pageTarget.animated)
                                        }
                                    }
                                    .id(message.id)
                            }
                        }
                    }
                    .padding(.vertical, TranscriberTheme.spacing8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0 }
                }
                .frame(minHeight: scrollsWithPage ? listHeight : nil)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { columnWidth = $0 }
                .background(TranscriptScrollObserver { _ in
                    handleScrollOffset()
                })
                .overlay(alignment: .topLeading) {
                    if let playback, playerPreview == nil {
                        TranscriptPlaybackObserver(playback: playback, lines: playbackLines) { id, playing in
                            handleActiveTurn(id, playing: playing, proxy: proxy)
                        }
                        .frame(width: 0, height: 0)
                    }
                }
                .onAppear {
                    if let id = citedMessageID {
                        markProgrammaticScroll()
                        bring(id, proxy: proxy)
                    }
                    if let renderFind, findQuery.isEmpty {
                        pendingRenderFindIndex = renderFind.matchIndex
                        findQuery = renderFind.query
                    } else {
                        applyPresetFindQuery(proxy: proxy)
                    }
                    // The page builds the transcript when it is first needed, so a request that
                    // opened it is already waiting here.
                    if seekRequest != nil { applySeekRequest(proxy: proxy, animated: false) }
                    if findFocusRequest > 0 { DispatchQueue.main.async { findFocused = true } }
                }
                .onChange(of: citationRange) { _, _ in
                    if let id = citedMessageID {
                        markProgrammaticScroll()
                        bring(id, proxy: proxy)
                    }
                }
                .onChange(of: presetFindQuery) { _, _ in applyPresetFindQuery(proxy: proxy) }
                .onChange(of: transcript) { _, newTranscript in
                    let parsed = TranscriptTurns.cachedTurns(from: newTranscript)
                    messages = parsed
                    lineOffsets = offsets(in: parsed)
                    readMatches()
                    findIndex = matchIDs.isEmpty ? nil : min(findIndex ?? 0, matchIDs.count - 1)
                }
                .onChange(of: meetingStart) { _, _ in lineOffsets = offsets(in: messages) }
                .onChange(of: pauses) { _, _ in lineOffsets = offsets(in: messages) }
                .onChange(of: recordedLength) { _, _ in lineOffsets = offsets(in: messages) }
                .onChange(of: seekRequest?.serial) { _, _ in
                    applySeekRequest(proxy: proxy)
                }
            }
            .onChange(of: findFocusRequest) { _, _ in findFocused = true }
            // A new query or a narrower speaker list renumbers the matches, so the page stands on
            // the first of them while the caret stays in the field. A render-only preset supplies
            // the step that belongs to its own query as the query lands.
            .onChange(of: findQuery) { _, _ in
                readMatches()
                selectMatch(pendingRenderFindIndex ?? 0, proxy: proxy)
                pendingRenderFindIndex = nil
            }
            .onChange(of: findSpeaker) { _, _ in
                readMatches()
                selectMatch(0, proxy: proxy)
            }
            .onChange(of: quotedTurn, initial: true) { _, turn in onQuoteTurn(turn) }
        }
    }

    // MARK: - Turns

    private var highlightTerms: [String] {
        TranscriberSearchHighlightLogic.terms(in: findQuery)
    }

    @ViewBuilder
    private func transcriptTurn(_ message: TranscriptChatMessage, cited: Int?, active: Int?) -> some View {
        let speakerTitle = MeetingSpeakerChip.title(label: message.speaker, model: speakerNames)
        let offset = lineOffsets[message.id]
        let timeAction: (() -> Void)? = {
            guard let playback, let offset else { return nil }
            if playerPreview == nil, playback.duration > 0, offset > playback.duration { return nil }
            return {
                markProgrammaticScroll()
                playback.seek(toTime: offset)
                if !playback.isPlaying { playback.toggle() }
            }
        }()
        let time = TranscriptPlayback.timeLabel(message.timestamp, offset: offset)
        let addToNotes: (() -> Void)? = onAddToNotes.flatMap { add in
            MeetingTranscriptExcerpt.turn(message, offsets: lineOffsets).map { turn in { add(turn) } }
        }
        let timeControl = time.map { time in
            AnyView(
                TranscriberTimeLink(time: time, verb: .play, isActive: message.id == active,
                               showsGlyph: timeAction != nil, action: timeAction)
            )
        }
        let turn = TranscriberTranscriptTurn(
            time: time,
            speaker: speakerTitle,
            text: message.text,
            avatarName: speakerTitle,
            layout: Self.turnLayout(columnWidth: columnWidth, factor: TranscriberTheme.zoom.factor),
            highlightTerms: highlightTerms,
            isActive: message.id == active,
            isCurrentMatch: message.id == currentMatchID,
            isCited: message.id == cited,
            timeVerb: .play,
            timeAction: timeAction,
            timeLink: timeControl,
            speakerTrigger: speakerSections.flatMap {
                TranscriptSpeakerPicker.trigger(itemID: "transcript-speaker-\(message.id)",
                                                speaker: speakerTitle, sections: $0(message))
            },
            onAddToNotes: addToNotes
        )
        let title = time.map { "\(speakerTitle) \($0)" } ?? speakerTitle
        return turn.transcriberItemContextMenu(
            itemID: "transcript-bubble-\(message.id)",
            title: title,
            lazySections: {
                var actions = [
                    TranscriberAction(id: "copy", title: "Copy", symbol: "doc.on.doc") {
                        let trimmed = message.text.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(trimmed, forType: .string)
                    },
                ]
                if let addToNotes {
                    actions.append(TranscriberAction(id: "add-to-notes", title: TranscriberTranscriptTurn.addToNotesTitle,
                                                     symbol: "plus", perform: addToNotes))
                }
                return [TranscriberActionSection(id: "bubble", title: title, actions: actions)]
            }
        )
    }

    private var quotedTurn: TranscriptQuoteTurn? {
        MeetingTranscriptExcerpt.quoted(playing: effectiveActiveTurnID, currentMatch: currentMatchID,
                                        in: messages, offsets: lineOffsets)
    }

    private var currentMatchID: Int? {
        findIndex.flatMap { matchIDs.indices.contains($0) ? matchIDs[$0] : nil }
    }

    private var effectiveActiveTurnID: Int? {
        guard let preview = playerPreview else { return activeTurnID }
        guard preview.isPlaying else { return nil }
        return TranscriptPlayback.activeLineID(at: preview.currentTime, lines: playbackLines)
    }

    private var playbackLines: [(id: Int, offset: TimeInterval)] {
        messages.compactMap { message in lineOffsets[message.id].map { (id: message.id, offset: $0) } }
    }

    // MARK: - Find bar

    /// One row while the column holds every control with the field still wide enough to type in,
    /// two when it does not. The column itself decides, whatever the page around it does.
    private func findBar(proxy: ScrollViewProxy) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: TranscriberTheme.spacing8) {
                // First in line for the room, so the space behind the controls never squeezes it.
                findField(proxy: proxy)
                    .layoutPriority(1)
                findStepButtons(proxy: proxy)
                speakerFilter
                Spacer(minLength: 0)
                followingIndicator(proxy: proxy)
            }
            // The field starts on the column and the following state ends on it.
            .frame(minHeight: rem(MeetingPageMetrics.transcriptFindBarHeight))
            wrappedFindBar(proxy: proxy)
        }
    }

    private func wrappedFindBar(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack(spacing: TranscriberTheme.spacing8) {
                findField(proxy: proxy)
                findStepButtons(proxy: proxy)
            }
            HStack(spacing: TranscriberTheme.spacing8) {
                speakerFilter
                Spacer(minLength: 0)
                followingIndicator(proxy: proxy)
            }
        }
        .padding(.vertical, TranscriberTheme.spacing8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func findField(proxy: ScrollViewProxy) -> some View {
        TranscriberSearchField(
            "Find in transcript",
            text: $findQuery,
            isFocused: $findFocused,
            accessibilityLabel: "Find in transcript",
            accessibilityIdentifier: "meeting.transcript.find",
            onSubmit: { step(forward: true, proxy: proxy) },
            trailingText: findPosition
        )
        .padding(.horizontal, TranscriberTheme.spacing8)
        // The field gives up width before anything beside it takes a line of its own. Its ideal
        // width is the least the one row is measured with.
        .frame(minWidth: 0, idealWidth: rem(Self.findFieldNarrowWidth),
               maxWidth: rem(MeetingPageMetrics.transcriptSearchFieldWidth))
        .frame(height: rem(MeetingPageMetrics.transcriptSearchFieldHeight))
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    /// Where the search stands, "2 of 4" or "No matches", once there is something to look for.
    private var findPosition: String? {
        guard !findQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return TranscriberMatchCount.findPosition(findIndex, count: matchIDs.count)
    }

    private func findStepButtons(proxy: ScrollViewProxy) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            Button {
                step(forward: false, proxy: proxy)
            } label: {
                TranscriberIcon(.caretUp, size: TranscriberTheme.glyphMedium)
                    .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize),
                           height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet, disabledPlate: false))
            .help("Previous match")
            .accessibilityLabel("Previous match")
            .disabled(matchIDs.isEmpty)

            Button {
                step(forward: true, proxy: proxy)
            } label: {
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphMedium)
                    .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize),
                           height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet, disabledPlate: false))
            .help("Next match")
            .accessibilityLabel("Next match")
            .disabled(matchIDs.isEmpty)
        }
    }

    private var speakerFilter: some View {
        TranscriberMenuTrigger(
            itemID: "transcript.find.speaker",
            title: "Speaker",
            sections: [TranscriberActionSection(id: "find-speaker", actions:
                [TranscriberAction(id: "speaker-all", title: "All speakers", symbol: "person.2",
                              mark: findSpeaker == nil ? .on : .off) { findSpeaker = nil }]
                + TranscriptFind.speakers(in: messages).map { speaker in
                    TranscriberAction(id: "speaker-\(speaker)",
                                 title: speakerNames?.displayName(for: speaker) ?? speaker,
                                 symbol: "person", mark: findSpeaker == speaker ? .on : .off) {
                        findSpeaker = speaker
                    }
                }, kind: .radio)],
            keepsSectionTitles: true,
            variant: .list
        ) {
            HStack(spacing: TranscriberTheme.spacing4) {
                Text(findSpeaker.map { speakerNames?.displayName(for: $0) ?? $0 } ?? "All speakers")
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                TranscriberIcon(.caretDown, size: rem(MeetingPageMetrics.metadataIconSize))
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(height: TranscriberTheme.controlHeight)
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        }
        .fixedSize()
    }

    @ViewBuilder
    private func followingIndicator(proxy: ScrollViewProxy) -> some View {
        if playback != nil {
            if following.isSuspended {
                Button {
                    following.resume()
                    if let id = activeTurnID { scroll(to: id, proxy: proxy, force: true) }
                } label: {
                    TranscriberButtonLabel(TranscriptFollowingState.resumeLabel)
                }
                .buttonStyle(.transcriber(.quiet, size: .regular))
                .fixedSize()
                .help("Resume following the transcript")
                .accessibilityLabel(TranscriptFollowingState.resumeLabel)
            } else {
                HStack(spacing: TranscriberTheme.spacing4) {
                    TranscriberIcon(.waveform, size: TranscriberTheme.glyphSmall)
                    Text(TranscriptFollowingState.followingLabel)
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
                .accessibilityElement(children: .combine)
            }
        }
    }

    // MARK: - Matching, stepping and following

    private func offsets(in messages: [TranscriptChatMessage]) -> [Int: TimeInterval] {
        TranscriptPlayback.offsets(in: messages, meetingStart: meetingStart, pauses: pauses,
                                   recordedLength: recordedLength, isImported: isImported)
    }

    private func readMatches() {
        matchIDs = TranscriptFind.matchIDs(in: messages, query: findQuery, speaker: findSpeaker)
    }

    /// Stands on one match and brings it into view. The reader looks elsewhere than the playback
    /// now, so following waits until it is asked for again.
    private func selectMatch(_ index: Int, proxy: ScrollViewProxy) {
        guard matchIDs.indices.contains(index) else {
            findIndex = nil
            return
        }
        findIndex = index
        if playback?.isPlaying == true { following.manualScroll() }
        scroll(to: matchIDs[index], proxy: proxy, force: true)
    }

    private func step(forward: Bool, proxy: ScrollViewProxy) {
        guard let next = TranscriptFind.step(from: findIndex, count: matchIDs.count, forward: forward) else {
            findIndex = nil
            return
        }
        selectMatch(next, proxy: proxy)
    }

    private func scroll(to id: Int, proxy: ScrollViewProxy, force: Bool = false, animated: Bool = true) {
        guard force || following.isFollowing else { return }
        markProgrammaticScroll()
        if animated, TranscriptFollowingState.scrollMode(reduceMotion: reduceMotion) == .animated {
            withAnimation(TranscriberMotion.reveal) {
                bring(id, proxy: proxy, animated: true)
            }
        } else {
            bring(id, proxy: proxy)
        }
    }

    /// Shows a row in the list, and in the page when that is what scrolls.
    private func bring(_ id: Int, proxy: ScrollViewProxy, animated: Bool = false) {
        proxy.scrollTo(id, anchor: .center)
        pageTarget = (id: id, serial: (pageTarget?.serial ?? 0) + 1, animated: animated)
    }

    private func markProgrammaticScroll() {
        programmaticScrollUntil = Date().addingTimeInterval(0.35)
    }

    private func handleScrollOffset() {
        guard Date() >= programmaticScrollUntil else { return }
        guard playback?.isPlaying == true else { return }
        if following.isFollowing { following.manualScroll() }
    }

    private func handleActiveTurn(_ id: Int?, playing: Bool, proxy: ScrollViewProxy) {
        guard activeTurnID != id else { return }
        activeTurnID = id
        guard following.followsActiveTurn(isPlaying: playing), let id else { return }
        scroll(to: id, proxy: proxy)
    }

    /// A preset query lands on its first match instead of leaving the reader at the top,
    /// and a cleared preset takes its words out of the bar so the next meeting starts empty.
    private func applyPresetFindQuery(proxy: ScrollViewProxy) {
        guard let presetFindQuery else {
            findQuery = ""
            findIndex = nil
            return
        }
        // The change of the query stands on its first match.
        if findQuery == presetFindQuery {
            selectMatch(0, proxy: proxy)
        } else {
            findQuery = presetFindQuery
        }
    }

    private func applySeekRequest(proxy: ScrollViewProxy, animated: Bool = true) {
        guard let request = seekRequest else { return }
        let lines = playbackLines
        let target = lines.last { $0.offset <= request.seconds }?.id ?? lines.first?.id
        if let target {
            scroll(to: target, proxy: proxy, force: true, animated: animated)
        }
    }

    /// A citation names a stored line, and the first turn read from that line carries it.
    private var citedMessageID: Int? {
        guard let range = citationRange,
              let line = MeetingChatDocumentTarget.transcriptMessageID(in: transcript, range: range)
        else { return nil }
        return TranscriptTurns.turnID(forLine: line, in: messages)
    }
}

// MARK: - 5. TRANSCRIPT PLAYBACK AND SCROLL OBSERVERS

/// Reports the active turn whenever the playback clock or play state changes, so the page's
/// scroll view keeps only the active row id and never rebuilds the list on every tick.
private struct TranscriptPlaybackObserver: View {
    @ObservedObject var playback: MeetingPlaybackModel
    let lines: [(id: Int, offset: TimeInterval)]
    let onChange: (Int?, Bool) -> Void

    var body: some View {
        Color.clear
            .onAppear { report() }
            .onChange(of: playback.currentTime) { _, _ in report() }
            .onChange(of: playback.isPlaying) { _, _ in report() }
    }

    private func report() {
        let active = playback.isPlaying ? TranscriptPlayback.activeLineID(at: playback.currentTime, lines: lines) : nil
        onChange(active, playback.isPlaying)
    }
}

/// Observes the actual clip view of the transcript scroll view, which reports manual scrolling
/// where a SwiftUI geometry preference does not.
private struct TranscriptScrollObserver: NSViewRepresentable {
    var onOffsetChanged: (CGFloat) -> Void

    func makeNSView(context: Context) -> ObserverView { ObserverView() }

    func updateNSView(_ view: ObserverView, context: Context) {
        view.onOffsetChanged = onOffsetChanged
        view.attach()
    }

    final class ObserverView: NSView {
        var onOffsetChanged: ((CGFloat) -> Void)?
        private weak var clip: NSClipView?
        private var observation: NSObjectProtocol?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            attach()
        }

        override func viewDidMoveToSuperview() {
            super.viewDidMoveToSuperview()
            attach()
        }

        func attach() {
            let next = window == nil ? nil : enclosingScrollView?.contentView
            guard next !== clip else { return }
            if let observation { NotificationCenter.default.removeObserver(observation) }
            observation = nil
            clip = next
            guard let next else { return }
            next.postsBoundsChangedNotifications = true
            // Finding a scroll view is no scroll of the reader's, so nothing is reported here.
            observation = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: next, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.report() }
            }
        }

        private func report() {
            DispatchQueue.main.async { [weak self] in
                guard let self, let clip = self.clip else { return }
                self.onOffsetChanged?(-clip.bounds.minY)
            }
        }

        deinit {
            if let observation { NotificationCenter.default.removeObserver(observation) }
        }
    }
}
