// ───────────────────────────────────────────────────────────────
// MODULE: Floating State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the island, the notices and the overlays, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum FloatingStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] {
        [
            veil("56k-meeting-now-small-display", "Meeting now veil on a 520 by 600 surface: the whole card with its clearance on every side", size: small),
            veil("56l-meeting-now-long-title", "Meeting now card with a title cut with dots after three lines, six people as four names and a count, and Also now with the cut title of the next meeting and + 1 more", zoom: nil, crowded: true),
            veil("56m-meeting-now-crowded-small", "The same crowded card on a 520 by 600 surface: the three line title, the people and the Also now line keep their own rows and every action stays in view", size: small, crowded: true),
            veil("56n-meeting-now-blocked-no-link", "Meeting now card without a link while microphone access is off: Nothing is recorded until access is on. under In person, the notice with Review access, and Snooze and Dismiss without a primary action", zoom: nil, noLink: true, blocked: true),
            veil("56o-meeting-now-held-key", "Meeting now card after a key the veil stopped: Press Tab to use the keyboard in a raised capsule 12 points under the card, with every button in its usual place", zoom: nil, heldKey: true),
            veil("56p-meeting-now-720", "Meeting now veil on a 1280 by 720 display: the card centered, grown with the window zoom where the display holds it", size: NSSize(width: 1_280, height: 720), zoom: nil),
            veil("56q-meeting-now-1440", "Meeting now veil on a 2560 by 1440 display: the same card over the wider artwork, grown with the window zoom", size: NSSize(width: 2_560, height: 1_440), zoom: nil),
            veil("56r-meeting-now-zoom-200", "Meeting now veil while the main window is at 200 percent zoom: the card at twice the size where the display holds all of it, else at actual size", zoom: .percent200),
            veil("56s-meeting-now-zoom-150", "Meeting now veil in a 1225 by 800 window: the card at actual size at 100 percent, and grown by one factor to 708 points wide at 150", size: NSSize(width: 1_225, height: 800), zoom: nil),
            veil("56u-meeting-now-all-at-once-small", "Everything at once on a 520 by 600 surface: the three line title with dots, four names and a count, Also now, the blocked notice and the held key capsule, with the card and the capsule inside the surface", size: small, crowded: true, blocked: true, heldKey: true),
            seeThrough("56v-meeting-now-see-through-white", "Meeting now veil with Reduce transparency on over a white window: the sharp window shows through the dark ground and the opaque card reads whole", bright: true),
            seeThrough("56w-meeting-now-see-through-dark", "The same veil over a dark window: the window shows faintly and the card keeps its edge", bright: false),
        ]
    }

    static func components() -> [Shot] {
        [
            sheet("recording-island-time", "Recording island with its recorded time: 04:12 and 1:02:04 in the label slot, Paused beside its standing clock, a notice in place of the time, and the bar beside a camera housing", width: 640) {
                islandRows
            },
            sheet("notch-instruction-states", "Notch instruction states: Working over one finished operation, a review with its reason under the amber lead, a review with a two line reason and a scrolling request, a review without a reason, and the finished and failed outcomes", width: 640) {
                notchRows
            },
            sheet("notch-instruction-interaction", "Notch instruction buttons under the pointer and with the keyboard focus: Cancel, the collapse chevron, Dismiss and Review in app", width: 640) {
                VStack(alignment: .leading, spacing: 16) {
                    row("hover") { working }.environment(\.transcriberForcedInteractionState, .hover)
                    row("hover, review") { review(reason: reason) }.environment(\.transcriberForcedInteractionState, .hover)
                    row("focus") { working }.environment(\.transcriberForcedInteractionState, .focused)
                    row("focus, review") { review(reason: reason) }.environment(\.transcriberForcedInteractionState, .focused)
                }
            },
            sheet("quill-answer-long", "Quill answer panel with a long answer at its 420 point maximum: the text scrolls and the footer stays in view, with the Copy glyph on the line of the text", width: 500) {
                quill(answer: longAnswer)
            },
            sheet("quill-answer-footer", "Quill answer footer at rest, under the pointer and with the keyboard focus: Copy and New conversation as compact quiet capsules, with the New conversation ring clear of the bordered Follow up", width: 660) {
                VStack(alignment: .leading, spacing: 16) {
                    row("rest") { quill(answer: shortAnswer) }
                    row("hover") { quill(answer: shortAnswer) }.environment(\.transcriberForcedInteractionState, .hover)
                    row("focus") { quill(answer: shortAnswer) }.environment(\.transcriberForcedInteractionState, .focused)
                }
            },
            sheet("call-notice-inactivity", "Inactivity notice as one row: the question over Recording · no speech for a while, Stop recording and then Keep recording, and no close control at rest", width: 552) {
                inactivityNotice
            },
            sheet("meeting-prompt", "Meeting prompt as one row: Google Meet starting now, Zoom in 2 minutes, a meeting without a link, a long meeting name cut with dots, the pointer over the card with its close control and the split button with the keyboard focus", width: 552) {
                VStack(alignment: .leading, spacing: 16) {
                    prompt(.googleMeet)
                    prompt(.zoom, startsIn: 120)
                    prompt(nil)
                    prompt(.googleMeet, title: "Quillet onboarding review with the northern region pilot group")
                    prompt(.googleMeet, pointerIsOver: true)
                    prompt(.googleMeet).environment(\.transcriberForcedInteractionState, .focused)
                }
            },
            promptMenuShot,
            sheet("call-notice-kinds", "All notices under each other at one width and one height: the meeting prompt, the countdown, its last second, Undo, the call that seems to have ended, signal lost and inactivity", width: 552) {
                VStack(alignment: .leading, spacing: 16) {
                    prompt(.googleMeet)
                    TranscriberCallNotice(model: TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 10, totalSeconds: 10))
                    TranscriberCallNotice(model: TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 1, totalSeconds: 10))
                    TranscriberCallNotice(model: TranscriberCallNoticeLogic.undoModel(remainingSeconds: 14))
                    TranscriberCallNotice(model: TranscriberCallNoticeLogic.advisoryModel(
                        title: TranscriberCallNoticeLogic.callEndedWhileRecordingTitle,
                        message: TranscriberCallNoticeLogic.callEndedWhileRecordingMessage,
                        state: TranscriberCallNoticeLogic.recordingOnState))
                    TranscriberCallNotice(model: TranscriberCallNoticeLogic.advisoryModel())
                    inactivityNotice
                }
            },
            sheet("recording-indicator-notch", "Recording indicator picker with Notch selected and without its own title: the menu bar strip with the camera housing, the listening bar hanging from it, and the headers over their previews", width: 592, inWindow: true) {
                RecordingIndicatorStylePicker(selection: .notch, showsTitle: false, onSelect: { _ in })
            },
            sheet("recording-indicator-narrow", "Recording indicator picker on a narrow page: each row puts its two previews under the style name", width: 400, inWindow: true) {
                RecordingIndicatorStylePicker(selection: .classic, onSelect: { _ in })
            },
        ]
    }

    // MARK: - 1. SHOT BUILDERS

    private static let small = NSSize(width: 520, height: 600)

    /// A part of the window follows the zoom with its margin. A floating surface keeps plain points.
    private static func sheet(_ name: String, _ state: String, width: CGFloat, inWindow: Bool = false,
                              @ViewBuilder _ content: @escaping () -> some View) -> Shot {
        .init(name: name, state: state, fitWidth: width, view: { _ in
            AnyView(
                content()
                    .padding(inWindow ? rem(20) : 20)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
            )
        })
    }

    private static func row(_ label: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack(alignment: .center, spacing: 16) {
            Text(label)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: 130, alignment: .leading)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private static func veil(_ name: String, _ state: String, size: NSSize = NSSize(width: 1_120, height: 790),
                             zoom: TranscriberZoomStep? = .percent100, crowded: Bool = false, noLink: Bool = false,
                             blocked: Bool = false, heldKey: Bool = false) -> Shot {
        .init(name: name, state: state, size: size, zoom: zoom, prepare: { fixture in
            fixture.showMeetingNowOverlay(started: false, noLink: noLink)
            if crowded { fixture.appState.meetingNowOverlay = crowdedCandidate }
        }, view: { fixture in
            AnyView(
                MeetingDisplayContent(appState: fixture.appState, controller: fixture.controller, blocked: blocked,
                                      previewKeyboardHint: heldKey)
                    .environment(\.meetingNowFrozenNow, SampleLibrary.base)
                    .environment(\.overlayArtworkThemeOverride, nil)
            )
        }, inVeilPanel: true)
    }

    /// The live ground under Reduce transparency, over a drawn window in place of the desktop.
    private static func seeThrough(_ name: String, _ state: String, bright: Bool) -> Shot {
        .init(name: name, state: state, size: NSSize(width: 1_120, height: 790), zoom: nil, prepare: { fixture in
            fixture.showMeetingNowOverlay(started: false, noLink: false)
        }, view: { fixture in
            AnyView(
                ZStack {
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(0..<24, id: \.self) { row in
                            Text("Row \(row + 1) of a page in another window, with words of an ordinary size")
                                .font(.system(size: 15))
                                .foregroundStyle(bright ? Color.black : Color.white)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(32)
                    .background(bright ? Color.white : Color.black)
                    MeetingDisplayContent(appState: fixture.appState, controller: fixture.controller, blocked: false,
                                          previewKeyboardHint: false)
                        .environment(\.meetingNowFrozenNow, SampleLibrary.base)
                        .environment(\.meetingNowRenderCoversDesktop, true)
                        .environment(\.overlayArtworkThemeOverride, nil)
                        .environment(\._accessibilityReduceTransparency, true)
                }
            )
        }, inVeilPanel: true)
    }

    /// Three meetings at the same minute, the one that ends first with a long title and six people.
    private static var crowdedCandidate: MeetingNowCandidate? {
        let start = SampleLibrary.base.addingTimeInterval(42)
        let names = ["Avery Quinn", "Jordan Vale", "Sam Ortega", "Riley Marsh", "Casey Lindqvist", "Morgan Adeyemi"]
        func event(_ id: String, _ title: String, minutes: Double, people: [String] = []) -> UnifiedCalendarEvent {
            UnifiedCalendarEvent(
                id: id, title: title, startDate: start, endDate: start.addingTimeInterval(minutes * 60),
                isAllDay: false, source: .eventKit, meetingURL: URL(string: "https://meet.google.com/abc-defg-hij"),
                attendees: people.compactMap { CalendarAttendee(identifier: "crowded-\($0)", displayName: $0, emailAddress: nil) })
        }
        return MeetingNowLogic.candidate(
            events: [
                event("crowded-1", "Quillet onboarding review with the northern region pilot group and the partner teams about the spring rollout, the open risks and the support handover before launch",
                      minutes: 30, people: names),
                event("crowded-2", "Telodo quarterly planning and open questions about the spring schedule", minutes: 45),
                event("crowded-3", "Brennix Labs weekly sync", minutes: 60),
            ],
            now: SampleLibrary.base, leadTime: MeetingNowLeadTime.oneMinute.seconds)
    }

    // MARK: - 2. RECORDING ISLAND

    @ViewBuilder private static var islandRows: some View {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let bar = NotchIndicatorGeometry.presentation(
            screen: screen, visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 954), topInset: 0, left: nil, right: nil)
        let housing = NotchIndicatorGeometry(cutout: CGRect(x: 666, y: 950, width: 180, height: 32), wingWidth: 110)
        let notice = "Dictation wasn't pasted. Find it in Dictations."
        VStack(alignment: .leading, spacing: 20) {
            row("04:12") { island(bar.recordingIsland(in: screen), elapsed: 252) }
            row("1:02:04") { island(bar.recordingIsland(in: screen), elapsed: 3_724) }
            row("1:02:04, housing") { island(housing.recordingIsland(in: screen), elapsed: 3_724) }
            row("paused") {
                island(bar.recordingIsland(in: screen, pause: (word: "Paused", clock: "04:12")),
                       title: "Paused", elapsed: 252, paused: true)
            }
            row("notice") { island(bar.recordingIsland(in: screen, notice: notice, status: "Meeting recording"), title: notice, elapsed: 252, notice: true) }
        }
    }

    private static func island(_ geometry: NotchIndicatorGeometry, title: String = "Meeting", elapsed: TimeInterval,
                               paused: Bool = false, notice: Bool = false) -> some View {
        let icon = MenuBarIconRenderer.make(choice: AppConfig().menuBarIcon)
            ?? TranscriberGlyphImage.image(.waveform, size: 18, badge: .microphone)
        icon.isTemplate = true
        let start = SampleLibrary.base
        return RecordingIslandView(
            geometry: geometry, title: title, meetingStatus: notice ? "Meeting recording" : nil, icon: icon,
            accent: NSColor(TranscriberTheme.recording), paused: paused, power: { -30 },
            frozenLevels: [0.25, 0.45, 0.7, 0.9, 1, 0.8, 0.55, 0.35, 0.2],
            recordedTime: { MeetingRecordedTime(startedAt: start) }, frozenNow: start.addingTimeInterval(elapsed),
            onCancel: {}, onOpenHome: {}, onTogglePause: {}, onStop: {})
    }

    // MARK: - 3. NOTCH INSTRUCTION

    private static let request = "Rewrite this paragraph in a friendlier tone"
    private static let reason = "Place the cursor in a text field or highlight text before starting Quill."
    private static let longReason = "The page changed while Quill was working. Open the document again, select the whole paragraph and check that the new words still fit before you keep them."
    private static let longRequest = "Rewrite this paragraph in a friendlier tone, keep every date and number exactly as it is, move the open questions to the end, and add one short line that thanks the pilot group for the feedback they sent before the review."

    private static var notchRows: some View {
        VStack(alignment: .leading, spacing: 16) {
            row("working") { working }
            row("reason") { review(reason: reason) }
            row("long reason") { review(request: longRequest, reason: longReason) }
            row("no reason") { review(reason: "Review needed") }
            row("finished") { outcome(.success, status: "Replaced the paragraph") }
            row("failed") { outcome(.failure, status: "Quill could not reach the document.") }
        }
    }

    private static var working: some View {
        let results = [NotchToolResult(ComputerUseTraceEvent(
            kind: "tool_result", title: "Tool result", body: "Replaced the paragraph",
            compactSummary: "Replaced the paragraph", status: "executed"))].compactMap { $0 }
        return NotchLiveInstructionView(
            instruction: request, status: "Reading the page", appName: "Notes", appIcon: nil, accent: TranscriberTheme.accent,
            toolResults: results, onCollapse: {}, onCancel: {})
            .frame(width: 440, height: NotchInstructionLayout.workingHeight(instruction: request, toolResults: results,
                                                                            width: 440))
    }

    private static func review(request: String = Self.request, reason: String) -> some View {
        let width = NotchInstructionMetrics.instructionWidth
        return NotchLiveInstructionView(
            instruction: request, status: reason, appName: "Notes", appIcon: nil, accent: TranscriberTheme.accent,
            requiresReview: true, outcome: .needsInput, onReview: {}, onCollapse: {}, onCancel: {})
            .frame(width: width, height: NotchInstructionLayout.reviewHeight(instruction: request, status: reason, width: width))
    }

    private static func outcome(_ outcome: NotchOutcome, status: String) -> some View {
        NotchLiveInstructionView(
            instruction: request, status: status, appName: "Notes", appIcon: nil, accent: Color(nsColor: outcome.color),
            outcome: outcome, onCollapse: {}, onCancel: {})
            .frame(width: 440, height: NotchInstructionLayout.outcomeHeight(instruction: request, status: status, width: 440))
    }

    // MARK: - 4. QUILL AND NOTICE

    private static let shortAnswer = "The beta ships on Friday to the design partners, and the old export path stays until the migration finishes."
    private static let longAnswer = Array(repeating: "The pilot group starts with the new export on Friday. Avery Quinn keeps the old path open until every open project has moved, and Jordan Vale checks the numbers with the northern region each morning.", count: 12)
        .joined(separator: "\n\n")

    private static func quill(answer: String) -> some View {
        let width: CGFloat = 368
        let question = "What did we decide about the beta?"
        let natural = QuillAssistantLayout.contentHeight(answer: answer, question: question, width: width)
        let height = QuillAssistantLayout.height(contentHeight: natural)
        return QuillAssistantView(answer: answer, question: question,
                                  contentHeight: max(1, height - QuillAssistantLayout.chromeHeight),
                                  onFollowUp: {}, onDismiss: {})
            .frame(width: width)
    }

    /// The meeting prompt as the controller words it, with the platform's own icon from the assets
    /// the app bundle is built from.
    private static func prompt(_ platform: MeetingPlatform?, title: String = "Quillet design review",
                               startsIn seconds: TimeInterval = 0, pointerIsOver: Bool = false,
                               menuSections: [TranscriberActionSection]? = nil) -> TranscriberCallNotice {
        let start = SampleLibrary.base.addingTimeInterval(seconds)
        var notice = TranscriberCallNotice(model: TranscriberCallNoticeLogic.promptModel(
            title: title,
            message: TranscriberCallNoticeLogic.timeLabel(start: start, end: start.addingTimeInterval(1_500)),
            state: TranscriberCallNoticeLogic.startState(start: start, now: SampleLibrary.base),
            primaryActionLabel: platform == nil
                ? "Start transcribing"
                : TranscriberCallNoticeLogic.joinLabel(armed: .joinOnly, platform: platform)))
        notice.pointerIsOver = pointerIsOver
        guard let platform else { return notice }
        notice.image = platformIcon(platform)
        notice.splitSections = menuSections ?? [TranscriberActionSection(id: "join-actions", actions: [
            TranscriberAction(id: "join-0", title: "Join only", symbol: "video") {},
        ])]
        notice.splitSymbol = "video"
        notice.splitMenuTitle = "More join options"
        return notice
    }

    private static func platformIcon(_ platform: MeetingPlatform) -> NSImage? {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let file = platform == .zoom ? "zoom-app.png" : "Google_Meet_icon_(2020).svg.png"
        return NSImage(contentsOf: app.appendingPathComponent("assets/\(file)")) ?? platform.loadIcon()
    }

    /// The join alternatives and the capture modes as a radio group, as the controller words them.
    private static var promptMenuSections: [TranscriberActionSection] {
        MeetingNotificationController.chevronMenuSections(
            alternatives: [.joinOnly, .recordOnly], labels: [:], current: .call,
            onAction: { _ in }, onMode: { _ in })
    }

    /// The prompt with its chevron menu open in the real menu window, one gap under the chevron
    /// and on top of the card. The canvas is tall enough for the menu to open below it, and a
    /// menu of a floating surface keeps 100 percent, so both zooms draw the same picture.
    private static var promptMenuShot: Shot {
        .init(name: "meeting-prompt-menu",
              state: "Meeting prompt with its chevron menu open under the chevron: Join only and Transcribe only, then Record as with Live meeting checked and In person",
              size: NSSize(width: 552, height: 380), view: { _ in
            AnyView(
                prompt(.googleMeet, menuSections: promptMenuSections)
                    .padding(20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
            )
        }, afterLayout: { fixture, window in
            fixture.openItemContextMenu(in: window, where: { $0 == "meeting-prompt.alternatives" })
        }, canvas: .actualSize)
    }

    private static var inactivityNotice: some View {
        let model = TranscriberCallNoticeLogic.advisoryModel(
            title: TranscriberCallNoticeLogic.transcriptInactivityTitle,
            message: TranscriberCallNoticeLogic.transcriptInactivityMessage,
            secondaryActionLabel: TranscriberCallNoticeLogic.keepRecordingLabel)
        let preview = MeetingNotificationCardPreview(
            title: model.title, subtitle: model.message, primaryActionLabel: model.primaryActionLabel ?? "",
            secondaryActionLabel: model.secondaryActionLabel, platform: .slack, notice: model)
        let size = MeetingNotificationController.previewCard(preview).frame.size
        return AppKitNoticeHost(preview: preview).frame(width: size.width, height: size.height)
    }
}

@Suite("Quill answer footer")
@MainActor
struct QuillAnswerFooterStateTests {
    @Test("Quill footer leaves room for the New conversation focus ring")
    func quillFooterFocusRingClearance() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/design-system/organisms/quill-answer-panel.swift")
        let source = try String(contentsOf: file, encoding: .utf8)
        #expect(source.contains("HStack(spacing: QuillAssistantLayout.footerActionGap)"))
        #expect(source.contains("Spacer(minLength: QuillAssistantLayout.footerActionGap)"))
        #expect(!source.contains(".padding(.trailing, -QuillAssistantLayout.quietActionPadding)"))
        #expect(source.contains("label(\"New conversation\", glyph: .notePencil, padding: QuillAssistantLayout.quietActionPadding)"))
        #expect(source.contains("label(\"Follow up\", glyph: .microphone, padding: TranscriberTheme.fixed.spacing10)"))
    }
}
