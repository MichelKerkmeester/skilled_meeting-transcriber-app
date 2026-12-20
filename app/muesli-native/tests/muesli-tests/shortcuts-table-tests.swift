// ───────────────────────────────────────────────────────────────
// MODULE: Shortcuts Table Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Testing
@testable import MuesliNativeApp

@Suite("Shortcuts table", .serialized)
@MainActor
struct ShortcutsTableTests {
    private let menu = AppDelegate().standardMenus().mainMenu

    // MARK: Rows

    @Test("Every menu key and every global shortcut is a row, the menu keys fixed")
    func completeReference() {
        let entries = ShortcutsTableLogic.entries(config: AppConfig(), menu: menu)
        #expect(Set(entries.map(\.id)).count == entries.count)
        #expect(entries.compactMap(\.assignment) == ShortcutAssignment.tableOrder)
        #expect(Set(ShortcutAssignment.tableOrder) == Set(ShortcutAssignment.allCases))
        for top in menu.items {
            for item in top.submenu?.items ?? [] where !item.isHidden && !item.keyEquivalent.isEmpty {
                let shortcut = ShortcutsTableLogic.shortcut(of: item)
                #expect(entries.contains { $0.isFixed && $0.binding == .fixed(shortcut!) }, "no row for \(item.title)")
            }
        }
        let area = { (title: String) in entries.first { $0.title == title }?.area }
        #expect(area("Undo") == .editing && area("Find") == .navigation && area("Settings") == .navigation)
        #expect(area("Stop recording") == .recording && area("Minimize") == .appAndWindow && area("Zoom in") == .navigation)
        #expect(area("Time Turner") == .navigation && area("Select all") == .editing && area("Close window") == .appAndWindow)
        // The hidden plain Command = of Zoom In repeats the visible Command + item.
        #expect(!entries.contains { $0.binding == .fixed(MuesliShortcut("=", .command)) })
    }

    @Test("The keys the list screens answer stay free of the menu bar")
    func screenKeysAvoidTheMenuBar() throws {
        for shortcut in ShortcutsTableLogic.screenShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
        for item in menu.items.flatMap({ $0.submenu?.items ?? [] }) where !item.keyEquivalent.isEmpty {
            let shortcut = try #require(ShortcutsTableLogic.shortcut(of: item))
            #expect(shortcut.isOwned(by: menu))
            #expect(ShortcutsTableLogic.menuItem(owning: shortcut, in: menu) != nil)
        }
    }

    @Test("A global shortcut's key cap lists modifiers in the macOS order")
    func capText() {
        #expect(HotkeyConfig.meetingRecordingDefault.capText == "⇧⌘R")
        #expect(HotkeyConfig.feedbackCaptureDefault.capText == "⌥⇧S")
        #expect(HotkeyConfig.quilDefault.capText == "fn")
        #expect(HotkeyConfig.combination(modifiers: [.command], keyCode: 49).capText == "⌘Space")
        #expect(HotkeyConfig.meetingRecordingDefault.listShortcut == MuesliShortcut("r", [.command, .shift]))
        #expect(HotkeyConfig.quilDefault.listShortcut == nil)
    }

    @Test("The action, shortcut and scope columns keep their fixed widths and availability takes the rest")
    func columns() {
        #expect(ShortcutsTableMetrics.actionWidth == 306)
        #expect(ShortcutsTableMetrics.shortcutWidth == 116)
        #expect(ShortcutsTableMetrics.scopeWidth == 148)
        let view = (try? String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/muesli-native-app/shortcuts-view.swift"), encoding: .utf8)) ?? ""
        #expect(view.contains("rem(ShortcutsTableMetrics.actionWidth)"))
        #expect(view.contains("rem(ShortcutsTableMetrics.shortcutWidth)"))
        #expect(view.contains("rem(ShortcutsTableMetrics.scopeWidth)"))
        #expect(view.contains(".frame(maxWidth: .infinity, alignment: .trailing)"))
    }

    // MARK: Search

    @Test("Search filters by action name, area, scope or key and keeps the area order")
    func search() {
        let config = AppConfig()
        let entries = ShortcutsTableLogic.entries(config: config, menu: menu)
        let titles = { (query: String) in
            ShortcutsTableLogic.sections(entries, query: query, config: config).flatMap { $0.entries.map(\.title) }
        }
        #expect(titles("dictate") == ["Hold to dictate"])
        #expect(titles("⌘J") == ["Ask about meetings"])
        #expect(titles("⌘K") == ["Open actions"])
        #expect(titles("command j") == ["Ask about meetings"])
        #expect(titles("shift cmd m") == ["Mark this moment", "Move to folder", "Merge with another person"])
        #expect(ShortcutsTableLogic.spelledChord(["opt", "ctrl", "r"]) == "⌃⌥R")
        #expect(ShortcutsTableLogic.spelledChord(["command", "jump"]) == nil)
        #expect(titles("zzqx").isEmpty)
        let meetingPage = entries.filter { $0.area == .meetingPage }.map(\.title)
        #expect(!meetingPage.isEmpty)
        #expect(titles("meeting page") == meetingPage)
        #expect(titles("global").count == ShortcutAssignment.tableOrder.count)
        let areas = ShortcutsTableLogic.sections(entries, query: "", config: config).map(\.area)
        #expect(areas == ShortcutsArea.allCases.filter(areas.contains))
        #expect(areas.first == .recording)
    }

    @Test("A row the screen reveals keeps its selection when the search clears; a typed edit drops it")
    func selectionAfterSearchEdit() {
        let held = "global-feedbackCapture"
        #expect(ShortcutsTableLogic.selectionAfterSearchEdit(current: "global-dictation", held: held, capturing: false) == held)
        #expect(ShortcutsTableLogic.selectionAfterSearchEdit(current: "global-dictation", held: nil, capturing: true) == "global-dictation")
        #expect(ShortcutsTableLogic.selectionAfterSearchEdit(current: "global-dictation", held: nil, capturing: false) == nil)
    }

    // MARK: Conflicts

    @Test("A chord a menu item owns gets a note naming that item")
    func menuConflict() {
        var config = AppConfig()
        config.enableFeedbackCapture = true
        config.feedbackCaptureHotkey = .combination(modifiers: [.command], keyCode: 4)
        #expect(ShortcutConflictLogic.note(for: .feedbackCapture, config: config, menu: menu)
                == "Conflicts with Hide \(AppIdentity.displayName) in the menu")
        #expect(ShortcutConflictLogic.conflicting(config: config, menu: menu) == [.feedbackCapture])
    }

    @Test("Overlapping global shortcuts and list keys conflict; a shortcut that is off never does")
    func otherConflicts() {
        var config = AppConfig()
        #expect(ShortcutConflictLogic.conflicting(config: config, menu: menu).isEmpty)

        config.enableMeetingRecordingHotkey = true
        config.meetingRecordingHotkey = .combination(modifiers: [.control, .option], keyCode: 2)
        #expect(ShortcutConflictLogic.note(for: .meetingRecording, config: config, menu: menu) == "Conflicts with Hold to dictate")
        #expect(ShortcutConflictLogic.note(for: .dictation, config: config, menu: menu)
                == "Conflicts with Start or stop meeting recording")

        config.meetingRecordingHotkey = .combination(modifiers: [.command], keyCode: 45)
        #expect(ShortcutConflictLogic.note(for: .meetingRecording, config: config, menu: menu) == "Conflicts with New meeting in Meetings")

        config.enableMeetingRecordingHotkey = false
        #expect(ShortcutConflictLogic.note(for: .meetingRecording, config: config, menu: menu) == nil)

        config.dictationHotkey = .combination(modifiers: [.command], keyCode: 49)
        #expect(ShortcutConflictLogic.note(for: .dictation, config: config, menu: menu) == "Conflicts with Spotlight")
    }

    // MARK: Recording

    @Test("Delete alone clears while recording; Escape cancels; held modifiers show live")
    func recorderClearAndHeldKeys() throws {
        var handler: ((NSEvent) -> NSEvent?)?
        var saved: [HotkeyConfig] = []
        var cleared = 0
        var releases = 0
        let recorder = HotkeyShortcutRecorder(addMonitor: { handler = $0; return NSObject() }, removeMonitor: { _ in }, keyWindow: { nil })
        _ = recorder.start(.meetingRecording, acquire: { true }, release: { releases += 1 },
                           clear: { cleared += 1 }, commit: { saved.append($0) })
        _ = handler?(try event(.flagsChanged, key: 59, flags: .control))
        #expect(recorder.heldModifiers == .control)
        _ = handler?(try event(.flagsChanged, key: 58, flags: [.control, .option]))
        #expect(recorder.heldModifiers == [.control, .option])
        _ = handler?(try event(.flagsChanged, key: 58, flags: .control))
        _ = handler?(try event(.flagsChanged, key: 59))
        #expect(recorder.heldModifiers.isEmpty)

        // Delete with a modifier is a chord attempt, not a clear.
        _ = handler?(try event(.keyDown, key: 51, flags: .control))
        #expect(cleared == 0 && recorder.target == .meetingRecording)

        #expect(handler?(try event(.keyDown, key: 51)) == nil)
        #expect(cleared == 1 && saved.isEmpty)
        #expect(recorder.target == nil && releases == 1 && recorder.heldModifiers.isEmpty)

        _ = recorder.start(.meetingRecording, acquire: { true }, release: { releases += 1 },
                           clear: { cleared += 1 }, commit: { saved.append($0) })
        _ = handler?(try event(.keyDown, key: 53))
        #expect(recorder.target == nil && cleared == 1 && saved.isEmpty && releases == 2)
    }

    @Test("Without a clear action Delete stays an ordinary key, as before")
    func recorderWithoutClear() throws {
        var handler: ((NSEvent) -> NSEvent?)?
        let recorder = HotkeyShortcutRecorder(addMonitor: { handler = $0; return NSObject() }, removeMonitor: { _ in }, keyWindow: { nil })
        defer { recorder.cancel() }
        _ = recorder.start(.dictation, requiresCombination: true, acquire: { true }, release: {}, commit: { _ in })
        _ = handler?(try event(.keyDown, key: 51))
        #expect(recorder.target == .dictation)
    }

    @Test("The recorder cell draws held modifiers in the macOS order")
    func heldGlyphs() {
        #expect(ShortcutRecorderCell.glyphs([.command, .control, .shift]) == ["⌃", "⇧", "⌘"])
        #expect(ShortcutRecorderCell.glyphs(.function) == ["fn"])
    }

    private func event(_ type: NSEvent.EventType, key: UInt16, flags: NSEvent.ModifierFlags = []) throws -> NSEvent {
        try #require(NSEvent.keyEvent(with: type, location: .zero, modifierFlags: flags, timestamp: 0,
            windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: key))
    }
}
