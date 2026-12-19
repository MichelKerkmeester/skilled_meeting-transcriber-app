// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Pane Header
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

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
    let leading: Leading
    let accessory: Accessory

    init(title: String,
         subtitle: String? = nil,
         titleInk: Color = MuesliTheme.textPrimary,
         subtitleInk: Color = MuesliTheme.textTertiary,
         spacing: CGFloat = 10,
         titleBottomPadding: CGFloat = 2,
         style: Style = .pane,
         @ViewBuilder leading: () -> Leading,
         @ViewBuilder accessory: () -> Accessory) {
        self.title = title
        self.subtitle = subtitle
        self.titleInk = titleInk
        self.subtitleInk = subtitleInk
        self.spacing = spacing
        self.titleBottomPadding = titleBottomPadding
        self.style = style
        self.leading = leading()
        self.accessory = accessory()
    }

    @ViewBuilder
    var body: some View {
        if style == .setup {
            setupBody
        } else {
            paneBody
        }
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

    private var paneBody: some View {
        HStack(alignment: .center, spacing: rem(spacing)) {
            leading
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: rem(8)) {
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
                        .font(MuesliTheme.font(size: 12))
                        .foregroundStyle(subtitleInk)
                        .lineLimit(1)
                        .paneLineBox(12)
                }
            }
        }
    }
}

extension MuesliPaneHeader where Leading == EmptyView {
    init(title: String,
         subtitle: String? = nil,
         titleInk: Color = MuesliTheme.textPrimary,
         subtitleInk: Color = MuesliTheme.textTertiary,
         titleBottomPadding: CGFloat = 2,
         style: Style = .pane,
         @ViewBuilder accessory: () -> Accessory) {
        self.init(title: title, subtitle: subtitle, titleInk: titleInk, subtitleInk: subtitleInk,
                  titleBottomPadding: titleBottomPadding, style: style,
                  leading: { EmptyView() }, accessory: accessory)
    }
}

extension MuesliPaneHeader where Leading == EmptyView, Accessory == EmptyView {
    init(title: String,
         subtitle: String? = nil,
         titleInk: Color = MuesliTheme.textPrimary,
         subtitleInk: Color = MuesliTheme.textTertiary,
         titleBottomPadding: CGFloat = 2,
         style: Style = .pane) {
        self.init(title: title, subtitle: subtitle, titleInk: titleInk, subtitleInk: subtitleInk,
                  titleBottomPadding: titleBottomPadding, style: style,
                  leading: { EmptyView() }, accessory: { EmptyView() })
    }
}
