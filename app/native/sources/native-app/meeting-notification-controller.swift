// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Notification Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import QuartzCore
import Foundation
import SwiftUI
import TranscriberCore
import os

@MainActor
final class MeetingNotificationController {
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MeetingNotification")

    private var panel: NSPanel?
    private var dismissTimer: Timer?
    private var progressLayer: CALayer?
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
    private weak var chevronButton: NSButton?
    private(set) var isVisible = false
    private(set) var currentPromptID: String?
    private(set) var shownAt: Date?
    private(set) var activeDismissDuration: TimeInterval = 0
    /// The last countdown state the panel drew, so tests can read the final-second transition.
    private(set) var countdownState: MeetingCountdownNoticeState?
    private var countdownTotalSeconds: Int?
    private var progressTracksClock = false
    private var pausesDismissOnHover = true
    private var progressBarWidth: CGFloat = 0
    private var callNoticeHosting: NSHostingView<TranscriberCallNotice>?
    private(set) var callNoticeModel: TranscriberCallNoticeModel?
    private(set) var callNoticeKind: TranscriberCallNoticeKind?
    private var undoTicker: Timer?
    private var undoDeadline: Date?
    private weak var focusWindow: NSWindow?
    private var previousResponder: NSResponder?
    private var restoresFocusOnClose = false

    private static let dismissDuration: TimeInterval = 15
    static let endCountdownPromptID = "meeting-call-end-countdown"
    static let postStopUndoPromptID = "meeting-call-end-undo"

    /// Fixed geometry for the split button, so swapping which action is armed never
    /// reflows the card. `splitButtonLabelFits` guards the assumption in tests.
    static let splitButtonWidth: CGFloat = 126
    static let splitButtonFont = AppFonts.font(size: 11, weight: .medium)

    static func splitButtonLabelFits(_ label: String, horizontalPadding: CGFloat = 12) -> Bool {
        let labelWidth = (label as NSString).size(withAttributes: [.font: splitButtonFont]).width
        return labelWidth + horizontalPadding <= splitButtonWidth
    }

    /// One entry of the chevron menu's "Record as" section.
    struct CaptureModeMenuEntry: Equatable {
        let mode: MeetingCaptureMode
        let title: String
        let isChecked: Bool
    }

    /// The card has no room for another control beside its title and split button, so the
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

    static func singleActionTextWidth(
        cardWidth: CGFloat,
        textX: CGFloat,
        buttonWidth: CGFloat = 126,
        trailingInset: CGFloat = 12,
        spacing: CGFloat = 8
    ) -> CGFloat {
        max(0, cardWidth - trailingInset - buttonWidth - spacing - textX)
    }

    static func singleActionCardWidth(
        requiredTextWidth: CGFloat,
        textX: CGFloat,
        buttonWidth: CGFloat = 126,
        trailingInset: CGFloat = 12,
        spacing: CGFloat = 8,
        minimumWidth: CGFloat = 344,
        maximumWidth: CGFloat = 420
    ) -> CGFloat {
        let requiredWidth = ceil(textX + requiredTextWidth + spacing + buttonWidth + trailingInset)
        return min(maximumWidth, max(minimumWidth, requiredWidth))
    }

    /// Two actions stack under the text instead of widening the card past every other notice.
    static let minimumCardWidth: CGFloat = 344
    static let maximumCardWidth: CGFloat = 420
    static let singleActionButtonWidth: CGFloat = 126
    static let twoActionCardHeight: CGFloat = 92

    static func twoActionButtonWidth(primaryLabel: String, secondaryLabel: String) -> CGFloat {
        let font = AppFonts.font(size: 12, weight: .medium)
        let widest = max(
            (primaryLabel as NSString).size(withAttributes: [.font: font]).width,
            (secondaryLabel as NSString).size(withAttributes: [.font: font]).width
        )
        let natural = ceil(widest) + 2 * TranscriberTheme.spacing12
        let ceiling = (maximumCardWidth - 2 * TranscriberTheme.spacing12 - TranscriberTheme.spacing8) / 2
        return min(max(84, natural), ceiling)
    }

    static func twoActionCardWidth(
        requiredTextWidth: CGFloat,
        textX: CGFloat,
        primaryLabel: String,
        secondaryLabel: String
    ) -> CGFloat {
        let buttonWidth = twoActionButtonWidth(primaryLabel: primaryLabel, secondaryLabel: secondaryLabel)
        let buttonRowWidth = 2 * buttonWidth + TranscriberTheme.spacing8 + 2 * TranscriberTheme.spacing12
        let requiredWidth = max(textX + requiredTextWidth + TranscriberTheme.spacing12, buttonRowWidth)
        return min(maximumCardWidth, max(minimumCardWidth, ceil(requiredWidth)))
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
        actionLabel: String = "Start Transcribing",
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
            Self.logger.error("notification_model_missing kind=\(String(describing: noticeKind), privacy: .public) title=\(title, privacy: .public)")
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

        let mode: MeetingNotificationCardSpec.Mode
        if hasJoinButton {
            mode = .join(
                primaryLabel: actionLabels[armedAction] ?? armedAction.buttonLabel,
                chevronToolTip: Self.chevronToolTip(
                    alternatives: splitButtonAlternatives.map { actionLabels[$0] ?? $0.buttonLabel },
                    captureMode: self.captureMode
                ),
                chevronAccessibilityLabel: self.captureMode == nil ? "More join options" : "More join options and capture mode"
            )
        } else if let secondaryActionLabel {
            mode = .primaryAndSecondary(primary: actionLabel, secondary: secondaryActionLabel)
        } else {
            mode = .primary(label: actionLabel)
        }
        let spec = MeetingNotificationCardSpec(
            title: title,
            subtitle: subtitle,
            icon: platformIcon,
            tintIconWhite: explicitIcon != nil,
            mode: mode,
            opensFromBody: opensFromBody,
            showsCloseButton: showsCloseButton
        )
        let actions = MeetingNotificationCardActions(
            target: self,
            primary: #selector(handleStartRecording),
            secondary: #selector(handleSecondaryAction),
            join: hasJoinButton ? Self.selector(for: armedAction) : nil,
            joinChevron: hasJoinButton ? #selector(handleChevronClick(_:)) : nil,
            dismiss: #selector(handleDismiss)
        )
        let hostedNoticeKind = callNoticeModel?.kind ?? noticeKind
        let resolvedNotice: TranscriberCallNoticeModel?
        if let hostedNoticeKind {
            // The guard above rules out a countdown or Undo kind without its model, so only the
            // advisory notice builds its model from the caller's title and message here.
            resolvedNotice = callNoticeModel ?? TranscriberCallNoticeLogic.advisoryModel(
                title: title,
                message: subtitle,
                showsClose: showsCloseButton
            )
        } else {
            resolvedNotice = nil
        }
        self.callNoticeKind = hostedNoticeKind
        self.callNoticeModel = resolvedNotice
        let built: MeetingNotificationCardBuild
        if let resolvedNotice {
            built = buildCallNotice(model: resolvedNotice)
        } else {
            built = MeetingNotificationCardBuilder.build(spec: spec, actions: actions)
        }
        let margin: CGFloat = 16
        guard let frame = verifiedNotificationFrame(
            preferredScreen: preferredScreen,
            width: built.size.width,
            height: built.size.height,
            margin: margin
        ) else {
            Self.logger.error("notification_frame_unavailable title=\(title, privacy: .public)")
            return false
        }
        self.onClose = onClose
        self.progressTracksClock = progressTracksClock
        self.pausesDismissOnHover = !progressTracksClock
        self.progressBarWidth = built.cardWidth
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
        contentView.onMouseEntered = { [weak self] in self?.pauseDismissCountdown() }
        contentView.onMouseExited = { [weak self] in self?.resumeDismissCountdown() }

        panel.contentView = contentView
        panel.alphaValue = 1
        panel.orderFrontRegardless()

        self.panel = panel
        self.titleLabel = built.titleLabel
        self.progressLayer = built.progressLayer
        self.chevronButton = built.chevronButton
        self.callNoticeHosting = built.hosting
        isVisible = true
        currentPromptID = promptID
        shownAt = Date()
        Self.logger.notice(
            "notification_panel_shown promptID=\(promptID ?? "nil", privacy: .public) level=\(panel.level.rawValue) frame=\(NSStringFromRect(frame), privacy: .public)"
        )

        startDismissCountdown(duration: duration)
        return true
    }

    var onClose: (() -> Void)?
    private var onSecondaryAction: (() -> Void)?
    private var secondaryActionLabel: String?
    weak var titleLabel: NSTextField?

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
        titleLabel?.stringValue = state.title
        titleLabel?.textColor = TranscriberTheme.nsHex(state.isFinal ? TranscriberTheme.warningTextHex : TranscriberTheme.textPrimaryHex)
        if let progressLayer {
            let fraction = Self.countdownProgressFraction(remaining: remainingSeconds, total: total)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            var bounds = progressLayer.bounds
            bounds.size.width = progressBarWidth * fraction
            progressLayer.bounds = bounds
            progressLayer.backgroundColor = TranscriberTheme.nsHex(state.isFinal ? TranscriberTheme.warningTextHex : TranscriberTheme.infoHex).cgColor
            CATransaction.commit()
        }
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
            undoDeadline = Date().addingTimeInterval(dismissAfter)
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

    private func refreshUndoRemaining() {
        guard let deadline = undoDeadline, let hosting = callNoticeHosting else { return }
        let remaining = max(0, Int(ceil(deadline.timeIntervalSinceNow)))
        let model = TranscriberCallNoticeLogic.undoModel(remainingSeconds: remaining)
        callNoticeModel = model
        hosting.rootView = makeCallNoticeView(model: model)
    }

    /// The hosted notice view wires its buttons back to the controller's handlers.
    private func makeCallNoticeView(model: TranscriberCallNoticeModel) -> TranscriberCallNotice {
        TranscriberCallNotice(
            model: model,
            onPrimary: { [weak self] in self?.handleStartRecording() },
            onSecondary: { [weak self] in self?.handleSecondaryAction() },
            onDismiss: { [weak self] in self?.handleDismiss() }
        )
    }

    /// Hosts the shared SwiftUI call notice in AppKit. The canvas is the notice's fitting size,
    /// so a close control that straddles the card corner keeps its hit space outside the card.
    private func buildCallNotice(model: TranscriberCallNoticeModel) -> MeetingNotificationCardBuild {
        let hosting = NSHostingView(rootView: makeCallNoticeView(model: model))
        let fitted = hosting.fittingSize
        let size = NSSize(width: ceil(fitted.width), height: ceil(fitted.height))
        let canvas = HoverAwareView(frame: NSRect(origin: .zero, size: size))
        canvas.wantsLayer = true
        hosting.frame = NSRect(origin: .zero, size: size)
        canvas.addSubview(hosting)
        canvas.hoverFrames = [NSRect(origin: .zero, size: size)]
        return MeetingNotificationCardBuild(contentView: canvas, cardWidth: size.width, size: size,
                                            progressLayer: nil, titleLabel: nil, chevronButton: nil,
                                            hosting: hosting)
    }

    static func previewCard(_ preview: MeetingNotificationCardPreview) -> NSView {
        if let notice = preview.notice {
            let hosting = NSHostingView(rootView: TranscriberCallNotice(model: notice))
            let size = hosting.fittingSize
            hosting.frame = NSRect(origin: .zero, size: NSSize(width: ceil(size.width), height: ceil(size.height)))
            return hosting
        }
        let mode: MeetingNotificationCardSpec.Mode
        if let secondary = preview.secondaryActionLabel {
            mode = .primaryAndSecondary(primary: preview.primaryActionLabel, secondary: secondary)
        } else {
            mode = .primary(label: preview.primaryActionLabel)
        }
        let spec = MeetingNotificationCardSpec(
            title: preview.title,
            subtitle: preview.subtitle,
            icon: preview.platform?.loadIcon(),
            mode: mode,
            showsCloseButton: preview.showsCloseButton,
            progressFraction: preview.progressFraction,
            progressColorHex: preview.progressColorHex,
            titleColorHex: preview.titleColorHex
        )
        let actions = MeetingNotificationCardActions(
            target: nil, primary: nil, secondary: nil, join: nil, joinChevron: nil, dismiss: nil
        )
        return MeetingNotificationCardBuilder.build(spec: spec, actions: actions).contentView
    }

    static func suppressesCloseCallbackDuringAutoDismiss(hasAutoDismissHandler: Bool) -> Bool {
        hasAutoDismissHandler
    }

    static func firesAutoDismissCallbackAfterFade(wasDismissPaused: Bool) -> Bool {
        !wasDismissPaused
    }

    func close() {
        dismissTimer?.invalidate()
        dismissTimer = nil
        undoTicker?.invalidate()
        undoTicker = nil
        dismissDeadline = nil
        remainingDismissDuration = 0
        isDismissPaused = false
        progressLayer?.removeAllAnimations()
        progressLayer?.speed = 1
        progressLayer?.timeOffset = 0
        progressLayer?.beginTime = 0
        progressLayer = nil
        panel?.close()
        panel = nil
        onStartRecording = nil
        onJoinAndRecord = nil
        onJoinOnly = nil
        onDismiss = nil
        onAutoDismiss = nil
        onSecondaryAction = nil
        secondaryActionLabel = nil
        titleLabel = nil
        chevronButton = nil
        activeDismissDuration = 0
        countdownState = nil
        countdownTotalSeconds = nil
        progressTracksClock = false
        pausesDismissOnHover = true
        progressBarWidth = 0
        splitButtonAlternatives = []
        splitButtonActionLabels = [:]
        captureMode = nil
        onCaptureModeChange = nil
        callNoticeHosting = nil
        callNoticeModel = nil
        callNoticeKind = nil
        undoDeadline = nil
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
        startProgressAnimation(duration: duration)
        scheduleDismissTimer(after: duration)
    }

    private func startProgressAnimation(duration: TimeInterval) {
        guard !progressTracksClock, let progressLayer else { return }
        let shrink = CABasicAnimation(keyPath: "bounds.size.width")
        shrink.fromValue = progressLayer.bounds.width
        shrink.toValue = 0
        shrink.duration = duration
        shrink.timingFunction = CAMediaTimingFunction(name: .linear)
        shrink.fillMode = .forwards
        shrink.isRemovedOnCompletion = false
        progressLayer.add(shrink, forKey: "countdown")
    }

    private func scheduleDismissTimer(after duration: TimeInterval) {
        dismissTimer?.invalidate()
        dismissDeadline = Date().addingTimeInterval(duration)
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

    private func pauseDismissCountdown() {
        guard pausesDismissOnHover, isVisible, !isDismissPaused else { return }
        isDismissPaused = true
        if let dismissDeadline {
            remainingDismissDuration = max(0.1, dismissDeadline.timeIntervalSinceNow)
        }
        dismissTimer?.invalidate()
        dismissTimer = nil
        dismissDeadline = nil

        guard let progressLayer else { return }
        let pausedTime = progressLayer.convertTime(CACurrentMediaTime(), from: nil)
        progressLayer.speed = 0
        progressLayer.timeOffset = pausedTime
    }

    private func resumeDismissCountdown() {
        guard pausesDismissOnHover, isVisible, isDismissPaused else { return }
        isDismissPaused = false
        scheduleDismissTimer(after: remainingDismissDuration)

        guard let progressLayer else { return }
        let pausedTime = progressLayer.timeOffset
        let resumeHostTime = CACurrentMediaTime()
        progressLayer.speed = 1
        progressLayer.timeOffset = 0
        progressLayer.beginTime = resumeHostTime - pausedTime
    }

    private func animateOut(completion: @escaping () -> Void) {
        guard let panel else { completion(); return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.2
            panel.animator().alphaValue = 0
        }, completionHandler: completion)
    }

    @objc private func handleStartRecording() {
        let action = onStartRecording
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    @objc private func handleSecondaryAction() {
        let action = onSecondaryAction
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    @objc private func handleJoinAndRecord() {
        let action = onJoinAndRecord
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    @objc private func handleJoinOnly() {
        let action = onJoinOnly
        animateOut { [weak self] in
            self?.close()
            action?()
        }
    }

    /// Sets a filled button's title color explicitly. `contentTintColor` alone is not
    /// guaranteed to recolor a title-only borderless button.
    static func applyTitleColor(_ color: NSColor, to button: NSButton) {
        button.contentTintColor = color
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        button.attributedTitle = NSAttributedString(string: button.title, attributes: [
            .font: button.font ?? splitButtonFont,
            .foregroundColor: color,
            .paragraphStyle: paragraph,
        ])
    }

    /// Maps a join action to the handler that performs it. The transcribe-only handler is
    /// the same `onStartRecording` used by single-action prompts.
    private static func selector(for action: MeetingJoinDefaultAction) -> Selector {
        switch action {
        case .joinAndRecord:
            return #selector(handleJoinAndRecord)
        case .joinOnly:
            return #selector(handleJoinOnly)
        case .recordOnly:
            return #selector(handleStartRecording)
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
            TranscriberAction(id: "join-\(index)", title: labels[action] ?? action.buttonLabel, symbol: "video") {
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

    @objc private func handleChevronClick(_ sender: NSButton) {
        let sections = Self.chevronMenuSections(
            alternatives: splitButtonAlternatives, labels: splitButtonActionLabels, current: captureMode,
            onAction: { [weak self] action in self?.performJoinAction(action) },
            onMode: { [weak self] mode in self?.applyCaptureMode(mode) }
        )
        guard !sections.isEmpty else { return }
        let triggerRect = sender.window?.convertToScreen(sender.convert(sender.bounds, to: nil))
            ?? sender.convert(sender.bounds, to: nil)
        let request = TranscriberMenuPanelRequest(title: "More join options", sections: sections, variant: .list,
                                             width: 220, keepsSectionTitles: true)
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: triggerRect), parent: sender.window)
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
        chevronButton?.toolTip = Self.chevronToolTip(
            alternatives: splitButtonAlternatives.map { splitButtonActionLabels[$0] ?? $0.buttonLabel },
            captureMode: mode
        )
    }

    @objc private func handleDismiss() {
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

// MARK: - NOTICE CARD BUILDER
/// A preview of a notice card for reference renders, built by the same card builder
/// the live panel uses.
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

struct MeetingNotificationCardSpec {
    enum Mode {
        case primary(label: String)
        case primaryAndSecondary(primary: String, secondary: String)
        case join(primaryLabel: String, chevronToolTip: String, chevronAccessibilityLabel: String)
    }

    var title: String
    var subtitle: String
    var icon: NSImage?
    var tintIconWhite = false
    var mode: Mode
    var opensFromBody = false
    var showsCloseButton = true
    var progressFraction: CGFloat = 1
    var progressColorHex: Int = TranscriberTheme.infoHex
    var titleColorHex: Int = TranscriberTheme.textPrimaryHex
}

struct MeetingNotificationCardActions {
    var target: AnyObject?
    var primary: Selector?
    var secondary: Selector?
    var join: Selector?
    var joinChevron: Selector?
    var dismiss: Selector?
}

struct MeetingNotificationCardBuild {
    let contentView: HoverAwareView
    let cardWidth: CGFloat
    let size: NSSize
    let progressLayer: CALayer?
    let titleLabel: NSTextField?
    let chevronButton: NSButton?
    var hosting: NSHostingView<TranscriberCallNotice>? = nil
}

@MainActor
enum MeetingNotificationCardBuilder {
    static func build(spec: MeetingNotificationCardSpec, actions: MeetingNotificationCardActions) -> MeetingNotificationCardBuild {
        let titleFont = AppFonts.font(size: 13, weight: .semibold)
        let subtitleFont = AppFonts.font(size: 11)
        let iconSize: CGFloat = 26
        let hasIcon = spec.icon != nil
        let textX: CGFloat = hasIcon ? 14 + iconSize + 9 : 14
        let titleWidth = (spec.title as NSString).size(withAttributes: [.font: titleFont]).width
        let subtitleWidth = (spec.subtitle as NSString).size(withAttributes: [.font: subtitleFont]).width
        let requiredTextWidth = max(titleWidth, subtitleWidth)
        let closeButtonSize = NotificationDismissButton.size
        let showsClose = spec.showsCloseButton
        let cardX = showsClose ? closeButtonSize / 2 + 1 : 0
        let topGutter = showsClose ? closeButtonSize / 2 + 1 : 0

        let cardWidth: CGFloat
        let cardHeight: CGFloat
        let titleY: CGFloat
        let subtitleY: CGFloat
        switch spec.mode {
        case .primary(let label):
            cardWidth = MeetingNotificationController.singleActionCardWidth(
                requiredTextWidth: requiredTextWidth,
                textX: textX,
                buttonWidth: MeetingNotificationController.singleActionButtonWidth,
                minimumWidth: MeetingNotificationController.minimumCardWidth,
                maximumWidth: MeetingNotificationController.maximumCardWidth
            )
            cardHeight = 60
            titleY = 32
            subtitleY = 14
        case .primaryAndSecondary(let primary, let secondary):
            cardWidth = MeetingNotificationController.twoActionCardWidth(
                requiredTextWidth: requiredTextWidth,
                textX: textX,
                primaryLabel: primary,
                secondaryLabel: secondary
            )
            cardHeight = MeetingNotificationController.twoActionCardHeight
            titleY = 64
            subtitleY = 46
        case .join:
            cardWidth = MeetingNotificationController.minimumCardWidth
            cardHeight = 60
            titleY = 32
            subtitleY = 14
        }
        let width = cardWidth + cardX
        let height = cardHeight + topGutter
        let contentView = HoverAwareView(frame: NSRect(origin: .zero, size: NSSize(width: width, height: height)))
        contentView.wantsLayer = true

        let cardView = NSView(frame: NSRect(x: cardX, y: 0, width: cardWidth, height: cardHeight))
        cardView.wantsLayer = true
        cardView.layer?.cornerRadius = 10
        cardView.layer?.masksToBounds = true
        cardView.layer?.backgroundColor = TranscriberTheme.nsHex(TranscriberTheme.backgroundRaisedHex).withAlphaComponent(0.97).cgColor
        cardView.layer?.borderWidth = 1
        cardView.layer?.borderColor = TranscriberTheme.appKitWhite.withAlphaComponent(CGFloat(TranscriberTheme.opacitySubtle)).cgColor
        contentView.addSubview(cardView)

        let fraction = min(max(spec.progressFraction, 0), 1)
        let progressBar = CALayer()
        progressBar.frame = CGRect(x: 0, y: 0, width: cardWidth * fraction, height: 3)
        progressBar.backgroundColor = TranscriberTheme.nsHex(spec.progressColorHex).cgColor
        cardView.layer?.addSublayer(progressBar)
        progressBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        progressBar.position = CGPoint(x: 0, y: 1.5)

        var dismissButton: NSButton?
        if showsClose {
            let button = NotificationDismissButton.make(target: actions.target, action: actions.dismiss)
            button.frame = NSRect(
                x: cardX - closeButtonSize / 2,
                y: cardHeight + topGutter - closeButtonSize,
                width: closeButtonSize,
                height: closeButtonSize
            )
            contentView.addSubview(button)
            dismissButton = button
        }
        contentView.hoverFrames = [cardView.frame] + (dismissButton.map { [$0.frame] } ?? [])

        if let icon = spec.icon {
            let iconView = NSImageView(image: icon)
            if spec.tintIconWhite || icon.isTemplate {
                iconView.contentTintColor = TranscriberTheme.nsHex(TranscriberTheme.textPrimaryHex)
            }
            iconView.imageScaling = .scaleProportionallyUpOrDown
            iconView.frame = NSRect(x: 14, y: (cardHeight - iconSize) / 2 + 1, width: iconSize, height: iconSize)
            cardView.addSubview(iconView)
        }

        let titleLabel = NSTextField(labelWithString: spec.title)
        titleLabel.font = titleFont
        titleLabel.textColor = TranscriberTheme.nsHex(spec.titleColorHex)
        titleLabel.frame = NSRect(x: textX, y: titleY, width: 144, height: 18)
        cardView.addSubview(titleLabel)

        let subtitleLabel = NSTextField(labelWithString: spec.subtitle)
        subtitleLabel.font = subtitleFont
        subtitleLabel.textColor = TranscriberTheme.appKitWhite.withAlphaComponent(0.55)
        subtitleLabel.frame = NSRect(x: textX, y: subtitleY, width: 144, height: 16)
        cardView.addSubview(subtitleLabel)

        var chevronButton: NSButton?
        switch spec.mode {
        case .join(let primaryLabel, let chevronToolTip, let chevronAccessibilityLabel):
            let buttonWidth = MeetingNotificationController.splitButtonWidth
            let chevronWidth: CGFloat = 24
            let totalWidth = buttonWidth + chevronWidth
            let buttonX = cardWidth - totalWidth - 12
            let textMaxX = buttonX - 8
            let joinFill = TranscriberTheme.nsHex(TranscriberTheme.joinActionHex)
            let joinSecondary = TranscriberTheme.nsHex(TranscriberTheme.joinActionSecondaryHex)
            let joinInk = TranscriberTheme.nsHex(TranscriberTheme.darkInkHex)
            titleLabel.frame.size.width = textMaxX - textX
            subtitleLabel.frame.size.width = textMaxX - textX

            let joinButton = NSButton(title: primaryLabel, target: actions.target, action: actions.join)
            joinButton.font = MeetingNotificationController.splitButtonFont
            joinButton.frame = NSRect(x: buttonX, y: 15, width: buttonWidth, height: 30)
            joinButton.wantsLayer = true
            joinButton.layer?.backgroundColor = joinFill.cgColor
            joinButton.layer?.cornerRadius = TranscriberTheme.cornerMedium
            joinButton.layer?.maskedCorners = [.layerMinXMinYCorner, .layerMinXMaxYCorner]
            joinButton.isBordered = false
            MeetingNotificationController.applyTitleColor(joinInk, to: joinButton)
            cardView.addSubview(joinButton)

            let chevron = NSButton(title: "▾", target: actions.target, action: actions.joinChevron)
            chevron.font = .systemFont(ofSize: 9, weight: .medium)
            chevron.frame = NSRect(x: buttonX + buttonWidth, y: 15, width: chevronWidth, height: 30)
            chevron.wantsLayer = true
            chevron.layer?.backgroundColor = joinSecondary.cgColor
            chevron.layer?.cornerRadius = TranscriberTheme.cornerMedium
            chevron.layer?.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
            chevron.isBordered = false
            MeetingNotificationController.applyTitleColor(joinInk, to: chevron)
            chevron.toolTip = chevronToolTip
            chevron.setAccessibilityLabel(chevronAccessibilityLabel)
            cardView.addSubview(chevron)
            chevronButton = chevron
        case .primary(let label):
            let buttonWidth = MeetingNotificationController.singleActionButtonWidth
            let primaryX = cardWidth - buttonWidth - 12
            let textMaxX = primaryX - 8
            titleLabel.frame.size.width = max(0, textMaxX - textX)
            subtitleLabel.frame.size.width = max(0, textMaxX - textX)

            if spec.opensFromBody {
                let bodyAction = NSButton(frame: NSRect(x: 0, y: 0, width: primaryX, height: cardHeight))
                bodyAction.isBordered = false
                bodyAction.isTransparent = true
                bodyAction.title = ""
                bodyAction.target = actions.target
                bodyAction.action = actions.primary
                bodyAction.setAccessibilityElement(false)
                cardView.addSubview(bodyAction)
            }

            let startButton = NSButton(title: label, target: actions.target, action: actions.primary)
            startButton.font = AppFonts.font(size: 12, weight: .medium)
            startButton.frame = NSRect(x: primaryX, y: 15, width: buttonWidth, height: 30)
            startButton.wantsLayer = true
            // The default accent carries dark ink at 8:1 on this dark card.
            startButton.layer?.backgroundColor = TranscriberTheme.nsHex(TranscriberTheme.defaultAccentHex).cgColor
            startButton.layer?.cornerRadius = TranscriberTheme.cornerMedium
            startButton.isBordered = false
            MeetingNotificationController.applyTitleColor(TranscriberTheme.nsHex(TranscriberTheme.darkInkHex), to: startButton)
            cardView.addSubview(startButton)
        case .primaryAndSecondary(let primary, let secondary):
            let buttonWidth = MeetingNotificationController.twoActionButtonWidth(primaryLabel: primary, secondaryLabel: secondary)
            let primaryX = cardWidth - 12 - buttonWidth
            let secondaryX = primaryX - buttonWidth - TranscriberTheme.spacing8
            let textWidth = max(0, cardWidth - textX - 12)
            titleLabel.frame.size.width = textWidth
            subtitleLabel.frame.size.width = textWidth

            let secondaryButton = NSButton(title: secondary, target: actions.target, action: actions.secondary)
            secondaryButton.font = AppFonts.font(size: 12, weight: .medium)
            secondaryButton.frame = NSRect(x: secondaryX, y: 10, width: buttonWidth, height: TranscriberTheme.controlHeight)
            secondaryButton.wantsLayer = true
            secondaryButton.layer?.backgroundColor = TranscriberTheme.nsHex(TranscriberTheme.surfacePrimaryHex).cgColor
            secondaryButton.layer?.cornerRadius = TranscriberTheme.cornerMedium
            secondaryButton.layer?.borderWidth = 1
            secondaryButton.layer?.borderColor = TranscriberTheme.appKitWhite.withAlphaComponent(TranscriberTheme.surfaceBorderAlpha).cgColor
            secondaryButton.isBordered = false
            MeetingNotificationController.applyTitleColor(TranscriberTheme.nsHex(TranscriberTheme.textPrimaryHex), to: secondaryButton)
            cardView.addSubview(secondaryButton)

            let primaryButton = NSButton(title: primary, target: actions.target, action: actions.primary)
            primaryButton.font = AppFonts.font(size: 12, weight: .medium)
            primaryButton.frame = NSRect(x: primaryX, y: 10, width: buttonWidth, height: TranscriberTheme.controlHeight)
            primaryButton.wantsLayer = true
            primaryButton.layer?.backgroundColor = TranscriberTheme.nsHex(TranscriberTheme.defaultAccentHex).cgColor
            primaryButton.layer?.cornerRadius = TranscriberTheme.cornerMedium
            primaryButton.isBordered = false
            MeetingNotificationController.applyTitleColor(TranscriberTheme.nsHex(TranscriberTheme.darkInkHex), to: primaryButton)
            cardView.addSubview(primaryButton)
        }
        return MeetingNotificationCardBuild(
            contentView: contentView,
            cardWidth: cardWidth,
            size: NSSize(width: width, height: height),
            progressLayer: progressBar,
            titleLabel: titleLabel,
            chevronButton: chevronButton
        )
    }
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
