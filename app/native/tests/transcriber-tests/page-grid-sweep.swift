// ───────────────────────────────────────────────────────────────
// MODULE: Page Grid Sweep
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CoreGraphics
@testable import TranscriberApp

/// Runs the pure layout function of one page over every window width, so a fault between two
/// pictures is found as well. Each page calls it from its own suite.
enum PageGridSweep {
    /// The window widths, from the smallest window the app allows to a large display.
    static let windows: [CGFloat] = Array(stride(from: 520, through: 2560, by: 4))
    static let factors: [CGFloat] = [1, 1.5, 2]
    /// Rounding of a width to whole points is no fault.
    private static let tolerance: CGFloat = 1

    /// What a page does with one window, in points as drawn, so already scaled by the zoom.
    struct Layout {
        /// The side margin of a page of cards or forms, or nil for a page with a margin of its own.
        /// Held to the fluid page gutter, `TranscriberFluidLength.pageGutter` at the same width.
        var gutter: CGFloat?
        /// The main list or the content column.
        var list: CGFloat
        /// The panes that stand beside it. Leave out a pane the page hides.
        var others: [CGFloat]
    }

    /// The faults of a page, empty when it keeps the grid. `breakpoints` are the window widths,
    /// in plain points, where the page changes its shape and its list may become narrower.
    static func findings(page: String, breakpoints: [CGFloat],
                         layout: (_ window: CGFloat, _ factor: CGFloat) -> Layout) -> [String] {
        var findings: [String] = []
        for factor in factors {
            var previous: (window: CGFloat, list: CGFloat)?
            for window in windows {
                let result = layout(window, factor)
                let place = "\(page) at \(Int(window)), zoom \(factor)"
                if ([result.list, result.gutter ?? 0] + result.others).contains(where: { !$0.isFinite || $0 < 0 }) {
                    findings.append("\(place): a negative width")
                }
                if let gutter = result.gutter,
                   abs(gutter - TranscriberFluidLength.pageGutter.points(width: window, factor: factor)) > tolerance {
                    findings.append("\(place): gutter \(gutter)")
                }
                if !result.others.isEmpty, result.list < TranscriberPageGrid.mainListMinimum * factor - tolerance {
                    findings.append("\(place): list \(result.list) beside other panes")
                }
                if let previous, result.list < previous.list - tolerance {
                    let crossed = breakpoints.contains { previous.window < $0 * factor && window >= $0 * factor }
                    if !crossed { findings.append("\(place): list \(result.list) is narrower than \(previous.list)") }
                }
                previous = (window, result.list)
            }
        }
        return findings
    }
}
