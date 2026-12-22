// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Call Notice
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One raised card for every floating call notice: the call-end countdown, the post-stop
// Undo notice and the advisory signal-lost notice. The countdown is the only notice that
// carries the timed stop strip and the only one without a close control, so notice lifetime
// can never read as the same thing as an automatic stop.
import SwiftUI

// MARK: - 1. MODEL
/// What kind of call notice a card draws. The kind decides strip, close control and role colour.
enum TranscriberCallNoticeKind: Equatable, Sendable {
    case countdown
    case undo
    case advisory
}

/// The copy and state one call notice draws. Pure values so the controller, the previews and
/// the tests all speak the same wording.
struct TranscriberCallNoticeModel: Equatable {
    var kind: TranscriberCallNoticeKind
    var title: String
    var message: String
    var primaryActionLabel: String?
    var secondaryActionLabel: String?
    /// The primary action is the filled one on the countdown, where keeping the recording is the
    /// safe default. Every advisory or retained notice keeps a bordered single action.
    var primaryIsEmphasized: Bool = false
    /// The remaining Undo time shown beside the Undo action, such as "14 s left".
    var remainingLabel: String? = nil
    /// The final countdown second turns the title and strip amber.
    var isFinal: Bool = false
    /// How much of the timed stop strip is still left, from 0 to 1.
    var progressFraction: CGFloat = 1
    var showsClose: Bool = true
    /// The SF symbol or Phosphor name of the source glyph at the leading edge.
    var sourceIcon: String = "bubble.left"
}

// MARK: - 2. LOGIC
/// The pure rules of the three notices: countdown copy and singular second, the advisory copy,
/// the remaining Undo time, strip and close visibility and where focus goes when the notice
/// retires.
enum TranscriberCallNoticeLogic {
    /// The last seconds of the countdown that turn the title and strip amber.
    static let finalWarningSeconds = 3

    static let keepRecordingLabel = "Keep recording"
    static let stopNowLabel = "Stop now"
    static let stopRecordingLabel = "Stop recording"
    static let undoActionLabel = "Undo"

    static let signalLostTitle = "Meeting signal lost"
    static let signalLostMessage = "Recording continues even if this notice closes."
    static let transcriptInactivityTitle = "Is the meeting still happening?"
    static let countdownMessage = "The call ended. Keep recording to continue."
    static let undoTitle = "Meeting stopped"
    static let undoMessage = "Undo resumes this meeting."

    /// "Recording stops in 10 seconds" and the singular "Recording stops in 1 second".
    static func countdownTitle(remainingSeconds: Int) -> String {
        let value = max(0, remainingSeconds)
        return "Recording stops in \(value) \(value == 1 ? "second" : "seconds")"
    }

    /// What VoiceOver hears as the countdown ticks. The final second is singular too.
    static func countdownAnnouncement(remainingSeconds: Int) -> String {
        guard remainingSeconds > 0 else { return "Recording stops now." }
        return countdownTitle(remainingSeconds: remainingSeconds) + "."
    }

    /// The remaining Undo window near the Undo action: "14 s left" and the singular "1 s left".
    static func undoRemainingLabel(seconds: Int) -> String {
        let value = max(0, seconds)
        return "\(value) s left"
    }

    static func cardWidth(for kind: TranscriberCallNoticeKind) -> CGFloat {
        switch kind {
        case .countdown: return TranscriberCallNoticeMetrics.countdownCardWidth
        case .undo: return TranscriberCallNoticeMetrics.undoCardWidth
        case .advisory: return TranscriberCallNoticeMetrics.advisoryCardWidth
        }
    }

    /// Only the countdown notice carries the timed stop strip.
    static func showsTimedStrip(_ kind: TranscriberCallNoticeKind) -> Bool {
        kind == .countdown
    }

    /// Only the advisory and Undo notices may be closed. The countdown can only be answered.
    static func showsCloseControl(_ kind: TranscriberCallNoticeKind) -> Bool {
        kind != .countdown
    }

    /// Where keyboard focus goes when a notice retires: back to the control that had it, else the
    /// main window, so focus never lands on a recording action.
    enum FocusReturnTarget: Equatable, Sendable {
        case previousControl
        case mainWindow
        case none
    }

    static func focusReturnTarget(hasWindow: Bool, hasResponder: Bool) -> FocusReturnTarget {
        guard hasWindow else { return .none }
        return hasResponder ? .previousControl : .mainWindow
    }

    static func countdownModel(remainingSeconds: Int, totalSeconds: Int, showsClose: Bool = false) -> TranscriberCallNoticeModel {
        let total = max(1, totalSeconds)
        return TranscriberCallNoticeModel(
            kind: .countdown,
            title: countdownTitle(remainingSeconds: remainingSeconds),
            message: countdownMessage,
            primaryActionLabel: keepRecordingLabel,
            secondaryActionLabel: stopNowLabel,
            primaryIsEmphasized: true,
            isFinal: remainingSeconds > 0 && remainingSeconds <= finalWarningSeconds,
            progressFraction: CGFloat(min(max(remainingSeconds, 0), total)) / CGFloat(total),
            showsClose: showsClose
        )
    }

    static func advisoryModel(
        title: String = signalLostTitle,
        message: String = signalLostMessage,
        showsClose: Bool = true
    ) -> TranscriberCallNoticeModel {
        TranscriberCallNoticeModel(
            kind: .advisory,
            title: title,
            message: message,
            primaryActionLabel: stopRecordingLabel,
            secondaryActionLabel: nil,
            primaryIsEmphasized: false,
            showsClose: showsClose
        )
    }

    static func undoModel(remainingSeconds: Int) -> TranscriberCallNoticeModel {
        TranscriberCallNoticeModel(
            kind: .undo,
            title: undoTitle,
            message: undoMessage,
            primaryActionLabel: undoActionLabel,
            secondaryActionLabel: nil,
            primaryIsEmphasized: false,
            remainingLabel: undoRemainingLabel(seconds: remainingSeconds),
            showsClose: true
        )
    }
}

/// The geometry of the three call notice cards. The kind picks the card width through the logic
/// model, while every point size stays here beside the view that draws it.
enum TranscriberCallNoticeMetrics {
    static let cornerRadius: CGFloat = 12
    static let stripHeight: CGFloat = 3
    static let titleSize: CGFloat = 14
    static let messageSize: CGFloat = 12
    static let actionHeight: CGFloat = 28
    static let actionMinWidth: CGFloat = 112
    static let iconSize: CGFloat = 22
    static let countdownCardWidth: CGFloat = 344
    static let advisoryCardWidth: CGFloat = 416
    static let undoCardWidth: CGFloat = 344
    static let reservedTitleWidth: CGFloat = 214
}

// MARK: - 3. VIEW
/// The shared notice card. The action row always sits below the message so a button can never
/// cut off the explanation, and the advisory message wraps before it ever truncates.
struct TranscriberCallNotice: View {
    let model: TranscriberCallNoticeModel
    var onPrimary: (() -> Void)? = nil
    var onSecondary: (() -> Void)? = nil
    var onDismiss: (() -> Void)? = nil

    private var titleColor: Color {
        model.isFinal ? TranscriberTheme.warningText : TranscriberTheme.textPrimary
    }

    private var hasActions: Bool {
        model.primaryActionLabel != nil || model.secondaryActionLabel != nil
    }

    private var width: CGFloat {
        TranscriberCallNoticeLogic.cardWidth(for: model.kind)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: TranscriberTheme.fixed.spacing8) {
                TranscriberStoredIcon(symbol: model.sourceIcon, size: TranscriberCallNoticeMetrics.iconSize)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: TranscriberTheme.fixed.spacing2) {
                    Text(model.title)
                        .font(TranscriberTheme.fixed.font(size: TranscriberCallNoticeMetrics.titleSize, weight: .semibold))
                        .foregroundStyle(titleColor)
                        .frame(minWidth: TranscriberCallNoticeMetrics.reservedTitleWidth, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    Text(model.message)
                        .font(TranscriberTheme.fixed.font(size: TranscriberCallNoticeMetrics.messageSize))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Spacer(minLength: TranscriberTheme.fixed.spacing4)
                if model.showsClose {
                    Button {
                        onDismiss?()
                    } label: {
                        TranscriberIcon(.x, size: TranscriberTheme.fixed.glyphSmall)
                            .frame(width: TranscriberTheme.fixed.compactControlHeight,
                                   height: TranscriberTheme.fixed.compactControlHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.transcriber(.quiet, shape: .circle))
                    .accessibilityLabel("Close notice")
                    .help("Close notice")
                }
            }
            if hasActions {
                HStack(alignment: .center, spacing: TranscriberTheme.fixed.spacing8) {
                    Spacer(minLength: TranscriberTheme.fixed.spacing8)
                    if let remaining = model.remainingLabel {
                        Text(remaining)
                            .font(TranscriberTheme.fixed.font(size: TranscriberCallNoticeMetrics.messageSize))
                            .monospacedDigit()
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .accessibilityLabel(remaining)
                    }
                    if let secondary = model.secondaryActionLabel {
                        Button { onSecondary?() } label: {
                            Text(secondary)
                                .font(TranscriberTheme.fixed.font(size: TranscriberCallNoticeMetrics.messageSize, weight: .medium))
                                .frame(minWidth: TranscriberCallNoticeMetrics.actionMinWidth,
                                       minHeight: TranscriberCallNoticeMetrics.actionHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.transcriber(.secondary, size: .regular,
                                             shape: .rounded(TranscriberTheme.cornerMedium)))
                        .accessibilityLabel(secondary)
                    }
                    if let primary = model.primaryActionLabel {
                        Button { onPrimary?() } label: {
                            Text(primary)
                                .font(TranscriberTheme.fixed.font(size: TranscriberCallNoticeMetrics.messageSize, weight: .medium))
                                .frame(minWidth: TranscriberCallNoticeMetrics.actionMinWidth,
                                       minHeight: TranscriberCallNoticeMetrics.actionHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.transcriber(model.primaryIsEmphasized ? .primary : .secondary, size: .regular,
                                             shape: .rounded(TranscriberTheme.cornerMedium)))
                        .accessibilityLabel(primary)
                    }
                }
                .padding(.top, TranscriberTheme.fixed.spacing12)
            }
        }
        .padding(TranscriberTheme.fixed.spacing16)
        .frame(width: width, alignment: .leading)
        .background {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: TranscriberCallNoticeMetrics.cornerRadius)
                    .fill(TranscriberTheme.backgroundRaised)
                if TranscriberCallNoticeLogic.showsTimedStrip(model.kind) {
                    GeometryReader { proxy in
                        Rectangle()
                            .fill(model.isFinal ? TranscriberTheme.warningText : TranscriberTheme.info)
                            .frame(width: proxy.size.width * min(max(model.progressFraction, 0), 1),
                                   height: TranscriberCallNoticeMetrics.stripHeight)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: TranscriberCallNoticeMetrics.cornerRadius))
                    .allowsHitTesting(false)
                }
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberCallNoticeMetrics.cornerRadius)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .preferredColorScheme(.dark)
        .environment(\.transcriberZoomExempt, true)
    }
}
