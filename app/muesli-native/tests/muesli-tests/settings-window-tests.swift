// ───────────────────────────────────────────────────────────────
// MODULE: Settings Window Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliCore
@testable import MuesliNativeApp

private enum SettingsWindowTestSources {
    static func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/muesli-native-app/" + name)
        return try String(contentsOf: url, encoding: .utf8)
    }
}

// MARK: - 1. TABS AND LAST TAB
@Suite("Settings window tabs")
@MainActor
struct SettingsWindowTabsTests {
    @Test("The toolbar holds the eight tabs in order, each with a glyph")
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

    @Test("The four moved pages open the window, Settings on its last tab, and the main pages stay pages")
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

    @Test("The window reopens on the last tab, and a missing or unknown value opens General")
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

// MARK: - 2. ROUTE, ESCAPE, TITLE AND SIZE
@Suite("Settings window routing")
@MainActor
struct SettingsWindowRoutingTests {
    @Test("A deep link selects its tab and heading and asks the window to come forward")
    func deepLink() {
        let state = AppState()
        state.selectedTab = .meetings
        var presented = 0
        state.settingsWindowPresenter = { presented += 1 }
        SettingsSearchIndex.open(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"),
                                 source: "Chat", appState: state)
        #expect(state.selectedSettingsTab == .meetings)
        #expect(state.settingsSearchAnchor == "settings.section.Meeting summaries")
        #expect(state.settingsOpenedFrom == "Chat")
        SettingsSearchIndex.open(.about, appState: state)
        #expect(state.selectedSettingsTab == .about)
        #expect(state.settingsOpenedFrom == nil)
        #expect(state.selectedTab == .meetings)
        #expect(presented == 2)
    }

    @Test("The Settings row opens About for an app update, the cleanup models for a model update, else the last tab")
    func updateBadgeRoute() throws {
        let appUpdate = try #require(MuesliUpdateBadge.status(sparkle: .available(version: "9.9.9"), modelUpdates: 2))
        #expect(appUpdate.destination == .about)
        #expect(appUpdate.settingsDestination == .about)
        let readyUpdate = try #require(MuesliUpdateBadge.status(sparkle: .downloaded(version: "9.9.9"), modelUpdates: 0))
        #expect(readyUpdate.state == .ready)
        #expect(readyUpdate.settingsDestination == .about)
        let modelUpdate = try #require(MuesliUpdateBadge.status(sparkle: .upToDate, modelUpdates: 1))
        #expect(modelUpdate.destination == .models)
        #expect(modelUpdate.settingsDestination == .models(.postProcessing))
        #expect(MuesliUpdateBadge.status(sparkle: .upToDate, modelUpdates: 0) == nil)
        #expect(MuesliUpdateBadge.appUpdatePending(.available(version: "9.9.9")))
        #expect(MuesliUpdateBadge.appUpdatePending(.downloaded(version: "9.9.9")))
        #expect(!MuesliUpdateBadge.appUpdatePending(.upToDate))
    }

    @Test("Escape in the search clears a query first, then closes the window")
    func escapeLayers() {
        #expect(SettingsWindowEscape.action(query: "float") == .clearQuery)
        #expect(SettingsWindowEscape.action(query: "") == .closeWindow)
    }

    @Test("Command-F searches the Settings window while it is key, and the main window otherwise")
    func findTarget() {
        let settings = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
        settings.identifier = SettingsWindowController.windowIdentifier
        let main = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
        main.identifier = NSUserInterfaceItemIdentifier("muesli.history")
        #expect(SettingsWindowFind.searchesSettings(keyWindow: settings))
        #expect(!SettingsWindowFind.searchesSettings(keyWindow: main))
        #expect(!SettingsWindowFind.searchesSettings(keyWindow: nil))
    }

    @Test("A found row's text lines up with the form's, whatever the row pads")
    func resultInset() {
        #expect(SettingsFormMetrics.resultListInset + SettingsFormMetrics.resultRowInset
            == SettingsFormMetrics.formHorizontalInset)
        #expect(SettingsFormMetrics.resultListInset >= 0)
    }

    @Test("The title follows the tab and reads Search while a query runs")
    func title() {
        #expect(SettingsWindowTitle.title(tab: .models, query: "") == "Models")
        #expect(SettingsWindowTitle.title(tab: .models, query: "  ") == "Models")
        #expect(SettingsWindowTitle.title(tab: .general, query: "sync") == "Search")
    }

    @Test("The window is 940 by 640 at 100 percent and grows with the zoom up to the screen")
    func zoomedSize() {
        let visible = CGSize(width: 1440, height: 900)
        #expect(SettingsWindowMetrics.contentSize(factor: 1, visible: visible) == CGSize(width: 940, height: 640))
        #expect(SettingsWindowMetrics.contentSize(factor: 0.8, visible: visible) == CGSize(width: 940, height: 640))
        let zoomed = SettingsWindowMetrics.contentSize(factor: 1.25, visible: visible)
        #expect(zoomed == CGSize(width: 1175, height: 800))
        let capped = SettingsWindowMetrics.contentSize(factor: 2, visible: visible)
        #expect(capped == CGSize(width: 1296, height: 810))
    }

    @Test("The window and the tab list add no native menu, pop-up or raw colour")
    func customControlsOnly() throws {
        for file in ["settings-window.swift", "design-system/molecules/muesli-toolbar-tabs.swift", "settings-section-list.swift"] {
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
struct MuesliToolbarTabsKeysTests {
    @Test("Left and Right move one tab and wrap at the ends; Home and End jump")
    func arrows() {
        #expect(MuesliToolbarTabsKeys.moved(from: 0, count: 8, key: .next) == 1)
        #expect(MuesliToolbarTabsKeys.moved(from: 7, count: 8, key: .next) == 0)
        #expect(MuesliToolbarTabsKeys.moved(from: 0, count: 8, key: .previous) == 7)
        #expect(MuesliToolbarTabsKeys.moved(from: 4, count: 8, key: .first) == 0)
        #expect(MuesliToolbarTabsKeys.moved(from: 4, count: 8, key: .last) == 7)
        #expect(MuesliToolbarTabsKeys.moved(from: 3, count: 0, key: .next) == 0)
    }

    @Test("A key opens the tab it lands on, and VoiceOver reads the tab's place")
    func targets() {
        let tabs = SettingsTab.allCases
        #expect(MuesliToolbarTabsKeys.target(.next, from: SettingsTab.experimental, in: tabs) == .models)
        #expect(MuesliToolbarTabsKeys.target(.previous, from: SettingsTab.general, in: tabs) == .about)
        #expect(MuesliToolbarTabsKeys.target(.next, from: SettingsTab.general, in: [SettingsTab]()) == nil)
        #expect(MuesliToolbarTabsKeys.position(of: 5, count: 8) == "Tab 6 of 8")
    }
}
