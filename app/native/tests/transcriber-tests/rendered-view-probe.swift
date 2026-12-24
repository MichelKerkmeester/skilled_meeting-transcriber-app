// ───────────────────────────────────────────────────────────────
// MODULE: Rendered View Probe
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Hosts a SwiftUI view in a hidden dark window so tests read the labels, values and controls its
// accessibility tree exposes and can press its buttons.
import AppKit
import Observation
import SwiftUI
import Testing
@testable import TranscriberApp

// MARK: - 1. ACCESSIBILITY NODE
/// One element of a rendered view's accessibility tree. SwiftUI's accessibility nodes answer
/// these selectors without declaring the protocol, so they are asked through selectors.
@MainActor
struct RenderedAccessibilityNode {
    let node: NSObject

    private func object(_ name: String) -> Any? {
        let selector = NSSelectorFromString(name)
        return node.responds(to: selector) ? node.perform(selector)?.takeUnretainedValue() : nil
    }

    var label: String? { object("accessibilityLabel") as? String }
    var value: String? { object("accessibilityValue") as? String }
    /// The tooltip, or the hint of a control that sets one.
    var help: String? { object("accessibilityHelp") as? String }
    var role: String? { object("accessibilityRole") as? String }
    var children: [Any] { object("accessibilityChildren") as? [Any] ?? [] }
    /// Whether the control holds the keyboard focus.
    var isFocused: Bool {
        let selector = NSSelectorFromString("isAccessibilityFocused")
        guard node.responds(to: selector) else { return false }
        return unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> Bool).self)(node, selector)
    }

    /// Moves the keyboard focus to the control, as an assistive app does.
    func focus() {
        let selector = NSSelectorFromString("setAccessibilityFocused:")
        guard node.responds(to: selector) else { return }
        unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector, Bool) -> Void).self)(node, selector, true)
    }
    var text: [String] { [label, value].compactMap { $0 } }

    /// Whether the element carries the selected trait.
    var isSelected: Bool {
        let selector = NSSelectorFromString("isAccessibilitySelected")
        guard node.responds(to: selector) else { return false }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> Bool).self)
        return method(node, selector)
    }

    /// The element's frame in screen coordinates.
    var frame: CGRect {
        let selector = NSSelectorFromString("accessibilityFrame")
        guard node.responds(to: selector) else { return .null }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> CGRect).self)
        return method(node, selector)
    }

    /// Runs the control's own press action.
    func press() -> Bool {
        let selector = NSSelectorFromString("accessibilityPerformPress")
        guard node.responds(to: selector) else { return false }
        let method = unsafeBitCast(node.method(for: selector), to: (@convention(c) (AnyObject, Selector) -> Bool).self)
        return method(node, selector)
    }

    static func all(_ node: Any) -> [RenderedAccessibilityNode] {
        guard let node = node as? NSObject else { return [] }
        let element = RenderedAccessibilityNode(node: node)
        return [element] + element.children.flatMap { all($0) }
    }
}

@MainActor
func renderedText(_ view: NSView) -> [String] {
    NSApp.accessibilitySetValue(true, forAttribute: NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface"))
    return RenderedAccessibilityNode.all(view).flatMap(\.text)
}

// MARK: - 2. VIEW PROBE
/// A view hosted at a fixed size in a hidden dark window. Call `close()` when done.
@MainActor
final class RenderedViewProbe<Content: View> {
    private let host: NSHostingView<Content>
    let window: NSWindow
    private let enhancedAttribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
    private let previousEnhanced: Any?
    private var closed = false

    init(_ view: Content, width: CGFloat, height: CGFloat) {
        _ = NSApplication.shared
        let attribute = NSAccessibility.Attribute(rawValue: "AXEnhancedUserInterface")
        previousEnhanced = NSApp.accessibilityAttributeValue(attribute)
        NSApp.accessibilitySetValue(true, forAttribute: attribute)
        host = NSHostingView(rootView: view)
        host.sizingOptions = []
        host.appearance = NSAppearance(named: .darkAqua)
        host.frame = NSRect(x: 0, y: 0, width: width, height: height)
        window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
    }

    var nodes: [RenderedAccessibilityNode] {
        NSApp.accessibilitySetValue(true, forAttribute: enhancedAttribute)
        return RenderedAccessibilityNode.all(host)
    }
    var strings: [String] { nodes.flatMap(\.text) }

    func node(label: String) -> RenderedAccessibilityNode? {
        nodes.first { $0.label == label }
    }

    func node(containing text: String) -> RenderedAccessibilityNode? {
        nodes.first { ($0.label ?? $0.value ?? "").contains(text) }
    }

    var scrollViews: [NSScrollView] {
        func find(_ view: NSView) -> [NSScrollView] {
            if let scroll = view as? NSScrollView { return [scroll] + view.subviews.flatMap(find) }
            return view.subviews.flatMap(find)
        }
        return find(host)
    }

    /// Lets SwiftUI run its lifecycle updates and lay out the hosted view again.
    func settle(_ rounds: Int = 8, milliseconds: Int = 20) async {
        for _ in 0..<rounds {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(milliseconds))
        }
    }

    func close() {
        guard !closed else { return }
        closed = true
        window.contentView = nil
        window.close()
        NSApp.accessibilitySetValue(previousEnhanced, forAttribute: enhancedAttribute)
    }
}

// MARK: - 3. ACTION PANEL SCROLL BEHAVIOR
@MainActor
@Observable
private final class ActionPanelScrollSelection {
    var selectedID: String?
}

private struct ActionPanelScrollProbe: View {
    let sections: [TranscriberActionSection]
    let model: ActionPanelScrollSelection

    var body: some View {
        TranscriberActionPanel(sections: sections, selectedID: model.selectedID, query: .constant(""), onRun: { _ in })
    }
}

/// Renders the shared action panel with enough rows to scroll, changes the selected row and
/// checks that the rendered scroll view moves the selected row whole into view and centers it.
@MainActor
func expectRenderedActionPanelCentersSelection() async throws {
    let rowCount = 20
    let selectedIndex = 10
    let sections = [TranscriberActionSection(id: "rows", actions: (0..<rowCount).map { index in
        TranscriberAction(id: "row-\(index)", title: "Row \(index)", symbol: "circle")
    })]
    let model = ActionPanelScrollSelection()
    let probe = RenderedViewProbe(ActionPanelScrollProbe(sections: sections, model: model), width: 300, height: 420)
    await probe.settle()
    defer { probe.close() }
    let scroll = try #require(probe.scrollViews.first)
    let before = scroll.contentView.bounds.origin.y
    model.selectedID = "row-\(selectedIndex)"
    await probe.settle(20, milliseconds: 25)
    let after = scroll.contentView.bounds.origin.y
    let padding = rem(TranscriberListMetrics.actionPanelPadding)
    let rowHeight = rem(TranscriberListMetrics.actionPanelRowHeight)
    let contentHeight = padding * 2 + CGFloat(rowCount) * rowHeight
    let viewportHeight = scroll.contentView.bounds.height
    #expect(contentHeight > viewportHeight)
    let rowTop = padding + CGFloat(selectedIndex) * rowHeight
    let rowCenter = rowTop + rowHeight / 2
    let maxOffset = max(0, contentHeight - viewportHeight)
    let expected = min(max(rowCenter - viewportHeight / 2, 0), maxOffset)
    #expect(abs((after - before) - expected) <= 1)
    let rowTopInView = rowTop - after
    #expect(rowTopInView >= -1 && rowTopInView + rowHeight <= viewportHeight + 1)
    #expect(abs(rowCenter - after - viewportHeight / 2) <= rowHeight / 2 + 1)
}

/// Renders the widget editor on a refused step and checks that the warning line under the board
/// is the one the real flow builds, naming the tile it refused to move.
@MainActor
func expectRenderedRefusedStepNamesTheTile() async throws {
    let suite = "rendered-view-probe-refused-step"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defaults.removePersistentDomain(forName: suite)
    defer { defaults.removePersistentDomain(forName: suite) }
    let now = Date(timeIntervalSinceReferenceDate: 1_000_000_000)
    let model = WidgetEditorModel.sample(defaults: defaults, now: now)
    model.session.fit(to: WidgetEditorModel.defaultPage)
    model.session.screen = .home
    model.session.add(.clock)
    model.session.selected = 0
    // On the home screen the clock opens as the date tile, so the line must name the date.
    let tileName = try #require(model.session.widgets.first?.tileName)
    #expect(tileName == "Date")
    let probe = RenderedViewProbe(
        WidgetEditorView(session: model.session, data: model.data, reminders: model.reminders, stats: model.stats,
                         live: false, now: now, startsMoving: true, initialRefusedStep: (columns: 2, rows: 0)),
        width: 1100, height: 830
    )
    await probe.settle()
    defer { probe.close() }
    let refusal = probe.strings.first { string in
        // The words only the refusal lines carry, so an agenda placeholder cannot answer first.
        ["agenda uses columns", "board ends there", "spot overlaps"].contains(where: { string.contains($0) })
    }
    let line = try #require(refusal, "no refusal line rendered under the board")
    #expect(line.contains(tileName) || line.contains(tileName.lowercased()),
            "the refusal line does not name the tile: \(line)")
}
