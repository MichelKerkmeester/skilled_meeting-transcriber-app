// ───────────────────────────────────────────────────────────────
// MODULE: Live Transcript View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Purpose: Scrolling live transcript view with auto-scroll during active meetings
// Created: 2026-05-22

// MARK: - 1. IMPORTS
import AppKit
import Darwin
import TranscriberCore
import Observation
import SwiftUI

// MARK: - 2. LIVE TRANSCRIPT COPY CONTENT
enum LiveTranscriptCopyContent {
    /// Whether the text holds anything a copy keeps. It stops at the first visible scalar instead
    /// of trimming and copying a long transcript just to learn that it is not empty.
    static func hasVisibleText(_ text: String) -> Bool {
        text.unicodeScalars.contains { !CharacterSet.whitespacesAndNewlines.contains($0) }
    }

    /// Whether a copy would be empty, checked without building the copied text.
    static func isEmpty(transcript: String, partialYou: String, partialOthers: String) -> Bool {
        !hasVisibleText(transcript) && !hasVisibleText(partialYou) && !hasVisibleText(partialOthers)
    }

    static func text(transcript: String, partialYou: String, partialOthers: String, scope: String = "") -> String {
        PerformanceCounters.count(.liveCopyTextBuilds, scope: scope)
        var sections: [String] = []
        let committed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        if !committed.isEmpty {
            sections.append(committed)
        }
        let others = partialOthers.trimmingCharacters(in: .whitespacesAndNewlines)
        if !others.isEmpty {
            sections.append("Others: \(others)")
        }
        let you = partialYou.trimmingCharacters(in: .whitespacesAndNewlines)
        if !you.isEmpty {
            sections.append("You: \(you)")
        }
        return sections.joined(separator: "\n")
    }
}

// MARK: - 3. LIVE TRANSCRIPT BUBBLE
/// Where the running meeting stands, so a bubble shows its place in the recording in the clock form
/// every transcript uses. Without it a bubble keeps the stamp its line was stored with.
struct LiveTranscriptTimeline: Equatable {
    let meetingStart: Date
    var pauses = MeetingPauses()
    var recorded: MeetingRecordedTime? = nil

    func time(ofStamp stamp: String?) -> String? {
        TranscriptPlayback.timeLabel(stamp, offset: stamp.flatMap {
            TranscriptPlayback.relativeOffset($0) ?? TranscriptPlayback.offset(
                lineTime: $0, meetingStart: meetingStart, pauses: pauses,
                recordingDuration: .infinity, calendar: .current)
        })
    }

    /// The recorded time so far, which the words still being written stand at.
    func runningTime(at date: Date) -> String {
        let seconds = recorded?.seconds(at: date)
            ?? pauses.recordedSeconds(forClock: date.timeIntervalSince(meetingStart), from: meetingStart)
        return ContextRailModel.clockLabel(seconds: seconds, padMinutes: true)
    }
}

/// The item menu of one transcript bubble: headed by who spoke and when, which is what tells two
/// bubbles apart, and registered under a key that never carries the spoken words.
@MainActor
enum TranscriptBubbleMenu {
    static func title(speaker: String?, timestamp: String?) -> String {
        let name = speaker?.trimmingCharacters(in: .whitespacesAndNewlines)
        let who = (name?.isEmpty == false ? name : nil) ?? MeetingSpeakerChip.unknownSpeaker
        guard let time = timestamp?.trimmingCharacters(in: .whitespacesAndNewlines), !time.isEmpty else { return who }
        return "\(who), \(time)"
    }

    static func liveItemID(key: String) -> String {
        "live-bubble-\(key)"
    }
}

struct LiveTranscriptBubble: View {
    let speaker: String?
    let timestamp: String?
    let lines: [String]
    let isUser: Bool
    let isPartial: Bool
    /// A stable key for the menu registry: the message index, or the partial's side.
    var itemKey: String? = nil
    var provisionalName: String? = nil
    var onOpen: (() -> Void)? = nil
    @State private var isHovered = false
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in the floating transcript panel; the main window zoom in the meeting view.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        HStack(alignment: .bottom, spacing: m.spacing6) {
            if isUser { Spacer(minLength: TranscriptBubbleStyle.gutter(m)) }
            if isUser { copyButton }
            VStack(alignment: .leading, spacing: m.spacing2) {
                if let speaker {
                    HStack(spacing: m.spacing4) {
                        Text((provisionalName.map(LiveTranscriptRows.guessTitle) ?? speaker) + (timestamp.map { "  \($0)" } ?? ""))
                            .font(m.metadata())
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .help(provisionalName == nil ? "" : LiveTranscriptRows.guessHelp)
                        if isPartial {
                            TranscriberIcon(.waveform, size: m.glyphSmall)
                                .foregroundStyle(TranscriberTheme.destructiveText)
                                .accessibilityHidden(true)
                        }
                    }
                }
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    words(line, isLast: index == lines.count - 1)
                        .font(m.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .transcriptBubbleSurface(isUser: isUser, isPartial: isPartial, metrics: m)
            .contentShape(Rectangle())
            .onTapGesture { onOpen?() }
            .transcriberItemContextMenu(
                itemID: bubbleItemID,
                title: menuTitle,
                sections: [TranscriberActionSection(id: "bubble", title: menuTitle, actions: [
                    TranscriberAction(id: "copy", title: "Copy", symbol: "doc.on.doc") {
                        let trimmed = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(trimmed, forType: .string)
                    },
                ])]
            )
            if !isUser { copyButton }
            if !isUser { Spacer(minLength: TranscriptBubbleStyle.gutter(m)) }
        }
        .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
        .onHover { isHovered = $0 }
    }

    /// The words, with the dots of a line still being spoken behind the last one, as the live page
    /// draws it. A no-break space keeps the dots from wrapping alone.
    private func words(_ line: String, isLast: Bool) -> Text {
        guard isPartial, isLast else { return Text(line) }
        let dots = Text("\u{2022}\u{2022}\u{2022}")
            .fontWeight(.semibold)
            .foregroundStyle(TranscriberTheme.destructiveText)
        return Text("\(Text(line))\u{00A0}\(dots)")
    }

    private var copyButton: some View {
        TranscriptBubbleCopyButton(text: lines.joined(separator: "\n"), isVisible: isHovered, metrics: m)
    }

    private var menuTitle: String {
        TranscriptBubbleMenu.title(speaker: provisionalName ?? speaker, timestamp: timestamp)
    }

    /// Keyed by position, not text, so a partial that grows keeps its one registration.
    private var bubbleItemID: String {
        TranscriptBubbleMenu.liveItemID(key: itemKey ?? "\(speaker ?? "unknown")-\(timestamp ?? "")")
    }
}

// MARK: - 4. LIVE TRANSCRIPT PRESENTATION MODEL
@MainActor
@Observable
final class LiveTranscriptPresentationModel {
    var transcript = ""
    var partialYou = ""
    var partialOthers = ""
    var messages: [TranscriptChatMessage] = []

    func update(transcript: String, partialYou: String, partialOthers: String) {
        guard self.transcript != transcript ||
                self.partialYou != partialYou ||
                self.partialOthers != partialOthers else { return }

        if transcript != self.transcript {
            if transcript.hasPrefix(self.transcript) {
                let appended = String(transcript.dropFirst(self.transcript.count))
                messages.append(contentsOf: TranscriptChatMessage.messages(
                    from: appended,
                    startingAt: messages.count
                ))
            } else {
                messages = TranscriptChatMessage.messages(from: transcript)
            }
            self.transcript = transcript
        }
        self.partialYou = partialYou
        self.partialOthers = partialOthers
    }

    func reset() {
        transcript = ""
        partialYou = ""
        partialOthers = ""
        messages = []
    }
}

// MARK: - 4b. LIVE PAGE ROWS
/// The turns of the live page with their place in the recording and the stored lines they came
/// from. Read once per change of the text, because the page draws again for every word in flight.
@MainActor
enum LiveTranscriptRows {
    struct Rows: Equatable {
        var turns: [TranscriptChatMessage] = []
        var lines: [Int: TranscriptChatMessage] = [:]
        var offsets: [Int: TimeInterval] = [:]
    }

    /// Who a live turn names: the assigned person, else the first guess, else the stored label.
    struct Speaker: Equatable {
        let name: String
        let isGuess: Bool
        var title: String { isGuess ? LiveTranscriptRows.guessTitle(name) : name }
    }

    nonisolated static let guessHelp = "Live guess. The saved transcript is named after the meeting ends."
    nonisolated static func guessTitle(_ name: String) -> String { "\(name) (provisional)" }

    /// Holds the last transcript with its rows. Once the kept transcript is empty or ends with a
    /// line break, an appended transcript parses only its new lines and adds them to the kept turns,
    /// lines and offsets. The prefix still costs one memcmp of the old bytes, and any change that
    /// could alter an older turn reads the whole transcript again. A cache of its own lets a test run
    /// beside other suites.
    @MainActor
    final class Cache {
        private final class Memo {
            var transcript: String
            let start: Date?
            let pauses: MeetingPauses
            let calendarIdentifier: Calendar.Identifier
            let timeZoneIdentifier: String
            var growth: TranscriptTurns.Growth
            var lines: [Int: TranscriptChatMessage]
            var offsets: [Int: TimeInterval]
            let hasCarriageReturn: Bool
            var utf8Count: Int

            init(transcript: String, start: Date?, pauses: MeetingPauses, calendar: Calendar,
                 growth: TranscriptTurns.Growth, lines: [Int: TranscriptChatMessage],
                 offsets: [Int: TimeInterval]) {
                self.transcript = transcript
                self.start = start
                self.pauses = pauses
                self.calendarIdentifier = calendar.identifier
                self.timeZoneIdentifier = calendar.timeZone.identifier
                self.growth = growth
                self.lines = lines
                self.offsets = offsets
                self.hasCarriageReturn = transcript.utf8.contains(0x0D)
                self.utf8Count = transcript.utf8.count
            }

            /// A value over the same collections, copied on write when they change next.
            var rows: Rows {
                Rows(turns: growth.turns, lines: lines, offsets: offsets)
            }
        }

        private let scope: String
        private var memo: Memo?

        init(scope: String = "") {
            self.scope = scope
        }

        func reset() {
            memo = nil
        }

        func rows(from transcript: String, meetingStart: Date?, pauses: MeetingPauses = MeetingPauses(),
                  calendar: Calendar = .current) -> Rows {
            let newCount = transcript.utf8.count
            if let memo, memo.start == meetingStart, memo.pauses == pauses,
               memo.calendarIdentifier == calendar.identifier,
               memo.timeZoneIdentifier == calendar.timeZone.identifier {
                if newCount == memo.utf8Count,
                   Self.hasPrefix(memo.transcript, byteCount: memo.utf8Count, of: transcript) {
                    return memo.rows
                }
                if grown(memo, to: transcript, newCount: newCount, meetingStart: meetingStart,
                         pauses: pauses, calendar: calendar) {
                    return memo.rows
                }
            }
            let next = full(transcript: transcript, meetingStart: meetingStart, pauses: pauses, calendar: calendar)
            memo = next
            return next.rows
        }

        private func full(transcript: String, meetingStart: Date?, pauses: MeetingPauses,
                          calendar: Calendar) -> Memo {
            recordParsed(transcript)
            let parsed = TranscriptChatMessage.messages(from: transcript)
            let growth = TranscriptTurns.growth(fromLines: parsed)
            var lines: [Int: TranscriptChatMessage] = [:]
            lines.reserveCapacity(parsed.count)
            for line in parsed { lines[line.id] = line }
            let offsets = TranscriptPlayback.offsets(
                in: growth.turns, meetingStart: meetingStart, pauses: pauses, calendar: calendar
            )
            return Memo(
                transcript: transcript, start: meetingStart, pauses: pauses, calendar: calendar,
                growth: growth, lines: lines, offsets: offsets
            )
        }

        private func grown(_ memo: Memo, to transcript: String, newCount: Int, meetingStart: Date?,
                           pauses: MeetingPauses, calendar: Calendar) -> Bool {
            // Growth starts only on empty text or after a line break, so the new text cannot
            // rewrite a line already read.
            guard !memo.hasCarriageReturn,
                  memo.transcript.isEmpty || memo.transcript.utf8.last == 0x0A,
                  newCount > memo.utf8Count,
                  Self.hasPrefix(memo.transcript, byteCount: memo.utf8Count, of: transcript) else {
                return false
            }
            let appended = String(decoding: transcript.utf8.dropFirst(memo.utf8Count), as: UTF8.self)
            guard !appended.utf8.contains(0x0D) else { return false }

            let parsed = TranscriptChatMessage.messages(from: appended, startingAt: memo.lines.count)
            for line in parsed where TranscriptTimeBase.isResumeMark(line.text) { return false }
            let firstNewTurn = memo.growth.turns.count
            guard TranscriptTurns.growing(&memo.growth, with: parsed) else { return false }
            recordParsed(appended)

            let added = TranscriptPlayback.offsets(
                in: Array(memo.growth.turns[firstNewTurn...]), meetingStart: meetingStart,
                pauses: pauses, calendar: calendar
            )
            for line in parsed { memo.lines[line.id] = line }
            for (id, value) in added { memo.offsets[id] = value }
            memo.transcript = transcript
            memo.utf8Count = newCount
            return true
        }

        /// Compares the kept bytes with the new text in one memcmp after the length check.
        private static func hasPrefix(_ old: String, byteCount: Int, of new: String) -> Bool {
            guard byteCount > 0 else { return true }
            guard new.utf8.count >= byteCount else { return false }
            var prefix = old
            var text = new
            return prefix.withUTF8 { prefixBytes in
                text.withUTF8 { textBytes in
                    memcmp(UnsafeRawPointer(prefixBytes.baseAddress!), UnsafeRawPointer(textBytes.baseAddress!), byteCount) == 0
                }
            }
        }

        private func recordParsed(_ text: String) {
            #if DEBUG
            PerformanceCounters.count(.liveTranscriptParsedCharacters, scope: scope, by: text.utf8.count)
            #endif
        }
    }

    private static let shared = Cache()

    static func rows(from transcript: String, meetingStart: Date?, pauses: MeetingPauses = MeetingPauses(),
                     calendar: Calendar = .current) -> Rows {
        shared.rows(from: transcript, meetingStart: meetingStart, pauses: pauses, calendar: calendar)
    }

    /// A guess belongs to a stored line, and one line can hold several turns, so the line is looked
    /// up and not the turn's own words.
    static func speaker(of turn: TranscriptChatMessage, in rows: Rows, names: MeetingSpeakerNamesModel?,
                        guesses: LiveProvisionalSpeakerNames = .shared) -> Speaker {
        guard let label = turn.speaker else { return Speaker(name: MeetingSpeakerChip.unknownSpeaker, isGuess: false) }
        if let name = names?.displayName(for: label), name != label { return Speaker(name: name, isGuess: false) }
        if let line = rows.lines[turn.sourceLine ?? turn.id], let guess = guesses.name(for: line),
           label.localizedCaseInsensitiveCompare("Others") == .orderedSame {
            return Speaker(name: guess, isGuess: true)
        }
        return Speaker(name: label, isGuess: false)
    }
}

// MARK: - 5. LIVE TRANSCRIPT FEED VIEW
struct LiveTranscriptFeedView: View {
    static let bottomAnchorID = "liveTranscriptBottom"

    let messages: [TranscriptChatMessage]
    let partialYou: String
    let partialOthers: String
    var horizontalPadding: CGFloat
    var topPadding: CGFloat
    var bottomPadding: CGFloat
    var onOpen: (() -> Void)? = nil
    var newestFirst = false
    var timeline: LiveTranscriptTimeline? = nil
    /// Nothing is being written while the meeting is paused, so no line shows the dots or the wave.
    var isPaused = false
    @Environment(\.transcriberZoomExempt) private var exempt
    /// Actual size in the floating transcript panel; the main window zoom in the meeting view.
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    private var trimmedPartialYou: String {
        partialYou.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedPartialOthers: String {
        partialOthers.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: m.spacing6) {
            if messages.isEmpty && trimmedPartialYou.isEmpty && trimmedPartialOthers.isEmpty {
                Text("Waiting for speech…")
                    .font(m.body())
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, m.spacing8)
            } else {
                if newestFirst { partials }
                ForEach(newestFirst ? Array(messages.reversed()) : messages) { message in
                    LiveTranscriptBubble(
                        speaker: message.speaker,
                        timestamp: timeline.map { $0.time(ofStamp: message.timestamp) } ?? message.timestamp,
                        lines: [message.text],
                        isUser: message.isUser,
                        isPartial: false,
                        itemKey: "message-\(message.id)",
                        provisionalName: LiveProvisionalSpeakerNames.shared.name(for: message),
                        onOpen: onOpen
                    )
                }
                if !newestFirst { partials }
                Color.clear
                    .frame(height: 1)
                    .id(Self.bottomAnchorID)
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.top, topPadding)
        .padding(.bottom, bottomPadding)
    }
    @ViewBuilder
    private var partials: some View {
        if !trimmedPartialOthers.isEmpty {
            partial(speaker: "Others", text: trimmedPartialOthers, isUser: false, key: "partial-others")
        }
        if !trimmedPartialYou.isEmpty {
            partial(speaker: "You", text: trimmedPartialYou, isUser: true, key: "partial-you")
        }
    }

    @ViewBuilder
    private func partial(speaker: String, text: String, isUser: Bool, key: String) -> some View {
        if let timeline, !isPaused {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                LiveTranscriptBubble(speaker: speaker, timestamp: timeline.runningTime(at: context.date),
                    lines: [text], isUser: isUser, isPartial: true, itemKey: key, onOpen: onOpen)
            }
        } else {
            LiveTranscriptBubble(speaker: speaker, timestamp: nil,
                lines: [text], isUser: isUser, isPartial: !isPaused, itemKey: key, onOpen: onOpen)
        }
    }

}

// MARK: - 6. LIVE TRANSCRIPT VIEW
struct LiveTranscriptView: View {
    let transcript: String
    /// Provisional streaming tails render above committed captions and remain
    /// outside the durable transcript until their chunk is committed.
    var partialYou: String = ""
    var partialOthers: String = ""
    /// Two points over a regular control, the size this floating button has always had.
    private static let copyButtonHeight: CGFloat = 30
    /// The room above the newest line, which the floating Copy button stands in.
    private static let copyButtonClearance: CGFloat = 44
    @State var presentation = LiveTranscriptPresentationModel()
    @State private var didCopy = false
    @State private var follow = LiveTranscriptFollowState()
    private let topID = "liveTranscriptTop"
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    private var input: LiveTranscriptInput {
        .init(transcript: transcript, partialYou: partialYou, partialOthers: partialOthers)
    }

    private func refreshPresentation() {
        presentation.update(transcript: transcript, partialYou: partialYou, partialOthers: partialOthers)
    }

    private var copyText: String {
        LiveTranscriptCopyContent.text(
            transcript: transcript,
            partialYou: partialYou,
            partialOthers: partialOthers
        )
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        Color.clear.frame(height: 1).id(topID)
                        LiveTranscriptFeedView(
                            messages: presentation.messages,
                            partialYou: presentation.partialYou,
                            partialOthers: presentation.partialOthers,
                            horizontalPadding: m.spacing16,
                            topPadding: m.rem(Self.copyButtonClearance),
                            bottomPadding: m.spacing8,
                            newestFirst: true
                        )
                    }
                    .background {
                        LiveTranscriptScrollObserver { top in
                            var next = follow
                            let shouldRefresh = next.updateTop(top)
                            if next != follow { follow = next }
                            if shouldRefresh { refreshPresentation() }
                        }
                    }
                    .textSelection(.enabled)
                }
                .onChange(of: input) { _, _ in
                    if follow.receiveUpdate() { refreshPresentation() }
                }
                .onAppear {
                    follow.showLatest()
                    refreshPresentation()
                    proxy.scrollTo(topID, anchor: .top)
                }
                .overlay(alignment: .top) {
                    if follow.hasPendingUpdates {
                        Button {
                            follow.showLatest()
                            refreshPresentation()
                            proxy.scrollTo(topID, anchor: .top)
                        } label: {
                            Label { Text("New messages") } icon: { TranscriberIcon(.arrowUp, size: m.glyphMedium) }
                                .font(m.callout())
                                .padding(.horizontal, m.spacing12)
                                .frame(minHeight: m.controlHeight)
                        }
                        .buttonStyle(.transcriber(.secondary))
                        .padding(.top, m.spacing8)
                    }
                }
            }

            Button(action: copyTranscript) {
                HStack(spacing: m.spacing6) {
                    TranscriberIcon((didCopy) ? .check : .copy, size: m.glyphSmall)
                    Text(didCopy ? "Copied" : "Copy")
                        .font(m.captionSemibold())
                }
                .foregroundStyle(didCopy ? TranscriberTheme.successText : TranscriberTheme.textPrimary)
                .padding(.horizontal, m.spacing12)
                .frame(height: m.rem(Self.copyButtonHeight))
                .background(TranscriberTheme.surfacePrimary)
                .clipShape(RoundedRectangle(cornerRadius: m.cornerSmall))
                .overlay {
                    RoundedRectangle(cornerRadius: m.cornerSmall)
                        .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .disabled(LiveTranscriptCopyContent.isEmpty(
                transcript: transcript, partialYou: partialYou, partialOthers: partialOthers
            ))
            .padding(.top, m.spacing8)
            .padding(.trailing, m.spacing16)
        }
    }

    private func copyTranscript() {
        guard !copyText.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(copyText, forType: .string)
        didCopy = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            didCopy = false
        }
    }
}

// MARK: - 7. LIVE TRANSCRIPT INPUT
private struct LiveTranscriptInput: Equatable {
    let transcript: String
    let partialYou: String
    let partialOthers: String
}

// MARK: - 8. LIVE TRANSCRIPT SCROLL OBSERVER
/// Observe the actual clip view: SwiftUI geometry preferences on macOS do not
/// reliably update when the native scroll view moves its content.
private struct LiveTranscriptScrollObserver: NSViewRepresentable {
    var onTopChanged: (CGFloat) -> Void

    func makeNSView(context: Context) -> ObserverView { ObserverView() }
    func updateNSView(_ view: ObserverView, context: Context) {
        view.onTopChanged = onTopChanged
        view.attach()
    }

    final class ObserverView: NSView {
        var onTopChanged: ((CGFloat) -> Void)?
        private weak var clip: NSClipView?
        private var observation: NSObjectProtocol?

        override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); attach() }
        override func viewDidMoveToSuperview() { super.viewDidMoveToSuperview(); attach() }

        func attach() {
            let next = window == nil ? nil : enclosingScrollView?.contentView
            guard next !== clip else { return }
            if let observation { NotificationCenter.default.removeObserver(observation) }
            observation = nil
            clip = next
            guard let next else { return }
            next.postsBoundsChangedNotifications = true
            observation = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: next, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.report() }
            }
            report()
        }

        private func report() {
            // Deliver outside SwiftUI layout/update callbacks.
            DispatchQueue.main.async { [weak self] in
                guard let self, let clip = self.clip else { return }
                self.onTopChanged?(-clip.bounds.minY)
            }
        }

        deinit {
            if let observation { NotificationCenter.default.removeObserver(observation) }
        }
    }
}

// MARK: - 9. LIVE TRANSCRIPT FOLLOW STATE
/// Hold the visible snapshot while reading history. Prepending captions or
/// growing partials cannot shift that snapshot; pending updates appear on return.
struct LiveTranscriptFollowState: Equatable {
    private(set) var isFollowing = true
    private(set) var hasPendingUpdates = false

    mutating func updateTop(_ minY: CGFloat) -> Bool {
        // A scroll tolerance in clip view points, not a drawn length, so it stays unscaled.
        isFollowing = minY >= -24
        guard isFollowing, hasPendingUpdates else { return false }
        hasPendingUpdates = false
        return true
    }

    mutating func receiveUpdate() -> Bool {
        if !isFollowing { hasPendingUpdates = true }
        return isFollowing
    }

    mutating func showLatest() {
        isFollowing = true
        hasPendingUpdates = false
    }
}

// MARK: - 10. LIVE PROVISIONAL SPEAKER NAMES
/// Provisional names for remote live lines. They sit beside the transcript text and never inside it, so a
/// copy, a checkpoint or the saved meeting keeps its `Others` label. The controller fills the map while a
/// meeting runs and clears it with the live transcript.
@MainActor
@Observable
final class LiveProvisionalSpeakerNames {
    static let shared = LiveProvisionalSpeakerNames()

    private(set) var namesByLine: [String: String] = [:]

    static func key(timestamp: String?, text: String) -> String {
        "\(timestamp ?? "")\u{1F}\(text)"
    }

    /// Keys each segment the way the live views parse its line, so a name finds its row whichever of
    /// the two arrives first.
    func record(segments: [SpeechSegment], meetingStart: Date, pauses: [MeetingPause] = [], customWords: [CustomWord], name: String) {
        let calendar = Calendar(identifier: .gregorian)
        for segment in segments {
            let text = segment.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            let components = calendar.dateComponents([.hour, .minute, .second], from: pauses.clockDate(recorded: segment.start, from: meetingStart))
            let timestamp = String(format: "%02d:%02d:%02d", components.hour ?? 0, components.minute ?? 0, components.second ?? 0)
            let line = MeetingVocabulary.liveLine(timestampLabel: timestamp, speaker: "Others", text: text, customWords: customWords)
            for message in TranscriptChatMessage.messages(from: line) {
                namesByLine[Self.key(timestamp: message.timestamp, text: message.text)] = name
            }
        }
    }

    func name(for message: TranscriptChatMessage) -> String? {
        guard message.speaker?.localizedCaseInsensitiveCompare("Others") == .orderedSame else { return nil }
        return namesByLine[Self.key(timestamp: message.timestamp, text: message.text)]
    }

    func clear() {
        guard !namesByLine.isEmpty else { return }
        namesByLine = [:]
    }
}

// MARK: - 11. LIVE TRANSCRIPT COUNTERS
extension PerformanceCounters.Name {
    /// Bytes of text parsed while building live transcript rows.
    static let liveTranscriptParsedCharacters = PerformanceCounters.Name(rawValue: "liveTranscriptParsedCharacters")
    /// The full copy text of a live transcript was built.
    static let liveCopyTextBuilds = PerformanceCounters.Name(rawValue: "liveCopyTextBuilds")
}
