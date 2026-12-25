// ───────────────────────────────────────────────────────────────
// MODULE: Notch Indicator Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `TranscriberTheme.fixed`.
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore
import os

// MARK: - 2. NOTCH TOOL RESULT
/// A bounded display summary. Full tool responses belong in the dictation trace.
struct NotchToolResult: Identifiable, Equatable {
    let id: UUID
    let message: String
    let failed: Bool

    init?(_ event: ComputerUseTraceEvent) {
        guard event.kind == "tool_result", let summary = event.compactSummary else { return nil }
        let text = summary.prefix(181).split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        guard !text.isEmpty else { return nil }
        id = event.id
        message = text.count > 180 ? String(text.prefix(179)) + "…" : text
        failed = ["failed", "unsupported", "cancelled", "needsConfirmation"].contains(event.status ?? "")
    }
}

// MARK: - 3. NOTCH STATUS
enum NotchStatus: Equatable {
    case loading, warning, success, cursor
}

// MARK: - 4. NOTCH OUTCOME
enum NotchOutcome: Equatable {
    case success, needsInput, failure

    var color: NSColor {
        switch self {
        case .success: return NSColor.transcriberHex(TranscriberTheme.successTextHex)
        case .needsInput: return NSColor.transcriberHex(TranscriberTheme.warningTextHex)
        case .failure: return NSColor.transcriberHex(TranscriberTheme.recordingFillHex)
        }
    }
    var title: String {
        switch self {
        case .success: return "Done"
        case .needsInput: return "Needs input"
        case .failure: return "Failed"
        }
    }
    var duration: TimeInterval? {
        switch self {
        case .success: return 2
        case .needsInput: return nil
        case .failure: return 5
        }
    }

    static func quillFailure(_ error: Error) -> Self {
        guard let error = error as? QuilTransformationError else { return .failure }
        switch error {
        case .noTextTarget, .accessibilityPermissionRequired, .selectionTooLong,
             .emptyInstruction, .selectionChanged, .unsupportedModel, .modelUnavailable:
            return .needsInput
        case .emptyResponse, .responseTooLong, .nonReplacementResponse:
            return .failure
        }
    }

    static func computerUse(_ status: ComputerUsePlannerRuntimeResult.Status) -> Self? {
        switch status {
        case .done: return .success
        case .needsConfirmation: return .needsInput
        case .failed, .timedOut: return .failure
        case .cancelled: return nil
        }
    }
}

// MARK: - 5. NOTCH WAVEFORM LEVEL
/// Visual noise gate only; never changes captured audio or transcription.
enum NotchWaveformLevel {
    static func amplitude(decibels: Float) -> CGFloat {
        guard decibels.isFinite, decibels > -50 else { return 0 }
        let normalized = CGFloat(min(1, (decibels + 50) / 30))
        return normalized * normalized
    }
}

// MARK: - 6. NOTCH ACTIVITY VISIBILITY
struct NotchActivityVisibility {
    private(set) var active = false
    private(set) var dismissAt: Date?

    mutating func update(active: Bool, now: Date) -> Bool {
        let wasActive = self.active
        if active {
            dismissAt = nil
        } else if self.active {
            // Defer only to the next UI turn so the synchronous successful-paste
            // callback can request its completion pulse. No idle grace period.
            dismissAt = now
        }
        self.active = active
        return active || wasActive || (dismissAt.map { now < $0 } ?? false)
    }

    mutating func complete(now: Date) {
        guard !active else { return }
        dismissAt = now.addingTimeInterval(NotchCompletionTiming.duration)
    }
}

// MARK: - 7. NOTCH INDICATOR GEOMETRY
/// Screen coordinates come from AppKit, in points, including nonzero display origins.
struct NotchIndicatorGeometry: Equatable {
    let cutout: CGRect
    let wingWidth: CGFloat
    /// The right wing of the recording island, which sizes each wing to its own controls.
    /// Nil for every other notch state, which keeps the shared wing rule below.
    var islandRightWing: CGFloat? = nil
    /// The part of the left wing a notice, or the clock of a pause, adds to the recording island's label.
    var islandNoticeWidth: CGFloat = 0

    // First-pass menu-bar clearance: shorten the original 110-point right wing
    // by 32 points without moving the camera gap. This does not detect the system
    // privacy item's frame; verify clearance on the user's display/layout.
    var rightWingWidth: CGFloat {
        if let islandRightWing { return islandRightWing }
        return cutout.width > 0 ? min(wingWidth, 78) : wingWidth
    }

    /// The recording island's geometry. Beside a camera housing the left wing carries close,
    /// the label and the waveform while the right wing keeps pause and stop inside the 78 point
    /// clearance. Without a housing the island floats as one capsule below the screen edge.
    /// A notice, or the clock of a pause, widens the label to the left, as far as the screen has room.
    func recordingIsland(in screen: CGRect, notice: String? = nil, status: String? = nil,
                         pause: RecordingIslandLayout.Pause? = nil) -> Self {
        let layout = RecordingIslandLayout.self
        let wanted = layout.labelWidth(notice: notice, floating: cutout.width == 0, status: status, pause: pause)
            - layout.labelWidth
        if cutout.width > 0 {
            let room = max(0, cutout.minX - screen.minX)
            let wing = min(room, layout.leftWingWidth)
            let extra = min(wanted, room - wing)
            return Self(cutout: cutout, wingWidth: wing + extra,
                        islandRightWing: layout.rightWingWidth, islandNoticeWidth: extra)
        }
        let height = layout.floatingHeight(menuBarHeight: cutout.height)
        let half = min(layout.floatingWidth, screen.width) / 2
        let extra = min(wanted, max(0, cutout.midX - half - screen.minX))
        return Self(cutout: CGRect(x: cutout.midX, y: cutout.maxY - layout.edgeClearance - height,
                                   width: 0, height: height),
                    wingWidth: half + extra, islandRightWing: half, islandNoticeWidth: extra)
    }

    /// The bar with its left wing wide enough for a line that names a meeting beside a dictation.
    /// The right wing keeps its width, and an open panel below stays where it is.
    func widenedLeft(for line: String, hasDisclosure: Bool, in screen: CGRect) -> Self {
        let font = TranscriberTheme.nativeFont(size: RecordingIslandLayout.statusSize, scale: 1)
        let text = ceil((line as NSString).size(withAttributes: [.font: font]).width)
        // The wing's insets, the icon and its gap, and the disclosure chevron when there is one.
        let chrome = 2 * TranscriberTheme.fixed.spacing8 + TranscriberTheme.fixed.glyphMedium + TranscriberTheme.fixed.spacing6
            + (hasDisclosure ? TranscriberTheme.fixed.compactControlHeight + TranscriberTheme.fixed.spacing4 : 0)
        let room = max(0, cutout.minX - screen.minX - wingWidth)
        let extra = min(max(0, chrome + text - wingWidth), room)
        return Self(cutout: cutout, wingWidth: wingWidth + extra, islandRightWing: rightWingWidth,
                    islandNoticeWidth: extra)
    }

    static func resolve(screen: CGRect, topInset: CGFloat, left: CGRect?, right: CGRect?) -> Self? {
        guard topInset.isFinite, topInset > 0, topInset < screen.height / 4,
              let left, let right,
              left.width > 0, right.width > 0,
              left.maxX < right.minX,
              left.minX >= screen.minX, right.maxX <= screen.maxX,
              abs(left.maxY - screen.maxY) < 1,
              abs(right.maxY - screen.maxY) < 1 else { return nil }
        let width = right.minX - left.maxX
        guard width < screen.width / 2 else { return nil }
        let wing = min(110, left.width, right.width)
        guard wing >= 80 else { return nil }
        return Self(cutout: CGRect(x: left.maxX, y: screen.maxY - topInset,
                                  width: width, height: topInset), wingWidth: wing)
    }

    /// External displays use the same surface, with no space reserved for a camera.
    static func presentation(screen: CGRect, visibleFrame: CGRect, topInset: CGFloat,
                             left: CGRect?, right: CGRect?) -> Self {
        if let physical = resolve(screen: screen, topInset: topInset, left: left, right: right) {
            return physical
        }
        // Keep controls usable when the menu bar is hidden, and stay at the screen's top edge.
        let height = max(CGFloat(28), min(32, screen.maxY - visibleFrame.maxY))
        return Self(cutout: CGRect(x: screen.midX, y: screen.maxY - height, width: 0, height: height),
                    wingWidth: min(110, screen.width / 2))
    }

    func frame() -> CGRect {
        let height = cutout.height
        return CGRect(x: cutout.minX - wingWidth, y: cutout.maxY - height,
                      width: wingWidth + cutout.width + rightWingWidth, height: height)
    }

    /// The panel passes the height its texts need in every state. Without one a review keeps 180
    /// points and work 100 plus 34 for each result.
    func instructionFrame(in screen: CGRect, requiresReview: Bool = false, resultCount: Int = 0,
                          fittedHeight: CGFloat? = nil) -> CGRect {
        let width = instructionWidth(in: screen)
        let height = fittedHeight ?? (requiresReview ? 180 : 100 + CGFloat(min(max(resultCount, 0), 3)) * 34)
        return CGRect(x: expandedOriginX(width: width, in: screen),
                      y: cutout.minY - height, width: width, height: height)
    }

    func instructionWidth(in screen: CGRect) -> CGFloat { min(NotchInstructionMetrics.instructionWidth, screen.width) }

    func expandedOriginX(width: CGFloat, in screen: CGRect) -> CGFloat {
        // Match the visible asymmetric bar without shifting the physical camera gap. A passing
        // notice widens the bar, and an open panel below it stays where it is.
        min(max(frame().midX + islandNoticeWidth / 2 - width / 2, screen.minX), screen.maxX - width)
    }
}

// MARK: - 8. NOTCH INDICATOR PANEL
@MainActor
private final class NotchIndicatorPanel: NSPanel {
    var acceptsKeyboardInput = false
    override var canBecomeKey: Bool { acceptsKeyboardInput }
    override var canBecomeMain: Bool { false }
}

// MARK: - 9. NOTCH INDICATOR CONTROLLER
/// Owns only presentation; recording and meeting state remain in the existing controller.
@MainActor
final class NotchIndicatorController {
    #if DEBUG
    private static let lifecycleLogger = Logger(subsystem: "com.skilled.transcriber.native", category: "NotchLifecycle")
    #endif

    /// Local debug metadata only: no transcript, tool response, or application names.
    private func logPresentation(_ action: String) {
        #if DEBUG
        let frame = panel.map { NSStringFromRect($0.frame) } ?? "none"
        Self.lifecycleLogger.notice("\(action, privacy: .public) active=\(self.visibility.active) visible=\(self.isVisible) appHidden=\(NSApp?.isHidden ?? false) hasContent=\(self.panel?.contentView != nil) frame=\(frame, privacy: .public)")
        #endif
    }

    private var panel: NSPanel?
    private var geometry: NotchIndicatorGeometry?
    private var title = "Ready"
    private var detail = ""
    private var recording = false
    private(set) var cursorInsertionStopped = false
    private var paused = false
    private var meeting = false
    private(set) var meetingStatus: String?
    private var handsFree = false
    private var activationID = 0
    private var completionID = 0
    private var dismissActivity: DispatchWorkItem?
    private var visibility = NotchActivityVisibility()
    private var icon = NSImage()
    private var accent = RecordingIndicatorPalette.accent
    private var instructionPanel: NSPanel?
    private var question: ComputerUseQuestionSession?
    private var instruction: String?
    private(set) var instructionStatus = ""
    private var toolResults: [NotchToolResult] = []
    private(set) var appName = ""
    private(set) var appIcon: NSImage?
    private var transcriptHovered = false
    private var transcriptDismissed = false
    private var transcriptExit: DispatchWorkItem?
    var meetingTranscriptEnabled = false {
        didSet {
            guard oldValue != meetingTranscriptEnabled else { return }
            transcriptDismissed = false
            if !meetingTranscriptEnabled { closeMeetingTranscript() }
        }
    }
    private lazy var meetingTranscript = FloatingMeetingTranscriptPanelController(
        usesNotchBackground: true,
        onHoverChanged: { [weak self] in self?.setMeetingTranscriptHovered($0) },
        onOpenNotes: { [weak self] in self?.closeMeetingTranscript(); self?.onOpenMeetingNotes?() },
        onDismiss: { [weak self] in self?.dismissMeetingTranscript() },
        onTogglePause: { [weak self] in self?.onToggleMeetingPause?() },
        onSetCaptureMode: { [weak self] in self?.onSetMeetingCaptureMode?($0) },
        onRetryCaptureMode: { [weak self] in self?.onRetryMeetingCaptureMode?() },
        onOwnMenuClosed: { [weak self] in self?.meetingTranscriptMenuClosed() }
    )
    var onOpenMeetingNotes: (() -> Void)?
    var meetingTranscriptFrame: CGRect? {
        meetingTranscript.isVisible ? instructionPanel?.frame : nil
    }

    func updateMeetingTranscript(transcript: String, partialYou: String, partialOthers: String) {
        meetingTranscript.update(transcript: transcript, partialYou: partialYou, partialOthers: partialOthers)
    }

    func setMeetingTranscriptHovered(_ hovered: Bool) {
        transcriptExit?.cancel()
        guard meeting, recording, meetingTranscriptEnabled else { return }
        if hovered {
            guard !transcriptDismissed else { return }
            transcriptHovered = true
            render()
        } else {
            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                let point = self.pointerLocation()
                guard self.panel?.frame.contains(point) != true,
                      self.meetingTranscriptFrame?.contains(point) != true,
                      !self.meetingTranscript.containsMouseLocation(at: point) else { return }
                self.transcriptDismissed = false
                self.closeMeetingTranscript()
            }
            transcriptExit = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
        }
    }

    /// The transcript panel's own model menu closed, so a hide it held back is asked again.
    private func meetingTranscriptMenuClosed() {
        guard meeting, recording, meetingTranscriptEnabled, meetingTranscript.isVisible else { return }
        setMeetingTranscriptHovered(false)
    }

    /// Set by tests to mark the open menu as the transcript panel's own model menu.
    var transcriptMenuRequestID: UUID? {
        get { meetingTranscript.modelMenuRequestID }
        set { meetingTranscript.modelMenuRequestID = newValue }
    }

    func dismissMeetingTranscript() {
        transcriptDismissed = true
        closeMeetingTranscript()
    }

    var expandedPanelFrame: CGRect? {
        instructionPanel?.isVisible == true ? instructionPanel?.frame : nil
    }

    private func closeMeetingTranscript(renderImmediately: Bool = true) {
        transcriptExit?.cancel()
        transcriptHovered = false
        meetingTranscript.hide()
        if renderImmediately { render() }
    }

    private var expanded = true
    private var screenBounds = CGRect.zero
    private var requiresReview = false
    private(set) var quillAnswer: String?
    private(set) var quillQuestion: String?
    private var onQuillDismiss: (() -> Void)?
    private var onQuillNewConversation: (() -> Void)?
    private var onQuillFollowUp: (() -> Void)?
    private(set) var outcome: NotchOutcome?
    private(set) var status: NotchStatus?
    private(set) var statusDismissAt: Date?
    var statusMessage: String? { status == nil ? nil : instruction }
    private let resolveGeometry: (NSScreen) -> NotchIndicatorGeometry?

    private let pointerLocation: () -> NSPoint
    private let scheduleOutcomeDismissal: @MainActor (TimeInterval, DispatchWorkItem) -> Void

    init(resolveGeometry: @escaping (NSScreen) -> NotchIndicatorGeometry? = NotchIndicatorController.geometry,
         pointerLocation: @escaping () -> NSPoint = { NSEvent.mouseLocation },
         scheduleOutcomeDismissal: @escaping @MainActor (TimeInterval, DispatchWorkItem) -> Void = { duration, work in
             DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
         },
         ) {
        self.pointerLocation = pointerLocation
        self.resolveGeometry = resolveGeometry
        self.scheduleOutcomeDismissal = scheduleOutcomeDismissal
    }
    var onReview: (() -> Void)?
    var onOpenHome: (() -> Void)?
    var onCancel: (() -> Void)?
    var onToggleMeetingPause: (() -> Void)?
    var onSetMeetingCaptureMode: ((MeetingCaptureMode) -> Void)?
    var onRetryMeetingCaptureMode: (() -> Void)?

    func setMeetingCaptureMode(_ presentation: MeetingCaptureModePresentation) {
        meetingTranscript.setCaptureMode(presentation)
    }

    func setMeetingModels(_ models: @escaping () -> FloatingMeetingModels?) { meetingTranscript.setModels(models) }
    func setMeetingTimeline(_ timeline: @escaping () -> LiveTranscriptTimeline?) { meetingTranscript.setTimeline(timeline) }
    var onStopMeeting: (() -> Void)?
    var onStopRecording: (() -> Void)?
    var powerProvider: (() -> Float)?
    /// The recorded time of the running meeting, without its pauses, read each time the island draws it.
    var recordedTime: (() -> MeetingRecordedTime?)?

    var isVisible: Bool { panel?.isVisible == true }
    var screenFrame: CGRect? { isVisible ? panel?.frame : nil }

    static func geometry(for screen: NSScreen) -> NotchIndicatorGeometry? {
        NotchIndicatorGeometry.presentation(screen: screen.frame, visibleFrame: screen.visibleFrame,
            topInset: screen.safeAreaInsets.top,
            left: screen.auxiliaryTopLeftArea, right: screen.auxiliaryTopRightArea)
    }

    @discardableResult
    func show(on screen: NSScreen, title: String, detail: String,
              recording: Bool, paused: Bool, meeting: Bool, handsFree: Bool, active: Bool, icon: NSImage,
              accent: NSColor, instruction: String? = nil, instructionStatus: String = "",
              appName: String = "", appIcon: NSImage? = nil, question: ComputerUseQuestionSession? = nil,
              toolResults: [NotchToolResult] = [], status: NotchStatus? = nil,
              meetingStatus: String? = nil, cursorInsertionStopped: Bool = false, renderImmediately: Bool = true) -> Bool {
        guard let geometry = resolveGeometry(screen) else { hide(); return false }
        let continuesStatus = status != nil && self.status == status && isVisible
        quillAnswer = nil
        quillQuestion = nil
        onQuillDismiss = nil
        onQuillNewConversation = nil
        onQuillFollowUp = nil
        requiresReview = false
        self.status = status
        statusDismissAt = nil
        outcome = status == .warning ? .needsInput : (status == .success ? .success : nil)
        dismissActivity?.cancel()
        dismissActivity = nil
        let now = Date()
        if active && !visibility.active {
            expanded = true
            activationID += 1
            completionID = 0
        }
        guard visibility.update(active: active, now: now) else {
            hide()
            // Supported but intentionally hidden: do not show the floating fallback.
            return true
        }
        self.icon = icon
        if self.question?.id != question?.id { expanded = true }
        self.question = question
        self.instruction = instruction
        self.instructionStatus = instructionStatus
        self.toolResults = toolResults
        self.appName = appName
        self.appIcon = appIcon
        if self.screenBounds != screen.visibleFrame {
            transcriptDismissed = false
        }
        self.screenBounds = screen.visibleFrame
        self.accent = accent
        if meeting && active {
            // The paused island draws its clock beside the title, so the label needs room for both.
            let standing = paused && recording && meetingStatus == nil ? recordedTime?() : nil
            let pause = standing.map { (word: title, clock: $0.clock(at: now)) }
            self.geometry = geometry.recordingIsland(in: screen.frame, notice: meetingStatus == nil ? nil : title,
                                                     status: meetingStatus, pause: pause)
        } else if active, let meetingStatus {
            self.geometry = geometry.widenedLeft(for: meetingStatus, hasDisclosure: instruction != nil || question != nil,
                                                 in: screen.frame)
        } else {
            self.geometry = geometry
        }
        self.title = title
        self.detail = detail
        self.meetingStatus = meetingStatus
        self.recording = recording
        self.cursorInsertionStopped = cursorInsertionStopped && recording && !meeting
        self.paused = paused
        if !meeting || !recording {
            closeMeetingTranscript(renderImmediately: false)
            meetingTranscript.reset()
            transcriptDismissed = false
        }
        meetingTranscript.setPaused(paused)
        self.meeting = meeting
        self.handsFree = handsFree
        if panel == nil {
            let panel = NotchIndicatorPanel(contentRect: .zero,
                styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .statusBar
            panel.backgroundColor = .clear
            panel.isOpaque = false
            panel.hasShadow = false
            panel.hidesOnDeactivate = false
            panel.isReleasedWhenClosed = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            self.panel = panel
        }
        if status != nil && !continuesStatus { expanded = true }
        if renderImmediately {
            render()
            panel?.orderFrontRegardless()
        }
        logPresentation("show")
        scheduleDismissal()
        return true
    }

    private func scheduleDismissal() {
        dismissActivity?.cancel()
        dismissActivity = nil
        if let deadline = visibility.dismissAt {
            let work = DispatchWorkItem { [weak self] in
                guard let self, !self.visibility.active,
                      self.visibility.dismissAt == deadline else { return }
                self.hide()
            }
            dismissActivity = work
            DispatchQueue.main.asyncAfter(deadline: .now() + max(0, deadline.timeIntervalSinceNow), execute: work)
        }
    }

    func hide(reason: String = #function) {
        closeMeetingTranscript()
        transcriptDismissed = false
        logPresentation("hide from \(reason)")
        quillAnswer = nil
        quillQuestion = nil
        onQuillDismiss = nil
        onQuillNewConversation = nil
        onQuillFollowUp = nil
        status = nil
        cursorInsertionStopped = false
        statusDismissAt = nil
        outcome = nil
        requiresReview = false
        instructionPanel?.orderOut(nil)
        instructionPanel?.contentView = nil
        instruction = nil
        question = nil
        dismissActivity?.cancel()
        dismissActivity = nil
        visibility = NotchActivityVisibility()
        completionID = 0
        panel?.orderOut(nil)
        // Releasing the hosted view cancels waveform/activation tasks while hidden.
        panel?.contentView = nil
    }

    /// Geometry-only update: retain the result, disclosure state, callbacks and
    /// original dismissal task. A detached built-in display must not lose a
    /// pending review; show that existing result below the external menu bar.
    @discardableResult
    func refreshOutcomePlacement(on screen: NSScreen?) -> Bool {
        guard outcome != nil || status != nil || quillAnswer != nil else { return false }
        guard let screen else { return true }
        let resolved = resolveGeometry(screen)
        if status != nil && resolved == nil { return false }
        screenBounds = screen.visibleFrame
        geometry = resolved ?? NotchIndicatorGeometry(
            cutout: CGRect(x: screen.visibleFrame.midX, y: screen.visibleFrame.maxY - 32,
                           width: 0, height: 32), wingWidth: 110)
        render()
        panel?.orderFrontRegardless()
        return true
    }

    @discardableResult
    func showStatus(on screen: NSScreen, kind: NotchStatus, message: String,
                    duration: TimeInterval? = nil) -> Bool {
        if duration == nil, status == kind, instruction == message, isVisible {
            if refreshOutcomePlacement(on: screen) { return true }
            hide()
            return false
        }
        let title: String
        let color: NSColor
        switch kind {
        case .loading: title = "Working"; color = NSColor.transcriberHex(TranscriberTheme.defaultAccentHex)
        case .warning: title = "Notice"; color = NSColor.transcriberHex(TranscriberTheme.warningTextHex)
        case .success: title = "Done"; color = NSColor.transcriberHex(TranscriberTheme.successTextHex)
        case .cursor: title = "Computer use"; color = NSColor.transcriberHex(TranscriberTheme.infoHex)
        }
        guard show(on: screen, title: title, detail: message, recording: false,
                   paused: false, meeting: false, handsFree: false, active: true,
                   icon: TranscriberGlyphImage.image(.waveform, size: 18),
                   accent: color, instruction: message, status: kind) else { return false }
        if let duration {
            statusDismissAt = Date().addingTimeInterval(duration)
            let work = DispatchWorkItem { [weak self] in self?.hide() }
            dismissActivity = work
            DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
        }
        return true
    }

    func showCompletion() {
        guard outcome == nil else { return }
        guard isVisible, !visibility.active else { return }
        visibility.complete(now: Date())
        completionID += 1
        render()
        scheduleDismissal()
    }

    @discardableResult
    func showOutcome(on screen: NSScreen, outcome: NotchOutcome, instruction: String?, message: String, icon: NSImage) -> Bool {
        guard show(on: screen, title: outcome.title, detail: message, recording: false, paused: false,
                   meeting: false, handsFree: false, active: true,
                   icon: icon, accent: outcome.color,
                   instruction: outcome == .success ? nil : (instruction ?? message), instructionStatus: message) else { return false }
        self.outcome = outcome
        requiresReview = outcome == .needsInput
        expanded = true
        render()
        if let duration = outcome.duration {
            let work = DispatchWorkItem { [weak self] in self?.hide() }
            dismissActivity = work
            scheduleOutcomeDismissal(duration, work)
        }
        return true
    }

    @discardableResult
    func showQuillAnswer(_ answer: String, question: String? = nil, on screen: NSScreen, onDismiss: @escaping () -> Void,
                         onNewConversation: @escaping () -> Void = {}, onFollowUp: @escaping () -> Void) -> Bool {
        guard show(on: screen, title: "Quill", detail: "Response", recording: false, paused: false,
            meeting: false, handsFree: false, active: true, icon: QuillIcon.image(), accent: .white,
            instruction: answer, renderImmediately: false) else { return false }
        quillAnswer = answer
        quillQuestion = question
        onQuillDismiss = onDismiss
        onQuillNewConversation = onNewConversation
        onQuillFollowUp = onFollowUp
        expanded = true
        render()
        panel?.orderFrontRegardless()
        return true
    }

    func updateQuillQuestion(_ question: String) {
        guard quillAnswer != nil else { return }
        quillQuestion = question
        render()
    }

    private func dismissQuillAnswer() {
        guard quillAnswer != nil else { return }
        let callback = onQuillDismiss
        hide()
        callback?()
    }

    /// Ends the shown conversation and hands over to the owner, which starts listening at once. The
    /// close button only ends it.
    func startNewQuillConversation() {
        guard quillAnswer != nil else { return }
        let callback = onQuillNewConversation
        hide()
        callback?()
    }

    func toggleInstructionExpansion() {
        expanded.toggle()
        render()
    }

    private var showsTranscriptPanel: Bool {
        meeting && recording && meetingTranscriptEnabled && transcriptHovered
    }

    private var showsPanel: Bool {
        visibility.active && (showsTranscriptPanel || (expanded && (question != nil || instruction?.isEmpty == false)))
    }

    private func render() {
        renderBar()
        renderInstruction()
    }

    private func renderBar() {
        guard let geometry, let panel else { return }
        let frame = geometry.frame()
        panel.setFrame(frame, display: true)
        let view = NotchIndicatorView(geometry: geometry, active: visibility.active, activationID: activationID,
            completionID: completionID, handsFree: handsFree, accent: accent,
            title: title, detail: detail, recording: recording, paused: paused, meeting: meeting,
            meetingStatus: meetingStatus, icon: icon,
            onCancel: { [weak self] in self?.cancelOrDismiss() },
            onToggleMeetingPause: { [weak self] in self?.onToggleMeetingPause?() },
            onStopMeeting: { [weak self] in self?.onStopMeeting?() },
            onStopRecording: { [weak self] in self?.onStopRecording?() },
            onOpenHome: { [weak self] in self?.onOpenHome?() },
            hasInstruction: instruction != nil || question != nil, expanded: expanded, requiresReview: requiresReview, outcome: outcome, isStatus: status != nil || quillAnswer != nil, isQuillAnswer: quillAnswer != nil,
            onToggleInstruction: { [weak self] in self?.toggleInstructionExpansion() },
            power: { [weak self] in self?.powerProvider?() ?? -160 },
            onHover: { [weak self] in self?.setMeetingTranscriptHovered($0) },
            cursorInsertionStopped: cursorInsertionStopped,
            recordedTime: { [weak self] in self?.recordedTime?() },
            panelOpen: showsPanel)
        if let hosting = panel.contentView as? NSHostingView<NotchIndicatorView> {
            hosting.rootView = view
        } else {
            panel.contentView = NSHostingView(rootView: view)
        }
    }

    private func renderInstruction() {
        let showsTranscript = showsTranscriptPanel
        guard let geometry, showsPanel else {
            meetingTranscript.hide()
            instructionPanel?.orderOut(nil)
            instructionPanel?.contentView = nil
            return
        }
        if instructionPanel == nil {
            let panel = NotchIndicatorPanel(contentRect: .zero,
                styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .statusBar
            panel.backgroundColor = .clear
            panel.isOpaque = false
            panel.hasShadow = false
            panel.hidesOnDeactivate = false
            panel.isReleasedWhenClosed = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            instructionPanel = panel
        }
        if showsTranscript, let instructionPanel {
            let size = FloatingMeetingTranscriptLayout.panelSize()
            // The panel takes the bar's width and joins it flush, as the Quill answer does. It
            // never narrows below the floating panel's own width.
            let width = max(size.width, min(geometry.frame().width, screenBounds.width))
            let frame = CGRect(x: geometry.expandedOriginX(width: width, in: screenBounds),
                y: max(screenBounds.minY, geometry.cutout.minY - size.height),
                width: width, height: size.height)
            (instructionPanel as? NotchIndicatorPanel)?.acceptsKeyboardInput = false
            if !meetingTranscript.isVisible {
                instructionPanel.contentView = NSView(frame: CGRect(origin: .zero,
                                                                     size: CGSize(width: width, height: size.height)))
            }
            instructionPanel.setFrame(frame, display: true)
            meetingTranscript.setAccent(Color(nsColor: accent))
            if let container = instructionPanel.contentView {
                meetingTranscript.show(in: container, frame: container.bounds)
            }
            instructionPanel.orderFrontRegardless()
            return
        }
        meetingTranscript.hide()
        (instructionPanel as? NotchIndicatorPanel)?.acceptsKeyboardInput = question != nil
        if let quillAnswer {
            let width = min(geometry.frame().width, screenBounds.width)
            let naturalHeight = QuillAssistantLayout.contentHeight(answer: quillAnswer, question: quillQuestion, width: width)
            let height = QuillAssistantLayout.height(contentHeight: naturalHeight,
                maximumHeight: min(420, screenBounds.height))
            let frame = CGRect(x: geometry.expandedOriginX(width: width, in: screenBounds),
                y: max(screenBounds.minY, geometry.cutout.minY - height), width: width, height: height)
            let view = QuillAssistantView(answer: quillAnswer, question: quillQuestion,
                contentHeight: max(1, height - QuillAssistantLayout.chromeHeight), accent: Color(nsColor: accent),
                onFollowUp: { [weak self] in
                    guard let self, self.quillAnswer != nil else { return }
                    self.onQuillFollowUp?()
                },
                onDismiss: { [weak self] in self?.startNewQuillConversation() })
            if let hosting = instructionPanel?.contentView as? NSHostingView<QuillAssistantView> {
                hosting.rootView = view
            } else { instructionPanel?.contentView = NSHostingView(rootView: view) }
            instructionPanel?.setFrame(frame, display: true)
            instructionPanel?.orderFrontRegardless()
            return
        }
        if status != nil {
            let width = min(CGFloat(380), screenBounds.width)
            let frame = CGRect(x: geometry.expandedOriginX(width: width, in: screenBounds),
                y: max(screenBounds.minY, geometry.cutout.minY - 64), width: width, height: 64)
            let view = NotchStatusView(message: instruction ?? "", accent: Color(nsColor: accent))
            if let hosting = instructionPanel?.contentView as? NSHostingView<NotchStatusView> {
                hosting.rootView = view
            } else { instructionPanel?.contentView = NSHostingView(rootView: view) }
            instructionPanel?.setFrame(frame, display: true)
            instructionPanel?.orderFrontRegardless()
            return
        }
        if let question {
            let size = ComputerUseQuestionLayout.size(for: question.question, in: screenBounds)
            let frame = CGRect(x: geometry.expandedOriginX(width: size.width, in: screenBounds),
                y: max(screenBounds.minY, geometry.cutout.minY - size.height), width: size.width, height: size.height)
            let view = ComputerUseQuestionView(session: question, notch: true,
                onCollapse: { [weak self] in self?.expanded = false; self?.render() }, accent: Color(nsColor: accent))
            if let hosting = instructionPanel?.contentView as? NSHostingView<ComputerUseQuestionView> {
                hosting.rootView = view
            } else { instructionPanel?.contentView = NSHostingView(rootView: view) }
            instructionPanel?.setFrame(frame, display: true)
            instructionPanel?.orderFrontRegardless()
            return
        }
        if instructionPanel?.isKeyWindow == true { instructionPanel?.resignKey() }
        let width = geometry.instructionWidth(in: screenBounds)
        let text = instruction ?? ""
        let fittedHeight: CGFloat
        if requiresReview {
            fittedHeight = NotchInstructionLayout.reviewHeight(instruction: text, status: instructionStatus, width: width)
        } else if let outcome {
            fittedHeight = NotchInstructionLayout.outcomeHeight(
                instruction: text, status: instructionStatus.isEmpty ? outcome.title : instructionStatus, width: width)
        } else {
            fittedHeight = NotchInstructionLayout.workingHeight(instruction: text, toolResults: toolResults, width: width)
        }
        let frame = geometry.instructionFrame(in: screenBounds, requiresReview: requiresReview,
                                              resultCount: toolResults.count, fittedHeight: fittedHeight)
        // The outcome's own message is the reason the review state gives under its lead line.
        let view = NotchLiveInstructionView(instruction: instruction ?? "",
            status: instructionStatus,
            appName: appName, appIcon: appIcon, accent: Color(nsColor: accent),
            requiresReview: requiresReview, outcome: outcome, toolResults: toolResults,
            onReview: { [weak self] in self?.onReview?(); self?.hide() },
            onCollapse: { [weak self] in self?.expanded = false; self?.render() },
            onCancel: { [weak self] in self?.cancelOrDismiss() })
        if let hosting = instructionPanel?.contentView as? NSHostingView<NotchLiveInstructionView> {
            hosting.rootView = view
        } else { instructionPanel?.contentView = NSHostingView(rootView: view) }
        instructionPanel?.setFrame(frame, display: true)
        instructionPanel?.orderFrontRegardless()
    }

    private func cancelOrDismiss() {
        if quillAnswer != nil { dismissQuillAnswer() }
        else if outcome != nil || status != nil { hide() } else { onCancel?() }
    }
}

// MARK: - 10. NOTCH STATUS VIEW
/// Internal rather than private so the screenshot reference can draw the status line as it is.
struct NotchStatusView: View {
    let message: String
    var accent: Color = TranscriberTheme.accent

    var body: some View {
        Text(message)
            .font(TranscriberTheme.fixed.font(size: NotchInstructionMetrics.instructionSize, weight: .medium))
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(2)
            .help(message)
            .padding(.horizontal, NotchInstructionMetrics.horizontalPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(TranscriberTheme.hardwareBlack)
            .notchPanel(radius: NotchInstructionMetrics.panelRadius, accent: accent)
            .preferredColorScheme(.dark)
    }
}

// MARK: - 12. NOTCH INDICATOR VIEW
private struct NotchIndicatorView: View {
    let geometry: NotchIndicatorGeometry
    let active: Bool
    let activationID: Int
    let completionID: Int
    let handsFree: Bool
    let accent: NSColor
    let title: String
    let detail: String
    let recording: Bool
    let paused: Bool
    let meeting: Bool
    let meetingStatus: String?
    let icon: NSImage
    let onCancel: () -> Void
    let onToggleMeetingPause: () -> Void
    let onStopMeeting: () -> Void
    let onStopRecording: () -> Void
    let onOpenHome: () -> Void
    let hasInstruction: Bool
    let expanded: Bool
    let requiresReview: Bool
    let outcome: NotchOutcome?
    var isStatus = false
    var isQuillAnswer = false
    let onToggleInstruction: () -> Void
    let power: () -> Float
    var onHover: (Bool) -> Void = { _ in }
    var cursorInsertionStopped = false
    var recordedTime: () -> MeetingRecordedTime? = { nil }
    var panelOpen = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var edgeIntensity = 0.18

    private var silhouette: UnevenRoundedRectangle {
        let corner = panelOpen ? 0 : TranscriberTheme.fixed.cornerPanel
        return UnevenRoundedRectangle(bottomLeadingRadius: corner, bottomTrailingRadius: corner)
    }

    private var waveformWidth: CGFloat {
        let target = TranscriberTheme.fixed.compactControlHeight
        let controlWidth: CGFloat = active ? ((meeting || (recording && handsFree)) ? 2 * target : target) : 0
        let gaps: CGFloat = active ? ((meeting || (recording && handsFree)) ? 8 : 4) : 0
        return max(0, min(58, geometry.rightWingWidth - 8 - controlWidth - gaps))
    }

    var body: some View {
        if active && meeting && outcome == nil {
            RecordingIslandView(
                geometry: geometry, title: title, meetingStatus: meetingStatus, icon: icon,
                accent: accent, paused: paused, activationID: activationID, power: power,
                recordedTime: { recording ? recordedTime() : nil },
                onCancel: onCancel, onOpenHome: onOpenHome,
                onTogglePause: onToggleMeetingPause, onStop: onStopMeeting, onHover: onHover,
                panelOpen: panelOpen
            )
        } else {
            notchBody
        }
    }

    private var notchBody: some View {
        HStack(spacing: 0) {
            HStack(spacing: TranscriberTheme.fixed.spacing4) {
                if active && meeting {
                    Button(action: onCancel) {
                        TranscriberStoredIcon(symbol: MeetingDiscardCopy.symbol, size: TranscriberTheme.fixed.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .frame(width: TranscriberTheme.fixed.compactControlHeight,
                                   height: TranscriberTheme.fixed.compactControlHeight)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(MeetingDiscardCopy.accessibilityLabel)
                    .help(MeetingDiscardCopy.help)
                }
                Button(action: onOpenHome) {
                    HStack(spacing: TranscriberTheme.fixed.spacing6) {
                        Image(nsImage: icon).resizable().scaledToFit()
                            .frame(width: TranscriberTheme.fixed.glyphMedium, height: TranscriberTheme.fixed.glyphMedium)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(title).font(TranscriberTheme.fixed.font(size: RecordingIslandLayout.titleSize, weight: .semibold))
                                .foregroundStyle(cursorInsertionStopped ? TranscriberTheme.warningText : Color.primary)
                            if cursorInsertionStopped {
                                Text("Still recording").font(TranscriberTheme.fixed.font(size: RecordingIslandLayout.statusSize))
                            } else if let meetingStatus {
                                Text(meetingStatus)
                                    .font(TranscriberTheme.fixed.font(size: RecordingIslandLayout.statusSize))
                                    .foregroundStyle(TranscriberTheme.textSecondary)
                            }
                        }
                        .lineLimit(1).minimumScaleFactor(0.9)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    // A control's height, so the focus ring is not cut by the bar's edge.
                    .frame(maxWidth: .infinity, minHeight: TranscriberTheme.fixed.compactControlHeight)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("\(cursorInsertionStopped ? detail : title). \(meetingStatus.map { $0 + ". " } ?? "")Open \(AppIdentity.displayName) home")
                .help(cursorInsertionStopped ? detail : "Open \(AppIdentity.displayName) home")
                if hasInstruction {
                    Button(action: onToggleInstruction) {
                        TranscriberIcon(expanded ? .caretUp : .caretDown, size: TranscriberTheme.fixed.glyphSmall)
                            .frame(width: TranscriberTheme.fixed.compactControlHeight,
                                   height: TranscriberTheme.fixed.compactControlHeight)
                    }.accessibilityLabel(expanded ? "Collapse instruction" : "Expand instruction")
                }
            }
            .padding(.horizontal, TranscriberTheme.fixed.spacing8)
            .frame(width: geometry.wingWidth)

            // The physical camera region must stay black and noninteractive.
            TranscriberTheme.hardwareBlack.frame(width: geometry.cutout.width).allowsHitTesting(false)
                .accessibilityHidden(true)

            HStack(spacing: TranscriberTheme.fixed.spacing4) {
                Group {
                    if recording && !paused {
                        NotchWaveform(power: power, scrolling: handsFree, reduceMotion: reduceMotion, accent: accent)
                            .frame(width: waveformWidth,
                                   height: min(NotchIndicatorMetrics.waveformHeight,
                                               geometry.cutout.height - NotchIndicatorMetrics.waveformInset))
                    } else if paused {
                        TranscriberIcon(.pause, size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                    } else if let outcome {
                        TranscriberIcon(outcome == .success ? .circle : .warning, size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                    } else if isQuillAnswer {
                        TranscriberIcon(.chatCenteredText, size: TranscriberTheme.fixed.glyphSmall)
                    } else if active {
                        ProgressView().transcriberSpinner().tint(TranscriberTheme.textSecondary)
                    } else {
                        Color.clear
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
                if active && meeting {
                    Button(action: onToggleMeetingPause) {
                        TranscriberIcon((paused) ? .play : .pause, size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                            .frame(width: TranscriberTheme.fixed.compactControlHeight,
                                   height: TranscriberTheme.fixed.compactControlHeight)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(paused ? "Resume meeting" : "Pause meeting")
                    .help(paused ? "Resume meeting" : "Pause meeting")
                    Button(action: onStopMeeting) {
                        TranscriberIcon(.stop, size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                            .foregroundStyle(Color(nsColor: accent))
                            .frame(width: TranscriberTheme.fixed.compactControlHeight,
                                   height: TranscriberTheme.fixed.compactControlHeight)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Stop meeting recording")
                    .help("Stop and save meeting")
                } else if active {
                    if recording && handsFree {
                        Button(action: onStopRecording) {
                            TranscriberIcon(.stop, size: TranscriberTheme.fixed.glyphSmall, weight: .state)
                                .frame(width: TranscriberTheme.fixed.compactControlHeight,
                                   height: TranscriberTheme.fixed.compactControlHeight)
                        }.accessibilityLabel(meetingStatus == nil ? "Finish instruction recording" : "Finish dictation")
                    }
                    Button(action: onCancel) {
                        TranscriberIcon(.x, size: TranscriberTheme.fixed.glyphSmall)
                            .frame(width: TranscriberTheme.fixed.compactControlHeight,
                                   height: TranscriberTheme.fixed.compactControlHeight)
                            .background {
                                Circle().fill(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacitySubtle))
                            }
                            .overlay {
                                Circle().strokeBorder(TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacitySubtle),
                                                      lineWidth: TranscriberTheme.fixed.hairline)
                            }
                            .contentShape(Circle())
                    }
                    .accessibilityLabel((outcome != nil || isStatus) ? "Dismiss result" : (meeting ? MeetingDiscardCopy.accessibilityLabel : (meetingStatus == nil ? "Cancel activity" : "Cancel dictation")))
                    .help((outcome != nil || isStatus) ? "Dismiss result" : (meeting ? MeetingDiscardCopy.help : (meetingStatus == nil ? "Cancel · Esc" : "Cancel dictation")))
                }
            }
            .padding(.horizontal, TranscriberTheme.fixed.spacing4)
            .frame(width: geometry.rightWingWidth)
        }
        .onHover(perform: onHover)
        // The quiet style draws nothing at rest and adds the shared hover, press and focus feedback.
        .buttonStyle(.transcriber(.quiet, shape: .rounded(TranscriberTheme.fixed.cornerSmall)))
        .environment(\.transcriberZoomExempt, true)
        // Every outcome fill is light, so its glyph and text take the dark ink role.
        .foregroundStyle(outcome != nil ? Color(hex: TranscriberTheme.darkInkHex) : TranscriberTheme.textPrimary)
        .frame(width: geometry.frame().width, height: geometry.frame().height)
        .background(outcome.map { Color(nsColor: $0.color) } ?? TranscriberTheme.hardwareBlack)
        .overlay {
            silhouette.strokeBorder(
                LinearGradient(colors: [Color(nsColor: accent).opacity(edgeIntensity),
                                        TranscriberTheme.textPrimary.opacity(TranscriberTheme.opacityFaint),
                                        Color(nsColor: accent).opacity(edgeIntensity * 0.6)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: NotchInstructionMetrics.accentBorderWidth
            )
            // Pushed past the clip while a panel is open, which drops the bottom line.
            .padding(.bottom, panelOpen ? -TranscriberTheme.fixed.spacing2 : 0)
            .allowsHitTesting(false)
        }
        // Clip after lighting so neither the waveform glow nor the edge spills
        // below the menu bar. The AppKit panel itself has no shadow.
        .overlay {
            NotchCompletionAnimation(completionID: completionID, reduceMotion: reduceMotion, accent: accent)
                .allowsHitTesting(false)
        }
        .clipShape(silhouette)
        .task(id: activationID) {
            edgeIntensity = reduceMotion ? 0.25 : 0.7
            guard !reduceMotion else { return }
            do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
            withAnimation(.easeOut(duration: 1.2)) { edgeIntensity = 0.18 }
        }
        .preferredColorScheme(.dark)
        .ignoresSafeArea()
    }
}

// MARK: - 13. NOTCH WAVEFORM
/// Keep per-frame work out of SwiftUI layout, matching the floating pill's
/// common-mode timer + fixed CALayer bars. The representable owns its timer.
struct NotchWaveform: NSViewRepresentable {
    let power: () -> Float
    let scrolling: Bool
    let reduceMotion: Bool
    let accent: NSColor
    var style: NotchWaveformView.Style = .notch
    /// Fixed bar levels for a render, which cannot wait for live audio. Nil reads the level live.
    var frozenLevels: [CGFloat]? = nil

    func makeNSView(context: Context) -> NotchWaveformView { NotchWaveformView() }
    func updateNSView(_ view: NotchWaveformView, context: Context) {
        view.style = style
        view.frozenLevels = frozenLevels
        view.configure(power: power, scrolling: scrolling, reduceMotion: reduceMotion, accent: accent)
    }
    static func dismantleNSView(_ view: NotchWaveformView, coordinator: ()) { view.stop() }
}

extension PerformanceCounters.Name {
    /// The bars of the notch waveform were drawn.
    static let notchBarDrawings = PerformanceCounters.Name(rawValue: "notchBarDrawings")
}

// MARK: - 14. NOTCH WAVEFORM VIEW
@MainActor
final class NotchWaveformView: NSView {
    /// The notch keeps its thin scrolling trace. The recording island draws solid bars that
    /// ripple out from the centre and never fall below a visible minimum, so a quiet room still
    /// reads as live rather than as a dotted line.
    enum Style: Equatable {
        case notch
        case island
    }

    var style: Style = .notch
    var frozenLevels: [CGFloat]? {
        didSet { if frozenLevels != oldValue { needsLayout = true } }
    }
    private var bars: [CALayer] = []
    /// What the bars were last drawn with. A tick that would draw the same bars again writes
    /// nothing to the layers and makes no shadow path, so a settled wave costs no drawing.
    private var drawnBars: [IndicatorWaveformDynamics.DrawnBar]?
    /// Keeps a test that counts these bars apart from one counting another waveform beside it.
    let counterScope = "notch-bars-\(UUID().uuidString)"
    private var timer: Timer?
    private var power: () -> Float = { -160 }
    private var scrolling = false
    private var reduceMotion = false
    private var smoothed: CGFloat = 0
    private var samples = Array(repeating: CGFloat(0), count: 15)
    private var nextSample = 0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        // Keep both bars and their glow inside the space reserved beside controls.
        layer?.masksToBounds = true
        for _ in 0..<15 {
            let bar = CALayer()
            bar.cornerRadius = 1
            bar.shadowRadius = 3
            bar.shadowOffset = .zero
            layer?.addSublayer(bar)
            bars.append(bar)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(power: @escaping () -> Float, scrolling: Bool, reduceMotion: Bool, accent: NSColor) {
        self.power = power
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for bar in bars {
            bar.backgroundColor = accent.cgColor
            bar.shadowColor = accent.cgColor
        }
        CATransaction.commit()
        let changed = self.scrolling != scrolling
        self.scrolling = scrolling
        if changed {
            samples = Array(repeating: smoothed, count: 15)
            nextSample = 0
        }
        if self.reduceMotion != reduceMotion { stop() }
        self.reduceMotion = reduceMotion
        startIfNeeded()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { stop() } else { startIfNeeded() }
    }

    override func layout() {
        super.layout()
        drawBars()
    }

    private func startIfNeeded() {
        guard window != nil, timer == nil, frozenLevels == nil else { return }
        tick()
        let timer = Timer(timeInterval: reduceMotion ? 0.1 : 1.0 / 30.0,
                          target: self, selector: #selector(timerFired(_:)),
                          userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    @objc private func timerFired(_ timer: Timer) { tick() }

    func tick() {
        let decibels = power()
        let level = style == .island
            ? IndicatorWaveformDynamics.amplitude(decibels: decibels)
            : NotchWaveformLevel.amplitude(decibels: decibels)
        smoothed = IndicatorWaveformDynamics.smooth(level, previous: smoothed)
        if level == 0 {
            for index in samples.indices { samples[index] *= 0.55 }
            // The samples decay toward silence without reaching it. Once what is left of them
            // would move every bar by less than can be seen, they have arrived at silence.
            if samples.allSatisfy({ abs($0) * IndicatorWaveformDynamics.tallestBarTravel
                <= IndicatorWaveformDynamics.unseenBarMovement }) {
                samples = Array(repeating: 0, count: samples.count)
            }
        }
        samples[nextSample] = smoothed
        nextSample = (nextSample + 1) % samples.count
        drawBars()
    }

    private func drawBars() {
        if style == .island {
            drawIslandBars()
            return
        }
        let isStanding = !scrolling || reduceMotion
        let count = isStanding ? 7 : bars.count
        var candidates: [IndicatorWaveformDynamics.DrawnBar] = []
        candidates.reserveCapacity(bars.count)
        for (index, bar) in bars.enumerated() {
            guard index < count else {
                candidates.append(IndicatorWaveformDynamics.DrawnBar(
                    frame: bar.frame, cornerRadius: bar.cornerRadius,
                    shadowOpacity: bar.shadowOpacity, opacity: bar.opacity, isHidden: true,
                    backgroundComponents: bar.backgroundColor?.components,
                    shadowComponents: bar.shadowColor?.components))
                continue
            }
            let amplitude = scrolling && !reduceMotion
                ? samples[(nextSample + index) % samples.count]
                : smoothed * IndicatorWaveformDynamics.standingWeight(index: index, count: count)
            let frame: CGRect
            if isStanding {
                frame = IndicatorWaveformDynamics.standingBarFrame(
                    index: index, count: count, amplitude: amplitude, bounds: bounds)
            } else {
                let height = 0.75 + amplitude * max(0, min(14, bounds.height) - 0.75)
                let stride = bounds.width / CGFloat(count)
                let width = min(1.25, stride * 0.5)
                frame = CGRect(x: CGFloat(index) * stride + (stride - width) / 2,
                               y: (bounds.height - height) / 2, width: width, height: height)
            }
            candidates.append(IndicatorWaveformDynamics.DrawnBar(
                frame: frame, cornerRadius: min(frame.width, frame.height) / 2,
                shadowOpacity: Float(amplitude * 0.2), opacity: bar.opacity, isHidden: false,
                backgroundComponents: bar.backgroundColor?.components,
                shadowComponents: bar.shadowColor?.components))
        }
        applyBars(candidates)
    }

    private func drawIslandBars() {
        let count = RecordingIslandLayout.barCount
        let newest = (nextSample - 1 + samples.count) % samples.count
        var candidates: [IndicatorWaveformDynamics.DrawnBar] = []
        candidates.reserveCapacity(bars.count)
        for (index, bar) in bars.enumerated() {
            guard index < count else {
                candidates.append(IndicatorWaveformDynamics.DrawnBar(
                    frame: bar.frame, cornerRadius: bar.cornerRadius,
                    shadowOpacity: bar.shadowOpacity, opacity: bar.opacity, isHidden: true,
                    backgroundComponents: bar.backgroundColor?.components,
                    shadowComponents: bar.shadowColor?.components))
                continue
            }
            let amplitude: CGFloat
            if let frozenLevels, !frozenLevels.isEmpty {
                amplitude = frozenLevels[index % frozenLevels.count]
            } else if reduceMotion {
                amplitude = smoothed * IndicatorWaveformDynamics.standingWeight(index: index, count: count)
            } else {
                let distance = RecordingIslandLayout.rippleDistance(index: index, count: count)
                let sample = samples[(newest - distance + samples.count) % samples.count]
                amplitude = sample * IndicatorWaveformDynamics.standingWeight(index: index, count: count)
            }
            let frame = RecordingIslandLayout.barFrame(index: index, amplitude: amplitude, bounds: bounds)
            candidates.append(IndicatorWaveformDynamics.DrawnBar(
                frame: frame, cornerRadius: frame.width / 2,
                shadowOpacity: Float(amplitude * 0.25), opacity: bar.opacity, isHidden: false,
                backgroundComponents: bar.backgroundColor?.components,
                shadowComponents: bar.shadowColor?.components))
        }
        applyBars(candidates)
    }

    /// Writes the bars only when something about them would change beyond what can be seen.
    /// A settled wave therefore draws nothing and makes no shadow path on any tick.
    private func applyBars(_ candidates: [IndicatorWaveformDynamics.DrawnBar]) {
        if let drawnBars, drawnBars.count == candidates.count,
           zip(drawnBars, candidates).allSatisfy({ $0.0.isUnseenChange(to: $0.1) }) { return }
        PerformanceCounters.count(.notchBarDrawings, scope: counterScope)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (bar, candidate) in zip(bars, candidates) {
            bar.isHidden = candidate.isHidden
            guard !candidate.isHidden else { continue }
            bar.frame = candidate.frame
            bar.cornerRadius = candidate.cornerRadius
            bar.shadowOpacity = candidate.shadowOpacity
            bar.shadowPath = CGPath(roundedRect: bar.bounds, cornerWidth: bar.cornerRadius,
                                    cornerHeight: bar.cornerRadius, transform: nil)
        }
        CATransaction.commit()
        drawnBars = candidates
    }
}

// MARK: - INDICATOR METRICS
private enum NotchIndicatorMetrics {
    /// The waveform's height, and the room it leaves of the bar's height where the bar is lower.
    static let waveformHeight: CGFloat = 20
    static let waveformInset: CGFloat = 8
}
