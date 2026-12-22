// ───────────────────────────────────────────────────────────────
// MODULE: Floating Surfaces Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Cross-surface copy, state, sizing, focus and boundary rules for the floating surfaces:
// Call notices, the Meeting now overlay, the notch instruction and preview, the recording
// indicator style picker and the Quill answer panel.
import Foundation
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
        #expect(state.subtitle == "The call ended. Keep recording to continue.")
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
        #expect(model.message == "The call ended. Keep recording to continue.")
        #expect(model.primaryActionLabel == "Keep recording")
        #expect(model.secondaryActionLabel == "Stop now")
        #expect(model.primaryIsEmphasized)
        #expect(model.isFinal)
        #expect(model.progressFraction == 0.1)
        #expect(!model.showsClose)
        #expect(TranscriberCallNoticeLogic.showsTimedStrip(.countdown))
        #expect(!TranscriberCallNoticeLogic.showsCloseControl(.countdown))
        #expect(TranscriberCallNoticeMetrics.cornerRadius == 12)
        #expect(TranscriberCallNoticeMetrics.stripHeight == 3)
        #expect(TranscriberCallNoticeMetrics.actionHeight == 28)
        #expect(TranscriberCallNoticeMetrics.titleSize == 14)
        #expect(TranscriberCallNoticeMetrics.messageSize == 12)
        #expect(TranscriberCallNoticeMetrics.reservedTitleWidth > 0)
        #expect(TranscriberCallNoticeLogic.cardWidth(for: .countdown) == TranscriberCallNoticeMetrics.countdownCardWidth)
        #expect(TranscriberCallNoticeLogic.cardWidth(for: .undo) == TranscriberCallNoticeMetrics.undoCardWidth)
        #expect(TranscriberCallNoticeLogic.cardWidth(for: .advisory) == TranscriberCallNoticeMetrics.advisoryCardWidth)
    }

    @Test("the signal-lost notice names recording, continues if closed and offers Stop recording")
    func signalLostNoticeCopyAndStopRecording() {
        let advisory = TranscriberCallNoticeLogic.advisoryModel()
        #expect(advisory.kind == .advisory)
        #expect(advisory.title == "Meeting signal lost")
        #expect(advisory.message == "Recording continues even if this notice closes.")
        #expect(advisory.primaryActionLabel == "Stop recording")
        #expect(advisory.secondaryActionLabel == nil)
        #expect(!advisory.primaryIsEmphasized)
        #expect(advisory.showsClose)
        #expect(!TranscriberCallNoticeLogic.showsTimedStrip(.advisory))
        #expect(TranscriberCallNoticeLogic.showsCloseControl(.advisory))
        #expect(TranscriberCallNoticeLogic.transcriptInactivityTitle == "Is the meeting still happening?")
        #expect(advisory.message != TranscriberCallNoticeLogic.countdownMessage)
        let inactivity = TranscriberCallNoticeLogic.advisoryModel(title: TranscriberCallNoticeLogic.transcriptInactivityTitle)
        #expect(inactivity.title == "Is the meeting still happening?")
        #expect(inactivity.message == TranscriberCallNoticeLogic.signalLostMessage)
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
    func meetingNowNarrowOrder() {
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
        #expect(MeetingNowLogic.actionRows(availableWidth: 416, widths: [154, 96, 90], spacing: 0) == [[0, 1, 2]])
        #expect(MeetingNowLogic.actionRows(availableWidth: 154, widths: [154, 96, 90], spacing: 12) == [[0], [1], [2]])
        #expect(MeetingNowMetrics.cardWidth + 2 * MeetingNowMetrics.outerClearance == MeetingNowMetrics.minimumWindowWidth)
    }

    // MARK: - Notch instruction and preview

    @Test("the review state leads with Review needed instead of a Done or attention line")
    func reviewStateLeadsWithReviewNeeded() {
        #expect(NotchInstructionLogic.reviewLead == "Review needed")
        #expect(NotchInstructionLogic.reviewAction == "Review in app")
        #expect(NotchInstructionLogic.dismissTitle == "Dismiss")
        #expect(NotchInstructionLogic.reviewSurfaceWidth == 420)
        #expect(NotchInstructionLogic.reviewSurfaceHeight == 184)
        #expect(NotchInstructionLogic.reviewPanelWidth == 388)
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
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: ["Opened app", "Clicked target"]) == "Clicked target")
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: ["Opened app", "  "]) == "Opened app")
        #expect(NotchInstructionLogic.workingSummary(status: "Working", toolResults: ["  "]) == "Working")
    }

    @Test("the preview state trigger reads Preview state in the action panel and the stage shrinks first")
    func previewStateTriggerLabel() {
        #expect(NotchInstructionLogic.previewTriggerLabel == "Preview state")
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
        #expect(RecordingIndicatorStyleMetrics.focusRingWidth == 2)
        #expect(RecordingIndicatorStyleMetrics.focusRingOffset == 2)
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
