// ───────────────────────────────────────────────────────────────
// MODULE: Floating Surfaces Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Cross-surface copy, state, sizing, focus and boundary rules for the floating surfaces:
// Call notices, the Meeting now overlay, the notch instruction and preview, the recording
// indicator style picker, the Quill answer panel and the Vidshot pill.
import Foundation
import Testing
import MuesliCore
@testable import MuesliNativeApp

@Suite("Floating surfaces")
struct FloatingSurfacesTests {
    private static let floatingSources = [
        "meeting-notification-controller.swift",
        "design-system/organisms/muesli-call-notice.swift",
        "meeting-now-overlay-view.swift",
        "meeting-now-overlay-logic.swift",
        "design-system/organisms/meeting-now-overlay.swift",
        "meeting-capture-mode-control.swift",
        "design-system/molecules/muesli-capture-mode-switch.swift",
        "notch-indicator-controller.swift",
        "notch-instruction-preview.swift",
        "notch-instruction-logic.swift",
        "design-system/organisms/notch-instruction.swift",
        "recording-indicator-style-picker.swift",
        "design-system/organisms/muesli-recording-indicator-picker.swift",
        "quill-assistant-view.swift",
        "design-system/organisms/quill-answer-panel.swift",
        "feedback-capture-pill-state.swift",
        "feedback-capture-pill-view.swift",
        "feedback-capture-pill-logic.swift",
        "design-system/molecules/vidshot-pill.swift",
    ]

    private func source(_ relative: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("sources/muesli-native-app/\(relative)"), encoding: .utf8)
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
        #expect(state.subtitle == "The call ended. Keep recording to continue.")
        #expect(state.primaryActionLabel == "Keep recording")
        #expect(state.secondaryActionLabel == "Stop now")
        #expect(state.announcement == "Recording stops in 10 seconds.")
        let final = MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: 1)
        #expect(final.title == "Recording stops in 1 second")
        #expect(final.isFinal)
        #expect(final.announcement == "Recording stops in 1 second.")
        #expect(MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: 0).announcement == "Recording stops now.")
        #expect(MuesliCallNoticeLogic.countdownTitle(remainingSeconds: 2) == "Recording stops in 2 seconds")

        let model = MuesliCallNoticeLogic.countdownModel(remainingSeconds: 1, totalSeconds: 10, showsClose: false)
        #expect(model.kind == .countdown)
        #expect(model.title == "Recording stops in 1 second")
        #expect(model.message == "The call ended. Keep recording to continue.")
        #expect(model.primaryActionLabel == "Keep recording")
        #expect(model.secondaryActionLabel == "Stop now")
        #expect(model.primaryIsEmphasized)
        #expect(model.isFinal)
        #expect(model.progressFraction == 0.1)
        #expect(!model.showsClose)
        #expect(MuesliCallNoticeLogic.showsTimedStrip(.countdown))
        #expect(!MuesliCallNoticeLogic.showsCloseControl(.countdown))
        #expect(MuesliCallNoticeMetrics.cornerRadius == 12)
        #expect(MuesliCallNoticeMetrics.stripHeight == 3)
        #expect(MuesliCallNoticeMetrics.actionHeight == 28)
        #expect(MuesliCallNoticeMetrics.titleSize == 14)
        #expect(MuesliCallNoticeMetrics.messageSize == 12)
        #expect(MuesliCallNoticeMetrics.reservedTitleWidth > 0)
        #expect(MuesliCallNoticeLogic.cardWidth(for: .countdown) == MuesliCallNoticeMetrics.countdownCardWidth)
        #expect(MuesliCallNoticeLogic.cardWidth(for: .undo) == MuesliCallNoticeMetrics.undoCardWidth)
        #expect(MuesliCallNoticeLogic.cardWidth(for: .advisory) == MuesliCallNoticeMetrics.advisoryCardWidth)
    }

    @Test("the signal-lost notice names recording, continues if closed and offers Stop recording")
    func signalLostNoticeCopyAndStopRecording() {
        let advisory = MuesliCallNoticeLogic.advisoryModel()
        #expect(advisory.kind == .advisory)
        #expect(advisory.title == "Meeting signal lost")
        #expect(advisory.message == "Recording continues even if this notice closes.")
        #expect(advisory.primaryActionLabel == "Stop recording")
        #expect(advisory.secondaryActionLabel == nil)
        #expect(!advisory.primaryIsEmphasized)
        #expect(advisory.showsClose)
        #expect(!MuesliCallNoticeLogic.showsTimedStrip(.advisory))
        #expect(MuesliCallNoticeLogic.showsCloseControl(.advisory))
        #expect(MuesliCallNoticeLogic.transcriptInactivityTitle == "Is the meeting still happening?")
        #expect(advisory.message != MuesliCallNoticeLogic.countdownMessage)
        let inactivity = MuesliCallNoticeLogic.advisoryModel(title: MuesliCallNoticeLogic.transcriptInactivityTitle)
        #expect(inactivity.title == "Is the meeting still happening?")
        #expect(inactivity.message == MuesliCallNoticeLogic.signalLostMessage)
        let scheduled = MuesliCallNoticeLogic.advisoryModel(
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
        #expect(MuesliCallNoticeLogic.undoRemainingLabel(seconds: 1) == "1 s left")
        let model = MuesliCallNoticeLogic.undoModel(remainingSeconds: 14, undoWindow: 15)
        #expect(model.kind == .undo)
        #expect(model.title == "Meeting stopped")
        #expect(model.message == "Undo resumes this meeting.")
        #expect(model.primaryActionLabel == "Undo")
        #expect(model.remainingLabel == "14 s left")
        #expect(model.showsClose)
        #expect(!MuesliCallNoticeLogic.showsTimedStrip(.undo))
        #expect(MuesliCallNoticeLogic.focusReturnTarget(hasWindow: true, hasResponder: true) == .previousControl)
        #expect(MuesliCallNoticeLogic.focusReturnTarget(hasWindow: true, hasResponder: false) == .mainWindow)
        #expect(MuesliCallNoticeLogic.focusReturnTarget(hasWindow: false, hasResponder: true) == .none)
        let controllerSource = try? source("meeting-notification-controller.swift")
        #expect(controllerSource?.contains("MuesliCallNotice") == true)
        #expect(controllerSource?.contains("case .previousControl") == true)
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

    @Test("the capture block precedes the actions and actions wrap by measured width")
    func meetingNowNarrowOrder() throws {
        let order = MeetingNowLogic.blockOrder
        #expect(order == [.status, .title, .platform, .attendees, .divider, .capture, .actions])
        let captureIndex = order.firstIndex(of: .capture) ?? 99
        let actionsIndex = order.firstIndex(of: .actions) ?? -1
        #expect(captureIndex < actionsIndex)
        #expect(order.filter { $0 == .capture }.count == 1)
        #expect(MeetingNowLogic.actionRows(availableWidth: 416, widths: [154, 96, 90], spacing: 12) == [[0, 1, 2]])
        #expect(MeetingNowLogic.actionRows(availableWidth: 300, widths: [154, 96, 90], spacing: 12) == [[0, 1], [2]])
        #expect(MeetingNowLogic.actionRows(availableWidth: 200, widths: [154, 96, 90], spacing: 12) == [[0], [1, 2]])
        #expect(MeetingNowLogic.actionRows(availableWidth: 0, widths: [], spacing: 12).isEmpty)
        #expect(MeetingNowMetrics.minimumWindowWidth == 520)
        let overlay = try source("design-system/organisms/meeting-now-overlay.swift")
        #expect(overlay.contains("MeetingNowLogic.blockOrder"))
        #expect(!overlay.contains("candidate.phase"))
        #expect(overlay.contains("accessibilityFocused($isTitleFocused)"))
        #expect(overlay.contains("handleEscape"))
        #expect(overlay.contains("case .closePanel"))
        #expect(overlay.contains("case .dismissOverlay"))
        let view = try source("meeting-now-overlay-view.swift")
        #expect(!view.contains("ViewThatFits"))
        #expect(view.contains("MeetingNowLogic.actionRows("))
        #expect(view.contains("MeetingNowLogic.escapeOutcome("))
        #expect(view.contains("case .closePanel, .dismissOverlay"))
    }

    // MARK: - Notch instruction and preview

    @Test("the review state leads with Review needed instead of a Done or attention line")
    func reviewStateLeadsWithReviewNeeded() throws {
        #expect(NotchInstructionLogic.reviewLead == "Review needed")
        #expect(NotchInstructionLogic.reviewAction == "Review in app")
        #expect(NotchInstructionLogic.dismissTitle == "Dismiss")
        #expect(NotchInstructionLogic.reviewSurfaceWidth == 420)
        #expect(NotchInstructionLogic.reviewSurfaceHeight == 184)
        #expect(NotchInstructionLogic.reviewPanelWidth == 388)
        #expect(NotchInstructionLogic.reviewPanelHeight == 152)
        #expect(NotchInstructionLogic.focusTarget(requiresReview: false) == .cancel)
        #expect(NotchInstructionLogic.focusTarget(requiresReview: true) == .reviewInApp)
        let view = try source("design-system/organisms/notch-instruction.swift")
        #expect(view.contains("Review needed") || view.contains("NotchInstructionLogic.reviewLead"))
        #expect(!view.contains("Your attention is needed."))
        #expect(view.contains("reviewLead"))
        #expect(view.contains("Review in app") || view.contains("reviewAction"))
        #expect(view.contains("showsOutcomeRow"))
        #expect(view.contains("outcomeRow"))
        #expect(!view.contains("Color(white:"))
        #expect(!view.contains(".white"))
        #expect(!view.contains(".black"))
        #expect(view.contains("NotchInstructionMetrics"))
        #expect(NotchInstructionMetrics.panelRadius == 18)
        #expect(NotchInstructionMetrics.instructionSize == 13)
        let controller = try source("notch-indicator-controller.swift")
        #expect(!controller.contains("Your attention is needed."))
    }

    @Test("Dismiss and Review in app share a baseline, move focus and a held Space cannot dismiss")
    func reviewStateGroupsActionsAndGuardsFocus() throws {
        #expect(NotchInstructionLogic.isReviewHandoff(previousRequiresReview: false, nextRequiresReview: true))
        #expect(!NotchInstructionLogic.isReviewHandoff(previousRequiresReview: true, nextRequiresReview: true))
        #expect(!NotchInstructionLogic.isReviewHandoff(previousRequiresReview: false, nextRequiresReview: false))
        #expect(!NotchInstructionLogic.dismissActivationAllowed(heldSpaceFromCancel: true))
        #expect(NotchInstructionLogic.dismissActivationAllowed(heldSpaceFromCancel: false))
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: []) == "Working")
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: ["Opened app", "Clicked target"]) == "Clicked target")
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: ["Opened app", "  "]) == "Opened app")
        let view = try source("design-system/organisms/notch-instruction.swift")
        #expect(view.contains("dismissActivationAllowed(heldSpaceFromCancel: spaceHeldFromCancel)"))
        #expect(view.contains("spaceHeldFromCancel = event.type == .keyDown"))
        #expect(view.contains(".keyUp"))
        #expect(!view.contains("0.35"))
        #expect(view.contains("Text(instruction)"))
    }

    @Test("the preview state trigger reads Preview state in the action panel and the stage shrinks first")
    func previewStateTriggerLabel() throws {
        #expect(NotchInstructionLogic.previewTriggerLabel == "Preview state")
        #expect(NotchInstructionLogic.stateChoices == ["Listening", "Working", "Needs approval", "Complete"])
        #expect(NotchInstructionLogic.checkedStateIndex("Working") == 1)
        #expect(NotchInstructionLogic.checkedStateIndex("Unknown") == nil)
        #expect(NotchInstructionLogic.sampleCaption == "Visual preview · sample content · no actions are executed")
        #expect(NotchInstructionLogic.previewStageHeight(availableHeight: 700) == 340)
        #expect(NotchInstructionLogic.previewStageHeight(availableHeight: 500) == 324)
        #expect(NotchInstructionLogic.previewStageHeight(availableHeight: 300) == 140)
        let preview = try source("notch-instruction-preview.swift")
        #expect(preview.contains("Preview state") || preview.contains("previewTriggerLabel"))
        #expect(preview.contains("MuesliMenuTrigger("))
        #expect(preview.contains("MuesliActionSection"))
        #expect(preview.contains("kind: .radio"))
        #expect(preview.contains("mark: state == phase ? .on : .none"))
        #expect(preview.contains("Done"))
        #expect(preview.contains("sampleCaption"))
        #expect(!preview.contains("MuesliPopUpButton"))
        #expect(preview.contains(".frame(maxHeight: .infinity, alignment: .top)"))
        #expect(preview.contains("resizeStage(available: proxy.size.height)"))
        #expect(!preview.contains("proxy.size.height + stageHeight"))
    }

    // MARK: - Recording indicator style picker

    @Test("the picker lays three radio rows under shared headers and keeps both previews")
    func recordingIndicatorRows() throws {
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
        #expect(RecordingIndicatorStyleLogic.rowHeight == 166)
        #expect(RecordingIndicatorStyleLogic.rowRadius == 12)
        #expect(RecordingIndicatorStyleLogic.previewFieldSize == CGSize(width: 150, height: 124))
        #expect(RecordingIndicatorStyleLogic.selectedBorderWidth == 2)
        #expect(RecordingIndicatorStyleLogic.focusRingWidth == 2)
        #expect(RecordingIndicatorStyleLogic.focusRingOffset == 2)
        let picker = try source("recording-indicator-style-picker.swift")
        #expect(!picker.contains("LazyVGrid"))
        #expect(picker.contains("At rest"))
        #expect(picker.contains("Recording"))
        #expect(picker.contains("Button {"))
        #expect(picker.components(separatedBy: "RecordingIndicatorPreview(").count - 1 >= 2)
        let container = try source("design-system/organisms/muesli-recording-indicator-picker.swift")
        #expect(container.contains("Style"))
        #expect(!container.contains("LazyVGrid"))
    }

    // MARK: - Quill answer panel

    @MainActor
    @Test("the answer panel labels New conversation apart from Follow up and keeps its sizing bounds")
    func quillAnswerFooterAndSizing() throws {
        #expect(QuillAssistantLayout.padding == 16)
        #expect(QuillAssistantLayout.footerHeight == 26)
        #expect(QuillAssistantLayout.spacing == 12)
        #expect(QuillAssistantLayout.questionGap == 10)
        #expect(QuillAssistantLayout.minimumHeight == 96)
        #expect(QuillAssistantLayout.maximumHeight == 420)
        #expect(QuillAssistantLayout.height(contentHeight: 20) == 96)
        #expect(QuillAssistantLayout.height(contentHeight: 100) == 170)
        #expect(QuillAssistantLayout.height(contentHeight: 1_000) == 420)
        #expect(QuillAssistantLayout.height(contentHeight: 1_000, ceiling: 300) == 300)
        #expect(QuillAssistantLayout.height(contentHeight: 1_000, ceiling: 1_000) == 420)
        #expect(QuillAssistantLayout.footerActionGap == 12)
        let view = try source("quill-assistant-view.swift")
        #expect(view.contains("New conversation"))
        #expect(view.contains("Follow up"))
        #expect(view.contains("Copy") && view.contains("Copied"))
        #expect(view.contains("questionGap"))
        let panel = try source("design-system/organisms/quill-answer-panel.swift")
        #expect(panel.contains("QuillAssistantFooter"))
        #expect(panel.contains("ScrollView"))
    }

    // MARK: - Vidshot pill

    @Test("a retained failure says what survived and opens Vidshot, a lost one reports the loss")
    func vidshotFailureCopyAndActions() throws {
        let missing = FeedbackCapturePillLogic.presentation(
            for: .failed(stage: "Transcription", message: "The model is not loaded.", retainedMedia: true),
            copyAvailable: false
        )
        #expect(missing.title == "Vidshot saved without transcript")
        #expect(missing.detail == "Transcription model isn't loaded.")
        #expect(missing.actions.map(\.label) == ["Open Vidshot"])
        #expect(missing.actions.first?.kind == .primary)
        #expect(missing.actions.first?.role == .openVidshot)
        #expect(missing.showsWarningGlyph)
        let otherRetained = FeedbackCapturePillLogic.presentation(
            for: .failed(stage: "Video", message: "The encoder stopped.", retainedMedia: true),
            copyAvailable: false
        )
        #expect(otherRetained.title == "Vidshot saved without transcript")
        #expect(otherRetained.detail == "The encoder stopped.")
        #expect(otherRetained.actions.map(\.label) == ["Open Vidshot"])
        let lost = FeedbackCapturePillLogic.presentation(
            for: .failed(stage: "Save", message: "The disk was unavailable.", retainedMedia: false),
            copyAvailable: false
        )
        #expect(lost.title == "Vidshot not saved")
        #expect(lost.detail?.hasPrefix("The recording was not saved.") == true)
        #expect(lost.actions.isEmpty)
        #expect(lost.detail?.lowercased().contains("recover") != true)
        #expect(FeedbackCapturePillLogic.isMissingModel("The model is not loaded."))
        #expect(FeedbackCapturePillLogic.isMissingModel("Transcription model isn't loaded."))
        #expect(!FeedbackCapturePillLogic.isMissingModel("The encoder stopped."))
        let view = try source("feedback-capture-pill-view.swift")
        #expect(view.contains("Open Vidshot") || view.contains("openVidshotLabel"))
        #expect(FeedbackCapturePillLogic.openVidshotLabel == "Open Vidshot")
    }

    @Test("ready Copy is the main action when a callback exists and dim only without one")
    func vidshotReadyCopyEnabled() throws {
        let enabled = FeedbackCapturePillLogic.readyActions(copyAvailable: true)
        #expect(enabled.map(\.label) == ["Copy", "Open"])
        #expect(enabled[0].kind == .primary && enabled[0].isEnabled)
        #expect(enabled[1].kind == .secondary && enabled[1].isEnabled)
        let disabled = FeedbackCapturePillLogic.readyActions(copyAvailable: false)
        #expect(disabled[0].kind == .primary && !disabled[0].isEnabled)
        #expect(disabled[1].isEnabled)
        let ready = FeedbackCapturePillLogic.presentation(for: .ready, copyAvailable: true)
        #expect(ready.actions.map(\.role) == [.copy, .open])
        #expect(ready.tone == .neutral)
        let controller = try source("floating-indicator-controller.swift")
        #expect(controller.contains("copy: (() -> Void)? = nil"))
        #expect(controller.contains("copy: copy"))
    }

    @Test("the recording pill labels Discard explicitly and hiding the transient pill never discards media")
    func vidshotDiscardLabelAndPreserveMedia() throws {
        #expect(FeedbackCapturePillLogic.discardLabel == "Discard")
        #expect(FeedbackCapturePillLogic.discardHelp == "Discard Vidshot and delete this recording")
        let recording = FeedbackCapturePillLogic.presentation(for: .recording(seconds: 10, deadMicrophone: false), copyAvailable: false)
        #expect(recording.actions.map(\.role) == [.discard, .finish])
        #expect(recording.actions.first?.label == "Discard")
        let view = try source("feedback-capture-pill-view.swift")
        #expect(view.contains("FeedbackCapturePillLogic.discardLabel"))
        #expect(view.contains("FeedbackCapturePillLogic.discardHelp"))
        #expect(view.contains("case .discard: discard()"))
        #expect(!view.contains("Cancel Vidshot"))
        let controller = try source("floating-indicator-controller.swift")
        let dismissBody = controller.components(separatedBy: "func dismissFeedbackCapturePreservingActivity()").last?
            .prefix(280) ?? ""
        #expect(!dismissBody.lowercased().contains("discard"))
        #expect(dismissBody.contains("orderOut"))
        #expect(controller.contains("dismissFeedbackCapturePreservingActivity"))
        let hiddenCall = controller.components(separatedBy: "guard let state else {").last?.prefix(260) ?? ""
        #expect(hiddenCall.contains("orderOut"))
        #expect(!hiddenCall.lowercased().contains("discard"))
    }

    @Test("a confirmed disconnected microphone shows a text cue while a quiet microphone keeps the waveform")
    func vidshotMicDeadCue() {
        #expect(FeedbackCapturePillLogic.deadMicrophoneCue == "No microphone signal")
        #expect(FeedbackCapturePillLogic.microphoneCue(dead: true) == "No microphone signal")
        #expect(FeedbackCapturePillLogic.microphoneCue(dead: false) == nil)
        let dead = FeedbackCapturePillLogic.presentation(for: .recording(seconds: 5, deadMicrophone: true), copyAvailable: false)
        #expect(dead.showsMicrophoneCue)
        let quiet = FeedbackCapturePillLogic.presentation(for: .recording(seconds: 5, deadMicrophone: false), copyAvailable: false)
        #expect(!quiet.showsMicrophoneCue)
        #expect(FeedbackCapturePillState.recording(seconds: 5, deadMicrophone: true).isMicrophoneDead)
        #expect(!FeedbackCapturePillState.recording(seconds: 5, deadMicrophone: false).isMicrophoneDead)
    }

    // MARK: - Cross-cutting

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
            #expect(!text.contains("MuesliShortcut(\"k\""), "\(file) adds a Command-K action of its own")
        }
        let controller = try source("meeting-notification-controller.swift")
        #expect(controller.contains("MuesliCallNotice"))
    }
}
