// ───────────────────────────────────────────────────────────────
// MODULE: Live Recording Transcript Pane
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The transcript of a meeting that records: the turns so far, the words still being written, the
// copy button and the following state.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

// MARK: - 2. RENDER STATE
/// Opens a picture of the pane as a reader left it after scrolling up, which a picture cannot do by
/// hand. The app never sets it.
private struct LiveTranscriptRenderScrolledBackKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var liveTranscriptRenderScrolledBack: Bool {
        get { self[LiveTranscriptRenderScrolledBackKey.self] }
        set { self[LiveTranscriptRenderScrolledBackKey.self] = newValue }
    }
}

// MARK: - 3. LIVE TRANSCRIPT PANE
struct LiveRecordingTranscriptPane: View {
    let appState: AppState
    let transcriptPrefix: String
    var meetingStart: Date? = nil
    var pauses = MeetingPauses()
    var isPaused = false
    /// The page bar copies the transcript then, so the button here stays a glyph.
    var isOnlyPane = false
    /// The switch and the page bar of a narrow page name the transcript, so its header says Live only.
    var isNarrow = false
    /// Where the header content and the rows start when this pane is the page, wider than the
    /// page gutter the title stands on. Nil keeps the gutter on the leading edge too.
    var leadingInset: CGFloat? = nil
    let speakerNames: MeetingSpeakerNamesModel?
    var speakerSections: ((TranscriptChatMessage) -> [TranscriberActionSection])? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.transcriberPageWidth) private var pageWidth
    @Environment(\.liveTranscriptRenderScrolledBack) private var rendersScrolledBack
    @State private var following = TranscriptFollowingState()
    @State private var width: CGFloat = 0
    /// How tall the rows are and how tall the pane shows them, so short rows stand at the top.
    @State private var rowsHeight: CGFloat = 0
    @State private var paneHeight: CGFloat = 0
    /// Bumped by each copy, so the button says Copied for a moment.
    @State private var copies = 0
    @State private var showsCopied = false
    @State private var transcriptJoin = MeetingResumePolicy.JoinedTranscriptMemory()

    private static let bottomID = "live-transcript-bottom"
    /// Where a long transcript rests in a picture of a reader who scrolled up: a few lines above the end.
    private static let scrolledBackAnchor = UnitPoint(x: 0.5, y: 0.9)

    private var combinedTranscript: String {
        transcriptJoin.combined(prior: transcriptPrefix, new: appState.liveMeetingTranscript)
    }

    /// Nothing is live before the first sound is recorded.
    private var isStarting: Bool { appState.isMeetingStarting && !appState.isMeetingRecording }

    /// The side margin of the header and the rows: the page's own, so they stand on the line of the
    /// recording bar over them. It is scaled already.
    private var gutter: CGFloat { TranscriberFluidLength.pageGutter.points(width: pageWidth) }

    /// Where the header content and the rows start: the given leading edge alone, else the gutter.
    /// It is scaled already, so nothing wraps it in `rem()` a second time.
    private var leadingEdge: CGFloat { leadingInset ?? gutter }

    /// How far the header content stands inside its trailing gutter to reach the leading edge.
    /// The header keeps its own inset on both sides, so its hairline stays the full width of the
    /// pane while its content moves.
    private var headerLeadingOutset: CGFloat { max(leadingEdge - gutter, 0) }

    var body: some View {
        let rows = LiveTranscriptRows.rows(from: combinedTranscript, meetingStart: meetingStart, pauses: pauses)
        let partialOthers = appState.liveMeetingPartialOthers.trimmingCharacters(in: .whitespacesAndNewlines)
        let partialYou = appState.liveMeetingPartialYou.trimmingCharacters(in: .whitespacesAndNewlines)
        ScrollViewReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                header(proxy: proxy)
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: TranscriberTheme.spacing16) {
                        ForEach(rows.turns) { turn in
                            let shown = LiveTranscriptRows.speaker(of: turn, in: rows, names: speakerNames)
                            TranscriberTranscriptTurn(
                                time: Self.turnTime(turn, rows: rows),
                                speaker: shown.title,
                                text: turn.text,
                                avatarName: shown.name,
                                layout: .live,
                                speakerTrigger: speakerSections.flatMap {
                                    TranscriptSpeakerPicker.trigger(itemID: "live-speaker-\(turn.id)",
                                                                    speaker: shown.title, sections: $0(turn))
                                },
                                speakerHelp: shown.isGuess ? LiveTranscriptRows.guessHelp : nil
                            )
                        }
                        if !partialOthers.isEmpty {
                            partialTurn(speaker: "Others", text: partialOthers)
                        }
                        if !partialYou.isEmpty {
                            partialTurn(speaker: "You", text: partialYou)
                        }
                    }
                    .padding(.leading, leadingEdge)
                    .padding(.trailing, gutter)
                    .padding(.vertical, TranscriberTheme.spacing16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LiveTranscriptScrollObserver { atBottom in
                        if atBottom { following.resume() } else { following.manualScroll() }
                    })
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowsHeight = $0 }
                    Color.clear
                        .frame(height: 0)
                        .id(Self.bottomID)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { paneHeight = $0 }
                // Rows shorter than the pane stand at the top, on the one y the notes body starts
                // at; once they overflow, the pane keeps following the newest as before.
                .defaultScrollAnchor(rowsHeight > 0 && rowsHeight <= paneHeight ? .top
                    : rendersScrolledBack ? Self.scrolledBackAnchor : .bottom)
            }
            .onAppear {
                if rendersScrolledBack { following.manualScroll() }
                follow(proxy)
            }
            .onChange(of: combinedTranscript) { _, _ in follow(proxy) }
            .onChange(of: partialOthers) { _, _ in follow(proxy) }
            .onChange(of: partialYou) { _, _ in follow(proxy) }
        }
        .background(TranscriberTheme.backgroundBase)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .task(id: copies) {
            guard copies > 0 else { return }
            showsCopied = true
            try? await Task.sleep(for: .seconds(1.2))
            if !Task.isCancelled { showsCopied = false }
        }
    }

    /// A turn's place in the recording in the one clock form, "mm:ss" and "h:mm:ss" past an hour.
    /// A line without a place shows no time rather than reading as a wall clock.
    private static func turnTime(_ turn: TranscriptChatMessage, rows: LiveTranscriptRows.Rows) -> String? {
        TranscriptPlayback.timeLabel(turn.timestamp, offset: rows.offsets[turn.id])
    }

    /// The words still being written, with the running recorded time and the wave on the first
    /// line and the dots after the last word, all gone while the meeting is paused.
    @ViewBuilder
    private func partialTurn(speaker: String, text: String) -> some View {
        if isPaused {
            TranscriberTranscriptTurn(time: nil, speaker: speaker, text: text, layout: .live, isPartial: false)
        } else {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                TranscriberTranscriptTurn(time: runningTime(at: context.date), speaker: speaker, text: text,
                                          layout: .live, isPartial: true)
            }
        }
    }

    /// The running recorded time in the one clock form: the app's own reading, or the pane's start
    /// and pauses when a fixture sets no reading.
    private func runningTime(at date: Date) -> String? {
        let seconds = appState.meetingRecordedTime?.seconds(at: date) ?? meetingStart.map {
            pauses.recordedSeconds(forClock: date.timeIntervalSince($0), from: $0)
        }
        // A position and not a length, so the first second reads 00:00 instead of nothing.
        return seconds.map { ContextRailModel.clockLabel(seconds: $0, padMinutes: true) }
    }

    // MARK: Copy

    /// The words so far with the ones still being written, exactly as the floating window copies them.
    private var copyText: String {
        LiveTranscriptCopyContent.text(transcript: combinedTranscript, partialYou: appState.liveMeetingPartialYou,
                                       partialOthers: appState.liveMeetingPartialOthers)
    }

    private var copyButton: some View {
        let title = showsCopied ? "Copied" : "Copy"
        return Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(copyText, forType: .string)
            copies += 1
        } label: {
            if !isOnlyPane, width >= rem(MeetingPageMetrics.liveCopyWordsWidth) {
                TranscriberButtonLabel(title)
            } else {
                TranscriberIcon(showsCopied ? .check : .copy, size: TranscriberTheme.glyphMedium)
                    .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
            }
        }
        .buttonStyle(.transcriber(.quiet, size: .regular))
        .fixedSize()
        .disabled(LiveTranscriptCopyContent.isEmpty(
            transcript: combinedTranscript,
            partialYou: appState.liveMeetingPartialYou,
            partialOthers: appState.liveMeetingPartialOthers
        ))
        .help(showsCopied ? "Copied" : "Copy transcript")
        .accessibilityLabel(showsCopied ? "Copied" : "Copy transcript")
    }

    private var stateText: String { isPaused ? TranscriberRecordingBarLogic.pausedLabel : "Live" }

    private var stateDot: some View {
        Circle()
            .fill(TranscriberRecordingBarLogic.stateInk(isPaused: isPaused))
            .frame(width: rem(MeetingPageMetrics.recordingDotSize), height: rem(MeetingPageMetrics.recordingDotSize))
            .accessibilityHidden(true)
    }

    private func header(proxy: ScrollViewProxy) -> some View {
        TranscriberPaneHeader(
            title: isNarrow ? (isStarting ? "" : stateText) : "Live transcript",
            titleInk: !isNarrow ? TranscriberTheme.textPrimary
                : isPaused ? TranscriberTheme.warningText : TranscriberTheme.destructiveText,
            fixedHeight: isNarrow ? MeetingPageMetrics.paneHeaderNarrowHeight : MeetingPageMetrics.paneHeaderHeight,
            // The header scales its inset itself.
            horizontalInset: gutter / TranscriberTheme.zoom.factor,
            showsBottomHairline: true,
            combinesAccessibility: false,
            trailing: isStarting ? nil : AnyView(HStack(spacing: TranscriberTheme.spacing4) {
                if !isPaused { followingIndicator(proxy: proxy) }
                copyButton
            }),
            leading: {
                Group {
                    if isNarrow {
                        stateDot.opacity(isStarting ? 0 : 1)
                    } else {
                        TranscriberIcon(.waveform, size: TranscriberTheme.glyphMedium)
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                .padding(.leading, headerLeadingOutset)
            },
            accessory: {
                if !isNarrow {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        stateDot
                        Text(stateText)
                            .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .semibold))
                            .foregroundStyle(isPaused ? TranscriberTheme.warningText : TranscriberTheme.destructiveText)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    .opacity(isStarting ? 0 : 1)
                    .accessibilityHidden(isStarting)
                }
            }
        )
    }

    @ViewBuilder
    private func followingIndicator(proxy: ScrollViewProxy) -> some View {
        if following.isSuspended {
            Button {
                following.resume()
                if reduceMotion {
                    proxy.scrollTo(Self.bottomID, anchor: .bottom)
                } else {
                    withAnimation(TranscriberMotion.reveal) { proxy.scrollTo(Self.bottomID, anchor: .bottom) }
                }
            } label: {
                TranscriberButtonLabel(TranscriptFollowingState.resumeLabel)
            }
            .buttonStyle(.transcriber(.quiet, size: .regular))
            .fixedSize()
        } else {
            Text("Following live")
                .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
        }
    }

    private func follow(_ proxy: ScrollViewProxy) {
        guard following.isFollowing else { return }
        proxy.scrollTo(Self.bottomID, anchor: .bottom)
    }
}

// MARK: - 4. SCROLL OBSERVER
/// Tells the live transcript where the reader's own scroll left it. A scroll the page makes itself
/// posts no live scroll, so only the reader can stop the following.
private struct LiveTranscriptScrollObserver: NSViewRepresentable {
    var onUserScroll: (_ atBottom: Bool) -> Void

    func makeNSView(context: Context) -> ObserverView { ObserverView() }

    func updateNSView(_ view: ObserverView, context: Context) {
        view.onUserScroll = onUserScroll
        view.attach()
    }

    final class ObserverView: NSView {
        var onUserScroll: ((Bool) -> Void)?
        private weak var scroll: NSScrollView?
        private var observations: [NSObjectProtocol] = []

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            attach()
        }

        func attach() {
            let next = window == nil ? nil : enclosingScrollView
            guard next !== scroll else { return }
            observations.forEach(NotificationCenter.default.removeObserver)
            observations = []
            scroll = next
            guard let next else { return }
            observations = [NSScrollView.didLiveScrollNotification, NSScrollView.didEndLiveScrollNotification].map { name in
                NotificationCenter.default.addObserver(forName: name, object: next, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.report() }
                }
            }
        }

        private func report() {
            guard let scroll, let document = scroll.documentView else { return }
            let visible = scroll.contentView.bounds
            let below = document.isFlipped ? document.bounds.maxY - visible.maxY : visible.minY - document.bounds.minY
            onUserScroll?(below <= TranscriberTheme.spacing24)
        }
    }
}
