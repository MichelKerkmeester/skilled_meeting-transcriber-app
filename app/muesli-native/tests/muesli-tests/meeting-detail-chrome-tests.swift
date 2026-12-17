// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Detail Chrome Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import MuesliCore
import Testing
@testable import MuesliNativeApp

// MARK: - 1. HELPERS
private enum DetailFixture {
    static func state(
        _ status: MeetingStatus = .completed,
        mode: MeetingDocumentMode = .notes,
        configure: (inout MeetingDetailChromeState) -> Void = { _ in }
    ) -> MeetingDetailChromeState {
        var state = MeetingDetailChromeState(status: status, documentMode: mode)
        configure(&state)
        return state
    }

    static func item(_ id: MeetingDetailActionItem.ID, in state: MeetingDetailChromeState) -> MeetingDetailActionItem? {
        MeetingDetailActionLogic.groups(state).flatMap(\.items).first { $0.id == id }
    }

    static func meeting(
        _ id: Int64,
        start: Date,
        minutes: Double = 30,
        status: MeetingStatus = .completed,
        savedRecordingPath: String? = nil
    ) -> MeetingRecord {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return MeetingRecord(
            id: id, title: "Meeting \(id)", startTime: formatter.string(from: start), durationSeconds: minutes * 60,
            rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil,
            savedRecordingPath: savedRecordingPath, status: status
        )
    }
}

// MARK: - 2. PRIMARY ACTION
@Suite("Meeting detail primary action")
struct MeetingDetailPrimaryActionTests {
    @Test("Return copies the notes on Notes and the transcript on Transcript")
    func copiesWhatIsShown() {
        #expect(MeetingDetailPrimaryAction.resolve(DetailFixture.state(mode: .notes)) == .copyNotes)
        #expect(MeetingDetailPrimaryAction.resolve(DetailFixture.state(mode: .transcript)) == .copyTranscript)
        #expect(MeetingDetailPrimaryAction.copyNotes.label == "Copy notes")
        #expect(MeetingDetailPrimaryAction.copyTranscript.label == "Copy transcript")
    }

    @Test("A resumable meeting still copies on Return; resuming takes its own key")
    func resumeNeverTakesReturn() {
        let state = DetailFixture.state { $0.canResume = true }
        #expect(MeetingDetailPrimaryAction.resolve(state) == .copyNotes)
        #expect(DetailFixture.item(.resume, in: state)?.shortcut == MeetingDetailShortcuts.resume)
    }

    @Test("Pages that show the notes editor copy the notes, whatever the switch held before")
    func editorPagesCopyNotes() {
        for status in [MeetingStatus.recording, .processing, .noteOnly, .failed] {
            #expect(MeetingDetailPrimaryAction.resolve(DetailFixture.state(status, mode: .transcript)) == .copyNotes)
        }
    }
}

// MARK: - 3. ACTION PANEL CONTENTS
@Suite("Meeting detail action panel")
struct MeetingDetailActionPanelTests {
    @Test("A finished meeting lists every former header action, Delete last")
    func finishedMeeting() {
        let state = DetailFixture.state {
            $0.canResume = true
            $0.hasSavedRecording = true
            $0.canRetranscribe = true
            $0.hasFolders = true
        }
        let ids = MeetingDetailActionLogic.ids(state)
        #expect(ids == [
            .copy, .notes, .transcript, .ask,
            .resume, .followUp, .playPause, .splitRecording,
            .export, .regenerate, .regenerateWith, .template, .retranscribe, .edit,
            .rename, .move, .people, .showRecording,
            .delete,
        ])
        let delete = DetailFixture.item(.delete, in: state)
        #expect(delete?.isDestructive == true && delete?.shortcut == MeetingDetailShortcuts.delete)
        #expect(DetailFixture.item(.move, in: state)?.shortcut == MeetingsBottomEdge.moveShortcut)
        #expect(DetailFixture.item(.regenerate, in: state)?.shortcut == MeetingDetailShortcuts.regenerate)
        #expect(DetailFixture.item(.export, in: state)?.opensPage == true)
        #expect(DetailFixture.item(.notes, in: state)?.isEnabled == false)
        #expect(DetailFixture.item(.transcript, in: state)?.isEnabled == true)
    }

    @Test("A split in progress shows its busy title and disables the Split recording action")
    func splitBusyState() {
        let idle = DetailFixture.state { $0.hasSavedRecording = true }
        #expect(DetailFixture.item(.splitRecording, in: idle)?.title == "Split recording")
        #expect(DetailFixture.item(.splitRecording, in: idle)?.isEnabled == true)
        let busy = DetailFixture.state {
            $0.hasSavedRecording = true
            $0.isSplitting = true
        }
        #expect(DetailFixture.item(.splitRecording, in: busy)?.title == "Splitting recording…")
        #expect(DetailFixture.item(.splitRecording, in: busy)?.isEnabled == false)
        #expect(busy.isBusy)
    }

    @Test("A live recording offers its controls, keeps Stop for the menu and gives Mark the move key")
    func liveRecording() {
        let state = DetailFixture.state(.recording) {
            $0.isCapturing = true
            $0.canRecordScreen = true
            $0.canDelete = false
        }
        let ids = MeetingDetailActionLogic.ids(state)
        #expect(ids == [
            .copy, .ask,
            .stopRecording, .pauseRecording, .markMoment, .recordScreen,
            .template,
            .rename, .move, .people,
            .discardRecording, .delete,
        ])
        #expect(DetailFixture.item(.stopRecording, in: state)?.shortcutIsMenuOwned == true)
        let mark = DetailFixture.item(.markMoment, in: state)
        #expect(mark?.shortcut == MeetingDetailShortcuts.mark && mark?.shortcutIsMenuOwned == false)
        // Mark holds Shift-Command-M during a recording, so Move shows no key.
        #expect(DetailFixture.item(.move, in: state)?.shortcut == nil)
        let sections = MeetingDetailActionLogic.groups(state).map { group in
            MuesliActionSection(id: group.id, actions: group.items.map {
                MuesliAction(id: $0.id.rawValue, title: $0.title, symbol: $0.symbol, shortcut: $0.shortcut,
                             isEnabled: $0.isEnabled, shortcutIsMenuOwned: $0.shortcutIsMenuOwned)
            })
        }
        #expect(MuesliActionPanelLogic.action(for: MeetingDetailShortcuts.mark, in: sections)?.id == "markMoment")
        #expect(MuesliActionPanelLogic.action(for: MeetingDetailShortcuts.stop, in: sections) == nil)
        #expect(DetailFixture.item(.delete, in: state)?.isEnabled == false)
        #expect(DetailFixture.item(.pauseRecording, in: state)?.title == "Pause recording")
        let paused = DetailFixture.state(.recording) { $0.isCapturing = true; $0.isPaused = true }
        #expect(DetailFixture.item(.pauseRecording, in: paused)?.title == "Resume recording")
    }

    @Test("A recording that is still preparing cannot be stopped, paused or marked yet")
    func preparingRecording() {
        let state = DetailFixture.state(.recording) { $0.isCapturing = false; $0.isPreparing = true }
        #expect(DetailFixture.item(.stopRecording, in: state)?.isEnabled == false)
        #expect(DetailFixture.item(.pauseRecording, in: state)?.isEnabled == false)
        #expect(DetailFixture.item(.markMoment, in: state) == nil)
        #expect(DetailFixture.item(.template, in: state)?.isEnabled == false)
    }

    @Test("A processing meeting has nothing to export or regenerate yet, and keeps its tabs")
    func processingMeeting() {
        let ids = MeetingDetailActionLogic.ids(DetailFixture.state(.processing))
        #expect(ids == [.copy, .notes, .transcript, .ask, .rename, .move, .people, .delete])
    }

    @Test("Regenerate waits for a configured provider and turns into Apply template when one is chosen")
    func regenerateStates() {
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.canSummarize = false })?.isEnabled == false)
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.isSummarizing = true })?.isEnabled == false)
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.hasPendingTemplate = true })?.title == "Apply template")
        #expect(DetailFixture.item(.applyRestore, in: DetailFixture.state { $0.hasRestorableNotes = true }) != nil)
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.isGranolaImport = true }) == nil)
    }

    @Test("Edit follows the switch and reads Done while an edit is open")
    func editTitles() {
        #expect(DetailFixture.item(.edit, in: DetailFixture.state(mode: .notes))?.title == "Edit notes")
        #expect(DetailFixture.item(.edit, in: DetailFixture.state(mode: .transcript))?.title == "Edit transcript")
        let editing = DetailFixture.state { $0.isEditing = true }
        #expect(DetailFixture.item(.edit, in: editing)?.title == "Done editing")
        #expect(DetailFixture.item(.resume, in: DetailFixture.state { $0.canResume = true; $0.isEditing = true })?.isEnabled == false)
    }

    @Test("Repair transcript is listed without a key when the transcript can be repaired")
    func repairTranscriptAction() {
        let state = DetailFixture.state { $0.canRepairTranscript = true }
        let item = DetailFixture.item(.repairTranscript, in: state)
        #expect(item?.title == "Repair transcript")
        #expect(item?.isEnabled == true)
        #expect(item?.shortcut == nil)
        let busy = DetailFixture.state {
            $0.canRepairTranscript = true
            $0.isRetranscribing = true
        }
        #expect(DetailFixture.item(.repairTranscript, in: busy)?.isEnabled == false)
    }

    @Test("Every shortcut is listed once on the page")
    func shortcutsAreUnique() {
        let state = DetailFixture.state {
            $0.canResume = true
            $0.hasSavedRecording = true
            $0.canRetranscribe = true
        }
        let shortcuts = MeetingDetailActionLogic.groups(state).flatMap(\.items).compactMap(\.shortcut)
        #expect(Set(shortcuts).count == shortcuts.count)
    }
}

// MARK: - 4. KEYS
@Suite("Meeting detail keys")
@MainActor
struct MeetingDetailKeyTests {
    @Test("Escape goes back only when no text input holds the keyboard")
    func escapeGoesBack() {
        #expect(MeetingDetailKeyLogic.outcome(for: .escape, focus: .none, chatOpen: false, canGoBack: true) == .back)
        #expect(MeetingDetailKeyLogic.outcome(for: .escape, focus: .singleLineField, chatOpen: false, canGoBack: true) == .ignore)
        #expect(MeetingDetailKeyLogic.outcome(for: .escape, focus: .none, chatOpen: false, canGoBack: false) == .ignore)
    }

    @Test("Escape closes the composer panel before it goes back")
    func escapeClosesComposerFirst() {
        #expect(MeetingDetailKeyLogic.outcome(for: .escape, focus: .none, chatOpen: true, canGoBack: true) == .closeChat)
        #expect(MeetingDetailKeyLogic.outcome(for: .escape, focus: .singleLineField, chatOpen: true, canGoBack: true) == .closeChat)
    }

    @Test("Return copies from the page, never from a field")
    func returnRunsPrimary() {
        #expect(MeetingDetailKeyLogic.outcome(for: .activate, focus: .none, chatOpen: false, canGoBack: true) == .runPrimary)
        #expect(MeetingDetailKeyLogic.outcome(for: .activate, focus: .singleLineField, chatOpen: false, canGoBack: true) == .ignore)
        #expect(MeetingDetailKeyLogic.outcome(for: .moveDown, focus: .none, chatOpen: false, canGoBack: true) == .ignore)
    }

    @Test("Command-J reaches the composer from the notes editor; the other keys stay with the editor")
    func editorKeys() {
        let ask = MeetingsBottomEdge.askShortcut
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(ask), focus: .multiLineEditor, chatOpen: false, canGoBack: true) == .toggleChat)
        let regenerate = MeetingDetailShortcuts.regenerate
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(regenerate), focus: .multiLineEditor, chatOpen: false, canGoBack: true) == .ignore)
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(regenerate), focus: .none, chatOpen: false, canGoBack: true) == .action(regenerate))
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(MeetingsBottomEdge.actionsShortcut), focus: .none,
                                              chatOpen: false, canGoBack: true) == .toggleActions)
    }

    @Test("Mark reaches a live recording from inside its notes editor, and nowhere else")
    func markWhileTyping() {
        let mark = MeetingDetailShortcuts.mark
        let live = MeetingDetailKeyLogic.editorShortcuts(isLive: true)
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(mark), focus: .multiLineEditor, chatOpen: false,
                                              canGoBack: true, editorShortcuts: live) == .action(mark))
        #expect(MuesliKeyRouting.command(for: mark, focus: .multiLineEditor, menuOwnsShortcut: false,
                                         editorShortcuts: live) == .shortcut(mark))
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(mark), focus: .multiLineEditor, chatOpen: false, canGoBack: true,
                                              editorShortcuts: MeetingDetailKeyLogic.editorShortcuts(isLive: false)) == .ignore)
    }

    @Test("The page keys are free in the app menu; Command-1 and Command-2 stay with the View menu")
    func pageKeysAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in MeetingDetailShortcuts.pageShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
        #expect(MuesliShortcut("1", .command).isOwned(by: menu))
        #expect(MuesliShortcut("2", .command).isOwned(by: menu))
        #expect(MeetingDetailShortcuts.stop.isOwned(by: menu))
        #expect(Set(MeetingDetailShortcuts.pageShortcuts).count == MeetingDetailShortcuts.pageShortcuts.count)
        #expect(MeetingDetailShortcuts.notes.label == "⌥⌘1")
        #expect(MeetingDetailShortcuts.copy.label == "⇧⌘C")
    }

    @Test("The meetings column keys are free in the app menu and on the page, and read as one cap each")
    func columnKeysAvoidMenuAndPage() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in MeetingsColumnLogic.shortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
            #expect(!MeetingDetailShortcuts.pageShortcuts.contains(shortcut), "\(shortcut.label) is a page key")
        }
        #expect(!MuesliShortcut("l", [.command, .option]).isOwned(by: menu))
        #expect(MeetingsColumnLogic.previousShortcut.label == "⌥⌘↑")
        #expect(MeetingsColumnLogic.toggleShortcut.label == "⌥⌘L")
        // Held Command makes the arrows reach the page as shortcuts; plain arrows still scroll the document.
        #expect(MuesliKeyRouting.command(for: MeetingsColumnLogic.nextShortcut, focus: .none, menuOwnsShortcut: false)
            == .shortcut(MeetingsColumnLogic.nextShortcut))
        #expect(MuesliKeyRouting.command(for: MeetingsColumnLogic.nextShortcut, focus: .multiLineEditor, menuOwnsShortcut: false) == nil)
    }

    @Test("The column steps to the meeting before or after, stays put at either end, and steps aside in a narrow page")
    func columnStepsAndHides() {
        let order: [Int64] = [5, 3, 9]
        #expect(MeetingsColumnLogic.neighbour(of: 3, in: order, step: -1) == 5)
        #expect(MeetingsColumnLogic.neighbour(of: 3, in: order, step: 1) == 9)
        #expect(MeetingsColumnLogic.neighbour(of: 5, in: order, step: -1) == nil)
        #expect(MeetingsColumnLogic.neighbour(of: 9, in: order, step: 1) == nil)
        #expect(MeetingsColumnLogic.neighbour(of: 42, in: order, step: 1) == 5)
        #expect(MeetingsColumnLogic.shows(width: rem(1028), hidden: false))
        #expect(!MeetingsColumnLogic.shows(width: rem(1028), hidden: true))
        #expect(!MeetingsColumnLogic.shows(width: rem(663), hidden: false))
    }

    @Test("The column key never hides the column unseen, stays off a chat citation, and offers a way back")
    func columnToggleAndReturn() {
        #expect(MeetingsColumnLogic.toggled(hidden: false, width: rem(1028)) == true)
        #expect(MeetingsColumnLogic.toggled(hidden: true, width: rem(1028)) == false)
        #expect(MeetingsColumnLogic.toggled(hidden: false, width: rem(663)) == nil)
        #expect(!MeetingsColumnLogic.shows(width: rem(1028), hidden: false, allowed: false))
        #expect(MeetingsColumnLogic.showsRevealButton(width: rem(1028), hidden: true, allowed: true))
        #expect(!MeetingsColumnLogic.showsRevealButton(width: rem(663), hidden: true, allowed: true))
        #expect(!MeetingsColumnLogic.showsRevealButton(width: rem(1028), hidden: true, allowed: false))
        #expect(!MeetingsColumnLogic.showsRevealButton(width: rem(1028), hidden: false, allowed: true))
        #expect(MeetingsColumnLogic.toggleTitle(hidden: true) == "Show meetings list")
    }

    @Test("The column walks the rows it draws, in the list's sort and its own search, and keeps a live chip")
    func columnOrderAndChips() {
        func meeting(_ id: Int64, _ title: String, _ start: String, _ status: MeetingStatus = .completed) -> MeetingRecord {
            MeetingRecord(id: id, title: title, startTime: start, durationSeconds: 1_500, rawTranscript: "",
                          formattedNotes: "", wordCount: 0, folderID: nil, status: status)
        }
        let meetings = [meeting(1, "Planning", "2026-12-09T09:00:00Z"), meeting(2, "Retro", "2026-12-10T09:00:00Z"),
                        meeting(3, "Planning review", "2026-12-11T09:00:00Z", .recording)]
        let now = ISO8601DateFormatter().date(from: "2026-12-11T12:00:00Z")!
        let newest = MeetingsColumnLogic.groups(meetings, filter: .all, sort: .newestFirst, query: "", now: now)
        #expect(MeetingsColumnLogic.order(newest) == [3, 2, 1])
        let oldest = MeetingsColumnLogic.groups(meetings, filter: .all, sort: .oldestFirst, query: "", now: now)
        #expect(MeetingsColumnLogic.order(oldest) == [1, 2, 3])
        let searched = MeetingsColumnLogic.groups(meetings, filter: .all, sort: .newestFirst, query: "planning", now: now)
        #expect(MeetingsColumnLogic.order(searched) == [3, 1])
        #expect(MeetingsColumnLogic.neighbour(of: 3, in: MeetingsColumnLogic.order(searched), step: 1) == 1)
        let live = MeetingsColumnLogic.accessories(for: meetings[2])
        #expect(live.first == .dot(.destructive, label: "Recording"))
        #expect(!live.contains { if case .tag = $0 { return true }; return false })
        #expect(MeetingsColumnLogic.accessories(for: meetings[0]).count == 1)
        #expect(MeetingsColumnLogic.escapeStep(query: "plan") == .clearQuery)
        #expect(MeetingsColumnLogic.escapeStep(query: "") == .leaveField)
    }

    @Test("A failed row draws an open ring, so it never reads as the live dot it shares a hue with")
    func columnFailedRing() {
        func meeting(_ id: Int64, _ status: MeetingStatus) -> MeetingRecord {
            MeetingRecord(id: id, title: "Planning", startTime: "2026-12-11T09:00:00Z", durationSeconds: 1_500,
                          rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil, status: status)
        }
        let live = MeetingsColumnLogic.accessories(for: meeting(1, .recording)).first
        let working = MeetingsColumnLogic.accessories(for: meeting(2, .processing)).first
        let failed = MeetingsColumnLogic.accessories(for: meeting(3, .failed)).first
        #expect(live == .dot(.destructive, label: "Recording"))
        #expect(working == .dot(.warning, label: "Processing"))
        #expect(failed == .ring(.destructive, label: "Failed"))
        #expect(failed != live)
        #expect(MeetingsColumnLogic.accessories(for: meeting(4, .completed)).allSatisfy {
            if case .text = $0 { return true }; return false
        })
    }

    @Test("Option-Command-F searches the column where it fits and opens the app's search where it does not")
    func columnSearchInNarrowPage() {
        #expect(MeetingsColumnLogic.searchTarget(width: rem(1028)) == .column)
        #expect(MeetingsColumnLogic.searchTarget(width: rem(MeetingsColumnLogic.minimumPageWidth)) == .column)
        #expect(MeetingsColumnLogic.searchTarget(width: rem(663)) == .appSearch)
        #expect(MeetingsColumnLogic.searchTitle(width: rem(1028)) == "Search meetings list")
        #expect(MeetingsColumnLogic.searchTitle(width: rem(663)) == "Search meetings")
    }
}

// MARK: - 5. HEADER
@Suite("Meeting detail header")
struct MeetingDetailHeaderTests {
    @Test("The crumb names where the back step goes")
    func crumb() {
        #expect(MeetingDetailHeaderLogic.crumb(forBackLabel: "Back to Meetings") == "Meetings")
        #expect(MeetingDetailHeaderLogic.crumb(forBackLabel: "Back to Chat") == "Chat")
        #expect(MeetingDetailHeaderLogic.crumb(forBackLabel: "") == "Meetings")
    }

    @Test("The document tabs read as tabs: larger than the old switch, a Mist rule, legible idle labels")
    func documentTabs() {
        #expect(MuesliUnderlineTabMetrics.labelSize >= 14)
        #expect(MuesliUnderlineTabMetrics.underline >= 2)
        #expect(MuesliUnderlineTabMetrics.height >= 32)
        // An idle tab is Ash, still 4.5:1 on the page and on the raised well.
        for surface in [MuesliTheme.backgroundBaseHex, MuesliTheme.backgroundRaisedHex] {
            #expect(MuesliContrast.ratio(MuesliTheme.listAshHex, surface) >= 4.5)
        }
        // The keys stay Option-Command-1 and Option-Command-2.
        #expect(MeetingDetailShortcuts.notes.label == MuesliShortcut("1", [.command, .option]).label)
        #expect(MeetingDetailShortcuts.transcript.label == MuesliShortcut("2", [.command, .option]).label)
    }

    @Test("A tight meta line folds the second name into the count")
    func metaLineFoldsNames() {
        #expect(MeetingDetailHeaderLogic.peopleSummary(["Avery Quinn", "Jordan Vale", "Sam Ortega"], shown: 1)
            == "Avery Quinn +2")
        #expect(MeetingDetailHeaderLogic.peopleSummary(["Avery Quinn"], shown: 1) == "Avery Quinn")
        #expect(MeetingDetailHeaderLogic.peopleSummary(["Avery Quinn", "Jordan Vale"], shown: 0) == "Avery Quinn +1")
    }

    @Test("The meta line reads date, length and up to two people")
    func metaLine() {
        let line = MeetingDetailHeaderLogic.metaLine(
            startTime: "2026-12-11T09:00:00Z", durationSeconds: 25 * 60, showsDuration: true,
            isGranolaImport: false, people: ["Avery Quinn", "Jordan Vale", "Sam Ortega"],
            locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "UTC")!
        )
        let parts = line.components(separatedBy: " · ")
        #expect(parts.count == 3)
        #expect(parts[0].contains("9:00"))
        #expect(parts[1] == "25 min")
        #expect(parts[2] == "Avery Quinn, Jordan Vale +1")
    }

    @Test("A live meeting and an import leave the length out, and nobody added leaves people out")
    func metaLineWithoutParts() {
        let live = MeetingDetailHeaderLogic.metaLine(
            startTime: "2026-12-11T09:00:00Z", durationSeconds: 600, showsDuration: false,
            isGranolaImport: false, people: [], locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "UTC")!
        )
        #expect(!live.contains("·"))
        let imported = MeetingDetailHeaderLogic.metaLine(
            startTime: "2026-12-11T09:00:00Z", durationSeconds: 600, showsDuration: true,
            isGranolaImport: true, people: ["Avery Quinn"], locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "UTC")!
        )
        #expect(imported.hasPrefix("Created "))
        #expect(imported.hasSuffix(" · Avery Quinn"))
        #expect(MeetingDetailHeaderLogic.peopleSummary(["  ", "Avery Quinn"]) == "Avery Quinn")
    }
}

// MARK: - 6. COMPOSER PANEL
@Suite("Meetings composer panel")
struct MeetingsComposerPanelTests {
    @Test("A meeting page gives the bottom edge to the action bar from every screen that opens it")
    func documentOwnsTheBar() {
        for tab in [DashboardTab.meetings, .dictations, .settings] {
            let closed = MeetingsBottomEdge.layout(tab: tab, navigation: .document(1), searchActive: false,
                                                   showsPeople: false, chatPanelOpen: false, documentOpen: true)
            #expect(closed == (.collapsed, true))
            let open = MeetingsBottomEdge.layout(tab: tab, navigation: .document(1), searchActive: false,
                                                 showsPeople: false, chatPanelOpen: true, documentOpen: true)
            #expect(open == (.panel, true))
        }
    }

    @Test("The opened composer floats over the page and only the docked one takes room")
    func panelFloats() {
        #expect(MeetingsBottomEdge.Composer.panel.floats)
        #expect(!MeetingsBottomEdge.Composer.panel.takesPageSpace)
        #expect(!MeetingsBottomEdge.Composer.collapsed.takesPageSpace)
        #expect(MeetingsBottomEdge.Composer.docked.takesPageSpace)
        #expect(!MeetingsBottomEdge.Composer.docked.floats)
    }

    @Test("Closing the panel folds the one composer away and keeps its draft")
    @MainActor
    func closeKeepsTheComposer() {
        let chrome = MeetingsListChrome()
        chrome.toggleChatPanel()
        let focus = chrome.chatFocusRequest
        chrome.closeChatPanel()
        #expect(!chrome.chatPanelOpen && chrome.chatFocusRequest == focus)
        // Folded, not removed: the same composer instance holds the draft between openings.
        let list = MeetingsBottomEdge.layout(tab: .meetings, navigation: .browser, searchActive: false,
                                             showsPeople: false, chatPanelOpen: false)
        let page = MeetingsBottomEdge.layout(tab: .meetings, navigation: .document(1), searchActive: false,
                                             showsPeople: false, chatPanelOpen: false, documentOpen: true)
        #expect(list.composer == .collapsed && page.composer == .collapsed)
    }
}

// MARK: - 7. PANEL STATE
@Suite("Muesli action panel state")
struct MuesliActionPanelStateTests {
    private var root: [MuesliActionSection] {
        [MuesliActionSection(id: "main", actions: [
            MuesliAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc"),
            MuesliAction(id: "move", title: "Move to folder…", symbol: "folder", children: [
                MuesliActionSection(id: "folders", actions: [
                    MuesliAction(id: "folder-1", title: "Clients", symbol: "folder"),
                ]),
            ]),
            MuesliAction(id: "off", title: "Disabled", symbol: "xmark", isEnabled: false),
        ])]
    }

    @Test("An action with choices opens a page, Escape steps back, then closes")
    func pagesAndBack() {
        var panel = MuesliActionPanelState()
        panel.open()
        let move = MuesliActionPanelLogic.flattened(root)[1]
        #expect(panel.run(move) == nil)
        #expect(panel.isOpen && panel.pageTitle == "Move to folder")
        #expect(panel.visibleSections(root: root).flatMap(\.actions).map(\.id) == ["folder-1"])
        panel.back()
        #expect(panel.isOpen && panel.pageTitle == nil)
        panel.back()
        #expect(!panel.isOpen)
    }

    @Test("Running a plain action closes the panel and hands it back; a disabled one does nothing")
    func runCloses() {
        var panel = MuesliActionPanelState()
        panel.open()
        let actions = MuesliActionPanelLogic.flattened(root)
        #expect(panel.run(actions[2]) == nil && panel.isOpen)
        #expect(panel.run(actions[0])?.id == "copy")
        #expect(!panel.isOpen)
    }

    @Test("The selection starts on the first action that can run and skips disabled ones")
    func selection() {
        var panel = MuesliActionPanelState()
        panel.open()
        #expect(panel.selectedID(root: root) == "copy")
        panel.move(by: 1, root: root)
        #expect(panel.selectedID(root: root) == "move")
        panel.move(by: 1, root: root)
        #expect(panel.selectedID(root: root) == "move")
        panel.query = "zzz"
        #expect(panel.selectedID(root: root) == nil)
    }
}

// MARK: - 8. MEETINGS LIST GAPS
@Suite("Meetings list today and rows")
struct MeetingsListGapTests {
    @Test("The band shows on the library, in a folder with meetings today, and hides during a search")
    func bandScope() {
        #expect(MeetingsListLogic.todayBandScope(selectedFolderID: nil, query: "") == .library)
        #expect(MeetingsListLogic.todayBandScope(selectedFolderID: 4, query: "  ") == .folder)
        #expect(MeetingsListLogic.todayBandScope(selectedFolderID: nil, query: "plan") == .hidden)
        #expect(MeetingsListLogic.todayBandScope(selectedFolderID: 4, query: "plan") == .hidden)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = Date(timeIntervalSince1970: 1_765_447_200)
        let event = UnifiedCalendarEvent(id: "e1", title: "Review", startDate: now.addingTimeInterval(3_600),
                                         endDate: now.addingTimeInterval(5_400), isAllDay: false, source: .eventKit)
        let empty = TodayOverviewLogic.overview(meetings: [], upcoming: TodayBandScope.folder.events([event]),
                                                now: now, calendar: calendar)
        #expect(TodayBandScope.folder.events([event]).isEmpty)
        #expect(!TodayBandScope.folder.shows(empty))
        #expect(TodayBandScope.library.shows(empty))
        let busy = TodayOverviewLogic.overview(meetings: [DetailFixture.meeting(1, start: now.addingTimeInterval(-3_600))],
                                               upcoming: [], now: now, calendar: calendar)
        #expect(TodayBandScope.folder.shows(busy))
        #expect(!TodayBandScope.hidden.shows(busy))
    }

    @Test("A row with a saved recording carries a gray recording symbol")
    func savedRecordingAccessory() {
        let start = Date(timeIntervalSince1970: 1_765_447_200)
        let saved = DetailFixture.meeting(1, start: start, savedRecordingPath: "/tmp/synthetic.wav")
        let accessories = MeetingsListLogic.accessories(for: saved, folderName: nil,
                                                        locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "UTC")!)
        #expect(accessories == [.symbol("speaker.wave.2", label: "Saved recording"), .text("10:00"), .text("30m")])
        let blank = DetailFixture.meeting(2, start: start, savedRecordingPath: "  ")
        #expect(!MeetingsListLogic.hasSavedRecording(blank))
    }

    @Test("An upcoming card follows the join default, and keeps only its non-recording part while recording")
    func eventPrimary() {
        for action in MeetingJoinDefaultAction.allCases {
            #expect(TodayEventPrimary.resolve(hasMeetingURL: true, joinDefault: action, isRecordingBusy: false) == .join(action))
        }
        #expect(TodayEventPrimary.resolve(hasMeetingURL: true, joinDefault: .joinAndRecord, isRecordingBusy: true) == .join(.joinOnly))
        #expect(TodayEventPrimary.resolve(hasMeetingURL: true, joinDefault: .joinOnly, isRecordingBusy: true) == .join(.joinOnly))
        #expect(TodayEventPrimary.resolve(hasMeetingURL: true, joinDefault: .recordOnly, isRecordingBusy: true) == .addToMeetings)
        #expect(TodayEventPrimary.resolve(hasMeetingURL: false, joinDefault: .joinAndRecord, isRecordingBusy: false) == .addToMeetings)
        #expect(TodayEventPrimary.addToMeetings.label == "Add to meetings")
        #expect(TodayEventPrimary.join(.joinOnly).label == "Join only")
    }

    @Test("While recording, the panel offers no join action that would start a second recording")
    func eventAlternatives() {
        #expect(TodayEventPrimary.alternatives(hasMeetingURL: true, joinDefault: .joinAndRecord, isRecordingBusy: true).isEmpty)
        #expect(TodayEventPrimary.alternatives(hasMeetingURL: true, joinDefault: .recordOnly, isRecordingBusy: true) == [.joinOnly])
        #expect(TodayEventPrimary.alternatives(hasMeetingURL: true, joinDefault: .joinAndRecord, isRecordingBusy: false)
                == [.joinOnly, .recordOnly])
        #expect(TodayEventPrimary.alternatives(hasMeetingURL: false, joinDefault: .joinAndRecord, isRecordingBusy: false).isEmpty)
    }
}

// MARK: - 9. MEETINGS COLUMN WIDTH
@Suite("Meetings column width")
struct MeetingsColumnWidthTests {
    @Test("A drag holds the column between its narrowest and widest, and a narrow page caps it")
    func dragIsClamped() {
        #expect(MeetingsColumnLogic.dragged(from: 260, by: 60.4, pageWidth: 1225) == 320)
        #expect(MeetingsColumnLogic.dragged(from: 260, by: -200, pageWidth: 1225) == MeetingsColumnLogic.minimumWidth)
        #expect(MeetingsColumnLogic.dragged(from: 260, by: 900, pageWidth: 1600) == MeetingsColumnLogic.maximumWidth)
        // The document keeps the room it has beside the default column at the narrowest page.
        #expect(MeetingsColumnLogic.maximumWidth(pageWidth: 1000) == 360)
        #expect(MeetingsColumnLogic.maximumWidth(pageWidth: MeetingsColumnLogic.minimumPageWidth) == MeetingsColumnLogic.width)
        #expect(MeetingsColumnLogic.maximumWidth(pageWidth: 300) == MeetingsColumnLogic.minimumWidth)
        #expect(MeetingsColumnLogic.clampedWidth(.nan) == MeetingsColumnLogic.width)
    }

    @Test("The stored width draws held to the page, and 0, a negative or a non-number draws the default")
    func storedWidthReads() {
        #expect(MeetingsColumnLogic.width(stored: 0) == MeetingsColumnLogic.width)
        #expect(MeetingsColumnLogic.width(stored: -40) == MeetingsColumnLogic.width)
        #expect(MeetingsColumnLogic.width(stored: .infinity) == MeetingsColumnLogic.width)
        #expect(MeetingsColumnLogic.width(stored: 340) == 340)
        #expect(MeetingsColumnLogic.width(stored: 900) == MeetingsColumnLogic.maximumWidth)
        #expect(MeetingsColumnLogic.width(stored: 340, pageWidth: 950) == 310)
    }

    @Test("A dragged width survives a relaunch, and the default or a double-click forgets it")
    func widthPersists() throws {
        let suite = "meetings-column-width-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(defaults.double(forKey: MeetingsColumnLogic.widthKey) == 0)
        defaults.set(MeetingsColumnLogic.storedValue(for: 333.6), forKey: MeetingsColumnLogic.widthKey)
        let relaunched = try #require(UserDefaults(suiteName: suite))
        #expect(MeetingsColumnLogic.width(stored: relaunched.double(forKey: MeetingsColumnLogic.widthKey)) == 334)
        #expect(MeetingsColumnLogic.storedValue(for: MeetingsColumnLogic.width) == 0)
        #expect(MeetingsColumnLogic.storedValue(for: 1_000) == Double(MeetingsColumnLogic.maximumWidth))
        #expect(MeetingsColumnLogic.widthKey != MeetingsColumnLogic.hiddenKey)
    }

    @Test("A drag that ends, is cancelled or loses its edge leaves the stored width and pops its cursor once")
    func cancelledDragLeavesNothingBehind() {
        let drag = MeetingsColumnDrag(start: 260, translation: 120)
        #expect(drag.width(pageWidth: 1600, zoom: 1) == 380)
        #expect(drag.width(pageWidth: 1600, zoom: 2) == 320)
        #expect(MeetingsColumnLogic.drawnWidth(live: drag.width(pageWidth: 1600, zoom: 1), stored: 300, pageWidth: 1600) == 380)
        // A cleared gesture state reports no live width, so the stored width draws again.
        #expect(MeetingsColumnLogic.drawnWidth(live: nil, stored: 300, pageWidth: 1600) == 300)
        #expect(MeetingsColumnLogic.drawnWidth(live: nil, stored: 0, pageWidth: 1600) == MeetingsColumnLogic.width)

        var hold = MeetingsColumnCursorHold()
        #expect(hold.update(isDragging: true) == .push)
        #expect(hold.update(isDragging: true) == .none)
        #expect(hold.update(isDragging: false) == .pop)
        #expect(hold.update(isDragging: false) == .none)
        #expect(hold.release() == .none)
        #expect(hold.update(isDragging: true) == .push)
        #expect(hold.release() == .pop)
        #expect(!hold.isPushed)
    }
}
