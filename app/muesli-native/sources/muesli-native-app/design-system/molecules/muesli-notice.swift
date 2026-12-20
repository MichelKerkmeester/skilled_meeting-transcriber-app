// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Notice
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AIElementsSwift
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
enum MuesliNoticeMetrics {
    static var titleSize: CGFloat { rem(15) }
    static var messageSize: CGFloat { rem(12) }
    static var actionSize: CGFloat { rem(13) }
    static var rowGap: CGFloat { rem(12) }
    static var textGap: CGFloat { MuesliTheme.spacing4 }
    static var actionGap: CGFloat { MuesliTheme.spacing6 }
    static var actionHeight: CGFloat { rem(28) }
    static var rowPadding: CGFloat { MuesliTheme.spacing20 }
    static var cardRadius: CGFloat { MuesliTheme.cornerMedium }
    static var glyphSize: CGFloat { MuesliTheme.glyphLarge }
}

/// One notice model for an inline update, error, success or progress state, for an action-bar
/// invitation and for an action-bar toast. Each style keeps its existing chrome, so the move from
/// the four notice views leaves every screen looking the same.
struct MuesliNotice: View {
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
                    .font(MuesliTheme.metadata())
                    .padding(.horizontal, MuesliTheme.spacing9)
                    .frame(minHeight: rem(22))
            }
            .buttonStyle(.muesli(.secondary))
            .fixedSize()
            .disabled(!actionIsEnabled)
        }
    }

    // MARK: - Panel styles

    @ViewBuilder
    private var panel: some View {
        switch style {
        case .failure:
            actionPanel(ink: MuesliTheme.destructiveText,
                        background: MuesliTheme.recording.opacity(MuesliTheme.destructiveTintRest),
                        stroke: MuesliTheme.recording.opacity(MuesliTheme.opacityLight))
        case .warning:
            actionPanel(ink: MuesliTheme.warningText,
                        background: MuesliTheme.warningText.opacity(MuesliTheme.warningTintRest),
                        stroke: MuesliTheme.warningBorder)
        case .info:
            if title != nil {
                infoCard
            } else {
                Text(message)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.info)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, MuesliTheme.spacing9)
                    .padding(.vertical, MuesliTheme.spacing6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(MuesliTheme.info.opacity(0.08), in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                    .overlay {
                        RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                            .strokeBorder(MuesliTheme.info.opacity(0.25), lineWidth: 1)
                    }
            }
        case .success:
            HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing8) {
                MuesliIcon(.checkCircle, size: MuesliTheme.glyphSmall, weight: .state)
                    .accessibilityHidden(true)
                Text(message)
                    .font(MuesliTheme.caption())
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(MuesliTheme.successText)
            .padding(.horizontal, MuesliTheme.spacing9)
            .padding(.vertical, MuesliTheme.spacing6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MuesliTheme.success.opacity(0.08), in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.success.opacity(0.25), lineWidth: 1)
            }
        case .progress:
            HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
                ProgressView()
                    .controlSize(MuesliTheme.controlSize(.small))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
                    if let title {
                        Text(title)
                            .font(MuesliTheme.calloutSemibold())
                            .foregroundStyle(MuesliTheme.textPrimary)
                    }
                    Text(message)
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .lineLimit(2)
                }
                Spacer(minLength: MuesliTheme.spacing8)
                actionButton
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MuesliTheme.spacing12)
            .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
            .overlay {
                RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
            }
        }
    }

    /// A titled info notice on the raised card: a leading info glyph, the title over the message
    /// and an optional trailing quiet action, for a standing first-run or next-step invitation.
    private var infoCard: some View {
        HStack(spacing: MuesliNoticeMetrics.rowGap) {
            MuesliIcon(.info, size: MuesliNoticeMetrics.glyphSize)
                .foregroundStyle(MuesliTheme.textSecondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: MuesliNoticeMetrics.textGap) {
                if let title {
                    Text(title)
                        .font(MuesliTheme.font(size: MuesliNoticeMetrics.titleSize, weight: .semibold))
                        .foregroundStyle(MuesliTheme.textPrimary)
                }
                if !message.isEmpty {
                    Text(message)
                        .font(MuesliTheme.font(size: MuesliNoticeMetrics.messageSize, weight: .medium))
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: MuesliNoticeMetrics.rowGap)
            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: MuesliNoticeMetrics.actionGap) {
                        Text(actionTitle)
                            .font(MuesliTheme.font(size: MuesliNoticeMetrics.actionSize, weight: .semibold))
                            .foregroundStyle(MuesliTheme.textPrimary)
                        MuesliIcon(.caretRight, size: MuesliTheme.glyphSmall)
                            .foregroundStyle(MuesliTheme.textSecondary)
                    }
                    .frame(minHeight: MuesliNoticeMetrics.actionHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.muesli(.quiet))
                .fixedSize()
                .disabled(!actionIsEnabled)
            }
        }
        .padding(MuesliNoticeMetrics.rowPadding)
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliNoticeMetrics.cardRadius))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliNoticeMetrics.cardRadius)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    /// A failure or warning notice with an optional title, message, Retry action and the
    /// warning tint and border roles. Retry repeats the failed operation without dismissing any
    /// standing context.
    private func actionPanel(ink: Color, background: Color, stroke: Color) -> some View {
        HStack(alignment: .top, spacing: MuesliTheme.spacing8) {
            MuesliIcon(.warning, size: MuesliTheme.glyphSmall, weight: .state)
                .foregroundStyle(ink)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
                if let title {
                    Text(title)
                        .font(MuesliTheme.captionMedium())
                        .foregroundStyle(MuesliTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(message)
                    .font(MuesliTheme.captionMedium())
                    .foregroundStyle(ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: MuesliTheme.spacing8)
            actionButton
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, MuesliTheme.spacing16)
        .padding(.vertical, MuesliTheme.spacing12)
        .background {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .fill(MuesliTheme.backgroundBase)
                .overlay {
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                        .fill(background)
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(stroke, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    // MARK: - Bar styles

    private var barNotice: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            if let symbol {
                MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(style == .failure || style == .warning ? MuesliTheme.warningText : MuesliTheme.textSecondary)
                    .accessibilityHidden(true)
            }
            titleText
                .font(MuesliTheme.caption())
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
            return Text(title + " ").foregroundStyle(MuesliTheme.textPrimary).fontWeight(.medium)
                + Text(message).foregroundStyle(MuesliTheme.textSecondary)
        }
        return Text(message).foregroundStyle(MuesliTheme.textSecondary)
    }

    private var toast: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Text(message)
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .accessibilityAddTraits(.updatesFrequently)
            if let actionTitle, let action {
                MuesliTextButton(actionTitle, font: MuesliTheme.captionMedium(), color: MuesliTheme.accentText, action: action)
            }
        }
    }

    // MARK: - Blocker style

    /// A blocked surface states the cause beside the one remedy that clears it, as a raised card
    /// the page centers under its title. The glyph and ink follow the notice style so meaning is
    /// never carried by hue alone.
    private var blocker: some View {
        HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
            MuesliIcon(blockerSymbol, size: MuesliTheme.glyphMedium)
                .foregroundStyle(blockerInk)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                if let title {
                    Text(title)
                        .font(MuesliTheme.callout().weight(.semibold))
                        .foregroundStyle(MuesliTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(message)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: MuesliTheme.spacing8)
            blockerAction
        }
        .padding(.vertical, rem(NoticeBlockerMetrics.verticalPadding))
        .padding(.horizontal, MuesliTheme.spacing16)
        .frame(width: rem(NoticeBlockerMetrics.width), alignment: .leading)
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }

    private var blockerSymbol: AIIconName {
        switch style {
        case .warning, .failure: return .warning
        case .success: return .checkCircle
        case .info, .progress: return .info
        }
    }

    private var blockerInk: Color {
        switch style {
        case .warning: return MuesliTheme.warningText
        case .failure: return MuesliTheme.destructiveText
        case .success: return MuesliTheme.successText
        case .info, .progress: return MuesliTheme.textSecondary
        }
    }

    @ViewBuilder
    private var blockerAction: some View {
        if let actionTitle, let action {
            Button(action: action) {
                HStack(spacing: MuesliTheme.spacing6) {
                    Text(actionTitle)
                        .font(MuesliTheme.caption().weight(.semibold))
                    MuesliIcon(.arrowRight, size: MuesliTheme.glyphSmall)
                }
                .padding(.horizontal, MuesliTheme.spacing12)
                .frame(minHeight: MuesliTheme.controlHeight)
            }
            .buttonStyle(.muesli(.primary))
            .fixedSize()
            .disabled(!actionIsEnabled)
        }
    }

    // MARK: - Banner style

    private var banner: some View {
        HStack(spacing: MuesliTheme.spacing12) {
            ProgressView()
                .controlSize(MuesliTheme.controlSize(.small))
                .frame(width: rem(18), height: rem(18))
                .accessibilityLabel(title ?? "In progress")

            VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
                if let title {
                    Text(title)
                        .font(MuesliTheme.calloutSemibold())
                        .foregroundStyle(MuesliTheme.textPrimary)
                }
                Text(message)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .lineLimit(2)
            }

            Spacer(minLength: MuesliTheme.spacing12)

            if let actionTitle, let action {
                Button(action: action) {
                    Label { Text(actionTitle) } icon: { MuesliIcon(.xCircle, size: MuesliTheme.glyphMedium) }
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .padding(.horizontal, MuesliTheme.spacing8)
                        .frame(minHeight: rem(28))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.muesli(.quiet))
                .disabled(!actionIsEnabled)
                .help(dismissHelp ?? actionTitle)
            }
        }
        .padding(MuesliTheme.spacing12)
        .background(MuesliTheme.backgroundRaised)
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge))
        .overlay(
            RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        )
    }

    // MARK: - Progress banner style

    private var progressBanner: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
                ProgressView()
                    .controlSize(MuesliTheme.controlSize(.small))
                    .tint(MuesliTheme.warningText)
                    .frame(width: rem(MeetingPageMetrics.processingSpinnerSize),
                           height: rem(MeetingPageMetrics.processingSpinnerSize))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: MuesliTheme.spacing2) {
                    if let title {
                        Text(title)
                            .font(MuesliTheme.font(size: MeetingPageMetrics.processingTitleSize, weight: .semibold))
                            .foregroundStyle(MuesliTheme.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                    }
                    Text(detail ?? message)
                        .font(MuesliTheme.font(size: MeetingPageMetrics.processingDetailSize, weight: .medium))
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: MuesliTheme.spacing12)
                if let actionTitle, let action {
                    Button(action: action) {
                        Text(actionTitle)
                            .font(MuesliTheme.font(size: MeetingPageMetrics.processingDetailSize, weight: .medium))
                            .foregroundStyle(MuesliTheme.textPrimary)
                            .padding(.horizontal, MuesliTheme.spacing12)
                            .frame(minHeight: rem(MeetingPageMetrics.processingActionHeight))
                    }
                    .buttonStyle(.muesli(.secondary, size: .regular))
                    .disabled(!actionIsEnabled)
                    .fixedSize()
                }
            }
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .padding(.top, MuesliTheme.spacing12)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(statusRows) { row in
                    progressStatusRow(row)
                }
            }
            .padding(.top, MuesliTheme.spacing4)
        }
        .padding(.horizontal, rem(MeetingPageMetrics.processingBannerPaddingX))
        .padding(.vertical, rem(MeetingPageMetrics.processingBannerPaddingY))
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }

    private func progressStatusRow(_ row: ProgressStatusRow) -> some View {
        HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
            statusGlyph(for: row.kind)
            Text(row.label)
                .font(MuesliTheme.font(size: MeetingPageMetrics.processingStatusSize, weight: .medium))
                .foregroundStyle(MuesliTheme.textPrimary)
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
            MuesliIcon(.check, size: MuesliTheme.glyphSmall, weight: .state)
                .foregroundStyle(MuesliTheme.successText)
        case .progress, .indeterminate:
            MuesliIcon(.waveform, size: MuesliTheme.glyphSmall, weight: .state)
                .foregroundStyle(MuesliTheme.warningText)
        case .waiting, .active:
            MuesliIcon(.clock, size: MuesliTheme.glyphSmall, weight: .line)
                .foregroundStyle(MuesliTheme.textTertiary)
        }
    }

    @ViewBuilder
    private func statusDetail(_ row: ProgressStatusRow) -> some View {
        switch row.kind {
        case .complete:
            Spacer(minLength: 0)
            Text(row.detail)
                .font(MuesliTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
        case .waiting:
            Spacer(minLength: 0)
            Text(row.detail)
                .font(MuesliTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textTertiary)
                .lineLimit(1)
        case .active:
            Spacer(minLength: 0)
            Text(row.detail)
                .font(MuesliTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .foregroundStyle(MuesliTheme.warningText)
                .lineLimit(1)
        case .progress:
            progressTrack(fraction: row.fraction ?? 0)
            Text(row.detail)
                .font(MuesliTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.warningText)
                .lineLimit(1)
                .fixedSize()
        case .indeterminate:
            ProgressView()
                .controlSize(MuesliTheme.controlSize(.small))
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            Text(row.detail)
                .font(MuesliTheme.font(size: MeetingPageMetrics.processingStatusLabelSize, weight: .medium))
                .foregroundStyle(MuesliTheme.warningText)
                .lineLimit(1)
        }
    }

    private func progressTrack(fraction: Double) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(MuesliTheme.surfacePrimary)
                Capsule()
                    .fill(MuesliTheme.warningText)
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
