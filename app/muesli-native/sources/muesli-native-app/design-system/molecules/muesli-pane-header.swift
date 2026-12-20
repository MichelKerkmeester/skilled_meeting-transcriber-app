// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Pane Header
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AIElementsSwift
import SwiftUI

// MARK: - PANE HEADER METRICS
/// The geometry of the breadcrumb header form at actual size.
enum MuesliPaneHeaderMetrics {
    static var barHeight: CGFloat { rem(55) }
    static var horizontalPadding: CGFloat { rem(20) }
    static var gap: CGFloat { rem(12) }
    static var crumbGap: CGFloat { rem(6) }
    static var crumbSize: CGFloat { rem(12) }
    static var currentCrumbSize: CGFloat { rem(13) }
    static var separatorSize: CGFloat { rem(11) }
    static var historyButtonSize: CGFloat { rem(28) }
    static var historyIconSize: CGFloat { MuesliTheme.glyphSmall }
    static let pageHeight: CGFloat = 55
    static let pageInset: CGFloat = 24
}

/// One step of a pane header's breadcrumb trail, such as the origin list or the open page.
struct MuesliPaneCrumb: Equatable {
    let title: String
    let symbol: AIIconName
    let isCurrentPage: Bool

    init(title: String, symbol: AIIconName, isCurrentPage: Bool = false) {
        self.title = title
        self.symbol = symbol
        self.isCurrentPage = isCurrentPage
    }
}

/// The line box of a pane header: every line sets at 1.55 times its font size, so a pane title
/// and its subtitle sit on the approved People and Models rhythm.
extension View {
    func paneLineBox(_ fontSize: CGFloat) -> some View {
        frame(minHeight: rem(fontSize * 1.55))
    }
}

/// The top of a detail pane: an optional leading view, the title over an optional subtitle and an
/// optional accessory beside the title. The title reads the shared `paneTitle` role, so two panes
/// cannot drift apart. The spacing details stay parameters so an existing pane keeps its rhythm.
enum MuesliPaneHeaderSetupMetrics {
    static let titleSize: CGFloat = 24
    static let titleLineHeight: CGFloat = 30
    static let titleTracking: CGFloat = -0.6
    static let subtitleSize: CGFloat = 14
    static let subtitleLineHeight: CGFloat = 20
    static let subtitleSpacing: CGFloat = 8
}

struct MuesliPaneHeader<Leading: View, Accessory: View>: View {
    enum Style: Equatable {
        case pane, setup
    }

    let title: String
    var subtitle: String? = nil
    var titleInk: Color = MuesliTheme.textPrimary
    var subtitleInk: Color = MuesliTheme.textTertiary
    /// The horizontal gap between the leading view and the title block, in unzoomed points.
    var spacing: CGFloat = 10
    /// The gap between the title line and the subtitle, in unzoomed points.
    var titleBottomPadding: CGFloat = 2
    var style: Style = .pane
    /// The fixed height of a full-width page header, or nil for a pane's natural height.
    var fixedHeight: CGFloat? = nil
    /// The horizontal inset of a full-width page header from the page edges, in unzoomed points.
    var horizontalInset: CGFloat = 0
    /// Whether a full-width page header draws the list hairline along its bottom edge.
    var showsBottomHairline: Bool = false
    /// Whether a full-width page header reads as one element or keeps its trailing control
    /// separately focusable.
    var combinesAccessibility: Bool = true
    /// The trailing control or status chip of a full-width page header, at the far end of the row.
    var trailing: AnyView? = nil
    let leading: Leading
    let accessory: Accessory
    /// When set, the header draws the shared breadcrumb form: history buttons, the crumb trail
    /// and the trailing accessory on one bar above a hairline.
    var crumbs: [MuesliPaneCrumb]? = nil
    var canGoBack = false
    var canGoForward = false
    var onBack: () -> Void = {}
    var onForward: () -> Void = {}

    init(title: String,
         subtitle: String? = nil,
         titleInk: Color = MuesliTheme.textPrimary,
         subtitleInk: Color = MuesliTheme.textTertiary,
         spacing: CGFloat = 10,
         titleBottomPadding: CGFloat = 2,
         style: Style = .pane,
         fixedHeight: CGFloat? = nil,
         horizontalInset: CGFloat = 0,
         showsBottomHairline: Bool = false,
         combinesAccessibility: Bool = true,
         trailing: AnyView? = nil,
         @ViewBuilder leading: () -> Leading,
         @ViewBuilder accessory: () -> Accessory) {
        self.title = title
        self.subtitle = subtitle
        self.titleInk = titleInk
        self.subtitleInk = subtitleInk
        self.spacing = spacing
        self.titleBottomPadding = titleBottomPadding
        self.style = style
        self.fixedHeight = fixedHeight
        self.horizontalInset = horizontalInset
        self.showsBottomHairline = showsBottomHairline
        self.combinesAccessibility = combinesAccessibility
        self.trailing = trailing
        self.leading = leading()
        self.accessory = accessory()
    }

    @ViewBuilder
    var body: some View {
        if let crumbs {
            breadcrumbBar(crumbs)
        } else if style == .setup {
            setupBody
        } else {
            paneBody
        }
    }

    private func breadcrumbBar(_ crumbs: [MuesliPaneCrumb]) -> some View {
        HStack(spacing: MuesliPaneHeaderMetrics.gap) {
            historyButton(symbol: .caretLeft, label: "Back", enabled: canGoBack, action: onBack)
            historyButton(symbol: .caretRight, label: "Forward", enabled: canGoForward, action: onForward)
            HStack(spacing: MuesliPaneHeaderMetrics.crumbGap) {
                ForEach(Array(crumbs.enumerated()), id: \.offset) { index, crumb in
                    HStack(spacing: MuesliPaneHeaderMetrics.crumbGap) {
                        MuesliIcon(crumb.symbol, size: MuesliPaneHeaderMetrics.historyIconSize)
                            .foregroundStyle(MuesliTheme.textSecondary)
                        Text(crumb.title)
                            .font(MuesliTheme.font(size: crumb.isCurrentPage ? MuesliPaneHeaderMetrics.currentCrumbSize : MuesliPaneHeaderMetrics.crumbSize,
                                                  weight: crumb.isCurrentPage ? .semibold : .medium))
                            .foregroundStyle(crumb.isCurrentPage ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                            .lineLimit(1)
                        if index < crumbs.count - 1 {
                            MuesliIcon(.caretRight, size: MuesliPaneHeaderMetrics.separatorSize)
                                .foregroundStyle(MuesliTheme.textTertiary)
                        }
                    }
                }
            }
            Spacer(minLength: MuesliTheme.spacing8)
            accessory
        }
        .padding(.horizontal, MuesliPaneHeaderMetrics.horizontalPadding)
        .frame(height: MuesliPaneHeaderMetrics.barHeight)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
    }

    private func historyButton(symbol: AIIconName, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            MuesliIcon(symbol, size: MuesliPaneHeaderMetrics.historyIconSize)
                .foregroundStyle(enabled ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
                .frame(width: MuesliPaneHeaderMetrics.historyButtonSize, height: MuesliPaneHeaderMetrics.historyButtonSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private var setupBody: some View {
        HStack(alignment: .top, spacing: rem(spacing)) {
            leading
            VStack(alignment: .leading, spacing: rem(MuesliPaneHeaderSetupMetrics.subtitleSpacing)) {
                Text(title)
                    .font(MuesliTheme.font(size: MuesliPaneHeaderSetupMetrics.titleSize, weight: .semibold))
                    .tracking(rem(MuesliPaneHeaderSetupMetrics.titleTracking))
                    .foregroundStyle(titleInk)
                    .frame(minHeight: rem(MuesliPaneHeaderSetupMetrics.titleLineHeight), alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(MuesliTheme.font(size: MuesliPaneHeaderSetupMetrics.subtitleSize))
                        .foregroundStyle(subtitleInk)
                        .frame(minHeight: rem(MuesliPaneHeaderSetupMetrics.subtitleLineHeight), alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder
    private var paneBody: some View {
        if let fixedHeight {
            row
                .padding(.horizontal, rem(horizontalInset))
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: rem(fixedHeight))
                .overlay(alignment: .bottom) {
                    if showsBottomHairline {
                        Rectangle().fill(MuesliTheme.listHairline).frame(height: MuesliTheme.hairline)
                            .allowsHitTesting(false)
                    }
                }
                .accessibilityElement(children: combinesAccessibility ? .combine : .contain)
                .accessibilityAddTraits(.isHeader)
        } else {
            row
        }
    }

    private var row: some View {
        HStack(alignment: .center, spacing: rem(spacing)) {
            leading
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: MuesliTheme.spacing8) {
                    Text(title)
                        .font(MuesliTheme.paneTitle())
                        .foregroundStyle(titleInk)
                        .lineLimit(2)
                        .paneLineBox(15)
                        .accessibilityAddTraits(.isHeader)
                    accessory
                }
                .padding(.bottom, rem(titleBottomPadding))
                if let subtitle {
                    Text(subtitle)
                        .font(MuesliTheme.caption())
                        .foregroundStyle(subtitleInk)
                        .lineLimit(1)
                        .paneLineBox(12)
                }
            }
            if let trailing {
                Spacer(minLength: MuesliTheme.spacing8)
                trailing
            }
        }
    }
}

extension MuesliPaneHeader where Leading == EmptyView {
    /// The shared breadcrumb header form: back and forward history, the crumb trail from the
    /// originating list to the open page, and trailing accessories such as period and save controls.
    init(crumbs: [MuesliPaneCrumb],
         canGoBack: Bool = true,
         canGoForward: Bool = false,
         onBack: @escaping () -> Void = {},
         onForward: @escaping () -> Void = {},
         @ViewBuilder accessory: () -> Accessory) {
        self.init(title: crumbs.last?.title ?? "", subtitle: nil, leading: { EmptyView() }, accessory: accessory)
        self.crumbs = crumbs
        self.canGoBack = canGoBack
        self.canGoForward = canGoForward
        self.onBack = onBack
        self.onForward = onForward
    }

    init(title: String,
         subtitle: String? = nil,
         titleInk: Color = MuesliTheme.textPrimary,
         subtitleInk: Color = MuesliTheme.textTertiary,
         titleBottomPadding: CGFloat = 2,
         style: Style = .pane,
         fixedHeight: CGFloat? = nil,
         horizontalInset: CGFloat = 0,
         showsBottomHairline: Bool = false,
         combinesAccessibility: Bool = true,
         trailing: AnyView? = nil,
         @ViewBuilder accessory: () -> Accessory) {
        self.init(title: title, subtitle: subtitle, titleInk: titleInk, subtitleInk: subtitleInk,
                  titleBottomPadding: titleBottomPadding, style: style, fixedHeight: fixedHeight,
                  horizontalInset: horizontalInset, showsBottomHairline: showsBottomHairline,
                  combinesAccessibility: combinesAccessibility, trailing: trailing,
                  leading: { EmptyView() }, accessory: accessory)
    }
}

extension MuesliPaneHeader where Leading == EmptyView, Accessory == EmptyView {
    init(title: String,
         subtitle: String? = nil,
         titleInk: Color = MuesliTheme.textPrimary,
         subtitleInk: Color = MuesliTheme.textTertiary,
         titleBottomPadding: CGFloat = 2,
         style: Style = .pane,
         fixedHeight: CGFloat? = nil,
         horizontalInset: CGFloat = 0,
         showsBottomHairline: Bool = false,
         combinesAccessibility: Bool = true,
         trailing: AnyView? = nil) {
        self.init(title: title, subtitle: subtitle, titleInk: titleInk, subtitleInk: subtitleInk,
                  titleBottomPadding: titleBottomPadding, style: style, fixedHeight: fixedHeight,
                  horizontalInset: horizontalInset, showsBottomHairline: showsBottomHairline,
                  combinesAccessibility: combinesAccessibility, trailing: trailing,
                  leading: { EmptyView() }, accessory: { EmptyView() })
    }
}
