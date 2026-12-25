// ───────────────────────────────────────────────────────────────
// MODULE: Settings Window Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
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
        // In cards the found card's edges stand on the form's and its rows indent like the form's.
        #expect(SettingsFormMetrics.resultCardInset + SettingsFormMetrics.resultRowInset
            == SettingsFormMetrics.cardRowInset)
    }

    // Fails when a control in the first or last row stands against the edge of its card again.
    @Test("A settings card keeps room above its first row and under its last one")
    func cardRowsInset() {
        func height(showsHeading: Bool) -> CGFloat {
            let group = SettingsGroup(title: "Startup", showsHeading: showsHeading) {
                Color.clear.frame(width: 30, height: 40)
            }
            .environment(\.settingsGroupStyle, .formCard)
            .frame(width: 520)
            let host = NSHostingView(rootView: group)
            host.layoutSubtreeIfNeeded()
            return host.fittingSize.height
        }
        let card = 40 + 2 * rem(SettingsFormMetrics.cardRowsVerticalInset)
        #expect(abs(height(showsHeading: false) - (card + rem(SettingsFormMetrics.headinglessTopSpacing))) < 0.5)
        #expect(height(showsHeading: true) > height(showsHeading: false))
        // The rows themselves are no taller than before.
        #expect(SettingsFormMetrics.rowHeight == 46)
        #expect(SettingsFormMetrics.describedRowHeight == 60)
    }

    // Fails when a found card or the credential notice keeps a fixed inset beside the form's fluid gutter.
    @Test("The results and the credential notice keep the page gutter")
    func resultsKeepThePageGutter() throws {
        for name in ["settings-page.swift", "settings-view.swift"] {
            let source = try SettingsWindowTestSources.source(name)
            #expect(!source.contains("rem(SettingsFormMetrics.formHorizontalInset)"), "\(name)")
            #expect(source.contains("TranscriberFluidLength.pageGutter.points(width: pageWidth)"), "\(name)")
        }
    }

    // Fails when a very wide window leaves the side list far from the page it switches, or when
    // anything moves in a window of 1920 or less.
    @Test("A very wide window centres the side list and the page as one group")
    func wideWindowGroups() {
        let metrics = TranscriberMetrics(factor: 1)
        let group = metrics.rem(SettingsPageMetrics.listPoints) + metrics.hairline
            + metrics.rem(TranscriberPageGrid.formColumn) + 2 * metrics.rem(TranscriberPageGrid.gutter)
        #expect(SettingsPageMetrics.groupMargin(pageWidth: 1720, window: 1920, factor: 1) == 0)
        #expect(SettingsPageMetrics.groupMargin(pageWidth: 1721, window: 1921, factor: 1) == 1)
        let far = SettingsPageMetrics.groupMargin(pageWidth: 4920, window: 5120, factor: 1)
        #expect(abs(4920 - 2 * far - group) < 1)
        // An always-visible scroll bar stands beside the form and takes nothing from it.
        let withBar = SettingsPageMetrics.groupMargin(pageWidth: 4920, window: 5120, factor: 1, scrollerRoom: 15)
        #expect(abs(4920 - 2 * withBar - group - 15) < 1)
    }

    // Fails when grouping the page narrows the Widgets editor, moves its left edge off the form's
    // in a very wide window, or moves it in a window that is not grouped.
    @Test("The Widgets editor keeps the form's left edge and grows into the free margin")
    func widgetsEditorOverhang() {
        func overhang(area: CGFloat, room: CGFloat) -> [CGFloat] {
            let reach = SettingsPageMetrics.widgetsOverhang(area: area, room: room, gutter: 24, factor: 1)
            return [reach.leading, reach.trailing]
        }
        // No free margin: centred on the form, at most 1240 wide.
        #expect(overhang(area: 1000, room: 0) == [84, 84])
        #expect(overhang(area: 1500, room: 0) == [228, 228])
        // Grouped: the area is the form and its gutters.
        #expect(overhang(area: 832, room: 200) == [0, 200])
        #expect(overhang(area: 832, room: 1500) == [0, 456])
        // Between the two the left edge has reached the form's and the width stays 1240.
        #expect(overhang(area: 1232, room: 280) == [0, 456])
        #expect(overhang(area: 0, room: 100) == [0, 0])
    }

    // Fails when grouping the page narrows Models or Shortcuts to the form's width.
    @Test("Models and Shortcuts keep their wide column once the page is grouped")
    func wideSectionsKeepTheirWidth() {
        func insets(area: CGFloat, room: CGFloat) -> [CGFloat] {
            let insets = SettingsPageMetrics.wideSectionInsets(area: area, room: room, gutter: 24, factor: 1)
            return [insets.leading, insets.trailing]
        }
        #expect(insets(area: 1500, room: 0) == [0, 0])
        // Grouped: the column starts on the form's left edge and is 1240 wide.
        #expect(insets(area: 832, room: 1500) == [24, 2332 - 24 - 1240])
        // Too little free margin for the whole column: it takes what there is.
        #expect(insets(area: 832, room: 200) == [24, 0])
    }

    // Fails when a status line of the sync row is dropped or two of them run into one.
    @Test("The sync row says its status, its last sync and a missing device a line each")
    func syncRowDescription() {
        #expect(ICloudSyncRowCopy.description(status: "Sync is off.", lastSynced: nil, unlinkedDevice: nil)
                == "Sync is off.")
        #expect(ICloudSyncRowCopy.description(status: "The last sync did not finish.", lastSynced: "Today",
                                              unlinkedDevice: "No linked device yet.")
                == "The last sync did not finish.\nLast synced: Today\nNo linked device yet.")
    }

    // Fails when the sync row is drawn by hand again, which cut its button out of the card in a
    // narrow window.
    @Test("The sync row is the shared form row, so it stacks inside its card")
    func syncRowIsTheFormRow() throws {
        let view = try SettingsWindowTestSources.source("settings-view.swift")
        #expect(view.contains("SettingsRow(label: \"Sync with iPhone or iPad\""))
        #expect(view.contains("controlWidth: stacksSettingsControls ? controlWidth : nil"))
    }

    // Fails when the setup row draws its own caret again and points another way than the rows
    // that fold around it.
    @Test("Microsoft Graph setup folds with the shared disclosure")
    func graphSetupUsesTheSharedDisclosure() throws {
        let calendar = try SettingsWindowTestSources.source("calendar-integration-views.swift")
        let row = try #require(calendar.components(separatedBy: "private var setupRow").last?
            .components(separatedBy: "private var clientID").first)
        #expect(row.contains("TranscriberDisclosureStyle("))
        #expect(!row.contains(".caretRight"))
        #expect(row.contains("\"Configured\" : \"Not configured\""))
    }

    // Fails when the storage caret moves back into the middle of its row.
    @Test("The storage row ends in its caret, after the total and refresh")
    func storageCaretTrails() throws {
        let view = try SettingsWindowTestSources.source("local-storage-usage-view.swift")
        let total = try #require(view.range(of: "Text(totalText)"))
        let refresh = try #require(view.range(of: ".help(\"Refresh storage usage\")"))
        let caret = try #require(view.range(of: "TranscriberIcon(showDetails ? .caretDown : .caretRight"))
        #expect(total.lowerBound < refresh.lowerBound)
        #expect(refresh.lowerBound < caret.lowerBound)
    }

    // Fails when the keychain warning goes back inside the form, where rows pass under it.
    @Test("The keychain warning stands in the page's fixed head")
    func credentialNoticeStandsAboveTheScroll() throws {
        let page = try SettingsWindowTestSources.source("settings-page.swift")
        #expect(page.contains("credentialNotice(issue,"))
        let view = try SettingsWindowTestSources.source("settings-view.swift")
        #expect(!view.contains("appState.credentialStorageError"))
    }

    // Fails when an empty store reads as the word Zero beside digits elsewhere.
    @Test("No data reads as a figure")
    func emptySizeReadsAsAFigure() {
        #expect(LocalStorageUsageView.sizeText(0).hasPrefix("0"))
    }

    // Fails when an always-visible scroll bar leaves the found count past the cards' right edge.
    @Test("The results header leaves room for an always-visible scroll bar only")
    func scrollerRoom() {
        #expect(SettingsWindowResults.scrollerRoom(scrollerStyle: .overlay) == 0)
        #expect(SettingsWindowResults.scrollerRoom(scrollerStyle: .legacy) > 0)
    }

    // Fails when a section publishes its bar and the page no longer draws it, so its download
    // or record action disappears.
    @Test("The page draws the open section's bar in its one bar")
    func drawsSectionBar() throws {
        let page = try SettingsWindowTestSources.source("settings-page.swift")
        #expect(page.contains(".onPreferenceChange(SettingsSectionBarKey.self) { sectionBar = $0 }"))
        #expect(page.contains("\"Settings / \\($0.title)\""))
    }

    // Fails when the open section reads like the others, or a search keeps the empty sections loud.
    @Test("The open section stands out, and a search lifts only the sections with hits")
    func sectionEmphasis() {
        #expect(SettingsSectionEmphasis(isOpen: true, searching: false, hasHits: false) == .open)
        #expect(SettingsSectionEmphasis(isOpen: false, searching: false, hasHits: false) == .rest)
        #expect(SettingsSectionEmphasis(isOpen: true, searching: true, hasHits: false) == .open)
        #expect(SettingsSectionEmphasis(isOpen: false, searching: true, hasHits: true) == .hit)
        #expect(SettingsSectionEmphasis.open.weight == .medium)
        #expect(SettingsSectionEmphasis.rest.weight == .regular)
    }

    // Fails when the open section greys in the header tabs during a search without results,
    // while it stays white and plated in the side list.
    @Test("The open section keeps the primary ink in the header tabs during a search")
    func openSectionKeepsPrimaryInkInTabs() throws {
        let open = TranscriberToolbarTab(id: "general", title: "General", symbol: "gear", isHit: true)
        #expect(open.ink(isSelected: false) == TranscriberTheme.textPrimary)
        let page = try SettingsWindowTestSources.source("settings-page.swift")
        #expect(page.contains("isDimmed: searching && hits[tab] == nil && tab != appState.selectedSettingsTab"))
        #expect(page.contains("isHit: searching && (hits[tab] != nil || tab == appState.selectedSettingsTab)"))
        #expect(page.contains("showsSelection: !searching"))
    }

    // Fails when a Jump to section panel is handed more height than is left under its top.
    @Test("The jump panel's room ends 12 above its surface, counted before the zoom")
    func jumpPanelRoom() {
        #expect(SettingsPageMetrics.jumpPanelRoom(below: 412, factor: 1) == 400)
        #expect(SettingsPageMetrics.jumpPanelRoom(below: 618, factor: 1.5) == 400)
        #expect(SettingsPageMetrics.jumpPanelRoom(below: 6, factor: 1) == 0)
    }

    // Fails when some window width or zoom leaves the form narrower than a readable list beside
    // the side list, or off the page's gutter.
    @Test("Settings keeps the page grid at every window width and zoom")
    func settingsGrid() {
        let findings = PageGridSweep.findings(page: "settings",
                                              breakpoints: [SettingsPageMetrics.listThreshold]) { window, factor in
            let columns = SettingsPageMetrics.columns(window: window, factor: factor)
            // The form's margin follows the page width, so the sweep holds it to its own limits.
            #expect(columns.gutter >= 16 * factor - 1 && columns.gutter <= TranscriberPageGrid.gutter * factor + 1)
            return PageGridSweep.Layout(gutter: nil, list: columns.form,
                                        others: columns.list.map { [$0] } ?? [])
        }
        #expect(findings.isEmpty, "\(findings.prefix(5))")
    }

    @Test("The search head shares the cards' margin, 16 on a narrow page, and Models keeps 16")
    func searchInset() {
        func inset(_ tab: SettingsTab, results: Bool = false, width: CGFloat) -> CGFloat {
            SettingsPageMetrics.searchInset(tab: tab, showsResults: results, pageWidth: width, factor: 1.5)
        }
        #expect(inset(.general, width: 278 * 1.5) == 24)
        #expect(inset(.general, width: 620 * 1.5) == 36)
        #expect(inset(.models, width: 620 * 1.5) == 24)
        #expect(inset(.models, results: true, width: 620 * 1.5) == 36)
        #expect(SettingsPageMetrics.searchPlaceholder(for: .models) == "Search settings and models…")
        #expect(SettingsPageMetrics.searchPlaceholder(for: .shortcuts) == "Search settings and shortcuts…")
        #expect(SettingsPageMetrics.searchPlaceholder(for: .general) == "Search settings…")
    }

    // Fails when the field runs over a whole wide window while the column under it stays narrow.
    @Test("The search field takes the width of the column under it")
    func searchColumn() {
        func width(_ tab: SettingsTab, results: Bool = false) -> CGFloat {
            SettingsPageMetrics.searchColumnWidth(tab: tab, showsResults: results, factor: 1.5)
        }
        for tab in SettingsTab.allCases where tab != .models && tab != .shortcuts {
            #expect(width(tab) == 784 * 1.5, "\(tab)")
        }
        // The wide column less the 16 on each side where Models and Shortcuts set their text.
        #expect(width(.models) == 1208 * 1.5)
        #expect(width(.shortcuts) == 1208 * 1.5)
        // Results stand in the form column on every section.
        #expect(width(.shortcuts, results: true) == 784 * 1.5)
    }

    @Test("The section navigation metrics scale with the zoom from unzoomed points")
    func sectionNavigationMetrics() {
        #expect(SettingsPageMetrics.navigationHeight == rem(64))
        #expect(SettingsPageMetrics.navigationInset == TranscriberTheme.spacing16)
        #expect(SettingsPageMetrics.listWidth == rem(208))
        #expect(SettingsPageMetrics.formWidth == rem(784))
    }

    @Test("The side list shows from a 1024 point window, the header tabs below it, and zoom moves the threshold")
    func navigationThreshold() {
        #expect(SettingsPageMetrics.usesList(width: 1024, factor: 1))
        #expect(SettingsPageMetrics.usesList(width: 1440, factor: 1))
        #expect(!SettingsPageMetrics.usesList(width: 1023, factor: 1))
        #expect(!SettingsPageMetrics.usesList(width: 740, factor: 1))
        // At 125 percent the same window holds fewer logical points, so it keeps the header tabs.
        #expect(!SettingsPageMetrics.usesList(width: 1200, factor: 1.25))
        #expect(SettingsPageMetrics.usesList(width: 1280, factor: 1.25))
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

    @Test("Up and Down step through every result in display order, settings first, and stop at the ends")
    func resultTargets() throws {
        let found = search("quill")
        let targets = found.targets
        #expect(targets.count == found.totalCount)
        #expect(Set(targets.map(\.id)).count == targets.count)
        let firstShortcut = try #require(targets.firstIndex { $0.shortcut != nil })
        #expect(targets[..<firstShortcut].allSatisfy { $0.shortcut == nil })
        #expect(targets[firstShortcut...].allSatisfy { $0.destination == .shortcuts })
        #expect(found.target(at: -3)?.id == targets.first?.id)
        #expect(found.target(at: 999)?.id == targets.last?.id)
        #expect(search("zzqqxx").target(at: 0) == nil)
    }

    @Test("The results header names the query in quotes with its count, and Go to setting only while a target opens")
    func resultsHeader() {
        let found = search("login")
        #expect(found.header.quotedQuery == "“login”")
        #expect(found.header.countLabel == "\(found.totalCount) \(found.totalCount == 1 ? "result" : "results")")
        #expect(found.header.goToLabel == "Go to setting")
        let none = search("zzqqxx")
        #expect(none.header.countLabel == "0 results")
        #expect(none.header.goToLabel == nil)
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
    // Fails when a search draws the tabs that hold hits in the grey of the others again.
    @Test("A tab that holds hits takes the primary ink without the plate, an empty one the quietest")
    @MainActor
    func tabInk() {
        func tab(isHit: Bool = false, isDimmed: Bool = false) -> TranscriberToolbarTab<Int> {
            TranscriberToolbarTab(id: 0, title: "General", symbol: "gearshape", isDimmed: isDimmed, isHit: isHit)
        }
        #expect(tab().ink(isSelected: false) == TranscriberTheme.textSecondary)
        #expect(tab().ink(isSelected: true) == TranscriberTheme.textPrimary)
        #expect(tab(isHit: true).ink(isSelected: false) == TranscriberTheme.textPrimary)
        #expect(tab(isDimmed: true).ink(isSelected: false) == TranscriberTheme.textTertiary)
    }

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

// MARK: - 5. ACTIONS PANEL
@Suite("Settings actions panel")
@MainActor
struct SettingsActionsPanelTests {
    private let actionsKey = TranscriberShortcut("k", .command)
    private let update = TranscriberShortcut("u", .command)

    private var section: [TranscriberActionSection] {
        [TranscriberActionSection(id: "model", title: "Model", actions: [
            TranscriberAction(id: "update", title: "Update…", symbol: "arrow.clockwise", shortcut: update),
            TranscriberAction(id: "scope", title: "Show category…", symbol: "circle", children: [
                TranscriberActionSection(id: "scopes", actions: [
                    TranscriberAction(id: "scope-all", title: "All categories", symbol: "circle"),
                ]),
            ]),
        ])]
    }

    private var page: [TranscriberActionSection] {
        [TranscriberActionSection(id: "settings", title: "Settings", actions: [
            TranscriberAction(id: "find", title: "Find in settings", symbol: "magnifyingglass"),
        ])]
    }

    @Test("One part of the page takes the list keys: the open panel, else a search, else the section")
    func keyOwner() {
        #expect(SettingsKeyOwner.current(panelOpen: false, searching: false) == .section)
        #expect(SettingsKeyOwner.current(panelOpen: false, searching: true) == .search)
        #expect(SettingsKeyOwner.current(panelOpen: true, searching: false) == .panel)
        #expect(SettingsKeyOwner.current(panelOpen: true, searching: true) == .panel)
    }

    @Test("The section's commands lead the page's in one list, and a search leaves only the page's")
    func panelRoot() {
        let root = SettingsPanelLogic.root(section: section, page: page, searching: false)
        #expect(root.map(\.id) == ["model", "settings"])
        #expect(SettingsPanelLogic.root(section: section, page: page, searching: true).map(\.id) == ["settings"])
    }

    @Test("Command-K opens and closes the panel, and stays with a recording shortcut or an open menu")
    func actionsKeyRouting() {
        var panel = TranscriberActionPanelState()
        #expect(SettingsPanelLogic.handle(.shortcut(actionsKey), panel: &panel, root: page).used)
        #expect(panel.isOpen)
        #expect(SettingsPanelLogic.handle(.shortcut(actionsKey), panel: &panel, root: page).used)
        #expect(!panel.isOpen)
        #expect(!SettingsPanelLogic.handle(.shortcut(actionsKey), panel: &panel, root: page, capturesKeys: true).used)
        #expect(!SettingsPanelLogic.handle(.shortcut(actionsKey), panel: &panel, root: page, menuOpen: true).used)
        #expect(!panel.isOpen)
        // A closed panel leaves every other key to the section.
        #expect(!SettingsPanelLogic.handle(.activate, panel: &panel, root: page).used)
        #expect(!SettingsPanelLogic.handle(.shortcut(update), panel: &panel, root: section).used)
    }

    @Test("In the open panel Return runs the row, a row with choices opens its page and Escape steps back")
    func panelKeys() {
        let root = section + page
        var panel = TranscriberActionPanelState()
        panel.open()
        _ = SettingsPanelLogic.handle(.moveDown, panel: &panel, root: root)
        let chooser = SettingsPanelLogic.handle(.activate, panel: &panel, root: root)
        #expect(chooser.used && chooser.action == nil)
        #expect(panel.isOpen && panel.pageTitle == "Show category")
        _ = SettingsPanelLogic.handle(.escape, panel: &panel, root: root)
        #expect(panel.isOpen && panel.pageTitle == nil)
        #expect(SettingsPanelLogic.handle(.shortcut(update), panel: &panel, root: root).action?.id == "update")
        #expect(!panel.isOpen)
        panel.open()
        _ = SettingsPanelLogic.handle(.moveUp, panel: &panel, root: root)
        #expect(SettingsPanelLogic.handle(.activate, panel: &panel, root: root).action?.id == "find")
        panel.open()
        _ = SettingsPanelLogic.handle(.escape, panel: &panel, root: root)
        #expect(!panel.isOpen)
    }

    @Test("Only the control that gets Command-F shows it: the sidebar Search row drops the key on Settings")
    func findKeyIsShownOnce() {
        #expect(SidebarShortcuts.search(on: .settings) == nil)
        for tab in DashboardTab.allCases where tab != .settings {
            #expect(SidebarShortcuts.search(on: tab) == SidebarShortcuts.search, "\(tab)")
        }
    }
}

// MARK: - 6. RENDERED PAGE
/// The page hosted in a hidden window, driven by its own buttons and by real key events.
@Suite("Settings page rendered", .serialized)
@MainActor
struct SettingsPageRenderedTests {
    private func makeLibrary(_ tab: SettingsTab,
                             scan: @escaping @Sendable (String) -> SettingsModelAvailability = { _ in SettingsModelAvailability() }) -> SampleLibrary {
        let library = SampleLibrary.preview { library in library.controller.settingsAvailabilityScan = scan }
        let state = library.controller.appState
        if let pane = tab.pane { state.selectedSettingsPane = pane }
        state.selectedSettingsTab = tab
        state.selectedTab = .settings
        return library
    }

    private func page(_ library: SampleLibrary, windowWidth: CGFloat? = nil) -> some View {
        SettingsPageView(appState: library.controller.appState, controller: library.controller)
            .environment(\.settingsWindowWidth, windowWidth)
    }

    private func pressActionsKey(in window: NSWindow) throws {
        NSApp.sendEvent(try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: "k",
            charactersIgnoringModifiers: "k", isARepeat: false, keyCode: 40)))
    }

    private func actionsButtons<Content: View>(_ probe: RenderedViewProbe<Content>) -> [RenderedAccessibilityNode] {
        probe.nodes.filter { $0.label == "Actions" || $0.label?.hasPrefix("Actions, ") == true }
    }

    private func askButtons<Content: View>(_ probe: RenderedViewProbe<Content>) -> [RenderedAccessibilityNode] {
        probe.nodes.filter { $0.label == "Ask" || $0.label?.hasPrefix("Ask, ") == true }
    }

    // Fails when the key does nothing on a section, or opens the chat another way than the button.
    @Test("The header's Ask and its key open the same chat on every kind of section",
          arguments: [SettingsTab.general, .models, .shortcuts], [false, true])
    func askOpensOneChat(tab: SettingsTab, byKey: Bool) async throws {
        let library = makeLibrary(tab)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let suite = "settings-ask-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let chat = library.controller.installChatWindowForTesting(defaults: defaults)
        // The chat opens for real, so it is see-through and leaves the screen alone.
        chat.presentationWindow?.alphaValue = 0
        chat.model.showsSidebar = false
        defer {
            chat.close()
            defaults.removePersistentDomain(forName: suite)
        }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        if byKey {
            try press("j", code: 38, flags: .command, in: probe.window)
        } else {
            #expect(try #require(askButtons(probe).first).press())
        }
        await probe.settle()
        #expect(library.controller.isChatWindowShowing)
        #expect(chat.model.showsSidebar)
    }

    // Fails when recording a key takes Ask or Find out of the bar, or leaves Ask working.
    @Test("While a key records, Ask and Find keep their place and Ask takes no press")
    func recordingKeepsAsk() async throws {
        let library = makeLibrary(.shortcuts)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let suite = "settings-recording-ask-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let chat = library.controller.installChatWindowForTesting(defaults: defaults)
        chat.presentationWindow?.alphaValue = 0
        defer {
            chat.close()
            defaults.removePersistentDomain(forName: suite)
        }
        let recording = ShortcutsRenderPreview(selection: "global-dictation", recording: .dictation)
        let probe = RenderedViewProbe(page(library).environment(\.shortcutsRenderPreview, recording),
                                      width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle(20)
        #expect(probe.strings.contains("Recording: press the new keys"))
        let ask = try #require(askButtons(probe).first)
        _ = ask.press()
        await probe.settle()
        #expect(!library.controller.isChatWindowShowing)
        #expect(probe.nodes.contains { $0.label == "Find" })
    }

    @Test("Every section shows one Actions button, and its panel holds the section's commands and the page's",
          arguments: [(SettingsTab.general, nil), (.models, "Check for model updates"), (.shortcuts, "Reset all to defaults")])
    func oneActionsButton(tab: SettingsTab, command: String?) async throws {
        let library = makeLibrary(tab)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        let buttons = actionsButtons(probe)
        #expect(buttons.count == 1)
        // A section with a bar of its own leaves Ask to the header too.
        #expect(askButtons(probe).count == 1)
        #expect(!probe.strings.contains("Find in settings"))
        #expect(try #require(buttons.first).press())
        await probe.settle(12)
        let open = probe.strings.joined(separator: "\n")
        #expect(open.contains("Find in settings"))
        #expect(open.contains("Zoom in"))
        if let command { #expect(open.contains(command)) }
    }

    @Test("Command-K has one owner: it opens the one panel on a section with its own commands, and closes it again")
    func actionsKeyOpensOnePanel() async throws {
        let library = makeLibrary(.models)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        #expect(probe.nodes.filter { $0.label?.hasPrefix("Find in settings") == true }.count == 1)
        #expect(probe.strings.contains { $0.contains("Check for model updates") })
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        #expect(!probe.strings.contains { $0.contains("Find in settings") })
    }

    @Test("Command-K over an open Jump to section panel replaces it instead of stacking a second one")
    func actionsKeyReplacesJumpPanel() async throws {
        let library = makeLibrary(.meetings)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library).environment(\.settingsMeetingsJumpRender, "Recording"),
                                      width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        func panels() -> Int { probe.strings.filter { $0 == "Sections" }.count }
        #expect(panels() == 1)
        #expect(!probe.strings.contains { $0.contains("Find in settings") })
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        #expect(probe.strings.contains { $0.contains("Find in settings") })
        #expect(panels() == 1)
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        #expect(panels() == 0)
    }

    // Fails when the list runs past the window's bottom and cuts a row at a high zoom.
    @Test("At 150 percent the Jump to section list ends inside the window", arguments: [CGFloat(800), 700])
    func jumpPanelStaysInTheWindow(height: CGFloat) async throws {
        defer { TranscriberTheme.zoom.set(.percent100) }
        TranscriberTheme.zoom.set(.percent150)
        let library = makeLibrary(.meetings)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library).environment(\.settingsMeetingsJumpRender, "Recording"),
                                      width: 1240, height: height)
        defer { probe.close() }
        await probe.settle(20)
        let list = try #require(probe.scrollViews.first { abs($0.frame.width - rem(260)) < 1 }, "no jump list")
        let cut = try #require(list.documentView).frame.height > list.contentView.bounds.height + rem(6) + 1
        // The margin stays clear under the list, and under its More below line while rows remain.
        let kept = rem(12) + (cut ? rem(TranscriberListMetrics.actionPanelMoreHeight) : 0)
        #expect(list.convert(list.bounds, to: nil).minY >= kept - 1)
        if height == 700 { #expect(cut) }
    }

    private func type(_ text: String, in window: NSWindow) throws {
        try #require(window.firstResponder as? NSTextView, "no field holds the caret")
            .insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0))
    }

    /// Sends a key the way the window gets one: the page's monitors first, then the field.
    private func press(_ characters: String, code: UInt16, flags: NSEvent.ModifierFlags = [],
                       in window: NSWindow) throws {
        NSApp.sendEvent(try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)))
    }

    private func pressEscape(in window: NSWindow) throws { try press("\u{1B}", code: 53, in: window) }

    private func node<Content: View>(_ label: String, in probe: RenderedViewProbe<Content>) throws -> RenderedAccessibilityNode {
        try #require(probe.nodes.first { $0.label?.hasPrefix(label) == true }, "no \(label)")
    }

    @MainActor
    private final class Grants {
        var reads = 0
        var accessibility = false
    }

    // Fails when a typed letter asks macOS for the grants again, or when a grant made elsewhere
    // does not show on return.
    @Test("The search reads the grants once while typing and again when the app comes back")
    func searchReadsGrantsOnce() async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let grants = Grants()
        let view = SettingsPageView(appState: library.controller.appState, controller: library.controller,
                                    readPermissions: {
                                        grants.reads += 1
                                        return SettingsPermissionReading(
                                            permissions: .init(microphone: true, accessibility: grants.accessibility,
                                                               inputMonitoring: true, screenRecording: true),
                                            calendarGranted: true)
                                    })
        let probe = RenderedViewProbe(view, width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        // Command-F belongs to the Edit menu, which a test window has not, so this is its request.
        library.controller.appState.settingsSearchFocusRequest &+= 1
        await probe.settle(12)
        for letter in "accessib" {
            try type(String(letter), in: probe.window)
            await probe.settle()
        }
        #expect(grants.reads == 1)
        #expect(probe.strings.contains("Grant"))
        grants.accessibility = true
        NotificationCenter.default.post(name: NSApplication.didBecomeActiveNotification, object: NSApp)
        await probe.settle(12)
        #expect(grants.reads == 2)
        #expect(probe.strings.contains("Granted"))
    }

    // Fails when Download in a found row changes the page behind the results, which stay on top
    // and make the button look dead.
    @Test("A recovery that opens another page leaves the search and keeps the way back")
    func recoveryLeavesTheSearch() async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        // Live text is on and its model is missing, so the found row offers the download.
        library.controller.updateConfig { $0.enableLiveStreamingPartials = true }
        let probe = RenderedViewProbe(page(library).environment(\.transcriberPresetSearch, "Live transcript model"),
                                      width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle(12)
        #expect(try #require(probe.node(label: "Download"), "no missing model in the results").press())
        await probe.settle(12)
        #expect(state.selectedSettingsTab == .models)
        #expect(state.selectedModelsCategory == .streaming)
        #expect(probe.strings.contains { $0.contains("Back to results") })
    }

    // Fails when Mistral is picked in a found row and the question only shows on the page under
    // the results, so the pick seems to do nothing.
    @Test("A found row asks before audio goes to Mistral")
    func foundRowAsksForConsent() async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library).environment(\.transcriberPresetSearch, "Provider"),
                                      width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle(12)
        #expect(!probe.strings.contains(MeetingModelCopy.consentPageTitle))
        library.controller.appState.meetingModels.consentSettingID = "dictation_provider"
        await probe.settle(12)
        #expect(probe.strings.contains(MeetingModelCopy.consentPageTitle))
    }

    enum FindRoute: CaseIterable { case header, panelRow, panelReturn, key, keyOverPanel }

    @Test("Find puts the caret in the settings search on every route, on a section with its own search too",
          arguments: [SettingsTab.general, .shortcuts], FindRoute.allCases)
    func findTakesTheKeyboard(tab: SettingsTab, route: FindRoute) async throws {
        let library = makeLibrary(tab)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        if [.panelRow, .panelReturn, .keyOverPanel].contains(route) {
            try pressActionsKey(in: probe.window)
            await probe.settle(12)
        }
        switch route {
        case .header: #expect(try node("Find", in: probe).press())
        case .panelRow: #expect(try node("Find in settings", in: probe).press())
        case .panelReturn:
            try type("find in", in: probe.window)
            await probe.settle()
            try press("\r", code: 36, in: probe.window)
        case .key, .keyOverPanel: state.settingsSearchFocusRequest &+= 1
        }
        await probe.settle(12)
        #expect(!probe.strings.contains { $0.contains("Find in settings") })
        try type("floating", in: probe.window)
        await probe.settle(12)
        #expect(probe.strings.contains { $0.contains("Keep visible when idle") })
    }

    @Test("Closing the panel over a settings search gives the caret back, so typing and the result keys go on")
    func panelReturnsFocusToSearch() async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        state.settingsSearchFocusRequest &+= 1
        await probe.settle(12)
        try type("keep visible", in: probe.window)
        await probe.settle(12)
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        #expect(probe.strings.contains { $0.contains("Find in settings") })
        try pressEscape(in: probe.window)
        await probe.settle(12)
        #expect(!probe.strings.contains { $0.contains("Find in settings") })
        try type(" when idle", in: probe.window)
        await probe.settle(12)
        #expect(probe.strings.contains { $0.contains("keep visible when idle") })
        // The result keys live in the field, so its editor gets the command a Return key sends.
        try #require(probe.window.firstResponder as? NSTextView).doCommand(by: #selector(NSResponder.insertNewline(_:)))
        await probe.settle(12)
        #expect(state.selectedSettingsTab == .appearance)
    }

    @Test("Closing the panel on Shortcuts without choosing Find gives the caret back to the filtering field")
    func panelReturnsFocusToShortcuts() async throws {
        let library = makeLibrary(.shortcuts)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        try pressEscape(in: probe.window)
        await probe.settle(12)
        try type("zzqx", in: probe.window)
        await probe.settle(12)
        #expect(probe.strings.contains { $0.contains("No matching shortcuts") })
    }

    private func textFields(in view: NSView?) -> [NSTextField] {
        guard let view else { return [] }
        return ((view as? NSTextField).map { [$0] } ?? []) + view.subviews.flatMap { textFields(in: $0) }
    }

    /// The fields in view. The value boxes at the end of a long page exist before they are
    /// scrolled into the window, and they are no second search field.
    private func editableFields(in window: NSWindow) -> [NSTextField] {
        guard let content = window.contentView else { return [] }
        return textFields(in: content).filter {
            $0.isEditable && content.bounds.intersects($0.convert($0.bounds, to: content))
        }
    }

    private func pressDown(in window: NSWindow) throws {
        try press("\u{F701}", code: 125, in: window)
    }

    private func matchedShortcuts(_ query: String, _ library: SampleLibrary) -> Int {
        let config = library.controller.appState.config
        let entries = ShortcutsTableLogic.entries(config: config, menu: ShortcutsMenuSource.mainMenu)
        return ShortcutsTableLogic.sections(entries, query: query, config: config).flatMap(\.entries).count
    }

    @Test("Closing the panel gives the caret back to the one field that held it",
          arguments: [SettingsTab.models, .shortcuts])
    func panelReturnsFocusToItsField(tab: SettingsTab) async throws {
        let library = makeLibrary(tab)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        // Neither section has a field of its own: the settings search also filters its rows.
        let fields = editableFields(in: probe.window)
        try #require(fields.count == 1)
        let field = fields[0]
        #expect(probe.window.makeFirstResponder(field))
        await probe.settle(12)
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        #expect(probe.strings.contains { $0.contains("Find in settings") })
        try pressEscape(in: probe.window)
        await probe.settle(12)
        try type("sper", in: probe.window)
        await probe.settle(12)
        #expect(field.stringValue == "sper")
    }

    // Fails when Shortcuts draws a second field, or the page's field leaves the table unfiltered,
    // or the matching settings cover the matching shortcuts.
    @Test("The one field filters the shortcuts, counts them, and keeps them over the matching settings")
    func oneFieldFiltersShortcuts() async throws {
        let library = makeLibrary(.shortcuts)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        #expect(editableFields(in: probe.window).count == 1)
        try type("quill", in: probe.window)
        await probe.settle(20)
        let found = matchedShortcuts("quill", library)
        #expect(probe.strings.contains { $0.contains("\(found) of ") && $0.contains("shortcuts") })
        #expect(!probe.strings.contains { $0.contains("Go to setting") })
    }

    // Fails when the arrow keys stop at the last shortcut although settings follow it.
    @Test("The arrows step from the last shortcut into the matching settings, and Return opens one")
    func arrowsLeaveTheShortcutsForTheSettings() async throws {
        let library = makeLibrary(.shortcuts)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        try type("quill", in: probe.window)
        await probe.settle(20)
        for _ in 0..<matchedShortcuts("quill", library) {
            try pressDown(in: probe.window)
            await probe.settle(6)
        }
        try press("\r", code: 36, in: probe.window)
        await probe.settle(20)
        #expect(state.selectedSettingsTab != .shortcuts)
        #expect(!library.controller.isCapturingShortcut)
    }

    // Fails when the closing panel hands the caret to the field because it holds words, which
    // ends the recording the panel just started.
    @Test("Record new shortcut from the panel keeps recording over a filtered table")
    func panelRecordingSurvivesAFilter() async throws {
        let library = makeLibrary(.shortcuts)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let controller = library.controller
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        try type("meeting recording", in: probe.window)
        await probe.settle(20)
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        try press("\r", code: 36, in: probe.window)
        await probe.settle(20)
        #expect(controller.isCapturingShortcut)
        controller.cancelShortcutCapture()
    }

    // Fails when the category chip keeps a line of its own over the way back, where no list shows.
    @Test("In one column the category chip stands on the line of All models")
    func categoryChipOnTheWayBack() async throws {
        let library = makeLibrary(.models)
        defer { try? FileManager.default.removeItem(at: library.support) }
        // A page under 685 points has no room for the pane beside the list.
        let probe = RenderedViewProbe(page(library), width: 600, height: 800)
        defer { probe.close() }
        await probe.settle()
        // Right arrow opens the details of the selected model in one column.
        try press("\u{F703}", code: 124, in: probe.window)
        await probe.settle(20)
        let back = try node("All models", in: probe).frame
        let chip = try node("Category, ", in: probe).frame
        #expect(abs(back.midY - chip.midY) < 2)
        #expect(chip.minX > back.maxX)
    }

    @Test("The settings search lets go of the caret when the window takes it, and takes it back on the next Find")
    func searchLetsGoOfTheCaret() async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        for text in ["", "zoom"] {
            library.controller.appState.settingsSearchFocusRequest &+= 1
            await probe.settle(12)
            if !text.isEmpty { try type(text, in: probe.window) }
            await probe.settle(12)
            #expect(probe.window.firstResponder is NSTextView)
            #expect(probe.window.makeFirstResponder(nil))
            await probe.settle(12)
            #expect(probe.window.firstResponder === probe.window)
        }
    }

    @Test("A panel row that opens another section leaves the caret out of the settings search")
    func panelNavigationKeepsCaretWithTheSection() async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        state.settingsSearchFocusRequest &+= 1
        await probe.settle(12)
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        try type("shortcuts", in: probe.window)
        await probe.settle(12)
        try press("\r", code: 36, in: probe.window)
        await probe.settle(20)
        #expect(state.selectedSettingsTab == .shortcuts)
        try type("zzqx", in: probe.window)
        await probe.settle(12)
        #expect(probe.strings.contains { $0.contains("No matching shortcuts") })
    }

    enum KeyboardTaker: CaseIterable { case find, findKey, actions, searchField }

    @Test("Find, Actions and the settings search end a running shortcut recording, so the keys reach them",
          arguments: KeyboardTaker.allCases)
    func keyboardTakersEndRecording(taker: KeyboardTaker) async throws {
        let library = makeLibrary(.shortcuts)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let controller = library.controller
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        #expect(try node("Record shortcut", in: probe).press())
        await probe.settle(12)
        #expect(controller.isCapturingShortcut)
        let enabled = controller.appState.config.enablePushToTalk
        switch taker {
        case .find: #expect(try node("Find", in: probe).press())
        case .findKey: controller.appState.settingsSearchFocusRequest &+= 1
        case .actions: #expect(try node("Actions", in: probe).press())
        case .searchField:
            // The field may hold the caret from before the recording, so it lets go and takes it again.
            #expect(probe.window.makeFirstResponder(nil))
            await probe.settle(12)
            #expect(probe.window.makeFirstResponder(try #require(editableFields(in: probe.window).first)))
        }
        await probe.settle(12)
        #expect(!controller.isCapturingShortcut)
        if taker != .actions {
            try type("floating", in: probe.window)
            await probe.settle(12)
            #expect(probe.strings.contains { $0.contains("Keep visible when idle") })
        }
        #expect(controller.appState.config.enablePushToTalk == enabled)
    }

    @Test("Record shortcut from the panel keeps recording when the settings search held the caret")
    func panelRecordingSurvivesTheClose() async throws {
        let library = makeLibrary(.shortcuts)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let controller = library.controller
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        controller.appState.settingsSearchFocusRequest &+= 1
        await probe.settle(12)
        try pressActionsKey(in: probe.window)
        await probe.settle(12)
        try press("\r", code: 36, in: probe.window)
        await probe.settle(20)
        #expect(!probe.strings.contains { $0.contains("Find in settings") })
        #expect(controller.isCapturingShortcut)
        controller.cancelShortcutCapture()
    }

    @Test("A click in the search field counts as a click in a text field, and one on a row does not")
    func clicksInFields() async throws {
        let library = makeLibrary(.shortcuts)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        let content = try #require(probe.window.contentView)
        let fields = editableFields(in: probe.window)
        #expect(fields.count == 1)
        for field in fields {
            let frame = field.convert(field.bounds, to: nil)
            #expect(ShortcutCaptureClick.isTextField(at: NSPoint(x: frame.midX, y: frame.midY), in: content))
        }
        #expect(!ShortcutCaptureClick.isTextField(at: NSPoint(x: 700, y: 200), in: content))
    }

    /// A window that hangs from another one, as a popover or a sheet does, without being shown.
    private final class LinkedWindow: NSWindow {
        weak var popoverHost: NSWindow?
        weak var sheetHost: NSWindow?
        override var parent: NSWindow? { get { popoverHost } set {} }
        override var sheetParent: NSWindow? { sheetHost }
    }

    enum FindKeyCase: CaseIterable { case settings, overPanel, shifted, overGlobalSearch, otherPage, otherWindow, recording,
                                     popover, shiftedPopover, sheet, reopened }

    @Test("Command-F in the main window lands in the settings search on Settings, and in the global search elsewhere",
          arguments: FindKeyCase.allCases)
    func findKeyInTheMainWindow(_ route: FindKeyCase) async throws {
        let library = makeLibrary(route == .overPanel ? .shortcuts : .general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        if route == .otherPage { state.selectedTab = .dictionary }
        if route == .overGlobalSearch { state.globalSearchPresented = true }
        let dashboard = try #require(library.controller.installRefreshWindowsForTesting(history: true, preferences: false))
        // Built and never shown, so the test leaves the screen alone.
        dashboard.loadWindow()
        let window = try #require(dashboard.presentationWindow)
        defer {
            dashboard.close()
            window.contentView = nil
            _ = library.controller.installRefreshWindowsForTesting(history: false, preferences: false)
        }
        func settle() async {
            for _ in 0..<20 {
                window.contentView?.layoutSubtreeIfNeeded()
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
        await settle()
        if route == .reopened {
            dashboard.close()
            dashboard.loadWindow()
        }
        let request = state.settingsSearchFocusRequest
        if route == .overPanel {
            try pressActionsKey(in: window)
            await settle()
        }
        if route == .recording { #expect(library.controller.beginShortcutCapture()) }
        defer { library.controller.endShortcutCapture() }
        let other = LinkedWindow(contentRect: NSRect(x: 0, y: 0, width: 80, height: 80), styleMask: [.titled],
                                 backing: .buffered, defer: false)
        other.isReleasedWhenClosed = false
        other.popoverHost = [.popover, .shiftedPopover].contains(route) ? window : nil
        other.sheetHost = route == .sheet ? window : nil
        defer { other.close() }
        let shift = route == .shifted || route == .shiftedPopover
        try press(shift ? "F" : "f", code: 3, flags: shift ? [.command, .shift] : .command,
                  in: [.otherWindow, .popover, .shiftedPopover, .sheet].contains(route) ? other : window)
        await settle()
        switch route {
        case .settings, .overPanel, .popover, .reopened:
            #expect(!state.globalSearchPresented)
            #expect(state.settingsSearchFocusRequest == request + 1)
            try type("floating", in: window)
            await settle()
            #expect(renderedText(try #require(window.contentView)).contains { $0.contains("Keep visible when idle") })
        case .shifted, .shiftedPopover, .otherPage, .overGlobalSearch:
            #expect(state.globalSearchPresented)
            #expect(state.settingsSearchFocusRequest == request)
        case .otherWindow, .sheet, .recording:
            #expect(!state.globalSearchPresented)
            #expect(state.settingsSearchFocusRequest == request)
        }
    }

    enum FindMenuCase: CaseIterable { case settings, popover, otherPage, chat, chatPopover, terminal, sheet, otherWindow,
                                      besideVeil, behindVeil }

    @Test("Edit > Find runs in the window that has the keyboard and never pulls the main window forward",
          arguments: FindMenuCase.allCases)
    func findMenuItem(_ route: FindMenuCase) async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let controller = library.controller
        let state = controller.appState
        if route == .otherPage { state.selectedTab = .dictionary }
        if route == .besideVeil || route == .behindVeil {
            // The Meeting now overlay covers one display, and Settings may be open on another one.
            let now = Date()
            let due = UnifiedCalendarEvent(id: "due", title: "Fixture review", startDate: now.addingTimeInterval(30),
                                           endDate: now.addingTimeInterval(1_800), isAllDay: false, source: .eventKit)
            state.meetingNowOverlay = try #require(MeetingNowLogic.candidate(events: [due], now: now, leadTime: 60))
            state.meetingNowCoversDashboard = route == .behindVeil
        }
        let dashboard = try #require(controller.installRefreshWindowsForTesting(history: true, preferences: false))
        // Built and never shown, so the test leaves the screen alone.
        dashboard.loadWindow()
        let main = try #require(dashboard.presentationWindow)
        let suite = "find-menu-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let chat = controller.installChatWindowForTesting(defaults: defaults)
        let chatWindow = try #require(chat.presentationWindow)
        defer {
            for window in [main, chatWindow] { window.close(); window.contentView = nil }
            _ = controller.installRefreshWindowsForTesting(history: false, preferences: false)
            defaults.removePersistentDomain(forName: suite)
        }
        if route == .terminal { chat.model.mode = .terminal }
        let other = LinkedWindow(contentRect: NSRect(x: 0, y: 0, width: 80, height: 80), styleMask: [.titled],
                                 backing: .buffered, defer: false)
        other.isReleasedWhenClosed = false
        other.popoverHost = route == .popover ? main : route == .chatPopover ? chatWindow : nil
        other.sheetHost = route == .sheet ? main : nil
        defer { other.close() }
        let key: NSWindow = switch route {
        case .settings, .otherPage, .besideVeil, .behindVeil: main
        case .chat, .terminal: chatWindow
        case .popover, .chatPopover, .sheet, .otherWindow: other
        }
        let delegate = AppDelegate()
        delegate.sidebarOrderDefaults = defaults
        delegate.controller = controller
        delegate.keyWindow = { key }
        let edit = try #require(delegate.standardMenus().mainMenu.items.compactMap(\.submenu).first { $0.title == "Edit" })
        let find = try #require(edit.item(withTitle: "Find"))
        let settings = state.settingsSearchFocusRequest
        let chatFind = chat.model.findRequest

        let answers = ![.terminal, .sheet, .otherWindow].contains(route)
        #expect(delegate.validateMenuItem(find) == answers)
        _ = edit.performKeyEquivalent(with: try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0,
            windowNumber: key.windowNumber, context: nil, characters: "f",
            charactersIgnoringModifiers: "f", isARepeat: false, keyCode: 3)))
        for _ in 0..<20 {
            main.contentView?.layoutSubtreeIfNeeded()
            try? await Task.sleep(for: .milliseconds(20))
        }
        #expect(state.settingsSearchFocusRequest == settings + ([.settings, .popover, .besideVeil].contains(route) ? 1 : 0))
        #expect(chat.model.findRequest == chatFind + ([.chat, .chatPopover].contains(route) ? 1 : 0))
        #expect(state.globalSearchPresented == [.otherPage, .behindVeil].contains(route))
        #expect(!main.isVisible)
    }

    @Test("Find closes an open Jump to section panel, so the keys go to the search alone")
    func findClosesJumpPanel() async throws {
        let library = makeLibrary(.meetings)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library).environment(\.settingsMeetingsJumpRender, "Recording"),
                                      width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        #expect(probe.strings.contains("Sections"))
        library.controller.appState.settingsSearchFocusRequest &+= 1
        await probe.settle(12)
        #expect(!probe.strings.contains("Sections"))
        #expect(probe.window.firstResponder is NSTextView)
    }

    @Test("The sidebar names Command-F on its Search button only where the key opens it, as a column and as the rail",
          arguments: [false, true])
    func sidebarSearchNamesItsKey(isCollapsed: Bool) async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        for (tab, namesKey) in [(DashboardTab.meetings, true), (.settings, false)] {
            state.selectedTab = tab
            let probe = RenderedViewProbe(SidebarView(appState: state, controller: library.controller, isCollapsed: isCollapsed),
                                          width: isCollapsed ? 68 : 196, height: 800)
            defer { probe.close() }
            await probe.settle()
            let help = try node("Search all history", in: probe).help ?? ""
            #expect(help.contains("⌘F") == namesKey, "\(tab): \(help)")
        }
    }

    // Fails when the side list keeps the plate on the open section while results span every one.
    @Test("A search drops the side list's selected plate, as the header tabs do")
    func searchDropsTheSidePlate() async throws {
        let library = makeLibrary(.general)
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { probe.close() }
        await probe.settle()
        func openSectionIsPlated() -> Bool {
            probe.nodes.contains { $0.isSelected && $0.label?.contains("General") == true }
        }
        #expect(openSectionIsPlated())
        library.controller.appState.settingsSearchFocusRequest &+= 1
        await probe.settle(12)
        try type("reminder on meetings", in: probe.window)
        await probe.settle(12)
        #expect(!openSectionIsPlated())
    }

    @Test("The page draws header tabs in a window under the threshold and the side list from it up")
    func navigationFollowsWindow() async throws {
        for (width, showsTabs) in [(CGFloat(1023), true), (1024, false)] {
            let library = makeLibrary(.general)
            defer { try? FileManager.default.removeItem(at: library.support) }
            let probe = RenderedViewProbe(page(library, windowWidth: width), width: 900, height: 700)
            defer { probe.close() }
            await probe.settle()
            let text = probe.strings.joined(separator: "\n")
            #expect(text.contains("Tab 1 of 8") == showsTabs, "\(width)")
            #expect(text.contains("Experimental"), "\(width)")
            #expect(probe.node(containing: "Search settings and shortcuts") != nil, "\(width)")
        }
    }

    @Test("The form reads Loading settings until the first availability scan lands, then shows its rows")
    func loadingPlaceholder() async throws {
        let gate = DispatchSemaphore(value: 0)
        // The scan runs off the main thread, so holding it there never blocks the page.
        let library = makeLibrary(.general) { _ in
            _ = gate.wait(timeout: .now() + 20)
            gate.signal()
            return SettingsModelAvailability()
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        #expect(!state.awaitsFirstAvailabilityScan)
        let probe = RenderedViewProbe(page(library), width: 1225, height: 800)
        defer { gate.signal(); probe.close() }
        await probe.settle()
        #expect(state.awaitsFirstAvailabilityScan)
        #expect(probe.strings.contains("Loading settings"))
        #expect(!probe.strings.contains("Launch at login"))
        gate.signal()
        for _ in 0..<100 where state.awaitsFirstAvailabilityScan { await probe.settle(1) }
        await probe.settle()
        #expect(!state.awaitsFirstAvailabilityScan)
        #expect(!probe.strings.contains("Loading settings"))
        #expect(probe.strings.contains { $0.contains("Launch at login") })
    }

    // Fails when the language field can cut a name in half again.
    @Test("The language field offers only whole names")
    func languageSummariesKeepNamesWhole() {
        let forms = MistralLanguageChoices.fittingSummaries(["nl", "en", "de"])
        #expect(forms.first == MistralLanguageChoices.summary(["nl", "en", "de"]))
        #expect(forms.last == MistralLanguageChoices.name("nl") + ", …")
        #expect(forms.count == 3)
    }

    // Fails when the pasted text rides high in its face again, as it did at 150 percent, since
    // the field then takes a taller box than its cell and the chrome centres the box.
    @Test("Pasted fields take their cell height and stand centred in the face at both zooms")
    func pastedFieldsCentreInFace() throws {
        defer { TranscriberTheme.zoom.set(.percent100) }
        func textFields(in view: NSView) -> [NSTextField] {
            ([view as? NSTextField].compactMap { $0 }) + view.subviews.flatMap { textFields(in: $0) }
        }
        for step in [TranscriberZoomStep.percent100, .percent150] {
            TranscriberTheme.zoom.set(step)
            let fields: [AnyView] = [
                AnyView(PastableTextField(text: "https://models.example.test/v1", placeholder: "Address",
                                          commitsOnEndEditing: true, onChange: { _ in }, drawsBezel: false)
                    .settingsFieldChrome()),
                AnyView(PastableSecureField(text: "synthetic-key", placeholder: "Paste your key",
                                            commitsOnEndEditing: true, onChange: { _ in }, drawsBezel: false)
                    .settingsFieldChrome())
            ]
            for fieldView in fields {
                let host = NSHostingView(rootView: fieldView.frame(width: 320))
                host.frame = NSRect(x: 0, y: 0, width: 320, height: host.fittingSize.height)
                host.layoutSubtreeIfNeeded()
                let field = try #require(textFields(in: host).first)
                let cellHeight = ceil(field.cell?.cellSize.height ?? 0)
                let placed = field.convert(field.bounds, to: host)
                #expect(cellHeight > 0)
                #expect(abs(field.frame.height - cellHeight) <= 1.5)
                #expect(abs(placed.midY - host.bounds.height / 2) <= 2)
            }
        }
    }

    // Fails when the text in a pasted field rides high in its face again, or when its cell takes
    // leading room the face already gave, so the value starts past the select fields beside it.
    // The title rect is where the cell draws the value, the prompt or the secure dots, so its
    // middle against the middle of the face is the middle of the drawn ink for that font.
    @Test("Pasted field text stands centred in its face at both zooms with no extra leading room")
    func pastedFieldTextCentresInFace() throws {
        defer { TranscriberTheme.zoom.set(.percent100) }
        func textFields(in view: NSView) -> [NSTextField] {
            ([view as? NSTextField].compactMap { $0 }) + view.subviews.flatMap { textFields(in: $0) }
        }
        for step in [TranscriberZoomStep.percent100, .percent150] {
            TranscriberTheme.zoom.set(step)
            let fields: [AnyView] = [
                AnyView(PastableTextField(text: "https://models.example.test/v1", placeholder: "Address",
                                          commitsOnEndEditing: true, onChange: { _ in }, drawsBezel: false)
                    .settingsFieldChrome()),
                AnyView(PastableTextField(text: "", placeholder: "Address",
                                          commitsOnEndEditing: true, onChange: { _ in }, drawsBezel: false)
                    .settingsFieldChrome()),
                AnyView(PastableSecureField(text: "synthetic-key", placeholder: "Paste your key",
                                            commitsOnEndEditing: true, onChange: { _ in }, drawsBezel: false)
                    .settingsFieldChrome()),
                AnyView(PastableSecureField(text: "", placeholder: "Paste your key",
                                            commitsOnEndEditing: true, onChange: { _ in }, drawsBezel: false)
                    .settingsFieldChrome())
            ]
            for fieldView in fields {
                let host = NSHostingView(rootView: fieldView.frame(width: 320))
                host.frame = NSRect(x: 0, y: 0, width: 320, height: host.fittingSize.height)
                host.layoutSubtreeIfNeeded()
                let field = try #require(textFields(in: host).first)
                let cell = try #require(field.cell as? NSTextFieldCell)
                #expect(field.isEditable && field.isSelectable, "a field that takes no typing")
                if field is NSSecureTextField {
                    #expect(cell is VerticallyCentredSecureTextFieldCell)
                } else {
                    #expect(cell is VerticallyCentredTextFieldCell)
                }
                let title = field.convert(cell.titleRect(forBounds: field.bounds), to: host)
                let placed = field.convert(field.bounds, to: host)
                let font = try #require(field.font)
                let lineHeight = ceil(font.ascender - font.descender + font.leading)
                #expect(abs(title.midY - host.bounds.height / 2) <= 1)
                #expect(title.height > 0)
                #expect(title.height < field.bounds.height)
                #expect(title.height <= lineHeight + 1)
                #expect(abs(placed.minX - rem(TranscriberFieldStyle.sidePadding(.regular))) <= 1.5)
                let reference: NSTextFieldCell = field is NSSecureTextField
                    ? NSSecureTextFieldCell(textCell: "x")
                    : NSTextFieldCell(textCell: "x")
                reference.font = font
                reference.isBezeled = false
                let referenceTitle = reference.titleRect(forBounds: field.bounds)
                #expect(abs(title.minX - (placed.minX + referenceTitle.minX)) <= 1)
                let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                window.contentView = host
                host.layoutSubtreeIfNeeded()
                field.selectText(nil)
                let editor = try #require(field.currentEditor() as? NSTextView)
                let editorPlaced = editor.convert(editor.bounds, to: host)
                let fieldPlaced = field.convert(field.bounds, to: host)
                #expect(abs(editorPlaced.midY - fieldPlaced.midY) <= 2)
                window.close()
            }
        }
    }
}
