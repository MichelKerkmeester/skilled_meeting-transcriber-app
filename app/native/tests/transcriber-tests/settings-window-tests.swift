// ───────────────────────────────────────────────────────────────
// MODULE: Settings Window Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

private enum SettingsWindowTestSources {
    static func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/" + name)
        return try String(contentsOf: url, encoding: .utf8)
    }
}

// MARK: - 1. SECTIONS AND LAST SECTION
@Suite("Settings window tabs")
@MainActor
struct SettingsWindowTabsTests {
    @Test("The page section navigation holds the eight sections in order, each with a glyph")
    func tabOrder() {
        #expect(SettingsTab.allCases.map(\.title) == [
            "General", "Dictation", "Meetings", "Appearance", "Experimental", "Models", "Shortcuts", "About",
        ])
        #expect(Set(SettingsTab.allCases.map(\.symbol)).count == SettingsTab.allCases.count)
        #expect(SettingsTab.allCases.compactMap(\.pane) == SettingsPane.allCases)
    }

    @Test("Every destination opens the tab that holds it")
    func destinationTabs() {
        for pane in SettingsPane.allCases {
            #expect(SettingsTab(.pane(pane)).pane == pane)
        }
        for category in ModelsCategory.allCases {
            #expect(SettingsTab(.models(category)) == .models)
        }
        #expect(SettingsTab(.shortcuts) == .shortcuts)
        #expect(SettingsTab(.about) == .about)
    }

    @Test("The four destinations live in the Settings page, Settings on its last section, and the main pages stay pages")
    func movedPages() {
        #expect(DashboardTab.allCases.filter(SettingsTab.opens) == [.models, .shortcuts, .settings, .about])
        #expect(SettingsTab(movedPage: .settings) == nil)
        #expect(SettingsTab(movedPage: .models) == .models)
        #expect(SettingsTab(movedPage: .shortcuts) == .shortcuts)
        #expect(SettingsTab(movedPage: .about) == .about)
        #expect(SettingsTab(movedPage: .people) == nil)
        // Saved and scripted names still resolve.
        #expect(DashboardTab.restored("models") == .models)
    }

    @Test("The page reopens on the last section, and a missing or unknown value opens General")
    func lastTabStore() throws {
        let defaults = try #require(UserDefaults(suiteName: "settings-window-\(UUID())"))
        let store = SettingsWindowStore(defaults: defaults)
        #expect(store.lastTab == .general)
        store.lastTab = .shortcuts
        #expect(SettingsWindowStore(defaults: defaults).lastTab == .shortcuts)
        defaults.set("timeline", forKey: SettingsWindowStore.preferenceKey)
        #expect(store.lastTab == .general)
    }
}

// MARK: - 2. ROUTE, HISTORY AND SECTION NAVIGATION
@Suite("Settings window routing")
@MainActor
struct SettingsWindowRoutingTests {
    @Test("A deep link opens the Settings page on its section and heading, and keeps back and forward history")
    func deepLink() {
        let state = AppState()
        state.selectedTab = .meetings
        var presented = 0
        state.settingsPagePresenter = { presented += 1 }
        SettingsSearchIndex.open(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"),
                                 source: "Chat", appState: state)
        #expect(state.selectedTab == .settings)
        #expect(state.selectedSettingsTab == .meetings)
        #expect(state.settingsSearchAnchor == "settings.section.Meeting summaries")
        #expect(state.settingsOpenedFrom == "Chat")
        SettingsSearchIndex.open(.about, appState: state)
        #expect(state.selectedSettingsTab == .about)
        #expect(state.settingsOpenedFrom == nil)
        #expect(state.selectedTab == .settings)
        #expect(presented == 2)
        #expect(state.settingsPageBack())
        #expect(state.selectedSettingsTab == .meetings)
        #expect(state.settingsPageForward())
        #expect(state.selectedSettingsTab == .about)
    }

    @Test("Settings section history steps back and forward, drops forward on a new move and stops at the ends")
    func sectionHistory() {
        var history = SettingsSectionHistory()
        #expect(!history.canGoBack && !history.canGoForward)
        #expect(history.goBack() == nil && history.goForward() == nil)
        history.go(to: .dictation)
        history.go(to: .models)
        #expect(history.location == .models)
        #expect(history.canGoBack && !history.canGoForward)
        #expect(history.goBack() == .dictation)
        #expect(history.canGoForward)
        #expect(history.goForward() == .models)
        #expect(history.goBack() == .dictation)
        history.go(to: .shortcuts)
        #expect(history.location == .shortcuts)
        #expect(!history.canGoForward)
        // Moving to the section already shown adds no history step.
        history.go(to: .shortcuts)
        #expect(history.back == [.general, .dictation])
    }

    @Test("The Settings row opens About for an app update, the cleanup models for a model update, else the last tab")
    func updateBadgeRoute() throws {
        let appUpdate = try #require(TranscriberUpdateBadge.status(sparkle: .available(version: "9.9.9"), modelUpdates: 2))
        #expect(appUpdate.destination == .about)
        #expect(appUpdate.settingsDestination == .about)
        let readyUpdate = try #require(TranscriberUpdateBadge.status(sparkle: .downloaded(version: "9.9.9"), modelUpdates: 0))
        #expect(readyUpdate.state == .ready)
        #expect(readyUpdate.settingsDestination == .about)
        let modelUpdate = try #require(TranscriberUpdateBadge.status(sparkle: .upToDate, modelUpdates: 1))
        #expect(modelUpdate.destination == .models)
        #expect(modelUpdate.settingsDestination == .models(.postProcessing))
        #expect(TranscriberUpdateBadge.status(sparkle: .upToDate, modelUpdates: 0) == nil)
        #expect(TranscriberUpdateBadge.appUpdatePending(.available(version: "9.9.9")))
        #expect(TranscriberUpdateBadge.appUpdatePending(.downloaded(version: "9.9.9")))
        #expect(!TranscriberUpdateBadge.appUpdatePending(.upToDate))
    }

    @Test("The Settings page is a regular main window page with its own section navigation and search")
    func settingsPageIsANormalPage() throws {
        let detail = try SettingsWindowTestSources.source("dashboard-root-view.swift")
        #expect(detail.contains("SettingsPageView(appState: appState, controller: controller)"))
        let page = try SettingsWindowTestSources.source("settings-page.swift")
        #expect(page.contains("private func sectionNavigation("))
        #expect(page.contains("TranscriberToolbarTabs(tabs: tabs, selection: tabSelection"))
        #expect(page.contains("settings.page.search"))
        #expect(!page.contains("SettingsWindowController"))
        #expect(!page.contains("NSWindow("))
        let controller = try SettingsWindowTestSources.source("controller.swift")
        #expect(controller.contains("appState.selectedTab = .settings"))
        #expect(controller.contains("func settingsPageBack()"))
        #expect(controller.contains("func settingsPageForward()"))
    }

    @Test("A found row's text lines up with the form's, whatever the row pads")
    func resultInset() {
        #expect(SettingsFormMetrics.resultListInset + SettingsFormMetrics.resultRowInset
            == SettingsFormMetrics.formHorizontalInset)
        #expect(SettingsFormMetrics.resultListInset >= 0)
    }

    @Test("The section navigation metrics scale with the zoom from unzoomed points")
    func sectionNavigationMetrics() {
        #expect(SettingsPageMetrics.navigationHeight == rem(64))
        #expect(SettingsPageMetrics.navigationInset == TranscriberTheme.spacing16)
        #expect(SettingsPageMetrics.searchWidth == rem(190))
    }

    @Test("The page, the section navigation and the search add no native menu, pop-up or raw colour")
    func customControlsOnly() throws {
        for file in ["settings-page.swift", "design-system/molecules/toolbar-tabs.swift", "settings-section-list.swift"] {
            let text = try SettingsWindowTestSources.source(file)
            let native = text.range(of: #"(?<![A-Za-z])(Menu \{|Picker\(|NSMenu|NSPopUpButton)|\.contextMenu"#, options: .regularExpression)
            #expect(native == nil, "native menu in \(file)")
            #expect(!text.contains("Color(red:") && !text.contains("NSColor(") && !text.contains("Color(hex:"), "raw colour in \(file)")
        }
    }
}

// MARK: - 3. SEARCH
@Suite("Settings window search")
@MainActor
struct SettingsWindowSearchTests {
    private func search(_ query: String) -> SettingsWindowSearch {
        let config = AppConfig()
        return SettingsWindowSearch(query: query, shortcutEntries: ShortcutsTableLogic.entries(config: config, menu: nil),
                                    config: config)
    }

    @Test("An empty query finds nothing and opens nothing")
    func emptyQuery() {
        let found = search("   ")
        #expect(found.isEmpty)
        #expect(found.hits.isEmpty)
        #expect(found.firstDestination == nil)
    }

    @Test("One query counts its settings hits per tab and Return opens the first setting")
    func settingsHits() throws {
        let found = search("login")
        #expect(!found.sections.isEmpty)
        let first = try #require(found.firstDestination)
        #expect(first.destination == found.sections[0].entry.destination)
        #expect(first.anchor == found.sections[0].entry.anchor)
        let total = found.sections.reduce(0) { $0 + $1.hitCount }
        #expect(found.hits.filter { $0.key != .shortcuts }.values.reduce(0, +) == total)
    }

    @Test("A query also finds the shortcuts, counted on the Shortcuts tab")
    func shortcutHits() throws {
        let found = search("dictation")
        #expect(!found.shortcuts.isEmpty)
        #expect(found.hits[.shortcuts] == found.shortcuts.count)
        let onlyShortcuts = SettingsWindowSearch(sections: [], shortcuts: found.shortcuts)
        #expect(try #require(onlyShortcuts.firstDestination).destination == .shortcuts)
    }
}

// MARK: - 4. TOOLBAR TABS KEYBOARD
@Suite("Toolbar tabs keyboard")
struct TranscriberToolbarTabsKeysTests {
    @Test("Left and Right move one tab and wrap at the ends; Home and End jump")
    func arrows() {
        #expect(TranscriberToolbarTabsKeys.moved(from: 0, count: 8, key: .next) == 1)
        #expect(TranscriberToolbarTabsKeys.moved(from: 7, count: 8, key: .next) == 0)
        #expect(TranscriberToolbarTabsKeys.moved(from: 0, count: 8, key: .previous) == 7)
        #expect(TranscriberToolbarTabsKeys.moved(from: 4, count: 8, key: .first) == 0)
        #expect(TranscriberToolbarTabsKeys.moved(from: 4, count: 8, key: .last) == 7)
        #expect(TranscriberToolbarTabsKeys.moved(from: 3, count: 0, key: .next) == 0)
    }

    @Test("A key opens the tab it lands on, and VoiceOver reads the tab's place")
    func targets() {
        let tabs = SettingsTab.allCases
        #expect(TranscriberToolbarTabsKeys.target(.next, from: SettingsTab.experimental, in: tabs) == .models)
        #expect(TranscriberToolbarTabsKeys.target(.previous, from: SettingsTab.general, in: tabs) == .about)
        #expect(TranscriberToolbarTabsKeys.target(.next, from: SettingsTab.general, in: [SettingsTab]()) == nil)
        #expect(TranscriberToolbarTabsKeys.position(of: 5, count: 8) == "Tab 6 of 8")
    }
}
