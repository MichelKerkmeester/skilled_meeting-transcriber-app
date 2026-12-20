// ───────────────────────────────────────────────────────────────
// MODULE: Sidebar Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import MuesliNativeApp

// MARK: - 1. SECTIONS
@Suite("Sidebar sections")
struct SidebarSectionTests {
    @Test("Every destination sits under Library or Capture once, Chat and the Settings row under App")
    func grouping() {
        let sections = SidebarOrder.sections(from: "")
        #expect(sections.map(\.section) == [.library, .capture])
        #expect(sections[0].tabs == [.meetings, .templates, .people, .dictionary])
        #expect(sections[1].tabs == [.dictations, .insights])
        #expect(SidebarOrder.footer == [.meetingChat, .settings])
        #expect(Set(SidebarOrder.displayOrder(from: "")) == Set(SidebarOrder.defaults).subtracting([.meetingChat]))
        #expect(SidebarOrder.footer.allSatisfy { SidebarSection.of($0) == .app })
        #expect(SidebarSection.allCases.map(\.title) == ["Library", "Capture", "App"])
    }

    @Test("Insights is a Capture destination with its label, icon and numbered shortcut")
    func insightsIsCaptureDestination() throws {
        #expect(SidebarSection.of(.insights) == .capture)
        #expect(DashboardTab.insights.sidebarLabel == "Insights")
        #expect(DashboardTab.insights.sidebarIcon == "chart.bar.xaxis")
        #expect(SidebarOrder.defaults.filter { $0 == .insights }.count == 1)
        #expect(SidebarOrder.defaults.firstIndex(of: .insights) == 1)
        let destinations = SidebarShortcuts.destinations(in: "")
        let shortcut = try #require(destinations.first { $0.tab == .insights }?.shortcut)
        #expect(shortcut.label == "⌘6")
    }

    @Test("An older saved order gains missing defaults once and keeps its arrangement")
    func oldSavedOrderGainsInsights() {
        let saved = "dictionary,meetings,dictations"
        let restored = SidebarOrder.tabs(from: saved)
        #expect(restored.filter { $0 == .insights }.count == 1)
        let sections = SidebarOrder.sections(from: saved)
        #expect(sections[0].tabs == [.dictionary, .meetings, .templates, .people])
        #expect(sections[1].tabs == [.dictations, .insights])
        #expect(SidebarOrder.tabs(from: SidebarOrder.encode(restored)) == restored)
    }

    @Test("A saved order drops retired rows and keeps every other entry in order with missing defaults appended")
    func savedSidebarOrderDropsRemovedRowsAndKeepsEveryOtherEntry() {
        let retiredFirst = "time" + "Turner"
        let retiredSecond = "vid" + "shots"
        let saved = "dictionary,\(retiredSecond),meetings,\(retiredFirst),people,meetingChat,insights"
        let restored = SidebarOrder.tabs(from: saved)
        #expect(restored == [.dictionary, .meetings, .people, .meetingChat, .insights, .dictations, .templates])
        #expect(restored.filter { $0 == .insights }.count == 1)
        let sections = SidebarOrder.sections(from: saved)
        #expect(sections[1].section == .capture)
        #expect(sections[1].tabs == [.insights, .dictations])
        #expect(sections[0].tabs == [.dictionary, .meetings, .people, .templates])
        #expect(SidebarOrder.tabs(from: SidebarOrder.encode(restored)) == restored)
    }

    @Test("A saved order keeps its order inside each section")
    func savedOrderWithinSections() {
        let saved = "dictionary,meetings,dictations,people"
        let sections = SidebarOrder.sections(from: saved)
        #expect(sections[0].tabs.prefix(3) == [.dictionary, .meetings, .people])
        #expect(sections[1].tabs.prefix(2) == [.dictations, .insights])
    }

    @Test("A drag lands only in its own section; a Move up keeps the row in its section")
    func dropsStayInSection() {
        #expect(SidebarOrder.acceptsDrop(of: .dictionary, onto: .meetings))
        #expect(!SidebarOrder.acceptsDrop(of: .dictionary, onto: .dictations))
        #expect(SidebarOrder.acceptsDrop(of: nil, onto: .dictations))
        let up = SidebarOrder.neighbors(of: .dictionary, in: "").above
        #expect(up == .people)
        let moved = SidebarOrder.moving(.dictionary, to: .people, in: "")
        #expect(SidebarOrder.sections(from: moved)[0].tabs == [.meetings, .templates, .dictionary, .people])
        #expect(SidebarOrder.sections(from: moved)[1].tabs == SidebarOrder.sections(from: "")[1].tabs)
    }

    @Test("Move up and Move down see the neighbours of the same section only")
    func neighbours() {
        let first = SidebarOrder.neighbors(of: .dictations, in: "")
        #expect(first.above == nil && first.below == .insights)
        let second = SidebarOrder.neighbors(of: .insights, in: "")
        #expect(second.above == .dictations && second.below == nil)
        let last = SidebarOrder.neighbors(of: .dictionary, in: "")
        #expect(last.above == .people && last.below == nil)
        let footer = SidebarOrder.neighbors(of: .settings, in: "")
        #expect(footer.above == nil && footer.below == nil)
    }
}

// MARK: - 2. SHORTCUTS AND ACCESSORIES
@Suite("Sidebar shortcuts")
@MainActor
struct SidebarShortcutTests {
    @Test("Command-1 to Command-9 count the rows from the top, as the View menu binds them")
    func viewMenuBindsEveryHint() throws {
        let destinations = SidebarShortcuts.destinations(in: "")
        // Six pages and Chat: Models and Shortcuts live in the Settings page.
        #expect(destinations.map(\.shortcut.label) == (1...7).map { "⌘\($0)" })
        #expect(destinations.map(\.tab) == Array((SidebarOrder.displayOrder(from: "") + [.meetingChat]).prefix(9)))

        let delegate = AppDelegate()
        delegate.sidebarOrderDefaults = try #require(UserDefaults(suiteName: "sidebar-keys-\(UUID())"))
        let mainMenu = delegate.standardMenus().mainMenu
        let viewMenu = try #require(mainMenu.item(withTitle: "View")?.submenu)
        #expect(Array(viewMenu.items.prefix(destinations.count)).map(\.title) == destinations.map(\.tab.sidebarLabel))
        for (tab, shortcut) in destinations {
            let item = try #require(viewMenu.item(withTitle: tab.sidebarLabel), "no View item for \(tab)")
            guard case .character(let key) = shortcut.key else { Issue.record("not a character key"); continue }
            #expect(item.keyEquivalent == key)
            #expect(item.keyEquivalentModifierMask == [.command])
            #expect(shortcut.isOwned(by: mainMenu))
            if tab != .dictations && tab != .meetings {
                #expect(item.action == #selector(AppDelegate.showSidebarDestination(_:)))
                #expect(item.representedObject as? String == tab.rawValue)
            }
        }
        #expect(SidebarShortcuts.search.isOwned(by: mainMenu))
    }

    @Test("Moving a row moves its number, and the View menu renumbers to match")
    func movingRenumbers() throws {
        let before = SidebarShortcuts.destinations(in: "")
        let moved = SidebarOrder.moving(.dictionary, to: .meetings, in: "")
        let after = SidebarShortcuts.destinations(in: moved)
        #expect(after.map(\.tab) == Array((SidebarOrder.displayOrder(from: moved) + [.meetingChat]).prefix(9)))
        #expect(SidebarShortcuts.shortcut(for: .dictionary, in: moved)?.label == "⌘1")
        #expect(SidebarShortcuts.shortcut(for: .dictionary, in: "") != SidebarShortcuts.shortcut(for: .dictionary, in: moved))
        #expect(Set(after.map(\.shortcut.label)) == Set(before.map(\.shortcut.label)))

        let defaults = try #require(UserDefaults(suiteName: "sidebar-renumber-\(UUID())"))
        let delegate = AppDelegate()
        delegate.sidebarOrderDefaults = defaults
        let mainMenu = delegate.standardMenus().mainMenu
        defaults.set(moved, forKey: SidebarOrder.preferenceKey)
        delegate.refreshDestinationItems(in: mainMenu)
        let viewMenu = try #require(mainMenu.item(withTitle: "View")?.submenu)
        #expect(viewMenu.item(withTitle: "Dictionary")?.keyEquivalent == "1")
        #expect(viewMenu.items.first?.title == "Dictionary")
        #expect(viewMenu.items.filter { $0.tag == AppDelegate.sidebarDestinationTag }.count == 9)
    }

    @Test("A destination without a key has none, and its tooltip is its name")
    func noKey() {
        #expect(SidebarShortcuts.shortcut(for: .settings, in: "") == nil)
        #expect(SidebarShortcuts.shortcut(for: .about, in: "") == nil)
        #expect(SidebarShortcuts.shortcut(for: .models, in: "") == nil)
        #expect(SidebarShortcuts.shortcut(for: .shortcuts, in: "") == nil)
        #expect(SidebarShortcuts.settings.label == "⌘,")
        #expect(SidebarShortcuts.help(for: .settings, label: "Settings", in: "") == "Settings")
        let first = SidebarOrder.displayOrder(from: "")[0]
        #expect(SidebarShortcuts.help(for: first, label: "Row", in: "") == "Row (⌘1)")
    }

    @Test("A saved order from before Chat moved to App drops Chat from the saved sections")
    func savedOrderWithChat() {
        let sections = SidebarOrder.sections(from: "timeline,meetingChat,meetings")
        #expect(!sections.flatMap(\.tabs).contains(.meetingChat))
        #expect(sections[0].tabs.first == .meetings)
    }

    @Test("Rows are Raycast's 28 points")
    func rowHeight() {
        #expect(SidebarMetrics.rowHeight == 28)
    }

    @Test("Hover shows the key in place of the count; Dictations counts its dictations")
    func accessories() {
        #expect(SidebarRowAccessory.accessory(for: .dictations, isHovered: false, dictationCount: 312) == .count(312))
        #expect(SidebarRowAccessory.accessory(for: .dictations, isHovered: true, dictationCount: 312)
            == SidebarShortcuts.shortcut(for: .dictations, in: "").map(SidebarRowAccessory.shortcut))
        #expect(SidebarRowAccessory.accessory(for: .dictations, isHovered: false, dictationCount: 0) == .none)
        #expect(SidebarRowAccessory.accessory(for: .about, isHovered: true, dictationCount: 5) == .none)
        #expect(SidebarRowAccessory.accessory(for: .dictionary, isHovered: false, dictationCount: 0, dictionaryCount: 35) == .count(35))
        #expect(SidebarRowAccessory.accessory(for: .dictionary, isHovered: false, dictationCount: 0, dictionaryCount: 0) == .none)
    }
}
