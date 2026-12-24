// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Zoom
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import Foundation
import Observation
import SwiftUI

// MARK: - 2. ZOOM STEP
/// The fixed zoom ladder of the main window, in percent.
enum TranscriberZoomStep: Int, CaseIterable, Comparable {
    case percent67 = 67, percent75 = 75, percent80 = 80, percent90 = 90, percent100 = 100
    case percent110 = 110, percent125 = 125, percent150 = 150, percent175 = 175, percent200 = 200

    static let actualSize = TranscriberZoomStep.percent100

    /// 100 / 100 is exactly 1.0 in binary floating point, so `size * factor == size` bit for bit
    /// at actual size. Never round a factor: rounding would move 1.25 or 2.5 point literals.
    var factor: CGFloat { CGFloat(rawValue) / 100 }
    var larger: TranscriberZoomStep? { Self.allCases.first { $0 > self } }
    var smaller: TranscriberZoomStep? { Self.allCases.last { $0 < self } }

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

// MARK: - 3. FLUID SCALE
/// What the main window's width adds on top of the operator's zoom step, as a stylesheet lets its
/// root font size follow the viewport so that every rem length grows or shrinks together. Widths are
/// the window's content width in points on screen, and the curve is read in percent.
enum TranscriberFluidScale {
    /// At this width and below, the narrow scale holds.
    static let narrowWidth: CGFloat = 1000
    /// From this width up to `baseEndWidth` the app draws as designed.
    static let baseStartWidth: CGFloat = 1440
    static let baseEndWidth: CGFloat = 1920
    /// At this width and above, the wide scale holds.
    static let wideWidth: CGFloat = 5120

    static let narrowPercent: CGFloat = 90
    static let basePercent: CGFloat = 100
    static let widePercent: CGFloat = 112

    /// The scale moves in these steps, so a live resize does not lay the app out at every point.
    static let percentStep: CGFloat = 2
    /// How far past a border between two steps the width has to go before the scale follows, so a
    /// window resting on a border does not flicker.
    static let hysteresisWidth: CGFloat = 8

    /// The smallest text the window's width alone may produce.
    static let textFloor: CGFloat = 11

    /// The point size on screen of text that is `points` at actual size, drawn at `factor` where
    /// the operator's step alone would give `stepFactor`. The width never takes text under the
    /// floor: it then stays at the floor, or at the step's size when that is lower already.
    static func textSize(_ points: CGFloat, factor: CGFloat, stepFactor: CGFloat) -> CGFloat {
        max(points * factor, min(textFloor, points * stepFactor))
    }

    /// The exact curve before it is stepped: flat, a straight line, flat, a straight line, flat.
    static func percent(atWidth width: CGFloat) -> CGFloat {
        func line(from start: CGFloat, to end: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
            low + (high - low) * ((width - start) / (end - start))
        }
        if width <= narrowWidth { return narrowPercent }
        if width < baseStartWidth {
            return line(from: narrowWidth, to: baseStartWidth, narrowPercent, basePercent)
        }
        if width <= baseEndWidth { return basePercent }
        if width < wideWidth {
            return line(from: baseEndWidth, to: wideWidth, basePercent, widePercent)
        }
        return widePercent
    }

    /// The scale for a window of `width` points: the nearest step of the curve. With the scale in
    /// use passed as `current`, it stays until the width has gone `hysteresisWidth` past a border.
    /// A width that is not measured keeps what there is.
    static func scale(width: CGFloat, current: CGFloat? = nil) -> CGFloat {
        guard width > 0 else { return current ?? 1 }
        func stepped(_ width: CGFloat) -> CGFloat {
            (percent(atWidth: width) / percentStep).rounded() * percentStep
        }
        guard let current else { return stepped(width) / 100 }
        let held = (current * 100).rounded()
        return min(max(held, stepped(width - hysteresisWidth)), stepped(width + hysteresisWidth)) / 100
    }
}

// MARK: - 4. ZOOM MODEL
/// Local presentation only, like the sidebar order: kept in UserDefaults, never in config.json.
/// Mutated on the main thread by the View menu and the main window. Not main-actor isolated, so the
/// nonisolated theme functions can read it, the same as `TranscriberThemeAppearance`.
@Observable
final class TranscriberZoom {
    static let preferenceKey = "dashboard.zoom.v1"
    /// Posted after a step change, with the model as the object. SwiftUI follows the observable
    /// step by itself; AppKit windows that size themselves from the zoom listen for this.
    static let didChangeNotification = Notification.Name("TranscriberZoomDidChange")

    private(set) var step: TranscriberZoomStep
    /// The share the main window's width adds. Never stored and never shown: the menu, the
    /// preference and the zoom commands speak of the operator's `step` alone. While a live resize
    /// holds the scale, this stays at the value the drag started with.
    private(set) var scale: CGFloat = 1
    /// The scale the width curve has reached. It follows every width report, held or not, so a
    /// drag ends on exactly the scale the same reports would have published one by one.
    @ObservationIgnored private var trackedScale: CGFloat = 1
    /// True between `liveResizeBegan()` and `liveResizeEnded()`, while the window is dragged.
    @ObservationIgnored private var holdsScaleForLiveResize = false
    /// Off until the app turns it on at launch, so a test or a picture that opens a window stays
    /// at scale 1 unless it sets one.
    @ObservationIgnored var followsWindowWidth = false
    /// The first width takes its step straight from the curve, only later ones hold on to it.
    @ObservationIgnored private var hasWindowWidth = false
    @ObservationIgnored private let defaults: UserDefaults
    /// How often the scale reached the tree. A measurement reads it, nothing in the app does.
    /// A release build counts nothing.
    @ObservationIgnored private(set) var publicationCount = 0
    /// Off unless a measurement turns it on. Every rem length reads `factor`, so the count stands
    /// for the view bodies a published scale re-runs. Written on the main thread only, which is
    /// where a measurement reads it. A release build counts nothing.
    nonisolated(unsafe) static var countsFactorReads = false
    nonisolated(unsafe) static var factorReadCount = 0

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        step = Self.stored(in: defaults)
    }

    /// A missing or non-numeric value reads as 0, and an unknown value is not on the ladder,
    /// so each of them opens at actual size.
    private static func stored(in defaults: UserDefaults) -> TranscriberZoomStep {
        TranscriberZoomStep(rawValue: defaults.integer(forKey: preferenceKey)) ?? .actualSize
    }

    /// Reads the stored step again, for a launch that copies preferences after the first window
    /// already used the zoom.
    func reload() { step = Self.stored(in: defaults) }

    /// What every rem length is multiplied by. At scale 1 it is the step's factor bit for bit.
    var factor: CGFloat {
        #if DEBUG
        if Self.countsFactorReads { Self.factorReadCount += 1 }
        #endif
        return step.factor * scale
    }
    var canZoomIn: Bool { step.larger != nil }
    var canZoomOut: Bool { step.smaller != nil }
    var isActualSize: Bool { step == .actualSize }

    func zoomIn() { if let next = step.larger { set(next) } }
    func zoomOut() { if let next = step.smaller { set(next) } }
    func reset() { set(.actualSize) }

    /// The main window's content width in points on screen. A closed window reports nothing, so
    /// the last scale stays.
    func windowWidthChanged(to width: CGFloat) {
        guard followsWindowWidth, width > 0 else { return }
        trackedScale = TranscriberFluidScale.scale(width: width, current: hasWindowWidth ? trackedScale : nil)
        hasWindowWidth = true
        guard !holdsScaleForLiveResize else { return }
        publish(trackedScale)
    }

    /// The window entered a live resize. The width reports of the drag keep arriving one by one,
    /// but the scale is published once when the drag ends, so a drag does not re-read every rem
    /// length in the tree at each step of the curve. The tracked scale follows every report either
    /// way, so the window rests on exactly the scale the same reports would have published step
    /// by step.
    func liveResizeBegan() {
        holdsScaleForLiveResize = true
    }

    /// The drag ended. Publishes the tracked scale once, if it moved.
    func liveResizeEnded() {
        guard holdsScaleForLiveResize else { return }
        holdsScaleForLiveResize = false
        publish(trackedScale)
    }

    /// Sets the scale itself, for a test or a picture that names one.
    func setScale(_ newScale: CGFloat) {
        trackedScale = newScale
        publish(newScale)
    }

    /// Publishes a scale the tree has not shown yet. An equal scale writes nothing, so a width
    /// report inside the hysteresis band costs no layout.
    private func publish(_ newScale: CGFloat) {
        guard newScale != scale else { return }
        scale = newScale
        #if DEBUG
        publicationCount += 1
        #endif
    }

    func set(_ newStep: TranscriberZoomStep) {
        guard newStep != step else { return }
        step = newStep
        defaults.set(newStep.rawValue, forKey: Self.preferenceKey)
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }
}

// MARK: - 5. ZOOMED WINDOW SIZES
enum TranscriberZoomWindowSizing {
    /// A zoomed window may claim at most this share of the screen's visible frame, so a laptop
    /// screen at 200% still leaves room around the window.
    static let screenShare: CGFloat = 0.9

    /// The zoomed size of a window's content, clamped to the screen. Never below the base, so it
    /// is the base at actual size and at every smaller step, on any screen.
    static func contentSize(base: CGSize, factor: CGFloat, visible: CGSize?) -> CGSize {
        clamped(base: base, factor: factor,
                widthLimit: screenLimit(visible?.width), heightLimit: screenLimit(visible?.height))
    }

    /// The zoomed size of a sheet's content, clamped to the screen and to the window that presents
    /// it. A sheet hangs from that window and cannot escape it, and the window is often smaller
    /// than the screen, so the screen alone would let a zoomed sheet hang over the edge of the
    /// window it belongs to. Never below the base, so a sheet keeps its actual-size size even in a
    /// window narrower than the sheet.
    static func sheetContentSize(base: CGSize, factor: CGFloat,
                                 screen: CGSize?, presenting: CGSize?) -> CGSize {
        clamped(base: base, factor: factor,
                widthLimit: tighter(screenLimit(screen?.width), presenting?.width),
                heightLimit: tighter(screenLimit(screen?.height), presenting?.height))
    }

    private static func screenLimit(_ length: CGFloat?) -> CGFloat? {
        length.map { $0 * screenShare }
    }

    /// The smaller of two limits, where nil means unbounded.
    private static func tighter(_ limit: CGFloat?, _ other: CGFloat?) -> CGFloat? {
        switch (limit, other) {
        case let (limit?, other?): return min(limit, other)
        case let (limit?, nil): return limit
        case let (nil, other?): return other
        case (nil, nil): return nil
        }
    }

    private static func clamped(base: CGSize, factor: CGFloat,
                                widthLimit: CGFloat?, heightLimit: CGFloat?) -> CGSize {
        func axis(_ base: CGFloat, _ limit: CGFloat?) -> CGFloat {
            let zoomed = base * factor
            return max(base, limit.map { min(zoomed, $0) } ?? zoomed)
        }
        return CGSize(width: axis(base.width, widthLimit), height: axis(base.height, heightLimit))
    }
}

extension NSWindow {
    /// Raises `contentMinSize` to the zoomed minimum and grows the window when it is smaller,
    /// keeping its top edge and staying on the visible screen. At actual size the minimum is the
    /// base and the frame is left alone.
    ///
    /// Callers pass the step's factor, never `TranscriberZoom.factor`: the fluid scale is read from
    /// the window's width, so a minimum that held it could resize the window, which would change
    /// the scale and the minimum again.
    @MainActor
    func applyZoomedContentMinimum(base: CGSize, factor: CGFloat = TranscriberTheme.zoom.step.factor) {
        let visible = (screen ?? NSScreen.main)?.visibleFrame
        let minimum = TranscriberZoomWindowSizing.contentSize(base: base, factor: factor, visible: visible?.size)
        contentMinSize = minimum
        let content = contentRect(forFrameRect: frame)
        guard content.width < minimum.width || content.height < minimum.height else { return }
        var grown = content
        grown.size = CGSize(width: max(content.width, minimum.width), height: max(content.height, minimum.height))
        // The top edge stays where it was, as a browser window does when its content grows.
        grown.origin.y = content.maxY - grown.height
        var target = frameRect(forContentRect: grown)
        if let visible {
            target.origin.x = min(max(target.origin.x, visible.minX), visible.maxX - target.width)
            target.origin.y = max(target.origin.y, visible.minY)
        }
        setFrame(target, display: true, animate: false)
    }
}

// MARK: - 6. SCROLL PLACE
/// Where a list stands: how far its top is scrolled away, and the zoom that distance was read at.
/// Every row of a list scales with the zoom, so the same distance scaled shows the same row.
struct TranscriberZoomScrollPlace: Equatable {
    var offset: CGFloat = 0
    var factor: CGFloat = 1

    func offset(at other: CGFloat) -> CGFloat {
        other == factor ? offset : offset * other / factor
    }
}

/// Keeps a lazy list at its place through a zoom. A lazy stack measures the rows it has drawn and
/// guesses the rest, and it guesses again at every step, so the place drifted by a part of a row
/// per step and a list did not come back to where it stood. This view stands behind the rows,
/// remembers the last place a person chose and puts the list back there while a zoom settles.
/// The place itself changes only when the list scrolls at a settled zoom, so no error adds up.
@MainActor
final class TranscriberZoomScrollKeeperView: NSView {
    /// How long after a zoom the lazy rows are still being measured again.
    private static let settleSteps: [Duration] = [.zero, .milliseconds(30), .milliseconds(60), .milliseconds(90), .milliseconds(120)]

    private(set) var place = TranscriberZoomScrollPlace()
    private weak var scrollView: NSScrollView?
    /// The zoom the list stands still at, and the one it is on its way to.
    private var settledFactor = TranscriberTheme.zoom.factor
    private var targetFactor = TranscriberTheme.zoom.factor
    private var isApplying = false
    private var settling: Task<Void, Never>?

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        let next = window == nil ? nil : enclosingScrollView
        guard next !== scrollView else { return }
        NotificationCenter.default.removeObserver(self)
        settling?.cancel()
        settling = nil
        scrollView = next
        guard let next else { return }
        settledFactor = TranscriberTheme.zoom.factor
        targetFactor = settledFactor
        place = TranscriberZoomScrollPlace(offset: topOffset(of: next), factor: settledFactor)
        next.contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(scrolled), name: NSView.boundsDidChangeNotification, object: next.contentView)
        NotificationCenter.default.addObserver(self, selector: #selector(personScrolls), name: NSScrollView.willStartLiveScrollNotification, object: next)
    }

    func zoomChanged(to factor: CGFloat) {
        guard scrollView != nil, factor != targetFactor else { return }
        targetFactor = factor
        settling?.cancel()
        settling = Task { [weak self] in
            for step in Self.settleSteps {
                try? await Task.sleep(for: step)
                guard !Task.isCancelled else { return }
                self?.putBack(at: factor)
            }
            // The list answers the last move a moment later, which is no scroll of a person.
            try? await Task.sleep(for: .milliseconds(100))
            guard !Task.isCancelled else { return }
            self?.settle()
        }
    }

    private func settle() {
        settledFactor = targetFactor
        settling = nil
    }

    @objc private func scrolled() {
        guard !isApplying, settling == nil, let scrollView, TranscriberTheme.zoom.factor == settledFactor else { return }
        place = TranscriberZoomScrollPlace(offset: topOffset(of: scrollView), factor: settledFactor)
    }

    /// The hand on the trackpad wins over a place that is still being put back.
    @objc private func personScrolls() {
        guard let settling else { return }
        settling.cancel()
        settle()
    }

    private func putBack(at factor: CGFloat) {
        guard let scrollView, let document = scrollView.documentView else { return }
        let visible = scrollView.contentView.bounds.height
        let wanted = min(place.offset(at: factor), max(document.bounds.height - visible, 0))
        guard abs(topOffset(of: scrollView) - wanted) > 0.25 else { return }
        isApplying = true
        defer { isApplying = false }
        let y = document.isFlipped ? wanted : document.bounds.height - visible - wanted
        scrollView.contentView.scroll(to: NSPoint(x: scrollView.contentView.bounds.minX, y: y))
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }

    private func topOffset(of scrollView: NSScrollView) -> CGFloat {
        let visible = scrollView.documentVisibleRect
        guard let document = scrollView.documentView, !document.isFlipped else { return visible.minY }
        return document.bounds.height - visible.maxY
    }
}

private struct TranscriberZoomScrollKeeper: NSViewRepresentable {
    let factor: CGFloat

    func makeNSView(context: Context) -> TranscriberZoomScrollKeeperView { TranscriberZoomScrollKeeperView() }
    func updateNSView(_ view: TranscriberZoomScrollKeeperView, context: Context) { view.zoomChanged(to: factor) }
}

extension View {
    /// For the rows inside a vertical scroll view: a zoom leaves the list at the same row.
    func keepsPlaceThroughZoom() -> some View {
        background { TranscriberZoomScrollKeeper(factor: TranscriberTheme.zoom.factor).accessibilityHidden(true) }
    }
}
