// ───────────────────────────────────────────────────────────────
// MODULE: Dictionary Suggestion Prompt Controller
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import QuartzCore
import SwiftUI

// MARK: - 2. DICTIONARY SUGGESTION PROMPT CONTROLLER
@MainActor
final class DictionarySuggestionPromptController: NSObject {
    private static let dismissDuration: TimeInterval = 15

    private var panel: NSPanel?
    private var dismissTimer: Timer?
    private var progressLayer: CALayer?
    private var dismissDeadline: Date?
    private var remainingDismissDuration: TimeInterval = 0
    private var isDismissPaused = false
    private var onDismiss: (() -> Void)?

    override init() {
        super.init()
    }

    static func shouldAutoDismissFromTimer(isPausedWhenTimerFires: Bool) -> Bool {
        !isPausedWhenTimerFires
    }

    static func shouldCompleteAutoDismissAfterFade(isPausedAtCompletion: Bool) -> Bool {
        !isPausedAtCompletion
    }

    var isShowing: Bool {
        panel != nil
    }

    func show(
        suggestion: DictionarySuggestion,
        anchorFrame: NSRect?,
        onAdd: @escaping () -> Void,
        onIgnore: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        dismiss(notify: false)

        let closeButtonSize = NotificationDismissButton.size
        let cardX = closeButtonSize / 2 + 1
        let topGutter: CGFloat = closeButtonSize / 2 + 1
        let hosting = DictionarySuggestionHostingView(rootView: DictionarySuggestionCard(
            observed: suggestion.observed,
            replacement: suggestion.replacement,
            onAdd: { [weak self] in
                self?.dismiss(notify: false)
                onAdd()
            },
            onIgnore: { [weak self] in
                self?.dismiss(notify: false)
                onIgnore()
            }
        ))
        let fitted = hosting.fittingSize
        let cardSize = NSSize(width: ceil(fitted.width), height: ceil(fitted.height))
        let size = NSSize(width: cardSize.width + cardX, height: cardSize.height + topGutter)
        let frame = Self.frame(for: size, anchorFrame: anchorFrame)
        let panel = DictionarySuggestionPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true

        let contentView = DictionarySuggestionHoverView(frame: NSRect(origin: .zero, size: size))
        contentView.onMouseEntered = { [weak self] in self?.pauseDismissCountdown() }
        contentView.onMouseExited = { [weak self] in self?.resumeDismissCountdown() }
        contentView.wantsLayer = true

        hosting.frame = NSRect(origin: NSPoint(x: cardX, y: 0), size: cardSize)
        contentView.addSubview(hosting)

        let strip = DictionarySuggestionCountdownStrip(frame: hosting.frame)
        progressLayer = strip.progressLayer
        contentView.addSubview(strip)

        let dismissButton = NotificationDismissButton.make(target: self, action: #selector(handleDismiss))
        dismissButton.frame = NSRect(
            x: cardX - closeButtonSize / 2,
            y: cardSize.height + topGutter - closeButtonSize,
            width: closeButtonSize,
            height: closeButtonSize
        )
        contentView.addSubview(dismissButton)

        panel.contentView = contentView

        self.panel = panel
        self.onDismiss = onDismiss
        panel.orderFrontRegardless()
        startDismissCountdown(duration: Self.dismissDuration)
    }

    func dismiss() {
        dismiss(notify: true)
    }

    func dismissWithoutNotification() {
        dismiss(notify: false)
    }

    private func dismiss(notify: Bool) {
        let dismissHandler = onDismiss
        onDismiss = nil
        dismissTimer?.invalidate()
        dismissTimer = nil
        dismissDeadline = nil
        remainingDismissDuration = 0
        isDismissPaused = false
        progressLayer?.removeAllAnimations()
        progressLayer?.speed = 1
        progressLayer?.timeOffset = 0
        progressLayer?.beginTime = 0
        progressLayer = nil
        let previousPanel = panel
        panel = nil
        previousPanel?.orderOut(nil)
        previousPanel?.close()
        if notify {
            dismissHandler?()
        }
    }

    private func startDismissCountdown(duration: TimeInterval) {
        remainingDismissDuration = duration
        isDismissPaused = false
        startProgressAnimation(duration: duration)
        scheduleDismissTimer(after: duration)
    }

    private func startProgressAnimation(duration: TimeInterval) {
        guard let progressLayer else { return }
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
            Task { @MainActor in
                self?.autoDismissNow()
            }
        }
    }

    private func autoDismissNow() {
        guard Self.shouldAutoDismissFromTimer(isPausedWhenTimerFires: isDismissPaused) else { return }
        animateOut { [weak self] in
            guard let self else { return }
            guard Self.shouldCompleteAutoDismissAfterFade(isPausedAtCompletion: self.isDismissPaused) else {
                self.restoreAfterPausedAutoDismissFade()
                return
            }
            self.dismiss(notify: true)
        }
    }

    private func pauseDismissCountdown() {
        guard !isDismissPaused else { return }
        isDismissPaused = true
        if let dismissDeadline {
            remainingDismissDuration = max(2.0, dismissDeadline.timeIntervalSinceNow)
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
        guard isDismissPaused else { return }
        isDismissPaused = false
        scheduleDismissTimer(after: remainingDismissDuration)

        guard let progressLayer else { return }
        let pausedTime = progressLayer.timeOffset
        let resumeHostTime = CACurrentMediaTime()
        progressLayer.speed = 1
        progressLayer.timeOffset = 0
        progressLayer.beginTime = resumeHostTime - pausedTime
    }

    @objc private func handleDismiss() {
        animateOut { [weak self] in
            self?.dismiss()
        }
    }

    private func animateOut(completion: @escaping @MainActor @Sendable () -> Void) {
        guard let panel else { completion(); return }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2
            panel.animator().alphaValue = 0
        }, completionHandler: {
            Task { @MainActor in
                completion()
            }
        })
    }

    private func restoreAfterPausedAutoDismissFade() {
        guard let panel else { return }
        panel.alphaValue = 1
    }

    private static func frame(for size: NSSize, anchorFrame: NSRect?) -> NSRect {
        let screenFrame = (anchorFrame.flatMap { anchor in
            NSScreen.screens.first { screen in
                screen.visibleFrame.intersects(anchor)
            }
        } ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1200, height: 800)

        let anchor = anchorFrame ?? NSRect(
            x: screenFrame.midX - 22,
            y: screenFrame.minY + 24,
            width: 44,
            height: 28
        )

        var x = anchor.midX - size.width / 2
        var y = anchor.maxY + 10
        if y + size.height > screenFrame.maxY {
            y = anchor.minY - size.height - 10
        }
        x = min(max(x, screenFrame.minX + 12), screenFrame.maxX - size.width - 12)
        y = min(max(y, screenFrame.minY + 12), screenFrame.maxY - size.height - 12)
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }
}

// MARK: - 3. DICTIONARY SUGGESTION PANEL
@MainActor
private final class DictionarySuggestionPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// MARK: - 4. DICTIONARY SUGGESTION HOVER VIEW
@MainActor
private final class DictionarySuggestionHoverView: NSView {
    var onMouseEntered: (() -> Void)?
    var onMouseExited: (() -> Void)?
    private var trackingAreaRef: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingAreaRef {
            removeTrackingArea(trackingAreaRef)
        }
        let tracking = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(tracking)
        trackingAreaRef = tracking
    }

    override func mouseEntered(with event: NSEvent) {
        onMouseEntered?()
    }

    override func mouseExited(with event: NSEvent) {
        onMouseExited?()
    }
}

// MARK: - 5. DICTIONARY SUGGESTION HOSTING VIEW
/// The panel never takes the keyboard, so its buttons answer the first click.
private final class DictionarySuggestionHostingView: NSHostingView<DictionarySuggestionCard> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

// MARK: - 6. COUNTDOWN STRIP
/// The strip along the card's bottom edge, clipped to the card's corner. It takes no click.
@MainActor
private final class DictionarySuggestionCountdownStrip: NSView {
    let progressLayer = CALayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = TranscriberCallNoticeMetrics.cornerRadius
        layer?.masksToBounds = true
        let track = CALayer()
        track.frame = CGRect(x: 0, y: 0, width: frame.width, height: TranscriberCallNoticeMetrics.stripHeight)
        track.backgroundColor = TranscriberTheme.appKitWhite.withAlphaComponent(CGFloat(TranscriberTheme.opacitySubtle)).cgColor
        layer?.addSublayer(track)
        progressLayer.frame = track.bounds
        progressLayer.backgroundColor = TranscriberTheme.suggestionProgressBar.cgColor
        progressLayer.anchorPoint = CGPoint(x: 0, y: 0.5)
        progressLayer.position = CGPoint(x: 0, y: track.bounds.midY)
        track.addSublayer(progressLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

// MARK: - 7. DICTIONARY SUGGESTION CARD
/// The card of the word suggestion, with the corner, inset, fill, edge, type and buttons of a
/// call notice. It floats outside the window, so it keeps actual size at every zoom.
struct DictionarySuggestionCard: View {
    static let width: CGFloat = 356
    static let title = "Add correction?"

    let observed: String
    let replacement: String
    var onAdd: () -> Void = {}
    var onIgnore: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing12) {
            HStack(alignment: .top, spacing: TranscriberTheme.fixed.spacing8) {
                TranscriberIcon(.bookBookmark, size: TranscriberCallNoticeMetrics.iconSize)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing2) {
                    Text(Self.title)
                        .font(TranscriberTheme.fixed.font(size: TranscriberCallNoticeMetrics.titleSize, weight: .semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    words
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: TranscriberTheme.fixed.spacing8) {
                Spacer(minLength: 0)
                action("Add", kind: .primary, perform: onAdd)
                action("Ignore", kind: .secondary, perform: onIgnore)
            }
        }
        .padding(.horizontal, TranscriberCallNoticeMetrics.sideInset)
        .padding(.vertical, TranscriberCallNoticeMetrics.verticalInset)
        .frame(width: Self.width, alignment: .leading)
        .background(TranscriberTheme.backgroundRaised,
                    in: RoundedRectangle(cornerRadius: TranscriberCallNoticeMetrics.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberCallNoticeMetrics.cornerRadius)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .preferredColorScheme(.dark)
        .environment(\.transcriberZoomExempt, true)
    }

    /// The old and the new word on one line. A long word ends in dots and the buttons stay put.
    private var words: some View {
        HStack(spacing: TranscriberTheme.fixed.spacing6) {
            Text(observed)
                .lineLimit(1)
                .truncationMode(.tail)
            TranscriberIcon(.arrowRight, size: TranscriberTheme.fixed.glyphSmall)
                .accessibilityHidden(true)
            Text(replacement)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .font(TranscriberTheme.fixed.font(size: TranscriberCallNoticeMetrics.messageSize))
        .foregroundStyle(TranscriberTheme.textSecondary)
        .help("\(observed) → \(replacement)")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(observed) to \(replacement)")
    }

    private func action(_ title: String, kind: TranscriberButtonStyle.Kind, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(title)
                .font(TranscriberTheme.fixed.captionMedium())
                .frame(minWidth: TranscriberCallNoticeMetrics.actionMinWidth,
                       minHeight: TranscriberCallNoticeMetrics.actionHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(kind, size: .regular, shape: .rounded(TranscriberTheme.fixed.cornerSmall)))
    }
}
