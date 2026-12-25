// ───────────────────────────────────────────────────────────────
// MODULE: Floating Surfaces Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Cross-surface copy, state, sizing, focus and boundary rules for the floating surfaces:
// Call notices, the Meeting now overlay, the notch instruction and preview, the recording
// indicator style picker and the Quill answer panel.
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Floating surfaces")
struct FloatingSurfacesTests {
    private static let floatingSources = [
        "meeting-notification-controller.swift",
        "design-system/organisms/call-notice.swift",
        "design-system/organisms/meeting-now-overlay.swift",
        "meeting-capture-mode-control.swift",
        "design-system/molecules/capture-mode-switch.swift",
        "notch-indicator-controller.swift",
        "notch-instruction-preview.swift",
        "design-system/organisms/notch-instruction.swift",
        "recording-indicator-style-picker.swift",
        "design-system/organisms/recording-indicator-picker.swift",
        "design-system/organisms/quill-answer-panel.swift",
    ]

    private func source(_ relative: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("sources/native-app/\(relative)"), encoding: .utf8)
    }

    private func event(id: String = "fixture", start: Date, duration: TimeInterval = 1_800,
                       url: URL? = URL(string: "https://meet.google.com/abc-defg-hij"),
                       attendees: [CalendarAttendee] = []) -> UnifiedCalendarEvent {
        UnifiedCalendarEvent(id: id, title: "Quillet design review", startDate: start,
                             endDate: start.addingTimeInterval(duration), isAllDay: false,
                             source: .eventKit, meetingURL: url, attendees: attendees)
    }

    private func candidate(url: URL? = URL(string: "https://meet.google.com/abc-defg-hij"),
                           now: Date, startOffset: TimeInterval = 42) -> MeetingNowCandidate {
        let start = now.addingTimeInterval(startOffset)
        return MeetingNowCandidate(
            event: event(id: "fixture", start: start, url: url),
            phase: startOffset >= 0 ? .before : .started,
            occurrenceKey: "fixture",
            peopleLine: "Avery Quinn, Jordan Vale, Sam Ortega",
            timeLabel: "Starts in 42 sec",
            otherMeetingCount: 0
        )
    }

    // MARK: - Call notices

    @Test("the countdown reads Recording stops in N seconds, keeps singular 1 second and only carries the strip")
    func countdownNoticeCopyAndSingularSecond() {
        var state = MeetingCountdownNoticeState(totalSeconds: 10)
        #expect(state.title == "Recording stops in 10 seconds")
        #expect(state.subtitle == "still recording")
        #expect(state.primaryActionLabel == "Keep recording")
        #expect(state.secondaryActionLabel == "Stop now")
        #expect(state.announcement == "Recording stops in 10 seconds.")
        let final = MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: 1)
        #expect(final.title == "Recording stops in 1 second")
        #expect(final.isFinal)
        #expect(final.announcement == "Recording stops in 1 second.")
        #expect(MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: 0).announcement == "Recording stops now.")
        #expect(TranscriberCallNoticeLogic.countdownTitle(remainingSeconds: 2) == "Recording stops in 2 seconds")

        let model = TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 1, totalSeconds: 10, showsClose: false)
        #expect(model.kind == .countdown)
        #expect(model.title == "Recording stops in 1 second")
        #expect(model.line == "Call ended · still recording")
        #expect(model.primaryActionLabel == "Keep recording")
        #expect(model.secondaryActionLabel == "Stop now")
        #expect(model.primaryIsEmphasized)
        #expect(model.isFinal)
        #expect(model.progressFraction == 0.1)
        #expect(!model.showsClose)
        #expect(TranscriberCallNoticeLogic.showsTimedStrip(.countdown))
        #expect(!TranscriberCallNoticeLogic.showsCloseControl(.countdown))
        #expect(TranscriberCallNoticeMetrics.cornerRadius == 16)
        #expect(TranscriberCallNoticeMetrics.stripHeight == 3)
        #expect(TranscriberCallNoticeMetrics.actionHeight == 28)
        #expect(TranscriberCallNoticeMetrics.titleSize == 14)
        #expect(TranscriberCallNoticeMetrics.messageSize == 13)
        #expect(TranscriberCallNoticeMetrics.cardWidth == 512)
        #expect(TranscriberCallNoticeMetrics.sideInset == 20)
        #expect(TranscriberCallNoticeMetrics.verticalInset == 16)
    }

    @Test("the signal-lost notice names recording, continues if closed and offers Stop recording")
    func signalLostNoticeCopyAndStopRecording() {
        let advisory = TranscriberCallNoticeLogic.advisoryModel()
        #expect(advisory.kind == .advisory)
        #expect(advisory.title == "Meeting signal lost")
        #expect(advisory.message == "Recording continues even if this notice closes.")
        // The sentence already begins with the state word, so the line never says it twice.
        #expect(advisory.line == advisory.message)
        #expect(advisory.primaryActionLabel == "Stop recording")
        #expect(advisory.secondaryActionLabel == nil)
        #expect(!advisory.primaryIsEmphasized)
        #expect(advisory.showsClose)
        #expect(!TranscriberCallNoticeLogic.showsTimedStrip(.advisory))
        #expect(TranscriberCallNoticeLogic.showsCloseControl(.advisory))
        #expect(TranscriberCallNoticeLogic.transcriptInactivityTitle == "Is the meeting still happening?")
        #expect(advisory.message != TranscriberCallNoticeLogic.countdownMessage)
        let inactivity = TranscriberCallNoticeLogic.advisoryModel(
            title: TranscriberCallNoticeLogic.transcriptInactivityTitle,
            message: TranscriberCallNoticeLogic.transcriptInactivityMessage,
            secondaryActionLabel: TranscriberCallNoticeLogic.keepRecordingLabel)
        #expect(inactivity.title == "Is the meeting still happening?")
        #expect(inactivity.line == "Recording · no speech for a while")
        #expect(inactivity.primaryActionLabel == "Stop recording")
        #expect(inactivity.secondaryActionLabel == "Keep recording")
        #expect(!inactivity.primaryIsEmphasized)
        let scheduled = TranscriberCallNoticeLogic.advisoryModel(
            title: "Scheduled time ended",
            message: "Design review may still be ongoing. Stop when finished."
        )
        #expect(scheduled.title == "Scheduled time ended")
        #expect(scheduled.message == "Design review may still be ongoing. Stop when finished.")
        #expect(scheduled.primaryActionLabel == "Stop recording")
    }

    @Test("the Undo notice shows the actual remaining time near Undo and focus returns predictably")
    func undoNoticeRemainingTime() {
        let stopAt = Date(timeIntervalSince1970: 1_800_000_000)
        let notice = MeetingPostStopUndoNotice(stopAt: stopAt, shownAt: stopAt, undoWindow: 15)
        #expect(notice.remainingSeconds(at: stopAt) == 15)
        #expect(notice.remainingLabel(at: stopAt) == "15 s left")
        #expect(notice.remainingLabel(at: stopAt.addingTimeInterval(1)) == "14 s left")
        #expect(notice.remainingLabel(at: stopAt.addingTimeInterval(14.2)) == "1 s left")
        #expect(notice.remainingLabel(at: stopAt.addingTimeInterval(20)) == "0 s left")
        #expect(TranscriberCallNoticeLogic.undoRemainingLabel(seconds: 1) == "1 s left")
        let model = TranscriberCallNoticeLogic.undoModel(remainingSeconds: 14)
        #expect(model.kind == .undo)
        #expect(model.title == "Meeting stopped")
        #expect(model.message == "Undo resumes this meeting.")
        #expect(model.primaryActionLabel == "Undo")
        #expect(model.remainingLabel == "14 s left")
        #expect(model.showsClose)
        #expect(!TranscriberCallNoticeLogic.showsTimedStrip(.undo))
        #expect(TranscriberCallNoticeLogic.focusReturnTarget(hasWindow: true, hasResponder: true) == .previousControl)
        #expect(TranscriberCallNoticeLogic.focusReturnTarget(hasWindow: true, hasResponder: false) == .mainWindow)
        #expect(TranscriberCallNoticeLogic.focusReturnTarget(hasWindow: false, hasResponder: true) == .none)
    }

    // MARK: - Call notice layout

    private static let longName = "Quillet onboarding review with the northern region pilot group and every open question"

    @MainActor
    private func prompt(title: String = "Quillet design review", pointerIsOver: Bool = false) -> TranscriberCallNotice {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var view = TranscriberCallNotice(model: TranscriberCallNoticeLogic.promptModel(
            title: title,
            message: TranscriberCallNoticeLogic.timeLabel(start: start, end: start.addingTimeInterval(1_500)),
            state: TranscriberCallNoticeLogic.startState(start: start, now: start),
            primaryActionLabel: "Join Google Meet"))
        view.splitSections = [TranscriberActionSection(id: "join-actions", actions: [
            TranscriberAction(id: "join-0", title: "Join only", symbol: "video") {},
        ])]
        view.splitMenuTitle = "More join options"
        view.pointerIsOver = pointerIsOver
        return view
    }

    @MainActor
    private func size(_ notice: TranscriberCallNotice) -> CGSize {
        NSHostingView(rootView: notice).fittingSize
    }

    @Test("every kind of notice with ordinary words is one low row of the same height")
    @MainActor
    func noticeKindsShareOneHeight() {
        let inactivity = TranscriberCallNoticeLogic.advisoryModel(
            title: TranscriberCallNoticeLogic.transcriptInactivityTitle,
            message: TranscriberCallNoticeLogic.transcriptInactivityMessage,
            secondaryActionLabel: TranscriberCallNoticeLogic.keepRecordingLabel)
        let notices = [
            prompt(),
            TranscriberCallNotice(model: TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 10, totalSeconds: 10)),
            TranscriberCallNotice(model: TranscriberCallNoticeLogic.undoModel(remainingSeconds: 14)),
            TranscriberCallNotice(model: TranscriberCallNoticeLogic.advisoryModel()),
            TranscriberCallNotice(model: inactivity),
        ]
        let heights = notices.map { ceil(size($0).height) }
        #expect(Set(heights).count == 1, "heights: \(heights)")
        // Two lines and the padding. A card with its buttons under the words stands far higher.
        #expect(heights.allSatisfy { $0 < 80 }, "heights: \(heights)")
        #expect(notices.allSatisfy { size($0).width == TranscriberCallNoticeMetrics.cardWidth })
    }

    @Test("the state word and its tone follow the clock before, at and after the start")
    func promptStateFollowsTheStart() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let before = TranscriberCallNoticeLogic.startState(start: start, now: start.addingTimeInterval(-120))
        #expect(before.word == "in 2 min")
        #expect(before.tone == .upcoming)
        #expect(before.tone.ink == TranscriberTheme.textSecondary)
        let atStart = TranscriberCallNoticeLogic.startState(start: start, now: start)
        #expect(atStart.word == "now")
        #expect(atStart.tone == .live)
        #expect(atStart.tone.ink == TranscriberTheme.recording)
        // A timer that fires a moment early still reads as now.
        #expect(TranscriberCallNoticeLogic.startState(start: start, now: start.addingTimeInterval(-0.5)).word == "now")
        let after = TranscriberCallNoticeLogic.startState(start: start, now: start.addingTimeInterval(190))
        #expect(after.word == "started 3 min ago")
        #expect(after.tone == .live)
        let end = start.addingTimeInterval(1_500)
        #expect(TranscriberCallNoticeLogic.timeLabel(start: start, end: end)
            == MeetingNowLogic.timeRangeLabel(startDate: start, endDate: end))
        #expect(TranscriberCallNoticeLogic.timeLabel(start: start, end: nil)
            == start.formatted(date: .omitted, time: .shortened))
    }

    @Test("a plain join names its platform and an action that records keeps its own words")
    func joinButtonWords() {
        #expect(TranscriberCallNoticeLogic.joinLabel(armed: .joinOnly, platform: .googleMeet) == "Join Google Meet")
        #expect(TranscriberCallNoticeLogic.joinLabel(armed: .joinOnly, platform: .zoom) == "Join Zoom")
        #expect(TranscriberCallNoticeLogic.joinLabel(armed: .joinOnly, platform: .slack) == "Join Slack huddle")
        #expect(TranscriberCallNoticeLogic.joinLabel(armed: .joinOnly, platform: nil)
            == MeetingJoinDefaultAction.joinOnly.buttonLabel)
        #expect(TranscriberCallNoticeLogic.joinLabel(armed: .joinAndRecord, platform: .zoom)
            == MeetingJoinDefaultAction.joinAndRecord.buttonLabel)
    }

    /// Fails when the card draws the platform icon beside the words as well as in its button.
    @Test("the platform icon stands in the button and nowhere else")
    func platformIconOnlyOnce() throws {
        let card = try source("design-system/organisms/call-notice.swift")
        #expect(!card.contains("Image(nsImage:"))
        #expect(card.components(separatedBy: "image: image").count == 2)
    }

    @Test("a long meeting name is cut at its end and leaves the card its height")
    @MainActor
    func longMeetingNameKeepsOneRow() {
        #expect(ceil(size(prompt(title: Self.longName)).height) == ceil(size(prompt()).height))
    }

    @Test("words that do not fit the row wrap and the card grows with them")
    @MainActor
    func longWordsWrap() {
        let short = TranscriberCallNotice(model: TranscriberCallNoticeLogic.advisoryModel())
        let long = TranscriberCallNotice(model: TranscriberCallNoticeLogic.advisoryModel(
            title: "Scheduled time ended",
            message: "\(Self.longName) may still be ongoing. Stop when finished."))
        #expect(size(long).height > size(short).height)
        #expect(size(long).width == TranscriberCallNoticeMetrics.cardWidth)
    }

    @Test("the close control takes no room and stays reachable without a pointer")
    @MainActor
    func closeControlWithoutAPointer() async throws {
        #expect(!TranscriberCallNoticeLogic.drawsClose(pointerIsOver: false, keyboardIsIn: false))
        #expect(TranscriberCallNoticeLogic.drawsClose(pointerIsOver: false, keyboardIsIn: true))
        #expect(TranscriberCallNoticeLogic.drawsClose(pointerIsOver: true, keyboardIsIn: false))
        let probe = RenderedViewProbe(prompt(), width: 600, height: 200)
        defer { probe.close() }
        await probe.settle()
        #expect(probe.node(label: "Close notice") != nil, "VoiceOver lost the close control at rest")
        #expect(size(prompt()) == size(prompt(pointerIsOver: true)))
        let card = try source("design-system/organisms/call-notice.swift")
        #expect(card.contains(".accessibilityLabel(\"Close notice\")"))
    }

    // MARK: - Meeting now overlay

    @Test("Meeting now shows one stable status line and the named sources above the actions")
    func meetingNowStatusLineAndSources() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let before = candidate(now: now, startOffset: 42)
        let started = candidate(now: now, startOffset: -120)
        #expect(MeetingNowLogic.statusLine(candidate: before, now: now) == "Starts in 42 sec")
        #expect(MeetingNowLogic.statusLine(candidate: started, now: now) == "Started 2 min ago")
        #expect(MeetingNowLogic.sourceExplanation(for: before, captureMode: .call) == "Records call audio and your microphone.")
        #expect(MeetingNowLogic.sourceExplanation(for: before, captureMode: .inPerson) == "Records your microphone only.")
        #expect(MeetingNowLogic.captureModes(for: before) == [.call, .inPerson])
        #expect(MeetingNowLogic.showsPlatformRow(for: before))
        #expect(MeetingNowLogic.noLinkBadge(for: before) == nil)
        #expect(MeetingNowLogic.announcement(previous: nil, current: "Starts in 42 sec") == "Starts in 42 sec")
        #expect(MeetingNowLogic.announcement(previous: "Starts in 42 sec", current: "Starts in 42 sec") == nil)
        #expect(MeetingNowLogic.announcement(previous: "Starts in 42 sec", current: "Starts in 41 sec") == "Starts in 41 sec")
        #expect(MeetingNowMetrics.cardWidth == 472)
        #expect(MeetingNowMetrics.inset == 28)
        #expect(MeetingNowMetrics.cornerRadius == 20)
        #expect(MeetingNowMetrics.outerClearance == 24)
        #expect(MeetingNowMetrics.cardWidth + 2 * MeetingNowMetrics.outerClearance == 520)
        #expect(MeetingNowLogic.escapeOutcome(keyCode: 53, eventWindowNumber: 7, hostWindowNumber: 7, panelOpen: true) == .closePanel)
        #expect(MeetingNowLogic.escapeOutcome(keyCode: 53, eventWindowNumber: 7, hostWindowNumber: 7, panelOpen: false) == .dismissOverlay)
        #expect(MeetingNowLogic.escapeOutcome(keyCode: 53, eventWindowNumber: 9, hostWindowNumber: 7, panelOpen: false) == .passThrough)
        #expect(MeetingNowLogic.escapeOutcome(keyCode: 53, eventWindowNumber: 9, hostWindowNumber: 7, panelOpen: true) == .passThrough)
        #expect(MeetingNowLogic.escapeOutcome(keyCode: 36, eventWindowNumber: 7, hostWindowNumber: 7, panelOpen: true) == .passThrough)
    }

    @Test("an event without a link names In person and Microphone only and offers Transcribe only alone")
    func meetingNowNoLinkVariant() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let noLink = candidate(url: nil, now: now, startOffset: 42)
        #expect(MeetingNowLogic.hasMeetingLink(for: noLink) == false)
        #expect(noLink.primaryAction(for: .joinAndRecord) == .recordOnly)
        #expect(noLink.primaryAction(for: .joinAndRecord).buttonLabel == "Transcribe only")
        #expect(noLink.alternativeActions(for: .joinAndRecord).isEmpty)
        #expect(MeetingNowLogic.captureModes(for: noLink) == [.inPerson])
        #expect(MeetingNowLogic.sourceExplanation(for: noLink, captureMode: .inPerson) == "Microphone only.")
        #expect(MeetingNowLogic.noLinkBadge(for: noLink) == "No meeting link")
        #expect(!MeetingNowLogic.showsPlatformRow(for: noLink))
        #expect(MeetingNowLogic.noLinkLabel == "No meeting link")
        #expect(MeetingCaptureModeControl.sourceExplanation(for: nil, hasMeetingLink: false) == "Microphone only.")
    }

    @Test("the capture block precedes the actions at every width")
    func meetingNowNarrowOrder() {
        let order = MeetingNowLogic.blockOrder
        #expect(order == [.status, .title, .platform, .attendees, .divider, .capture, .actions])
        let captureIndex = order.firstIndex(of: .capture) ?? 99
        let actionsIndex = order.firstIndex(of: .actions) ?? -1
        #expect(captureIndex < actionsIndex)
        #expect(order.filter { $0 == .capture }.count == 1)
    }

    @Test("no line on a blocked card says that something is recorded")
    func blockedCardClaimsNoRecording() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        let linked = candidate(now: now), noLink = candidate(url: nil, now: now)
        for (event, mode) in [(linked, MeetingCaptureMode.call), (linked, .inPerson), (noLink, .inPerson)] {
            #expect(MeetingNowLogic.sourceExplanation(for: event, captureMode: mode, microphoneBlocked: true)
                == "Nothing is recorded until access is on.")
            #expect(MeetingNowLogic.sourceExplanation(for: event, captureMode: mode, microphoneBlocked: false)
                != "Nothing is recorded until access is on.")
        }
    }

    @Test("two meetings at once name the other one and count the rest")
    func otherMeetingIsNamed() {
        let now = Date(timeIntervalSinceReferenceDate: 1_000_000)
        func card(others: Int, title: String?) -> MeetingNowCandidate {
            MeetingNowCandidate(event: event(start: now), phase: .started, occurrenceKey: "fixture", peopleLine: nil,
                                timeLabel: "Starting now", otherMeetingCount: others, alsoNowTitle: title, alsoNowStart: now)
        }
        let one = card(others: 1, title: "Budget review")
        #expect(MeetingNowLogic.alsoNowLine(for: one) == "Also now: Budget review")
        #expect(MeetingNowLogic.otherMeetingsLine(for: one) == nil)
        #expect(MeetingNowLogic.alsoNowHelp(for: one).hasPrefix("Budget review, "))
        #expect(MeetingNowLogic.otherMeetingsLine(for: card(others: 2, title: "Budget review")) == "+ 1 more")
        // An event without a title still counts.
        #expect(MeetingNowLogic.alsoNowLine(for: card(others: 1, title: "  ")) == nil)
        #expect(MeetingNowLogic.otherMeetingsLine(for: card(others: 1, title: "  ")) == "1 other meeting now")
        #expect(MeetingNowLogic.otherMeetingsLine(for: card(others: 0, title: nil)) == nil)
    }

    // MARK: - Notch instruction and preview

    @Test("the review reason stays out when it repeats the lead or the request")
    func reviewReason() {
        let reason = "Place the cursor in a text field or highlight text before starting Quill."
        #expect(NotchInstructionLogic.reviewReason(status: reason, instruction: "Make this shorter") == reason)
        #expect(NotchInstructionLogic.reviewReason(status: "Review needed", instruction: "Make this shorter") == nil)
        #expect(NotchInstructionLogic.reviewReason(status: " ", instruction: "Make this shorter") == nil)
        #expect(NotchInstructionLogic.reviewReason(status: reason, instruction: reason) == nil)
    }

    @Test("work grows by each finished operation and a long request stops at its limit")
    @MainActor
    func workingPanelFollowsItsRows() {
        let bare = NotchInstructionLayout.workingHeight(instructionHeight: 32, resultHeights: [])
        #expect(NotchInstructionLayout.workingHeight(instructionHeight: 16, resultHeights: []) == bare - 16)
        #expect(NotchInstructionLayout.workingHeight(instructionHeight: 32, resultHeights: [15])
            == bare + 6 + NotchInstructionMetrics.toolResultMinHeight)
        #expect(NotchInstructionLayout.workingHeight(instructionHeight: 900, resultHeights: [])
            == NotchInstructionLayout.workingHeight(instructionHeight: 64, resultHeights: []))
    }

    @Test("a finished step stands in the middle of its row and starts its words under the status word")
    func toolResultRowAlignment() throws {
        let text = try source("design-system/organisms/notch-instruction.swift")
        let start = try #require(text.range(of: "private struct NotchToolResultRow: View {"))
        let end = try #require(text.range(of: "struct NotchPanelEdge: Shape", range: start.upperBound..<text.endIndex))
        let row = text[start.upperBound..<end.lowerBound]
        #expect(row.contains("HStack(alignment: .top, spacing: TranscriberTheme.fixed.spacing8)"))
        #expect(row.contains(".frame(width: TranscriberSpinnerMetrics.side)"))
        #expect(row.contains(".frame(minHeight: NotchInstructionMetrics.toolResultMinHeight, alignment: .leading)"))
    }

    @Test("the notch bar draws the app's spinner")
    func notchBarSpinner() throws {
        let text = try source("notch-indicator-controller.swift")
        #expect(text.contains("ProgressView().transcriberSpinner().tint(TranscriberTheme.textSecondary)"))
        #expect(!text.contains(".controlSize(.mini)"))
    }

    @Test("the question panel is as high as its question and answers, up to its limit")
    @MainActor
    func questionPanelFollowsItsContent() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 944)
        let short = ComputerUseQuestion(question: "Which calendar?", options: ["Work", "Home"])
        let long = ComputerUseQuestion(
            question: "Which calendar should the review go into?",
            options: (1...4).map { "Answer \($0): " + String(repeating: "the shared planning calendar of the team ", count: 4) })
        #expect(ComputerUseQuestionLayout.size(for: short, in: screen).height < ComputerUseQuestionLayout.maximumHeight)
        #expect(ComputerUseQuestionLayout.size(for: long, in: screen).height == ComputerUseQuestionLayout.maximumHeight)
    }

    @MainActor
    @Test("the review panel grows with its reason and stops growing with its request")
    func reviewPanelHeight() {
        let bare = NotchInstructionLayout.reviewHeight(instructionHeight: 16, reasonHeight: 0)
        #expect(NotchInstructionLayout.reviewHeight(instructionHeight: 16, reasonHeight: 30)
            == bare + 30 + TranscriberTheme.fixed.spacing8)
        #expect(NotchInstructionLayout.reviewHeight(instructionHeight: 64, reasonHeight: 0)
            == NotchInstructionLayout.reviewHeight(instructionHeight: 900, reasonHeight: 0))
        // The measured form reads the same texts the panel draws, so a long reason needs a second line.
        let short = NotchInstructionLayout.reviewHeight(instruction: "Make this shorter", status: "No text target.", width: 440)
        let long = NotchInstructionLayout.reviewHeight(
            instruction: "Make this shorter",
            status: "Place the cursor in a text field or highlight text before starting Quill, then ask again.", width: 440)
        #expect(short > bare)
        #expect(long > short)
        #expect(long < 180)
    }

    @Test("the review state leads with Review needed instead of a Done or attention line")
    func reviewStateLeadsWithReviewNeeded() {
        #expect(NotchInstructionLogic.reviewLead == "Review needed")
        #expect(NotchInstructionLogic.reviewAction == "Review in app")
        #expect(NotchInstructionLogic.dismissTitle == "Dismiss")
        #expect(NotchInstructionLogic.reviewSurfaceWidth == 420)
        #expect(NotchInstructionLogic.reviewSurfaceHeight == 184)
        #expect(NotchInstructionMetrics.instructionWidth == 440)
        #expect(NotchInstructionLogic.reviewPanelHeight == 152)
        #expect(NotchInstructionLogic.focusTarget(requiresReview: false) == .cancel)
        #expect(NotchInstructionLogic.focusTarget(requiresReview: true) == .reviewInApp)
        #expect(NotchInstructionMetrics.panelRadius == 18)
        #expect(NotchInstructionMetrics.instructionSize == 13)
        #expect(NotchInstructionLogic.reviewLead != "Done")
        #expect(NotchInstructionLogic.reviewAction != NotchInstructionLogic.dismissTitle)
    }

    @Test("Dismiss and Review in app share a baseline, move focus and a held Space cannot dismiss")
    func reviewStateGroupsActionsAndGuardsFocus() {
        #expect(NotchInstructionLogic.isReviewHandoff(previousRequiresReview: false, nextRequiresReview: true))
        #expect(!NotchInstructionLogic.isReviewHandoff(previousRequiresReview: true, nextRequiresReview: true))
        #expect(!NotchInstructionLogic.isReviewHandoff(previousRequiresReview: false, nextRequiresReview: false))
        #expect(!NotchInstructionLogic.dismissActivationAllowed(heldSpaceFromCancel: true))
        #expect(NotchInstructionLogic.dismissActivationAllowed(heldSpaceFromCancel: false))
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: []) == "Working")
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: ["Opened app", "Clicked target"]) == "Working")
        // The rows below carry the operations, so the spinner never names a finished one.
        #expect(NotchInstructionLogic.workingSummary(status: "Reading the page", toolResults: ["Opened app", "  "]) == "Working")
        #expect(NotchInstructionLogic.workingSummary(status: "Reading the page", toolResults: []) == "Reading the page")
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: ["  "]) == "Working")
    }

    @Test("the instruction panel sets no font around its buttons, so each label keeps the type of its size")
    func instructionButtonsKeepTheirOwnType() throws {
        let text = try source("design-system/organisms/notch-instruction.swift")
        // A font on the panel's root wins over the label's own and draws Review in app in regular weight.
        let start = try #require(text.range(of: "var body: some View {"))
        let end = try #require(text.range(of: "private var header: some View", range: start.upperBound..<text.endIndex))
        let root = text[start.upperBound..<end.lowerBound]
        #expect(root.contains("reviewBlock"))
        #expect(!root.contains(".font("))
    }

    @Test("the preview state trigger reads Preview state in the action panel and the stage shrinks first")
    func previewStateTriggerLabel() {
        #expect(NotchInstructionLogic.previewTriggerLabel == "Preview state")
        #expect(NotchInstructionLogic.previewTriggerTitle("Listening") == "Preview state: Listening")
        #expect(NotchInstructionLogic.stateChoices == ["Listening", "Working", "Needs approval", "Complete"])
        #expect(NotchInstructionLogic.checkedStateIndex("Working") == 1)
        #expect(NotchInstructionLogic.checkedStateIndex("Unknown") == nil)
        #expect(NotchInstructionLogic.sampleCaption == "Visual preview · sample content · no actions are executed")
        #expect(NotchInstructionLogic.previewStageHeight(availableHeight: 700) == 340)
        #expect(NotchInstructionLogic.previewStageHeight(availableHeight: 500) == 324)
        #expect(NotchInstructionLogic.previewStageHeight(availableHeight: 300) == 140)
        #expect(NotchInstructionLogic.previewStageHeight(availableHeight: 200) == 140)
        #expect(NotchInstructionLogic.previewTriggerLabel != "State")
        #expect(NotchInstructionLogic.checkedStateIndex("Listening") == 0)
        #expect(NotchInstructionLogic.checkedStateIndex("Needs approval") == 2)
    }

    // MARK: - Recording indicator style picker

    @Test("the picker lays three radio rows under shared headers and keeps both previews")
    func recordingIndicatorRows() {
        #expect(RecordingIndicatorStyleLogic.title == "Recording indicator")
        #expect(RecordingIndicatorStyleLogic.headers == ["Style", "At rest", "Recording"])
        #expect(RecordingIndicatorStyleLogic.rows.map(\.style) == [.classic, .minimal, .notch])
        #expect(RecordingIndicatorStyleLogic.rows.map(\.title) == ["Classic", "Minimal", "Notch"])
        #expect(RecordingIndicatorStyleLogic.detail(for: .classic) == "A compact floating capsule.")
        #expect(RecordingIndicatorStyleLogic.detail(for: .minimal) == "A quiet bar until you start recording.")
        #expect(RecordingIndicatorStyleLogic.detail(for: .notch) == "Activity around your camera notch.")
        #expect(RecordingIndicatorStyleLogic.atRestPreview(for: .classic) == .capsuleAtRest)
        #expect(RecordingIndicatorStyleLogic.recordingPreview(for: .classic) == .capsuleRecording)
        #expect(RecordingIndicatorStyleLogic.atRestPreview(for: .minimal) == .barAtRest)
        #expect(RecordingIndicatorStyleLogic.recordingPreview(for: .minimal) == .capsuleRecording)
        #expect(RecordingIndicatorStyleLogic.atRestPreview(for: .notch) == .notchAtRest)
        #expect(RecordingIndicatorStyleLogic.recordingPreview(for: .notch) == .notchRecording)
        #expect(RecordingIndicatorStyleLogic.recordingPreview(for: .classic) == RecordingIndicatorStyleLogic.recordingPreview(for: .minimal))
        for row in RecordingIndicatorStyleLogic.rows {
            #expect(row.atRest != row.recording)
        }
        #expect(RecordingIndicatorStyle.allCases == [.classic, .minimal, .notch])
        #expect(RecordingIndicatorStyle.classic.title == "Classic")
        #expect(RecordingIndicatorStyle.classic.description == "A compact floating capsule.")
        #expect(RecordingIndicatorStyle.minimal.title == "Minimal")
        #expect(RecordingIndicatorStyle.notch.description == "Activity around your camera notch.")
        #expect(RecordingIndicatorStyleMetrics.rowHeight == 166)
        #expect(RecordingIndicatorStyleMetrics.rowRadius == 12)
        #expect(RecordingIndicatorStyleMetrics.previewFieldSize == CGSize(width: 150, height: 124))
        #expect(RecordingIndicatorStyleMetrics.previewSpacing == 12)
        #expect(RecordingIndicatorStyleMetrics.labelColumnWidth == 160)
        #expect(RecordingIndicatorStyleMetrics.selectedBorderWidth == 2)
        // The housing stands inside the menu bar strip and the listening bar is wider than both.
        #expect(RecordingIndicatorStyleMetrics.housingSize.height < RecordingIndicatorStyleMetrics.menuBarHeight)
        #expect(RecordingIndicatorStyleMetrics.notchBarSize.width > RecordingIndicatorStyleMetrics.housingSize.width)
        #expect(RecordingIndicatorStyleMetrics.notchBarSize.width < RecordingIndicatorStyleMetrics.previewFieldSize.width)
        #expect(RecordingIndicatorStyleMetrics.rowTitleFontSize == 14)
        #expect(RecordingIndicatorStyleMetrics.rowDetailFontSize == 12)
        #expect(RecordingIndicatorStyleMetrics.capsuleWidth == 52)
    }

    // MARK: - Quill answer panel

    @MainActor
    @Test("the answer panel labels New conversation apart from Follow up and keeps its sizing bounds")
    func quillAnswerFooterAndSizing() {
        #expect(QuillAssistantLayout.padding == 16)
        #expect(QuillAssistantLayout.footerHeight == 26)
        #expect(QuillAssistantLayout.spacing == 12)
        #expect(QuillAssistantLayout.questionGap == 10)
        #expect(QuillAssistantLayout.minimumHeight == 96)
        #expect(QuillAssistantLayout.maximumHeight == 420)
        #expect(QuillAssistantLayout.height(contentHeight: 20) == 96)
        #expect(QuillAssistantLayout.height(contentHeight: 100) == 170)
        #expect(QuillAssistantLayout.height(contentHeight: 1_000) == 420)
        #expect(QuillAssistantLayout.height(contentHeight: 1_000, maximumHeight: 300) == 300)
        #expect(QuillAssistantLayout.height(contentHeight: 1_000, maximumHeight: 1_000) == 420)
        #expect(QuillAssistantLayout.footerActionGap == 12)
        #expect(QuillAssistantLayout.height(contentHeight: 500, maximumHeight: 200) == 200)
        #expect(QuillAssistantLayout.height(contentHeight: 20, maximumHeight: 50) == 96)
    }

    // MARK: - Cross-cutting

    @Test("floating surfaces read the fixed scale, so the window zoom never reaches them")
    func floatingSourcesReadTheFixedScale() throws {
        let files = Self.floatingSources.filter {
            // The capture switch and the indicator picker also stand on zoomed pages.
            !["meeting-capture-mode-control.swift", "design-system/molecules/capture-mode-switch.swift",
              "recording-indicator-style-picker.swift", "design-system/organisms/recording-indicator-picker.swift"].contains($0)
        } + ["computer-use-question.swift", "floating-meeting-transcript-panel.swift", "recording-island.swift",
             "floating-indicator-controller.swift", "overlay-artwork/compositions.swift",
             "overlay-artwork/animated-backgrounds.swift"]
        let live = try Regex(#"TranscriberTheme\.(spacing\d|corner|glyph(Small|Medium|Large|Display)|controlHeight|compactControlHeight|focusRing|(title\d|headline|body|callout|caption|metadata|font)\w*\()|(^|[^\w.])rem\("#)
        for file in files {
            for (index, line) in try source(file).split(separator: "\n", omittingEmptySubsequences: false).enumerated()
            where !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") {
                #expect(line.firstMatch(of: live) == nil, "\(file):\(index + 1) follows the window zoom: \(line)")
            }
        }
    }

    @Test("no private search highlight and no native dropdown lives in the floating sources")
    func noSearchHighlightInFloatingSources() throws {
        let forbidden = ["searchMatch", "highlightTerms", "snippetText", "subtitleHighlights", "SearchExcerptHighlight", "func highlighted"]
        let nativeMenus = [".contextMenu", "NSMenu(", "NSPopUpButton", "Menu {", ".pickerStyle(.menu)", "DatePicker("]
        for file in Self.floatingSources {
            let text = try source(file)
            for token in forbidden {
                #expect(!text.contains(token), "\(file) holds private search highlight token \(token)")
            }
            for token in nativeMenus {
                #expect(!text.contains(token), "\(file) adds a native dropdown \(token)")
            }
            #expect(!text.contains(".keyboardShortcut(.return"), "\(file) uses Return for an action")
            #expect(!text.contains(".keyboardShortcut(.defaultAction"), "\(file) uses Return for an action")
            #expect(!text.contains("TranscriberShortcut(\"k\""), "\(file) adds a Command-K action of its own")
        }
    }
}
