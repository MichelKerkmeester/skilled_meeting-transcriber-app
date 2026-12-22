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

    static func recordingSaved(audioSeconds: TimeInterval) -> ProgressStatusRow {
        ProgressStatusRow(id: "recording", label: recordingSavedLabel,
                          detail: "\(clock(audioSeconds)) of audio", fraction: nil, kind: .complete)
    }

    static func transcription(processedSeconds: TimeInterval?, totalSeconds: TimeInterval) -> ProgressStatusRow {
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

/// The geometry of the titled info notice card at actual size.
enum TranscriberNoticeMetrics {
    static var titleSize: CGFloat { rem(15) }
    static var messageSize: CGFloat { rem(12) }
    static var actionSize: CGFloat { rem(13) }
    static var rowGap: CGFloat { rem(12) }
    static var textGap: CGFloat { TranscriberTheme.spacing4 }
    static var actionGap: CGFloat { TranscriberTheme.spacing6 }
    static var actionHeight: CGFloat { rem(28) }
    static var rowPadding: CGFloat { TranscriberTheme.spacing20 }
    static var cardRadius: CGFloat { TranscriberTheme.cornerMedium }
    static var glyphSize: CGFloat { TranscriberTheme.glyphLarge }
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
    }

    enum Presentation: Equatable {
        /// A tinted panel inside a pane or form.
        case panel
        /// One line inside the action bar with an optional dismiss.
        case bar
        /// The raised preparation card over a page.
        case banner
        /// One plain toast line inside the action bar.
        case toast
        /// The raised processing banner with a detail line, an action and honest status rows.
        case progressBanner
        /// The raised reason card a blocked page shows with its one recovery action.
        case blocker
    }

    var style: Style = .info
    var presentation: Presentation = .panel
    var title: String? = nil
    let message: String
    var detail: String? = nil
    var statusRows: [ProgressStatusRow] = []
    var symbol: String? = nil
    var actionTitle: String? = nil
    var actionIsEnabled = true
    var action: (() -> Void)? = nil
    var dismissHelp: String? = nil
    var onDismiss: (() -> Void)? = nil
    var help: String? = nil

    var body: some View {
        switch presentation {
        case .banner:
            banner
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
        }
    }

    // MARK: - Shared parts

    /// The compact secondary button every notice layout offers for Retry or its action.
    @ViewBuilder
    private var actionButton: some View {
        if let actionTitle, let action {
            Button(action: action) {
                Text(actionTitle)
                    .font(TranscriberTheme.metadata())
                    .padding(.horizontal, TranscriberTheme.spacing9)
                    .frame(minHeight: rem(22))
            }
            .buttonStyle(.transcriber(.secondary))
            .fixedSize()
            .disabled(!actionIsEnabled)
        }
    }

    // MARK: - Panel styles

    @ViewBuilder
    private var panel: some View {
        switch style {
        case .failure:
            actionPanel(ink: TranscriberTheme.destructiveText,
                        background: TranscriberTheme.recording.opacity(TranscriberTheme.destructiveTintRest),
                        stroke: TranscriberTheme.recording.opacity(TranscriberTheme.opacityLight))
        case .warning:
            actionPanel(ink: TranscriberTheme.warningText,
                        background: TranscriberTheme.warningText.opacity(TranscriberTheme.warningTintRest),
                        stroke: TranscriberTheme.warningBorder)
        case .info:
            if title != nil {
                infoCard
            } else {
                Text(message)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.info)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, TranscriberTheme.spacing9)
                    .padding(.vertical, TranscriberTheme.spacing6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TranscriberTheme.info.opacity(0.08), in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                    .overlay {
                        RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                            .strokeBorder(TranscriberTheme.info.opacity(0.25), lineWidth: 1)
                    }
            }
        case .success:
            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphSmall, weight: .state)
                    .accessibilityHidden(true)
                Text(message)
                    .font(TranscriberTheme.caption())
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(TranscriberTheme.successText)
            .padding(.horizontal, TranscriberTheme.spacing9)
            .padding(.vertical, TranscriberTheme.spacing6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TranscriberTheme.success.opacity(0.08), in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.success.opacity(0.25), lineWidth: 1)
            }
        case .progress:
            HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
                ProgressView()
                    .controlSize(TranscriberTheme.controlSize(.small))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    if let title {
                        Text(title)
                            .font(TranscriberTheme.calloutSemibold())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                    }
                    Text(message)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(2)
                }
                Spacer(minLength: TranscriberTheme.spacing8)
                actionButton
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(TranscriberTheme.spacing12)
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .overlay {
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
            }
        }
    }

    /// A titled info notice on the raised card: a leading info glyph, the title over the message
    /// and an optional trailing quiet action, for a standing first-run or next-step invitation.
    private var infoCard: some View {
        HStack(spacing: TranscriberNoticeMetrics.rowGap) {
            TranscriberIcon(.info, size: TranscriberNoticeMetrics.glyphSize)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: TranscriberNoticeMetrics.textGap) {
                if let title {
                    Text(title)
                        .font(TranscriberTheme.font(size: TranscriberNoticeMetrics.titleSize, weight: .semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                }
                if !message.isEmpty {
                    Text(message)
                        .font(TranscriberTheme.font(size: TranscriberNoticeMetrics.messageSize, weight: .medium))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: TranscriberNoticeMetrics.rowGap)
            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: TranscriberNoticeMetrics.actionGap) {
                        Text(actionTitle)
                            .font(TranscriberTheme.font(size: TranscriberNoticeMetrics.actionSize, weight: .semibold))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                        TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    .frame(minHeight: TranscriberNoticeMetrics.actionHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .fixedSize()
                .disabled(!actionIsEnabled)
            }
        }
        .padding(TranscriberNoticeMetrics.rowPadding)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberNoticeMetrics.cardRadius))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberNoticeMetrics.cardRadius)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    /// A failure or warning notice with an optional title, message, Retry action and the
    /// warning tint and border roles. Retry repeats the failed operation without dismissing any
    /// standing context.
    private func actionPanel(ink: Color, background: Color, stroke: Color) -> some View {
        HStack(alignment: .top, spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(.warning, size: TranscriberTheme.glyphSmall, weight: .state)
                .foregroundStyle(ink)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                if let title {
                    Text(title)
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(message)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: TranscriberTheme.spacing8)
            actionButton
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, TranscriberTheme.spacing16)
        .padding(.vertical, TranscriberTheme.spacing12)
        .background {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .fill(TranscriberTheme.backgroundBase)
                .overlay {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .fill(background)
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(stroke, lineWidth: 1)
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
        HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
            TranscriberIcon(blockerSymbol, size: TranscriberTheme.glyphMedium)
                .foregroundStyle(blockerInk)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                if let title {
                    Text(title)
                        .font(TranscriberTheme.callout().weight(.semibold))
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(message)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: TranscriberTheme.spacing8)
            blockerAction
        }
        .padding(.vertical, rem(NoticeBlockerMetrics.verticalPadding))
        .padding(.horizontal, TranscriberTheme.spacing16)
        .frame(width: rem(NoticeBlockerMetrics.width), alignment: .leading)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }

    private var blockerSymbol: TranscriberPhosphorName {
        switch style {
        case .warning, .failure: return .warning
        case .success: return .checkCircle
        case .info, .progress: return .info
        }
    }

    private var blockerInk: Color {
        switch style {
        case .warning: return TranscriberTheme.warningText
        case .failure: return TranscriberTheme.destructiveText
        case .success: return TranscriberTheme.successText
        case .info, .progress: return TranscriberTheme.textSecondary
        }
    }

    @ViewBuilder
    private var blockerAction: some View {
        if let actionTitle, let action {
            Button(action: action) {
                HStack(spacing: TranscriberTheme.spacing6) {
                    Text(actionTitle)
                        .font(TranscriberTheme.caption().weight(.semibold))
                    TranscriberIcon(.arrowRight, size: TranscriberTheme.glyphSmall)
                }
                .padding(.horizontal, TranscriberTheme.spacing12)
                .frame(minHeight: TranscriberTheme.controlHeight)
            }
            .buttonStyle(.transcriber(.primary))
            .fixedSize()
            .disabled(!actionIsEnabled)
        }
    }

    // MARK: - Banner style

    private var banner: some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            ProgressView()
                .controlSize(TranscriberTheme.controlSize(.small))
                .frame(width: rem(18), height: rem(18))
                .accessibilityLabel(title ?? "In progress")

            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                if let title {
                    Text(title)
                        .font(TranscriberTheme.calloutSemibold())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                }
                Text(message)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: TranscriberTheme.spacing12)

            if let actionTitle, let action {
                Button(action: action) {
                    Label { Text(actionTitle) } icon: { TranscriberIcon(.xCircle, size: TranscriberTheme.glyphMedium) }
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .padding(.horizontal, TranscriberTheme.spacing8)
                        .frame(minHeight: rem(28))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .disabled(!actionIsEnabled)
                .help(dismissHelp ?? actionTitle)
            }
        }
        .padding(TranscriberTheme.spacing12)
        .background(TranscriberTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
        )
    }

    // MARK: - Progress banner style

    private var progressBanner: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
                ProgressView()
                    .controlSize(TranscriberTheme.controlSize(.small))
                    .tint(TranscriberTheme.warningText)
                    .frame(width: rem(MeetingPageMetrics.processingSpinnerSize),
                           height: rem(MeetingPageMetrics.processingSpinnerSize))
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
                        Text(actionTitle)
                            .font(TranscriberTheme.font(size: MeetingPageMetrics.processingDetailSize, weight: .medium))
                            .foregroundStyle(TranscriberTheme.textPrimary)
                            .padding(.horizontal, TranscriberTheme.spacing12)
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
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerLarge)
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
            progressTrack(fraction: row.fraction ?? 0)
            Text(row.detail)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.warningText)
                .lineLimit(1)
                .fixedSize()
        case .indeterminate:
            ProgressView()
                .controlSize(TranscriberTheme.controlSize(.small))
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            Text(row.detail)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .foregroundStyle(TranscriberTheme.warningText)
                .lineLimit(1)
        }
    }

    private func progressTrack(fraction: Double) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(TranscriberTheme.surfacePrimary)
                Capsule()
                    .fill(TranscriberTheme.warningText)
                    .frame(width: proxy.size.width * CGFloat(min(max(fraction, 0), 1)))
            }
        }
        .frame(height: rem(MeetingPageMetrics.processingProgressTrackHeight))
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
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
