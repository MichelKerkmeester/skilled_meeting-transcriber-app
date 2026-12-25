// ───────────────────────────────────────────────────────────────
// MODULE: Settings Page
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Settings, Models, Shortcuts and About live in one regular page of the main window. The page
// carries its own section navigation, a search over every setting and the section history the
// app's back and forward navigation steps through. Command-comma opens the page on its last
// section, and the panes inside are the same views Settings always drew.
import AppKit
import Foundation
import Observation
import SwiftUI
import TranscriberCore

// MARK: - 1. SECTIONS
/// The sections of the Settings page, in their order.
enum SettingsTab: String, CaseIterable, Identifiable {
    case general, dictation, meetings, appearance, experimental, models, shortcuts, about

    var id: String { rawValue }

    /// The tab that holds a destination.
    init(_ destination: SettingsDestination) {
        switch destination {
        case .pane(let pane): self = SettingsTab(pane)
        case .models: self = .models
        case .shortcuts: self = .shortcuts
        case .about: self = .about
        }
    }

    init(_ pane: SettingsPane) {
        switch pane {
        case .general: self = .general
        case .dictation: self = .dictation
        case .meetings: self = .meetings
        case .appearance: self = .appearance
        case .experimental: self = .experimental
        }
    }

    var title: String {
        switch self {
        case .general: "General"
        case .dictation: "Dictation"
        case .meetings: "Meetings"
        case .appearance: "Appearance"
        case .experimental: "Experimental"
        case .models: "Models"
        case .shortcuts: "Shortcuts"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .dictation: "mic"
        case .meetings: "person.wave.2"
        case .appearance: "paintbrush"
        case .experimental: "flask"
        case .models: "square.stack.3d.up"
        case .shortcuts: "command"
        case .about: "info.circle"
        }
    }

    /// The Settings pane the tab draws, or nil for Models, Shortcuts and About.
    var pane: SettingsPane? {
        switch self {
        case .general: .general
        case .dictation: .dictation
        case .meetings: .meetings
        case .appearance: .appearance
        case .experimental: .experimental
        case .models, .shortcuts, .about: nil
        }
    }

    /// The main window destinations that live in the Settings page. Their `DashboardTab` cases
    /// stay, so a saved state, a View menu item or a scripted `ui navigate` name still resolves,
    /// and each opens the page on its section: Settings on its last section, the others on theirs.
    static func opens(_ tab: DashboardTab) -> Bool {
        tab == .settings || tab == .models || tab == .shortcuts || tab == .about
    }

    /// The section a moved destination opens on, or nil for Settings, which opens on the last one.
    init?(movedPage tab: DashboardTab) {
        switch tab {
        case .models: self = .models
        case .shortcuts: self = .shortcuts
        case .about: self = .about
        default: return nil
        }
    }
}

// MARK: - 2. LAST SECTION STORE
/// The section the Settings page last showed. Local presentation, like the zoom and the sidebar
/// order: kept in UserDefaults, never in config.json. An unknown or missing value opens General.
struct SettingsWindowStore {
    static let preferenceKey = "settings.window.tab.v1"
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var lastTab: SettingsTab {
        get { defaults.string(forKey: Self.preferenceKey).flatMap(SettingsTab.init(rawValue:)) ?? .general }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Self.preferenceKey) }
    }
}

// MARK: - 3. METRICS
extension EnvironmentValues {
    /// The main window's width, so the page picks the side list or the header tabs from the
    /// window rather than from its own column, which the app sidebar narrows.
    @Entry var settingsWindowWidth: CGFloat? = nil
    /// Opens the page's Actions panel on first draw, for the reference renders only.
    @Entry var settingsActionsRenderOpen = false
    /// Opens the Meetings Jump to section panel on first draw with this section checked, for the
    /// reference renders only.
    @Entry var settingsMeetingsJumpRender: String? = nil
    /// Shows the form's loading placeholder, for the reference renders only.
    @Entry var settingsFormRenderLoading = false
    /// Who answers the list keys on the Settings page. The open section takes them only while it
    /// is the owner, so its own keys and pop-ups stand aside for the page's panel and search.
    @Entry var settingsKeyOwner = SettingsKeyOwner.section
    /// Counts the times the page hands the keyboard back to the open section, for a section with
    /// a field of its own.
    @Entry var settingsSectionFocusRequest = 0
    /// The margin the open form leaves free on its right in a very wide window.
    @Entry var settingsTrailingRoom: CGFloat = 0
}

/// The page's lengths in unzoomed points, scaled by the theme's rem. The side list replaces the
/// header tabs from a 1024 point window, compared in logical points so a zoom step can cross it.
enum SettingsPageMetrics {
    static var navigationHeight: CGFloat { rem(64) }
    static var navigationInset: CGFloat { TranscriberTheme.spacing16 }

    /// The side margin of the search head: the one its cards and results keep. Models and
    /// Shortcuts set their text 16 in, so the head over them does too.
    static func searchInset(tab: SettingsTab, showsResults: Bool, pageWidth: CGFloat,
                            factor: CGFloat = TranscriberTheme.zoom.factor) -> CGFloat {
        if !showsResults, tab == .models || tab == .shortcuts { return TranscriberMetrics(factor: factor).spacing16 }
        return TranscriberFluidLength.pageGutter.points(width: pageWidth, factor: factor)
    }

    /// The widest the search head's row stands: the column under it, so field and page share both
    /// edges. Forms and results keep the form column. Models and Shortcuts set their rows in the
    /// wide column with the text 16 in, and the field stands on those lines.
    static func searchColumnWidth(tab: SettingsTab, showsResults: Bool,
                                  factor: CGFloat = TranscriberTheme.zoom.factor) -> CGFloat {
        let metrics = TranscriberMetrics(factor: factor)
        if !showsResults, tab == .models || tab == .shortcuts {
            return metrics.rem(TranscriberPageGrid.wideColumn) - 2 * metrics.spacing16
        }
        return metrics.rem(TranscriberPageGrid.formColumn)
    }

    static func searchPlaceholder(for tab: SettingsTab) -> String {
        switch tab {
        case .models: "Search settings and models…"
        case .shortcuts: "Search settings and shortcuts…"
        default: "Search settings…"
        }
    }
    static let listPoints: CGFloat = 208
    static var listWidth: CGFloat { rem(listPoints) }
    static var formWidth: CGFloat { rem(TranscriberPageGrid.formColumn) }
    static let sectionHeight = TranscriberRowHeight.twoLine.height
    static let listThreshold: CGFloat = 1024
    /// Up to this window width the side list stays at the page's left edge.
    static let groupingWindowWidth: CGFloat = 1920

    /// The margin on each side of the side list and the page once a window is so wide that they
    /// would drift apart: list, gutter and form then stand centred as one unit, the form at the
    /// width its cards are drawn. It grows with the window from `groupingWindowWidth`, so nothing
    /// jumps there. `scrollerRoom` is what an always-visible scroll bar takes beside the form.
    static func groupMargin(pageWidth: CGFloat, window: CGFloat, factor: CGFloat,
                            scrollerRoom: CGFloat = 0) -> CGFloat {
        let metrics = TranscriberMetrics(factor: factor)
        let gutter = TranscriberFluidLength.pageGutter.points(width: pageWidth, factor: factor)
        let group = metrics.rem(listPoints) + metrics.hairline
            + metrics.rem(TranscriberPageGrid.formColumn) + 2 * gutter + scrollerRoom
        return max(0, min((pageWidth - group) / 2, window - groupingWindowWidth))
    }

    /// Where a column wider than the form stands, such as the Widgets editor or the Models rows,
    /// in the area the form is centred in. `room` is the margin left free beyond that area,
    /// `gutter` the form's side margin and `inset` the one the wide column keeps. Without room the
    /// column stands centred on the form. With room its left edge moves to the form's and it grows
    /// to the right, so the side list stays by the page without narrowing the column.
    static func wideColumnPlacement(area: CGFloat, room: CGFloat, gutter: CGFloat, inset: CGFloat,
                                    factor: CGFloat) -> (leading: CGFloat, width: CGFloat) {
        let metrics = TranscriberMetrics(factor: factor)
        let widest = metrics.rem(TranscriberPageGrid.wideColumn)
        let formLeading = (area - formSpan(area: area, gutter: gutter, factor: factor)) / 2
        let centred = (area - min(area - 2 * inset, widest)) / 2
        let leading = min(formLeading, centred + room)
        return (leading, min(widest, area + room - inset - leading))
    }

    /// The width the form's column is drawn at in an area.
    private static func formSpan(area: CGFloat, gutter: CGFloat, factor: CGFloat) -> CGFloat {
        max(0, min(area - 2 * gutter, TranscriberMetrics(factor: factor).rem(TranscriberPageGrid.formColumn)))
    }

    /// How far the Widgets editor reaches past the form column on each side.
    static func widgetsOverhang(area: CGFloat, room: CGFloat, gutter: CGFloat,
                                factor: CGFloat) -> (leading: CGFloat, trailing: CGFloat) {
        guard area > 2 * gutter else { return (0, 0) }
        let form = formSpan(area: area, gutter: gutter, factor: factor)
        let formLeading = (area - form) / 2
        let wide = wideColumnPlacement(area: area, room: room, gutter: gutter, inset: gutter, factor: factor)
        return (formLeading - wide.leading, wide.leading + wide.width - formLeading - form)
    }

    /// The side insets that place Models and Shortcuts, which set their rows in the wide column,
    /// once the page is grouped. Without a free margin they keep the whole area and centre
    /// themselves.
    static func wideSectionInsets(area: CGFloat, room: CGFloat, gutter: CGFloat,
                                  factor: CGFloat) -> (leading: CGFloat, trailing: CGFloat) {
        guard room > 0 else { return (0, 0) }
        let wide = wideColumnPlacement(area: area, room: room, gutter: gutter, inset: 0, factor: factor)
        return (wide.leading, area + room - wide.leading - wide.width)
    }

    static func usesList(width: CGFloat, factor: CGFloat) -> Bool {
        width >= TranscriberMetrics(factor: factor).rem(listThreshold)
    }

    /// The most height a Jump to section panel may take, in unzoomed points, when its surface ends
    /// `below` drawn points under the panel's top. It keeps a margin clear of that edge.
    static func jumpPanelRoom(below: CGFloat, factor: CGFloat) -> CGFloat {
        let metrics = TranscriberMetrics(factor: factor)
        return max(0, below - metrics.spacing12) / metrics.rem(1)
    }

    /// The drawn widths for a window and zoom: the form's side margin, its column and the side
    /// list while it shows, for the width sweep.
    static func columns(window: CGFloat, factor: CGFloat) -> (gutter: CGFloat, form: CGFloat, list: CGFloat?) {
        let metrics = TranscriberMetrics(factor: factor)
        let gutter = TranscriberFluidLength.pageGutter.points(width: window, factor: factor)
        let list = usesList(width: window, factor: factor) ? metrics.rem(listPoints) : nil
        let form = min(window - (list ?? 0) - 2 * gutter, metrics.rem(TranscriberPageGrid.formColumn))
        return (gutter, form, list)
    }
}

// MARK: - 3b. ACTIONS PANEL
/// The one part of the Settings page that takes the list keys at a time.
enum SettingsKeyOwner: Equatable {
    case section, search, panel

    static func current(panelOpen: Bool, searching: Bool) -> SettingsKeyOwner {
        if panelOpen { return .panel }
        return searching ? .search : .section
    }
}

/// Remembers the text field that holds the caret when the Actions panel opens, in the page's search
/// or in the open section, so closing the panel puts the caret back there.
@MainActor
final class SettingsCaretKeeper {
    /// A view of the page, which names the window whose caret is kept.
    weak var anchor: NSView?
    private weak var field: NSTextField?
    private var section: SettingsTab?

    func remember(in section: SettingsTab) {
        let editor = anchor?.window?.firstResponder as? NSTextView
        field = editor?.isFieldEditor == true ? editor?.delegate as? NSTextField : nil
        self.section = section
    }

    /// Puts the caret back at the end of the remembered field. False when no field held it, when
    /// the panel opened another section, or when the field is gone.
    func giveBack(in section: SettingsTab) -> Bool {
        guard let field, let window = field.window, window === anchor?.window, self.section == section else { return false }
        self.field = nil
        // The closing panel's own field lets go of the keyboard in this update, so wait for it.
        DispatchQueue.main.async { [weak field, weak window] in
            guard let field, field.window === window, window?.makeFirstResponder(field) == true else { return }
            field.currentEditor()?.selectedRange = NSRange(location: (field.stringValue as NSString).length, length: 0)
        }
        return true
    }
}

private struct SettingsCaretAnchor: NSViewRepresentable {
    let keeper: SettingsCaretKeeper

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        keeper.anchor = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}

/// What the open section adds to the page's one Actions panel.
private struct SettingsSectionActionsKey: PreferenceKey {
    static var defaultValue: [TranscriberActionSection] { [] }
    static func reduce(value: inout [TranscriberActionSection], nextValue: () -> [TranscriberActionSection]) {
        value += nextValue()
    }
}

/// Whether the open section has no row of its own for the page's query, as Models and Shortcuts
/// report, so the page knows when the matching settings take the section's place.
struct SettingsSectionMatchesNothingKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

/// Whether the open section is recording a shortcut, when every key belongs to the recorder.
private struct SettingsSectionCapturesKeysKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

extension View {
    /// Lists a section's own commands first in the Actions panel of the Settings page, so the
    /// screen keeps one Actions button and one Command-K.
    func settingsSectionActions(_ sections: [TranscriberActionSection], capturesKeys: Bool = false) -> some View {
        preference(key: SettingsSectionActionsKey.self, value: sections)
            .preference(key: SettingsSectionCapturesKeysKey.self, value: capturesKeys)
    }
}

/// The page's Actions panel as plain values, so a test reaches its rows and keys without a window.
@MainActor
enum SettingsPanelLogic {
    /// The section's commands, then the page's. A search covers the section, so its commands
    /// leave the panel until the search is cleared.
    static func root(section: [TranscriberActionSection], page: [TranscriberActionSection],
                     searching: Bool) -> [TranscriberActionSection] {
        searching ? page : section + page
    }

    /// Whether a closing panel gives the keyboard to the settings search: when Find closed it, and
    /// over a search, whose result keys live in that field. A recording the panel started keeps the
    /// keys, since a caret in the field would end it. Otherwise the field that held the caret before
    /// the panel opened gets it, else the open section.
    static func returnsFocusToSearch(findChosen: Bool, searching: Bool, recording: Bool = false) -> Bool {
        findChosen || (searching && !recording)
    }

    /// Answers a key for the panel and hands back the action to run, once the panel is closed.
    /// Command-K always belongs to the page, except while a shortcut is being recorded or an
    /// anchored menu is open. Every other key counts only while the panel is open.
    static func handle(_ command: TranscriberListCommand, panel: inout TranscriberActionPanelState,
                       root: [TranscriberActionSection], capturesKeys: Bool = false,
                       menuOpen: Bool = false) -> (used: Bool, action: TranscriberAction?) {
        if capturesKeys || menuOpen { return (false, nil) }
        if command == .shortcut(MeetingsBottomEdge.actionsShortcut) {
            panel.toggle()
            return (true, nil)
        }
        guard panel.isOpen else { return (false, nil) }
        switch command {
        case .moveUp, .moveDown:
            panel.move(by: command == .moveUp ? -1 : 1, root: root)
            return (true, nil)
        case .activate:
            let id = panel.selectedID(root: root)
            let action = TranscriberActionPanelLogic.flattened(panel.visibleSections(root: root)).first { $0.id == id }
            return (true, action.flatMap { panel.run($0) })
        case .escape:
            panel.back()
            return (true, nil)
        case .itemMenu:
            return (false, nil)
        case .shortcut(let shortcut):
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root))
            else { return (false, nil) }
            return (true, panel.run(action))
        }
    }
}

// MARK: - 4. SECTION HISTORY
/// The back and forward stacks of the Settings page sections. Moving to a new section pushes
/// the section left behind and drops any forward history, as a browser tab does.
struct SettingsSectionHistory: Equatable, Sendable {
    var location: SettingsTab = .general
    var back: [SettingsTab] = []
    var forward: [SettingsTab] = []

    var canGoBack: Bool { !back.isEmpty }
    var canGoForward: Bool { !forward.isEmpty }

    mutating func go(to next: SettingsTab) {
        guard next != location else { return }
        back.append(location)
        forward.removeAll()
        location = next
    }

    @discardableResult
    mutating func goBack() -> SettingsTab? {
        guard let previous = back.popLast() else { return nil }
        forward.append(location)
        location = previous
        return previous
    }

    @discardableResult
    mutating func goForward() -> SettingsTab? {
        guard let next = forward.popLast() else { return nil }
        back.append(location)
        location = next
        return next
    }
}

// MARK: - 5. SEARCH
/// One parent area of matching shortcuts with its count, so a search lists the shortcuts under
/// the area that owns them and the parent group name is part of what the search matches.
struct ShortcutSearchGroup: Identifiable, Equatable {
    let area: String
    let entries: [ShortcutsTableEntry]

    var id: String { area }

    var title: String {
        SettingsSearchTaxonomy.groupTitle(path: "Shortcuts / \(area)", count: entries.count)
    }
}

/// One query over the settings index and the Shortcuts table, grouped by the tab that holds each
/// hit, so the toolbar can count hits per tab and Return opens the first one.
struct SettingsWindowSearch: Equatable {
    let sections: [SettingsSearchSection]
    let shortcuts: [ShortcutsTableEntry]

    static let empty = SettingsWindowSearch(sections: [], shortcuts: [])

    init(sections: [SettingsSearchSection], shortcuts: [ShortcutsTableEntry]) {
        self.sections = sections
        self.shortcuts = shortcuts
    }

    init(query: String, hiding hidden: Set<String> = [], settingLabels: [String: String] = [:],
         shortcutEntries: [ShortcutsTableEntry], config: AppConfig,
         entries: [SettingsSearchEntry] = SettingsSearchIndex.entries) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        queryText = trimmed
        guard !trimmed.isEmpty else { self = .empty; return }
        sections = SettingsSearchIndex.sections(trimmed, hiding: hidden, settingLabels: settingLabels, in: entries)
        shortcuts = ShortcutsTableLogic.sections(shortcutEntries, query: trimmed, config: config).flatMap(\.entries)
    }

    var isEmpty: Bool { sections.isEmpty && shortcuts.isEmpty }

    /// True when no setting and no shortcut matched, only models or nothing at all.
    var holdsOnlyModels: Bool {
        shortcuts.isEmpty && sections.allSatisfy {
            if case .models = $0.entry.destination { true } else { false }
        }
    }

    /// The matches Models lists under its own rows, which already stand for the model hits.
    var withoutModels: SettingsWindowSearch {
        SettingsWindowSearch(sections: sections.filter {
            if case .models = $0.entry.destination { false } else { true }
        }, shortcuts: shortcuts)
    }

    /// The matches Shortcuts lists under its own rows, which already stand for the shortcut hits.
    var withoutShortcuts: SettingsWindowSearch {
        SettingsWindowSearch(sections: sections.filter { $0.entry.destination != .shortcuts }, shortcuts: [])
    }

    /// Whether the results take the open section's place. Models and Shortcuts show their own
    /// matching rows first with the matching settings under them, so there the results cover the
    /// section only when none of its rows match and something else does.
    func coversSection(_ tab: SettingsTab, sectionMatchesNothing: Bool) -> Bool {
        switch tab {
        case .models: sectionMatchesNothing && !holdsOnlyModels
        case .shortcuts: sectionMatchesNothing && !withoutShortcuts.isEmpty
        default: true
        }
    }

    /// The whole result count a settings search header prints: settings hits plus shortcuts.
    var totalCount: Int { sections.reduce(0) { $0 + $1.hitCount } + shortcuts.count }

    /// The named header a search shows above its results: the query, the total and the title
    /// Return opens from the first hit.
    var header: SettingsSearchHeader {
        SettingsSearchHeader(query: queryText, total: totalCount, returnTarget: firstHitTitle)
    }

    /// The trimmed query the header prints.
    private(set) var queryText: String = ""

    /// The title Return opens: the first setting row's title, the section heading when the
    /// section matched whole, or the first shortcut's title.
    var firstHitTitle: String? {
        if let first = sections.first {
            if let row = first.rows.first { return row.title }
            switch first.entry.destination {
            case .models: return "\(first.entry.heading) models"
            default: return first.entry.heading
            }
        }
        return shortcuts.first?.title
    }

    /// The shortcut results grouped under their parent area in table order.
    var shortcutGroups: [ShortcutSearchGroup] {
        var order: [String] = []
        var grouped: [String: [ShortcutsTableEntry]] = [:]
        for entry in shortcuts {
            let area = entry.area.rawValue
            if grouped[area] == nil { order.append(area) }
            grouped[area, default: []].append(entry)
        }
        return order.map { ShortcutSearchGroup(area: $0, entries: grouped[$0] ?? []) }
    }

    /// Hits per tab: a section counts its rows, or one when it has none, and each shortcut one.
    var hits: [SettingsTab: Int] {
        var hits: [SettingsTab: Int] = [:]
        for section in sections {
            hits[SettingsTab(section.entry.destination), default: 0] += section.hitCount
        }
        if !shortcuts.isEmpty { hits[.shortcuts, default: 0] += shortcuts.count }
        return hits
    }

    /// Where Return goes: the first setting found, else the first shortcut.
    var firstDestination: (destination: SettingsDestination, anchor: String?)? {
        if let first = sections.first { return (first.entry.destination, first.entry.anchor) }
        return shortcuts.isEmpty ? nil : (.shortcuts, nil)
    }
}

/// The matches a section with rows of its own lists under them, as Models and Shortcuts do, with
/// the row the arrow keys stand on once they step past the section's last row.
struct SettingsSectionMatches {
    enum Step: Equatable {
        /// The match to stand on, or nil for the section's last row again.
        case move(Int?)
        case open(Int)
        /// A key that acts on the section's row, which no longer holds the cursor.
        case leave
    }

    let content: (CGFloat) -> AnyView
    let targetIDs: [String]
    let cursor: Binding<Int?>
    let open: (Int) -> Void

    var targetID: String? { cursor.wrappedValue.flatMap { targetIDs.indices.contains($0) ? targetIDs[$0] : nil } }

    func step(for command: TranscriberListCommand, onLastRow: Bool) -> Step? {
        Self.step(for: command, cursor: cursor.wrappedValue, count: targetIDs.count, onLastRow: onLastRow)
    }

    /// Nil leaves the key to the section's own rows.
    static func step(for command: TranscriberListCommand, cursor: Int?, count: Int, onLastRow: Bool) -> Step? {
        guard count > 0 else { return nil }
        guard let cursor else { return command == .moveDown && onLastRow ? .move(0) : nil }
        switch command {
        case .moveDown: return .move(min(count - 1, cursor + 1))
        case .moveUp: return .move(cursor == 0 ? nil : cursor - 1)
        case .activate: return .open(min(count - 1, cursor))
        case .escape: return nil
        case .itemMenu, .shortcut: return .leave
        }
    }
}

/// Keep the selection in display order, including shortcuts grouped by area.
struct SettingsResultTarget: Identifiable {
    let id: String
    let title: String
    let destination: SettingsDestination
    let anchor: String?
    var shortcut: ShortcutsTableEntry?
    var settingID: String?

    static func key(_ section: SettingsSearchSection, _ row: SettingsSearchRow?) -> String {
        "\(section.id)/\(row?.settingID ?? row?.title ?? "")"
    }
}

extension SettingsWindowSearch {
    var targets: [SettingsResultTarget] {
        let settings = sections.flatMap { section -> [SettingsResultTarget] in
            let rows: [SettingsSearchRow?] = section.rows.isEmpty ? [nil] : section.rows.map { $0 }
            return rows.map { row in
                SettingsResultTarget(id: SettingsResultTarget.key(section, row),
                                     title: row?.title ?? section.entry.heading,
                                     destination: section.entry.destination, anchor: section.entry.anchor,
                                     settingID: row?.settingID)
            }
        }
        return settings + shortcutGroups.flatMap(\.entries).map {
            SettingsResultTarget(id: "shortcut/\($0.id)", title: $0.title,
                                 destination: .shortcuts, anchor: nil, shortcut: $0)
        }
    }

    func target(at index: Int) -> SettingsResultTarget? {
        let items = targets
        guard !items.isEmpty else { return nil }
        return items[min(max(0, index), items.count - 1)]
    }
}

// MARK: - 6. PAGE CONTENT
/// The Settings page: its own section navigation and search field over the open section, or
/// over the search results while a query runs.
struct SettingsPageView: View {
    let appState: AppState
    let controller: TranscriberController
    /// Asks macOS for the grants. A test counts the reads.
    var readPermissions: @MainActor () -> SettingsPermissionReading = { SettingsPermissionReading.system() }
    @Environment(\.transcriberPresetSearch) private var presetSearch
    @Environment(\.shortcutsRenderPreview) private var presetShortcuts
    @Environment(\.settingsWindowWidth) private var windowWidth
    @Environment(\.settingsActionsRenderOpen) private var actionsRenderOpen
    @State private var panel = TranscriberActionPanelState()
    /// Find was asked for while the panel was open, so the panel hands the keyboard to the search.
    @State private var findClosedPanel = false
    @State private var caret = SettingsCaretKeeper()
    /// Counts the closes of the panel that hand the keyboard back to the open section.
    @State private var sectionFocusRequest = 0
    /// The open section is recording a shortcut, so the header names no key for Actions.
    @State private var sectionCapturesKeys = false
    /// The open section's own bar, drawn in the page's bar.
    @State private var sectionBar: SettingsSectionBar?
    /// The open section reports that none of its own rows match the query.
    @State private var noSectionMatches = false
    @State private var resultIndex = 0
    /// The row the arrow keys stand on among the settings under a section's own matches.
    @State private var sectionSettingsCursor: Int?
    @State private var previousQuery = ""
    @State private var query = ""
    @State private var shortcutsPreset: ShortcutsRenderPreview?
    @State private var shortcutsGeneration = 0
    @State private var presentationCatalog = SettingsPresentationCatalog()
    /// The grants the search results show, read when the page appears and when the app comes
    /// back to the front, so typing never asks macOS.
    @State private var permissionReading: SettingsPermissionReading?
    @FocusState private var searchFocused: Bool

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        let definitions = presentationCatalog.definitions(for: controller)
        let search = windowSearch(definitions: definitions)
        // On Models and Shortcuts the matching rows stay the section's own, with their controls and
        // selection, and the matching settings follow them in the same list.
        let showsResults = !trimmedQuery.isEmpty
            && search.coversSection(appState.selectedSettingsTab, sectionMatchesNothing: noSectionMatches)
        GeometryReader { proxy in
            let wide = SettingsPageMetrics.usesList(width: windowWidth ?? proxy.size.width,
                                                   factor: TranscriberTheme.zoom.factor)
            let margin = wide ? SettingsPageMetrics.groupMargin(
                pageWidth: proxy.size.width, window: windowWidth ?? proxy.size.width,
                factor: TranscriberTheme.zoom.factor,
                scrollerRoom: SettingsWindowResults.scrollerRoom()) : 0
            let tab = appState.selectedSettingsTab
            let wideSection = margin > 0 && (tab == .models || tab == .shortcuts)
                ? SettingsPageMetrics.wideSectionInsets(
                    area: proxy.size.width - 2 * margin - SettingsPageMetrics.listWidth - TranscriberTheme.hairline,
                    room: margin,
                    gutter: TranscriberFluidLength.pageGutter.points(width: proxy.size.width),
                    factor: TranscriberTheme.zoom.factor)
                : nil
            VStack(spacing: 0) {
                actionBar(showsResults: showsResults)
                if !wide { sectionNavigation(search) }
                // The field stands on the column under it, which on Models and Shortcuts grows to the right.
                searchHeader(search, showsResults: showsResults, pageWidth: proxy.size.width, besideList: wide)
                    .padding(.leading, margin + (showsResults ? 0 : wideSection?.leading ?? 0))
                    .padding(.trailing, showsResults ? margin : wideSection?.trailing ?? margin)
                // The warning stands in the fixed head with its own height, so no row passes under it.
                if let issue = appState.credentialStorageError, !showsResults,
                   appState.selectedSettingsTab.pane != nil {
                    credentialNotice(issue, pageWidth: proxy.size.width, besideList: wide)
                        .padding(.horizontal, margin)
                }
                TranscriberDivider(tone: .list)
                HStack(spacing: 0) {
                    if wide {
                        sectionList(search)
                        Rectangle().fill(TranscriberTheme.listHairline)
                            .frame(width: TranscriberTheme.hairline).accessibilityHidden(true)
                    }
                    ZStack(alignment: .topLeading) {
                        // Retain the form's scroll view while filtering or changing window width.
                        page(search, definitions: definitions, trailingRoom: margin, wideSection: wideSection)
                            .opacity(showsResults ? 0 : 1)
                            .allowsHitTesting(!showsResults)
                            .accessibilityHidden(showsResults)
                        if showsResults {
                            results(search, definitions: definitions, pageWidth: proxy.size.width)
                                .padding(.trailing, margin)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                // The open section takes the right margin itself, since the Widgets editor grows into it.
                .padding(.leading, margin)
            }
            .onPreferenceChange(SettingsSectionCapturesKeysKey.self) { sectionCapturesKeys = $0 }
            .onPreferenceChange(SettingsSectionBarKey.self) { sectionBar = $0 }
            .onPreferenceChange(SettingsSectionMatchesNothingKey.self) { noSectionMatches = $0 }
            .overlayPreferenceValue(SettingsSectionActionsKey.self, alignment: .topTrailing) { section in
                actionsPanel(SettingsPanelLogic.root(section: section, page: actions,
                                                     searching: showsResults))
            }
        }
        .transcriberPageContainer()
        .background(SettingsCaretAnchor(keeper: caret).accessibilityHidden(true))
        .background(TranscriberTheme.backgroundBase)
        .environment(\.transcriberSettingDefinitions, definitions)
        .environment(\.settingsKeyOwner, SettingsKeyOwner.current(panelOpen: panel.isOpen, searching: showsResults))
        .environment(\.settingsSectionFocusRequest, sectionFocusRequest)
        // The rows and lists inside open their item menus in this window.
        .overlay { TranscriberItemContextMenuPresenter() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            permissionReading = readPermissions()
        }
        .onAppear {
            permissionReading = readPermissions()
            if let presetSearch { query = presetSearch }
            if actionsRenderOpen { panel.toggle() }
            if let presetShortcuts {
                shortcutsPreset = presetShortcuts
                shortcutsGeneration &+= 1
            }
        }
        .onChange(of: appState.selectedSettingsTab) { _, tab in
            SettingsWindowStore().lastTab = tab
            sectionSettingsCursor = nil
            // A preset is one visit's. Kept, it would fill the page's field again on the next one.
            if tab != .shortcuts { shortcutsPreset = nil }
        }
        // A found row's recovery, such as Download or Connect, opens its page from under the
        // results. One that stays in place, such as a meeting model download, posts nothing.
        .onReceive(NotificationCenter.default.publisher(for: .settingsDestinationOpened, object: appState)) { _ in
            leaveSearch()
        }
        .onChange(of: appState.settingsSearchFocusRequest) { _, _ in
            findClosedPanel = true
            panel.close()
            controller.cancelShortcutCapture()
            searchFocused = true
        }
        .onChange(of: searchFocused) { _, focused in
            if focused { controller.cancelShortcutCapture() }
        }
        .onChange(of: panel.isOpen) { _, open in
            // The panel's filter field took the keyboard, so its close says who gets it back.
            guard !open else {
                findClosedPanel = false
                controller.cancelShortcutCapture()
                caret.remember(in: appState.selectedSettingsTab)
                return
            }
            if SettingsPanelLogic.returnsFocusToSearch(findChosen: findClosedPanel, searching: !trimmedQuery.isEmpty,
                                                       recording: controller.isCapturingShortcut) {
                searchFocused = true
            } else if controller.isCapturingShortcut || !caret.giveBack(in: appState.selectedSettingsTab) {
                // A recording the panel started keeps the keys, so the caret stays out of the search.
                // Asked after this update, so a section the panel just opened is there to answer.
                DispatchQueue.main.async { sectionFocusRequest &+= 1 }
            }
        }
    }

    /// The one route of every Find: Command-F, the header button and the panel row.
    private func find() {
        // Set now: a panel row's Find closes the panel in the same update that carries the request.
        findClosedPanel = true
        appState.settingsSearchFocusRequest &+= 1
    }

    // MARK: Section navigation
    /// The page's one bar. A section that publishes its own draws its name, count and actions
    /// here, with Find kept beside them; any other section leaves the page's Find.
    private func actionBar(showsResults: Bool) -> some View {
        let section = showsResults ? nil : sectionBar
        let records = section?.isRecordingKeys ?? false
        let findKey = TranscriberShortcut("f", .command)
        return TranscriberActionBar(
            title: section.map { "Settings / \($0.title)" } ?? "Settings",
            context: section?.count,
            titleSymbol: .gearSix,
            toast: section?.toast,
            toastActionLabel: section?.toastActionLabel,
            onToastAction: { section?.perform(.toastAction) },
            hintLabel: section == nil ? nil : "Find",
            // The recorder would take Command-F, so Find names no key while it listens.
            hintShortcut: section == nil || sectionCapturesKeys || records ? nil : findKey,
            onHint: find,
            secondaryLabel: section?.secondary?.label,
            secondaryShortcut: section?.secondary?.shortcut,
            onSecondary: { section?.perform(.secondary) },
            primaryLabel: section == nil ? "Find" : section?.primary?.label,
            onPrimary: {
                if let section { section.perform(.primary) } else { find() }
            },
            primaryEnabled: section?.primary?.isEnabled ?? true,
            primaryShortcut: section == nil ? findKey : section?.primary?.shortcut,
            // On a section with an action of its own Find stays quiet beside it.
            primaryProminence: section == nil ? .filled : .quiet,
            onAsk: { controller.showMeetingChatIndex() },
            // A shortcut that is being recorded takes every key and keeps its setup.
            askEnabled: !(sectionCapturesKeys || records),
            onActions: { panel.toggle() },
            onClose: records ? { section?.perform(.cancel) } : nil,
            closeLabel: "Cancel",
            actionsShortcut: sectionCapturesKeys || records ? nil : MeetingsBottomEdge.actionsShortcut,
            placement: .headerWithRule)
    }

    /// The page's own commands: Find and the zoom commands first, then every section with the
    /// open one checked.
    private var actions: [TranscriberActionSection] {
        let zoom = TranscriberTheme.zoom
        return [
            TranscriberActionSection(id: "settings", title: "Settings", actions: [
                TranscriberAction(id: "find", title: "Find in settings", symbol: "magnifyingglass",
                                  shortcut: TranscriberShortcut("f", .command), perform: find),
            ]),
            TranscriberActionSection(id: "zoom", title: "Zoom", actions: [
                TranscriberAction(id: "larger", title: "Zoom in", symbol: "plus", shortcut: TranscriberShortcut("+", .command),
                                  perform: { zoom.zoomIn() }),
                TranscriberAction(id: "smaller", title: "Zoom out", symbol: "minus", shortcut: TranscriberShortcut("-", .command),
                                  perform: { zoom.zoomOut() }),
                TranscriberAction(id: "actual", title: "Actual size", symbol: "arrow.counterclockwise",
                                  shortcut: TranscriberShortcut("0", .command), perform: { zoom.reset() }),
            ]),
            TranscriberActionSection(id: "sections", title: "Sections", actions: SettingsTab.allCases.map { tab in
                TranscriberAction(id: tab.id, title: tab.title, symbol: tab.symbol,
                                  mark: tab == appState.selectedSettingsTab ? .on : .none,
                                  perform: { tabSelection.wrappedValue = tab })
            }),
        ]
    }

    /// The page's one Actions panel, hung under the header's Actions button over a clear layer
    /// that closes it on a click elsewhere, with the one key monitor that opens and drives it.
    private func actionsPanel(_ root: [TranscriberActionSection]) -> some View {
        ZStack(alignment: .topTrailing) {
            Color.clear
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
                .transcriberKeyMonitor(isActive: appState.selectedTab == .settings) { command, _ in
                    // The header names the Ask key on every section, so the page answers it.
                    if command == .shortcut(MeetingsBottomEdge.askShortcut), !sectionCapturesKeys,
                       !TranscriberContextMenuCoordinator.isAnyOpen {
                        panel.close()
                        controller.showMeetingChatIndex()
                        return true
                    }
                    var current = panel
                    let result = SettingsPanelLogic.handle(command, panel: &current, root: root,
                                                           capturesKeys: sectionCapturesKeys,
                                                           menuOpen: TranscriberContextMenuCoordinator.isAnyOpen)
                    panel = current
                    result.action?.perform()
                    return result.used
                }
            if panel.isOpen {
                TranscriberActionPanelState.overlay(root: root, panel: $panel)
                    .padding(.top, rem(TranscriberActionBar.height))
            }
        }
    }

    private func sectionNavigation(_ search: SettingsWindowSearch) -> some View {
        let hits = search.hits
        let searching = !trimmedQuery.isEmpty
        let tabs = SettingsTab.allCases.map { tab in
            TranscriberToolbarTab(id: tab, title: tab.title, symbol: tab.symbol,
                                  badge: searching ? hits[tab].map { .count($0) } : updateBadge(tab),
                                  isDimmed: searching && hits[tab] == nil && tab != appState.selectedSettingsTab,
                                  isHit: searching && (hits[tab] != nil || tab == appState.selectedSettingsTab))
        }
        return TranscriberToolbarTabs(tabs: tabs, selection: tabSelection, accessibilityLabel: "Settings sections",
                                      distributesWidth: true, showsSelection: !searching, scrolls: true)
        .frame(height: SettingsPageMetrics.navigationHeight)
        .padding(.horizontal, SettingsPageMetrics.navigationInset)
    }

    private func sectionList(_ search: SettingsWindowSearch) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(SettingsTab.allCases) { tab in
                    let select = { tabSelection.wrappedValue = tab }
                    let searching = !trimmedQuery.isEmpty
                    let emphasis = SettingsSectionEmphasis(
                        isOpen: tab == appState.selectedSettingsTab, searching: searching,
                        hasHits: search.hits[tab] != nil)
                    TranscriberListRow(icon: .symbol(tab.symbol), title: tab.title,
                                       accessories: accessories(tab, search: search),
                                       titleInk: emphasis.ink,
                                       rowHeight: SettingsPageMetrics.sectionHeight,
                                       titleWeight: emphasis.weight,
                                       // Results span every section, so no row wears the plate while searching.
                                       isSelected: !searching && emphasis == .open,
                                       onSelect: select, onActivate: select)
                }
            }
            .padding(TranscriberTheme.spacing12)
        }
        .frame(width: SettingsPageMetrics.listWidth)
        .accessibilityLabel("Settings sections")
    }

    private func accessories(_ tab: SettingsTab, search: SettingsWindowSearch) -> [TranscriberListAccessory] {
        if let count = search.hits[tab] { return [.text(String(count))] }
        if case .dot(let label) = updateBadge(tab) { return [.dot(.accent, label: label)] }
        return []
    }

    private func searchHeader(_ search: SettingsWindowSearch, showsResults: Bool, pageWidth: CGFloat,
                              besideList: Bool) -> some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            if trimmedQuery.isEmpty && !previousQuery.isEmpty {
                Button {
                    query = previousQuery
                    previousQuery = ""
                    searchFocused = true
                } label: {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        TranscriberIcon(.caretLeft, size: TranscriberTheme.glyphSmall)
                        Text("Back to results").font(TranscriberTheme.calloutMedium())
                    }
                    .padding(.horizontal, TranscriberTheme.spacing12)
                }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .fixedSize()
            }
            TranscriberSearchField(SettingsPageMetrics.searchPlaceholder(for: appState.selectedSettingsTab),
                                   text: $query, isFocused: $searchFocused,
                                   accessibilityLabel: "Search settings and shortcuts",
                                   accessibilityIdentifier: "settings.page.search",
                                   keys: TranscriberSearchFieldKeys(onMove: { delta in
                resultIndex = max(0, min(search.totalCount - 1, resultIndex + delta))
            }, onSubmit: { if showsResults { openTarget(search) } }, onEscape: {
                if query.isEmpty { searchFocused = false } else { query = "" }
            }))
            // The field yields to the column, so a narrow window never pushes it past the edge.
            .frame(maxWidth: .infinity)
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(height: TranscriberTheme.controlHeight)
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        }
        .frame(maxWidth: SettingsPageMetrics.searchColumnWidth(tab: appState.selectedSettingsTab,
                                                               showsResults: showsResults))
        .padding(.horizontal, SettingsPageMetrics.searchInset(tab: appState.selectedSettingsTab,
                                                              showsResults: showsResults, pageWidth: pageWidth))
        .frame(maxWidth: .infinity)
        // The head runs over the side list too, and the field keeps to the page's side of it.
        .padding(.leading, besideList ? SettingsPageMetrics.listWidth + TranscriberTheme.hairline : 0)
        // An always-visible scroll bar narrows the column under the field. Models scrolls inside
        // its own column, which the bar leaves where it is.
        .padding(.trailing, showsResults || appState.selectedSettingsTab != .models
            ? SettingsWindowResults.scrollerRoom() : 0)
        .padding(.vertical, TranscriberTheme.spacing8)
        .background(TranscriberTheme.backgroundBase)
        .onChange(of: query) { old, new in
            if !old.isEmpty && previousQuery.isEmpty { resultIndex = 0 }
            sectionSettingsCursor = nil
            if !new.isEmpty { previousQuery = "" }
        }
    }

    /// The keychain warning on the form's column, under the search field.
    private func credentialNotice(_ issue: String, pageWidth: CGFloat, besideList: Bool) -> some View {
        TranscriberNotice(style: .warning, message: issue)
            .frame(maxWidth: SettingsPageMetrics.formWidth)
            .padding(.horizontal, TranscriberFluidLength.pageGutter.points(width: pageWidth))
            .frame(maxWidth: .infinity)
            .padding(.leading, besideList ? SettingsPageMetrics.listWidth + TranscriberTheme.hairline : 0)
            // The form under it leaves the room of an always-visible scroll bar.
            .padding(.trailing, SettingsWindowResults.scrollerRoom())
            .padding(.bottom, TranscriberTheme.spacing8)
    }

    private func results(_ search: SettingsWindowSearch, definitions: [TranscriberSetting],
                         pageWidth: CGFloat) -> some View {
        resultsView(search, definitions: definitions, target: search.target(at: resultIndex))
            .environment(\.transcriberPageWidth, pageWidth.rounded(.down))
    }

    private func resultsView(_ search: SettingsWindowSearch, definitions: [TranscriberSetting],
                             target: SettingsResultTarget?, embeddedWidth: CGFloat? = nil) -> SettingsWindowResults {
        SettingsWindowResults(search: search, query: trimmedQuery,
                              settingLabels: Self.labels(definitions), definitions: definitions,
                              settingValues: Self.settingValues(definitions, config: appState.config),
                              controller: controller, onOpen: open, onOpenShortcut: openShortcut,
                              onClear: { query = "" }, target: target,
                              onReveal: { openTarget(search) }, inCards: true,
                              reading: permissionReading, onGrant: grantPermission,
                              embeddedWidth: embeddedWidth)
    }

    private var tabSelection: Binding<SettingsTab> {
        Binding(get: { appState.selectedSettingsTab }, set: { tab in
            let search = windowSearch(definitions: presentationCatalog.definitions(for: controller))
            if let index = search.targets.firstIndex(where: { SettingsTab($0.destination) == tab }) {
                resultIndex = index
                searchFocused = true
                // Over the results a section's name steps to its first hit. A section that lists its
                // own matches has no results on screen, so the page moves on and keeps the words.
                if search.coversSection(appState.selectedSettingsTab,
                                        sectionMatchesNothing: noSectionMatches) { return }
            } else {
                previousQuery = ""
                query = ""
            }
            appState.settingsOpenedFrom = nil
            appState.selectedSettingsTab = tab
            if let pane = tab.pane { appState.selectedSettingsPane = pane }
        })
    }

    /// The update dots move with their rows: the app update on About, a cleanup model update on
    /// Models.
    private func updateBadge(_ tab: SettingsTab) -> TranscriberToolbarTab<SettingsTab>.Badge? {
        switch tab {
        case .about where TranscriberUpdateBadge.appUpdatePending(appState.sparkleUpdateStatus):
            return .dot(accessibilityLabel: "Update available")
        case .models where !appState.modelLibrary.cleanupModelUpdates.isEmpty:
            return .dot(accessibilityLabel: "Cleanup model update available")
        default:
            return nil
        }
    }

    // MARK: Page
    @ViewBuilder
    private func page(_ search: SettingsWindowSearch, definitions: [TranscriberSetting],
                      trailingRoom: CGFloat,
                      wideSection: (leading: CGFloat, trailing: CGFloat)?) -> some View {
        switch appState.selectedSettingsTab {
        case .general, .dictation, .meetings, .appearance, .experimental:
            SettingsView(appState: appState, controller: controller)
                .environment(\.settingsTrailingRoom, trailingRoom)
        case .models:
            modelsSection(search, definitions: definitions)
                .padding(.leading, wideSection?.leading ?? 0)
                .padding(.trailing, wideSection?.trailing ?? trailingRoom)
        case .shortcuts:
            shortcutsSection(search, definitions: definitions)
                .padding(.leading, wideSection?.leading ?? 0)
                .padding(.trailing, wideSection?.trailing ?? trailingRoom)
        case .about:
            AboutView(
                appState: appState,
                onShare: { controller.openContributionSidebarShare($0) },
                onOpenManualDiagnosticReport: { controller.openManualDiagnosticReport() },
                onSetAutomaticDiagnosticIssuePrompts: { controller.setAutomaticDiagnosticIssuePrompts($0) },
                onOpenUpdater: { controller.checkForUpdates() }
            )
            .padding(.trailing, trailingRoom)
        }
    }

    /// Models reads the page's one search field in place of a field of its own, and lists the
    /// matching settings under its matching rows.
    private func modelsSection(_ search: SettingsWindowSearch, definitions: [TranscriberSetting]) -> some View {
        var models = ModelsView(appState: appState, controller: controller)
        models.pageQuery = $query
        if !search.holdsOnlyModels {
            models.settingsMatches = sectionMatches(search.withoutModels, definitions: definitions)
        }
        return models.environment(\.settingsPageQuery, $query)
    }

    /// Shortcuts reads the same field and lists the matching settings the same way.
    private func shortcutsSection(_ search: SettingsWindowSearch, definitions: [TranscriberSetting]) -> some View {
        var shortcuts = ShortcutsView(appState: appState, controller: controller)
        shortcuts.pageQuery = $query
        shortcuts.focusSearch = focusSearchForSection
        if !search.withoutShortcuts.isEmpty {
            shortcuts.settingsMatches = sectionMatches(search.withoutShortcuts, definitions: definitions)
        }
        return shortcuts
            .environment(\.settingsPageQuery, $query)
            .environment(\.shortcutsRenderPreview, shortcutsPreset)
            .id(shortcutsGeneration)
    }

    private func sectionMatches(_ matches: SettingsWindowSearch,
                                definitions: [TranscriberSetting]) -> SettingsSectionMatches {
        SettingsSectionMatches(content: { width in
            AnyView(resultsView(matches, definitions: definitions,
                                target: sectionSettingsCursor.flatMap { matches.target(at: $0) }, embeddedWidth: width)
                .environment(\.transcriberPageWidth, width.rounded(.down)))
        }, targetIDs: matches.targets.map(\.id), cursor: $sectionSettingsCursor, open: { index in
            if let target = matches.target(at: index) { openTarget(target) }
        })
    }

    /// Gives the page's field the caret for a section that asks. A running recording and the open
    /// panel keep the keys, since a caret in the field would take them.
    private func focusSearchForSection() {
        // Asked after this update, so a recording started by the same press is already running.
        DispatchQueue.main.async {
            guard !controller.isCapturingShortcut, !panel.isOpen else { return }
            searchFocused = true
        }
    }

    // MARK: Search
    private func windowSearch(definitions: [TranscriberSetting]) -> SettingsWindowSearch {
        guard !trimmedQuery.isEmpty else { return .empty }
        let cotypistAvailable = appState.settingsModelAvailability.cotypistAvailable
        return SettingsWindowSearch(query: trimmedQuery, hiding: cotypistAvailable ? [] : ["Cotypist"],
                                    settingLabels: Self.labels(definitions),
                                    shortcutEntries: ShortcutsTableLogic.entries(config: appState.config,
                                                                                 menu: ShortcutsMenuSource.mainMenu),
                                    config: appState.config,
                                    entries: SettingsSearchIndex.entriesNamingModels(for: trimmedQuery))
    }

    private static func labels(_ definitions: [TranscriberSetting]) -> [String: String] {
        Dictionary(definitions.map { ($0.id, $0.label) }, uniquingKeysWith: { first, _ in first })
    }

    /// The readable current value of every setting definition, so a model hit can show the label
    /// its tab shows instead of a raw identifier.
    private static func settingValues(_ definitions: [TranscriberSetting], config: AppConfig) -> [String: String] {
        Dictionary(definitions.map { setting in
            // Only the value, never a snapshot, which would ask about every choice's grant.
            let current = setting.read(config)
            return (setting.id, setting.choice(for: current)?.label ?? current)
        }, uniquingKeysWith: { first, _ in first })
    }

    private func grantPermission(_ name: String) {
        if let permission = FeaturePermission(rawValue: name) {
            permission.request()
        } else if name == "Calendars" {
            let calendar = CalendarPermissionState()
            guard calendar.canRequest else { return CalendarIntegration.openPrivacy() }
            Task { @MainActor in
                await calendar.requestAccess()
                permissionReading = readPermissions()
            }
        }
    }

    private func openTarget(_ search: SettingsWindowSearch) {
        if let target = search.target(at: resultIndex) { openTarget(target) }
    }

    private func openTarget(_ target: SettingsResultTarget) {
        if let shortcut = target.shortcut { return openShortcut(shortcut) }
        SettingsSearchIndex.askForModel(named: target.title, at: target.destination, active: appState.selectedBackend)
        open(target.destination, target.anchor)
    }

    /// Uncovers the page and keeps the query for Back to results. Nothing to do without a search.
    private func leaveSearch() {
        guard !trimmedQuery.isEmpty else { return }
        previousQuery = trimmedQuery
        searchFocused = false
        query = ""
    }

    private func open(_ destination: SettingsDestination, _ anchor: String?) {
        let found = trimmedQuery
        leaveSearch()
        if destination == .shortcuts { shortcutsPreset = ShortcutsRenderPreview(query: found) }
        SettingsSearchIndex.open(destination, anchor: anchor, appState: appState)
    }

    /// A shortcut hit opens the Shortcuts table filtered to the query, the row selected.
    private func openShortcut(_ entry: ShortcutsTableEntry) {
        let found = trimmedQuery
        leaveSearch()
        shortcutsPreset = ShortcutsRenderPreview(query: found, selection: entry.id)
        shortcutsGeneration &+= 1
        SettingsSearchIndex.open(.shortcuts, appState: appState)
    }
}

// MARK: - SECTION EMPHASIS
/// How loud a section's name reads in the side list: the open one stands out, also during a
/// search, which lifts the sections that hold hits and quiets the rest.
enum SettingsSectionEmphasis: Equatable {
    case open, rest, hit, dimmed

    init(isOpen: Bool, searching: Bool, hasHits: Bool) {
        if isOpen { self = .open }
        else if searching { self = hasHits ? .hit : .dimmed }
        else { self = .rest }
    }

    var ink: Color {
        switch self {
        case .open, .hit: TranscriberTheme.textPrimary
        case .rest: TranscriberTheme.textSecondary
        case .dimmed: TranscriberTheme.textTertiary
        }
    }

    var weight: Font.Weight { self == .open ? .medium : .regular }
}

// MARK: - PERMISSION READING
/// What one question to macOS says about the grants.
struct SettingsPermissionReading: Equatable {
    var permissions: InteractionPermissionSnapshot
    var calendarGranted: Bool

    @MainActor
    static func system() -> Self {
        .init(permissions: .captureSystemSnapshot(), calendarGranted: CalendarPermissionState().granted)
    }

    /// Keyed by the titles the Permissions rows carry. System Audio is left out, because asking
    /// for it can raise the system prompt. Its search row reads Checked in General instead.
    var grants: [String: Bool] {
        ["Microphone": permissions.microphone, "Accessibility": permissions.accessibility,
         "Input Monitoring": permissions.inputMonitoring, "Screen Recording": permissions.screenRecording,
         "Calendars": calendarGranted]
    }
}

// MARK: - 8. SEARCH RESULTS
/// The results of a window search: the settings rows under their headings, each with its live
/// control, then the shortcuts that match with their keys.
struct SettingsWindowResults: View {
    let search: SettingsWindowSearch
    let query: String
    let settingLabels: [String: String]
    var definitions: [TranscriberSetting] = []
    var settingValues: [String: String] = [:]
    let controller: TranscriberController
    let onOpen: (SettingsDestination, String?) -> Void
    let onOpenShortcut: (ShortcutsTableEntry) -> Void
    var onClear: (() -> Void)? = nil

    var target: SettingsResultTarget?
    var onReveal: () -> Void = {}
    /// True on the Settings page, where each source group sits in a card like the form.
    var inCards = false
    /// The page's one reading of the grants.
    var reading: SettingsPermissionReading? = nil
    var onGrant: ((String) -> Void)? = nil
    /// The width of a section that lists the matches under its own rows. There they draw without
    /// the header and the scroll view, which are the section's.
    var embeddedWidth: CGFloat? = nil
    @Environment(\.transcriberPageWidth) private var pageWidth

    private var permissions: OnboardingPermissionSnapshot? {
        reading?.permissions.onboardingSnapshot
            ?? controller.appState.interactionPermissionSnapshot?.onboardingSnapshot
            ?? controller.liveOnboardingPermissionSnapshot()
    }

    var body: some View {
        if let embeddedWidth {
            groups.environment(\.settingsStacksControls, SettingsLayout.stacksControls(contentWidth: embeddedWidth))
        } else {
            page
        }
    }

    private var page: some View {
        VStack(spacing: 0) {
            // The header stands outside the scroll view, so it leaves the room the form's
            // always-visible scroll bar takes and ends on the same edge.
            settingsColumn(header)
                .padding(.trailing, inCards ? Self.scrollerRoom() : 0)
            if search.isEmpty {
            TranscriberEmptyState(symbol: "magnifyingglass", title: "No settings found",
                             detail: "Try another word or clear your search.") {
                if let onClear {
                    Button(action: onClear) { TranscriberButtonLabel("Clear search") }
                        .buttonStyle(.transcriber(.primary, size: .regular))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, SettingsWindowSearchMetrics.emptyStateTopInset)
            .frame(maxHeight: .infinity, alignment: .top)
        } else {
            GeometryReader { viewport in
            ScrollViewReader { proxy in
            ScrollView {
                settingsColumn(groups.padding(.bottom, SettingsWindowSearchMetrics.resultsBottomInset))
                // A list too short to scroll would take back the room an always-visible scroll bar
                // leaves in the header, and its cards would end past it.
                .frame(minHeight: inCards && Self.scrollerRoom() > 0 ? viewport.size.height + 1 : nil,
                       alignment: .top)
                .environment(\.settingsStacksControls, inCards && SettingsLayout.stacksControls(
                    contentWidth: min(viewport.size.width - 2 * TranscriberFluidLength.pageGutter.points(width: pageWidth),
                                      SettingsPageMetrics.formWidth)))
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Matching settings and shortcuts")
            .onChange(of: target?.id, initial: true) { _, id in
                if let id { proxy.scrollTo(id) }
            }
            }
            }
            }
        }
    }

    /// The found settings under their headings, then the found shortcuts under their areas.
    private var groups: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !search.sections.isEmpty {
                SettingsSearchResults(sections: search.sections, query: query, settingLabels: settingLabels,
                                      controller: controller, onOpen: onOpen, scrolls: false, onClear: onClear,
                                      permissions: permissions, definitions: definitions,
                                      config: controller.appState.config, settingValues: settingValues,
                                      onOpenModel: { onOpen($0, nil) }, selectedID: target?.id,
                                      inCards: inCards, grants: reading?.grants ?? [:],
                                      onGrant: onGrant)
            }
            ForEach(search.shortcutGroups) { group in
                SettingsSectionHeading(title: group.title)
                    .padding(.leading, rem(SettingsFormMetrics.cardHeadingInset))
                    .padding(.top, rem(SettingsFormMetrics.cardHeadingTopSpacing))
                    .padding(.bottom, rem(SettingsFormMetrics.cardHeadingBottomSpacing))
                    .padding(.horizontal, inCards ? 0 : rem(SettingsFormMetrics.resultListInset))
                    .accessibilityIdentifier("settings.result.shortcuts.\(group.area)")
                SettingsResultGroup(inCard: inCards) {
                    ForEach(group.entries) { entry in
                        shortcutRow(entry, isSelected: target?.shortcut?.id == entry.id)
                            .id("shortcut/\(entry.id)")
                    }
                }
            }
        }
    }

    /// The named header above the results: the query in quotes with its record count, then the
    /// Go to setting hint with its Return cap while a target can open, and the Clear hint with its
    /// Escape cap.
    private var header: some View {
        let header = search.header
        return HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                Text(header.quotedQuery)
                    .font(TranscriberTheme.title2())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                Text(header.countLabel)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize()
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(header.title)
            .accessibilityIdentifier("settings.search.header")
            Spacer(minLength: TranscriberTheme.spacing8)
            if let goTo = target == nil ? nil : header.goToLabel {
                Button(action: onReveal) {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        Text(goTo)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                        TranscriberKeyCap(glyph: "↵")
                    }
                }
                .buttonStyle(.transcriber(.quiet, compresses: false))
                .accessibilityLabel("\(goTo), \(target?.title ?? ""), Return")
            }
            if let onClear {
                Button(action: onClear) {
                    HStack(spacing: TranscriberTheme.spacing6) {
                        Text(header.clearHint)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                        TranscriberKeyCap(glyph: "esc")
                    }
                }
                .buttonStyle(.transcriber(.quiet, compresses: false))
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, inCards ? 0 : rem(SettingsFormMetrics.resultListInset))
        .padding(.top, TranscriberTheme.spacing24)
        .padding(.bottom, TranscriberTheme.spacing8)
    }

    /// The form's own column: its width, centred, with the page's gutter, so a found card's edges
    /// stand where the form's cards do.
    @ViewBuilder
    private func settingsColumn(_ content: some View) -> some View {
        if inCards {
            content
                .frame(maxWidth: SettingsPageMetrics.formWidth)
                .padding(.horizontal, TranscriberFluidLength.pageGutter.points(width: pageWidth))
                .frame(maxWidth: .infinity)
        } else {
            content
        }
    }

    /// The width an always-visible scroll bar takes inside a scroll view, zero for overlay bars.
    static func scrollerRoom(scrollerStyle: NSScroller.Style = NSScroller.preferredScrollerStyle) -> CGFloat {
        scrollerStyle == .legacy ? NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy) : 0
    }

    private func shortcutRow(_ entry: ShortcutsTableEntry, isSelected: Bool) -> some View {
        let result = ShortcutsTableLogic.searchResult(for: entry, config: controller.appState.config,
                                                      definitions: definitions, permissions: permissions)
        let terms = TranscriberSearchHighlightLogic.terms(in: query)
        let availabilityInk: Color = switch result.availabilityKind {
        case .on: TranscriberTheme.successText
        case .blocked: TranscriberTheme.warningText
        case .fixed, .off: TranscriberTheme.textSecondary
        }
        return Button { onOpenShortcut(entry) } label: {
            HStack(spacing: rem(SettingsFormMetrics.resultColumnSpacing)) {
                TranscriberSearchHighlight(entry.title, terms: terms)
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(result.scope)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Text(result.availability)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(availabilityInk)
                // The same key cap the Shortcuts table and every key hint draw, so a found
                // shortcut reads exactly as it does on its tab.
                if !result.keyCap.isEmpty {
                    TranscriberKeyCap(glyph: result.keyCap)
                }
                SettingsResultChevron()
            }
            .padding(.horizontal, rem(SettingsFormMetrics.resultRowInset))
            .padding(.vertical, rem(SettingsFormMetrics.resultRowVerticalInset))
            .contentShape(Rectangle())
        }
        .buttonStyle(.transcriber(.quiet, compresses: false))
        // The plate stands outside the button, so the shared hover and press fills draw over it.
        .background(isSelected ? TranscriberTheme.surfaceSelected : .clear,
                    in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        // In cards the group carries the list inset, so the row's plate stays inside the card.
        .padding(.horizontal, inCards ? 0 : rem(SettingsFormMetrics.resultListInset))
        .accessibilityLabel(result.detail.isEmpty ? result.title : "\(result.title), \(result.detail)")
        .accessibilityHint("Opens Shortcuts")
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("Settings page", traits: .fixedLayout(width: 940, height: 640)) {
    let library = SampleLibrary.preview { library in
        library.controller.settingsAvailabilityScan = { _ in SettingsModelAvailability() }
    }
    return SettingsPageView(appState: library.controller.appState, controller: library.controller)
}
#endif

// MARK: - SETTINGS PAGE SEARCH METRICS
/// Local insets for the settings page search empty state and results list. The theme applies
/// the window zoom when it reads a length.
private enum SettingsWindowSearchMetrics {
    static var emptyStateTopInset: CGFloat { rem(48) }
    static var resultsBottomInset: CGFloat { rem(10) }
}
