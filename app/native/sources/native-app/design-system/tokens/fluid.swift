// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Fluid Lengths
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The Swift form of CSS clamp() for page lengths: gutters, gaps between columns and cards,
// column and side panel widths and the number of cards in a line. The width is that of the page
// container, never of the screen. A page length never sizes text, controls, rows or glyphs: those
// keep their ladder steps, and the whole ladder follows the main window through the fluid scale in
// `zoom.swift`, which `factor` already holds, so a length here is never scaled by it again.
import SwiftUI

/// A length that takes a share of the container width between two limits. The limits and the
/// share are read in unzoomed points and the result is scaled once, as a rem based stylesheet
/// compares a breakpoint.
struct TranscriberFluidLength: Equatable {
    let minimum: CGFloat
    /// The share of the container width the preferred value takes.
    let share: CGFloat
    let maximum: CGFloat

    /// CSS `clamp(minimum, preferred, maximum)`. The minimum wins when the limits cross.
    static func clamp(_ minimum: CGFloat, _ preferred: CGFloat, _ maximum: CGFloat) -> CGFloat {
        max(minimum, min(preferred, maximum))
    }

    /// The length on screen for a container of `width` points at `factor`, stepped to a whole
    /// point. A width that is not measured yet takes the maximum, the size of the wide page.
    /// The result is scaled already, so never wrap it in `rem(_:)`.
    func points(width: CGFloat, factor: CGFloat = TranscriberTheme.zoom.factor) -> CGFloat {
        let unzoomed = width > 0 ? Self.clamp(minimum, width / factor * share, maximum) : maximum
        return (unzoomed * factor).rounded()
    }

    /// How many columns of at least `column` unzoomed points fit beside each other, `gap`
    /// apart, between one and `limit`. An unmeasured width takes the limit.
    static func columns(width: CGFloat, column: CGFloat, gap: CGFloat, limit: Int,
                        factor: CGFloat = TranscriberTheme.zoom.factor) -> Int {
        guard width > 0 else { return max(limit, 1) }
        let fitting = ((width / factor + gap) / (column + gap)).rounded(.down)
        return Int(clamp(1, fitting, CGFloat(limit)))
    }

    // MARK: - Roles

    /// The side margin of a page of cards or a form: 16 up to a page of 400, 24 from 600.
    static let pageGutter = TranscriberFluidLength(minimum: 16, share: 0.04, maximum: 24)
    /// The gap between two cards: 12 up to a page of 444, 16 from 593.
    static let cardGap = TranscriberFluidLength(minimum: 12, share: 0.027, maximum: 16)
    /// The gap between two columns of a page: 16 up to a page of 533, 24 from 800.
    static let columnGap = TranscriberFluidLength(minimum: 16, share: 0.03, maximum: 24)
    /// A side column of places or names beside the main list.
    static let sideColumn = TranscriberFluidLength(minimum: TranscriberBrowserMetrics.tightPlaces, share: 0.25,
                                                   maximum: TranscriberBrowserMetrics.places)
    /// A preview, rail or inspector beside the page.
    static let sidePanel = TranscriberFluidLength(minimum: TranscriberBrowserMetrics.compactPreview, share: 0.3,
                                                  maximum: TranscriberBrowserMetrics.preview)
}

private struct TranscriberPageWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

extension EnvironmentValues {
    /// The width of the enclosing page container in points on screen, or zero outside one.
    var transcriberPageWidth: CGFloat {
        get { self[TranscriberPageWidthKey.self] }
        set { self[TranscriberPageWidthKey.self] = newValue }
    }
}

/// Publishes the container's width to its content. The container takes the whole width it is
/// offered before it is measured, so the lengths inside it cannot feed the measure back, and the
/// value changes only when the width crosses a whole point.
private struct TranscriberPageWidthReader: ViewModifier {
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .environment(\.transcriberPageWidth, width)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.width.rounded(.down) } action: { width = $0 }
    }
}

/// The page gutter on both sides of a row, read from the width its page publishes.
private struct TranscriberPageGutterPadding: ViewModifier {
    @Environment(\.transcriberPageWidth) private var pageWidth

    func body(content: Content) -> some View {
        content.padding(.horizontal, TranscriberFluidLength.pageGutter.points(width: pageWidth))
    }
}

extension View {
    /// Keeps a row on the page's side margins. Outside a page that publishes its width the row
    /// takes the margin of a wide page.
    func transcriberPageGutter() -> some View {
        modifier(TranscriberPageGutterPadding())
    }

    /// Marks the page container whose width `TranscriberFluidLength` reads. Put it outside the
    /// page's own gutters.
    func transcriberPageContainer() -> some View {
        modifier(TranscriberPageWidthReader())
    }
}
