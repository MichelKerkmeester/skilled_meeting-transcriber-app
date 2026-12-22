// ───────────────────────────────────────────────────────────────
// MODULE: Floating Meeting Transcript Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Stays at actual size under the main window zoom: lengths here are plain points and theme sizes
// come from `TranscriberTheme.fixed`.
// MARK: - 1. IMPORTS
import AppKit
import TranscriberCore
import Observation
import SwiftUI

// MARK: - 2. FLOATING MEETING TRANSCRIPT PLACEMENT
enum FloatingMeetingTranscriptPlacement {
    static let panelSize = NSSize(width: 360, height: 320)
    static let gap: CGFloat = 0
    static let screenInset: CGFloat = 8

    static func frame(
        beside indicatorFrame: NSRect,
        panelSize: NSSize = panelSize,
        visibleFrame: NSRect
    ) -> NSRect {
        let availableOnLeft = indicatorFrame.minX - visibleFrame.minX
        let availableOnRight = visibleFrame.maxX - indicatorFrame.maxX
        let prefersLeft = availableOnLeft >= panelSize.width + gap || availableOnLeft >= availableOnRight
        let proposedX = prefersLeft
            ? indicatorFrame.minX - gap - panelSize.width
            : indicatorFrame.maxX + gap
        let minX = visibleFrame.minX + screenInset
        let maxX = max(minX, visibleFrame.maxX - screenInset - panelSize.width)
        let minY = visibleFrame.minY + screenInset
        let maxY = max(minY, visibleFrame.maxY - screenInset - panelSize.height)
        return NSRect(
            x: min(max(proposedX, minX), maxX),
            y: min(max(indicatorFrame.midY - panelSize.height / 2, minY), maxY),
            width: panelSize.width,
            height: panelSize.height
        )
    }
}

// MARK: - 3. FLOATING MEETING TRANSCRIPT INTERACTION
enum FloatingMeetingTranscriptInteraction: Equatable {
    case dismiss
    case copy
    case openMeeting
    case togglePause
    case captureMode(MeetingCaptureMode)

    /// The width of the capture mode control: two 26 point segments, the 2 point gap between
    /// them and the 2 point inset on each side.
    static let captureModeWidth: CGFloat = 58

    static func action(at point: NSPoint, in panelFrame: NSRect, showsCaptureMode: Bool = false) -> Self? {
        guard panelFrame.contains(point) else { return nil }
        let headerMinY = panelFrame.maxY - 42
        guard point.y >= headerMinY else { return nil }

        // Match header below: 16pt trailing padding, 24pt buttons, 8pt
        // spacing. Each zone includes the gap before its button. Update these
        // offsets with header geometry so AppKit and SwiftUI stay aligned.
        if point.x >= panelFrame.maxX - 48 {
            return .copy
        }
        if point.x >= panelFrame.maxX - 80 {
            return .dismiss
        }
        if point.x >= panelFrame.maxX - 112 {
            return .togglePause
        }
        // The capture mode control sits left of Pause: In person nearest, Live meeting beyond it,
        // each half of the control with the gap before it.
        if showsCaptureMode {
            let controlMinX = panelFrame.maxX - 112 - captureModeWidth
            if point.x >= controlMinX + captureModeWidth / 2 {
                return .captureMode(.inPerson)
            }
            if point.x >= controlMinX - 8 {
                return .captureMode(.call)
            }
        }
        return .openMeeting
    }
}

// MARK: - 4. FLOATING MEETING TRANSCRIPT MODEL
@MainActor
@Observable
final class FloatingMeetingTranscriptModel {
    let presentation = LiveTranscriptPresentationModel()
    var isPaused = false
    var captureMode = MeetingCaptureModePresentation()
    var isPresented = false
    var didCopy = false

    func update(transcript: String, partialYou: String, partialOthers: String) {
        presentation.update(
            transcript: transcript,
            partialYou: partialYou,
            partialOthers: partialOthers
        )
    }

    func copyToPasteboard() {
        let text = LiveTranscriptCopyContent.text(
            transcript: presentation.transcript,
            partialYou: presentation.partialYou,
            partialOthers: presentation.partialOthers
        )
        guard !text.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        showCopyConfirmation()
    }

    func reset() {
        presentation.reset()
        isPaused = false
        // The capture mode is left alone: the controller publishes it, nil once the meeting ends,
        // and a reset between two presentations must not hide the control of a live meeting.
        isPresented = false
        didCopy = false
    }

    func showCopyConfirmation() {
        didCopy = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            self?.didCopy = false
        }
    }
}

// MARK: - 5. FIRST MOUSE HOSTING VIEW
private final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}

// MARK: - 6. FLOATING MEETING TRANSCRIPT PANEL CONTROLLER
@MainActor
final class FloatingMeetingTranscriptPanelController {
    private let model = FloatingMeetingTranscriptModel()
    private let usesNotchBackground: Bool
    private let onHoverChanged: (Bool) -> Void
    private let onOpenNotes: () -> Void
    private let onDismiss: () -> Void
    private let onTogglePause: () -> Void
    private let onSetCaptureMode: (MeetingCaptureMode) -> Void
    private let onRetryCaptureMode: () -> Void
    private var hostingView: FirstMouseHostingView<FloatingMeetingTranscriptPanelView>?

    init(
        usesNotchBackground: Bool = false,
        onHoverChanged: @escaping (Bool) -> Void,
        onOpenNotes: @escaping () -> Void,
        onDismiss: @escaping () -> Void,
        onTogglePause: @escaping () -> Void,
        onSetCaptureMode: @escaping (MeetingCaptureMode) -> Void = { _ in },
        onRetryCaptureMode: @escaping () -> Void = {}
    ) {
        self.usesNotchBackground = usesNotchBackground
        self.onHoverChanged = onHoverChanged
        self.onOpenNotes = onOpenNotes
        self.onDismiss = onDismiss
        self.onTogglePause = onTogglePause
        self.onSetCaptureMode = onSetCaptureMode
        self.onRetryCaptureMode = onRetryCaptureMode
    }

    var isVisible: Bool {
        hostingView?.superview != nil && hostingView?.isHidden == false
    }

    func update(transcript: String, partialYou: String, partialOthers: String) {
        model.update(
            transcript: transcript,
            partialYou: partialYou,
            partialOthers: partialOthers
        )
    }

    func setPaused(_ paused: Bool) {
        model.isPaused = paused
    }

    func setCaptureMode(_ presentation: MeetingCaptureModePresentation) {
        model.captureMode = presentation
    }

    func show(in containerView: NSView, frame: NSRect) {
        let hostingView = hostingView ?? makeHostingView()
        self.hostingView = hostingView
        if hostingView.superview !== containerView {
            hostingView.removeFromSuperview()
            containerView.addSubview(hostingView)
        }
        hostingView.frame = frame
        hostingView.isHidden = false
        model.isPresented = true
    }

    func hide() {
        model.isPresented = false
        hostingView?.isHidden = true
        hostingView?.removeFromSuperview()
    }

    func reset() {
        hide()
        model.reset()
    }

    func close() {
        model.isPresented = false
        hostingView?.removeFromSuperview()
        hostingView = nil
    }

    func containsMouseLocation() -> Bool {
        screenFrame?.contains(NSEvent.mouseLocation) == true
    }

    private var screenFrame: NSRect? {
        guard isVisible, let hostingView, let window = hostingView.window else { return nil }
        let frameInWindow = hostingView.convert(hostingView.bounds, to: nil)
        return window.convertToScreen(frameInWindow)
    }

    @discardableResult
    func handleClick(atWindowPoint windowPoint: NSPoint) -> Bool {
        guard isVisible, let hostingView else { return false }
        let localPoint = hostingView.convert(windowPoint, from: nil)
        let interactionPoint = hostingView.isFlipped
            ? NSPoint(
                x: localPoint.x,
                y: hostingView.bounds.maxY - (localPoint.y - hostingView.bounds.minY)
            )
            : localPoint
        guard let interaction = FloatingMeetingTranscriptInteraction.action(
            at: interactionPoint,
            in: hostingView.bounds,
            showsCaptureMode: model.captureMode.mode != nil
        ) else { return false }

        switch interaction {
        case .dismiss:
            onDismiss()
        case .copy:
            copyTranscript()
        case .openMeeting:
            onOpenNotes()
        case .togglePause:
            onTogglePause()
        case .captureMode(let mode):
            selectCaptureMode(mode)
        }
        return true
    }

    private func copyTranscript() {
        model.copyToPasteboard()
    }

    /// A click on the segment already in force, or during a switch, sends nothing.
    private func selectCaptureMode(_ mode: MeetingCaptureMode) {
        guard let current = model.captureMode.mode, current != mode, !model.captureMode.isSwitching else { return }
        onSetCaptureMode(mode)
    }

    private func makeHostingView() -> FirstMouseHostingView<FloatingMeetingTranscriptPanelView> {
        let hostingView = FirstMouseHostingView(
            rootView: FloatingMeetingTranscriptPanelView(
                model: model,
                usesNotchBackground: usesNotchBackground,
                onHoverChanged: onHoverChanged,
                onOpenNotes: onOpenNotes,
                onDismiss: onDismiss,
                onTogglePause: onTogglePause,
                onSetCaptureMode: { [weak self] in self?.selectCaptureMode($0) },
                onRetryCaptureMode: onRetryCaptureMode
            )
        )
        if usesNotchBackground { hostingView.appearance = NSAppearance(named: .darkAqua) }
        hostingView.wantsLayer = true
        return hostingView
    }
}

// MARK: - 7. FLOATING MEETING TRANSCRIPT PANEL VIEW
/// Internal rather than private so the screenshot reference can draw the header as it is.
struct FloatingMeetingTranscriptPanelView: View {
    let model: FloatingMeetingTranscriptModel
    let usesNotchBackground: Bool
    let onHoverChanged: (Bool) -> Void
    let onOpenNotes: () -> Void
    let onDismiss: () -> Void
    let onTogglePause: () -> Void
    let onSetCaptureMode: (MeetingCaptureMode) -> Void
    var onRetryCaptureMode: () -> Void = {}

    private var partialYou: String {
        model.presentation.partialYou.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var partialOthers: String {
        model.presentation.partialOthers.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var messages: [TranscriptChatMessage] {
        model.presentation.messages
    }

    private var copyText: String {
        LiveTranscriptCopyContent.text(
            transcript: model.presentation.transcript,
            partialYou: model.presentation.partialYou,
            partialOthers: model.presentation.partialOthers
        )
    }

    var body: some View {
        if model.isPresented {
            VStack(spacing: 0) {
                header
                Divider().background(TranscriberTheme.surfaceBorder)
                captureModeSection
                transcript
            }
            .frame(
                width: FloatingMeetingTranscriptPlacement.panelSize.width,
                height: FloatingMeetingTranscriptPlacement.panelSize.height
            )
            .background {
                if usesNotchBackground {
                    Color.black
                } else {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .background(TranscriberTheme.backgroundRaised.opacity(0.94))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
            }
            .font(TranscriberTheme.fixed.body())
            .onHover(perform: onHoverChanged)
            // The shared live transcript feed reads this to stay at actual size.
            .environment(\.transcriberZoomExempt, true)
        }
    }

    private var header: some View {
        HStack(spacing: TranscriberTheme.fixed.spacing8) {
            Button(action: onOpenNotes) {
                Text("Live transcript")
                    .font(TranscriberTheme.fixed.callout().weight(.semibold))
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
            .buttonStyle(.plain)
            .help("Open meeting notes")
            Spacer(minLength: 0)
            status
            if let mode = model.captureMode.mode {
                MeetingCaptureModeSwitch(mode: mode, size: .compact, notice: model.captureMode.notice,
                                         onSelect: onSetCaptureMode)
                    .disabled(model.captureMode.isSwitching)
            }
            Button(action: onTogglePause) {
                TranscriberIcon((model.isPaused) ? .play : .pause, size: TranscriberTheme.glyphSmall, weight: .state)
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.isPaused ? "Resume meeting" : "Pause meeting")
            .help(model.isPaused ? "Resume meeting" : "Pause meeting")
            Button(action: onDismiss) {
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Hide live transcript")
            Button(action: copyTranscript) {
                TranscriberIcon((model.didCopy) ? .check : .copy, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(model.didCopy ? TranscriberTheme.success : TranscriberTheme.textSecondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(copyText.isEmpty)
            .help("Copy transcript")
        }
        .padding(.horizontal, TranscriberTheme.fixed.spacing16)
        .frame(height: 42)
    }

    /// The confirmed mode and recording source, the pending progress notice and the refusal
    /// notice with its Retry action sit above the scrolling transcript so none is hidden.
    @ViewBuilder
    private var captureModeSection: some View {
        let capture = model.captureMode
        if let mode = capture.mode {
            VStack(spacing: 0) {
                HStack(spacing: TranscriberTheme.fixed.spacing6) {
                    if capture.notice == nil {
                        Circle()
                            .fill(capture.isSwitching ? TranscriberTheme.textTertiary : TranscriberTheme.success)
                            .frame(width: TranscriberTheme.fixed.rem(6), height: TranscriberTheme.fixed.rem(6))
                            .accessibilityHidden(true)
                    }
                    Text(mode.label)
                        .font(TranscriberTheme.fixed.captionMedium())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Spacer(minLength: 0)
                    Text(capture.trailingDetail ?? MeetingCaptureModeControl.sourceDetail(for: mode))
                        .font(TranscriberTheme.fixed.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                .padding(.horizontal, TranscriberTheme.fixed.spacing16)
                .padding(.vertical, TranscriberTheme.fixed.spacing6)

                if capture.isSwitching {
                    TranscriberNotice(style: .progress, presentation: .panel,
                                 title: capture.pendingTitle, message: capture.pendingMessage)
                        .padding(.horizontal, TranscriberTheme.fixed.spacing12)
                        .padding(.bottom, TranscriberTheme.fixed.spacing8)
                } else if let notice = capture.notice {
                    TranscriberNotice(style: .warning, presentation: .panel,
                                 title: notice, message: capture.refusalMessage ?? MeetingCaptureModeControl.refusalMessage,
                                 actionTitle: MeetingCaptureModeControl.retryTitle, action: retryCaptureMode,
                                 help: MeetingCaptureModeControl.refusalHelp)
                        .padding(.horizontal, TranscriberTheme.fixed.spacing12)
                        .padding(.bottom, TranscriberTheme.fixed.spacing8)
                }
            }
            .accessibilityElement(children: .contain)
        }
    }

    /// Retry asks the owner of the switch state to repeat the refused request without moving
    /// focus from the selector.
    private func retryCaptureMode() {
        onRetryCaptureMode()
    }

    private var transcript: some View {
        ScrollView {
            LiveTranscriptFeedView(
                messages: messages,
                partialYou: partialYou,
                partialOthers: partialOthers,
                horizontalPadding: TranscriberTheme.fixed.spacing12,
                topPadding: TranscriberTheme.fixed.spacing8,
                bottomPadding: TranscriberTheme.fixed.spacing8,
                onOpen: onOpenNotes
            )
        }
        .defaultScrollAnchor(.bottom)
    }

    private func copyTranscript() {
        model.copyToPasteboard()
    }

    /// The dot and its word. With the capture mode control beside it the header has no room for
    /// both words, so a live meeting keeps the dot and the mode control names how it listens;
    /// Paused keeps its word. A refused switch shows an amber mark for a few seconds, and the
    /// control reads the old mode back.
    private var status: some View {
        let showsWord = model.isPaused || model.captureMode.mode == nil
        let word = model.isPaused ? "Paused" : "Live"
        return HStack(spacing: 4) {
            Circle()
                .fill(model.isPaused ? TranscriberTheme.textTertiary : TranscriberTheme.success)
                .frame(width: 6, height: 6)
            if showsWord {
                Text(word)
                    .font(TranscriberTheme.fixed.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(1)
            }
            if let notice = model.captureMode.notice {
                TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state, label: notice)
                    .foregroundStyle(TranscriberTheme.warningText)
                    .help(notice)
            }
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(statusLabel)
    }

    private var statusLabel: String {
        let word = model.isPaused ? "Paused" : "Live"
        var parts = [word]
        if let mode = model.captureMode.mode { parts.append(mode.label) }
        if let notice = model.captureMode.notice { parts.append(notice) }
        return parts.joined(separator: ", ")
    }

}
