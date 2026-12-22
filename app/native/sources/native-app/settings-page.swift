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
/// The in-page section navigation: one full-width row of section tabs with the settings search
/// at its trailing edge. Lengths are unzoomed points, scaled by the theme's rem.
enum SettingsPageMetrics {
    static var navigationHeight: CGFloat { rem(64) }
    static var navigationInset: CGFloat { TranscriberTheme.spacing16 }
    static var searchWidth: CGFloat { rem(190) }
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

// MARK: - 6. PAGE CONTENT
/// The Settings page: its own section navigation and search field over the open section, or
/// over the search results while a query runs.
struct SettingsPageView: View {
    let appState: AppState
    let controller: TranscriberController
    @Environment(\.transcriberPresetSearch) private var presetSearch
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
            sectionNavigation(search)
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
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
        .background(TranscriberTheme.backgroundBase)
        .environment(\.transcriberSettingDefinitions, definitions)
        // The rows and lists inside open their item menus in this window.
        .overlay { TranscriberItemContextMenuPresenter() }
        .onAppear {
            if let presetSearch { query = presetSearch }
            if let presetShortcuts {
                shortcutsPreset = presetShortcuts
                shortcutsGeneration &+= 1
            }
        }
        .onChange(of: appState.selectedSettingsTab) { _, tab in
            SettingsWindowStore().lastTab = tab
        }
        .onChange(of: appState.settingsSearchFocusRequest) { _, _ in
            searchFocused = true
        }
    }

    // MARK: Section navigation
    /// The page's own section navigation: the eight sections as one tab row with the settings
    /// search at the trailing edge.
    private func sectionNavigation(_ search: SettingsWindowSearch) -> some View {
        let hits = search.hits
        let searching = !trimmedQuery.isEmpty
        let tabs = SettingsTab.allCases.map { tab in
            TranscriberToolbarTab(id: tab, title: tab.title, symbol: tab.symbol,
                             badge: searching ? hits[tab].map { .count($0) } : updateBadge(tab),
                             isDimmed: searching && hits[tab] == nil)
        }
        return HStack(spacing: TranscriberTheme.spacing12) {
            TranscriberToolbarTabs(tabs: tabs, selection: tabSelection, accessibilityLabel: "Settings sections")
            Spacer(minLength: TranscriberTheme.spacing8)
            TranscriberSearchField("Search settings…", text: $query, isFocused: $searchFocused,
                              accessibilityLabel: "Search settings and shortcuts",
                              accessibilityIdentifier: "settings.page.search",
                              onSubmit: openFirst(search))
                .padding(.horizontal, TranscriberTheme.spacing8)
                .frame(width: SettingsPageMetrics.searchWidth, height: TranscriberTheme.controlHeight)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        }
        .padding(.horizontal, SettingsPageMetrics.navigationInset)
        .frame(height: SettingsPageMetrics.navigationHeight)
        .background(TranscriberTheme.backgroundDeep)
    }

    /// A pick in the section navigation opens the section and ends a search, so it shows its page.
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
    private func windowSearch(definitions: [TranscriberSetting]) -> SettingsWindowSearch {
        guard !trimmedQuery.isEmpty else { return .empty }
        let cotypistAvailable = appState.settingsModelAvailability.cotypistAvailable
        return SettingsWindowSearch(query: trimmedQuery, hiding: cotypistAvailable ? [] : ["Cotypist"],
                                    settingLabels: Self.labels(definitions),
                                    shortcutEntries: ShortcutsTableLogic.entries(config: appState.config,
                                                                                 menu: ShortcutsMenuSource.mainMenu),
                                    config: appState.config)
    }

    private static func labels(_ definitions: [TranscriberSetting]) -> [String: String] {
        Dictionary(definitions.map { ($0.id, $0.label) }, uniquingKeysWith: { first, _ in first })
    }

    /// The readable current value of every setting definition, so a model hit can show the label
    /// its tab shows instead of a raw identifier.
    private static func settingValues(_ definitions: [TranscriberSetting], config: AppConfig) -> [String: String] {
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
    var definitions: [TranscriberSetting] = []
    var settingValues: [String: String] = [:]
    let controller: TranscriberController
    let onOpen: (SettingsDestination, String?) -> Void
    let onOpenShortcut: (ShortcutsTableEntry) -> Void
    var onClear: (() -> Void)? = nil

    private var permissions: OnboardingPermissionSnapshot? {
        controller.appState.interactionPermissionSnapshot?.onboardingSnapshot
            ?? controller.liveOnboardingPermissionSnapshot()
    }

    var body: some View {
        if search.isEmpty {
            TranscriberEmptyState(symbol: "magnifyingglass", title: "No matching settings or shortcuts",
                             detail: "Try another word") {
                if let onClear {
                    Button("Clear search", action: onClear)
                        .buttonStyle(.transcriber(.secondary))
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
                        TranscriberListSectionHeader(title: group.title)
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
        return HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing12) {
            Text(header.title)
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityIdentifier("settings.search.header")
            Spacer(minLength: TranscriberTheme.spacing8)
            if let returnLabel = header.returnLabel {
                HStack(spacing: TranscriberTheme.spacing6) {
                    Text(returnLabel)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    TranscriberKeyCap(glyph: "↵")
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(returnLabel), Return")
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
        .padding(.horizontal, rem(SettingsFormMetrics.resultListInset))
        .padding(.top, TranscriberTheme.spacing16)
        .padding(.bottom, TranscriberTheme.spacing8)
    }

    private func shortcutRow(_ entry: ShortcutsTableEntry) -> some View {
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
        .buttonStyle(.plain)
        .padding(.horizontal, rem(SettingsFormMetrics.resultListInset))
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
