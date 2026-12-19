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

/// The shared metrics of a full-width page header, drawn by the empty library pages as one row
/// with a leading icon, the pane title, an optional trailing control or status chip and a hairline.
enum MuesliPaneHeaderMetrics {
    static let pageHeight: CGFloat = 55
    static let pageInset: CGFloat = 24
}

/// The top of a detail pane or a full-width page: an optional leading view, the title over an
/// optional subtitle, an optional accessory beside the title and an optional trailing control or
/// status chip. A full-width page header carries the fixed 55 point height, the page inset and a
/// bottom hairline, so every empty library page shares one header. The title reads the shared
/// `paneTitle` role, so two panes cannot drift apart. The spacing details stay parameters so an
/// existing pane keeps its rhythm.
struct MuesliPaneHeader<Leading: View, Accessory: View>: View {
    let title: String
    var subtitle: String? = nil
    var titleInk: Color = MuesliTheme.textPrimary
    var subtitleInk: Color = MuesliTheme.textTertiary
    /// The horizontal gap between the leading view and the title block, in unzoomed points.
    var spacing: CGFloat = 10
    /// The gap between the title line and the subtitle, in unzoomed points.
    var titleBottomPadding: CGFloat = 2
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

    init(title: String,
         subtitle: String? = nil,
         titleInk: Color = MuesliTheme.textPrimary,
         subtitleInk: Color = MuesliTheme.textTertiary,
         spacing: CGFloat = 10,
         titleBottomPadding: CGFloat = 2,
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
            if let trailing {
                Spacer(minLength: MuesliTheme.spacing8)
                trailing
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
         fixedHeight: CGFloat? = nil,
         horizontalInset: CGFloat = 0,
         showsBottomHairline: Bool = false,
         combinesAccessibility: Bool = true,
         trailing: AnyView? = nil,
         @ViewBuilder accessory: () -> Accessory) {
        self.init(title: title, subtitle: subtitle, titleInk: titleInk, subtitleInk: subtitleInk,
                  titleBottomPadding: titleBottomPadding, fixedHeight: fixedHeight,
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
         fixedHeight: CGFloat? = nil,
         horizontalInset: CGFloat = 0,
         showsBottomHairline: Bool = false,
         combinesAccessibility: Bool = true,
         trailing: AnyView? = nil) {
        self.init(title: title, subtitle: subtitle, titleInk: titleInk, subtitleInk: subtitleInk,
                  titleBottomPadding: titleBottomPadding, fixedHeight: fixedHeight,
                  horizontalInset: horizontalInset, showsBottomHairline: showsBottomHairline,
                  combinesAccessibility: combinesAccessibility, trailing: trailing,
                  leading: { EmptyView() }, accessory: { EmptyView() })
    }
}
