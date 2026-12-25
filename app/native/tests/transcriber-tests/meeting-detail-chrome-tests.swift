// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Detail Chrome Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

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
    @Test("Copy takes the notes on Notes and the transcript on Transcript")
    func copiesWhatIsShown() {
        #expect(MeetingDetailPrimaryAction.resolve(DetailFixture.state(mode: .notes)) == .copyNotes)
        #expect(MeetingDetailPrimaryAction.resolve(DetailFixture.state(mode: .transcript)) == .copyTranscript)
        #expect(MeetingDetailPrimaryAction.copyNotes.label == "Copy notes")
        #expect(MeetingDetailPrimaryAction.copyTranscript.label == "Copy transcript")
    }

    @Test("A resumable meeting still copies; resuming takes its own key")
    func resumeTakesItsOwnKey() {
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

    @Test("A recording that shows only its transcript copies the transcript, and no finished page follows that")
    func liveTranscriptCopies() {
        let live = DetailFixture.state(.recording, mode: .notes) { $0.showsOnlyLiveTranscript = true }
        #expect(MeetingDetailPrimaryAction.resolve(live) == .copyTranscript)
        #expect(DetailFixture.item(.copy, in: live)?.title == "Copy transcript")
        #expect(MeetingDetailPrimaryAction.resolve(DetailFixture.state(mode: .notes) { $0.showsOnlyLiveTranscript = true }) == .copyNotes)
    }

    @Test("Undo and Redo are rows of the panel while a notes editor is open, with the keys of the Edit menu")
    func notesHistoryRows() {
        #expect(DetailFixture.item(.undoNotes, in: DetailFixture.state(mode: .notes)) == nil)
        for status in [MeetingStatus.completed, .recording, .processing, .noteOnly] {
            let state = DetailFixture.state(status, mode: .notes) { $0.canUndoNotes = true }
            #expect(DetailFixture.item(.undoNotes, in: state)?.isEnabled == true)
            #expect(DetailFixture.item(.redoNotes, in: state)?.isEnabled == false)
            // The page must not take the key from a title or a search field that is typed in.
            #expect(DetailFixture.item(.undoNotes, in: state)?.shortcutIsMenuOwned == true)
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
            .export, .regenerate, .regenerateWith, .template, .retranscribe,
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
        // Done would write the whole transcript over the first part, and a second pass its text.
        for change in [\MeetingDetailChromeState.isEditing, \MeetingDetailChromeState.isRetranscribing] {
            let changing = DetailFixture.state {
                $0.hasSavedRecording = true
                $0[keyPath: change] = true
            }
            #expect(DetailFixture.item(.splitRecording, in: changing)?.isEnabled == false)
        }
    }

    @Test("A resumed meeting shows Split recording dimmed with its reason")
    func splitOfResumedMeeting() {
        let resumed = DetailFixture.state {
            $0.hasSavedRecording = true
            $0.holdsSeveralSessions = true
        }
        let item = DetailFixture.item(.splitRecording, in: resumed)
        #expect(item?.isEnabled == false)
        #expect(item?.subtitle?.contains("resumed") == true)
        #expect(DetailFixture.item(.splitRecording, in: DetailFixture.state { $0.hasSavedRecording = true })?.subtitle == nil)
    }

    @Test("The page of a left-over recording steers no other meeting")
    func leftOverPageOwnsNothing() {
        #expect(MeetingsRecordingOwnership.recordsAnother(than: 1, recordingID: 2))
        #expect(!MeetingsRecordingOwnership.recordsAnother(than: 1, recordingID: 1))
        #expect(!MeetingsRecordingOwnership.recordsAnother(than: 1, recordingID: nil))
    }

    /// A split behind the open editor came back with Done: the first part got the lines of every part.
    @Test("Split recording waits for an open transcript edit and any other run, and no edit starts during a split")
    func splitWaitsForOtherWork() {
        let paths: [WritableKeyPath<MeetingDetailChromeState, Bool>] = [\.isEditing, \.isSummarizing, \.isRetranscribing]
        for path in paths {
            let state = DetailFixture.state {
                $0.hasSavedRecording = true
                $0[keyPath: path] = true
            }
            #expect(DetailFixture.item(.splitRecording, in: state)?.isEnabled == false)
        }
        func edit(isEditing: Bool, isSplitting: Bool) -> MeetingDetailActionItem? {
            DetailFixture.item(.edit, in: DetailFixture.state(.completed, mode: .transcript) {
                $0.isEditing = isEditing
                $0.isSplitting = isSplitting
            })
        }
        #expect(edit(isEditing: false, isSplitting: false)?.isEnabled == true)
        #expect(edit(isEditing: false, isSplitting: true)?.isEnabled == false)
        #expect(edit(isEditing: true, isSplitting: true)?.isEnabled == true)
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
            TranscriberActionSection(id: group.id, actions: group.items.map {
                TranscriberAction(id: $0.id.rawValue, title: $0.title, symbol: $0.symbol, shortcut: $0.shortcut,
                             isEnabled: $0.isEnabled, shortcutIsMenuOwned: $0.shortcutIsMenuOwned)
            })
        }
        #expect(TranscriberActionPanelLogic.action(for: MeetingDetailShortcuts.mark, in: sections)?.id == "markMoment")
        #expect(TranscriberActionPanelLogic.action(for: MeetingDetailShortcuts.stop, in: sections) == nil)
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

    @Test("A processing meeting has nothing to export or regenerate yet, and one document")
    func processingMeeting() {
        let ids = MeetingDetailActionLogic.ids(DetailFixture.state(.processing))
        #expect(ids == [.copy, .ask, .rename, .move, .people, .delete])
    }

    @Test("Regenerate waits for a configured provider and turns into Apply template when one is chosen")
    func regenerateStates() {
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.canSummarize = false })?.isEnabled == false)
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.isSummarizing = true })?.isEnabled == false)
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.hasPendingTemplate = true })?.title == "Apply template")
        // The panel and the row beside the tabs run one action, so they share its words.
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.hasPendingTemplate = false })?.title
            == MeetingTabAction.regenerate.title(hasTemplateChange: false))
        #expect(DetailFixture.item(.applyRestore, in: DetailFixture.state { $0.hasRestorableNotes = true }) != nil)
        #expect(DetailFixture.item(.regenerate, in: DetailFixture.state { $0.isGranolaImport = true }) == nil)
    }

    @Test("The tab actions have one whole name each, and a refused capture asks to try again like a start")
    func wholeNames() {
        #expect(MeetingTabAction.regenerate.title(hasTemplateChange: false) == "Regenerate summary")
        #expect(MeetingTabAction.regenerate.title(hasTemplateChange: true) == "Apply template")
        #expect(TranscriberRecordingBarLogic.retryTitle == MeetingStartCopy.retryTitle)
    }

    /// Regenerate beside the tabs replaced the notes of an import, and nothing on the page brought them back.
    @Test("Replaced notes can be restored on every finished meeting, an import included", arguments: [false, true])
    func restoreShowsForImports(isImport: Bool) {
        #expect(MeetingTabAction.actions(for: .notes).contains(.regenerate))
        #expect(DetailFixture.item(.applyRestore, in: DetailFixture.state {
            $0.isGranolaImport = isImport
            $0.hasRestorableNotes = true
        })?.isEnabled == true)
        #expect(DetailFixture.item(.applyRestore, in: DetailFixture.state { $0.isGranolaImport = isImport }) == nil)
    }

    @Test("Edit stays for the transcript and reads Done while an edit is open")
    func editTitles() {
        #expect(DetailFixture.item(.edit, in: DetailFixture.state(mode: .notes)) == nil)
        #expect(DetailFixture.item(.edit, in: DetailFixture.state(mode: .transcript))?.title == "Edit transcript")
        let editing = DetailFixture.state { $0.isEditing = true; $0.documentMode = .transcript }
        #expect(DetailFixture.item(.edit, in: editing)?.title == "Done editing")
        let running = DetailFixture.state { $0.isRetranscribing = true; $0.documentMode = .transcript }
        #expect(DetailFixture.item(.edit, in: running)?.isEnabled == false)
        let editingWhileRunning = DetailFixture.state {
            $0.isEditing = true
            $0.isRetranscribing = true
            $0.documentMode = .transcript
        }
        #expect(DetailFixture.item(.edit, in: editingWhileRunning)?.isEnabled == true, "Done always leaves the editor")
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

    @Test("The steps through the list show both rows when one of them has somewhere to go")
    func neighbourRows() {
        #expect(DetailFixture.item(.nextMeeting, in: DetailFixture.state()) == nil)
        let last = DetailFixture.state { $0.hasPreviousMeeting = true }
        #expect(DetailFixture.item(.previousMeeting, in: last)?.isEnabled == true)
        #expect(DetailFixture.item(.nextMeeting, in: last)?.isEnabled == false)
        #expect(DetailFixture.item(.nextMeeting, in: last)?.shortcut?.label == "⌥⌘↓")
        #expect(DetailFixture.item(.previousMeeting, in: DetailFixture.state(.recording) { $0.hasPreviousMeeting = true }) == nil)
    }

    @Test("Every shortcut is listed once on the page")
    func shortcutsAreUnique() {
        let state = DetailFixture.state {
            $0.canResume = true
            $0.hasSavedRecording = true
            $0.canRetranscribe = true
            $0.hasNextMeeting = true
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

    @Test("Return runs nothing, because Copy has one key in every state")
    func returnRunsNothing() {
        #expect(MeetingDetailKeyLogic.outcome(for: .activate, focus: .none, chatOpen: false, canGoBack: true) == .ignore)
        for status in [MeetingStatus.recording, .processing, .completed, .noteOnly, .failed] {
            let copy = DetailFixture.item(.copy, in: DetailFixture.state(status))
            #expect(copy?.shortcut == MeetingDetailShortcuts.copy && copy?.isEnabled == true)
            #expect(DetailFixture.item(.copy, in: DetailFixture.state(status) { $0.canCopy = false })?.isEnabled == false)
        }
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

    @Test("The steps through the list leave every caret alone")
    func neighbourKeys() {
        let next = MeetingDetailShortcuts.nextMeeting
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(next), focus: .none, chatOpen: false, canGoBack: true) == .action(next))
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(next), focus: .singleLineField, chatOpen: false, canGoBack: true) == .ignore)
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(next), focus: .multiLineEditor, chatOpen: false, canGoBack: true) == .ignore)
    }

    @Test("Mark reaches a live recording from inside its notes editor, and nowhere else")
    func markWhileTyping() {
        let mark = MeetingDetailShortcuts.mark
        let live = MeetingDetailKeyLogic.editorShortcuts(isLive: true)
        #expect(MeetingDetailKeyLogic.outcome(for: .shortcut(mark), focus: .multiLineEditor, chatOpen: false,
                                              canGoBack: true, editorShortcuts: live) == .action(mark))
        #expect(TranscriberKeyRouting.command(for: mark, focus: .multiLineEditor, menuOwnsShortcut: false,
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
        #expect(TranscriberShortcut("1", .command).isOwned(by: menu))
        #expect(TranscriberShortcut("2", .command).isOwned(by: menu))
        #expect(MeetingDetailShortcuts.stop.isOwned(by: menu))
        #expect(Set(MeetingDetailShortcuts.pageShortcuts).count == MeetingDetailShortcuts.pageShortcuts.count)
        #expect(MeetingDetailShortcuts.notes.label == "⌥⌘1")
        #expect(MeetingDetailShortcuts.copy.label == "⇧⌘C")
    }

}

// MARK: - 8. HEADER
@Suite("Meeting detail header")
struct MeetingDetailHeaderTests {
    @MainActor
    @Test("A meeting without people offers Add people, and the action opens the sheet")
    func emptyPeople() async throws {
        let page = try await MeetingPageProbe.make(width: 930, prepare: { library, id in
            for person in try library.store.listMeetingParticipants(meetingID: id) {
                try library.store.removeMeetingParticipant(meetingID: id, participantIdentifier: person.participantIdentifier)
            }
            // The open fixture meeting also carries confirmed speakers, which still count as its people.
            try library.store.replaceSpeakerRows(meetingID: id, prints: [], assignments: [], rejections: [])
        })
        defer { page.close() }
        await page.show()
        #expect(await page.waitForControl("Add people"), "Add people never appeared")
        try await page.press("Add people")
        #expect(await page.waitForSheet { $0.contains("Find participants") })
        #expect(page.sheetText.contains("Done"))
    }

    @MainActor
    @Test("The people count stands in the header, and a request of the list opens the sheet once")
    func peopleRequest() async throws {
        let page = try await MeetingPageProbe.make(width: 930, prepare: { library, id in
            for name in ["Avery Quinn", "Jordan Vale"] {
                try library.store.attachMeetingParticipant(meetingID: id, participant:
                    MeetingParticipantDraft(participantIdentifier: "manual:\(name)", displayName: name))
            }
        })
        defer { page.close() }
        await page.show()
        #expect(page.control("Add people") == nil)
        #expect(page.has("people, opens the list"))
        page.chrome.peopleRequest = page.meetingID
        await page.settle()
        #expect(page.chrome.peopleRequest == nil)
        #expect(await page.waitForSheet { $0.contains("Remove Avery Quinn") })
    }

    @Test("The people sheet stays inside its window at every zoom")
    func peopleSheetSize() {
        for factor in [CGFloat(1), 1.5, 2] {
            for window in [CGSize(width: 520, height: 420), CGSize(width: 1_225, height: 790)] {
                let size = MeetingPeopleSheetMetrics.size(window: window, factor: factor)
                #expect(size.width <= window.width - 48 && size.height <= window.height - 48)
            }
        }
        #expect(MeetingPeopleSheetMetrics.size(window: nil, factor: 1.5) == CGSize(width: 720, height: 690))
    }

    @Test("The people sheet header chip is regular and its footer shares the sheet side")
    func peopleSheetEdges() throws {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let sheet = try String(contentsOf: app.appendingPathComponent("native/sources/native-app/meeting-participants-view.swift"), encoding: .utf8)
        #expect(sheet.contains("TranscriberButtonLabel(\"Add person\", size: .regular, trailing: .caretDown)"))
        #expect(sheet.contains(".transcriberTriggerChrome(.chip, size: .regular)"))
        #expect(sheet.contains("TranscriberSheetFooter(height: MeetingPeopleSheetMetrics.footerHeight, horizontalPadding: TranscriberTheme.spacing16)"))
    }

    @Test("The crumb names where the back step goes")
    func crumb() {
        #expect(MeetingDetailHeaderLogic.crumb(forBackLabel: "Back to Meetings") == "Meetings")
        #expect(MeetingDetailHeaderLogic.crumb(forBackLabel: "Back to Chat") == "Chat")
        #expect(MeetingDetailHeaderLogic.crumb(forBackLabel: "") == "Meetings")
    }

    @Test("The document tabs read as tabs: larger than the old switch, a Mist rule, legible idle labels")
    func documentTabs() {
        #expect(TranscriberUnderlineTabMetrics.labelSize >= 14)
        #expect(TranscriberUnderlineTabMetrics.underline >= 2)
        #expect(TranscriberUnderlineTabMetrics.height >= 32)
        // An idle tab is Ash, still 4.5:1 on the page and on the raised well.
        for surface in [TranscriberTheme.backgroundBaseHex, TranscriberTheme.backgroundRaisedHex] {
            #expect(TranscriberContrast.ratio(TranscriberTheme.listAshHex, surface) >= 4.5)
        }
        // The keys stay Option-Command-1 and Option-Command-2.
        #expect(MeetingDetailShortcuts.notes.label == TranscriberShortcut("1", [.command, .option]).label)
        #expect(MeetingDetailShortcuts.transcript.label == TranscriberShortcut("2", [.command, .option]).label)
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
        #expect(parts[1] == "25m")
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
    @Test("A meeting page draws its own action bar, so the dashboard gives the bottom edge to the composer only")
    func documentOwnsTheBar() {
        for tab in [DashboardTab.meetings, .dictations, .settings] {
            let closed = MeetingsBottomEdge.layout(tab: tab, navigation: .document(1), searchActive: false,
                                                   showsPeople: false, chatPanelOpen: false, documentOpen: true)
            #expect(closed == (.collapsed, false))
            let open = MeetingsBottomEdge.layout(tab: tab, navigation: .document(1), searchActive: false,
                                                 showsPeople: false, chatPanelOpen: true, documentOpen: true)
            #expect(open == (.panel, false))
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
@Suite("Transcriber action panel state")
struct TranscriberActionPanelStateTests {
    private var root: [TranscriberActionSection] {
        [TranscriberActionSection(id: "main", actions: [
            TranscriberAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc"),
            TranscriberAction(id: "move", title: "Move to folder…", symbol: "folder", children: [
                TranscriberActionSection(id: "folders", actions: [
                    TranscriberAction(id: "folder-1", title: "Clients", symbol: "folder"),
                ]),
            ]),
            TranscriberAction(id: "off", title: "Disabled", symbol: "xmark", isEnabled: false),
        ])]
    }

    @Test("An action with choices opens a page, Escape steps back, then closes")
    func pagesAndBack() {
        var panel = TranscriberActionPanelState()
        panel.open()
        let move = TranscriberActionPanelLogic.flattened(root)[1]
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
        var panel = TranscriberActionPanelState()
        panel.open()
        let actions = TranscriberActionPanelLogic.flattened(root)
        #expect(panel.run(actions[2]) == nil && panel.isOpen)
        #expect(panel.run(actions[0])?.id == "copy")
        #expect(!panel.isOpen)
    }

    @Test("The selection starts on the first action that can run and skips disabled ones")
    func selection() {
        var panel = TranscriberActionPanelState()
        panel.open()
        #expect(panel.selectedID(root: root) == "copy")
        panel.move(by: 1, root: root)
        #expect(panel.selectedID(root: root) == "move")
        panel.move(by: 1, root: root)
        #expect(panel.selectedID(root: root) == "copy")
        panel.query = "zzz"
        #expect(panel.selectedID(root: root) == nil)
    }
}

// MARK: - 8. MEETINGS LIST GAPS
@Suite("Meetings list today and rows")
struct MeetingsListGapTests {
    @Test("The band covers the whole library one folder or Unfiled, and hides in a search and a person filter")
    func bandScope() {
        func scope(_ location: MeetingsFolderLocation, query: String = "", person: Bool = false) -> TodayBandScope {
            MeetingsListLogic.todayBandScope(at: location, query: query, filtersPerson: person)
        }
        #expect(scope(.all, query: "  ") == .library)
        #expect(scope(.library) == .library)
        #expect(scope(.folder(4)) == .folder)
        #expect(scope(.unfiled) == .folder)
        #expect(scope(.all, query: "plan") == .hidden)
        #expect(scope(.folder(4), query: "plan") == .hidden)
        #expect(scope(.all, person: true) == .hidden)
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

// MARK: - 9. LINKS LINE PLATE
@Suite("Meeting links line plate")
struct MeetingLinksLinePlateTests {
    private static func source(_ relative: String) throws -> String {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: app.appendingPathComponent("native/sources/native-app/\(relative)"), encoding: .utf8)
    }

    @Test("The Related and follow-ups triggers pad inside the plate and hang the plate outside the text line")
    func triggerPlate() throws {
        let line = try Self.source("meeting-links-line.swift")
        #expect(line.contains(".padding(.horizontal, TranscriberTheme.spacing8)"))
        #expect(line.contains(".padding(.horizontal, -TranscriberTheme.spacing8)"))
    }

    @Test("The head screen line is caption metadata and its live controls take the recording bar size")
    func screenLineAndControls() throws {
        let media = try Self.source("meeting-media-view.swift")
        let line = try #require(media.range(of: "struct MeetingScreenVideoLine"))
        let headLine = String(media[line.lowerBound...].prefix(1_200))
        #expect(headLine.contains(".font(TranscriberTheme.caption())"))
        #expect(headLine.contains(".foregroundStyle(TranscriberTheme.textSecondary)"))
        #expect(headLine.contains(".foregroundStyle(TranscriberTheme.textTertiary)"))
        #expect(!headLine.contains(".font(TranscriberTheme.callout())"))
        #expect(media.contains("size: MeetingPageMetrics.recordingControlSize"))
        #expect(media.contains("MeetingPageMetrics.recordingControlSize.font()"))
        #expect(media.contains("MeetingPageMetrics.recordingControlSize.sidePadding"))
        #expect(media.contains("extendsHitArea: true"))
        #expect(!media.contains("TranscriberControlSize.regular"))
        #expect(MeetingPageMetrics.recordingControlSize == .compact)
    }
}
