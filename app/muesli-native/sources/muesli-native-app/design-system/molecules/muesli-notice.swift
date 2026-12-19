// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Notice
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AIElementsSwift
import SwiftUI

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
        /// The raised reason card a blocked page shows with its one recovery action.
        case blocker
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
