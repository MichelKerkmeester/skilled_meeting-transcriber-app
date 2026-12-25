// ───────────────────────────────────────────────────────────────
// MODULE: Sidebar Order
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 2. SIDEBAR ORDER
/// Local presentation only: stable IDs survive renamed labels and new destinations.
enum SidebarOrder {
    static let preferenceKey = "dashboard.sidebar.order.v1"
    /// Chat keeps its place here so saved orders stay valid and draws with the App section.
    static let defaults: [DashboardTab] = [
        .dictations, .insights, .meetings, .templates, .people, .meetingChat, .dictionary
    ]
    static let defaultSectionOrder: [SidebarSection] = [.library, .capture, .app]

    /// A saved order may name a destination that is gone, such as the Board or the Timeline that
    /// folded into Meetings. Section tokens are not destinations, so they drop out here.
    static func tabs(from saved: String) -> [DashboardTab] {
        var seen = Set<String>()
        let known = saved.split(separator: ",").compactMap { DashboardTab(rawValue: String($0)) }
            .filter { defaults.contains($0) }
        return (known + defaults).filter { seen.insert($0.rawValue).inserted }
    }

    /// Section tokens stand before the row tokens. A reader from an earlier version skips them,
    /// while this reader uses them to place whole sections without disturbing the row order.
    static func encode(_ tabs: [DashboardTab], sectionOrder: [SidebarSection]) -> String {
        let tokens = normalizedSectionOrder(sectionOrder).map { "section:\($0.rawValue)" }
        return (tokens + tabs.map(\.rawValue)).joined(separator: ",")
    }

    /// Unknown, repeated and missing section tokens all resolve to one complete order. Missing
    /// sections join at the end in their default order, so a damaged value loses no section.
    static func sectionOrder(from saved: String) -> [SidebarSection] {
        let prefix = "section:"
        let known = saved.split(separator: ",").compactMap { token -> SidebarSection? in
            let raw = String(token)
            guard raw.hasPrefix(prefix) else { return nil }
            return SidebarSection(rawValue: String(raw.dropFirst(prefix.count)))
        }
        return normalizedSectionOrder(known)
    }

    private static func normalizedSectionOrder(_ sections: [SidebarSection]) -> [SidebarSection] {
        var seen = Set<SidebarSection>()
        return (sections + defaultSectionOrder).filter { seen.insert($0).inserted }
    }

    static func moving(_ tab: DashboardTab, to target: DashboardTab, in saved: String) -> String {
        var order = tabs(from: saved)
        guard let source = order.firstIndex(of: tab), let destination = order.firstIndex(of: target),
              source != destination else { return saved }
        order.remove(at: source)
        order.insert(tab, at: destination)
        return encode(order, sectionOrder: sectionOrder(from: saved))
    }

    static func inserting(_ tab: DashboardTab, relativeTo target: DashboardTab, after: Bool, in saved: String) -> String {
        guard defaults.contains(tab), defaults.contains(target), tab != target else { return saved }
        var order = tabs(from: saved)
        order.removeAll { $0 == tab }
        guard let index = order.firstIndex(of: target) else { return saved }
        order.insert(tab, at: index + (after ? 1 : 0))
        return encode(order, sectionOrder: sectionOrder(from: saved))
    }

    static func moving(_ section: SidebarSection, to target: SidebarSection, in saved: String) -> String {
        var order = sectionOrder(from: saved)
        guard let source = order.firstIndex(of: section), let destination = order.firstIndex(of: target),
              source != destination else { return saved }
        order.remove(at: source)
        order.insert(section, at: destination)
        return encode(tabs(from: saved), sectionOrder: order)
    }

    static func inserting(_ section: SidebarSection, relativeTo target: SidebarSection, after: Bool, in saved: String) -> String {
        guard section != target else { return saved }
        var order = sectionOrder(from: saved)
        order.removeAll { $0 == section }
        guard let index = order.firstIndex(of: target) else { return saved }
        order.insert(section, at: index + (after ? 1 : 0))
        return encode(tabs(from: saved), sectionOrder: order)
    }

    /// Chat opens the chat window and Settings opens the Settings page. Models, Shortcuts and About
    /// live inside that page, so they have no row but their tabs still resolve for a saved name.
    static let footer: [DashboardTab] = [.meetingChat, .settings]

    /// The Library and Capture destinations under their headers, in the saved section order.
    /// App has its own drawing path with Chat, Terminal and the preparation card.
    static func sections(from saved: String) -> [(section: SidebarSection, tabs: [DashboardTab])] {
        let order = tabs(from: saved)
        return sectionOrder(from: saved).filter { $0 != .app }.map { section in
            (section, order.filter { SidebarSection.of($0) == section })
        }
    }

    /// Every section in drawing order, including App and its saved destinations.
    static func allSections(from saved: String) -> [(section: SidebarSection, tabs: [DashboardTab])] {
        let order = tabs(from: saved)
        return sectionOrder(from: saved).map { section in
            (section, order.filter { SidebarSection.of($0) == section })
        }
    }

    /// The Library and Capture destinations in display order. App is added by the surfaces that
    /// draw it, which keeps this reader's meaning for the existing section callers.
    static func displayOrder(from saved: String) -> [DashboardTab] {
        sections(from: saved).flatMap(\.tabs)
    }

    /// Every numbered destination from top to bottom, with Chat at the place of the App section.
    static func numberedDisplayOrder(from saved: String) -> [DashboardTab] {
        allSections(from: saved).flatMap(\.tabs)
    }

    /// Whether a row takes a dragged destination: only one of its own section, so a drag never
    /// moves a row under another header. While the dragged one is unknown the drop is offered.
    static func acceptsDrop(of dragged: DashboardTab?, onto target: DashboardTab) -> Bool {
        guard let dragged else { return true }
        return SidebarSection.of(dragged) == SidebarSection.of(target)
    }

    /// The rows just above and below a destination within its section, for Move up and Move down.
    /// Moving to one of them with `moving` keeps the row inside its section.
    static func neighbors(of tab: DashboardTab, in saved: String) -> (above: DashboardTab?, below: DashboardTab?) {
        guard let rows = allSections(from: saved).first(where: { $0.tabs.contains(tab) })?.tabs,
              let index = rows.firstIndex(of: tab) else { return (nil, nil) }
        return (index > 0 ? rows[index - 1] : nil, index + 1 < rows.count ? rows[index + 1] : nil)
    }

    /// The sections just above and below a section, for its menu and VoiceOver actions.
    static func neighbors(of section: SidebarSection, in saved: String) -> (above: SidebarSection?, below: SidebarSection?) {
        let order = sectionOrder(from: saved)
        guard let index = order.firstIndex(of: section) else { return (nil, nil) }
        return (index > 0 ? order[index - 1] : nil, index + 1 < order.count ? order[index + 1] : nil)
    }
}

// MARK: - 2a. SIDEBAR SECTIONS
/// The numbers of the sidebar column: Raycast's 28 point rows.
enum SidebarMetrics {
    static let rowHeight: CGFloat = 28
    /// The line that shows where a dragged destination would land, and how far it reaches past
    /// the row's edge to stand between two rows.
    static let dropMarkerHeight: CGFloat = 3
    static let dropMarkerReach: CGFloat = 2
}

/// The groups of the sidebar, each under a small gray header: what the library holds, what Transcriber
/// captures as it runs, and the app itself.
enum SidebarSection: String, CaseIterable {
    case library, capture, app

    var title: String {
        switch self {
        case .library: return "Library"
        case .capture: return "Capture"
        case .app: return "App"
        }
    }

    static func of(_ tab: DashboardTab) -> SidebarSection {
        switch tab {
        case .meetings, .templates, .people, .dictionary: return .library
        case .dictations, .insights: return .capture
        case .meetingChat, .models, .shortcuts, .settings, .about: return .app
        }
    }
}

// MARK: - 2b. SIDEBAR SHORTCUTS
/// The keys of the View menu that open each destination, which the sidebar shows as hints on
/// hover. The keys count the rows from the top as the sidebar draws them, so moving a row moves
/// its number with it: Command-1 is always the first row. Settings keeps Command-comma, so it takes
/// no number.
enum SidebarShortcuts {
    static let search = TranscriberShortcut("f", .command)

    /// Whether the Find key goes to the settings field, which the Settings header advertises,
    /// rather than to the global search of the sidebar's Search row.
    static func findsInSettings(on tab: DashboardTab) -> Bool { tab == .settings }

    /// The key the sidebar's Search row shows: none on Settings, where the key finds a setting.
    static func search(on tab: DashboardTab) -> TranscriberShortcut? {
        findsInSettings(on: tab) ? nil : search
    }

    /// The tooltip of the icon rail's Search button, which has no room for the key cap.
    static func searchHelp(on tab: DashboardTab) -> String {
        search(on: tab).map { "\(searchLabel) (\($0.label))" } ?? searchLabel
    }

    static let searchLabel = "Search all history"

    /// The Settings row's key, the app menu's Settings item.
    static let settings = TranscriberShortcut(",", .command)

    /// Every numbered row from the top of the sidebar, for a saved order. Settings keeps its own
    /// Command-comma key and the Terminal row keeps its direct window action without a number.
    static func destinations(in saved: String) -> [(tab: DashboardTab, shortcut: TranscriberShortcut)] {
        let rows = SidebarOrder.numberedDisplayOrder(from: saved)
        return zip(rows.prefix(9), 1...9).map { ($0, TranscriberShortcut(String($1), .command)) }
    }

    static func shortcut(for tab: DashboardTab, in saved: String) -> TranscriberShortcut? {
        destinations(in: saved).first { $0.tab == tab }?.shortcut
    }

    /// A row's tooltip: its name and, when it has one, its key.
    static func help(for tab: DashboardTab, label: String, in saved: String) -> String {
        guard let shortcut = shortcut(for: tab, in: saved) else { return label }
        return "\(label) (\(shortcut.label))"
    }
}

/// What a destination row shows on its right, beside any New badge.
enum SidebarRowAccessory: Equatable {
    case none
    case count(Int)
    case shortcut(TranscriberShortcut)

    /// The fixed trailing column that the count and the shortcut hint share, so revealing a key
    /// on pointer hover or keyboard focus never shifts the row.
    static let trailingColumnWidth: CGFloat = 28

    /// The View menu key while the pointer is over the row or the keyboard rests on it, else
    /// the count of a row that has one: Dictations counts its dictations and Dictionary its
    /// words. Meetings and its folders keep their own counts.
    static func accessory(for tab: DashboardTab, isHovered: Bool, isFocused: Bool = false,
                          dictationCount: Int, dictionaryCount: Int = 0,
                          savedOrder: String = "") -> SidebarRowAccessory {
        if (isHovered || isFocused), let shortcut = SidebarShortcuts.shortcut(for: tab, in: savedOrder) {
            return .shortcut(shortcut)
        }
        if tab == .dictations, dictationCount > 0 { return .count(dictationCount) }
        if tab == .dictionary, dictionaryCount > 0 { return .count(dictionaryCount) }
        return .none
    }
}

/// The Settings row's update capsule: the icon column and gap the row reserves before its label,
/// and the accessibility value it carries while an update is waiting. The row tries the label
/// size first in a horizontal fit and drops the capsule to its indicator before the label could
/// wrap or truncate.
enum SidebarUpdateRowLogic {
    static let iconColumnWidth: CGFloat = 20
    static let rowGap: CGFloat = 8

    /// The Accessibility value the row carries while an update is waiting, so the availability is
    /// announced on the Settings row itself.
    static func accessibilityValue(updateLabel: String?, tooltip: String?) -> String {
        guard let updateLabel else { return "" }
        return [updateLabel, tooltip].compactMap { $0 }.joined(separator: ". ")
    }
}

/// The destination a sidebar drag carries. Row and section payloads stay apart, and releasing
/// the provider clears the session so a later outside drag inherits no marker.
@MainActor
enum SidebarDragSession {
    static var tab: DashboardTab?
    static var section: SidebarSection?
    private static var cursorHandle: String?
    private static var generation = UUID()

    static func begin(tab: DashboardTab) -> NSItemProvider {
        clear()
        Self.tab = tab
        return provider(payload: tab.rawValue, type: sidebarTabType)
    }

    static func begin(section: SidebarSection, cursorHandle: String? = nil) -> NSItemProvider {
        clear()
        Self.section = section
        Self.cursorHandle = cursorHandle
        if let cursorHandle {
            DragHandCursorOwner.shared.beginSystemDrag(identifier: cursorHandle)
        }
        return provider(payload: section.rawValue, type: sidebarSectionType)
    }

    static func clear() {
        let oldCursorHandle = cursorHandle
        generation = UUID()
        Self.tab = nil
        Self.section = nil
        Self.cursorHandle = nil
        if let oldCursorHandle {
            DragHandCursorOwner.shared.endSystemDrag(identifier: oldCursorHandle)
        }
    }

    private static func provider(payload: String, type: UTType) -> NSItemProvider {
        let dragID = generation
        let provider = NSItemProvider()
        let lifetime = DragLifetime {
            if Self.generation == dragID { Self.clear() }
        }
        provider.registerDataRepresentation(forTypeIdentifier: type.identifier, visibility: .ownProcess) { [lifetime] completion in
            withExtendedLifetime(lifetime) { completion(Data(payload.utf8), nil) }
            return nil
        }
        return provider
    }

    private final class DragLifetime: Sendable {
        let finish: @MainActor @Sendable () -> Void

        init(_ finish: @escaping @MainActor @Sendable () -> Void) {
            self.finish = finish
        }

        deinit {
            Task { @MainActor [finish] in finish() }
        }
    }
}

// MARK: - 3. SIDEBAR DRAG TYPES
private let sidebarTabType = UTType(exportedAs: "com.skilled.transcriber.sidebar-tab", conformingTo: .data)
private let sidebarSectionType = UTType(exportedAs: "com.skilled.transcriber.sidebar-section", conformingTo: .data)

// MARK: - 4. SIDEBAR DRAG SOURCE MODIFIER
/// The drag gesture belongs to the label, inside Button's click recognizer.
/// Putting it around the Button lets native button tracking consume the mouse drag.
struct SidebarDragSourceModifier: ViewModifier {
    let tab: DashboardTab
    let label: String

    func body(content: Content) -> some View {
        if SidebarOrder.defaults.contains(tab), SidebarSection.of(tab) != .app {
            content
            .onDrag {
                SidebarDragSession.begin(tab: tab)
            } preview: {
                Text(label)
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .padding(TranscriberTheme.spacing8)
                    .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            }
        } else {
            content
        }
    }
}

// MARK: - 4a. SIDEBAR SECTION DRAG SOURCE
/// The heading alone starts a section drag, so the rows inside it keep their own gestures.
struct SidebarSectionDragSourceModifier: ViewModifier {
    let section: SidebarSection

    func body(content: Content) -> some View {
        let cursorHandle = "sidebar-section-\(section.rawValue)"
        return content
            .dragHandCursor(identifier: cursorHandle)
            .onDrag {
                SidebarDragSession.begin(section: section, cursorHandle: cursorHandle)
            } preview: {
                Text(section.title)
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .padding(TranscriberTheme.spacing8)
                    .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            }
    }
}

// MARK: - 5. SIDEBAR REORDER MODIFIER
/// The section moves share one pair of actions between a heading and the rows under it.
enum SidebarSectionActions {
    static func menuActions(for section: SidebarSection, in saved: String,
                            move: @escaping (SidebarSection, SidebarSection) -> Void) -> [TranscriberAction] {
        let neighbors = SidebarOrder.neighbors(of: section, in: saved)
        return [
            TranscriberAction(id: "move-section-up", title: "Move section up", symbol: "arrow.up",
                              isEnabled: neighbors.above != nil,
                              valueText: neighbors.above == nil ? "First section" : nil) {
                if let above = neighbors.above { move(section, above) }
            },
            TranscriberAction(id: "move-section-down", title: "Move section down", symbol: "arrow.down",
                              isEnabled: neighbors.below != nil,
                              valueText: neighbors.below == nil ? "Last section" : nil) {
                if let below = neighbors.below { move(section, below) }
            },
        ]
    }
}

/// Dedicated payload keeps navigation drags separate from folder and meeting drops.
struct SidebarReorderModifier: ViewModifier {
    let tab: DashboardTab
    let label: String
    @Binding var savedOrder: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var acceptsDrop = true
    /// How far the drop marker stands in from the sides, so it follows the row's plate.
    var markerInset: CGFloat = 0

    /// Moves stay inside the row's section, so the neighbours are those of its section.
    private var neighbors: (above: DashboardTab?, below: DashboardTab?) {
        SidebarOrder.neighbors(of: tab, in: savedOrder)
    }

    private var section: SidebarSection { SidebarSection.of(tab) }

    func body(content: Content) -> some View {
        content
            .modifier(SidebarDropModifier(tab: tab, savedOrder: $savedOrder, enabled: acceptsDrop, markerInset: markerInset))
            .transcriberItemContextMenu(
                itemID: SidebarItemMenu.itemID(tab: tab),
                title: label,
                sections: [
                    TranscriberActionSection(id: "tab", title: label, actions: [
                        TranscriberAction(id: "move-up", title: "Move up", symbol: "arrow.up",
                                     isEnabled: neighbors.above != nil) {
                            if let above = neighbors.above { move(tab, to: above) }
                        },
                        TranscriberAction(id: "move-down", title: "Move down", symbol: "arrow.down",
                                     isEnabled: neighbors.below != nil) {
                            if let below = neighbors.below { move(tab, to: below) }
                        },
                    ]),
                    TranscriberActionSection(id: "section", title: section.title, actions:
                        SidebarSectionActions.menuActions(for: section, in: savedOrder, move: moveSection)
                    ),
                    TranscriberActionSection(id: "tab-reset", actions: [
                        TranscriberAction(id: "reset-order", title: "Reset sidebar order", symbol: "arrow.counterclockwise") {
                            savedOrder = ""
                        },
                    ]),
                ]
            )
            .accessibilityHint("Drag to reorder within its section, or use the Move up and Move down actions.")
            .accessibilityAction(named: "Move up") {
                if let above = neighbors.above { move(tab, to: above) }
            }
            .accessibilityAction(named: "Move down") {
                if let below = neighbors.below { move(tab, to: below) }
            }
    }

    private func move(_ source: DashboardTab, to target: DashboardTab) {
        withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
            savedOrder = SidebarOrder.moving(source, to: target, in: savedOrder)
        }
    }

    private func moveSection(_ source: SidebarSection, to target: SidebarSection) {
        withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
            savedOrder = SidebarOrder.moving(source, to: target, in: savedOrder)
        }
    }
}

// MARK: - 5a. SIDEBAR SECTION REORDER MODIFIER
/// A heading offers the same section moves to the pointer, the keyboard and VoiceOver.
struct SidebarSectionReorderModifier: ViewModifier {
    let section: SidebarSection
    @Binding var savedOrder: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var neighbors: (above: SidebarSection?, below: SidebarSection?) {
        SidebarOrder.neighbors(of: section, in: savedOrder)
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        let configured = content
            .transcriberItemContextMenu(
                itemID: SidebarItemMenu.itemID(section: section),
                title: section.title,
                sections: [
                    TranscriberActionSection(id: "section", title: section.title, actions:
                        SidebarSectionActions.menuActions(for: section, in: savedOrder, move: moveSection)
                    ),
                    TranscriberActionSection(id: "section-reset", actions: [
                        TranscriberAction(id: "reset-order", title: "Reset sidebar order", symbol: "arrow.counterclockwise") {
                            savedOrder = ""
                        },
                    ]),
                ]
            )
            .accessibilityLabel("\(section.title) section")
            .accessibilityHint("Drag to move this section, or use Move section up and Move section down.")
        if neighbors.above != nil, neighbors.below != nil {
            configured
                .accessibilityAction(named: "Move section up") {
                    if let above = neighbors.above { moveSection(section, to: above) }
                }
                .accessibilityAction(named: "Move section down") {
                    if let below = neighbors.below { moveSection(section, to: below) }
                }
        } else if neighbors.above != nil {
            configured.accessibilityAction(named: "Move section up") {
                if let above = neighbors.above { moveSection(section, to: above) }
            }
        } else if neighbors.below != nil {
            configured.accessibilityAction(named: "Move section down") {
                if let below = neighbors.below { moveSection(section, to: below) }
            }
        } else {
            configured
        }
    }

    private func moveSection(_ source: SidebarSection, to target: SidebarSection) {
        withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
            savedOrder = SidebarOrder.moving(source, to: target, in: savedOrder)
        }
    }
}

// MARK: - 6. SIDEBAR DROP MODIFIER
struct SidebarDropModifier: ViewModifier {
    let tab: DashboardTab
    @Binding var savedOrder: String
    var enabled = true
    var markerInset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var insertionAfter: Bool?
    // Placeholder until the GeometryReader reports the measured row height, which already
    // carries the zoom; scaling this seed would change nothing a user can see.
    @State private var rowHeight: CGFloat = 36

    func body(content: Content) -> some View {
        if enabled {
            content
            .background {
                GeometryReader { geometry in
                    Color.clear
                        .onAppear { rowHeight = geometry.size.height }
                        .onChange(of: geometry.size.height) { _, height in rowHeight = height }
                }
            }
            .onDrop(of: [sidebarTabType], delegate: SidebarTabDropDelegate(
                target: tab, rowHeight: rowHeight, insertionAfter: $insertionAfter,
                commit: { source, after in
                    withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
                        savedOrder = SidebarOrder.inserting(source, relativeTo: tab, after: after, in: savedOrder)
                    }
                }
            ))
            .overlay(alignment: insertionAfter == true ? .bottom : .top) {
                if let insertionAfter {
                    SidebarDropMark(after: insertionAfter, inset: markerInset)
                }
            }
            .onChange(of: savedOrder) { _, _ in insertionAfter = nil }
            .modifier(SidebarDropMarkerReset(insertionAfter: $insertionAfter))
        } else {
            content
        }
    }
}

// MARK: - 6a. SHARED DROP FEEDBACK
/// Rows and sections use the same mark, so a whole section lands with the row's visual language.
private struct SidebarDropMark: View {
    let after: Bool
    let inset: CGFloat

    var body: some View {
        Capsule()
            .fill(TranscriberTheme.accentText)
            .frame(height: rem(SidebarMetrics.dropMarkerHeight))
            .padding(.horizontal, inset)
            .offset(y: rem(after ? SidebarMetrics.dropMarkerReach : -SidebarMetrics.dropMarkerReach))
            .allowsHitTesting(false)
    }
}

/// SwiftUI can omit dropExited as rows move, or deliver a final dropUpdated after performDrop.
/// Physical release clears the marker without an idle poll when no drag is on foot.
private struct SidebarDropMarkerReset: ViewModifier {
    @Binding var insertionAfter: Bool?

    func body(content: Content) -> some View {
        content.task(id: insertionAfter != nil) { @MainActor in
            guard insertionAfter != nil else { return }
            while !Task.isCancelled {
                if NSEvent.pressedMouseButtons & 1 == 0 {
                    insertionAfter = nil
                    return
                }
                do {
                    try await Task.sleep(for: .milliseconds(50))
                } catch {
                    return
                }
            }
        }
    }
}

// MARK: - 6b. SIDEBAR SECTION DROP MODIFIER
/// The whole section measures as one target. Its heading starts the drag and its rows keep theirs.
struct SidebarSectionDropModifier: ViewModifier {
    let section: SidebarSection
    @Binding var savedOrder: String
    var markerInset: CGFloat = 0
    var renderedInsertionAfter: Bool? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var insertionAfter: Bool?
    @State private var sectionHeight: CGFloat = SidebarMetrics.rowHeight

    private var markerAfter: Bool? { renderedInsertionAfter ?? insertionAfter }

    func body(content: Content) -> some View {
        content
            .background {
                GeometryReader { geometry in
                    Color.clear
                        .onAppear { sectionHeight = geometry.size.height }
                        .onChange(of: geometry.size.height) { _, height in sectionHeight = height }
                }
            }
            .onDrop(of: [sidebarSectionType], delegate: SidebarSectionDropDelegate(
                target: section, sectionHeight: sectionHeight, insertionAfter: $insertionAfter,
                commit: { source, after in
                    withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
                        savedOrder = SidebarOrder.inserting(source, relativeTo: section, after: after, in: savedOrder)
                    }
                }
            ))
            .overlay(alignment: markerAfter == true ? .bottom : .top) {
                if let markerAfter {
                    SidebarDropMark(after: markerAfter, inset: markerInset)
                }
            }
            .onChange(of: savedOrder) { _, _ in insertionAfter = nil }
            .modifier(SidebarDropMarkerReset(insertionAfter: $insertionAfter))
    }
}

// MARK: - 7. SIDEBAR TAB DROP DELEGATE
private struct SidebarTabDropDelegate: DropDelegate {
    let target: DashboardTab
    let rowHeight: CGFloat
    @Binding var insertionAfter: Bool?
    let commit: (DashboardTab, Bool) -> Void

    func validateDrop(info: DropInfo) -> Bool {
        guard info.hasItemsConforming(to: [sidebarTabType]) else { return false }
        guard MainActor.assumeIsolated({ SidebarDragSession.section == nil }) else { return false }
        let dragged = MainActor.assumeIsolated { SidebarDragSession.tab }
        return SidebarOrder.acceptsDrop(of: dragged, onto: target)
    }

    func dropEntered(info: DropInfo) {
        updateMarker(info: info)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        updateMarker(info: info)
        return DropProposal(operation: .move)
    }

    private func updateMarker(info: DropInfo) {
        // A late destination update must not resurrect the marker after release.
        insertionAfter = NSEvent.pressedMouseButtons & 1 != 0 && validateDrop(info: info)
            ? info.location.y >= rowHeight / 2 : nil
    }

    func dropExited(info: DropInfo) { insertionAfter = nil }

    func performDrop(info: DropInfo) -> Bool {
        let after = info.location.y >= rowHeight / 2
        insertionAfter = nil
        guard let provider = info.itemProviders(for: [sidebarTabType]).first else { return false }
        provider.loadDataRepresentation(forTypeIdentifier: sidebarTabType.identifier) { [target] data, _ in
            guard let data, let id = String(data: data, encoding: .utf8),
                  let source = DashboardTab(rawValue: id), SidebarOrder.defaults.contains(source),
                  SidebarOrder.acceptsDrop(of: source, onto: target) else { return }
            Task { @MainActor in commit(source, after) }
        }
        return true
    }
}

// MARK: - 7a. SIDEBAR SECTION DROP DELEGATE
private struct SidebarSectionDropDelegate: DropDelegate {
    let target: SidebarSection
    let sectionHeight: CGFloat
    @Binding var insertionAfter: Bool?
    let commit: (SidebarSection, Bool) -> Void

    func validateDrop(info: DropInfo) -> Bool {
        guard info.hasItemsConforming(to: [sidebarSectionType]) else { return false }
        guard MainActor.assumeIsolated({ SidebarDragSession.tab == nil }) else { return false }
        let dragged = MainActor.assumeIsolated { SidebarDragSession.section }
        return dragged.map { $0 != target } ?? true
    }

    func dropEntered(info: DropInfo) {
        updateMarker(info: info)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        updateMarker(info: info)
        return DropProposal(operation: validateDrop(info: info) ? .move : .forbidden)
    }

    private func updateMarker(info: DropInfo) {
        insertionAfter = NSEvent.pressedMouseButtons & 1 != 0 && validateDrop(info: info)
            ? info.location.y >= sectionHeight / 2 : nil
    }

    func dropExited(info: DropInfo) { insertionAfter = nil }

    func performDrop(info: DropInfo) -> Bool {
        let after = info.location.y >= sectionHeight / 2
        insertionAfter = nil
        guard validateDrop(info: info), let provider = info.itemProviders(for: [sidebarSectionType]).first else { return false }
        provider.loadDataRepresentation(forTypeIdentifier: sidebarSectionType.identifier) { [target] data, _ in
            guard let data, let id = String(data: data, encoding: .utf8),
                  let source = SidebarSection(rawValue: id), source != target else { return }
            Task { @MainActor in commit(source, after) }
        }
        return true
    }
}

// MARK: - 8. DASHBOARD TAB EXTENSION
extension DashboardTab {
    var sidebarLabel: String {
        switch self {
        case .dictations: "Dictations"
        case .meetings: "Meetings"
        case .templates: "Templates"
        case .meetingChat: "Chat"
        case .people: "People"
        case .insights: "Insights"
        case .dictionary: "Dictionary"
        case .models: "Models"
        case .shortcuts: "Shortcuts"
        case .settings: "Settings"
        case .about: "About"
        }
    }

    var sidebarIcon: String {
        switch self {
        case .dictations: "mic"
        case .meetings: "person.wave.2"
        case .templates: "doc.text"
        case .meetingChat: "bubble.left.and.bubble.right"
        case .people: "person.text.rectangle"
        case .insights: "chart.bar.xaxis"
        case .dictionary: "character.book.closed"
        case .models: "cpu"
        case .shortcuts: "command"
        case .settings: "gearshape"
        case .about: "info.circle"
        }
    }
}

// MARK: - 9. OPTIONAL SIDEBAR REORDER MODIFIER
struct OptionalSidebarReorderModifier: ViewModifier {
    let tab: DashboardTab
    let label: String
    @Binding var savedOrder: String
    var markerInset: CGFloat = 0

    func body(content: Content) -> some View {
        if SidebarOrder.defaults.contains(tab), SidebarSection.of(tab) != .app {
            content.modifier(SidebarReorderModifier(tab: tab, label: label, savedOrder: $savedOrder, markerInset: markerInset))
        } else {
            content
        }
    }
}
