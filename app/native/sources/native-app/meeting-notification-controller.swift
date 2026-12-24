// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Notification Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `TranscriberTheme.fixed`.
import AppKit
import Foundation
import SwiftUI
import TranscriberCore
import os

@MainActor
final class MeetingNotificationController {
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MeetingNotification")

    private var panel: NSPanel?
    private var dismissTimer: Timer?
    private var dismissDeadline: Date?
    private var remainingDismissDuration: TimeInterval = 0
    private var isDismissPaused = false
    private var onStartRecording: (() -> Void)?
    private var onJoinAndRecord: (() -> Void)?
    private var onJoinOnly: (() -> Void)?
    private var onDismiss: (() -> Void)?
    private var onAutoDismiss: (() -> Void)?
    private var splitButtonAlternatives: [MeetingJoinDefaultAction] = []
    private var splitButtonActionLabels: [MeetingJoinDefaultAction: String] = [:]
    /// How the event will record, chosen from the chevron menu; nil when the prompt offers no choice.
    private(set) var captureMode: MeetingCaptureMode?
    private var onCaptureModeChange: ((MeetingCaptureMode) -> Void)?
    /// What the open meeting prompt draws beyond its words; nil for a call notice.
    private(set) var prompt: MeetingPromptContent?
    private(set) var isVisible = false
    private(set) var currentPromptID: String?
    private(set) var shownAt: Date?
    private(set) var activeDismissDuration: TimeInterval = 0
    /// The last countdown state the panel drew, so tests can read the final-second transition.
    private(set) var countdownState: MeetingCountdownNoticeState?
    private var countdownTotalSeconds: Int?
    private var progressTracksClock = false
    private var pausesDismissOnHover = true
    /// The card draws its close control while the pointer is over the panel.
    private var isPointerOver = false
    private var callNoticeHosting: NSHostingView<TranscriberCallNotice>?
    private(set) var callNoticeModel: TranscriberCallNoticeModel?
    private(set) var callNoticeKind: TranscriberCallNoticeKind?
    private var undoTicker: Timer?
    private weak var focusWindow: NSWindow?
    private var previousResponder: NSResponder?
    private var restoresFocusOnClose = false
    /// The clock every deadline reads, so a test can move time without waiting for it.
    var now: () -> Date = { Date() }

    private static let dismissDuration: TimeInterval = 15
    static let endCountdownPromptID = "meeting-call-end-countdown"
    static let postStopUndoPromptID = "meeting-call-end-undo"
    static let callEndAdvisoryPromptID = "meeting-call-end-still-recording"

    /// One entry of the chevron menu's "Record as" section.
    struct CaptureModeMenuEntry: Equatable {
        let mode: MeetingCaptureMode
        let title: String
        let isChecked: Bool
    }

    /// The card has no room for another control beside its words and split button, so the
    /// capture mode joins the chevron menu, under the join actions, with the mode in force checked.
    static func captureModeMenuEntries(current: MeetingCaptureMode?) -> [CaptureModeMenuEntry] {
        guard let current else { return [] }
        return MeetingCaptureModeControl.order.map {
            CaptureModeMenuEntry(mode: $0, title: $0.label, isChecked: $0 == current)
        }
    }

    /// The chevron's tooltip: the other join actions, then how the meeting will record.
    static func chevronToolTip(alternatives: [String], captureMode: MeetingCaptureMode?) -> String {
        var parts = alternatives
        if let captureMode { parts.append("Records as \(captureMode.label)") }
        return parts.joined(separator: " · ")
    }

    static func countdownProgressFraction(remaining: Int, total: Int) -> CGFloat {
        guard total > 0 else { return 0 }
        return CGFloat(min(max(remaining, 0), total)) / CGFloat(total)
    }

    @discardableResult
    func show(
        promptID: String? = nil,
        title: String,
        subtitle: String,
        state: TranscriberCallNoticeState? = nil,
        actionLabel: String = "Start transcribing",
        opensFromBody: Bool = false,
        meetingURL: URL? = nil,
        preferredScreen: NSScreen? = nil,
        platform explicitPlatform: MeetingPlatform? = nil,
        icon explicitIcon: NSImage? = nil,
        dismissAfter: TimeInterval? = nil,
        defaultAction: MeetingJoinDefaultAction = .fallback,
        actionLabels: [MeetingJoinDefaultAction: String] = [:],
        onStartRecording: @escaping () -> Void,
        onJoinAndRecord: (() -> Void)? = nil,
        onJoinOnly: (() -> Void)? = nil,
        onDismiss: (() -> Void)? = nil,
        onAutoDismiss: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil,
        captureMode: MeetingCaptureMode? = nil,
        onCaptureModeChange: ((MeetingCaptureMode) -> Void)? = nil,
        secondaryActionLabel: String? = nil,
        onSecondaryAction: (() -> Void)? = nil,
        progressTracksClock: Bool = false,
        showsCloseButton: Bool = true,
        noticeKind: TranscriberCallNoticeKind? = nil,
        callNoticeModel: TranscriberCallNoticeModel? = nil
    ) -> Bool {
        // A countdown or Undo notice draws from a model its dedicated presenter built; without
        // one the advisory fallback would show Stop recording on a notice of a different kind.
        if callNoticeModel == nil, noticeKind == .countdown || noticeKind == .undo {
            Self.logger.error("notification_model_missing kind=\(String(describing: noticeKind), privacy: .public)")
            return false
        }
        // Nil out onClose before close() so the old panel's teardown
        // doesn't fire its callback (e.g. resetting isShowingCalendarNotification).
        self.onClose = nil
        close()

        let duration = dismissAfter ?? Self.dismissDuration
        self.onStartRecording = onStartRecording
        self.onJoinAndRecord = onJoinAndRecord
        self.onJoinOnly = onJoinOnly
        self.onDismiss = onDismiss
        self.onAutoDismiss = onAutoDismiss
        self.onSecondaryAction = onSecondaryAction
        self.secondaryActionLabel = secondaryActionLabel
        self.captureMode = onCaptureModeChange == nil ? nil : captureMode
        self.onCaptureModeChange = onCaptureModeChange

        let hasJoinAndRecord = meetingURL != nil && onJoinAndRecord != nil
        let hasJoinOnly = meetingURL != nil && onJoinOnly != nil
        let armedAction = defaultAction.resolved(hasJoinAndRecord: hasJoinAndRecord, hasJoinOnly: hasJoinOnly)
        splitButtonAlternatives = defaultAction.availableAlternatives(
            hasJoinAndRecord: hasJoinAndRecord,
            hasJoinOnly: hasJoinOnly
        )
        splitButtonActionLabels = actionLabels
        // Nothing to drop down (a prompt with no join link, or a single stop action)
        // keeps the plain single-action button.
        let hasJoinButton = !splitButtonAlternatives.isEmpty
        let platform = explicitPlatform ?? meetingURL.flatMap { MeetingPlatform.detect(from: $0) }
        let platformIcon = explicitIcon ?? platform?.loadIcon()

        let hostedNoticeKind = callNoticeModel?.kind ?? noticeKind
        let resolvedNotice: TranscriberCallNoticeModel?
        if let hostedNoticeKind {
            // The guard above rules out a countdown or Undo kind without its model, so only the
            // advisory notice builds its model from the caller's title and message here.
            resolvedNotice = callNoticeModel ?? TranscriberCallNoticeLogic.advisoryModel(
                title: title,
                message: subtitle,
                state: state ?? TranscriberCallNoticeLogic.recordingState,
                secondaryActionLabel: secondaryActionLabel,
                showsClose: showsCloseButton
            )
        } else {
            resolvedNotice = nil
        }
        self.callNoticeKind = hostedNoticeKind
        self.callNoticeModel = resolvedNotice
        let model: TranscriberCallNoticeModel
        if let resolvedNotice {
            model = resolvedNotice
        } else {
            model = TranscriberCallNoticeLogic.promptModel(
                title: title,
                message: subtitle,
                state: state,
                primaryActionLabel: hasJoinButton
                    ? actionLabels[armedAction] ?? TranscriberCallNoticeLogic.joinLabel(armed: armedAction, platform: platform)
                    : actionLabel,
                secondaryActionLabel: hasJoinButton ? nil : secondaryActionLabel,
                showsClose: showsCloseButton
            )
            prompt = MeetingPromptContent(
                model: model,
                icon: platformIcon,
                tintsIcon: explicitIcon != nil,
                armedAction: hasJoinButton ? armedAction : nil,
                opensFromBody: opensFromBody
            )
        }
        let built = buildCallNotice(model: model)
        let margin: CGFloat = 16
        guard let frame = verifiedNotificationFrame(
            preferredScreen: preferredScreen,
            width: built.size.width,
            height: built.size.height,
            margin: margin
        ) else {
            Self.logger.error("notification_frame_unavailable")
            return false
        }
        self.onClose = onClose
        self.progressTracksClock = progressTracksClock
        self.pausesDismissOnHover = !progressTracksClock
        self.activeDismissDuration = duration

        let panel = NSPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = false
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.becomesKeyOnlyIfNeeded = true

        let contentView = built.contentView
        contentView.onMouseEntered = { [weak self] in
            self?.pauseDismissCountdown()
            self?.setPointerOver(true)
        }
        contentView.onMouseExited = { [weak self] in
            self?.resumeDismissCountdown()
            self?.setPointerOver(false)
        }

        panel.contentView = contentView
        panel.alphaValue = 1
        panel.orderFrontRegardless()

        self.panel = panel
        self.callNoticeHosting = built.hosting
        isVisible = true
        currentPromptID = promptID
        shownAt = Date()
        let shownLine = Self.panelShownLogLine(
            promptID: promptID, kind: hostedNoticeKind, level: panel.level.rawValue, frame: frame)
        Self.logger.notice("\(shownLine, privacy: .public)")

        startDismissCountdown(duration: duration)
        return true
    }

    /// The prompt id can hold a call address or a calendar event id, so only its tag is logged.
    static func panelShownLogLine(
        promptID: String?, kind: TranscriberCallNoticeKind?, level: Int, frame: NSRect
    ) -> String {
        let prompt = promptID.map(LogTag.tag(for:)) ?? "none"
        let kindName = kind.map { String(describing: $0) } ?? "prompt"
        return "notification_panel_shown prompt=\(prompt) kind=\(kindName) level=\(level) frame=\(NSStringFromRect(frame))"
    }

    var onClose: (() -> Void)?
    private var onSecondaryAction: (() -> Void)?
    private var secondaryActionLabel: String?

    @discardableResult
    func showEndCountdown(
        promptID: String = "meeting-call-end-countdown",
        totalSeconds: Int,
        platform: MeetingPlatform? = nil,
        onKeepRecording: @escaping () -> Void,
        onStopNow: @escaping () -> Void
    ) -> Bool {
        let state = MeetingCountdownNoticeState(totalSeconds: totalSeconds)
        let model = TranscriberCallNoticeLogic.countdownModel(
            remainingSeconds: state.remainingSeconds,
            totalSeconds: state.totalSeconds,
            showsClose: false
        )
        let shown = show(
            promptID: promptID,
            title: state.title,
            subtitle: state.subtitle,
            actionLabel: state.primaryActionLabel,
            platform: platform,
            dismissAfter: TimeInterval(state.totalSeconds),
            onStartRecording: onKeepRecording,
            secondaryActionLabel: state.secondaryActionLabel,
            onSecondaryAction: onStopNow,
            progressTracksClock: true,
            showsCloseButton: false,
            noticeKind: .countdown,
            callNoticeModel: model
        )
        if shown {
            countdownTotalSeconds = state.totalSeconds
            countdownState = state
        }
        return shown
    }

    func updateEndCountdown(remainingSeconds: Int) {
        guard let total = countdownTotalSeconds else { return }
        let state = MeetingCountdownNoticeState(totalSeconds: total, remainingSeconds: remainingSeconds)
        countdownState = state
        let model = TranscriberCallNoticeLogic.countdownModel(
            remainingSeconds: state.remainingSeconds,
            totalSeconds: total,
            showsClose: false
        )
        callNoticeModel = model
        callNoticeHosting?.rootView = makeCallNoticeView(model: model)
        AccessibilityNotification.Announcement(state.announcement).post()
    }

    @discardableResult
    func showPostStopUndo(
        promptID: String = "meeting-call-end-undo",
        platform: MeetingPlatform? = nil,
        dismissAfter: TimeInterval = 15,
        onUndo: @escaping () -> Void
    ) -> Bool {
        let notice = MeetingPostStopUndoNotice(stopAt: Date(), shownAt: Date(), undoWindow: dismissAfter)
        let keyWindow = NSApp?.keyWindow
        let responder = keyWindow?.firstResponder
        let model = TranscriberCallNoticeLogic.undoModel(remainingSeconds: Int(ceil(dismissAfter)))
        let shown = show(
            promptID: promptID,
            title: notice.title,
            subtitle: notice.subtitle,
            actionLabel: notice.actionLabel,
            platform: platform,
            dismissAfter: dismissAfter,
            onStartRecording: onUndo,
            noticeKind: .undo,
            callNoticeModel: model
        )
        if shown {
            restoresFocusOnClose = true
            focusWindow = keyWindow
            previousResponder = responder
            startUndoTicker()
        }
        return shown
    }

    /// The Undo notice shows the actual time left near Undo, ticking once per second.
    private func startUndoTicker() {
        undoTicker?.invalidate()
        undoTicker = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            DispatchQueue.main.async { self?.refreshUndoRemaining() }
        }
    }

    /// The time left is the time until the card goes. Holding the card open holds the label too,
    /// so it never counts down while Undo keeps working.
    func refreshUndoRemaining() {
        guard callNoticeKind == .undo, let hosting = callNoticeHosting,
              let left = isDismissPaused ? remainingDismissDuration : dismissDeadline?.timeIntervalSince(now())
        else { return }
        let model = TranscriberCallNoticeLogic.undoModel(remainingSeconds: max(0, Int(ceil(left))))
        callNoticeModel = model
        hosting.rootView = makeCallNoticeView(model: model)
    }

    private func setPointerOver(_ isOver: Bool) {
        guard isOver != isPointerOver else { return }
        isPointerOver = isOver
        guard let model = callNoticeModel ?? prompt?.model else { return }
        callNoticeHosting?.rootView = makeCallNoticeView(model: model)
    }

    /// The hosted notice view wires its buttons back to the controller's handlers.
    private func makeCallNoticeView(model: TranscriberCallNoticeModel) -> TranscriberCallNotice {
        var view = TranscriberCallNotice(
            model: model,
            onPrimary: { [weak self] in self?.handlePrimary() },
            onSecondary: { [weak self] in self?.handleSecondaryAction() },
            onDismiss: { [weak self] in self?.handleDismiss() }
        )
        view.pointerIsOver = isPointerOver
        guard model.kind == .prompt, let prompt else { return view }
        view.image = prompt.icon
        view.tintsImage = prompt.tintsIcon
        if prompt.opensFromBody {
            view.onBody = { [weak self] in self?.handlePrimary() }
        }
        guard let armed = prompt.armedAction else { return view }
        view.splitSections = Self.chevronMenuSections(
            alternatives: splitButtonAlternatives, labels: splitButtonActionLabels, current: captureMode,
            onAction: { [weak self] action in self?.performJoinAction(action) },
            onMode: { [weak self] mode in self?.applyCaptureMode(mode) }
        )
        view.splitSymbol = armed.symbolName
        view.splitMenuTitle = captureMode == nil ? "More join options" : "More join options and capture mode"
        view.splitHelp = Self.chevronToolTip(
            alternatives: splitButtonAlternatives.map { splitButtonActionLabels[$0] ?? $0.buttonLabel },
            captureMode: captureMode
        )
        return view
    }

    /// Hosts the shared SwiftUI card in AppKit. The canvas is the card's fitting size.
    private func buildCallNotice(model: TranscriberCallNoticeModel) -> MeetingNotificationCardBuild {
        Self.hosted(makeCallNoticeView(model: model))
    }

    private static func hosted(_ view: TranscriberCallNotice) -> MeetingNotificationCardBuild {
        let hosting = NSHostingView(rootView: view)
        let fitted = hosting.fittingSize
        let size = NSSize(width: ceil(fitted.width), height: ceil(fitted.height))
        let canvas = HoverAwareView(frame: NSRect(origin: .zero, size: size))
        canvas.wantsLayer = true
        hosting.frame = NSRect(origin: .zero, size: size)
        canvas.addSubview(hosting)
        canvas.hoverFrames = [NSRect(origin: .zero, size: size)]
        return MeetingNotificationCardBuild(contentView: canvas, size: size, hosting: hosting)
    }

    static func previewCard(_ preview: MeetingNotificationCardPreview) -> NSView {
        let model = preview.notice ?? TranscriberCallNoticeLogic.promptModel(
            title: preview.title,
            message: preview.subtitle,
            primaryActionLabel: preview.primaryActionLabel,
            secondaryActionLabel: preview.secondaryActionLabel,
            showsClose: preview.showsCloseButton
        )
        var view = TranscriberCallNotice(model: model)
        if preview.notice == nil { view.image = preview.platform?.loadIcon() }
        let hosting = NSHostingView(rootView: view)
        let size = hosting.fittingSize
        hosting.frame = NSRect(origin: .zero, size: NSSize(width: ceil(size.width), height: ceil(size.height)))
        return hosting
    }

    static func suppressesCloseCallbackDuringAutoDismiss(hasAutoDismissHandler: Bool) -> Bool {
        hasAutoDismissHandler
    }

    static func firesAutoDismissCallbackAfterFade(wasDismissPaused: Bool) -> Bool {
        !wasDismissPaused
    }

    /// Drops the countdown notice when the call is seen alive again and the
    /// countdown cancels itself. Other notices stay untouched.
    func closeEndCountdown() {
        guard currentPromptID == Self.endCountdownPromptID else { return }
        close()
    }

    /// Drops the unconfirmed call-end advisory when the call is seen alive.
    func closeCallEndAdvisory() {
        guard currentPromptID == Self.callEndAdvisoryPromptID else { return }
        close()
    }

    func close() {
        dismissTimer?.invalidate()
        dismissTimer = nil
        undoTicker?.invalidate()
        undoTicker = nil
        dismissDeadline = nil
        remainingDismissDuration = 0
        isDismissPaused = false
        panel?.close()
        panel = nil
        onStartRecording = nil
        onJoinAndRecord = nil
        onJoinOnly = nil
        onDismiss = nil
        onAutoDismiss = nil
        onSecondaryAction = nil
        secondaryActionLabel = nil
        prompt = nil
        activeDismissDuration = 0
        countdownState = nil
        countdownTotalSeconds = nil
        progressTracksClock = false
        pausesDismissOnHover = true
        isPointerOver = false
        splitButtonAlternatives = []
        splitButtonActionLabels = [:]
        captureMode = nil
        onCaptureModeChange = nil
        callNoticeHosting = nil
        callNoticeModel = nil
        callNoticeKind = nil
        if restoresFocusOnClose {
            restoresFocusOnClose = false
            switch TranscriberCallNoticeLogic.focusReturnTarget(hasWindow: focusWindow != nil, hasResponder: previousResponder != nil) {
            case .previousControl:
                if let focusWindow, let previousResponder { focusWindow.makeFirstResponder(previousResponder) }
            case .mainWindow:
                focusWindow?.makeFirstResponder(nil)
            case .none:
                break
            }
            focusWindow = nil
            previousResponder = nil
        }
        isVisible = false
        currentPromptID = nil
        shownAt = nil
        let closed = onClose
        onClose = nil
        closed?()
    }

    private func startDismissCountdown(duration: TimeInterval) {
        remainingDismissDuration = duration
        isDismissPaused = false
        scheduleDismissTimer(after: duration)
    }

    private func scheduleDismissTimer(after duration: TimeInterval) {
        dismissTimer?.invalidate()
        dismissDeadline = now().addingTimeInterval(duration)
        dismissTimer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { [weak self] _ in
            DispatchQueue.main.async {
                self?.autoDismissNow()
            }
        }
    }

    private func autoDismissNow() {
        guard !isDismissPaused else { return }
        animateOut { [weak self] in
            guard let self else { return }
            let wasPaused = self.isDismissPaused
            let autoDismiss = self.onAutoDismiss
            let shouldFireAutoDismiss = Self.firesAutoDismissCallbackAfterFade(wasDismissPaused: wasPaused)
            if shouldFireAutoDismiss,
               Self.suppressesCloseCallbackDuringAutoDismiss(hasAutoDismissHandler: autoDismiss != nil) {
                self.onClose = nil
            }
            self.close()
            if shouldFireAutoDismiss {
                autoDismiss?()
            }
        }
    }

    func pauseDismissCountdown() {
        guard pausesDismissOnHover, isVisible, !isDismissPaused else { return }
        isDismissPaused = true
        if let dismissDeadline {
            remainingDismissDuration = max(0.1, dismissDeadline.timeIntervalSince(now()))
        }
        dismissTimer?.invalidate()
        dismissTimer = nil
        dismissDeadline = nil
    }

    func resumeDismissCountdown() {
        guard pausesDismissOnHover, isVisible, isDismissPaused else { return }
        isDismissPaused = false
        scheduleDismissTimer(after: remainingDismissDuration)
    }

    private func animateOut(completion: @escaping () -> Void) {
        guard let panel else { completion(); return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.2
            panel.animator().alphaValue = 0
        }, completionHandler: completion)
    }

    /// The filled answer: the armed join action of a prompt, else the one primary action.
    private func handlePrimary() {
        if let armed = prompt?.armedAction {
            performJoinAction(armed)
        } else {
            handleStartRecording()
        }
    }

    private func handleStartRecording() {
        let action = onStartRecording
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    private func handleSecondaryAction() {
        let action = onSecondaryAction
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    private func handleJoinAndRecord() {
        let action = onJoinAndRecord
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    private func handleJoinOnly() {
        let action = onJoinOnly
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    /// The chevron's pull-down sections: the other join actions, then a Record as header with the
    /// capture modes as a radio group. The prompt stays open when only the capture mode changes.
    static func chevronMenuSections(alternatives: [MeetingJoinDefaultAction],
                                    labels: [MeetingJoinDefaultAction: String],
                                    current: MeetingCaptureMode?,
                                    onAction: @escaping (MeetingJoinDefaultAction) -> Void,
                                    onMode: @escaping (MeetingCaptureMode) -> Void) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        let joinRows = alternatives.enumerated().map { index, action in
            TranscriberAction(id: "join-\(index)", title: labels[action] ?? action.buttonLabel,
                             // Transcribing alone joins no call, so it wears the waveform of a meeting.
                             symbol: action == .recordOnly ? action.symbolName : "video") {
                onAction(action)
            }
        }
        sections.append(TranscriberActionSection(id: "join-actions", actions: joinRows))
        let modes = captureModeMenuEntries(current: current)
        if !modes.isEmpty {
            sections.append(TranscriberActionSection(id: "record-as", title: "Record as", actions: modes.map { entry in
                TranscriberAction(id: "mode-\(entry.mode.rawValue)", title: entry.title,
                             symbol: MeetingCaptureModeControl.symbol(for: entry.mode),
                             subtitle: entry.mode.detail,
                             mark: entry.isChecked ? .on : .off) {
                    onMode(entry.mode)
                }
            }, kind: .radio))
        }
        return sections
    }

    private func performJoinAction(_ action: MeetingJoinDefaultAction) {
        switch action {
        case .joinAndRecord: handleJoinAndRecord()
        case .joinOnly: handleJoinOnly()
        case .recordOnly: handleStartRecording()
        }
    }

    /// Keeps the prompt open: the choice only changes how its join action records.
    private func applyCaptureMode(_ mode: MeetingCaptureMode) {
        guard mode != captureMode else { return }
        captureMode = mode
        onCaptureModeChange?(mode)
        // The card draws again, so the menu's mark and the caret's tooltip follow the choice.
        if let prompt { callNoticeHosting?.rootView = makeCallNoticeView(model: prompt.model) }
    }

    private func handleDismiss() {
        let action = onDismiss
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    private func verifiedNotificationFrame(
        preferredScreen: NSScreen?,
        width: CGFloat,
        height: CGFloat,
        margin: CGFloat
    ) -> NSRect? {
        let orderedScreens = uniqueScreens(
            [preferredScreen, NSScreen.main, screenForMouse()].compactMap { $0 } + NSScreen.screens
        )

        for screen in orderedScreens {
            let frame = notificationFrame(on: screen, width: width, height: height, margin: margin)
            if NSScreen.screens.contains(where: { $0.visibleFrame.contains(frame) }) {
                return frame
            }
        }
        guard let fallbackScreen = NSScreen.main ?? NSScreen.screens.first else { return nil }
        return notificationFrame(on: fallbackScreen, width: width, height: height, margin: margin)
    }

    private func screenForMouse() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        return NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
    }

    private func notificationFrame(
        on screen: NSScreen,
        width: CGFloat,
        height: CGFloat,
        margin: CGFloat
    ) -> NSRect {
        let visible = screen.visibleFrame
        let x = min(
            max(visible.maxX - width - margin, visible.minX + margin),
            visible.maxX - width
        )
        let y = min(
            max(visible.maxY - height - margin, visible.minY + margin),
            visible.maxY - height
        )
        return NSRect(x: x, y: y, width: width, height: height)
    }

    private func uniqueScreens(_ screens: [NSScreen]) -> [NSScreen] {
        var seen = Set<ObjectIdentifier>()
        return screens.filter { screen in
            seen.insert(ObjectIdentifier(screen)).inserted
        }
    }
}

// MARK: - NOTICE STATE
/// The counting notice for an unreliable or corroborated source. Keep
/// recording cancels the pending stop; Stop now stops at once.
struct MeetingCountdownNoticeState: Equatable {
    static var finalWarningSeconds: Int { TranscriberCallNoticeLogic.finalWarningSeconds }

    let totalSeconds: Int
    private(set) var remainingSeconds: Int
    private(set) var isCancelled = false

    init(totalSeconds: Int = 10, remainingSeconds: Int? = nil) {
        let total = max(1, totalSeconds)
        self.totalSeconds = total
        self.remainingSeconds = min(max(0, remainingSeconds ?? total), total)
    }

    var title: String { TranscriberCallNoticeLogic.countdownTitle(remainingSeconds: remainingSeconds) }
    var subtitle: String { TranscriberCallNoticeLogic.countdownMessage }
    var primaryActionLabel: String { "Keep recording" }
    var secondaryActionLabel: String { "Stop now" }
    var isFinal: Bool { remainingSeconds > 0 && remainingSeconds <= Self.finalWarningSeconds }
    var finished: Bool { remainingSeconds == 0 }
    var isCounting: Bool { !isCancelled && remainingSeconds > 0 }
    var announcement: String {
        TranscriberCallNoticeLogic.countdownAnnouncement(remainingSeconds: remainingSeconds)
    }

    mutating func tick() {
        guard !isCancelled else { return }
        remainingSeconds = max(0, remainingSeconds - 1)
    }

    mutating func keepRecording() {
        isCancelled = true
        remainingSeconds = 0
    }

    mutating func extend(by seconds: Int) {
        isCancelled = false
        remainingSeconds = max(0, remainingSeconds) + max(0, seconds)
    }
}

/// The post-stop notice for a reliable end. It is created after the stop
/// timestamp and never before it, so it can never delay the stop.
struct MeetingPostStopUndoNotice: Equatable {
    let stopAt: Date
    let shownAt: Date
    let undoWindow: TimeInterval

    init(stopAt: Date, shownAt: Date, undoWindow: TimeInterval = 15) {
        self.stopAt = stopAt
        self.shownAt = shownAt
        self.undoWindow = undoWindow
    }

    var title: String { "Meeting stopped" }
    var subtitle: String { "Undo resumes this meeting." }
    var actionLabel: String { "Undo" }
    var wasShownAfterStop: Bool { shownAt >= stopAt }
    var wasShownBeforeStop: Bool { shownAt < stopAt }
    var timestampOrderIsStopFirst: Bool { stopAt <= shownAt }
    var delayAfterStop: TimeInterval { max(0, shownAt.timeIntervalSince(stopAt)) }

    func isAvailable(at now: Date) -> Bool {
        now.timeIntervalSince(shownAt) <= undoWindow
    }

    /// Whole seconds still left in the Undo window, rounded up so the label never hits zero
    /// while Undo still works.
    func remainingSeconds(at now: Date) -> Int {
        let elapsed = max(0, now.timeIntervalSince(shownAt))
        return max(0, Int(ceil(undoWindow - elapsed)))
    }

    func remainingLabel(at now: Date) -> String {
        TranscriberCallNoticeLogic.undoRemainingLabel(seconds: remainingSeconds(at: now))
    }
}

// MARK: - NOTICE CARD
/// What the meeting prompt draws beyond the words of its model.
struct MeetingPromptContent {
    let model: TranscriberCallNoticeModel
    let icon: NSImage?
    let tintsIcon: Bool
    /// The join action of the filled half; nil for a prompt without a caret.
    let armedAction: MeetingJoinDefaultAction?
    let opensFromBody: Bool
}

/// A preview of a notice card for reference renders, drawn by the same card as the live panel.
struct MeetingNotificationCardPreview {
    var title: String
    var subtitle: String
    var primaryActionLabel: String
    var secondaryActionLabel: String?
    var platform: MeetingPlatform?
    var titleColorHex: Int = TranscriberTheme.textPrimaryHex
    var progressColorHex: Int = TranscriberTheme.infoHex
    var progressFraction: CGFloat = 1
    var showsCloseButton: Bool = true
    var notice: TranscriberCallNoticeModel? = nil
}

struct MeetingNotificationCardBuild {
    let contentView: HoverAwareView
    let size: NSSize
    let hosting: NSHostingView<TranscriberCallNotice>
}

final class HoverAwareView: NSView {
    var onMouseEntered: (() -> Void)?
    var onMouseExited: (() -> Void)?
    var hoverFrames: [NSRect] = []
    private var isHoveringActiveFrame = false

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for trackingArea in trackingAreas {
            removeTrackingArea(trackingArea)
        }
        addTrackingArea(
            NSTrackingArea(
                rect: bounds,
                options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
                owner: self,
                userInfo: nil
            )
        )
    }

    override func mouseEntered(with event: NSEvent) {
        updateHoverState(with: event)
    }

    override func mouseMoved(with event: NSEvent) {
        updateHoverState(with: event)
    }

    override func mouseExited(with event: NSEvent) {
        setHoveringActiveFrame(false)
    }

    private func updateHoverState(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        setHoveringActiveFrame(hoverFrames.contains { $0.contains(point) })
    }

    private func setHoveringActiveFrame(_ isHovering: Bool) {
        guard isHovering != isHoveringActiveFrame else { return }
        isHoveringActiveFrame = isHovering
        if isHovering {
            onMouseEntered?()
        } else {
            onMouseExited?()
        }
    }
}

// MARK: - 1. MEETING PLATFORM DETECTION

enum MeetingPlatform: Equatable {
    case zoom
    case googleMeet
    case teams
    case slack
    case webex
    case facetime

    static func detect(from url: URL) -> MeetingPlatform? {
        guard let host = url.host?.lowercased() else { return nil }
        if host.hasSuffix("zoom.us") { return .zoom }
        if host == "meet.google.com" { return .googleMeet }
        if host.hasSuffix("teams.microsoft.com") || host == "teams.live.com" { return .teams }
        if host.hasSuffix("webex.com") { return .webex }
        if host == "facetime.apple.com" { return .facetime }
        if host == "app.slack.com" && url.path.hasPrefix("/huddle/") { return .slack }
        return nil
    }

    init?(_ platform: MeetingCandidate.Platform) {
        switch platform {
        case .zoom:
            self = .zoom
        case .googleMeet:
            self = .googleMeet
        case .teams:
            self = .teams
        case .slack:
            self = .slack
        case .webex:
            self = .webex
        case .facetime:
            self = .facetime
        case .whatsApp, .unknown:
            return nil
        }
    }

    /// The notice icon for a tracked call source, or nil when the source names no platform.
    static func callEndSource(_ source: MeetingAutoStopSource?) -> MeetingPlatform? {
        guard let source else { return nil }
        switch MeetingCallEndPolicy.source(for: source) {
        case .slackDesktop, .slackBrowser: return .slack
        case .meetBrowser: return .googleMeet
        case .zoomApp, .zoomWeb: return .zoom
        case .teamsApp, .teamsWeb: return .teams
        case .webexApp, .webexWeb: return .webex
        case .faceTime: return .facetime
        case .otherDevice: return nil
        }
    }

    func loadIcon() -> NSImage? {
        switch self {
        case .zoom:
            if let url = Bundle.main.url(forResource: "zoom-app", withExtension: "png"),
               let image = NSImage(contentsOf: url) {
                return image
            }
            return TranscriberGlyphImage.image(.videoCamera, weight: .state, size: 16,
                                          accessibilityDescription: "Zoom")
        case .googleMeet:
            if let url = Bundle.main.url(forResource: "google-meet", withExtension: "png"),
               let image = NSImage(contentsOf: url) {
                return image
            }
            return TranscriberGlyphImage.image(.videoCamera, weight: .state, size: 16,
                                          accessibilityDescription: "Google Meet")
        case .teams:
            if let url = Bundle.main.url(forResource: "teams", withExtension: "png"),
               let image = NSImage(contentsOf: url) {
                return image
            }
            return TranscriberGlyphImage.image(.usersThree, weight: .state, size: 16,
                                          accessibilityDescription: "Teams")
        case .slack:
            if let url = Bundle.main.url(forResource: "slack", withExtension: "png"),
               let image = NSImage(contentsOf: url) {
                return image
            }
            return TranscriberGlyphImage.image(.chatCircle, weight: .state, size: 16,
                                          accessibilityDescription: "Slack")
        case .webex:
            return TranscriberGlyphImage.image(.videoCamera, weight: .state, size: 16,
                                          accessibilityDescription: "Webex")
        case .facetime:
            return TranscriberGlyphImage.image(.videoCamera, weight: .state, size: 16,
                                          accessibilityDescription: "FaceTime")
        }
    }
}
