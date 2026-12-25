// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Notes Page Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

/// Hosts the real detail view on the meeting the app has selected, as the dashboard does.
private struct SelectedMeetingHost: View {
    let controller: TranscriberController
    let appState: AppState

    var body: some View {
        MeetingDetailView(meeting: appState.selectedMeeting, controller: controller, appState: appState)
    }
}

/// A window that says it is the one the person works in, and is never ordered on screen.
private final class WorkingWindow: NSWindow {
    override var isKeyWindow: Bool { true }
}

/// The notes a page opens with and keeps while the person clears and types on.
@MainActor
@Suite("Meeting notes page", .serialized)
struct MeetingNotesPageTests {
    @Test("A note that scrolls with its page keeps the gap under its last row")
    func pageScrolledNoteKeepsItsFoot() throws {
        let tasks = (1...30).map { "- [ ] Task \($0)" }.joined(separator: "\n")
        let controller = NotesBlockEditorSession(markdown: "## Action items\n\(tasks)\n", width: 720).controller
        controller.scrollsWithPage = true
        // As the page does, the editor takes the whole height, and then nothing in it scrolls.
        let page = rem(controller.topGap) + controller.wholePageHeight
        controller.scrollView.frame.size.height = page
        controller.scrollToEnd()
        let foot = try #require(controller.addRowTop) + rem(NotesEditorMetrics.groupAddRowHeight)
        #expect(page - foot >= rem(NotesEditorMetrics.documentBottomGap) - 1)
    }

    private struct Library {
        let directory: URL
        let store: DictationStore
        let controller: TranscriberController

        func tearDown() { try? FileManager.default.removeItem(at: directory) }
    }

    private func makeLibrary() throws -> Library {
        _ = NSApplication.shared
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-notes-page-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory)
        )
        return Library(directory: directory, store: store, controller: controller)
    }

    /// The page in a window that is never ordered on screen.
    private func openPage(_ library: Library, isInUse: Bool = false, choices: UserDefaults = .standard) -> (host: NSView, window: NSWindow) {
        let size = NSSize(width: 1_200, height: 800)
        let host = NSHostingView(rootView: SelectedMeetingHost(controller: library.controller, appState: library.controller.appState)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .defaultAppStorage(choices))
        host.frame = NSRect(origin: .zero, size: size)
        let window = isInUse
            ? WorkingWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            : NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        return (host, window)
    }

    private func editor(in view: NSView) -> NotesEditorTextView? {
        if let found = view as? NotesEditorTextView { return found }
        for subview in view.subviews {
            if let found = editor(in: subview) { return found }
        }
        return nil
    }

    /// Lays the page out until the condition holds or the time is over.
    private func pump(_ host: NSView, for seconds: TimeInterval = 20, until condition: @MainActor () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            host.layoutSubtreeIfNeeded()
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return condition()
    }

    // MARK: - 1. OPENING

    /// Live notes are stored without a refresh of the loaded rows. Back in the page history once opened
    /// the page with those rows, and the next key saved their older notes over the new ones.
    @Test("Going back to a live meeting shows the notes typed before", arguments: [false, true])
    func backShowsTypedNotes(waitsForWrite: Bool) throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        let state = controller.appState
        let id = try library.store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
        controller.syncAppState()
        controller.showMeetingDocument(id: id)
        state.pageVisits.record(DashboardVisit(tab: .meetings, location: .all, page: .document(id)))

        controller.cacheMeetingManualNotes(id: id, notes: "First point")
        // The second change follows within the write interval, so it is not in the store yet.
        if waitsForWrite { controller.cacheMeetingManualNotes(id: id, notes: "First point\nSecond point") }
        let typed = waitsForWrite ? "First point\nSecond point" : "First point"
        #expect(controller.hasPersistedMeetingManualNotes(id: id, notes: typed) == !waitsForWrite)
        state.selectedTab = .dictations
        state.pageVisits.record(DashboardVisit(tab: .dictations, location: .all, page: .document(id)))
        controller.stepPage(forward: false)

        #expect(state.selectedTab == .meetings)
        let opened = try #require(state.selectedMeeting)
        #expect(opened.manualNotes == "First point")
        #expect(controller.typedManualNotes(for: opened) == typed)
    }

    // MARK: - 2. CLEARING

    /// The editor once left the page with the last character, and the undo steps went with it.
    @Test("Clearing the notes of a meeting keeps the editor and its undo")
    func clearingKeepsTheEditor() async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let id = try library.store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
        try library.store.updateMeetingStatus(id: id, status: .noteOnly)
        try library.store.updateMeetingManualNotes(id: id, manualNotes: "Agenda\n\n10:30 Call the supplier")
        library.controller.syncAppState()
        library.controller.showMeetingDocument(id: id)
        let (host, window) = openPage(library)
        defer { window.close() }

        #expect(await pump(host) { editor(in: host) != nil })
        let textView = try #require(editor(in: host))
        // No rail lists the line with the clock here, so it has to stand in the notes.
        #expect(textView.string == "Agenda\n10:30 Call the supplier")
        textView.selectAll(nil)
        textView.deleteBackward(nil)
        #expect(await pump(host) { library.controller.meeting(id: id)?.manualNotes.contains("Agenda") == false })
        #expect(!(await pump(host, for: 0.5) { editor(in: host) !== textView }))
        textView.onUndo?()
        #expect(textView.string == "Agenda\n10:30 Call the supplier")
    }

    /// The emptied summary once made place for the title and the raw transcript, and the next key saved
    /// all of that as the summary. An import showed its own notes there instead.
    @Test("Clearing the AI notes leaves the editor empty and My notes as they are", arguments: [MeetingSource.meeting, .granolaImport])
    func clearedSummaryStaysEmpty(source: MeetingSource) async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let id = try library.store.insertMeeting(
            title: "Synthetic meeting", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
            rawTranscript: "[00:00:01] Speaker 1: synthetic line", formattedNotes: "AI point",
            micAudioPath: nil, systemAudioPath: nil, source: source
        )
        try library.store.updateMeetingManualNotes(id: id, manualNotes: "Typed during the call")
        library.controller.syncAppState()
        library.controller.showMeetingDocument(id: id)
        let (host, window) = openPage(library)
        defer { window.close() }

        #expect(await pump(host) { editor(in: host) != nil })
        let textView = try #require(editor(in: host))
        textView.selectAll(nil)
        textView.deleteBackward(nil)
        #expect(await pump(host) { library.controller.meeting(id: id)?.formattedNotes.contains("AI point") == false })
        #expect(!(await pump(host, for: 0.5) { editor(in: host) !== textView || !textView.string.isEmpty }))
        textView.insertText("New", replacementRange: textView.selectedRange())
        #expect(await pump(host) { library.controller.meeting(id: id)?.formattedNotes.contains("New") == true })
        let stored = try #require(try library.store.meeting(id: id))
        #expect(stored.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines) == "New")
        #expect(stored.manualNotes == "Typed during the call")
    }

    /// The editor kept the record from the moment the page opened, so text typed below the first summary of
    /// an import was saved over its own notes, summary and all.
    @Test("Typing in the first summary of an import leaves its own notes as they are")
    func firstSummaryOfAnImportTakesTheTyping() async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let id = try library.store.insertMeeting(
            title: "Synthetic meeting", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
            rawTranscript: "[00:00:01] Speaker 1: synthetic line", formattedNotes: "",
            micAudioPath: nil, systemAudioPath: nil, source: .granolaImport
        )
        try library.store.updateMeetingManualNotes(id: id, manualNotes: "Own notes of the import")
        library.controller.syncAppState()
        library.controller.showMeetingDocument(id: id)
        let (host, window) = openPage(library)
        defer { window.close() }

        #expect(await pump(host) { editor(in: host)?.string == "Own notes of the import" })
        try library.store.updateMeetingNotes(id: id, formattedNotes: "AI point")
        library.controller.syncAppState()
        #expect(await pump(host) { editor(in: host)?.string == "AI point" })
        let textView = try #require(editor(in: host))
        textView.insertText("s", replacementRange: NSRange(location: (textView.string as NSString).length, length: 0))
        #expect(await pump(host) { library.controller.meeting(id: id)?.formattedNotes.hasPrefix("AI points") == true })
        #expect(try library.store.meeting(id: id)?.manualNotes == "Own notes of the import")
    }

    // MARK: - 3. LAST KEYS

    /// A live meeting with a line in the store and a second one that still waits for its write.
    private func makeWaitingNotes(in library: Library) throws -> Int64 {
        let id = try library.store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
        library.controller.syncAppState()
        library.controller.cacheMeetingManualNotes(id: id, notes: "First point")
        library.controller.cacheMeetingManualNotes(id: id, notes: "First point\nSecond point")
        #expect(try library.store.meeting(id: id)?.manualNotes == "First point")
        return id
    }

    private func stopResult(transcript: String, notes: String) -> MeetingSessionResult {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        return MeetingSessionResult(
            title: "Synthetic meeting", originalTitle: "Synthetic meeting", calendarEventID: nil,
            startTime: start, endTime: start.addingTimeInterval(60), durationSeconds: 60,
            rawTranscript: transcript, formattedNotes: notes,
            retainedRecordingURL: nil, retainedRecordingError: nil, systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )
    }

    /// The end of the processing once dropped the text that waited in memory.
    @Test("Notes typed right before the processing ends are stored")
    func processingKeepsLastKeys() throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let id = try makeWaitingNotes(in: library)
        let result = stopResult(transcript: "[00:00:01] Speaker 1: synthetic line", notes: "## Summary")
        _ = try library.controller.persistCompletedMeetingResult(
            result, existingMeetingID: id, preparedRecordingSave: PreparedMeetingRecordingSave(path: nil, error: nil)
        )
        let stored = try #require(try library.store.meeting(id: id))
        #expect(stored.status == .completed)
        #expect(stored.manualNotes == "First point\nSecond point")
    }

    @Test("Notes typed right before a quit are stored")
    func quitKeepsLastKeys() async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let id = try makeWaitingNotes(in: library)
        let summaryID = try library.store.insertMeeting(
            title: "Finished meeting", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
            rawTranscript: "Synthetic line", formattedNotes: "AI point", micAudioPath: nil, systemAudioPath: nil
        )
        library.controller.setWaitingNotesSave(id: summaryID) { library.controller.updateMeetingNotes(id: summaryID, notes: "AI point, edited") }
        // The transcript and the title wait up to a second for their write too.
        library.controller.setWaitingTranscriptSave(id: summaryID) { library.controller.updateMeetingTranscript(id: summaryID, transcript: "Corrected line") }
        library.controller.cacheMeetingTitle(id: summaryID, title: "Supplier call")
        var storedAtStart: [String?] = []
        await library.controller.shutdown(discardScreenRecording: {
            // The deadline of a quit can end it at any step, so the notes are stored before the first one.
            let finished = try? library.store.meeting(id: summaryID)
            storedAtStart = [try? library.store.meeting(id: id)?.manualNotes, finished?.formattedNotes, finished?.rawTranscript, finished?.title]
        }, cleanupAudioDevices: {})
        #expect(storedAtStart == ["First point\nSecond point", "AI point, edited", "Corrected line", "Supplier call"])
    }

    /// The page draws its text again when a discarded resume makes the meeting a finished one.
    @Test("Notes typed right before a resumed recording is dropped are stored")
    func droppedResumeKeepsLastKeys() throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let id = try makeWaitingNotes(in: library)
        library.controller.pendingResumePriorTranscript[id] = "[00:00:01] Speaker 1: synthetic line"
        library.controller.resolveLiveMeetingAfterStopFailure(id: id)
        let stored = try #require(try library.store.meeting(id: id))
        #expect(stored.status == .completed)
        #expect(stored.manualNotes == "First point\nSecond point")
    }

    /// Opens a meeting in one status with the caret in the middle of its notes, right behind a new line.
    private func openTyping(in library: Library, status: MeetingStatus, isInUse: Bool,
                            notes: String = "Agenda\n\nBudget", choices: UserDefaults = .standard) async throws
        -> (id: Int64, host: NSView, window: NSWindow, editor: NotesEditorTextView) {
        let id = try library.store.createLiveMeeting(title: "Synthetic meeting", calendarEventID: nil, startTime: Date())
        try library.store.updateMeetingStatus(id: id, status: status)
        try library.store.updateMeetingManualNotes(id: id, manualNotes: notes)
        library.controller.syncAppState()
        library.controller.showMeetingDocument(id: id)
        let (host, window) = openPage(library, isInUse: isInUse, choices: choices)
        #expect(await pump(host) { editor(in: host) != nil })
        let textView = try #require(editor(in: host))
        window.makeFirstResponder(textView)
        textView.insertText("\n", replacementRange: NSRange(location: 6, length: 0))
        return (id, host, window, textView)
    }

    /// The finished page showed the AI notes with no keyboard anywhere: every further letter was dropped,
    /// and Return copied the notes over the clipboard.
    @Test("Typing in My notes goes on when the processing ends, and the AI notes open for anyone else", arguments: [true, false])
    func typingOutlastsTheProcessing(isInUse: Bool) async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let (id, host, window, before) = try await openTyping(in: library, status: .processing, isInUse: isInUse)
        defer { window.close() }
        let typed = before.string
        let caret = before.selectedRange()
        _ = try library.controller.persistCompletedMeetingResult(
            stopResult(transcript: "[00:00:01] Speaker 1: synthetic line", notes: "AI point"),
            existingMeetingID: id, preparedRecordingSave: PreparedMeetingRecordingSave(path: nil, error: nil)
        )
        library.controller.syncAppState()
        guard isInUse else {
            #expect(await pump(host) { editor(in: host)?.string == "AI point" })
            return
        }
        #expect(await pump(host) { editor(in: host).map { $0 !== before && window.firstResponder === $0 } == true })
        let after = try #require(editor(in: host))
        #expect(after.string == typed)
        #expect(after.selectedRange() == caret)
        after.insertText("Ask the supplier", replacementRange: after.selectedRange())
        #expect(await pump(host) { library.controller.meeting(id: id)?.manualNotes.contains("Ask the supplier") == true })
        #expect(try library.store.meeting(id: id)?.formattedNotes == "AI point")
    }

    /// Stop draws the processing page, and a dropped or failed recording the notes page. Each took the
    /// editor away in the same way.
    @Test("Typing in My notes goes on when the recording stops", arguments: [MeetingStatus.processing, .noteOnly, .failed])
    func typingOutlastsTheRecording(next: MeetingStatus) async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let (id, host, window, before) = try await openTyping(in: library, status: .recording, isInUse: false)
        defer { window.close() }
        let typed = before.string
        let caret = before.selectedRange()
        library.controller.flushCachedMeetingManualNotes(id: id)
        try library.store.updateMeetingStatus(id: id, status: next)
        library.controller.syncAppState()
        #expect(await pump(host) { editor(in: host).map { $0 !== before && window.firstResponder === $0 } == true })
        let after = try #require(editor(in: host))
        #expect(after.string == typed)
        #expect(after.selectedRange() == caret)
    }

    /// The next editor opened by owner and then took the keyboard, so the keys went into the hidden note.
    @Test("The note someone types in stays in sight when the status changes, also with By owner remembered",
          arguments: [MeetingStatus.recording, .processing])
    func typingStaysInSightByOwner(status: MeetingStatus) async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let suite = "meeting-notes-page-\(UUID().uuidString)"
        let choices = try #require(UserDefaults(suiteName: suite))
        defer { choices.removePersistentDomain(forName: suite) }
        let (id, host, window, before) = try await openTyping(
            in: library, status: status, isInUse: true,
            notes: "Agenda\n\n## Action items\n- [ ] Budget", choices: choices)
        defer { window.close() }
        // This note opened in its own order. The choice counts for the editor that comes next.
        choices.set(true, forKey: NotesTaskOrder.storageKey)
        let typed = before.string
        let caret = before.selectedRange()
        library.controller.flushCachedMeetingManualNotes(id: id)
        try library.store.updateMeetingStatus(id: id, status: status == .recording ? .processing : .noteOnly)
        library.controller.syncAppState()
        #expect(await pump(host) { editor(in: host).map { $0 !== before && window.firstResponder === $0 } == true })
        let after = try #require(editor(in: host))
        #expect(after.string == typed)
        #expect(after.selectedRange() == caret)
        // The heading of the note offers By owner. The grouped items offer the way back.
        #expect(await pump(host) { renderedText(host).contains(NotesTaskOrder.byOwnerTitle) })
        #expect(!renderedText(host).contains(NotesTaskOrder.inOrderTitle))
    }

    /// The document of the editor that left would write the change away with the next key.
    @Test("Notes changed elsewhere stay when another editor goes on")
    func changedNotesStay() {
        _ = NSApplication.shared
        let former = NotesBlockEditorSession(markdown: "Agenda", width: 720, hidesChapterLines: false)
        former.controller.textView.insertText(" one", replacementRange: NSRange(location: 6, length: 0))
        // The caret stands where a person's typing would leave it, behind the inserted words.
        former.controller.textView.setSelectedRange(NSRange(location: 10, length: 0))
        let same = NotesBlockEditorSession(markdown: former.controller.markdown, width: 720, hidesChapterLines: false)
        same.goOn(from: former, notes: former.controller.markdown)
        #expect(same.controller.textView.string == "Agenda one")
        #expect(same.controller.textView.selectedRange() == NSRange(location: 10, length: 0))
        let other = NotesBlockEditorSession(markdown: "Changed", width: 720, hidesChapterLines: false)
        other.goOn(from: former, notes: former.controller.markdown)
        #expect(other.controller.textView.string == "Changed")
        #expect(other.controller.textView.selectedRange() == NSRange(location: 7, length: 0))
    }

    // MARK: - 4. REPLACING THE AI NOTES

    /// Lets a script answer for the summary provider. It writes down what it was asked, and fails when `works` is false.
    private func useSummaryCommand(in library: Library, works: Bool = true) throws -> URL {
        let executable = library.directory.appendingPathComponent("claude")
        let asked = library.directory.appendingPathComponent("asked.txt")
        try """
        #!/bin/sh
        { printf '%s\\n' "$@"; cat; } >> '\(asked.path)'
        \(works ? "" : "exit 1")
        printf '%s' '{"type":"result","is_error":false,"result":"New summary"}'
        """.write(to: executable, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
        library.controller.updateConfig {
            $0.meetingSummaryBackend = MeetingSummaryBackendOption.claudeCode.backend
            $0.claudeCodeExecutablePath = executable.path
            $0.meetingSummaryRetryCount = 0
        }
        return asked
    }

    private func finishedMeeting(in library: Library, notes: String, manualNotes: String = "") throws -> Int64 {
        let id = try library.store.insertMeeting(
            title: "Synthetic meeting", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
            rawTranscript: "[00:00:01] Speaker 1: synthetic line", formattedNotes: notes, micAudioPath: nil, systemAudioPath: nil
        )
        if !manualNotes.isEmpty { try library.store.updateMeetingManualNotes(id: id, manualNotes: manualNotes) }
        library.controller.syncAppState()
        return id
    }

    /// Regenerate wrote its summary over everything typed while it ran, and Restore did not hold it.
    @Test("Restore brings back the last keys, also those typed while the summary was written", arguments: [false, true])
    func regenerateKeepsTypedNotes(typesWhileItRuns: Bool) async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        _ = try useSummaryCommand(in: library)
        let id = try finishedMeeting(in: library, notes: "Old summary")
        let meeting = try #require(controller.meeting(id: id))
        func typeLastKeys(_ notes: String) {
            controller.setWaitingNotesSave(id: id) { controller.updateMeetingNotes(id: id, notes: notes) }
        }
        typeLastKeys("Old summary, edited")
        let outcome: Result<Void, Error> = await withCheckedContinuation { continuation in
            controller.resummarize(meeting: meeting) { continuation.resume(returning: $0) }
            // The save that waited at the click ran, so the summary is made from these keys as well.
            #expect(controller.meeting(id: id)?.formattedNotes == "Old summary, edited")
            if typesWhileItRuns { typeLastKeys("Old summary, edited twice") }
        }
        try outcome.get()
        let stored = try #require(try library.store.meeting(id: id)).formattedNotes
        #expect(stored.contains("New summary"))
        #expect(controller.appState.regenerateUndo.restorableNotes(for: id, currentNotes: stored)
            == (typesWhileItRuns ? "Old summary, edited twice" : "Old summary, edited"))
    }

    /// The joined summary was made without the edited notes and written over them, and a provider that
    /// failed left its error text in their place.
    @Test("A resumed recording keeps edited AI notes or offers them back", arguments: [true, false])
    func resumeKeepsEditedNotes(summaryWorks: Bool) async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        let asked = try useSummaryCommand(in: library, works: summaryWorks)
        let edited = "Old summary\n\nCall the supplier"
        let id = try finishedMeeting(in: library, notes: edited)
        controller.pendingResumePriorTranscript[id] = "[00:00:01] Speaker 1: synthetic line"
        let merged = await controller.mergedResumeResult(for: stopResult(transcript: "[00:01:00] Speaker 1: later words", notes: ""), meetingID: id)
        _ = try controller.persistCompletedMeetingResult(
            merged, existingMeetingID: id, preparedRecordingSave: PreparedMeetingRecordingSave(path: nil, error: nil)
        )
        #expect(try String(contentsOf: asked, encoding: .utf8).contains("Call the supplier"))
        let stored = try #require(try library.store.meeting(id: id))
        #expect(stored.rawTranscript.contains("later words"))
        let restorable = controller.appState.regenerateUndo.restorableNotes(for: id, currentNotes: stored.formattedNotes)
        if summaryWorks {
            #expect(stored.formattedNotes.contains("New summary"))
            #expect(restorable == edited)
        } else {
            #expect(stored.formattedNotes == edited)
            #expect(restorable == nil)
            #expect(controller.appState.meetingRetranscriptions[id]?.warning != nil)
        }
    }

    /// The automatic pass took no copy, as it only met a summary nobody had edited. A resumed recording can
    /// leave edited notes in place, and the pass that follows its stop then replaced them for good.
    @Test("The automatic pass offers back edited notes that a resume had kept", arguments: [true, false])
    func automaticPassKeepsEditedNotes(resumeBroughtText: Bool) async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        _ = try useSummaryCommand(in: library, works: false)
        let edited = "Old summary\n\nCall the supplier"
        let id = try finishedMeeting(in: library, notes: edited)
        let prior = "[00:00:01] Speaker 1: synthetic line"
        controller.pendingResumePriorTranscript[id] = prior
        let stopped = stopResult(transcript: resumeBroughtText ? "[00:01:00] Speaker 1: later words" : "", notes: "")
        let merged = await controller.mergedResumeResult(for: stopped, meetingID: id)
        _ = try controller.persistCompletedMeetingResult(
            merged, existingMeetingID: id, preparedRecordingSave: PreparedMeetingRecordingSave(path: nil, error: nil)
        )
        controller.pendingResumePriorTranscript[id] = nil
        #expect(try library.store.meeting(id: id)?.formattedNotes == edited)
        func restorable() throws -> String? {
            controller.appState.regenerateUndo.restorableNotes(for: id, currentNotes: try #require(try library.store.meeting(id: id)).formattedNotes)
        }
        func pass(writes notes: String) throws {
            controller.keepReplacedNotes(id: id, by: notes, onlyEdited: true)
            try library.store.updateMeetingNotes(id: id, formattedNotes: notes)
        }
        try pass(writes: "Pass summary")
        #expect(try restorable() == edited)
        // A summary nobody touched is no reason to offer anything, and it leaves the edited notes in reach.
        try pass(writes: "Second pass summary")
        #expect(try restorable() == edited)
        controller.appState.regenerateUndo.clear(meetingID: id)
        controller.appState.regenerateUndo.noteGenerated(meetingID: id, notes: "Second pass summary")
        try pass(writes: "Third pass summary")
        #expect(try restorable() == nil)
    }

    /// Each new summary once wrote over the single copy, also when it replaced a summary nobody touched.
    @Test("Restore brings back edited notes after two summaries in a row")
    func twoSummariesKeepTheEdit() async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        _ = try useSummaryCommand(in: library)
        let edited = "Old summary, edited"
        let id = try finishedMeeting(in: library, notes: edited)
        for round in 0..<2 {
            // The script gives one answer. The summary adds the own notes, so the second one differs.
            if round == 1 { try library.store.updateMeetingManualNotes(id: id, manualNotes: "Typed later") }
            let meeting = try #require(controller.meeting(id: id))
            let outcome: Result<Void, Error> = await withCheckedContinuation { continuation in
                controller.resummarize(meeting: meeting) { continuation.resume(returning: $0) }
            }
            try outcome.get()
        }
        let stored = try #require(try library.store.meeting(id: id)).formattedNotes
        #expect(stored.contains("New summary"))
        #expect(stored.contains("Typed later"))
        #expect(controller.appState.regenerateUndo.restorableNotes(for: id, currentNotes: stored) == edited)
    }

    /// A run that changed nothing once took the place of the copy it should have left alone, and the
    /// action that brings the edited notes back went away.
    @Test("A run that leaves the AI notes as they are keeps the earlier copy")
    func unchangedNotesKeepTheEarlierCopy() async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        _ = try useSummaryCommand(in: library)
        let id = try finishedMeeting(in: library, notes: "Old summary, edited")
        func regenerate() async throws {
            let meeting = try #require(controller.meeting(id: id))
            let outcome: Result<Void, Error> = await withCheckedContinuation { continuation in
                controller.resummarize(meeting: meeting) { continuation.resume(returning: $0) }
            }
            try outcome.get()
        }
        func restorable() throws -> String? {
            controller.appState.regenerateUndo.restorableNotes(for: id, currentNotes: try #require(try library.store.meeting(id: id)).formattedNotes)
        }
        try await regenerate()
        #expect(try restorable() == "Old summary, edited")
        // The same answer once more.
        try await regenerate()
        #expect(try restorable() == "Old summary, edited")
        // A resumed part that leaves the notes as they are.
        let stored = try #require(try library.store.meeting(id: id))
        _ = try controller.persistCompletedMeetingResult(
            stopResult(transcript: stored.rawTranscript, notes: stored.formattedNotes),
            existingMeetingID: id, preparedRecordingSave: PreparedMeetingRecordingSave(path: nil, error: nil)
        )
        #expect(try restorable() == "Old summary, edited")
    }

    /// Text that stands in for a missing summary is no one's notes, and kept beside the longer transcript it would read as such.
    @Test("A failed summary keeps written notes only")
    func failedSummaryKeepsWrittenNotesOnly() throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        func kept(_ notes: String) throws -> String {
            let id = try finishedMeeting(in: library, notes: notes)
            return TranscriberController.notesToKeep(of: try #require(library.controller.meeting(id: id)))
        }
        #expect(try kept("Old summary") == "Old summary")
        #expect(try kept("## Raw Transcript\n\n[00:00:01] Speaker 1: synthetic line").isEmpty)
    }

    /// A discarded resume puts back what was stored at the click. A note-only meeting ends the call before any capture starts.
    @Test("Resume stores the edits that still wait before anything else")
    func resumeStoresWaitingEdits() throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        let id = try finishedMeeting(in: library, notes: "Old summary")
        try library.store.updateMeetingStatus(id: id, status: .noteOnly)
        controller.setWaitingNotesSave(id: id) { controller.updateMeetingNotes(id: id, notes: "Old summary, edited") }
        controller.setWaitingTranscriptSave(id: id) { controller.updateMeetingTranscript(id: id, transcript: "Corrected line") }
        controller.resumeFinishedMeeting(meetingID: id)
        let stored = try #require(try library.store.meeting(id: id))
        #expect(stored.status == .noteOnly)
        #expect(stored.formattedNotes == "Old summary, edited")
        #expect(stored.rawTranscript == "Corrected line")
    }

    // MARK: - 5. EDITING THE TRANSCRIPT

    /// Done once saved the whole text the editor was opened with, also when a split had moved half of it on.
    @Test("A transcript edit saves its own text and never writes over one changed elsewhere")
    func transcriptEditKnowsItsText() throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        let id = try finishedMeeting(in: library, notes: "AI point")
        func stored() throws -> String? { try library.store.meeting(id: id)?.rawTranscript }
        let edit = controller.beginTranscriptEdit(of: try #require(try library.store.meeting(id: id)))
        let began = edit.original
        func save(_ draft: String) -> MeetingEditSave {
            edit.typed = draft
            return controller.saveTranscriptEdit(edit)
        }
        for draft in [began + " one", began + " one two", began] {
            // The last one is typed back to the text it began with, which is not the stored one any more.
            #expect(save(draft) == .saved)
            #expect(try stored() == draft)
        }

        try library.store.updateMeetingTranscript(id: id, rawTranscript: "First part")
        #expect(save(began + " three") == .superseded)
        #expect(try stored() == "First part")
        #expect(edit.original == began)
        #expect(controller.appState.supersededMeetingEdits.map(\.text) == [began + " three"])
    }

    /// The editor stayed open with the text from before, and the next letter saved all of it.
    @Test("An open editor without a correction takes a transcript that changes elsewhere")
    func openEditorTakesChangedTranscript() async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let controller = library.controller
        let id = try finishedMeeting(in: library, notes: "AI point")
        controller.showMeetingDocument(id: id)
        // The panel opens with the page on the one action that starts the edit.
        let probe = RenderedViewProbe(
            SelectedMeetingHost(controller: controller, appState: controller.appState)
                .environment(\.meetingPageRenderDocumentMode, .transcript)
                .environment(\.meetingsListOpenPanel, .actions)
                .environment(\.meetingsListOpenPanelQuery, "edit tr"),
            width: 1_200, height: 800
        )
        defer { probe.close() }
        await probe.settle()
        let start = try #require(probe.node(containing: "Edit transcript"))
        #expect(start.press())
        await probe.settle()
        #expect(probe.node(containing: "Done") != nil)
        controller.updateMeetingTranscript(id: id, transcript: "First part")
        await probe.settle()
        let done = try #require(probe.node(containing: "Done"))
        #expect(done.press())
        await probe.settle()
        #expect(probe.node(containing: "Done") == nil)
        #expect(try library.store.meeting(id: id)?.rawTranscript == "First part")
    }

    // MARK: - 6. SOURCES AND SEARCH

    private func ownNotesSource(_ id: Int64) -> MeetingChatDocumentTarget {
        MeetingChatDocumentTarget(
            citation: MeetingChatCitation(sourceKey: "S1", meetingID: id, title: "Synthetic meeting", startDate: Date(), kind: .manualNotes,
                                          excerpt: "Typed", range: .init(location: 0, length: 5), revision: "fixture"),
            sessionID: UUID()
        )
    }

    /// The banner named the passage while the editor below it held the AI notes.
    @Test("A chat source and a search hit in My notes bring My notes into view", arguments: ["source", "source on the open page", "search"])
    func ownNotesComeIntoView(way: String) async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let state = library.controller.appState
        let id = try finishedMeeting(in: library, notes: "AI point", manualNotes: "Typed during the call")
        library.controller.showMeetingDocument(id: id)
        if way == "source" { state.meetingChatDocumentTarget = ownNotesSource(id) }
        if way == "search" { state.meetingSearchTarget = MeetingSearchTarget(meetingID: id, query: "during") }
        let (host, window) = openPage(library)
        defer { window.close() }
        if way == "source on the open page" {
            #expect(await pump(host) { editor(in: host)?.string == "AI point" })
            state.meetingChatDocumentTarget = ownNotesSource(id)
        }
        #expect(await pump(host) { editor(in: host)?.string == "Typed during the call" })
        #expect(try library.store.meeting(id: id)?.formattedNotes == "AI point")
    }

    /// A page opened from a source in My notes once built on those notes and saved them as the summary.
    @Test("Add to notes on a page opened from My notes adds the quote there and leaves the AI notes")
    func addToNotesKeepsTheSummary() async throws {
        let library = try makeLibrary()
        defer { library.tearDown() }
        let id = try finishedMeeting(in: library, notes: "AI point", manualNotes: "Typed during the call")
        library.controller.showMeetingDocument(id: id)
        library.controller.appState.meetingChatDocumentTarget = ownNotesSource(id)
        // Add to notes quotes the line that plays or the one a search stands on.
        library.controller.appState.meetingSearchTarget = MeetingSearchTarget(meetingID: id, query: "synthetic")
        let probe = RenderedViewProbe(
            SelectedMeetingHost(controller: library.controller, appState: library.controller.appState)
                .environment(\.meetingPageRenderDocumentMode, .transcript),
            width: 1_200, height: 800
        )
        defer { probe.close() }
        await probe.settle()
        // The search stands on the line, so the page's own button offers it at rest. The button on
        // the line itself only shows under the pointer.
        let add = try #require(probe.nodes.first { $0.help == "Add this line to the notes" })
        #expect(add.press())
        await probe.settle()
        let stored = try #require(try library.store.meeting(id: id))
        #expect(stored.manualNotes.hasPrefix("Typed during the call\n\n>"))
        #expect(stored.manualNotes.contains("synthetic line"))
        #expect(stored.formattedNotes == "AI point")
    }
}
