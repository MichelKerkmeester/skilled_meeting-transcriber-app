// ───────────────────────────────────────────────────────────────
// MODULE: Sidebar Section Order Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberApp
import TranscriberCore

@MainActor
@Suite("Sidebar section order")
struct SidebarSectionOrderTests {
    @Test("An untouched value keeps the default sections and the existing section readers")
    func defaultOrder() {
        #expect(SidebarOrder.sectionOrder(from: "") == [.library, .capture, .app])
        #expect(SidebarOrder.allSections(from: "").map(\.section) == [.library, .capture, .app])
        #expect(SidebarOrder.sections(from: "").map(\.section) == [.library, .capture])
        #expect(SidebarOrder.tabs(from: "") == SidebarOrder.defaults)
        #expect(SidebarOrder.displayOrder(from: "")
            == [.meetings, .templates, .people, .dictionary, .dictations, .insights])
        #expect(SidebarOrder.numberedDisplayOrder(from: "").last == .meetingChat)
    }

    @Test("Capture can stand above Library with every row in its own section")
    func captureAboveLibrary() {
        let saved = savedOrder([.capture, .library, .app])
        let groups = SidebarOrder.allSections(from: saved)
        #expect(groups.map(\.section) == [.capture, .library, .app])
        #expect(groups[0].tabs == [.dictations, .insights])
        #expect(groups[1].tabs == [.meetings, .templates, .people, .dictionary])
        #expect(groups[2].tabs == [.meetingChat])
        #expect(SidebarOrder.sections(from: saved).map(\.section) == [.capture, .library])
        #expect(SidebarOrder.tabs(from: saved) == SidebarOrder.defaults)
    }

    @Test("App on top puts Chat first in the keys, View menu and rail")
    func appOnTop() throws {
        let saved = savedOrder([.app, .library, .capture])
        let destinations = SidebarShortcuts.destinations(in: saved)
        #expect(destinations.map(\.tab).prefix(3) == [.meetingChat, .meetings, .templates])
        #expect(SidebarShortcuts.shortcut(for: .meetingChat, in: saved)?.label == "⌘1")
        #expect(SidebarShortcuts.shortcut(for: .meetings, in: saved)?.label == "⌘2")
        #expect(SidebarShortcuts.shortcut(for: .settings, in: saved) == nil)
        #expect(SidebarShortcuts.settings.label == "⌘,")
        #expect(SidebarRailLogic.scrollingTabs(from: saved).first == .meetingChat)

        let suite = "sidebar-section-keys-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(saved, forKey: SidebarOrder.preferenceKey)
        let delegate = AppDelegate()
        delegate.sidebarOrderDefaults = defaults
        let mainMenu = delegate.standardMenus().mainMenu
        let viewMenu = try #require(mainMenu.item(withTitle: "View")?.submenu)
        let items = viewMenu.items.filter { $0.tag == AppDelegate.sidebarDestinationTag }
        #expect(items.prefix(3).map(\.title) == ["Chat", "Meetings", "Templates"])
        #expect(items.prefix(3).map(\.keyEquivalent) == ["1", "2", "3"])
        #expect(items.count == destinations.count)
    }

    @Test("Every section moves above and below another without losing its rows")
    func sectionInsertion() {
        let appFirst = SidebarOrder.inserting(.app, relativeTo: .library, after: false, in: "")
        #expect(SidebarOrder.sectionOrder(from: appFirst) == [.app, .library, .capture])
        #expect(SidebarOrder.allSections(from: appFirst)[0].tabs == [.meetingChat])

        let libraryLast = SidebarOrder.inserting(.library, relativeTo: .app, after: true, in: "")
        #expect(SidebarOrder.sectionOrder(from: libraryLast) == [.capture, .app, .library])
        #expect(SidebarOrder.allSections(from: libraryLast)[2].tabs == [.meetings, .templates, .people, .dictionary])

        let captureFirst = SidebarOrder.moving(.capture, to: .library, in: "")
        #expect(SidebarOrder.sectionOrder(from: captureFirst) == [.capture, .library, .app])
        let captureLast = SidebarOrder.moving(.capture, to: .app, in: "")
        #expect(SidebarOrder.sectionOrder(from: captureLast) == [.library, .app, .capture])
        #expect(SidebarOrder.inserting(.app, relativeTo: .app, after: true, in: appFirst) == appFirst)
    }

    @Test("Row moves and insertions keep the saved section tokens")
    func rowMovesKeepSections() {
        let saved = savedOrder([.capture, .app, .library])
        let moved = SidebarOrder.moving(.dictionary, to: .people, in: saved)
        #expect(SidebarOrder.sectionOrder(from: moved) == [.capture, .app, .library])
        #expect(SidebarOrder.allSections(from: moved)[2].tabs == [.meetings, .templates, .dictionary, .people])

        let inserted = SidebarOrder.inserting(.insights, relativeTo: .dictations, after: true, in: moved)
        #expect(SidebarOrder.sectionOrder(from: inserted) == [.capture, .app, .library])
        #expect(SidebarOrder.allSections(from: inserted)[0].tabs == [.dictations, .insights])
        #expect(inserted.contains("section:capture"))
        #expect(inserted.contains("section:app"))
        #expect(inserted.contains("section:library"))
    }

    @Test("Unknown, double and missing section tokens never drop a section")
    func damagedSectionTokens() {
        let saved = "section:capture,section:unknown,section:capture,dictations,section:app"
        let order = SidebarOrder.sectionOrder(from: saved)
        #expect(order == [.capture, .app, .library])
        #expect(SidebarOrder.allSections(from: saved).map(\.section) == order)
        #expect(Set(SidebarOrder.tabs(from: saved)) == Set(SidebarOrder.defaults))
        #expect(SidebarOrder.tabs(from: saved).count == SidebarOrder.defaults.count)

        let encoded = SidebarOrder.encode(SidebarOrder.tabs(from: saved), sectionOrder: order)
        #expect(SidebarOrder.sectionOrder(from: encoded) == order)
        #expect(!encoded.contains("section:unknown"))
        for section in SidebarSection.allCases {
            #expect(encoded.components(separatedBy: "section:\(section.rawValue)").count == 2)
        }
    }

    @Test("Encoding repairs a damaged section array and an old row-only value still reads")
    func encodingAndLegacyValue() {
        let encoded = SidebarOrder.encode(SidebarOrder.defaults, sectionOrder: [.capture, .capture, .app])
        #expect(SidebarOrder.sectionOrder(from: encoded) == [.capture, .app, .library])
        #expect(encoded.hasPrefix("section:capture,section:app,section:library,"))

        let legacy = "meetingChat,dictations,meetings,dictionary"
        #expect(SidebarOrder.sectionOrder(from: legacy) == [.library, .capture, .app])
        #expect(SidebarOrder.tabs(from: legacy).prefix(4) == [.meetingChat, .dictations, .meetings, .dictionary])
        let moved = SidebarOrder.moving(.dictionary, to: .meetings, in: legacy)
        #expect(SidebarOrder.sectionOrder(from: moved) == [.library, .capture, .app])
        #expect(SidebarOrder.tabs(from: moved).contains(.dictionary))
    }

    @Test("Section neighbours and menu actions disable only the missing boundary")
    func sectionNeighborsAndActions() {
        #expect(SidebarOrder.neighbors(of: .library, in: "").above == nil)
        #expect(SidebarOrder.neighbors(of: .library, in: "").below == .capture)
        #expect(SidebarOrder.neighbors(of: .capture, in: "").above == .library)
        #expect(SidebarOrder.neighbors(of: .capture, in: "").below == .app)
        #expect(SidebarOrder.neighbors(of: .app, in: "").above == .capture)
        #expect(SidebarOrder.neighbors(of: .app, in: "").below == nil)

        var saved = ""
        let actions = SidebarSectionActions.menuActions(for: .library, in: saved) { source, target in
            saved = SidebarOrder.moving(source, to: target, in: saved)
        }
        #expect(actions.map(\.title) == ["Move section up", "Move section down"])
        #expect(!actions[0].isEnabled && actions[1].isEnabled)
        #expect(actions[0].valueText == "First section")
        actions[0].perform()
        #expect(saved.isEmpty)
        actions[1].perform()
        #expect(SidebarOrder.sectionOrder(from: saved) == [.capture, .library, .app])

        let last = SidebarSectionActions.menuActions(for: .app, in: "") { _, _ in }
        #expect(last[0].isEnabled && !last[1].isEnabled)
        #expect(last[1].valueText == "Last section")
    }

    @Test("Reset restores both rows and sections through the empty value")
    func resetRestoresEverything() {
        var saved = savedOrder([.app, .capture, .library])
        saved = SidebarOrder.moving(.dictionary, to: .meetings, in: saved)
        #expect(saved != "")
        saved = ""
        #expect(SidebarOrder.sectionOrder(from: saved) == [.library, .capture, .app])
        #expect(SidebarOrder.tabs(from: saved) == SidebarOrder.defaults)
        #expect(SidebarOrder.allSections(from: saved)[0].tabs == [.meetings, .templates, .people, .dictionary])
    }

    @Test("Row and section payloads stay separate and the bundle exports both")
    func payloadTypesStaySeparate() throws {
        let source = try readAppFile("native/sources/native-app/sidebar-order.swift")
        #expect(source.contains("com.skilled.transcriber.sidebar-tab"))
        #expect(source.contains("com.skilled.transcriber.sidebar-section"))
        #expect(source.contains("info.hasItemsConforming(to: [sidebarTabType])"))
        #expect(source.contains("info.hasItemsConforming(to: [sidebarSectionType])"))
        #expect(source.contains("SidebarDragSession.section == nil"))
        #expect(source.contains("SidebarDragSession.tab == nil"))
        #expect(source.contains("SidebarDragSession.begin(tab: tab)"))
        #expect(source.contains("SidebarDragSession.begin(section: section, cursorHandle: cursorHandle)"))

        let build = try readAppFile("scripts/build_native_app.sh")
        #expect(build.contains("<string>com.skilled.transcriber.sidebar-tab</string>"))
        #expect(build.contains("<string>com.skilled.transcriber.sidebar-section</string>"))
        #expect(build.contains("<string>app.transcriber.local-filing</string>"))
    }

    @Test("Section and row marks share their look and their physical release guard")
    func markerLookAndReleaseGuard() throws {
        let source = try readAppFile("native/sources/native-app/sidebar-order.swift")
        #expect(source.components(separatedBy: "SidebarDropMarkerReset(insertionAfter: $insertionAfter)").count == 3)
        #expect(source.components(separatedBy: "NSEvent.pressedMouseButtons & 1 == 0").count == 2)
        #expect(source.contains("SidebarDropMark(after: insertionAfter, inset: markerInset)"))
        #expect(source.contains("SidebarDropMark(after: markerAfter, inset: markerInset)"))
        #expect(source.contains("info.location.y >= sectionHeight / 2"))
        #expect(source.contains("func dropExited(info: DropInfo) { insertionAfter = nil }"))
    }

    @Test("Headings and movable rows expose section moves with motion and VoiceOver")
    func menusAndAccessibility() throws {
        let order = try readAppFile("native/sources/native-app/sidebar-order.swift")
        #expect(order.contains("title: \"Move section up\""))
        #expect(order.contains("title: \"Move section down\""))
        #expect(order.contains("title: \"Reset sidebar order\""))
        #expect(order.contains(".accessibilityAction(named: \"Move section up\")"))
        #expect(order.contains(".accessibilityAction(named: \"Move section down\")"))
        #expect(order.contains(".accessibilityHint(\"Drag to move this section"))
        #expect(order.contains("TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)"))
        #expect(order.contains("SidebarSectionActions.menuActions(for: section, in: savedOrder, move: moveSection)"))
    }

    @Test("The view draws every section in order with App card, scroll marks and heading controls")
    func viewFollowsSectionOrder() throws {
        let source = try readAppFile("native/sources/native-app/design-system/organisms/sidebar-view.swift")
        #expect(source.contains("SidebarOrder.allSections(from: savedSidebarOrder)"))
        #expect(source.contains("isFirst ? SidebarRowKey.top : .section(group.section)"))
        #expect(source.contains("if group.section == .app {\n                modelPreparationStatus"))
        #expect(source.contains("SidebarSectionDropModifier("))
        #expect(source.contains("SidebarSectionDragSourceModifier(section: section)"))
        #expect(source.contains("SidebarSectionReorderModifier(section: section, savedOrder: savedSidebarOrderBinding)"))
        #expect(source.contains("if tab == .meetingChat, AgentTerminalScreenPolicy.sidebarItemVisible"))
        #expect(source.contains("static func itemID(section: SidebarSection)"))
        #expect(source.contains("var sidebarOrder: String? = nil"))
        #expect(source.contains("var sectionDrop: SidebarSectionDropRenderState? = nil"))
    }

    @Test("Reference pictures cover Capture first, App first, a section mark and the rail")
    func referencePictureStates() {
        let names = Set(SidebarStateShots.screens().map(\.name))
        #expect(names.contains("23aa-sidebar-capture-first"))
        #expect(names.contains("23ab-sidebar-app-first"))
        #expect(names.contains("23ac-sidebar-section-drag"))
        #expect(names.contains("23ad-sidebar-capture-first-rail"))
    }

    private func savedOrder(_ sections: [SidebarSection]) -> String {
        SidebarOrder.encode(SidebarOrder.defaults, sectionOrder: sections)
    }

    private func readAppFile(_ relativePath: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(relativePath), encoding: .utf8)
    }
}
