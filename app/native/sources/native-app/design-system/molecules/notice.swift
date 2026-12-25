// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Notice
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI

// MARK: - PROGRESS STATUS ROW

/// One status line of the processing progress banner. The factories hold the honest progress
/// rule: the transcription row shows a fraction and a count only when the local engine reported
/// processed audio seconds, and otherwise draws an indeterminate indicator with no made-up count.
struct ProgressStatusRow: Equatable, Identifiable {
    enum Kind: Equatable {
        case complete
        case progress
        case indeterminate
        case waiting
        case active
    }

    enum SummaryState: Equatable {
        case queued
        case summarizing
        case done
        case failed
    }

    let id: String
    let label: String
    let detail: String
    var fraction: Double? = nil
    var kind: Kind = .waiting

    static let processingTitle = "Processing on this Mac"
    static let processingDetail = "Keep editing your notes or return to Meetings. Processing continues in the background."
    static let backToMeetingsTitle = "Back to meetings"
    static let recordingSavedLabel = "Recording saved"
    static let transcriptionLabel = "Transcription"
    static let summaryLabel = "Summary"
    static let waitingForTranscript = "Waiting for transcript"
    static let queuedSummary = "Queued"
    static let summarizingSummary = "Summarizing"
    static let doneSummary = "Done"
    static let failedSummary = "Summary failed"
    static let indeterminateTranscription = "Transcribing"
    static let doneTranscription = "Done"

    static func clock(_ seconds: TimeInterval) -> String {
        // Stored and engine doubles reach this unvalidated, and the Int conversion traps on a
        // non-finite or out-of-range value, so an unusable input reads as zero rather than
        // crashing the processing page.
        guard seconds.isFinite, seconds >= 0, seconds < Double(Int.max) else { return "00:00" }
        let total = Int(seconds.rounded())
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }

    /// Reads the length as the date line above the card does, so one page never states it twice in
    /// two forms. The clock stays for the running transcription, which counts toward a total.
    static func recordingSaved(audioSeconds: TimeInterval) -> ProgressStatusRow {
        // The formatter converts to Int, which traps on the values `clock` guards against.
        let isUsable = audioSeconds.isFinite && audioSeconds >= 0 && audioSeconds < Double(Int.max)
        let length = isUsable ? MeetingsListFormatting.recordingLength(audioSeconds) : nil
        return ProgressStatusRow(id: "recording", label: recordingSavedLabel,
                                 detail: "\(length ?? "0s") of audio", fraction: nil, kind: .complete)
    }

    /// `isDone` wins over the seconds: a finished transcription says so with a green check.
    static func transcription(processedSeconds: TimeInterval?, totalSeconds: TimeInterval,
                              isDone: Bool = false) -> ProgressStatusRow {
        if isDone {
            return ProgressStatusRow(id: "transcription", label: transcriptionLabel,
                                     detail: doneTranscription, fraction: nil, kind: .complete)
        }
        if let processedSeconds, totalSeconds > 0, totalSeconds.isFinite, processedSeconds.isFinite, processedSeconds >= 0 {
            let clamped = min(processedSeconds, totalSeconds)
            return ProgressStatusRow(
                id: "transcription", label: transcriptionLabel,
                detail: "\(clock(clamped)) of \(clock(totalSeconds)) transcribed",
                fraction: clamped / totalSeconds, kind: .progress
            )
        }
        return ProgressStatusRow(id: "transcription", label: transcriptionLabel,
                                 detail: indeterminateTranscription, fraction: nil, kind: .indeterminate)
    }

    static func summary(transcriptExists: Bool, state: SummaryState) -> ProgressStatusRow {
        guard transcriptExists else {
            return ProgressStatusRow(id: "summary", label: summaryLabel,
                                     detail: waitingForTranscript, fraction: nil, kind: .waiting)
        }
        switch state {
        case .queued:
            return ProgressStatusRow(id: "summary", label: summaryLabel, detail: queuedSummary,
                                     fraction: nil, kind: .waiting)
        case .summarizing:
            return ProgressStatusRow(id: "summary", label: summaryLabel, detail: summarizingSummary,
                                     fraction: nil, kind: .active)
        case .done:
            return ProgressStatusRow(id: "summary", label: summaryLabel, detail: doneSummary,
                                     fraction: nil, kind: .complete)
        case .failed:
            return ProgressStatusRow(id: "summary", label: summaryLabel, detail: failedSummary,
                                     fraction: nil, kind: .active)
        }
    }
}

/// The geometry of the outcome card. A `static var` is already scaled by the window zoom.
enum TranscriberNoticeMetrics {
    static var rowGap: CGFloat { TranscriberTheme.spacing12 }
    static var actionHeight: CGFloat { TranscriberTheme.controlHeight }
    static var glyphSize: CGFloat { TranscriberTheme.glyphLarge }
    /// The narrowest the words of a panel may stand beside its button, in points at 100 percent.
    static let panelWordsMinimum: CGFloat = 200
    /// The box the preparation banner's spinner turns in.
    static let bannerSpinnerBox: CGFloat = 18
}

/// The message rule of a notice: one word draws on a single line and shortens with an ellipsis
/// at the edge, as a menu row shortens its title, so a long word never splits into letters
/// across lines and never leaves a fragment alone on a line.
enum TranscriberNoticeMessageLogic {
    /// Whether the message is a single word, with no whitespace to wrap at.
    static func isSingleWord(_ message: String) -> Bool {
        !message.isEmpty && message.allSatisfy { !$0.isWhitespace }
    }
}

/// One notice model for an inline update, error, success or progress state, for an action-bar
/// invitation and for an action-bar toast. Each style keeps its existing chrome, so the move from
/// the four notice views leaves every screen looking the same.
struct TranscriberNotice: View {
    enum Style: Equatable {
        case info
        case success
        case failure
        case warning
        case progress
        /// A question that asks for a choice reports no state, so no hue inks it: the raised
        /// fill, the surfaceBorder edge, a primary title and a secondary message.
        case neutral
    }

    enum Presentation: Equatable {
        /// A tinted panel inside a pane or form.
        case panel
        /// One line inside the action bar with an optional dismiss.
        case bar
        /// The raised preparation card over a page.
        case banner
        /// The raised result card over a list: what just happened and the one button that answers it,
        /// Undo after a success or Try again after a failure.
        case outcome
        /// One plain toast line inside the action bar.
        case toast
        /// The raised processing banner with a detail line, an action and honest status rows.
        case progressBanner
        /// The raised reason card a blocked page shows with its one recovery action.
        case blocker
        /// The panel's tint in a column too narrow for it: the glyph and the whole message, wrapped.
        case compact
    }

    var style: Style = .info
    var presentation: Presentation = .panel
    var title: String? = nil
    let message: String
    var detail: String? = nil
    var statusRows: [ProgressStatusRow] = []
    var symbol: String? = nil
    /// A mark other than the style's own, for a panel or outcome card that keeps its style's inks
    /// and needs a warning's shape.
    var glyph: TranscriberPhosphorName? = nil
    var actionTitle: String? = nil
    var actionIsEnabled = true
    var action: (() -> Void)? = nil
    /// A second way on, for a failure or warning panel. Both buttons then stand under the text.
    var secondaryActionTitle: String? = nil
    var secondaryAction: (() -> Void)? = nil
    var dismissHelp: String? = nil
    var onDismiss: (() -> Void)? = nil
    var help: String? = nil
    /// True turns a panel's inks around: the title names the fault in the tone's ink and the
    /// message, which says what to do, reads in the primary ink.
    var titleTakesInk = false
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    var body: some View {
        switch presentation {
        case .banner:
            banner
        case .outcome:
            outcome
        case .progressBanner:
            progressBanner
        case .bar:
            barNotice
        case .toast:
            toast
        case .panel:
            panel
        case .blocker:
            blocker
        case .compact:
            compact
        }
    }

    // MARK: - Shared parts

    /// The compact secondary button every notice layout offers for Retry or its action.
    @ViewBuilder
    private var actionButton: some View {
        if let actionTitle, let action { button(actionTitle, action: action) }
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberButtonLabel(title, size: .regular)
        }
        // The shared regular button: 28 points high at the 6 point corner.
        .buttonStyle(.transcriber(.secondary, shape: .rounded(m.cornerSmall)))
        .fixedSize()
        .disabled(!actionIsEnabled)
    }

    /// The message text of a notice. One word has no whitespace to wrap at, so it draws on a
    /// single line and shortens with an ellipsis at the edge, as a menu row shortens its title,
    /// with the full word in the tooltip. Several words keep the wrapping or the line limit of
    /// their presentation.
    @ViewBuilder
    private func messageText(font: Font, ink: Color, lineLimit: Int? = nil) -> some View {
        if TranscriberNoticeMessageLogic.isSingleWord(message) {
            Text(message)
                .font(font)
                .foregroundStyle(ink)
                .lineLimit(1)
                .truncationMode(.tail)
                .help(message)
        } else if let lineLimit {
            Text(message)
                .font(font)
                .foregroundStyle(ink)
                .lineLimit(lineLimit)
        } else {
            Text(message)
                .font(font)
                .foregroundStyle(ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Panel styles

    /// The tone a panel takes from its style. Progress and neutral have none: one reports work
    /// and the other asks a question, and neither reports a status.
    static func panelTone(_ style: Style) -> TranscriberStatusTone? {
        switch style {
        case .info: return .info
        case .success: return .success
        case .warning: return .warning
        case .failure: return .destructive
        case .progress, .neutral: return nil
        }
    }

    static func panelGlyph(_ style: Style) -> TranscriberPhosphorName {
        switch style {
        case .info, .progress, .neutral: return .info
        case .success: return .checkCircle
        case .warning, .failure: return .warning
        }
    }

    /// The tone the outcome card inks its glyph and reason with. Info reports no state there, the
    /// card only says what just happened, so it keeps the plain inks.
    static func outcomeTone(_ style: Style) -> TranscriberStatusTone? {
        style == .info ? nil : panelTone(style)
    }

    /// One layout for every panel: the glyph on the first text line, the title over the message
    /// and its detail, and one action at the right end of that line. The words wrap before the
    /// button moves. It goes under them only where the words would fall under `panelWordsMinimum`.
    /// Only ink, tint and border differ by style. A second action puts both buttons under the text.
    /// A panel on a floating surface reads the fixed lengths.
    @ViewBuilder
    private var panel: some View {
        if actionTitle != nil, action != nil, !hasSecondAction {
            panelCard(
                ViewThatFits(in: .horizontal) {
                    panelRow(actionTrails: true)
                    panelRow(actionTrails: false)
                })
        } else {
            panelCard(panelRow(actionTrails: false))
        }
    }

    /// The first baseline aligns a one-line message with its button.
    private func panelRow(actionTrails: Bool) -> some View {
        let tone = Self.panelTone(style)
        return HStack(alignment: .firstTextBaseline, spacing: m.spacing8) {
            panelLeading(ink: tone?.ink ?? TranscriberTheme.textSecondary)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - m.spacing3 }
            if actionTrails {
                // The ideal width is the least the words may take, so the row fits wherever that
                // much is free, and the column then grows into all the room the button leaves.
                panelWords(tone: tone, holdsActions: false)
                    .frame(minWidth: m.rem(TranscriberNoticeMetrics.panelWordsMinimum),
                           idealWidth: m.rem(TranscriberNoticeMetrics.panelWordsMinimum),
                           maxWidth: .infinity, alignment: .leading)
                actionButton
            } else {
                panelWords(tone: tone, holdsActions: true)
                Spacer(minLength: m.spacing8)
            }
            if let onDismiss {
                ActivityNoticeCloseButton(help: dismissHelp ?? "Dismiss", action: onDismiss)
                    // The hit target is taller than a text line. Without this it would push the words
                    // down, and the card would be deeper above them than below.
                    .padding(.vertical, -m.spacing6)
                    // The mark stands on the middle of the first line, where the leading glyph stands.
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + m.spacing4 }
            }
        }
    }

    private func panelWords(tone: TranscriberStatusTone?, holdsActions: Bool) -> some View {
        VStack(alignment: .leading, spacing: m.spacing2) {
            if let title {
                Text(title)
                    .font(m.captionSemibold())
                    .foregroundStyle(titleTakesInk ? tone?.ink ?? TranscriberTheme.textPrimary : TranscriberTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !message.isEmpty {
                messageText(font: m.caption(),
                            ink: titleTakesInk ? TranscriberTheme.textPrimary : tone?.ink ?? TranscriberTheme.textSecondary)
            }
            if let detail {
                Text(detail)
                    .font(m.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if holdsActions {
                if !hasSecondAction, actionTitle != nil, action != nil {
                    actionButton
                        .padding(.top, m.spacing6)
                }
                if let secondaryActionTitle, let secondaryAction {
                    HStack(spacing: m.spacing8) {
                        actionButton
                        button(secondaryActionTitle, action: secondaryAction)
                    }
                    .padding(.top, m.spacing6)
                }
            }
        }
    }

    private var hasSecondAction: Bool { secondaryActionTitle != nil && secondaryAction != nil }

    private func panelCard(_ content: some View) -> some View {
        let tone = Self.panelTone(style)
        let shape = RoundedRectangle(cornerRadius: m.cornerPanel)
        return content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(m.spacing12)
            .background {
                // Opaque under the tint, so a panel over a floating surface keeps its contrast.
                shape.fill(tone == nil ? TranscriberTheme.backgroundRaised : TranscriberTheme.backgroundBase)
                if let tone {
                    shape.fill(tone.fill)
                }
            }
            .overlay {
                shape.strokeBorder(tone?.border ?? TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
    }

    @ViewBuilder
    private func panelLeading(ink: Color) -> some View {
        if style == .progress {
            ProgressView()
                .transcriberSpinner()
                .accessibilityHidden(true)
        } else {
            Group {
                if let symbol {
                    TranscriberStoredIcon(symbol: symbol, size: m.glyphSmall)
                } else {
                    TranscriberIcon(glyph ?? Self.panelGlyph(style), size: m.glyphSmall, weight: .state)
                }
            }
            .foregroundStyle(ink)
            .accessibilityHidden(true)
        }
    }

    // MARK: - Compact style

    private var compact: some View {
        HStack(alignment: .top, spacing: m.spacing6) {
            TranscriberIcon(blockerSymbol, size: m.glyphSmall, weight: .state)
                .accessibilityHidden(true)
            messageText(font: m.metadata(), ink: blockerInk)
            Spacer(minLength: 0)
        }
        .foregroundStyle(blockerInk)
        .padding(m.spacing8)
        .background(Self.panelTone(style)?.fill ?? TranscriberTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: m.cornerPanel))
        .overlay {
            RoundedRectangle(cornerRadius: m.cornerPanel)
                .strokeBorder(Self.panelTone(style)?.border ?? TranscriberTheme.surfaceBorder,
                              lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Bar styles

    private var barNotice: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            if let symbol {
                TranscriberStoredIcon(symbol: symbol, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(style == .failure || style == .warning ? TranscriberTheme.warningText : TranscriberTheme.textSecondary)
                    .accessibilityHidden(true)
            }
            titleText
                .font(TranscriberTheme.caption())
                .lineLimit(1)
                .truncationMode(.tail)
                .help(help ?? "")
            actionButton
            if let onDismiss {
                ActivityNoticeCloseButton(help: dismissHelp ?? "Dismiss", action: onDismiss)
            }
        }
        .modifier(NoticeCombineAccessibility(combine: symbol != nil && onDismiss == nil && actionTitle == nil))
    }

    private var titleText: Text {
        if let title {
            return Text(title + " ").foregroundStyle(TranscriberTheme.textPrimary).fontWeight(.medium)
                + Text(message).foregroundStyle(TranscriberTheme.textSecondary)
        }
        return Text(message).foregroundStyle(TranscriberTheme.textSecondary)
    }

    private var toast: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Text(message)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .accessibilityAddTraits(.updatesFrequently)
            if let actionTitle, let action {
                TranscriberTextButton(actionTitle, font: TranscriberTheme.captionMedium(), color: TranscriberTheme.accentText, action: action)
            }
        }
    }

    // MARK: - Blocker style

    /// A blocked surface states the cause beside the one remedy that clears it, as a raised card
    /// the page centers under its title. The glyph and ink follow the notice style so meaning is
    /// never carried by hue alone.
    private var blocker: some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            TranscriberIcon(blockerSymbol, size: TranscriberTheme.glyphMedium)
                .foregroundStyle(blockerInk)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + TranscriberTheme.spacing4 }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                if let title {
                    Text(title)
                        .font(TranscriberTheme.callout().weight(.semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                messageText(font: TranscriberTheme.caption(), ink: TranscriberTheme.textSecondary)
            }
            Spacer(minLength: TranscriberTheme.spacing8)
            blockerAction
        }
        .padding(.vertical, rem(NoticeBlockerMetrics.verticalPadding))
        .padding(.horizontal, TranscriberTheme.spacing16)
        .frame(width: rem(NoticeBlockerMetrics.width), alignment: .leading)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }

    private var blockerSymbol: TranscriberPhosphorName {
        switch style {
        case .warning, .failure: return .warning
        case .success: return .checkCircle
        case .info, .progress, .neutral: return .info
        }
    }

    private var blockerInk: Color {
        switch style {
        case .warning: return TranscriberTheme.warningText
        case .failure: return TranscriberTheme.destructiveText
        case .success: return TranscriberTheme.successText
        case .info, .progress, .neutral: return TranscriberTheme.textSecondary
        }
    }

    @ViewBuilder
    private var blockerAction: some View {
        if let actionTitle, let action {
            Button(action: action) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    Text(actionTitle)
                        .font(TranscriberTheme.captionMedium())
                    TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall)
                }
                .padding(.horizontal, TranscriberTheme.spacing10)
                .frame(minHeight: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.primary))
            .fixedSize()
            .disabled(!actionIsEnabled)
        }
    }

    // MARK: - Banner style

    /// The spinner and Cancel stand on the first text line, not on the middle of both lines.
    private var banner: some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            ProgressView()
                .transcriberSpinner()
                .frame(width: rem(TranscriberNoticeMetrics.bannerSpinnerBox),
                       height: rem(TranscriberNoticeMetrics.bannerSpinnerBox))
                // The spinner has no text of its own: its middle stands where a glyph's would.
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + TranscriberTheme.spacing4 }
                .accessibilityLabel(title ?? "In progress")

            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                if let title {
                    Text(title)
                        .font(TranscriberTheme.calloutSemibold())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                }
                messageText(font: TranscriberTheme.caption(), ink: TranscriberTheme.textSecondary, lineLimit: 2)
            }

            Spacer(minLength: TranscriberTheme.spacing12)

            if let actionTitle, let action {
                Button(action: action) {
                    TranscriberButtonLabel(actionTitle, size: .regular, leading: .xCircle)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                }
                // One action size in the whole notice family: the regular one.
                .buttonStyle(.transcriber(.quiet, size: .regular, shape: .rounded(TranscriberTheme.cornerSmall)))
                .fixedSize()
                .disabled(!actionIsEnabled)
                .help(dismissHelp ?? actionTitle)
            }
        }
        .padding(TranscriberTheme.spacing12)
        .background(TranscriberTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
        )
    }

    // MARK: - Outcome style

    private var outcome: some View {
        let tone = Self.outcomeTone(style)
        return HStack(alignment: .firstTextBaseline, spacing: TranscriberNoticeMetrics.rowGap) {
            TranscriberIcon(glyph ?? Self.panelGlyph(style), size: TranscriberNoticeMetrics.glyphSize)
                .foregroundStyle(tone?.ink ?? TranscriberTheme.textPrimary)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + TranscriberTheme.spacing4 }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                if let title {
                    Text(title)
                        .font(TranscriberTheme.calloutSemibold())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .lineLimit(1)
                }
                messageText(font: TranscriberTheme.caption(), ink: tone?.ink ?? TranscriberTheme.textSecondary, lineLimit: 2)
            }
            .help(help ?? "")
            Spacer(minLength: TranscriberNoticeMetrics.rowGap)
            if let actionTitle, let action {
                Button(action: action) {
                    TranscriberButtonLabel(actionTitle, size: .regular)
                        .frame(minHeight: TranscriberNoticeMetrics.actionHeight)
                }
                .buttonStyle(.transcriber(.secondary))
                .fixedSize()
                .disabled(!actionIsEnabled)
            }
            if let onDismiss {
                ActivityNoticeCloseButton(help: dismissHelp ?? "Dismiss", action: onDismiss)
                    // The panel's mark: a hit target taller than a line must not push the words down.
                    .padding(.vertical, -TranscriberTheme.spacing6)
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + TranscriberTheme.spacing4 }
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing12)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Progress banner style

    private var progressBanner: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
                ProgressView()
                    .transcriberSpinner()
                    .tint(TranscriberTheme.warningText)
                    .frame(width: rem(MeetingPageMetrics.processingSpinnerSize),
                           height: rem(MeetingPageMetrics.processingSpinnerSize))
                    // As in the preparation banner, the spinner's middle stands where a glyph's would.
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + TranscriberTheme.spacing4 }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    if let title {
                        Text(title)
                            .font(TranscriberTheme.font(size: MeetingPageMetrics.processingTitleSize, weight: .semibold))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                    }
                    Text(detail ?? message)
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.processingDetailSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: TranscriberTheme.spacing12)
                if let actionTitle, let action {
                    Button(action: action) {
                        TranscriberButtonLabel(actionTitle, size: .regular)
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .frame(minHeight: rem(MeetingPageMetrics.processingActionHeight))
                    }
                    .buttonStyle(.transcriber(.secondary, size: .regular))
                    .disabled(!actionIsEnabled)
                    .fixedSize()
                }
            }
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .padding(.top, TranscriberTheme.spacing12)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(statusRows) { row in
                    progressStatusRow(row)
                }
            }
            .padding(.top, TranscriberTheme.spacing4)
        }
        .padding(.horizontal, rem(MeetingPageMetrics.processingBannerPaddingX))
        .padding(.vertical, rem(MeetingPageMetrics.processingBannerPaddingY))
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }

    private func progressStatusRow(_ row: ProgressStatusRow) -> some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
            statusGlyph(for: row.kind)
            Text(row.label)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.processingStatusSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .frame(width: rem(MeetingPageMetrics.processingLabelColumnWidth), alignment: .leading)
            statusDetail(row)
        }
        .frame(minHeight: rem(MeetingPageMetrics.processingStatusRowHeight))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func statusGlyph(for kind: ProgressStatusRow.Kind) -> some View {
        switch kind {
        case .complete:
            TranscriberIcon(.check, size: TranscriberTheme.glyphSmall, weight: .state)
                .foregroundStyle(TranscriberTheme.successText)
        case .progress, .indeterminate:
            TranscriberIcon(.waveform, size: TranscriberTheme.glyphSmall, weight: .state)
                .foregroundStyle(TranscriberTheme.warningText)
        case .waiting, .active:
            TranscriberIcon(.clock, size: TranscriberTheme.glyphSmall, weight: .line)
                .foregroundStyle(TranscriberTheme.textTertiary)
        }
    }

    @ViewBuilder
    private func statusDetail(_ row: ProgressStatusRow) -> some View {
        switch row.kind {
        case .complete:
            Spacer(minLength: 0)
            Text(row.detail)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
        case .waiting:
            Spacer(minLength: 0)
            Text(row.detail)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textTertiary)
                .lineLimit(1)
        case .active:
            Spacer(minLength: 0)
            Text(row.detail)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.warningText)
                .lineLimit(1)
        case .progress:
            TranscriberProgressBar(fraction: row.fraction ?? 0, tint: TranscriberTheme.warningText)
                .accessibilityHidden(true)
            Text(row.detail)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.warningText)
                .lineLimit(1)
                .fixedSize()
        case .indeterminate:
            Spacer(minLength: 0)
            Text(row.detail)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.warningText)
                .lineLimit(1)
        }
    }
}

private enum NoticeBlockerMetrics {
    static let width: CGFloat = 472
    static let verticalPadding: CGFloat = 14
}

private struct NoticeCombineAccessibility: ViewModifier {
    let combine: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if combine {
            content.accessibilityElement(children: .combine)
        } else {
            content
        }
    }
}
