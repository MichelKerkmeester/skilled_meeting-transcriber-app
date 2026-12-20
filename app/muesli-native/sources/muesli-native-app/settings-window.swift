// ───────────────────────────────────────────────────────────────
// MODULE: Settings Window
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Settings, Models, Shortcuts and About live in one separate window, as Raycast's settings do.
// It has a toolbar of tabs with a search over every setting, Command-comma opens it, Escape or
// Command-W closes it, and it shows the last tab again on the next open. The main window keeps the
// pages that hold the operator's own content. The panes inside are the same views the main
// window drew before, so a setting reads and applies exactly as it did.
import AppKit
import Foundation
import Observation
import SwiftUI
import MuesliCore

// MARK: - 1. TABS
/// The toolbar tabs of the Settings window, in their order.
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
        case .meetings: "person.2"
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

    /// The main window destinations that moved into this window. Their `DashboardTab` cases stay,
    /// so a saved state, a View menu item or a scripted `ui navigate` name still resolves, and
    /// each opens the window instead: Settings on its last tab, the others on their own tab.
    static func opens(_ tab: DashboardTab) -> Bool {
        tab == .settings || tab == .models || tab == .shortcuts || tab == .about
    }

    /// The tab a moved destination opens on, or nil for Settings, which opens on the last tab.
    init?(movedPage tab: DashboardTab) {
        switch tab {
        case .models: self = .models
        case .shortcuts: self = .shortcuts
        case .about: self = .about
        default: return nil
        }
    }
}

// MARK: - 2. LAST TAB STORE
/// The tab the window last showed. Local presentation, like the zoom and the sidebar order:
/// kept in UserDefaults, never in config.json. An unknown or missing value opens General.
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
enum SettingsWindowMetrics {
    /// The window at 100 percent. The Models tab needs about 590 points for its list beside its
    /// detail pane, so 940 keeps both side by side with room for the size column.
    static let baseSize = CGSize(width: 940, height: 640)
    static let toolbarHeight: CGFloat = 64
    static let searchWidth: CGFloat = 190
    /// Room for the traffic lights before the first tab.
    static let trafficLightInset: CGFloat = 78

    /// The window's content at a zoom step: the base grown by the factor, clamped to the screen,
    /// never below the base.
    static func contentSize(factor: CGFloat, visible: CGSize?) -> CGSize {
        MuesliZoomWindowSizing.contentSize(base: baseSize, factor: factor, visible: visible)
    }
}

// MARK: - 4. ESCAPE AND TITLE
/// What Escape does when it reaches the window's search field: a query clears first, and an
/// empty field closes the window. Escape anywhere else in the window closes it, unless a page
/// took it first, such as the shortcut recorder cancelling a recording or a list clearing its
/// own search.
enum SettingsWindowEscape {
    enum Action: Equatable { case clearQuery, closeWindow }

    static func action(query: String) -> Action {
        // The clear-then-close rule is the shared search field's own, so it is written once.
        switch MuesliSearchFieldLogic.escape(text: query) {
        case .clear: return .clearQuery
        case .release: return .closeWindow
        }
    }
}

/// Where Command-F searches. Find belongs to the window in front: in the Settings window it
/// focuses the window's own search, and it never pulls the main window forward over it.
@MainActor
enum SettingsWindowFind {
    static func searchesSettings(keyWindow: NSWindow?) -> Bool {
        keyWindow?.identifier == SettingsWindowController.windowIdentifier
    }
}

enum SettingsWindowTitle {
    /// The window title follows the tab, and reads Search while a query runs.
    static func title(tab: SettingsTab, query: String) -> String {
        query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? tab.title : "Search"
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
         shortcutEntries: [ShortcutsTableEntry], config: AppConfig) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        queryText = trimmed
        guard !trimmed.isEmpty else { self = .empty; return }
        sections = SettingsSearchIndex.sections(trimmed, hiding: hidden, settingLabels: settingLabels)
        shortcuts = ShortcutsTableLogic.sections(shortcutEntries, query: trimmed, config: config).flatMap(\.entries)
    }

    var isEmpty: Bool { sections.isEmpty && shortcuts.isEmpty }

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

// MARK: - 6. HOSTED ENVIRONMENT
private struct SettingsWindowHostedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True inside the Settings window, where a pane counts as shown whatever page the main
    /// window holds.
    var settingsWindowHosted: Bool {
        get { self[SettingsWindowHostedKey.self] }
        set { self[SettingsWindowHostedKey.self] = newValue }
    }
}

// MARK: - 7. WINDOW CONTENT
/// The window's one frame: the toolbar of tabs and the search field over the open tab, or over
/// the search results while a query runs.
struct SettingsWindowContent: View {
    let appState: AppState
    let controller: MuesliController
    var onClose: () -> Void = {}
    var onTitleChange: (String) -> Void = { _ in }
    @Environment(\.muesliPresetSearch) private var presetSearch
    @Environment(\.shortcutsRenderPreview) private var presetShortcuts
    @State private var query = ""
    @State private var shortcutsPreset: ShortcutsRenderPreview?
    @State private var shortcutsGeneration = 0
    @State private var presentationCatalog = SettingsPresentationCatalog()
    @FocusState private var searchFocused: Bool

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        let definitions = presentationCatalog.definitions(for: controller)
        let search = windowSearch(definitions: definitions)
        let settingValues = Self.settingValues(definitions, config: appState.config)
        VStack(spacing: 0) {
            toolbar(search)
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .accessibilityHidden(true)
            Group {
                if trimmedQuery.isEmpty {
                    page
                } else {
                    SettingsWindowResults(search: search, query: trimmedQuery,
                                          settingLabels: Self.labels(definitions),
                                          definitions: definitions,
                                          settingValues: settingValues,
                                          controller: controller, onOpen: open, onOpenShortcut: openShortcut,
                                          onClear: { query = "" })
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(MuesliTheme.backgroundBase)
        .environment(\.settingsWindowHosted, true)
        .environment(\.muesliSettingDefinitions, definitions)
        // The rows and lists inside open their item menus in this window.
        .overlay { MuesliItemContextMenuPresenter() }
        .onAppear {
            if let presetSearch { query = presetSearch }
            if let presetShortcuts {
                shortcutsPreset = presetShortcuts
                shortcutsGeneration &+= 1
            }
            onTitleChange(SettingsWindowTitle.title(tab: appState.selectedSettingsTab, query: query))
        }
        .onChange(of: appState.selectedSettingsTab) { _, tab in
            onTitleChange(SettingsWindowTitle.title(tab: tab, query: query))
        }
        .onChange(of: appState.settingsSearchFocusRequest) { _, _ in
            searchFocused = true
        }
        .onChange(of: query) { _, text in
            onTitleChange(SettingsWindowTitle.title(tab: appState.selectedSettingsTab, query: text))
        }
    }

    // MARK: Toolbar
    private func toolbar(_ search: SettingsWindowSearch) -> some View {
        let hits = search.hits
        let searching = !trimmedQuery.isEmpty
        let tabs = SettingsTab.allCases.map { tab in
            MuesliToolbarTab(id: tab, title: tab.title, symbol: tab.symbol,
                             badge: searching ? hits[tab].map { .count($0) } : updateBadge(tab),
                             isDimmed: searching && hits[tab] == nil)
        }
        return HStack(spacing: MuesliTheme.spacing12) {
            MuesliToolbarTabs(tabs: tabs, selection: tabSelection, accessibilityLabel: "Settings tabs")
            Spacer(minLength: MuesliTheme.spacing8)
            MuesliSearchField("Search settings…", text: $query, isFocused: $searchFocused,
                              accessibilityLabel: "Search settings and shortcuts",
                              accessibilityIdentifier: "settings.window.search",
                              onSubmit: openFirst(search),
                              onEmptyEscape: onClose)
                .padding(.horizontal, MuesliTheme.spacing8)
                .frame(width: rem(SettingsWindowMetrics.searchWidth), height: MuesliTheme.controlHeight)
                .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        }
        .padding(.leading, rem(SettingsWindowMetrics.trafficLightInset))
        .padding(.trailing, MuesliTheme.spacing16)
        .frame(height: rem(SettingsWindowMetrics.toolbarHeight))
        .background(MuesliTheme.backgroundDeep)
    }

    /// A pick in the toolbar opens the tab and ends a search, so the tab shows its page.
    private var tabSelection: Binding<SettingsTab> {
        Binding(get: { appState.selectedSettingsTab }, set: { tab in
            query = ""
            appState.settingsOpenedFrom = nil
            appState.selectedSettingsTab = tab
            if let pane = tab.pane { appState.selectedSettingsPane = pane }
        })
    }

    /// The update dots move with their rows: the app update on About, a cleanup model update on
    /// Models.
    private func updateBadge(_ tab: SettingsTab) -> MuesliToolbarTab<SettingsTab>.Badge? {
        switch tab {
        case .about where MuesliUpdateBadge.appUpdatePending(appState.sparkleUpdateStatus):
            return .dot(accessibilityLabel: "Update available")
        case .models where !appState.modelLibrary.cleanupModelUpdates.isEmpty:
            return .dot(accessibilityLabel: "Cleanup model update available")
        default:
            return nil
        }
    }

    // MARK: Page
    @ViewBuilder
    private var page: some View {
        switch appState.selectedSettingsTab {
        case .general, .dictation, .meetings, .appearance, .experimental:
            SettingsView(appState: appState, controller: controller)
        case .models:
            ModelsView(appState: appState, controller: controller)
        case .shortcuts:
            ShortcutsView(appState: appState, controller: controller)
                .environment(\.shortcutsRenderPreview, shortcutsPreset)
                .id(shortcutsGeneration)
        case .about:
            AboutView(
                appState: appState,
                onShare: { controller.openContributionSidebarShare($0) },
                onOpenManualDiagnosticReport: { controller.openManualDiagnosticReport() },
                onSetAutomaticDiagnosticIssuePrompts: { controller.setAutomaticDiagnosticIssuePrompts($0) },
                onOpenUpdater: { controller.checkForUpdates() }
            )
        }
    }

    // MARK: Search
    private func windowSearch(definitions: [MuesliSetting]) -> SettingsWindowSearch {
        guard !trimmedQuery.isEmpty else { return .empty }
        let cotypistAvailable = appState.settingsModelAvailability.cotypistAvailable
        return SettingsWindowSearch(query: trimmedQuery, hiding: cotypistAvailable ? [] : ["Cotypist"],
                                    settingLabels: Self.labels(definitions),
                                    shortcutEntries: ShortcutsTableLogic.entries(config: appState.config,
                                                                                 menu: ShortcutsMenuSource.mainMenu),
                                    config: appState.config)
    }

    private static func labels(_ definitions: [MuesliSetting]) -> [String: String] {
        Dictionary(definitions.map { ($0.id, $0.label) }, uniquingKeysWith: { first, _ in first })
    }

    /// The readable current value of every setting definition, so a model hit can show the label
    /// its tab shows instead of a raw identifier.
    private static func settingValues(_ definitions: [MuesliSetting], config: AppConfig) -> [String: String] {
        Dictionary(definitions.map { setting in
            let snapshot = setting.snapshot(config: config, source: .manualUI)
            return (setting.id, setting.choice(for: snapshot.current)?.label ?? snapshot.current)
        }, uniquingKeysWith: { first, _ in first })
    }

    private func openFirst(_ search: SettingsWindowSearch) -> () -> Void {
        {
            guard let first = search.firstDestination else { return }
            if first.destination == .shortcuts, let entry = search.shortcuts.first {
                openShortcut(entry)
            } else {
                open(first.destination, first.anchor)
            }
        }
    }

    private func open(_ destination: SettingsDestination, _ anchor: String?) {
        let found = trimmedQuery
        query = ""
        if destination == .shortcuts { shortcutsPreset = ShortcutsRenderPreview(query: found) }
        SettingsSearchIndex.open(destination, anchor: anchor, appState: appState)
    }

    /// A shortcut hit opens the Shortcuts table filtered to the query, the row selected.
    private func openShortcut(_ entry: ShortcutsTableEntry) {
        let found = trimmedQuery
        query = ""
        shortcutsPreset = ShortcutsRenderPreview(query: found, selection: entry.id)
        shortcutsGeneration &+= 1
        SettingsSearchIndex.open(.shortcuts, appState: appState)
    }
}

// MARK: - 8. SEARCH RESULTS
/// The results of a window search: the settings rows under their headings, each with its live
/// control, then the shortcuts that match with their keys.
struct SettingsWindowResults: View {
    let search: SettingsWindowSearch
    let query: String
    let settingLabels: [String: String]
    var definitions: [MuesliSetting] = []
    var settingValues: [String: String] = [:]
    let controller: MuesliController
    let onOpen: (SettingsDestination, String?) -> Void
    let onOpenShortcut: (ShortcutsTableEntry) -> Void
    var onClear: (() -> Void)? = nil

    private var permissions: OnboardingPermissionSnapshot? {
        controller.appState.interactionPermissionSnapshot?.onboardingSnapshot
            ?? controller.liveOnboardingPermissionSnapshot()
    }

    var body: some View {
        if search.isEmpty {
            MuesliEmptyState(symbol: "magnifyingglass", title: "No matching settings or shortcuts",
                             detail: "Try another word") {
                if let onClear {
                    Button("Clear search", action: onClear)
                        .buttonStyle(.muesli(.secondary))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, SettingsWindowSearchMetrics.emptyStateTopInset)
            .frame(maxHeight: .infinity, alignment: .top)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    if !search.sections.isEmpty {
                        SettingsSearchResults(sections: search.sections, query: query, settingLabels: settingLabels,
                                              controller: controller, onOpen: onOpen, scrolls: false, onClear: onClear,
                                              permissions: permissions, definitions: definitions,
                                              config: controller.appState.config, settingValues: settingValues,
                                              onOpenModel: { onOpen($0, nil) })
                    }
                    ForEach(search.shortcutGroups) { group in
                        MuesliListSectionHeader(title: group.title)
                            .padding(.horizontal, rem(SettingsFormMetrics.resultListInset))
                            .accessibilityIdentifier("settings.result.shortcuts.\(group.area)")
                        ForEach(group.entries) { entry in
                            shortcutRow(entry)
                        }
                    }
                }
                .padding(.bottom, SettingsWindowSearchMetrics.resultsBottomInset)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Matching settings and shortcuts")
        }
    }

    /// The named header above the results: the query and total, the title Return opens with its
    /// key cap and the Clear hint with its Escape cap.
    private var header: some View {
        let header = search.header
        return HStack(alignment: .firstTextBaseline, spacing: MuesliTheme.spacing12) {
            Text(header.title)
                .font(MuesliTheme.headline())
                .foregroundStyle(MuesliTheme.textPrimary)
                .accessibilityIdentifier("settings.search.header")
            Spacer(minLength: MuesliTheme.spacing8)
            if let returnLabel = header.returnLabel {
                HStack(spacing: MuesliTheme.spacing6) {
                    Text(returnLabel)
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                    MuesliKeyCap(glyph: "↵")
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(returnLabel), Return")
            }
            if let onClear {
                Button(action: onClear) {
                    HStack(spacing: MuesliTheme.spacing6) {
                        Text(header.clearHint)
                            .font(MuesliTheme.caption())
                            .foregroundStyle(MuesliTheme.textSecondary)
                        MuesliKeyCap(glyph: "esc")
                    }
                }
                .buttonStyle(.muesli(.quiet, compresses: false))
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, rem(SettingsFormMetrics.resultListInset))
        .padding(.top, MuesliTheme.spacing16)
        .padding(.bottom, MuesliTheme.spacing8)
    }

    private func shortcutRow(_ entry: ShortcutsTableEntry) -> some View {
        let result = ShortcutsTableLogic.searchResult(for: entry, config: controller.appState.config,
                                                      definitions: definitions, permissions: permissions)
        let terms = MuesliSearchHighlightLogic.terms(in: query)
        let availabilityInk: Color = switch result.availabilityKind {
        case .on: MuesliTheme.successText
        case .blocked: MuesliTheme.warningText
        case .fixed, .off: MuesliTheme.textSecondary
        }
        return Button { onOpenShortcut(entry) } label: {
            HStack(spacing: rem(SettingsFormMetrics.resultColumnSpacing)) {
                MuesliSearchHighlight(entry.title, terms: terms)
                    .font(MuesliTheme.body())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(result.scope)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                Text(result.availability)
                    .font(MuesliTheme.caption())
                    .foregroundStyle(availabilityInk)
                // The same key cap the Shortcuts table and every key hint draw, so a found
                // shortcut reads exactly as it does on its tab.
                if !result.keyCap.isEmpty {
                    MuesliKeyCap(glyph: result.keyCap)
                }
                SettingsResultChevron()
            }
            .padding(.horizontal, rem(SettingsFormMetrics.resultRowInset))
            .padding(.vertical, rem(SettingsFormMetrics.resultRowVerticalInset))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, rem(SettingsFormMetrics.resultListInset))
        .accessibilityLabel(result.detail.isEmpty ? result.title : "\(result.title), \(result.detail)")
        .accessibilityHint("Opens Shortcuts")
    }
}

// MARK: - 9. WINDOW
/// The settings window answers Escape through the responder chain, so a page or a field that
/// takes Escape first, such as the shortcut recorder or a list's own search, keeps it.
final class SettingsPanelWindow: NSWindow {
    override func cancelOperation(_ sender: Any?) {
        performClose(sender)
    }

    /// A bare Escape that no view, field or key monitor took reaches the window last, so it
    /// closes the window as the cancel action does.
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53, event.modifierFlags.intersection(.deviceIndependentFlagsMask).isEmpty {
            cancelOperation(nil)
        } else {
            super.keyDown(with: event)
        }
    }
}

// MARK: - 10. WINDOW CONTROLLER
/// One Settings window, opened by Command-comma, the app and menu bar menus, the sidebar's
/// Settings row and every deep link. Minimize and zoom are dimmed, it reopens on the last tab,
/// centres on the screen of the window in front, and follows the main window's zoom.
@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    static let windowIdentifier = NSUserInterfaceItemIdentifier("muesli.settings")
    let controller: MuesliController
    private let store: SettingsWindowStore
    private var window: SettingsPanelWindow?
    private var zoomObserver: NSObjectProtocol?

    var presentationWindow: NSWindow? { window }
    var isShowing: Bool { window?.isVisible == true }

    init(controller: MuesliController, defaults: UserDefaults = .standard) {
        self.controller = controller
        self.store = SettingsWindowStore(defaults: defaults)
        super.init()
    }

    /// The tab the window opens on when no caller names one.
    var lastTab: SettingsTab { store.lastTab }

    func show() {
        _ = NSApplication.shared
        if window == nil { buildWindow() }
        guard let window else { return }
        store.lastTab = controller.appState.selectedSettingsTab
        window.appearance = NSAppearance(named: MuesliTheme.appKitAppearanceName)
        window.backgroundColor = MuesliTheme.backgroundDeepNSColor
        if !window.isVisible {
            applyZoom(to: window)
            centre(window)
        }
        if NSApplication.shared.isActive {
            window.makeKeyAndOrderFront(nil)
        } else {
            NSApplication.shared.activate()
            window.makeKeyAndOrderFront(nil)
        }
    }

    func close() {
        window?.close()
    }

    func windowWillClose(_ notification: Notification) {
        store.lastTab = controller.appState.selectedSettingsTab
        controller.appState.settingsOpenedFrom = nil
    }

    private func centre(_ window: NSWindow) {
        let screen = NSApp.keyWindow?.screen ?? NSApp.mainWindow?.screen ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { window.center(); return }
        let size = window.frame.size
        window.setFrameOrigin(NSPoint(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2))
    }

    private func applyZoom(to window: NSWindow) {
        let visible = (window.screen ?? NSScreen.main)?.visibleFrame.size
        let size = SettingsWindowMetrics.contentSize(factor: MuesliTheme.zoom.factor, visible: visible)
        window.setContentSize(size)
        window.contentMinSize = size
        window.contentMaxSize = size
    }

    private func buildWindow() {
        let size = SettingsWindowMetrics.contentSize(factor: MuesliTheme.zoom.factor,
                                                     visible: NSScreen.main?.visibleFrame.size)
        let window = SettingsPanelWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.identifier = Self.windowIdentifier
        window.title = controller.appState.selectedSettingsTab.title
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.collectionBehavior = [.fullScreenNone, .moveToActiveSpace]
        window.tabbingMode = .disallowed
        // Settings applies every change at once, so there is nothing to keep minimized or zoomed.
        window.standardWindowButton(.miniaturizeButton)?.isEnabled = false
        window.standardWindowButton(.zoomButton)?.isEnabled = false
        window.backgroundColor = MuesliTheme.backgroundDeepNSColor
        window.appearance = NSAppearance(named: MuesliTheme.appKitAppearanceName)
        let content = SettingsWindowContent(
            appState: controller.appState,
            controller: controller,
            onClose: { [weak self] in self?.close() },
            onTitleChange: { [weak window] title in window?.title = title }
        )
        window.contentView = NSHostingView(rootView: content)
        self.window = window
        zoomObserver = NotificationCenter.default.addObserver(forName: MuesliZoom.didChangeNotification, object: nil,
                                                              queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let window = self.window else { return }
                self.applyZoom(to: window)
            }
        }
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("Settings window", traits: .fixedLayout(width: 940, height: 640)) {
    let library = SampleLibrary.preview { library in
        library.controller.settingsAvailabilityScan = { _ in SettingsModelAvailability() }
    }
    return SettingsWindowContent(appState: library.controller.appState, controller: library.controller)
}
#endif

// MARK: - SETTINGS WINDOW SEARCH METRICS
/// Local insets for the settings window search empty state and results list. The theme applies
/// the window zoom when it reads a length.
private enum SettingsWindowSearchMetrics {
    static var emptyStateTopInset: CGFloat { rem(48) }
    static var resultsBottomInset: CGFloat { rem(10) }
}
