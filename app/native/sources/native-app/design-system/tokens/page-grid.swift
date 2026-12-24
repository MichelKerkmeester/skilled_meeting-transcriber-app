// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Page Grid
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The lines every page of the main window stands on, so the edge of the content does not move
/// from page to page. Every value is in plain points: pass it through `rem(_:)`, except in a pure
/// layout function that takes a zoom factor of its own.
enum TranscriberPageGrid {
    // MARK: - 1. ROWS UNDER THE WINDOW TITLE
    /// The page bar, always the first row, and the inset of its title.
    static let barHeight: CGFloat = 38
    static let barTitleInset: CGFloat = 12
    /// The path row, always the second row of a page that has a path.
    static let pathRowHeight: CGFloat = TranscriberBrowserMetrics.header
    static let actionsRowHeight: CGFloat = 36
    static let searchRowHeight: CGFloat = 48

    // MARK: - 2. EDGES AND GAPS
    /// The side margin of cards and forms, at every window width.
    static let gutter: CGFloat = 24
    /// A list page runs its plates closer to the edge, with the text on a line of its own.
    static let listPlateInset: CGFloat = 6
    static let listTextInset: CGFloat = 16
    /// The plates of a side list column, as Settings and Templates draw it, on both sides.
    static let sideListInset: CGFloat = 12
    /// The first content under the bar on a page of cards, and the gap between two cards.
    static let contentTop: CGFloat = 20
    static let cardGap: CGFloat = 16

    // MARK: - 3. COLUMNS
    static let readingColumn: CGFloat = MeetingPageMetrics.contentColumnWidth
    static let readingText: CGFloat = MeetingPageMetrics.readingMaxWidth
    static let formColumn: CGFloat = 784
    /// The widest list, table, chart or widget page, centred beyond it.
    static let wideColumn: CGFloat = 1240
    /// The least a main list keeps while other panes stand beside it.
    static let mainListMinimum: CGFloat = 400
    /// The preview pane: compact, regular, then a share of the pane above `previewGrowthStart`.
    static let previewCompact: CGFloat = TranscriberBrowserMetrics.compactPreview
    static let preview: CGFloat = TranscriberBrowserMetrics.preview
    static let previewMaximum: CGFloat = 520
    static let previewGrowthStart: CGFloat = 1243
    static let previewGrowth: CGFloat = 0.28

    // MARK: - 4. BREAKPOINTS
    /// One column below this page width. Insights and Templates change at `twoColumnBreakpoint`,
    /// the widget tiles at `widgetTilesBreakpoint`.
    static let narrowBreakpoint: CGFloat = 760
    static let twoColumnBreakpoint: CGFloat = 900
    static let widgetTilesBreakpoint: CGFloat = 528

    /// Whether a pane is under a breakpoint. `width` is the raw width of the pane, so the
    /// breakpoint grows with the zoom: at 150 percent a pane of 930 points is a pane of 620.
    static func isBelow(_ breakpoint: CGFloat, width: CGFloat,
                        factor: CGFloat = TranscriberTheme.zoom.factor) -> Bool {
        width < breakpoint * factor
    }
}
