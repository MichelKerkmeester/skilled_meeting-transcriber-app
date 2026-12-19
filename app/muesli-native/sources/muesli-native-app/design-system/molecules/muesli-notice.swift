// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Notice
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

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
        case info, success, failure, warning, progress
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
    }

    var style: Style = .info
    var presentation: Presentation = .panel
    var title: String? = nil
    let message: String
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
        case .bar:
            barNotice
        case .toast:
            toast
        case .panel:
            panel
        }
    }

    // MARK: - Shared parts

    /// The compact secondary button every notice layout offers for Retry or its action.
    @ViewBuilder
    private var actionButton: some View {
        if let actionTitle, let action {
            Button(action: action) {
                Text(actionTitle)
                    .font(MuesliTheme.font(size: 11, weight: .medium))
                    .padding(.horizontal, rem(9))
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
                    .font(MuesliTheme.font(size: 12))
                    .foregroundStyle(MuesliTheme.info)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, rem(9))
                    .padding(.vertical, rem(6))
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
                    .font(MuesliTheme.font(size: 12))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(MuesliTheme.successText)
            .padding(.horizontal, rem(9))
            .padding(.vertical, rem(6))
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
                VStack(alignment: .leading, spacing: rem(2)) {
                    if let title {
                        Text(title)
                            .font(MuesliTheme.font(size: 13, weight: .semibold))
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
        HStack(spacing: rem(8)) {
            if let symbol {
                MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(style == .failure || style == .warning ? MuesliTheme.warningText : MuesliTheme.textSecondary)
                    .accessibilityHidden(true)
            }
            titleText
                .font(MuesliTheme.font(size: 12))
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
        HStack(spacing: rem(8)) {
            Text(message)
                .font(MuesliTheme.font(size: 12))
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .accessibilityAddTraits(.updatesFrequently)
            if let actionTitle, let action {
                MuesliTextButton(actionTitle, font: MuesliTheme.captionMedium(), color: MuesliTheme.accentText, action: action)
            }
        }
    }

    // MARK: - Banner style

    private var banner: some View {
        HStack(spacing: MuesliTheme.spacing12) {
            ProgressView()
                .controlSize(MuesliTheme.controlSize(.small))
                .frame(width: rem(18), height: rem(18))
                .accessibilityLabel(title ?? "In progress")

            VStack(alignment: .leading, spacing: rem(2)) {
                if let title {
                    Text(title)
                        .font(MuesliTheme.font(size: 13, weight: .semibold))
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
                        .padding(.horizontal, rem(8))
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
