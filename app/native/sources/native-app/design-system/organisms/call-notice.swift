// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Call Notice
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One raised card for every floating notice: the call-end countdown, the post-stop Undo notice,
// the advisory notices and the meeting prompt. It is one low row, two short lines at the left and
// the answers at the right, so it covers as little of the call as it can. The countdown is the only
// notice that carries the timed stop strip and the only one without a close control, so notice
// lifetime can never read as the same thing as an automatic stop.
import AppKit
import SwiftUI

// MARK: - 1. MODEL
/// What kind of call notice a card draws. The kind decides strip, close control and role colour.
enum TranscriberCallNoticeKind: Equatable, Sendable {
    case countdown
    case undo
    case advisory
    /// A meeting that starts or was detected, and the other questions that offer to act.
    case prompt
}

/// The word that opens a notice's second line, in the tone of what it reports.
struct TranscriberCallNoticeState: Equatable, Sendable {
    enum Tone: Equatable, Sendable {
        /// Something is on or starts: a meeting or the recording.
        case live
        /// A meeting that has not started yet.
        case upcoming
        /// The call is over and the recording is about to follow.
        case warning

        var ink: Color {
            switch self {
            case .live: return TranscriberTheme.recording
            case .upcoming: return TranscriberTheme.textSecondary
            case .warning: return TranscriberTheme.warningText
            }
        }
    }

    var word: String
    var tone: Tone
}

/// The copy and state one call notice draws. Pure values so the controller, the previews and
/// the tests all speak the same wording.
struct TranscriberCallNoticeModel: Equatable {
    var kind: TranscriberCallNoticeKind
    var title: String
    var message: String
    var state: TranscriberCallNoticeState? = nil
    var primaryActionLabel: String?
    var secondaryActionLabel: String?
    /// The primary action is the filled one on the countdown only, where keeping the recording is
    /// the safe default. Every other notice keeps neutral actions.
    var primaryIsEmphasized: Bool = false
    /// The remaining Undo time shown beside the Undo action, such as "14 s left".
    var remainingLabel: String? = nil
    /// The final countdown second turns the title and strip amber.
    var isFinal: Bool = false
    /// How much of the timed stop strip is still left, from 0 to 1.
    var progressFraction: CGFloat = 1
    var showsClose: Bool = true

    /// Keep recording stands last at the right in every notice that has it, also where it is the
    /// second answer, so a learned click never ends a recording.
    var drawsPrimaryFirst: Bool {
        secondaryActionLabel == TranscriberCallNoticeLogic.keepRecordingLabel
    }

    /// The coloured start of the second line, empty without a state.
    var lineLead: String { state?.word ?? "" }

    /// What follows the coloured word. A sentence that already begins with it keeps its own words,
    /// so the word is never said twice.
    var lineRest: String {
        guard let word = state?.word else { return message }
        if message.hasPrefix(word) { return String(message.dropFirst(word.count)) }
        return message.isEmpty ? "" : " · \(message)"
    }

    var line: String { lineLead + lineRest }
}

// MARK: - 2. LOGIC
/// The pure rules of the notices: countdown copy and singular second, the advisory copy, the words
/// of a meeting prompt, the remaining Undo time, strip and close visibility and where focus goes
/// when the notice retires.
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
    static let transcriptInactivityMessage = "no speech for a while"
    static let callEndedWhileRecordingTitle = "The call seems to have ended"
    static let callEndedWhileRecordingMessage = "Recording is still running."
    static let callEndedWhileRecordingDuration: TimeInterval = 30
    static let countdownMessage = "still recording"
    static let undoTitle = "Meeting stopped"
    static let undoMessage = "Undo resumes this meeting."

    static let recordingState = TranscriberCallNoticeState(word: "Recording", tone: .live)
    /// The call may be over while the recording runs on, which asks for a look and is no alarm.
    static let recordingOnState = TranscriberCallNoticeState(word: "Recording", tone: .warning)
    static let callEndedState = TranscriberCallNoticeState(word: "Call ended", tone: .warning)
    /// A call that was detected without a calendar time is on.
    static let detectedState = TranscriberCallNoticeState(word: "now", tone: .live)

    /// A start timer can fire a moment early, which still reads as now.
    static let startTolerance: TimeInterval = 1

    /// "in 2 min" before the start, "now" through the first minute, then "started 3 min ago".
    static func startState(start: Date, now: Date) -> TranscriberCallNoticeState {
        let remaining = start.timeIntervalSince(now)
        if remaining > startTolerance {
            return TranscriberCallNoticeState(word: "in \(Int(ceil(remaining / 60))) min", tone: .upcoming)
        }
        let elapsed = -remaining
        let word = elapsed < 60 ? "now" : "started \(Int(elapsed / 60)) min ago"
        return TranscriberCallNoticeState(word: word, tone: .live)
    }

    /// The time of a meeting in the form of Meeting now, or its start alone without a known end.
    static func timeLabel(start: Date, end: Date?) -> String {
        guard let end else { return start.formatted(date: .omitted, time: .shortened) }
        return MeetingNowLogic.timeRangeLabel(startDate: start, endDate: end)
    }

    /// What the prompt's button says for the armed action. A plain join names where it goes, and
    /// every action that records says so in its own words.
    static func joinLabel(armed: MeetingJoinDefaultAction, platform: MeetingPlatform?) -> String {
        guard armed == .joinOnly, let platform else { return armed.buttonLabel }
        switch platform {
        case .zoom: return "Join Zoom"
        case .googleMeet: return "Join Google Meet"
        case .teams: return "Join Teams"
        case .slack: return "Join Slack huddle"
        case .webex: return "Join Webex"
        case .facetime: return "Join FaceTime"
        }
    }

    /// The close control takes no room, so it shows only to whoever is at the card.
    static func drawsClose(pointerIsOver: Bool, keyboardIsIn: Bool) -> Bool {
        pointerIsOver || keyboardIsIn
    }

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
            state: callEndedState,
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
        state: TranscriberCallNoticeState? = recordingState,
        secondaryActionLabel: String? = nil,
        showsClose: Bool = true
    ) -> TranscriberCallNoticeModel {
        TranscriberCallNoticeModel(
            kind: .advisory,
            title: title,
            message: message,
            state: state,
            primaryActionLabel: stopRecordingLabel,
            secondaryActionLabel: secondaryActionLabel,
            primaryIsEmphasized: false,
            showsClose: showsClose
        )
    }

    /// The meeting prompt: its own words over the card of the notices.
    static func promptModel(
        title: String,
        message: String,
        state: TranscriberCallNoticeState? = nil,
        primaryActionLabel: String,
        secondaryActionLabel: String? = nil,
        showsClose: Bool = true
    ) -> TranscriberCallNoticeModel {
        TranscriberCallNoticeModel(
            kind: .prompt,
            title: title,
            message: message,
            state: state,
            primaryActionLabel: primaryActionLabel,
            secondaryActionLabel: secondaryActionLabel,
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

/// The geometry of the call notice cards. Every kind shares the card, so every point size stays
/// here beside the view that draws it. The word suggestion card reads the corner, inset, strip,
/// type, glyph and action sizes too.
enum TranscriberCallNoticeMetrics {
    static let cornerRadius: CGFloat = TranscriberMetrics.fixed.cornerLarge
    static let sideInset: CGFloat = TranscriberMetrics.fixed.spacing20
    static let verticalInset: CGFloat = TranscriberMetrics.fixed.spacing16
    static let stripHeight: CGFloat = 3
    static let titleSize: CGFloat = 14
    static let messageSize: CGFloat = 13
    static let actionHeight: CGFloat = 28
    static let actionMinWidth: CGFloat = 112
    static let iconSize: CGFloat = 22
    static let cardWidth: CGFloat = 512
    /// The least the words take beside the buttons. With less left for them, the buttons stand
    /// under the words.
    static let minimumWordsWidth: CGFloat = 160
    static let closeSize: CGFloat = 18
    /// Not zero, so the keyboard and VoiceOver still reach the close control while it is out of sight.
    static let hiddenCloseOpacity: Double = 0.001
    static let promptMenuWidth: CGFloat = 220
}

// MARK: - 3. VIEW
/// The shared notice card: the words at the left and the answers at the right, centred on one line.
/// Words that do not fit wrap, and only a row without room for them puts the buttons underneath.
struct TranscriberCallNotice: View {
    let model: TranscriberCallNoticeModel
    var onPrimary: (() -> Void)? = nil
    var onSecondary: (() -> Void)? = nil
    var onDismiss: (() -> Void)? = nil
    /// The meeting platform's own icon, drawn in the primary button.
    var image: NSImage? = nil
    var tintsImage = false
    /// The other ways to answer. With any, the primary action is a split button.
    var splitSections: [TranscriberActionSection] = []
    var splitSymbol: String? = nil
    var splitMenuTitle = ""
    var splitHelp: String? = nil
    /// Runs on a click on the words, for a prompt that opens from its body.
    var onBody: (() -> Void)? = nil
    /// True while the host sees the pointer over its panel.
    var pointerIsOver = false

    @State private var isHovered = false
    @FocusState private var cardHasKeyboard: Bool
    @FocusState private var closeHasKeyboard: Bool

    private var m: TranscriberMetrics { TranscriberTheme.fixed }
    private var isPrompt: Bool { model.kind == .prompt }

    private var titleColor: Color {
        model.isFinal ? TranscriberTheme.warningText : TranscriberTheme.textPrimary
    }

    private var hasActions: Bool {
        model.primaryActionLabel != nil || model.secondaryActionLabel != nil
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            oneRow
            stacked
        }
        .focused($cardHasKeyboard)
        .padding(.horizontal, TranscriberCallNoticeMetrics.sideInset)
        .padding(.vertical, TranscriberCallNoticeMetrics.verticalInset)
        .frame(width: TranscriberCallNoticeMetrics.cardWidth)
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
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: m.hairline)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .topTrailing) { closeControl }
        .onHover { isHovered = $0 }
        .preferredColorScheme(.dark)
        .environment(\.transcriberZoomExempt, true)
    }

    private var oneRow: some View {
        HStack(alignment: .center, spacing: m.spacing16) {
            clickable(words.frame(minWidth: TranscriberCallNoticeMetrics.minimumWordsWidth,
                                  idealWidth: TranscriberCallNoticeMetrics.minimumWordsWidth,
                                  maxWidth: .infinity, alignment: .leading))
            if hasActions { actions }
        }
        .frame(minHeight: m.largeControlHeight)
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: m.spacing12) {
            clickable(words.frame(maxWidth: .infinity, alignment: .leading))
            if hasActions {
                actions.frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func clickable(_ content: some View) -> some View {
        content
            .contentShape(Rectangle())
            .onTapGesture { onBody?() }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: m.spacing4) {
            Text(model.title)
                .font(m.font(size: TranscriberCallNoticeMetrics.titleSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(titleColor)
                // A meeting's name can be any length, so the prompt cuts it and keeps it in the help.
                .lineLimit(isPrompt ? 1 : nil)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
                .help(isPrompt ? model.title : "")
                .accessibilityAddTraits(.isHeader)
            secondLine
                .font(m.font(size: TranscriberCallNoticeMetrics.messageSize))
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var secondLine: Text {
        let rest = Text(model.lineRest).foregroundStyle(TranscriberTheme.textSecondary)
        guard let state = model.state else { return rest }
        return Text(model.lineLead).foregroundStyle(state.tone.ink) + rest
    }

    private var actions: some View {
        HStack(alignment: .center, spacing: m.spacing8) {
            if let remaining = model.remainingLabel {
                Text(remaining)
                    .font(m.font(size: TranscriberCallNoticeMetrics.messageSize))
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .accessibilityLabel(remaining)
            }
            if model.drawsPrimaryFirst {
                primaryButton
                secondaryButton
            } else {
                secondaryButton
                primaryButton
            }
        }
        .fixedSize()
    }

    @ViewBuilder private var secondaryButton: some View {
        if let secondary = model.secondaryActionLabel {
            plainButton(secondary, kind: .secondary) { onSecondary?() }
        }
    }

    @ViewBuilder private var primaryButton: some View {
        if let primary = model.primaryActionLabel {
            if isPrompt {
                TranscriberSplitButton(
                    title: primary, symbol: splitSymbol, sections: splitSections,
                    menuID: "meeting-prompt.alternatives", menuTitle: splitMenuTitle, help: splitHelp,
                    menuWidth: TranscriberCallNoticeMetrics.promptMenuWidth,
                    face: .neutral, size: .large, image: image, tintsImage: tintsImage
                ) { onPrimary?() }
            } else {
                plainButton(primary, kind: model.primaryIsEmphasized ? .primary : .secondary) { onPrimary?() }
            }
        }
    }

    private func plainButton(_ title: String, kind: TranscriberButtonStyle.Kind,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberButtonLabel(title, size: .large)
        }
        .buttonStyle(.transcriber(kind, size: .large))
        .accessibilityLabel(title)
    }

    /// Lies over the corner, so it takes no room and nothing moves when it appears.
    @ViewBuilder private var closeControl: some View {
        if model.showsClose {
            let isDrawn = TranscriberCallNoticeLogic.drawsClose(
                pointerIsOver: pointerIsOver || isHovered,
                keyboardIsIn: cardHasKeyboard || closeHasKeyboard)
            Button {
                onDismiss?()
            } label: {
                TranscriberIcon(.x, size: m.spacing12)
                    .frame(width: TranscriberCallNoticeMetrics.closeSize,
                           height: TranscriberCallNoticeMetrics.closeSize)
                    .contentShape(Circle())
            }
            .buttonStyle(.transcriber(.secondary, shape: .circle, usesDefaultHeight: false))
            .focused($closeHasKeyboard)
            .opacity(isDrawn ? 1 : TranscriberCallNoticeMetrics.hiddenCloseOpacity)
            .accessibilityLabel("Close notice")
            .help("Close notice")
            .padding(m.spacing2)
        }
    }
}
