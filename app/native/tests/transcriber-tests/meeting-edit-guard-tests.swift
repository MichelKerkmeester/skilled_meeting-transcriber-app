// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Edit Guard Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SQLite3
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

private struct SelectedMeetingPage: View {
    let controller: TranscriberController

    var body: some View {
        MeetingDetailView(meeting: controller.appState.selectedMeeting, controller: controller,
                          appState: controller.appState, chrome: MeetingsListChrome())
            // The action panel holds Edit transcript.
            .environment(\.meetingsListOpenPanel, .actions)
    }
}

/// An edit that began on an older state of a meeting never writes over a newer one, and what was typed
/// is stored, kept or offered back.
@MainActor
@Suite("Meeting edit guard", .serialized)
struct MeetingEditGuardTests {
    private let first = "[10:00:00] You: The first part is about apples"
    private let second = "[11:00:00] You: The second part is about pears"
    private var joined: String { first + MeetingResumePolicy.resumeSeparator + second }

    @MainActor
    private final class Library {
        let directory: URL
        let store: DictationStore
        let controller: TranscriberController
        private var db: OpaquePointer?

        init() throws {
            _ = NSApplication.shared
            directory = FileManager.default.temporaryDirectory
                .appendingPathComponent("meeting-edit-guard-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
            try store.migrateIfNeeded()
            controller = Self.makeController(directory: directory, store: store)
            #expect(sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        }

        private static func makeController(directory: URL, store: DictationStore) -> TranscriberController {
            TranscriberController(
                runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
                dictationStore: store, configStore: makeTestConfigStore(supportDirectory: directory)
            )
        }

        /// A fresh controller on the same files, as the next launch makes.
        func nextStart() -> TranscriberController { Self.makeController(directory: directory, store: store) }

        func close() {
            sqlite3_close(db)
            db = nil
            try? FileManager.default.removeItem(at: directory)
        }

        /// Makes the store refuse every write of these columns, as a full disk does.
        func refuse(_ columns: String) {
            #expect(sqlite3_exec(db, "CREATE TRIGGER refuse BEFORE UPDATE OF \(columns) ON meetings BEGIN SELECT RAISE(FAIL, 'full'); END;", nil, nil, nil) == SQLITE_OK)
        }

        func accept() {
            #expect(sqlite3_exec(db, "DROP TRIGGER refuse", nil, nil, nil) == SQLITE_OK)
        }

        func meeting(_ id: Int64) throws -> MeetingRecord { try #require(try store.meeting(id: id)) }
    }

    private func finishedMeeting(in library: Library, notes: String = "") throws -> Int64 {
        let id = try library.store.insertMeeting(
            title: "Made up", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
            rawTranscript: first, formattedNotes: notes, micAudioPath: nil, systemAudioPath: nil
        )
        library.controller.syncAppState()
        return id
    }

    /// The stop of a resumed recording, with the text of both parts.
    private func finishResume(of id: Int64, in library: Library, transcript: String, notes: String = "") throws {
        _ = try library.controller.persistCompletedMeetingResult(
            MeetingSessionResult(
                title: "Made up", originalTitle: "Made up", calendarEventID: nil,
                startTime: Date(), endTime: Date().addingTimeInterval(60), durationSeconds: 60,
                rawTranscript: transcript, formattedNotes: notes, retainedRecordingURL: nil,
                retainedRecordingError: nil, systemRecordingURL: nil, templateSnapshot: MeetingTemplates.auto.snapshot),
            existingMeetingID: id, preparedRecordingSave: PreparedMeetingRecordingSave(path: nil, error: nil)
        )
        library.controller.pendingResumePriorTranscript[id] = nil
        library.controller.syncAppState()
    }

    // MARK: - 1. TRANSCRIPT

    @Test("An edit from before a resume leaves the resumed part alone and offers what was typed")
    func oldEditKeepsTheResumedPart() throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library)
        let edit = controller.beginTranscriptEdit(of: try library.meeting(id))
        _ = try library.store.prepareMeetingForResume(id: id)
        try finishResume(of: id, in: library, transcript: joined)

        // Done without a change writes nothing and says nothing.
        #expect(controller.saveTranscriptEdit(edit) == .saved)
        #expect(try library.meeting(id).rawTranscript == joined)
        #expect(controller.appState.supersededMeetingEdits.isEmpty)

        edit.typed = first + " and cherries"
        #expect(controller.saveTranscriptEdit(edit) == .superseded)
        #expect(try library.meeting(id).rawTranscript == joined)
        #expect(controller.appState.supersededMeetingEdits.map(\.text) == [first + " and cherries"])
        #expect(controller.appState.supersededMeetingEdits.first?.kind == .transcript)
    }

    @Test("One edit saves again and again, also with a null character in it")
    func editFollowsItsOwnSaves() throws {
        let library = try Library()
        defer { library.close() }
        let id = try finishedMeeting(in: library)
        let edit = library.controller.beginTranscriptEdit(of: try library.meeting(id))
        for typed in [first + " and\0 cherries", first + " and cherries.", first] {
            edit.typed = typed
            #expect(library.controller.saveTranscriptEdit(edit) == .saved)
            #expect(try library.meeting(id).rawTranscript == typed.replacingOccurrences(of: "\0", with: ""))
        }
        #expect(library.controller.appState.supersededMeetingEdits.isEmpty)
    }

    @Test("A resume waits for an edit the store refuses, and the next editor goes on with it")
    func refusedEditHoldsTheResume() throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library)
        let edit = controller.beginTranscriptEdit(of: try library.meeting(id))
        edit.typed = first + " and cherries"
        controller.setWaitingTranscriptSave(id: id) { controller.saveTranscriptEdit(edit) }
        library.refuse("raw_transcript")
        #expect(!controller.settleEditsBeforeResume(id: id))
        #expect(controller.beginTranscriptEdit(of: try library.meeting(id)).typed == first + " and cherries")
        library.accept()
        #expect(controller.settleEditsBeforeResume(id: id))
        #expect(try library.meeting(id).rawTranscript == first + " and cherries")
    }

    /// The action panel, the failed-start notice and the call-end Undo all call this function.
    @Test("Resume stops with a reason while an open edit is not stored")
    func resumeStopsForARefusedEdit() throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        var reasons: [String] = []
        controller.explainResumeRefusal = { reasons.append($0) }
        let id = try finishedMeeting(in: library)
        let edit = controller.beginTranscriptEdit(of: try library.meeting(id))
        edit.typed = first + " and cherries"
        controller.setWaitingTranscriptSave(id: id) { controller.saveTranscriptEdit(edit) }
        library.refuse("raw_transcript")
        controller.resumeFinishedMeeting(meetingID: id)
        #expect(reasons.count == 1)
        #expect(reasons.first?.contains("could not be saved") == true)
        #expect(try library.meeting(id).status == .completed)
        #expect(controller.pendingResumePriorTranscript[id] == nil)

        // The edit is stored first. The status then ends the call, so no test ever opens the microphone.
        library.accept()
        try library.store.updateMeetingStatus(id: id, status: .noteOnly)
        controller.resumeFinishedMeeting(meetingID: id)
        #expect(reasons.count == 1)
        #expect(try library.meeting(id).rawTranscript == first + " and cherries")
        #expect(try library.meeting(id).status == .noteOnly)
    }

    @Test("Resume stops while a recording is being split")
    func resumeStopsForASplit() async throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        var reasons: [String] = []
        controller.explainResumeRefusal = { reasons.append($0) }
        let id = try finishedMeeting(in: library), other = try finishedMeeting(in: library)
        // The undo of a split runs the waiting saves inside its own step, so this Resume comes during it.
        controller.setWaitingNotesSave(id: other) { controller.resumeFinishedMeeting(meetingID: id) }
        #expect(await !controller.undoMeetingSplit(id: other))
        #expect(reasons.count == 1)
        #expect(reasons.first?.contains("being split") == true)
        #expect(try library.meeting(id).status == .completed)

        // Once it is done the guard is open again. A meeting with notes only ends the call further on.
        try library.store.updateMeetingStatus(id: id, status: .noteOnly)
        controller.resumeFinishedMeeting(meetingID: id)
        #expect(reasons.count == 1)
    }

    @Test("Offered text comes back at the next start until it is answered or its meeting is deleted")
    func offersSurviveAQuit() async throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let file = SupersededMeetingEditFile(databaseURL: library.store.resolvedDatabaseURL)
        let id = try finishedMeeting(in: library, notes: "## Summary\nAI point")
        let edit = controller.beginTranscriptEdit(of: try library.meeting(id))
        try library.store.updateMeetingTranscript(id: id, rawTranscript: joined)
        edit.typed = "Typed before"
        #expect(controller.saveTranscriptEdit(edit) == .superseded)
        #expect(edit.isSuperseded)
        // An editor opened after that is another edit and stays open.
        #expect(!controller.beginTranscriptEdit(of: try library.meeting(id)).isSuperseded)
        library.refuse("formatted_notes")
        #expect(controller.updateMeetingNotes(id: id, notes: "Edited", replacing: "## Summary\nAI point") == .refused)
        await controller.shutdown(discardScreenRecording: {}, cleanupAudioDevices: {})
        #expect(try file.read().map(\.text) == ["Typed before", "Edited"])

        let next = library.nextStart()
        next.loadSupersededEdits()
        next.loadSupersededEdits()
        #expect(next.appState.supersededMeetingEdits.map(\.text) == ["Typed before", "Edited"])
        let answered = try #require(next.appState.supersededMeetingEdits.first?.id)
        next.removeSupersededEdits { $0.id == answered }
        #expect(try file.read().map(\.text) == ["Edited"])
        library.accept()
        next.syncAppState()
        next.deleteMeeting(id: id)
        #expect(!FileManager.default.fileExists(atPath: file.url.path))
    }

    @Test("A page that opens anew shows the title the store refused")
    func pageShowsTheKeptTitle() async throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library)
        library.refuse("title")
        controller.updateMeetingTitle(id: id, title: "Supplier call")
        controller.showMeetingDocument(id: id)
        let probe = RenderedViewProbe(AnyView(SelectedMeetingPage(controller: controller).frame(width: 1_200, height: 800)),
                                      width: 1_200, height: 800)
        defer { probe.close() }
        for _ in 0..<100 where !probe.strings.contains("Supplier call") { await probe.settle(1) }
        #expect(probe.strings.contains("Supplier call"))
    }

    @Test("A closed editor names what the meeting does")
    func closedEditorReason() {
        #expect(MeetingDetailView.closedEditorReason(for: .recording) == "this meeting records again")
        #expect(MeetingDetailView.closedEditorReason(for: .processing) == "this meeting is being processed")
    }

    @Test("An edit closed by a recording is offered when it could not be stored")
    func closedEditIsOffered() throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library)
        let edit = controller.beginTranscriptEdit(of: try library.meeting(id))
        _ = try library.store.prepareMeetingForResume(id: id)
        controller.closeTranscriptEdit(edit)
        #expect(controller.appState.supersededMeetingEdits.isEmpty)
        edit.typed = "Typed too late"
        controller.closeTranscriptEdit(edit)
        #expect(controller.appState.supersededMeetingEdits.map(\.text) == ["Typed too late"])
        #expect(try library.meeting(id).rawTranscript == first)
        #expect(try library.meeting(id).status == .recording)
    }

    /// The page kept its editor through the recording, and Done or the next key wrote the old text back.
    @Test("The page closes its transcript editor when the meeting records again")
    func pageClosesItsEditor() async throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library)
        controller.showMeetingDocument(id: id)
        let probe = RenderedViewProbe(AnyView(SelectedMeetingPage(controller: controller).frame(width: 1_200, height: 800)),
                                      width: 1_200, height: 800)
        defer { probe.close() }
        func editor() -> NSTextView? {
            func find(_ view: NSView) -> NSTextView? {
                if let text = view as? NSTextView, text.isEditable, text.string.contains("apples") { return text }
                return view.subviews.lazy.compactMap(find).first
            }
            return probe.window.contentView.flatMap(find)
        }
        func reaches(_ condition: @MainActor () -> Bool) async -> Bool {
            for _ in 0..<200 where !condition() { await probe.settle(1) }
            return condition()
        }
        func editButton() -> RenderedAccessibilityNode? {
            probe.nodes.first { ($0.label ?? "").hasPrefix("Edit transcript") && $0.role != "AXStaticText" && $0.frame.height > 0 }
        }
        #expect(await reaches { editButton() != nil })
        #expect(try #require(editButton()).press())
        #expect(await reaches { editor() != nil })
        let view = try #require(editor())
        view.insertText(" and cherries", replacementRange: NSRange(location: view.string.utf16.count, length: 0))
        await probe.settle(2)

        #expect(controller.settleEditsBeforeResume(id: id))
        let prior = try library.store.prepareMeetingForResume(id: id)
        #expect(prior == first + " and cherries")
        controller.pendingResumePriorTranscript[id] = prior
        controller.syncAppState()
        #expect(await reaches { editor() == nil })
        let both = prior + MeetingResumePolicy.resumeSeparator + second
        try finishResume(of: id, in: library, transcript: both)
        // Longer than the delay of a waiting transcript save.
        await probe.settle(60)
        #expect(editor() == nil)
        #expect(try library.meeting(id).rawTranscript == both)
        #expect(controller.appState.supersededMeetingEdits.isEmpty)
    }

    // MARK: - 2. AI NOTES

    @Test("AI notes the store refuses are kept, and the end of the app writes them")
    func refusedNotesAreKept() async throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library, notes: "## Summary\nAI point")
        library.refuse("formatted_notes")
        let saved = MeetingDetailView.saveNotes(for: try library.meeting(id), notes: "## Summary\nEdited", source: .summary,
                                                replacing: "## Summary\nAI point", controller: controller)
        #expect(saved == .refused)
        #expect(controller.refusedNotesEdit(id: id)?.notes == "## Summary\nEdited")
        #expect(!controller.settleEditsBeforeResume(id: id))
        library.accept()
        await controller.shutdown(discardScreenRecording: {}, cleanupAudioDevices: {})
        #expect(try library.meeting(id).formattedNotes == "## Summary\nEdited")
        #expect(controller.refusedNotesEdit(id: id) == nil)
    }

    /// The page showed the kept edit, and Copy took the stored notes below it.
    @Test("Copy takes the edit the store refused, as the page shows it")
    func copyTakesTheRefusedEdit() throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library, notes: "## Summary\nAI point")
        func copied(_ shown: String) throws -> String {
            let edited = MeetingDetailView.copiesShownNotes(isSaving: false, summaryEdited: false,
                                                            hasRefusedEdit: controller.refusedNotesEdit(id: id) != nil)
            return MeetingDetailView.copyContent(for: try library.meeting(id), content: .notes, editedText: edited ? shown : nil)
        }
        #expect(try copied("## Summary\nEdited").hasSuffix("AI point"))
        library.refuse("formatted_notes")
        #expect(controller.updateMeetingNotes(id: id, notes: "## Summary\nEdited", replacing: "## Summary\nAI point") == .refused)
        let kept = try #require(controller.refusedNotesEdit(id: id)).notes
        #expect(try copied(kept).hasSuffix("## Summary\nEdited"))
    }

    /// The switch to My notes leaves a save behind that writes nothing, and the kept notes were skipped for it.
    @Test("Kept AI notes are written, also behind a waiting save that writes nothing")
    func keptNotesPassADeadSave() throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library, notes: "## Summary\nAI point")
        library.refuse("formatted_notes")
        #expect(controller.updateMeetingNotes(id: id, notes: "## Summary\nEdited", replacing: "## Summary\nAI point") == .refused)
        controller.setWaitingNotesSave(id: id) {}
        library.accept()
        #expect(controller.settleEditsBeforeResume(id: id))
        #expect(try library.meeting(id).formattedNotes == "## Summary\nEdited")
        #expect(controller.appState.supersededMeetingEdits.isEmpty)
    }

    @Test("AI notes that waited do not write over a newer summary")
    func waitingNotesKeepTheNewSummary() throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library, notes: "## Summary\nAI point")
        library.refuse("formatted_notes")
        #expect(controller.updateMeetingNotes(id: id, notes: "## Summary\nEdited", replacing: "## Summary\nAI point") == .refused)
        library.accept()
        try library.store.updateMeetingNotes(id: id, formattedNotes: "## Summary\nOf both parts")
        controller.flushWaitingNotesSave(id: id)
        #expect(try library.meeting(id).formattedNotes == "## Summary\nOf both parts")
        #expect(controller.appState.supersededMeetingEdits.map(\.text) == ["## Summary\nEdited"])
        #expect(controller.refusedNotesEdit(id: id) == nil)
    }

    /// Another window deleted the meeting while this one held typed text. The delete cleared what
    /// waited then, but text typed after it is offered, and the alert that shows offers needs no
    /// meeting row, only the text to copy.
    @Test("Text typed after its meeting was deleted is offered, not dropped")
    func typedAfterDeleteIsOffered() throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try finishedMeeting(in: library, notes: "## Summary\nAI point")
        let edit = controller.beginTranscriptEdit(of: try library.meeting(id))
        edit.typed = first + " and cherries"
        controller.deleteMeeting(id: id)
        #expect(controller.saveTranscriptEdit(edit) == .superseded)
        #expect(edit.isSuperseded)
        #expect(controller.appState.supersededMeetingEdits.map(\.text) == [first + " and cherries"])
        #expect(controller.appState.supersededMeetingEdits.first?.kind == .transcript)

        let notesID = try finishedMeeting(in: library, notes: "## Summary\nAI point")
        controller.deleteMeeting(id: notesID)
        #expect(controller.updateMeetingNotes(id: notesID, notes: "## Summary\nEdited", replacing: "## Summary\nAI point") == .superseded)
        #expect(controller.appState.supersededMeetingEdits.map(\.text) == [first + " and cherries", "## Summary\nEdited"])
        #expect(controller.appState.supersededMeetingEdits.last?.kind == .notes)
        #expect(controller.refusedNotesEdit(id: notesID) == nil)
    }

    // MARK: - 3. A STOP THAT FAILS

    @Test("A failed stop keeps the typed notes and title a store refuses", arguments: [true, false])
    func failedStopKeepsTypedText(liveTextIsSaved: Bool) throws {
        let library = try Library()
        defer { library.close() }
        let controller = library.controller
        let id = try library.store.createLiveMeeting(title: "Made up", calendarEventID: nil, startTime: Date())
        try library.store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
            LiveTranscriptCheckpointEntry(timestampLabel: "10:00:00", speaker: "You", startSeconds: 0, endSeconds: 2, text: "Pears")
        ])
        controller.cacheMeetingManualNotes(id: id, notes: "First")
        try library.store.updateMeetingStatus(id: id, status: .processing)
        library.refuse(liveTextIsSaved ? "manual_notes, title" : "manual_notes, title, raw_transcript")
        controller.cacheMeetingManualNotes(id: id, notes: "First point")
        controller.cacheMeetingTitle(id: id, title: "Supplier call")
        controller.resolveLiveMeetingAfterStopFailure(id: id)
        let stored = try library.meeting(id)
        #expect(stored.status == (liveTextIsSaved ? .completed : .processing))
        #expect(stored.manualNotes == "First")
        #expect(controller.typedManualNotes(for: stored) == "First point")
        #expect(controller.typedMeetingTitle(for: stored) == "Supplier call")
        library.accept()
        #expect(controller.settleEditsBeforeResume(id: id))
        #expect(try library.meeting(id).manualNotes == "First point")
        #expect(try library.meeting(id).title == "Supplier call")
    }
}
