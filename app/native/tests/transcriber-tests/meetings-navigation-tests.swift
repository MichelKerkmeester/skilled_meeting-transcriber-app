// ───────────────────────────────────────────────────────────────
// MODULE: Meetings Navigation Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
import AppKit
import Foundation
import TranscriberCore
import SQLite3
import Observation
import SwiftUI
@testable import TranscriberApp

private actor ParticipantSuggestionTransportProbe {
    private var captured: (url: String, body: Data)?
    private(set) var callCount = 0

    func load(_ request: URLRequest) throws -> (Data, URLResponse) {
        callCount += 1
        let url = try #require(request.url)
        captured = (url.absoluteString, try #require(request.httpBody))
        let result = #"[{"name":"Maya","source":"transcript","excerpt":"Maya joined the meeting"}]"#
        let data = try JSONSerialization.data(withJSONObject: ["content": [["type": "text", "text": result]]])
        return (data, try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)))
    }

    func snapshot() -> (url: String, body: Data)? { captured }
}

@MainActor
private final class HistoryRefreshPublicationCounter {
    private(set) var count = 0

    func observe(_ state: AppState) {
        withObservationTracking {
            _ = state.dictationStats
        } onChange: { [weak self, weak state] in
            MainActor.assumeIsolated {
                guard let self, let state else { return }
                self.count += 1
                self.observe(state)
            }
        }
    }
}

@MainActor
@Suite("Meetings navigation")
struct MeetingsNavigationTests {
    @Test("Participant suggestion action discloses and sends bounded meeting text to the configured provider")
    func participantSuggestionsSendOnlyBoundedMeetingText() async throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: support) }
        let controller = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
        controller.updateConfig { $0.meetingSummaryBackend = MeetingSummaryBackendOption.anthropic.backend }
        let transcript = "Maya joined the meeting. " + String(repeating: "t", count: 40_001) + "TRANSCRIPT_TAIL"
        let notes = "Synthetic notes. " + String(repeating: "n", count: 20_001) + "NOTES_TAIL"
        let id = try store.insertMeeting(title: "Private synthetic title", calendarEventID: nil,
            startTime: Date(), endTime: Date(), rawTranscript: transcript, formattedNotes: "Private formatted notes",
            micAudioPath: nil, systemAudioPath: nil)
        try store.updateMeetingManualNotes(id: id, manualNotes: notes)
        let probe = ParticipantSuggestionTransportProbe()
        var generator = MeetingTextGenerationClient()
        generator.credentialResolver = { _ in "synthetic-test-key" }
        generator.load = { request in try await probe.load(request) }
        let truncated = try await controller.findParticipantSuggestions(meetingID: id, generator: generator)
        let captured = try #require(await probe.snapshot())
        let envelope = try #require(JSONSerialization.jsonObject(with: captured.body) as? [String: Any])
        let messages = try #require(envelope["messages"] as? [[String: String]])
        let user = try #require(messages.first?["content"])
        let payload = try #require(JSONSerialization.jsonObject(with: Data(user.utf8)) as? [String: String])
        #expect(await probe.callCount == 1)
        #expect(captured.url == "https://api.anthropic.com/v1/messages")
        #expect(payload.count == 2)
        #expect(payload["transcript"] == String(transcript.prefix(40_000)))
        #expect(payload["notes"] == String(notes.prefix(20_000)))
        #expect(!user.contains("Private synthetic title"))
        #expect(!user.contains("Private formatted notes"))
        #expect(truncated)
        #expect(ParticipantSuggestionPrivacy.disclosure.contains("provider"))
        #expect(try store.participantSuggestions(meetingID: id).map(\.name) == ["Maya"])
        #expect(try store.listMeetingParticipants(meetingID: id).isEmpty)
    }
    @Test func timelinePaginationKeepsRowsButChangedSearchInvalidatesThem() {
        let completed = TimelineSearchRequest(scope: "release|revision1", limit: 50)
        #expect(completed.canDisplay(completed))
        #expect(TimelineSearchRequest(scope: completed.scope, limit: 100).canDisplay(completed))
        #expect(!TimelineSearchRequest(scope: "different query|revision1", limit: 100).canDisplay(completed))
        #expect(!TimelineSearchRequest(scope: "release|revision2", limit: 100).canDisplay(completed))
        #expect(!TimelineSearchRequest(scope: completed.scope, limit: 25).canDisplay(completed))
        #expect(!completed.canDisplay(nil))
    }


    @Test("UI refresh publishes history once regardless of windows", arguments: [false, true], [false, true])
    func refreshUIPublishesHistoryOnce(hasHistoryWindow: Bool, hasPreferencesWindow: Bool) async throws {
        let directory = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let configStore = makeTestConfigStore(supportDirectory: directory)
        var config = AppConfig()
        config.showFloatingIndicator = false
        configStore.save(config)
        let controller = makeController(dictationStore: store, configStore: configStore)
        let history = controller.installRefreshWindowsForTesting(
            history: hasHistoryWindow, preferences: hasPreferencesWindow
        )
        defer { _ = controller.installRefreshWindowsForTesting(history: false, preferences: false) }
        let counter = HistoryRefreshPublicationCounter()
        counter.observe(controller.appState)

        for expectedCount in 1...2 {
            let id = try store.insertDictation(
                text: "Fresh history", durationSeconds: 1,
                startedAt: Date(), endedAt: Date()
            )
            controller.refreshUI()
            await controller.historyStatsTask?.value
            #expect(counter.count == expectedCount)
            #expect(controller.appState.dictationRows.contains { $0.id == id })
            #expect(controller.appState.dictationStats.totalSessions == expectedCount)
        }

        // Standalone reload callers must still refresh history themselves.
        if let history {
            // Equal figures are not announced, so the reload needs a new one to show.
            _ = try store.insertDictation(text: "Later history", durationSeconds: 1, startedAt: Date(), endedAt: Date())
            history.reload()
            await controller.historyStatsTask?.value
            #expect(counter.count == 3)
        }
    }

    private func makeController(
        dictationStore: DictationStore? = nil,
        configStore: ConfigStore? = nil
    ) -> TranscriberController {
        TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: dictationStore,
            configStore: configStore ?? makeTestConfigStore(supportDirectory: makeSupportDirectory())
        )
    }

    private func makeStore() throws -> DictationStore {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-nav-test-\(UUID().uuidString).db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        return store
    }

    private func makeSupportDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-nav-support-\(UUID().uuidString)", isDirectory: true)
    }

    @discardableResult
    private func insertMeeting(
        in store: DictationStore,
        title: String,
        savedRecordingPath: String?
    ) throws -> Int64 {
        let now = Date()
        return try store.insertMeeting(
            title: title,
            calendarEventID: nil,
            startTime: now,
            endTime: now.addingTimeInterval(60),
            rawTranscript: "Transcript",
            formattedNotes: "## Notes",
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: savedRecordingPath
        )
    }

    @Test("recording template changes persist without summarizing or changing the default",
          arguments: [false, true])
    func recordingTemplateSelection(paused: Bool) throws {
        let store = try makeStore()
        let id = try insertMeeting(in: store, title: "Planning", savedRecordingPath: nil)
        let controller = makeController(dictationStore: store)
        try store.updateMeetingStatus(id: id, status: .recording)
        controller.updateConfig {
            $0.defaultMeetingTemplateID = "one-to-one"
            $0.customMeetingTemplates = [CustomMeetingTemplate(
                id: "custom-test", name: "Interview", prompt: "Interview notes", icon: "doc.text"
            )]
        }
        // Pausing leaves the meeting's status as recording, so the choice remains editable.
        controller.appState.isMeetingRecordingPaused = paused
        try controller.selectRecordingTemplate(id: "custom-test", meetingID: id)
        let selected = try #require(try store.meeting(id: id))
        #expect(selected.selectedTemplateID == "custom-test")
        #expect(selected.selectedTemplatePrompt == "Interview notes")
        #expect(selected.title == "Planning")
        #expect(selected.formattedNotes == "## Notes")
        #expect(selected.rawTranscript == "Transcript")
        #expect(selected.status == .recording)
        #expect(controller.config.defaultMeetingTemplateID == "one-to-one")
        // Explicit Auto must not resolve back to the configured default.
        try controller.selectRecordingTemplate(id: MeetingTemplates.autoID, meetingID: id)
        let automatic = try #require(try store.meeting(id: id))
        #expect(controller.meetingTemplateSnapshot(for: automatic).id == MeetingTemplates.autoID)
        try controller.selectRecordingTemplate(id: "one-to-one", meetingID: id)
        #expect(try store.meeting(id: id)?.selectedTemplateID == "one-to-one")
    }

    @Test("Stop freezes the template and rejects late selections")
    func recordingTemplateLocksAtStop() throws {
        let store = try makeStore()
        let id = try insertMeeting(in: store, title: "Meeting", savedRecordingPath: nil)
        let controller = makeController(dictationStore: store)
        try store.updateMeetingStatus(id: id, status: .recording)
        controller.updateConfig {
            $0.customMeetingTemplates = [CustomMeetingTemplate(
                id: "custom-test", name: "Interview", prompt: "Original prompt", icon: "doc.text"
            )]
        }
        try controller.selectRecordingTemplate(id: "custom-test", meetingID: id)
        let frozen = try #require(controller.lockMeetingTemplateForProcessing(id: id))
        #expect(try store.meeting(id: id)?.status == .processing)
        #expect(throws: MeetingTemplateSelectionError.self) {
            try controller.selectRecordingTemplate(id: "one-to-one", meetingID: id)
        }
        controller.deleteCustomMeetingTemplate(id: "custom-test")
        #expect(frozen.id == "custom-test")
        #expect(frozen.prompt == "Original prompt")
        let persisted = try #require(try store.meeting(id: id))
        #expect(controller.meetingTemplateSnapshot(for: persisted).prompt == frozen.prompt)
        for status in [MeetingStatus.completed, .failed, .noteOnly] {
            try store.updateMeetingStatus(id: id, status: status)
            #expect(throws: MeetingTemplateSelectionError.self) {
                try controller.selectRecordingTemplate(id: MeetingTemplates.autoID, meetingID: id)
            }
        }
    }

    @Test("Stop retains the last saved template when the database read fails", arguments: [false, true])
    func recordingTemplateReadFailure(explicitAuto: Bool) throws {
        let store = try makeStore()
        let id = try insertMeeting(in: store, title: "Meeting", savedRecordingPath: nil)
        let controller = makeController(dictationStore: store)
        try store.updateMeetingStatus(id: id, status: .recording)
        controller.updateConfig {
            $0.customMeetingTemplates = [CustomMeetingTemplate(
                id: "custom-test", name: "Interview", prompt: "Original prompt", icon: "doc.text"
            )]
        }
        let selectedID = explicitAuto ? MeetingTemplates.autoID : "custom-test"
        try controller.selectRecordingTemplate(id: selectedID, meetingID: id)
        // A rejected choice must not replace the last successfully saved selection.
        #expect(throws: MeetingTemplateSelectionError.self) {
            try controller.selectRecordingTemplate(id: "deleted-template", meetingID: id)
        }
        var db: OpaquePointer?
        #expect(sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        #expect(sqlite3_exec(db, "ALTER TABLE meetings RENAME TO unavailable_meetings", nil, nil, nil) == SQLITE_OK)
        defer { sqlite3_exec(db, "ALTER TABLE unavailable_meetings RENAME TO meetings", nil, nil, nil) }
        #expect(throws: (any Error).self) { _ = try store.meeting(id: id) }
        // A different capture must never inherit this meeting's choice.
        #expect(controller.lockMeetingTemplateForProcessing(id: id + 1) == nil)
        let frozen = try #require(controller.lockMeetingTemplateForProcessing(id: id))
        #expect(frozen.id == selectedID)
        if !explicitAuto { #expect(frozen.prompt == "Original prompt") }
        // The fallback is consumed at Stop, not retained indefinitely.
        #expect(controller.lockMeetingTemplateForProcessing(id: id) == nil)
    }

    @Test("a deleted template cannot silently replace a recording's selection")
    func recordingTemplateRejectsMissingChoice() throws {
        let store = try makeStore()
        let id = try insertMeeting(in: store, title: "Meeting", savedRecordingPath: nil)
        let controller = makeController(dictationStore: store)
        try store.updateMeetingStatus(id: id, status: .recording)
        try controller.selectRecordingTemplate(id: "one-to-one", meetingID: id)
        #expect(throws: MeetingTemplateSelectionError.self) {
            try controller.selectRecordingTemplate(id: "deleted-template", meetingID: id)
        }
        #expect(try store.meeting(id: id)?.selectedTemplateID == "one-to-one")
    }

    @Test("re-summarize rejects unconfigured Anthropic without changing saved notes")
    func resummarizeWithoutAnthropicKeyPreservesNotes() throws {
        guard MeetingSummaryClient.resolvedAnthropicAPIKey(config: AppConfig()).isEmpty else { return }
        let store = try makeStore()
        let meetingID = try insertMeeting(in: store, title: "Customer review", savedRecordingPath: nil)
        let storedMeeting = try store.meeting(id: meetingID)
        let meeting = try #require(storedMeeting)
        let controller = makeController(dictationStore: store)
        controller.updateConfig {
            $0.meetingSummaryBackend = MeetingSummaryBackendOption.anthropic.backend
            $0.anthropicAPIKey = ""
        }

        #expect(!controller.canUseSummaryProvider(.anthropic))
        var outcome: Result<Void, Error>?
        controller.resummarize(meeting: meeting) { outcome = $0 }
        guard case .failure(let error)? = outcome else {
            Issue.record("Expected re-summarization to reject the missing key")
            return
        }
        guard case .notConfigured(let backend) = error as? MeetingSummaryError else {
            Issue.record("Unexpected error: \(error)")
            return
        }
        #expect(backend == "Anthropic")
        let savedNotes = try store.meeting(id: meetingID)?.formattedNotes
        #expect(savedNotes == "## Notes")
    }

    @Test("Claude Code re-summarization reports the backend failure and preserves saved notes")
    func claudeCodeResummaryFailurePreservesError() async throws {
        let directory = makeSupportDirectory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let executable = directory.appendingPathComponent("claude")
        try #"""
        #!/bin/sh
        printf '%s' '{"type":"result","subtype":"error_during_execution","is_error":true,"errors":["Authentication expired"]}'
        """#.write(to: executable, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
        let store = try makeStore()
        let meetingID = try insertMeeting(in: store, title: "Customer review", savedRecordingPath: nil)
        let storedMeeting = try store.meeting(id: meetingID)
        let meeting = try #require(storedMeeting)
        let controller = makeController(dictationStore: store)
        controller.updateConfig {
            $0.meetingSummaryBackend = MeetingSummaryBackendOption.claudeCode.backend
            $0.claudeCodeExecutablePath = executable.path
        }

        let outcome: Result<Void, Error> = await withCheckedContinuation { continuation in
            controller.resummarize(meeting: meeting) { continuation.resume(returning: $0) }
        }
        guard case .failure(let error) = outcome else {
            Issue.record("Expected the CLI error to propagate")
            return
        }
        #expect(error is ClaudeCodeSummaryError)
        #expect(!(error is MeetingSummaryPersistenceError))
        #expect(error.localizedDescription.contains("Authentication expired"))
        #expect(error.localizedDescription.contains("CLAUDE_CODE_5"))
        #expect(try store.meeting(id: meetingID)?.formattedNotes == "## Notes")
    }

    @Test("app state defaults meetings to browser mode")
    func meetingsDefaultToBrowser() {
        let appState = AppState()

        #expect(appState.selectedTab == .meetings)
        #expect(appState.meetingsActivity == .meetings)
        #expect(appState.meetingsNavigationState == .browser)
        #expect(appState.selectedMeeting == nil)
    }

    @Test("foreground meeting starts open and present notes")
    func foregroundMeetingStartPresentation() {
        let presentation = MeetingStartPresentation.foregroundNotes

        #expect(presentation.opensMeetingDocument)
        #expect(presentation.presentsHistoryWindow)
    }

    @Test("background meeting starts only transition the recording pill")
    func backgroundMeetingStartPresentation() {
        let presentation = MeetingStartPresentation.backgroundPill

        #expect(!presentation.opensMeetingDocument)
        #expect(!presentation.presentsHistoryWindow)
    }

    @Test("each dashboard statistic opens insights with its originating section")
    func dashboardStatisticsOpenInsights() {
        let controller = makeController()

        for section in InsightsSection.allCases {
            controller.openInsights(section: section)
            #expect(controller.appState.selectedTab == .insights)
            #expect(controller.appState.insightsInitialSection == section)
        }
    }

    @Test("closing insights returns to the originating history view")
    func closingInsightsReturnsToOrigin() {
        let controller = makeController()
        controller.appState.selectedTab = .meetings
        controller.openInsights(section: .meetings)
        #expect(controller.appState.insightsReturnTab == .meetings)

        controller.closeInsights()

        #expect(controller.appState.selectedTab == .meetings)
        #expect(controller.appState.insightsInitialSection == .meetings)

        controller.appState.selectedTab = .dictations
        controller.openInsights(section: .words)
        #expect(controller.appState.insightsReturnTab == .dictations)
        controller.closeInsights()
        #expect(controller.appState.selectedTab == .dictations)
    }

    /// Fails when one layout of the browser owns the composer, so a window dragged past the compact
    /// width closes it with the question half typed.
    @Test("an open composer survives the change between the wide and the compact browser")
    func composerSurvivesTheLayoutChange() async throws {
        let store = try makeStore()
        try insertMeeting(in: store, title: "Planning", savedRecordingPath: nil)
        let controller = makeController(dictationStore: store)
        controller.syncAppState()
        let chrome = MeetingsListChrome()
        let height: CGFloat = 700
        let wide = NSSize(width: rem(MeetingsCompactRailLogic.compactDetailWidthThreshold + 300), height: height)
        let compact = NSSize(width: rem(MeetingsCompactRailLogic.compactDetailWidthThreshold - 160), height: height)
        let hosting = NSHostingView(rootView: AnyView(
            MeetingsView(appState: controller.appState, controller: controller, chrome: chrome)))
        let window = OffscreenFocusWindow(hosting, size: wide)
        defer { window.orderOut(nil) }
        try await window.settle { chrome.bar != nil }
        try #require(chrome.bar != nil)
        let wideBar = chrome.bar

        chrome.toggleChatPanel()
        window.setContentSize(compact)
        try await window.settle { chrome.bar != wideBar }
        #expect(chrome.bar != wideBar, "the compact layout never took over")
        #expect(chrome.chatPanelOpen)

        window.setContentSize(wide)
        try await window.settle { chrome.bar == wideBar }
        #expect(chrome.chatPanelOpen)

        // Leaving the browser still closes it.
        hosting.rootView = AnyView(EmptyView())
        try await window.settle { !chrome.chatPanelOpen }
        #expect(!chrome.chatPanelOpen)
    }

    /// Fails when a key of the Meetings page depends on the Ask button in its bar, or when either
    /// layout of the page stops answering it.
    @Test("Command-J and Shift-Command-M work on a page whose bar shows no Ask", arguments: [false, true])
    func keysWorkWithoutAsk(compact: Bool) async throws {
        let store = try makeStore()
        let meetingID = try insertMeeting(in: store, title: "Planning", savedRecordingPath: nil)
        let controller = makeController(dictationStore: store)
        controller.syncAppState()
        // A chat window with a store of its own keeps this Mac's saved window out of the test.
        let suite = "meetings-keys-without-ask-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let chat = controller.installChatWindowForTesting(defaults: defaults)
        defer { chat.close() }
        let chrome = MeetingsListChrome()
        let width = MeetingsCompactRailLogic.compactDetailWidthThreshold + (compact ? -160 : 300)
        let probe = RenderedViewProbe(
            MeetingsView(appState: controller.appState, controller: controller, chrome: chrome)
                .environment(\.meetingsFolderBrowserRender, MeetingsFolderBrowserRenderState(
                    location: .all, view: .list, selection: .meeting(meetingID))),
            width: rem(width), height: rem(700))
        defer { probe.close() }
        // The page selects the meeting from its first draw on, whether or not its bar names Move.
        for _ in 0..<50 where chrome.bar == nil { await probe.settle(1) }
        try #require(chrome.bar != nil)
        await probe.settle()
        chrome.bar?.showsAsk = false

        // Through the application, the path that runs the page's own key monitor.
        func press(_ characters: String, code: UInt16, flags: NSEvent.ModifierFlags) throws {
            NSApp.sendEvent(try #require(NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0,
                windowNumber: probe.window.windowNumber, context: nil, characters: characters,
                charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)))
        }
        #expect(!chat.isShowing)
        try press("j", code: 38, flags: .command)
        #expect(chat.isShowing, "Command-J did not open Chat")

        let movePage = "Back to Move to folder"
        #expect(probe.node(label: movePage) == nil)
        try press("M", code: 46, flags: [.command, .shift])
        for _ in 0..<50 where probe.node(label: movePage) == nil { await probe.settle(1) }
        #expect(probe.node(label: movePage) != nil, "Shift-Command-M did not open the Move page")
        #expect(chrome.bar?.showsAsk == false, "the page replaced its bar during the test")
    }

    /// Fails when only Meetings and Dictations count as the way in, so Escape in Insights leads to a
    /// page the person did not come from.
    @Test("closing insights returns to whichever page it was opened from", arguments: [
        DashboardTab.templates, .people, .dictionary, .widgets, .meetingChat, .settings, .dictations,
    ])
    func closingInsightsReturnsToAnyPage(origin: DashboardTab) {
        let controller = makeController()
        controller.appState.selectedTab = origin
        // The sidebar row sets the tab and calls nothing else.
        controller.appState.selectedTab = .insights
        controller.appState.selectedTab = .insights
        #expect(controller.appState.insightsReturnTab == origin)
        controller.closeInsights()
        #expect(controller.appState.selectedTab == origin)
    }

    @Test("discard confirmation maps the keep notes box to meeting discard resolutions")
    func discardConfirmationResolutionMapping() {
        #expect(TranscriberController.discardResolution(for: .discard, keepWrittenNotes: nil) == .discardRecording)
        #expect(TranscriberController.discardResolution(for: .discard, keepWrittenNotes: true) == .keepManualNotes)
        #expect(TranscriberController.discardResolution(for: .discard, keepWrittenNotes: false) == .deleteDraft)
        #expect(TranscriberController.discardResolution(for: .cancel, keepWrittenNotes: false) == nil)
        #expect(TranscriberController.discardResolution(for: .processInstead, keepWrittenNotes: nil) == nil)
    }

    @Test("selectedMeeting resolves the selected row only")
    func selectedMeetingUsesExplicitSelection() {
        let appState = AppState()
        let first = makeMeeting(id: 101, title: "First")
        let second = makeMeeting(id: 202, title: "Second")
        appState.meetingRows = [first, second]

        #expect(appState.selectedMeeting == nil)

        appState.selectedMeetingID = 202
        #expect(appState.selectedMeeting?.id == 202)
        #expect(appState.selectedMeeting?.title == "Second")
    }

    @Test("selectedMeeting falls back to the stored document record outside the browser slice")
    func selectedMeetingUsesStoredRecordWhenNotInRows() {
        let appState = AppState()
        let visible = makeMeeting(id: 101, title: "Visible")
        let selected = makeMeeting(id: 202, title: "Selected Outside Slice")
        appState.meetingRows = [visible]
        appState.selectedMeetingID = 202
        appState.selectedMeetingRecord = selected

        #expect(appState.selectedMeeting?.id == 202)
        #expect(appState.selectedMeeting?.title == "Selected Outside Slice")
    }

    @Test("showMeetingDocument enters meetings document route and records selection")
    func showMeetingDocumentRoutesToDocument() {
        let controller = makeController()

        controller.appState.selectedTab = .dictations
        controller.appState.selectedFolderID = 55

        controller.showMeetingDocument(id: 202)

        #expect(controller.appState.selectedTab == .meetings)
        #expect(controller.appState.selectedMeetingID == 202)
        #expect(controller.appState.meetingsNavigationState == .document(202))
        #expect(controller.appState.selectedFolderID == 55)
    }

    @Test("a meeting opened from the activity feed opens in Meetings and keeps the feed's scope, filters and scroll anchor")
    func activityFeedMeetingRoutePreservesFeedState() throws {
        let store = try makeStore()
        let meetingID = try insertMeeting(in: store, title: "Activity meeting", savedRecordingPath: nil)
        let controller = makeController(dictationStore: store)
        controller.appState.hasMobileOriginHistory = true
        controller.appState.timelineOriginFilter = .fromIPhone
        controller.appState.timelineDateFilter = .lastWeek
        controller.appState.timelineFromDate = "2026-08-09T00:00:00Z"
        let notes = DictationTargetApplication(name: "Notes", bundleID: "com.apple.Notes")
        controller.appState.timelineApplicationFilter = notes
        controller.appState.timelineScrollAnchor = "dictation:77"
        controller.appState.meetingsActivity = .all

        controller.showMeetingDocument(id: meetingID)

        #expect(controller.appState.selectedTab == .meetings)
        #expect(controller.appState.meetingsNavigationState == .document(meetingID))
        #expect(controller.appState.meetingsActivity == .all)
        #expect(controller.appState.timelineOriginFilter == .fromIPhone)
        #expect(controller.appState.timelineDateFilter == .lastWeek)
        #expect(controller.appState.timelineFromDate == "2026-08-09T00:00:00Z")
        #expect(controller.appState.timelineApplicationFilter == notes)
        #expect(controller.appState.timelineScrollAnchor == "dictation:77")

        controller.showMeetingsHome(folderID: controller.appState.selectedFolderID)
        #expect(controller.appState.meetingsNavigationState == .browser)
        #expect(controller.appState.selectedTab == .meetings)
        #expect(controller.appState.meetingsActivity == .all)
        #expect(controller.appState.timelineOriginFilter == .fromIPhone)
        #expect(controller.appState.timelineDateFilter == .lastWeek)
        #expect(controller.appState.timelineApplicationFilter == notes)
        #expect(controller.appState.timelineScrollAnchor == "dictation:77")
    }

    @Test("timeline search invalidates after deleting a match outside the visible page")
    func timelineSearchInvalidatesHiddenDeletion() async throws {
        let store = try makeStore()
        let base = Date(timeIntervalSince1970: 1_776_000_000)
        let oldID = try store.insertDictation(text: "older needle", durationSeconds: 1,
            startedAt: base, endedAt: base.addingTimeInterval(1))
        _ = try store.insertDictation(text: "newest unrelated", durationSeconds: 1,
            startedAt: base.addingTimeInterval(2), endedAt: base.addingTimeInterval(3))
        let controller = makeController(dictationStore: store)
        controller.appState.timelinePageSize = 1
        controller.syncAppState()
        let firstID = controller.appState.timelineRows.first?.id
        let revision = controller.appState.timelineHistoryRevision
        #expect(try await controller.searchTimeline(text: "needle", activity: "All activity", limit: 50).entries.count == 1)
        controller.deleteDictation(id: oldID)
        #expect(controller.appState.timelineRows.first?.id == firstID)
        #expect(controller.appState.timelineHistoryRevision != revision)
        #expect(try await controller.searchTimeline(text: "needle", activity: "All activity", limit: 50).entries.isEmpty)
    }

    @Test("timeline pagination and filter changes reset to the newest composite anchor")
    func timelinePaginationAndFilterReset() async throws {
        let store = try makeStore()
        let base = Date(timeIntervalSince1970: 1_776_000_000)
        let notes = DictationTargetApplication(name: "Notes", bundleID: "com.apple.Notes")
        for index in 0..<3 {
            let endedAt = base.addingTimeInterval(Double(index))
            _ = try store.insertDictation(
                text: "Row \(index)",
                durationSeconds: 1,
                targetAppName: index == 0 ? notes.name : "TextEdit",
                targetAppBundleID: index == 0 ? notes.bundleID : "com.apple.TextEdit",
                startedAt: endedAt.addingTimeInterval(-1),
                endedAt: endedAt
            )
        }
        let controller = makeController(dictationStore: store)
        controller.appState.timelinePageSize = 2
        controller.syncAppState()

        #expect(controller.appState.timelineRows.count == 2)
        #expect(controller.appState.hasMoreTimelineEntries)
        controller.loadMoreTimelineEntries()
        #expect(controller.appState.timelineRows.count == 3)
        #expect(!controller.appState.hasMoreTimelineEntries)

        controller.appState.timelineScrollAnchor = controller.appState.timelineRows.last?.id
        controller.appState.hasMobileOriginHistory = true
        controller.filterTimeline(origin: .thisMac)
        #expect(controller.appState.timelineRows.count == 2)
        #expect(controller.appState.timelineScrollAnchor == controller.appState.timelineRows.first?.id)

        controller.filterTimeline(dateFilter: .last2Days)
        #expect(controller.appState.timelineDateFilter == .last2Days)
        #expect(controller.appState.timelineScrollAnchor == controller.appState.timelineRows.first?.id)

        controller.filterTimeline(dateFilter: .all)
        controller.filterTimeline(application: notes)
        #expect(controller.appState.timelineApplicationFilter == notes)
        #expect(controller.appState.timelineRows.count == 1)
        #expect(controller.appState.timelineScrollAnchor == controller.appState.timelineRows.first?.id)

        controller.filterDictations(application: notes)
        await controller.historyStatsTask?.value
        #expect(controller.appState.dictationApplicationFilter == notes)
        #expect(controller.appState.dictationRows.count == 1)
        #expect(controller.appState.filteredDictationStats.totalSessions == 1)
    }

    @Test("A grouping change reconciles the selection to the nearest surviving row")
    func groupingChangeReconcilesSelectionToNearestRow() {
        func record(_ id: Int64, _ title: String, start: String, folderID: Int64?) -> MeetingRecord {
            MeetingRecord(
                id: id,
                title: title,
                startTime: start,
                durationSeconds: 1_800,
                rawTranscript: "Transcript",
                formattedNotes: "## Summary",
                wordCount: 42,
                folderID: folderID,
                calendarEventID: nil,
                status: .completed
            )
        }
        let folder = MeetingFolder(id: 10, name: "Clients", parentID: nil, createdAt: "2026-03-01T09:00:00Z")
        let meetings = [
            record(1, "Folder first", start: "2026-03-24T10:00:00Z", folderID: 10),
            record(2, "Unfiled middle", start: "2026-03-23T10:00:00Z", folderID: nil),
            record(3, "Folder last", start: "2026-03-22T10:00:00Z", folderID: 10)
        ]
        let now = Date(timeIntervalSince1970: 1_774_000_000)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let dateOrder = MeetingsListLogic.order(today: nil, groups: MeetingBrowserLogic.dayGroups(meetings, now: now, calendar: calendar))
        let rows = meetings.map { FolderMeetingRow(id: $0.id, title: $0.title, startTime: $0.startTime,
                                                    durationSeconds: $0.durationSeconds, folderID: $0.folderID) }
        let folderOrder = FolderBrowserLogic.entries(location: .folder(folder.id), folders: [folder], summaries: [],
                                                     meetings: rows, sort: .default).meetings.map { MeetingsListItemID.meeting($0.id) }
        #expect(dateOrder == [.meeting(1), .meeting(2), .meeting(3)])
        #expect(folderOrder == [.meeting(1), .meeting(3)])
        #expect(TranscriberListSelection.reconciled(.meeting(2), previousOrder: dateOrder, newOrder: folderOrder) == .meeting(3))
        #expect(TranscriberListSelection.reconciled(.meeting(2), previousOrder: dateOrder, newOrder: [.meeting(1), .meeting(3)]) == .meeting(3))
        #expect(TranscriberListSelection.reconciled(.meeting(3), previousOrder: dateOrder, newOrder: [.meeting(1)]) == .meeting(1))
    }

    @Test("showMeetingsHome returns to browser and preserves prior meeting selection")
    func showMeetingsHomeReturnsToBrowser() {
        let controller = makeController()

        controller.appState.selectedMeetingID = 303
        controller.appState.meetingsNavigationState = .document(303)

        controller.showMeetingsHome(folderID: 99)

        #expect(controller.appState.selectedTab == .meetings)
        #expect(controller.appState.selectedFolderID == 99)
        #expect(controller.appState.meetingsNavigationState == .browser)
        #expect(controller.appState.selectedMeetingID == 303)
    }

    @Test("showMeetingsHome with nil folder resets browser to all meetings")
    func showMeetingsHomeResetsFolderFilter() {
        let controller = makeController()

        controller.appState.selectedFolderID = 11
        controller.appState.meetingsNavigationState = .document(404)

        controller.showMeetingsHome(folderID: nil)

        #expect(controller.appState.selectedFolderID == nil)
        #expect(controller.appState.meetingsNavigationState == .browser)
    }

    @Test("deleteMeeting clears selected detail state and removes saved recording")
    func deleteMeetingClearsSelection() throws {
        let store = try makeStore()
        let savedRecordingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("meeting-recording-\(UUID().uuidString).wav")
        try Data("test".utf8).write(to: savedRecordingURL)

        let now = Date()
        try store.insertMeeting(
            title: "Delete Target",
            calendarEventID: nil,
            startTime: now,
            endTime: now.addingTimeInterval(60),
            rawTranscript: "Transcript",
            formattedNotes: "## Notes",
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: savedRecordingURL.path
        )

        let controller = makeController(dictationStore: store)
        let meetingID = try store.recentMeetings(limit: 1).first!.id
        controller.appState.selectedMeetingID = meetingID
        controller.appState.selectedMeetingRecord = try store.meeting(id: meetingID)
        controller.appState.meetingsNavigationState = .document(meetingID)

        controller.deleteMeeting(id: meetingID)

        #expect(try store.meeting(id: meetingID) == nil)
        #expect(controller.appState.selectedMeetingID == nil)
        #expect(controller.appState.selectedMeetingRecord == nil)
        #expect(controller.appState.meetingsNavigationState == .browser)
        #expect(FileManager.default.fileExists(atPath: savedRecordingURL.path) == false)
    }

    @Test("deleteMeeting removes saved recording waveform cache")
    func deleteMeetingRemovesSavedRecordingWaveformCache() throws {
        let store = try makeStore()
        let supportDirectory = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let configStore = makeTestConfigStore(supportDirectory: supportDirectory)
        let recordingsDirectory = supportDirectory.appendingPathComponent("meeting-recordings", isDirectory: true)
        try FileManager.default.createDirectory(at: recordingsDirectory, withIntermediateDirectories: true)
        let savedRecordingURL = recordingsDirectory.appendingPathComponent("meeting.m4a")
        try Data("recording".utf8).write(to: savedRecordingURL)
        let cacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: savedRecordingURL,
            supportDirectory: supportDirectory
        )
        try Data("cache".utf8).write(to: cacheURL)
        let meetingID = try insertMeeting(
            in: store,
            title: "Delete Cache Target",
            savedRecordingPath: savedRecordingURL.path
        )
        let controller = makeController(dictationStore: store, configStore: configStore)

        controller.deleteMeeting(id: meetingID)

        #expect(try store.meeting(id: meetingID) == nil)
        #expect(FileManager.default.fileExists(atPath: savedRecordingURL.path) == false)
        #expect(FileManager.default.fileExists(atPath: cacheURL.path) == false)
    }

    @Test("deleteMeeting removes saved recording when waveform cache removal fails")
    func deleteMeetingRemovesSavedRecordingWhenWaveformCacheRemovalFails() throws {
        let store = try makeStore()
        let supportDirectory = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let configStore = makeTestConfigStore(supportDirectory: supportDirectory)
        let recordingsDirectory = supportDirectory.appendingPathComponent("meeting-recordings", isDirectory: true)
        try FileManager.default.createDirectory(at: recordingsDirectory, withIntermediateDirectories: true)
        let savedRecordingURL = recordingsDirectory.appendingPathComponent("meeting.wav")
        try Data("recording".utf8).write(to: savedRecordingURL)
        let cacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: savedRecordingURL,
            supportDirectory: supportDirectory
        )
        try Data("cache".utf8).write(to: cacheURL)
        let cacheDirectory = cacheURL.deletingLastPathComponent()
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: cacheDirectory.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: cacheDirectory.path) }
        let meetingID = try insertMeeting(
            in: store,
            title: "Delete Cache Failure Target",
            savedRecordingPath: savedRecordingURL.path
        )
        let controller = makeController(dictationStore: store, configStore: configStore)

        controller.deleteMeeting(id: meetingID)

        #expect(try store.meeting(id: meetingID) == nil)
        #expect(FileManager.default.fileExists(atPath: savedRecordingURL.path) == false)
        #expect(FileManager.default.fileExists(atPath: cacheURL.path))
    }

    @Test("clearMeetingHistory removes saved recordings and waveform cache")
    func clearMeetingHistoryRemovesSavedRecordingsAndWaveformCache() throws {
        let store = try makeStore()
        let supportDirectory = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let configStore = makeTestConfigStore(supportDirectory: supportDirectory)
        let recordingsDirectory = supportDirectory.appendingPathComponent("meeting-recordings", isDirectory: true)
        try FileManager.default.createDirectory(at: recordingsDirectory, withIntermediateDirectories: true)
        let savedRecordingURL = recordingsDirectory.appendingPathComponent("meeting.m4a")
        try Data("recording".utf8).write(to: savedRecordingURL)
        let cacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: savedRecordingURL,
            supportDirectory: supportDirectory
        )
        try Data("cache".utf8).write(to: cacheURL)
        let strandedCacheURL = RecordingWaveformCacheFiles
            .cacheDirectory(supportDirectory: supportDirectory)
            .appendingPathComponent("stranded.mwf")
        try Data("old-cache".utf8).write(to: strandedCacheURL)
        try insertMeeting(in: store, title: "Clear Target", savedRecordingPath: savedRecordingURL.path)
        let controller = makeController(dictationStore: store, configStore: configStore)

        controller.clearMeetingHistory()

        #expect(try store.recentMeetings(limit: 10).isEmpty)
        #expect(FileManager.default.fileExists(atPath: recordingsDirectory.path) == false)
        #expect(FileManager.default.fileExists(atPath: cacheURL.path) == false)
        #expect(FileManager.default.fileExists(atPath: strandedCacheURL.path) == false)
    }

    @Test("clearMeetingHistory proceeds when waveform cache removal fails")
    func clearMeetingHistoryProceedsWhenWaveformCacheRemovalFails() throws {
        let store = try makeStore()
        let supportDirectory = makeSupportDirectory()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: supportDirectory.path)
            let cacheDirectory = RecordingWaveformCacheFiles.cacheDirectory(supportDirectory: supportDirectory)
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: cacheDirectory.path)
            try? FileManager.default.removeItem(at: supportDirectory)
        }
        let configStore = makeTestConfigStore(supportDirectory: supportDirectory)
        let recordingsDirectory = supportDirectory.appendingPathComponent("meeting-recordings", isDirectory: true)
        try FileManager.default.createDirectory(at: recordingsDirectory, withIntermediateDirectories: true)
        let savedRecordingURL = recordingsDirectory.appendingPathComponent("meeting.m4a")
        try Data("recording".utf8).write(to: savedRecordingURL)
        let cacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: savedRecordingURL,
            supportDirectory: supportDirectory
        )
        try Data("cache".utf8).write(to: cacheURL)
        let cacheDirectory = cacheURL.deletingLastPathComponent()
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: cacheDirectory.path)
        try insertMeeting(in: store, title: "Clear Cache Failure Target", savedRecordingPath: savedRecordingURL.path)
        let controller = makeController(dictationStore: store, configStore: configStore)

        controller.clearMeetingHistory()

        #expect(try store.recentMeetings(limit: 10).isEmpty)
        #expect(FileManager.default.fileExists(atPath: recordingsDirectory.path) == false)
        #expect(FileManager.default.fileExists(atPath: cacheURL.path))
    }

    @Test("deleteMeeting keeps shared saved recording and waveform cache")
    func deleteMeetingKeepsSharedSavedRecordingAndWaveformCache() throws {
        let store = try makeStore()
        let supportDirectory = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let configStore = makeTestConfigStore(supportDirectory: supportDirectory)
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        let savedRecordingURL = supportDirectory.appendingPathComponent("shared.m4a")
        try Data("recording".utf8).write(to: savedRecordingURL)
        let cacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: savedRecordingURL,
            supportDirectory: supportDirectory
        )
        try Data("cache".utf8).write(to: cacheURL)
        let firstID = try insertMeeting(in: store, title: "Shared A", savedRecordingPath: savedRecordingURL.path)
        let secondID = try insertMeeting(in: store, title: "Shared B", savedRecordingPath: savedRecordingURL.path)
        let controller = makeController(dictationStore: store, configStore: configStore)

        controller.deleteMeeting(id: firstID)

        #expect(try store.meeting(id: firstID) == nil)
        #expect(try store.meeting(id: secondID) != nil)
        #expect(FileManager.default.fileExists(atPath: savedRecordingURL.path))
        #expect(FileManager.default.fileExists(atPath: cacheURL.path))
    }

    @Test("orphan sweep removes waveform cache when source recording is gone")
    func orphanSweepRemovesCacheWhenSourceRecordingIsGone() throws {
        let supportDirectory = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        let liveRecordingURL = supportDirectory.appendingPathComponent("live.m4a")
        let missingRecordingURL = supportDirectory.appendingPathComponent("missing.m4a")
        try Data("live".utf8).write(to: liveRecordingURL)
        try Data("missing".utf8).write(to: missingRecordingURL)
        let liveCacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: liveRecordingURL,
            supportDirectory: supportDirectory
        )
        let missingCacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: missingRecordingURL,
            supportDirectory: supportDirectory
        )
        try Data("live-cache".utf8).write(to: liveCacheURL)
        try Data("missing-cache".utf8).write(to: missingCacheURL)
        try FileManager.default.removeItem(at: missingRecordingURL)

        let result = RecordingWaveformCacheFiles.sweepOrphanedCachedWaveforms(
            retainedRecordingURLs: [liveRecordingURL, missingRecordingURL],
            supportDirectory: supportDirectory,
            logger: nil
        )

        #expect(result == .completed(removed: 1))
        #expect(FileManager.default.fileExists(atPath: liveCacheURL.path))
        #expect(FileManager.default.fileExists(atPath: missingCacheURL.path) == false)
    }

    @Test("historical waveform cache cleanup runs only once")
    func historicalWaveformCacheCleanupRunsOnlyOnce() throws {
        let store = try makeStore()
        let supportDirectory = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        let configStore = makeTestConfigStore(supportDirectory: supportDirectory)
        let firstMissingRecordingURL = supportDirectory.appendingPathComponent("first-missing.m4a")
        try Data("first".utf8).write(to: firstMissingRecordingURL)
        let firstCacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: firstMissingRecordingURL,
            supportDirectory: supportDirectory
        )
        try Data("first-cache".utf8).write(to: firstCacheURL)
        let firstLegacyJSONURL = firstCacheURL.deletingPathExtension().appendingPathExtension("json")
        try Data(#"{"peaks":[0.1],"duration":1.0}"#.utf8).write(to: firstLegacyJSONURL)
        try FileManager.default.removeItem(at: firstMissingRecordingURL)
        let controller = makeController(dictationStore: store, configStore: configStore)

        controller.cleanupHistoricalMeetingWaveformCacheFilesIfNeeded()

        #expect(FileManager.default.fileExists(atPath: firstCacheURL.path) == false)
        #expect(FileManager.default.fileExists(atPath: firstLegacyJSONURL.path) == false)
        #expect(configStore.load().waveformCacheOrphanCleanupMigrationApplied)

        let secondMissingRecordingURL = supportDirectory.appendingPathComponent("second-missing.m4a")
        try Data("second".utf8).write(to: secondMissingRecordingURL)
        let secondCacheURL = try RecordingWaveformCacheFiles.cacheURL(
            for: secondMissingRecordingURL,
            supportDirectory: supportDirectory
        )
        try Data("second-cache".utf8).write(to: secondCacheURL)
        let secondLegacyJSONURL = secondCacheURL.deletingPathExtension().appendingPathExtension("json")
        try Data(#"{"peaks":[0.2],"duration":2.0}"#.utf8).write(to: secondLegacyJSONURL)
        try FileManager.default.removeItem(at: secondMissingRecordingURL)
        let nextLaunchController = makeController(dictationStore: store, configStore: configStore)

        nextLaunchController.cleanupHistoricalMeetingWaveformCacheFilesIfNeeded()

        #expect(FileManager.default.fileExists(atPath: secondCacheURL.path))
        #expect(FileManager.default.fileExists(atPath: secondLegacyJSONURL.path))
    }

    @Test("deleteMeeting refuses live meeting rows")
    func deleteMeetingRefusesLiveRows() throws {
        let store = try makeStore()
        let meetingID = try store.createLiveMeeting(
            title: "Live Quick Note",
            calendarEventID: nil,
            startTime: Date()
        )
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )

        let liveMeeting = try #require(try store.meeting(id: meetingID))
        #expect(controller.canDeleteMeeting(liveMeeting) == false)

        controller.deleteMeeting(id: meetingID)

        #expect(try store.meeting(id: meetingID) != nil)
    }

    @Test("retranscribe missing recording preserves completed meeting status")
    func retranscribeMissingRecordingPreservesCompletedStatus() async throws {
        let store = try makeStore()
        let missingRecordingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("missing-meeting-recording-\(UUID().uuidString).wav")
        let now = Date()
        let meetingID = try store.insertMeeting(
            title: "Recovered Meeting",
            calendarEventID: nil,
            startTime: now,
            endTime: now.addingTimeInterval(60),
            rawTranscript: "Existing transcript",
            formattedNotes: "## Existing notes",
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: missingRecordingURL.path
        )
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
        let meeting = try #require(try store.meeting(id: meetingID))

        let result = await withCheckedContinuation { continuation in
            controller.retranscribe(meeting: meeting) { result in
                continuation.resume(returning: result)
            }
        }

        switch result {
        case .success:
            Issue.record("Expected re-transcription to fail when the retained recording is missing")
        case .failure(let error):
            #expect(error is MeetingRetranscriptionError)
        }

        let updated = try #require(try store.meeting(id: meetingID))
        #expect(updated.status == .completed)
        #expect(updated.rawTranscript == "Existing transcript")
        #expect(updated.formattedNotes == "## Existing notes")
    }

    @Test("retranscribe empty transcript restores original meeting status")
    func retranscribeEmptyTranscriptRestoresOriginalMeetingStatus() {
        #expect(TranscriberController.retranscriptionFailureStatus(
            originalStatus: .completed,
            didSetProcessing: true,
            error: MeetingRetranscriptionError.emptyTranscript
        ) == .completed)
        #expect(TranscriberController.retranscriptionFailureStatus(
            originalStatus: .failed,
            didSetProcessing: true,
            error: MeetingRetranscriptionError.emptyTranscript
        ) == .failed)
    }

    @Test("retry registration survives navigation, rejects duplicate jobs, and cancellation preserves data")
    func retryRegistrationAndCancellation() async throws {
        let store = try makeStore()
        let id = try store.insertMeeting(
            title: "Existing meeting", calendarEventID: nil, startTime: Date(), endTime: Date(),
            rawTranscript: "Original transcript", formattedNotes: "Original notes",
            micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: "/missing/retry-test.wav"
        )
        let controller = makeController(dictationStore: store)
        let meeting = try #require(try store.meeting(id: id))
        let result = await withCheckedContinuation { continuation in
            controller.retranscribe(meeting: meeting) { continuation.resume(returning: $0) }
            #expect(controller.appState.meetingRetranscriptions[id]?.isRunning == true)
            #expect(!controller.canRetranscribeMeeting(meeting))
            #expect(!controller.canDeleteMeeting(meeting))
            #expect(!controller.canModifyModelFiles)
            #expect(controller.beginModelFileMutation() == nil)
            controller.appState.selectedMeetingID = nil
            controller.appState.selectedMeetingRecord = nil
            controller.appState.meetingsNavigationState = .browser
            #expect(controller.appState.meetingRetranscriptions[id]?.isRunning == true)
            controller.retranscribe(meeting: meeting) { duplicate in
                guard case .failure(let error) = duplicate,
                      case .busy = error as? MeetingRetranscriptionError else {
                    Issue.record("Expected synchronous busy rejection")
                    return
                }
            }
            controller.cancelMeetingRetranscription(id: id)
        }
        guard case .failure(let error) = result else { Issue.record("Expected cancellation"); return }
        #expect(error is CancellationError)
        #expect(controller.appState.meetingRetranscriptions[id]?.phase == .cancelled)
        #expect(controller.canRetranscribeMeeting(meeting))
        #expect(controller.canDeleteMeeting(meeting))
        #expect(controller.canModifyModelFiles)
        let restored = try #require(try store.meeting(id: id))
        #expect(restored.rawTranscript == meeting.rawTranscript)
        #expect(restored.formattedNotes == meeting.formattedNotes)
        #expect(restored.savedRecordingPath == meeting.savedRecordingPath)
        #expect(restored.status == .completed)
    }

    @Test("shutdown asynchronously drains retry cleanup and prevents new retries")
    func shutdownDrainsRetranscription() async throws {
        let store = try makeStore()
        let id = try store.insertMeeting(
            title: "Existing", calendarEventID: nil, startTime: Date(), endTime: Date(),
            rawTranscript: "Original transcript", formattedNotes: "Original notes",
            micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: "/missing/shutdown.wav"
        )
        let controller = makeController(dictationStore: store)
        let meeting = try #require(try store.meeting(id: id))
        var completed = false
        controller.retranscribe(meeting: meeting) { result in
            guard case .failure(let error) = result else { Issue.record("Expected cancellation"); return }
            #expect(error is CancellationError)
            completed = true
        }
        await controller.cancelMeetingRetranscriptionsForShutdown()
        #expect(completed)
        #expect(!controller.canModifyModelFiles)
        #expect(controller.beginModelFileMutation() == nil)
        #expect(controller.appState.meetingRetranscriptions[id]?.phase == .cancelled)
        #expect(!controller.canRetranscribeMeeting(meeting))
        // Job registry was drained by defer
        #expect(controller.canDeleteMeeting(meeting))
        #expect(try store.meeting(id: id)?.rawTranscript == "Original transcript")
        #expect(try store.meeting(id: id)?.formattedNotes == "Original notes")
        // Idempotent drain
        await controller.cancelMeetingRetranscriptionsForShutdown()
    }

    @Test("meeting video lookup and deletion stay within meeting storage", arguments: [false, true])
    func meetingVideoStorageIsIndependent(deleteAll: Bool) async throws {
        let database = try makeStore()
        let support = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: support) }
        let id = try database.createLiveMeeting(title: "Video", calendarEventID: nil, startTime: Date())
        let controller = MeetingScreenRecordingController(databaseURL: database.resolvedDatabaseURL, supportDirectory: support)
        await controller.refreshCatalog()
        let videos = try MeetingVideoStore(databaseURL: database.resolvedDatabaseURL,
            root: support.appendingPathComponent("meeting-recordings/videos"))
        let clip = MeetingVideoClip(id: "shared-id", kind: .meetingVideo, meetingID: id, source: "Display", path: "clip.mp4")
        let videoURL = try videos.url(for: clip.path)
        #expect(controller.mediaURL(clip) == videoURL)
        try FileManager.default.createDirectory(at: videos.root, withIntermediateDirectories: true)
        try Data([2]).write(to: videoURL)
        try videos.save([clip])
        await controller.refreshCatalog()
        #expect(controller.items == [clip])
        if deleteAll { try controller.deleteAllMeetings() }
        else { try controller.deleteMeeting(id) }
        await controller.refreshCatalog()
        #expect(controller.items.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: videoURL.path))
    }

    @Test("a corrupt retired data folder cannot disable meeting video storage")
    func corruptRetiredFolderKeepsPrimaryVideoStorage() async throws {
        let database = try makeStore()
        let support = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: support) }
        let retiredRoot = support.appendingPathComponent("visual" + "-memory")
        try FileManager.default.createDirectory(at: retiredRoot, withIntermediateDirectories: true)
        try Data("not a SQLite database".utf8).write(to: retiredRoot.appendingPathComponent("catalog.sqlite"))
        let id = try database.createLiveMeeting(title: "Video", calendarEventID: nil, startTime: Date())
        let controller = MeetingScreenRecordingController(databaseURL: database.resolvedDatabaseURL, supportDirectory: support)
        await controller.refreshCatalog()
        #expect(!controller.hasMedia(meetingID: id))
        let videos = try MeetingVideoStore(databaseURL: database.resolvedDatabaseURL,
            root: support.appendingPathComponent("meeting-recordings/videos"))
        let clip = MeetingVideoClip(kind: .meetingVideo, meetingID: id, source: "Display", path: "saved.mp4")
        try videos.save([clip])
        await controller.refreshCatalog()
        #expect(controller.items == [clip])
    }

    @Test("a failed initial meeting keeps video without retained audio or notes")
    func failedMeetingKeepsVideo() throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: support) }
        let config = makeTestConfigStore(supportDirectory: support)
        let id = try store.createLiveMeeting(title: "Video recovery", calendarEventID: nil, startTime: Date())
        let videos = try MeetingVideoStore(databaseURL: store.resolvedDatabaseURL,
            root: support.appendingPathComponent("meeting-recordings/videos"))
        let clip = MeetingVideoClip(kind: .meetingVideo, meetingID: id, source: "Display", path: "saved.mp4")
        try FileManager.default.createDirectory(at: videos.root, withIntermediateDirectories: true)
        try Data([1]).write(to: videos.url(for: clip.path))
        try videos.save([clip])
        let controller = makeController(dictationStore: store, configStore: config)
        controller.resolveLiveMeetingAfterStopFailure(id: id)
        #expect(try store.meeting(id: id)?.status == .failed)
        #expect(try videos.items() == [clip])
    }

    @Test("a failed initial meeting keeps its retained audio even without manual notes")
    func failedMeetingKeepsRetainedAudio() throws {
        let store = try makeStore()
        let id = try store.createLiveMeeting(title: "Failed meeting", calendarEventID: nil, startTime: Date())
        try store.updateMeetingSavedRecordingPath(id: id, path: "/retained/meeting.wav")
        let controller = makeController(dictationStore: store)
        controller.resolveLiveMeetingAfterStopFailure(id: id)
        let recovered = try #require(try store.meeting(id: id))
        #expect(recovered.status == .failed)
        #expect(recovered.savedRecordingPath == "/retained/meeting.wav")
        #expect(controller.canRetranscribeMeeting(recovered))
        #expect(MeetingDetailView.showsRecordingRecoveryAction(for: recovered))
    }

    @Test("discarding or losing a resumed stop keeps the first recording, and Delete removes every one")
    func resumedMeetingKeepsItsRecordings() throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        let folder = support.appendingPathComponent("meeting-recordings")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let files = ["first", "second", "third"].map { folder.appendingPathComponent("\($0).wav") }
        for file in files { try Data("audio".utf8).write(to: file) }
        func exists(_ index: Int) -> Bool { FileManager.default.fileExists(atPath: files[index].path) }
        let id = try store.insertMeeting(
            title: "Resumed", calendarEventID: nil, startTime: Date(), endTime: Date(), rawTranscript: "First part",
            formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: files[0].path
        )
        let controller = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))

        _ = try store.prepareMeetingForResume(id: id)
        #expect(controller.attachEarlyMeetingRecording(id: id, path: files[1].path))
        controller.resolveProcessingMeetingAfterDiscard(id: id, earlyRecordingPath: files[1].path, screenSessionID: UUID())
        #expect(exists(0) && !exists(1))
        #expect(try store.meeting(id: id)?.savedRecordingPath == files[0].path)

        _ = try store.prepareMeetingForResume(id: id)
        controller.resolveLiveMeetingAfterStopFailure(id: id, retainedRecordingPath: files[2].path)
        let restored = try #require(try store.meeting(id: id))
        #expect(restored.savedRecordingPath == files[0].path)
        #expect(Set(controller.recordingParts(of: restored).map(\.path)) == [files[0].path, files[2].path])
        // The page offers the lost part, and a pass over it adds its text behind the first.
        #expect(controller.untranscribedRecording(of: restored) == files[2].path)
        var routes: [SpeakerRoutePrints] = []
        let placed = SpeakerResumeLabels.replacingSession(
            in: restored.rawTranscript, with: "Lost part",
            recorded: try store.recordedSession(meetingID: id, path: files[2].path, transcript: restored.rawTranscript), routes: &routes
        )
        #expect(TranscriptTimeBase.sessions(of: placed.transcript) == ["First part", "Lost part"])

        controller.deleteMeeting(id: id)
        #expect(!exists(0) && !exists(2))
        #expect(try store.meeting(id: id) == nil)
    }

    @Test("prominent recording recovery action is hidden for successful meetings and failures without audio")
    func recordingRecoveryActionVisibility() throws {
        let store = try makeStore()
        let id = try store.insertMeeting(title: "Saved", calendarEventID: nil, startTime: Date(), endTime: Date(), rawTranscript: "text", formattedNotes: "notes", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: "/saved.wav")
        let meeting = try #require(try store.meeting(id: id))
        #expect(!MeetingDetailView.showsRecordingRecoveryAction(for: meeting))
        let controller = makeController(dictationStore: store)
        // Overflow action remains available.
        #expect(controller.canRetranscribeMeeting(meeting))
        let failedID = try store.createLiveMeeting(title: "Failed", calendarEventID: nil, startTime: Date())
        try store.updateMeetingManualNotes(id: failedID, manualNotes: "Keep draft")
        controller.resolveLiveMeetingAfterStopFailure(id: failedID)
        let failed = try #require(try store.meeting(id: failedID))
        #expect(failed.status == .failed)
        #expect(!MeetingDetailView.showsRecordingRecoveryAction(for: failed))
    }

    @Test("early recording path failure remains nonfatal and preserves the recovery draft")
    func earlyAttachmentFailurePreservesRecovery() throws {
        let store = try makeStore()
        let id = try store.createLiveMeeting(title: "Recoverable", calendarEventID: nil, startTime: Date())
        var db: OpaquePointer?
        #expect(sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        let sql = "CREATE TRIGGER fail_recording_path BEFORE UPDATE OF saved_recording_path ON meetings BEGIN SELECT RAISE(FAIL, 'injected path failure'); END;"
        #expect(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK)
        let controller = makeController(dictationStore: store)
        #expect(!controller.attachEarlyMeetingRecording(id: id, path: "/saved/recovery.wav"))
        // Even a second path-write failure must not delete a draft with saved audio.
        controller.resolveLiveMeetingAfterStopFailure(id: id, retainedRecordingPath: "/saved/recovery.wav")
        #expect(try store.meeting(id: id)?.status == .failed)
        #expect(sqlite3_exec(db, "DROP TRIGGER fail_recording_path", nil, nil, nil) == SQLITE_OK)
        #expect(controller.attachEarlyMeetingRecording(id: id, path: "/saved/recovery.wav"))
        #expect(try store.meeting(id: id)?.savedRecordingPath == "/saved/recovery.wav")
    }

    @Test("Recording recovery references decode legacy and pending decisions")
    func recordingRecoveryDecisionCompatibility() throws {
        let legacy = Data(#"{"meetingID":1,"startTime":"date","databasePath":"/local"}"#.utf8)
        #expect(try JSONDecoder().decode(MeetingRecordingRecoveryReference.self, from: legacy).pendingRetentionDecision == nil)
        let pending = MeetingRecordingRecoveryReference(meetingID: 1, startTime: "date", databasePath: "/local", pendingRetentionDecision: true)
        let encoded = try JSONEncoder().encode(pending)
        #expect(try JSONDecoder().decode(MeetingRecordingRecoveryReference.self, from: encoded).pendingRetentionDecision == true)
        let malformed = Data(#"{"meetingID":1,"startTime":"date","databasePath":"/local","pendingRetentionDecision":"invalid"}"#.utf8)
        let recovered = try JSONDecoder().decode(MeetingRecordingRecoveryReference.self, from: malformed)
        #expect(recovered.meetingID == 1 && recovered.pendingRetentionDecision == true)
        let refused = MeetingRecordingRecoveryReference(meetingID: 1, startTime: "date", databasePath: "/local", pendingRetentionDecision: false)
        #expect(try JSONDecoder().decode(MeetingRecordingRecoveryReference.self, from: JSONEncoder().encode(refused)).pendingRetentionDecision == false)
    }

    @Test("retained recording reference survives restart and repeated database failure")
    func retainedRecordingReferenceSurvivesRestart() throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        let recordings = support.appendingPathComponent("meeting-recordings")
        try FileManager.default.createDirectory(at: recordings, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let audio = recordings.appendingPathComponent("recovery.wav")
        try Data([0, 1, 2]).write(to: audio)
        let reference = MeetingRecordingRecoveryReference.url(for: audio)
        let id = try store.createLiveMeeting(title: "Recovery", calendarEventID: nil, startTime: Date())
        let meeting = try #require(try store.meeting(id: id))
        var db: OpaquePointer?
        #expect(sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        #expect(sqlite3_exec(db, "CREATE TRIGGER fail_path BEFORE UPDATE OF saved_recording_path ON meetings BEGIN SELECT RAISE(FAIL, 'injected'); END;", nil, nil, nil) == SQLITE_OK)
        do {
            let controller = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
            try controller.preserveMeetingRecordingReference(meeting: meeting, path: audio.path)
            #expect(!controller.attachEarlyMeetingRecording(id: id, path: audio.path))
            let result = MeetingSessionResult(
                title: "Recovery", originalTitle: "Recovery", calendarEventID: nil,
                startTime: Date(), endTime: Date(), durationSeconds: 1,
                rawTranscript: "Retained speech", formattedNotes: "Notes",
                retainedRecordingURL: nil, retainedRecordingError: nil,
                systemRecordingURL: nil, templateSnapshot: MeetingTemplates.auto.snapshot
            )
            #expect(throws: (any Error).self) {
                _ = try controller.persistCompletedMeetingResult(result, existingMeetingID: id,
                    preparedRecordingSave: PreparedMeetingRecordingSave(path: audio.path, error: nil))
            }
            controller.resolveLiveMeetingAfterStopFailure(id: id, retainedRecordingPath: audio.path)
            #expect(try store.meeting(id: id)?.savedRecordingPath == nil)
        }
        // A fresh controller has no in-memory path; failed recovery keeps the file.
        do {
            let restarted = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
            restarted.recoverRetainedMeetingRecordings()
            #expect(try store.meeting(id: id)?.savedRecordingPath == nil)
            #expect(FileManager.default.fileExists(atPath: reference.path))
        }
        #expect(sqlite3_exec(db, "DROP TRIGGER fail_path", nil, nil, nil) == SQLITE_OK)
        let recovered = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
        recovered.recoverRetainedMeetingRecordings()
        let recoveredPath = try #require(try store.meeting(id: id)?.savedRecordingPath)
        #expect(URL(fileURLWithPath: recoveredPath).resolvingSymlinksInPath() == audio.resolvingSymlinksInPath())
        #expect(try store.meeting(id: id)?.status == .failed)
        #expect(!FileManager.default.fileExists(atPath: reference.path))
        #expect(FileManager.default.fileExists(atPath: audio.path))
        // Idempotent after success.
        recovered.recoverRetainedMeetingRecordings()
        #expect(try store.meeting(id: id)?.savedRecordingPath == recoveredPath)
    }

    @Test("recording recovery leaves newer recordings and unrelated identities untouched")
    func recordingReferenceIdentityGuards() throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        let recordings = support.appendingPathComponent("meeting-recordings")
        try FileManager.default.createDirectory(at: recordings, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let audio = recordings.appendingPathComponent("old.wav")
        let reference = MeetingRecordingRecoveryReference.url(for: audio)
        try Data([0]).write(to: audio)
        let id = try store.createLiveMeeting(title: "Identity", calendarEventID: nil, startTime: Date())
        let meeting = try #require(try store.meeting(id: id))
        let controller = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
        try MeetingRecordingRecoveryReference(meetingID: id, startTime: "wrong", databasePath: store.resolvedDatabaseURL.path).write(beside: audio)
        controller.recoverRetainedMeetingRecordings()
        #expect(try store.meeting(id: id)?.savedRecordingPath == nil)
        #expect(!FileManager.default.fileExists(atPath: reference.path))
        #expect(FileManager.default.fileExists(atPath: audio.path))
        try controller.preserveMeetingRecordingReference(meeting: meeting, path: audio.path)
        let newerAudio = recordings.appendingPathComponent("newer.wav")
        try Data([1]).write(to: newerAudio)
        try store.updateMeetingSavedRecordingPath(id: id, path: newerAudio.path)
        controller.recoverRetainedMeetingRecordings()
        #expect(try store.meeting(id: id)?.savedRecordingPath == newerAudio.path)
        #expect(FileManager.default.fileExists(atPath: newerAudio.path))
        #expect(!FileManager.default.fileExists(atPath: reference.path))
        #expect(FileManager.default.fileExists(atPath: audio.path))
        try controller.preserveMeetingRecordingReference(meeting: meeting, path: audio.path)
        try store.deleteMeeting(id: id)
        controller.recoverRetainedMeetingRecordings()
        #expect(try store.meeting(id: id) == nil)
        #expect(!FileManager.default.fileExists(atPath: reference.path))
        #expect(FileManager.default.fileExists(atPath: audio.path))
    }

    // Guards the question of a session that was followed by another one before the app started again.
    @Test("an unanswered question about an earlier session survives the recovery")
    func recoveryKeepsTheQuestionOfAnEarlierSession() throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        let recordings = support.appendingPathComponent("meeting-recordings")
        try FileManager.default.createDirectory(at: recordings, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let files = ["earlier", "newer"].map { recordings.appendingPathComponent("\($0).wav") }
        for file in files { try Data([0]).write(to: file) }
        let id = try store.createLiveMeeting(title: "Question", calendarEventID: nil, startTime: Date())
        try store.updateMeetingSavedRecordingPath(id: id, path: files[1].path)
        try store.addSessionRecording(meetingID: id, path: files[0].path)
        let meeting = try #require(try store.meeting(id: id))
        let controller = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
        try controller.preserveMeetingRecordingReference(meeting: meeting, path: files[0].path, pendingRetentionDecision: true)
        controller.recoverRetainedMeetingRecordings()
        #expect(FileManager.default.fileExists(atPath: MeetingRecordingRecoveryReference.url(for: files[0]).path))
        #expect(try store.meeting(id: id)?.savedRecordingPath == files[1].path)
        // The question comes up after this test has returned. Without the meeting it opens no alert.
        try store.deleteMeeting(id: id)
    }

    enum AfterTheQuestion: CaseIterable { case quit, resumed, quitDuringResume }

    // Guards the question of a finished meeting. Its row starts when the capture ran and the live row at
    // the click, so the start time in the reference no longer matched and the refused audio stayed.
    @Test("an unanswered question survives the save of its meeting", arguments: AfterTheQuestion.allCases)
    func recoveryKeepsTheQuestionOfAFinishedMeeting(after: AfterTheQuestion) throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        let recordings = support.appendingPathComponent("meeting-recordings")
        try FileManager.default.createDirectory(at: recordings, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let first = recordings.appendingPathComponent("first.wav")
        let second = recordings.appendingPathComponent("second.wav")
        for file in [first, second] { try Data([0]).write(to: file) }
        let reference = MeetingRecordingRecoveryReference.url(for: first)
        let click = Date(timeIntervalSince1970: 1_800_000_000)
        let id = try store.createLiveMeeting(title: "Question", calendarEventID: nil, startTime: click)
        func save(_ recording: URL) throws {
            try store.completeLiveMeeting(
                id: id, title: "Question", calendarEventID: nil,
                startTime: click.addingTimeInterval(4), endTime: click.addingTimeInterval(64),
                rawTranscript: "Synthetic words", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil,
                savedRecordingPath: recording.path
            )
        }
        let live = try #require(try store.meeting(id: id))
        let controller = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
        try controller.preserveMeetingRecordingReference(meeting: live, path: first.path, pendingRetentionDecision: true)
        try save(first)
        #expect(try store.meeting(id: id)?.startTime != live.startTime)
        switch after {
        case .quit:
            break
        case .resumed:
            _ = try store.prepareMeetingForResume(id: id)
            try save(second)
            #expect(try store.sessionRecordings(meetingID: id) == [first.path])
        case .quitDuringResume:
            // The question renews its reference, because no row or list names the first audio here.
            controller.scheduleDeferredMeetingRecordingDecision(id: id, path: first.path, title: "Question")
            _ = try store.prepareMeetingForResume(id: id)
            #expect(controller.attachEarlyMeetingRecording(id: id, path: second.path))
            #expect(try store.sessionRecordings(meetingID: id).isEmpty)
        }

        let restarted = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
        restarted.recoverRetainedMeetingRecordings()
        #expect(FileManager.default.fileExists(atPath: reference.path))
        #expect(try store.meeting(id: id)?.savedRecordingPath == (after == .quit ? first : second).path)
        if after == .resumed {
            // With the newer file gone the earlier one moves to the row and leaves the list.
            try FileManager.default.removeItem(at: second)
            restarted.recoverRetainedMeetingRecordings()
            #expect(try store.meeting(id: id)?.savedRecordingPath == first.path)
            #expect(try store.sessionRecordings(meetingID: id).isEmpty)
            #expect(FileManager.default.fileExists(atPath: reference.path))
        }
        // The question comes up after this test has returned. Without the meeting it opens no alert.
        try store.deleteMeeting(id: id)
    }

    @Test("verified recovery replaces a missing saved path only after successful persistence")
    func recoveryReplacesMissingSavedPath() throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        let recordings = support.appendingPathComponent("meeting-recordings")
        try FileManager.default.createDirectory(at: recordings, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let audio = recordings.appendingPathComponent("recovery.wav")
        try Data([0, 1, 2]).write(to: audio)
        let missing = recordings.appendingPathComponent("missing.wav").path
        let id = try store.createLiveMeeting(title: "Recovery", calendarEventID: nil, startTime: Date())
        try store.updateMeetingSavedRecordingPath(id: id, path: missing)
        let meeting = try #require(try store.meeting(id: id))
        let controller = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
        try controller.preserveMeetingRecordingReference(meeting: meeting, path: audio.path)
        let reference = MeetingRecordingRecoveryReference.url(for: audio)
        var db: OpaquePointer?
        #expect(sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        #expect(sqlite3_exec(db, "CREATE TRIGGER fail_path BEFORE UPDATE OF saved_recording_path ON meetings BEGIN SELECT RAISE(FAIL, 'injected'); END;", nil, nil, nil) == SQLITE_OK)
        controller.recoverRetainedMeetingRecordings()
        #expect(try store.meeting(id: id)?.savedRecordingPath == missing)
        #expect(FileManager.default.fileExists(atPath: reference.path))
        #expect(sqlite3_exec(db, "DROP TRIGGER fail_path", nil, nil, nil) == SQLITE_OK)
        controller.recoverRetainedMeetingRecordings()
        let recovered = try #require(try store.meeting(id: id)?.savedRecordingPath)
        #expect(URL(fileURLWithPath: recovered).resolvingSymlinksInPath() == audio.resolvingSymlinksInPath())
        #expect(!FileManager.default.fileExists(atPath: reference.path))
        #expect(try Data(contentsOf: audio) == Data([0, 1, 2]))
    }

    @Test("recording recovery cleans missing audio references but preserves foreign and unreadable references")
    func recordingReferenceCleanupScope() throws {
        let store = try makeStore()
        let support = makeSupportDirectory()
        let recordings = support.appendingPathComponent("meeting-recordings")
        try FileManager.default.createDirectory(at: recordings, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let id = try store.createLiveMeeting(title: "Recovery", calendarEventID: nil, startTime: Date())
        let meeting = try #require(try store.meeting(id: id))
        let controller = makeController(dictationStore: store, configStore: makeTestConfigStore(supportDirectory: support))
        let missingAudio = recordings.appendingPathComponent("missing.wav")
        try controller.preserveMeetingRecordingReference(meeting: meeting, path: missingAudio.path)
        let foreignAudio = recordings.appendingPathComponent("foreign.wav")
        try MeetingRecordingRecoveryReference(meetingID: id, startTime: meeting.startTime,
            databasePath: store.resolvedDatabaseURL.path + ".other").write(beside: foreignAudio)
        let unreadable = MeetingRecordingRecoveryReference.url(for: recordings.appendingPathComponent("unreadable.wav"))
        let malformed = Data("not JSON".utf8)
        try malformed.write(to: unreadable)

        controller.recoverRetainedMeetingRecordings()
        // Cleanup is idempotent.
        controller.recoverRetainedMeetingRecordings()
        #expect(!FileManager.default.fileExists(atPath: MeetingRecordingRecoveryReference.url(for: missingAudio).path))
        #expect(FileManager.default.fileExists(atPath: MeetingRecordingRecoveryReference.url(for: foreignAudio).path))
        #expect(try Data(contentsOf: unreadable) == malformed)
        #expect(try store.meeting(id: id)?.savedRecordingPath == nil)
    }

    @Test("pending model deletion blocks retry until all mutation leases end")
    func modelMutationExcludesRetry() throws {
        let store = try makeStore()
        let id = try store.insertMeeting(title: "Saved", calendarEventID: nil, startTime: Date(), endTime: Date(), rawTranscript: "text", formattedNotes: "notes", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: "/saved.wav")
        let controller = makeController(dictationStore: store)
        let meeting = try #require(try store.meeting(id: id))
        let first = try #require(controller.beginModelFileMutation())
        let second = try #require(controller.beginModelFileMutation())
        #expect(!controller.canRetranscribeMeeting(meeting))
        controller.endModelFileMutation(first)
        #expect(!controller.canRetranscribeMeeting(meeting))
        controller.endModelFileMutation(second)
        #expect(controller.canRetranscribeMeeting(meeting))
        #expect(controller.appState.modelFileMutationCount == 0)
        controller.appState.activeAudioImportCount = 1
        #expect(!controller.canModifyModelFiles)
        #expect(controller.beginModelFileMutation() == nil)
        #expect(!controller.canRetranscribeMeeting(meeting))
        controller.appState.activeAudioImportCount = 0
        #expect(controller.canModifyModelFiles)
    }

    @Test("per-model operations refuse a repeat on the same model without blocking other leases")
    func modelOperationExcludesSameModelOnly() throws {
        let controller = makeController(dictationStore: try makeStore())
        let delete = try #require(controller.beginModelFileOperation(.deleting, modelID: "model-a"))
        #expect(controller.appState.pendingModelFileOperations["model-a"] == .deleting)
        // A repeat click or a conflicting update of the same files is refused synchronously.
        #expect(controller.beginModelFileOperation(.deleting, modelID: "model-a") == nil)
        #expect(controller.beginModelFileOperation(.updating, modelID: "model-a") == nil)
        // Leases still overlap across models and for plain lease holders.
        let other = try #require(controller.beginModelFileOperation(.updating, modelID: "model-b"))
        let lease = try #require(controller.beginModelFileMutation())
        #expect(controller.appState.modelFileMutationCount == 3)

        controller.endModelFileOperation(delete, modelID: "model-a", failure: "Couldn’t delete model A")
        #expect(controller.appState.pendingModelFileOperations["model-a"] == nil)
        #expect(controller.appState.modelFileOperationErrors["model-a"] == "Couldn’t delete model A")
        #expect(controller.appState.modelFileMutationCount == 2)

        // Starting again clears the previous failure; the reservation is per model.
        let retry = try #require(controller.beginModelFileOperation(.deleting, modelID: "model-a"))
        #expect(controller.appState.modelFileOperationErrors["model-a"] == nil)
        controller.endModelFileOperation(retry, modelID: "model-a")
        controller.endModelFileOperation(other, modelID: "model-b")
        controller.endModelFileMutation(lease)
        #expect(controller.appState.pendingModelFileOperations.isEmpty)
        #expect(controller.appState.modelFileOperationErrors.isEmpty)
        #expect(controller.appState.modelFileMutationCount == 0)

        // Global prerequisites still apply before any per-model reservation is recorded.
        controller.appState.activeAudioImportCount = 1
        #expect(controller.beginModelFileOperation(.deleting, modelID: "model-a") == nil)
        #expect(controller.appState.pendingModelFileOperations.isEmpty)
    }

    @Test("prompt policy surfaces writer errors without asking to save a nonexistent file")
    func retentionPolicyPreservesWriterFailure() async {
        #expect(await TranscriberController.shouldRetainMeetingRecording(policy: .prompt, hasRecording: false, writerFailed: true, prompt: {
            Issue.record("No prompt expected for a failed writer")
            return false
        }))
        #expect(!(await TranscriberController.shouldRetainMeetingRecording(policy: .never, hasRecording: false, writerFailed: true, prompt: { true })))
        #expect(!(await TranscriberController.shouldRetainMeetingRecording(policy: .prompt, hasRecording: true, writerFailed: false, prompt: { false })))
        #expect(await TranscriberController.shouldRetainMeetingRecording(policy: .prompt, hasRecording: true, writerFailed: false, prompt: { true }))
    }

    @Test("prompt policy asks before retaining a recording with a finalization error")
    func promptPolicyAsksBeforeRetainingRecordingWithWriterFailure() async {
        var didPrompt = false
        let shouldRetain = await TranscriberController.shouldRetainMeetingRecording(
            policy: .prompt, hasRecording: true, writerFailed: true,
            prompt: {
                didPrompt = true
                return false
            }
        )
        #expect(didPrompt)
        #expect(!shouldRetain)

        #expect(!(await TranscriberController.shouldRetainMeetingRecording(
            policy: .never, hasRecording: true, writerFailed: true,
            prompt: {
                Issue.record("Never policy must not ask to retain audio")
                return true
            }
        )))
    }

    @Test("alert fallback logging omits private content")
    func alertFallbackLogOmitsPrivateContent() {
        let privateContext = "Customer roadmap review"
        let privateTitle = "Acme renewal planning"
        let privatePath = "/tmp/acme-renewal-planning.wav"
        let message = "The recording was saved at \(privatePath)."
        let fallbackLog = TranscriberController.alertFallbackLogMessage(
            context: privateContext,
            title: privateTitle,
            informativeText: message
        )

        #expect(fallbackLog.contains("[transcriber-native] unable to present"))
        #expect(!fallbackLog.contains(privateContext))
        #expect(!fallbackLog.contains(privateTitle))
        #expect(!fallbackLog.contains(privatePath))
        #expect(!fallbackLog.contains(message))
    }

    @Test("System suspension retains audio without waiting for its prompt")
    func systemSuspensionDefersRetentionPrompt() async {
        let retained = await TranscriberController.shouldRetainMeetingRecording(
            policy: .prompt, hasRecording: true, writerFailed: false, deferPrompt: true,
            prompt: { Issue.record("The retention prompt must not block finalization"); return false }
        )
        #expect(retained)
    }

    @Test("explicit screen recording retains audio without another save prompt")
    func screenRecordingSkipsRetentionPrompt() async {
        #expect(await TranscriberController.shouldRetainMeetingRecording(
            policy: .prompt, hasRecording: true, writerFailed: false,
            hasScreenRecording: true, prompt: {
                Issue.record("Screen recording already opted into retaining media")
                return false
            }
        ))
        // The separate audio preference must not override an explicit never policy.
        #expect(!(await TranscriberController.shouldRetainMeetingRecording(
            policy: .never, hasRecording: true, writerFailed: false,
            hasScreenRecording: true, prompt: { true }
        )))
    }

    @Test("WAV recovery reports success and double failure reports the fallback error")
    func recordingFallbackOutcome() async {
        let request = MeetingRecordingSaveRequest(tempURL: URL(fileURLWithPath: "/unused.wav"), meetingTitle: "Test", startedAt: Date(), supportDirectory: URL(fileURLWithPath: "/unused"), fileFormat: .m4a)
        let recovered = await TranscriberController.prepareRecoverableMeetingRecording(request, save: { request in
            request.fileFormat == .wav
                ? PreparedMeetingRecordingSave(path: "/saved/recovery.wav", error: nil)
                : PreparedMeetingRecordingSave(path: nil, error: .failedToSaveRecording(underlying: CocoaError(.fileWriteUnknown)))
        })
        #expect(recovered.path == "/saved/recovery.wav")
        #expect(recovered.error == nil)
        let failed = await TranscriberController.prepareRecoverableMeetingRecording(request, save: { _ in
            PreparedMeetingRecordingSave(path: nil, error: .failedToSaveRecording(underlying: CocoaError(.fileWriteNoPermission)))
        })
        #expect(failed.path == nil)
        #expect(failed.error != nil)
    }

    @Test("retranscribe status is unchanged before processing starts")
    func retranscribeStatusIsUnchangedBeforeProcessingStarts() {
        #expect(TranscriberController.retranscriptionFailureStatus(
            originalStatus: .completed,
            didSetProcessing: false,
            error: MeetingRetranscriptionError.recordingUnavailable
        ) == nil)
    }

    @Test("retranscribe save failures restore original meeting status")
    func retranscribeSaveFailuresRestoreOriginalMeetingStatus() {
        #expect(TranscriberController.retranscriptionFailureStatus(
            originalStatus: .completed,
            didSetProcessing: true,
            error: MeetingRetranscriptionError.failedToSave(underlying: CocoaError(.fileWriteUnknown))
        ) == .completed)
    }

    @Test("retranscribe processing failures preserve original meeting status")
    func retranscribeProcessingFailuresPreserveOriginalMeetingStatus() {
        #expect(TranscriberController.retranscriptionFailureStatus(
            originalStatus: .completed,
            didSetProcessing: true,
            error: CocoaError(.fileReadUnknown)
        ) == .completed)
    }

    @Test("cached manual notes are persisted before debounce")
    func cachedManualNotesPersistImmediately() throws {
        let store = try makeStore()
        let meetingID = try store.createLiveMeeting(
            title: "Live Quick Note",
            calendarEventID: nil,
            startTime: Date()
        )
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )

        controller.cacheMeetingManualNotes(id: meetingID, notes: "Decision before crash")

        let persisted = try #require(try store.meeting(id: meetingID))
        #expect(persisted.manualNotes == "Decision before crash")
    }

    @Test("failed manual note persistence retries on later flush")
    func failedManualNotePersistenceRetriesOnFlush() throws {
        let store = try makeStore()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )

        controller.cacheMeetingManualNotes(id: 1, notes: "Draft survives retry")
        let meetingID = try store.createLiveMeeting(
            title: "Live Quick Note",
            calendarEventID: nil,
            startTime: Date()
        )
        #expect(meetingID == 1)

        controller.flushCachedMeetingManualNotes(id: meetingID, sync: false)

        let stored = try #require(try store.meeting(id: meetingID))
        #expect(stored.manualNotes == "Draft survives retry")
    }

    @Test("manual note cache coalesces repeated writes until flush")
    func cachedManualNotesCoalesceRepeatedWrites() throws {
        let store = try makeStore()
        let meetingID = try store.createLiveMeeting(
            title: "Live Quick Note",
            calendarEventID: nil,
            startTime: Date()
        )
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )

        controller.cacheMeetingManualNotes(id: meetingID, notes: "First durable note")
        #expect(controller.hasPersistedMeetingManualNotes(id: meetingID, notes: "First durable note"))
        controller.cacheMeetingManualNotes(id: meetingID, notes: "Second cached note")
        #expect(!controller.hasPersistedMeetingManualNotes(id: meetingID, notes: "Second cached note"))

        let beforeFlush = try #require(try store.meeting(id: meetingID))
        #expect(beforeFlush.manualNotes == "First durable note")

        controller.flushCachedMeetingManualNotes(id: meetingID, sync: false)
        #expect(controller.hasPersistedMeetingManualNotes(id: meetingID, notes: "Second cached note"))

        let afterFlush = try #require(try store.meeting(id: meetingID))
        #expect(afterFlush.manualNotes == "Second cached note")
    }

    @Test("persistCompletedMeetingResult keeps transcript when recording save fails")
    func persistCompletedMeetingResultPreservesMeetingOnRecordingFailure() async throws {
        let store = try makeStore()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
        controller.updateConfig { $0.meetingRecordingSavePolicy = .always }

        let invalidRecordingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("missing-\(UUID().uuidString)")
            .appendingPathExtension("wav")
        let result = MeetingSessionResult(
            title: "Customer Review",
            originalTitle: "Meeting",
            calendarEventID: nil,
            startTime: Date(),
            endTime: Date().addingTimeInterval(90),
            durationSeconds: 90,
            rawTranscript: "Discussed roadmap and blockers.",
            formattedNotes: "## Summary\nRoadmap reviewed.",
            retainedRecordingURL: invalidRecordingURL,
            retainedRecordingError: nil,
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )

        let preparedRecordingSave = await controller.prepareMeetingRecordingSave(for: result)
        let persistenceResult = try controller.persistCompletedMeetingResult(
            result,
            preparedRecordingSave: preparedRecordingSave
        )

        #expect(persistenceResult.recordingSaveError != nil)
        let storedMeeting = try store.meeting(id: persistenceResult.meetingID)
        #expect(storedMeeting?.title == "Customer Review")
        #expect(storedMeeting?.rawTranscript == "Discussed roadmap and blockers.")
        #expect(storedMeeting?.savedRecordingPath == nil)
    }

    @Test("persistCompletedMeetingResult honors prompt recording save decision")
    func persistCompletedMeetingResultHonorsPromptRecordingSaveDecision() async throws {
        let store = try makeStore()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
        controller.updateConfig { $0.meetingRecordingSavePolicy = .prompt }

        let retainedRecordingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("retained-\(UUID().uuidString)")
            .appendingPathExtension("wav")
        try Data("recording".utf8).write(to: retainedRecordingURL)

        let result = MeetingSessionResult(
            title: "Prompt Decision",
            originalTitle: "Meeting",
            calendarEventID: nil,
            startTime: Date(),
            endTime: Date().addingTimeInterval(30),
            durationSeconds: 30,
            rawTranscript: "Prompt decision transcript.",
            formattedNotes: "## Summary\nPrompt decision notes.",
            retainedRecordingURL: retainedRecordingURL,
            retainedRecordingError: nil,
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )

        let preparedRecordingSave = await controller.prepareMeetingRecordingSave(
            for: result,
            saveDecision: false
        )
        let persistenceResult = try controller.persistCompletedMeetingResult(
            result,
            preparedRecordingSave: preparedRecordingSave
        )

        let storedMeeting = try store.meeting(id: persistenceResult.meetingID)
        #expect(storedMeeting?.rawTranscript == "Prompt decision transcript.")
        #expect(storedMeeting?.savedRecordingPath == nil)
        #expect(FileManager.default.fileExists(atPath: retainedRecordingURL.path) == false)
    }

    @Test("persistCompletedMeetingResult honors explicit recording save decision after policy drift")
    func persistCompletedMeetingResultHonorsExplicitRecordingSaveDecisionAfterPolicyDrift() async throws {
        let store = try makeStore()
        let supportDirectory = makeSupportDirectory()
        defer { try? FileManager.default.removeItem(at: supportDirectory) }
        let controller = makeController(
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: supportDirectory)
        )
        controller.updateConfig {
            $0.meetingRecordingSavePolicy = .never
            $0.meetingRecordingFileFormat = MeetingRecordingFileFormat.wav.rawValue
        }

        let retainedRecordingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("retained-policy-drift-\(UUID().uuidString)")
            .appendingPathExtension("wav")
        try WavWriter.writeWAV(
            samples: [Float](repeating: 0.25, count: 1_600),
            to: retainedRecordingURL
        )

        let result = MeetingSessionResult(
            title: "Policy Drift",
            originalTitle: "Meeting",
            calendarEventID: nil,
            startTime: Date(),
            endTime: Date().addingTimeInterval(30),
            durationSeconds: 30,
            rawTranscript: "Policy drift transcript.",
            formattedNotes: "## Summary\nPolicy drift notes.",
            retainedRecordingURL: retainedRecordingURL,
            retainedRecordingError: nil,
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )

        let preparedRecordingSave = await controller.prepareMeetingRecordingSave(
            for: result,
            saveDecision: true
        )
        let persistenceResult = try controller.persistCompletedMeetingResult(
            result,
            preparedRecordingSave: preparedRecordingSave
        )

        let storedMeeting = try #require(try store.meeting(id: persistenceResult.meetingID))
        let savedRecordingPath = try #require(storedMeeting.savedRecordingPath)
        #expect(FileManager.default.fileExists(atPath: savedRecordingPath))
        #expect(savedRecordingPath.hasPrefix(supportDirectory.path + "/"))
        #expect(FileManager.default.fileExists(atPath: retainedRecordingURL.path) == false)
    }

    @Test("persistCompletedMeetingResult surfaces prompt policy retained recording failures without decision")
    func persistCompletedMeetingResultSurfacesPromptPolicyRetainedRecordingFailuresWithoutDecision() async throws {
        let store = try makeStore()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
        controller.updateConfig { $0.meetingRecordingSavePolicy = .prompt }

        let result = MeetingSessionResult(
            title: "Failed Retention",
            originalTitle: "Meeting",
            calendarEventID: nil,
            startTime: Date(),
            endTime: Date().addingTimeInterval(30),
            durationSeconds: 30,
            rawTranscript: "Retention failure transcript.",
            formattedNotes: "## Summary\nRetention failure notes.",
            retainedRecordingURL: nil,
            retainedRecordingError: CocoaError(.fileWriteUnknown),
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )

        let preparedRecordingSave = await controller.prepareMeetingRecordingSave(for: result)
        let persistenceResult = try controller.persistCompletedMeetingResult(
            result,
            preparedRecordingSave: preparedRecordingSave
        )

        let storedMeeting = try #require(try store.meeting(id: persistenceResult.meetingID))
        #expect(storedMeeting.savedRecordingPath == nil)
        #expect(persistenceResult.recordingSaveError != nil)
    }

    @Test("persistCompletedMeetingResult surfaces retained recording failures after explicit save decision")
    func persistCompletedMeetingResultSurfacesRetainedRecordingFailuresAfterExplicitSaveDecision() async throws {
        let store = try makeStore()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
        controller.updateConfig { $0.meetingRecordingSavePolicy = .prompt }

        let result = MeetingSessionResult(
            title: "Explicit Save Failed Retention",
            originalTitle: "Meeting",
            calendarEventID: nil,
            startTime: Date(),
            endTime: Date().addingTimeInterval(30),
            durationSeconds: 30,
            rawTranscript: "Explicit save retention failure transcript.",
            formattedNotes: "## Summary\nExplicit save retention failure notes.",
            retainedRecordingURL: nil,
            retainedRecordingError: CocoaError(.fileWriteUnknown),
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )

        let preparedRecordingSave = await controller.prepareMeetingRecordingSave(
            for: result,
            saveDecision: true
        )
        let persistenceResult = try controller.persistCompletedMeetingResult(
            result,
            preparedRecordingSave: preparedRecordingSave
        )

        let storedMeeting = try #require(try store.meeting(id: persistenceResult.meetingID))
        #expect(storedMeeting.savedRecordingPath == nil)
        #expect(persistenceResult.recordingSaveError != nil)
    }

    @Test("persistCompletedMeetingResult preserves user-edited live meeting title")
    func persistCompletedMeetingResultPreservesEditedLiveTitle() async throws {
        let store = try makeStore()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
        let start = Date()
        let liveID = try store.createLiveMeeting(title: "Meeting", calendarEventID: nil, startTime: start)
        try store.updateMeetingTitle(id: liveID, title: "Investor Follow-up")

        let result = MeetingSessionResult(
            title: "Generated Summary Title",
            originalTitle: "Meeting",
            calendarEventID: nil,
            startTime: start,
            endTime: start.addingTimeInterval(120),
            durationSeconds: 120,
            rawTranscript: "Discussed fundraising updates.",
            formattedNotes: "## Summary\nFundraising updates discussed.",
            retainedRecordingURL: nil,
            retainedRecordingError: nil,
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )

        _ = try controller.persistCompletedMeetingResult(
            result,
            existingMeetingID: liveID,
            preparedRecordingSave: .none
        )

        let storedMeeting = try #require(try store.meeting(id: liveID))
        #expect(storedMeeting.title == "Investor Follow-up")
        #expect(storedMeeting.formattedNotes == "## Summary\nFundraising updates discussed.")
    }

    @Test("persistCompletedMeetingResult stores the recorded length, without the pauses")
    func persistCompletedMeetingResultStoresRecordedLength() async throws {
        let store = try makeStore()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
        let start = Date()
        let liveID = try store.createLiveMeeting(title: "Meeting", calendarEventID: nil, startTime: start)
        let result = MeetingSessionResult(
            title: "Generated Summary Title",
            originalTitle: "Meeting",
            calendarEventID: nil,
            startTime: start,
            endTime: start.addingTimeInterval(120),
            durationSeconds: 30,
            rawTranscript: "Discussed regular completion.",
            formattedNotes: "## Summary\nRegular completion.",
            retainedRecordingURL: nil,
            retainedRecordingError: nil,
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )

        _ = try controller.persistCompletedMeetingResult(
            result,
            existingMeetingID: liveID,
            preparedRecordingSave: .none
        )

        let storedMeeting = try #require(try store.meeting(id: liveID))
        #expect(storedMeeting.durationSeconds == 30)
    }

    @Test("persistCompletedMeetingResult preserves cached live title before debounce")
    func persistCompletedMeetingResultPreservesCachedLiveTitle() async throws {
        let store = try makeStore()
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
        let start = Date()
        let liveID = try store.createLiveMeeting(title: "Meeting", calendarEventID: nil, startTime: start)
        controller.cacheMeetingTitle(id: liveID, title: "Status Bar Stop Title")

        let result = MeetingSessionResult(
            title: "Generated Summary Title",
            originalTitle: "Meeting",
            calendarEventID: nil,
            startTime: start,
            endTime: start.addingTimeInterval(120),
            durationSeconds: 120,
            rawTranscript: "Discussed follow-up items.",
            formattedNotes: "## Summary\nFollow-up items discussed.",
            retainedRecordingURL: nil,
            retainedRecordingError: nil,
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot
        )

        _ = try controller.persistCompletedMeetingResult(
            result,
            existingMeetingID: liveID,
            preparedRecordingSave: .none
        )

        let storedMeeting = try #require(try store.meeting(id: liveID))
        #expect(storedMeeting.title == "Status Bar Stop Title")
        #expect(storedMeeting.formattedNotes == "## Summary\nFollow-up items discussed.")
    }

    @Test("resummary context strips appended written notes section")
    func resummaryContextStripsWrittenNotesSection() {
        let meeting = makeMeeting(
            id: 909,
            title: "Resummarize",
            formattedNotes: "## Summary\n- Decision captured\n\n### Written notes\n\n- User typed this",
            status: .completed,
            manualNotes: "- User typed this"
        )

        let context = TranscriberController.notesContextForResummary(meeting)

        #expect(context == "## Summary\n- Decision captured")
    }

    @Test("startup recovery preserves stale live meetings with notes")
    func startupRecoveryPreservesStaleLiveMeetingWithNotes() throws {
        let store = try makeStore()
        let id = try store.createLiveMeeting(title: "Crashed Draft", calendarEventID: nil, startTime: Date())
        try store.updateMeetingManualNotes(id: id, manualNotes: "Important draft")
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )

        controller.recoverStaleLiveMeetings()

        let meeting = try #require(try store.meeting(id: id))
        #expect(meeting.status == .failed)
        #expect(meeting.manualNotes == "Important draft")
    }

    @Test("startup recovery marks empty stale live drafts as failed")
    func startupRecoveryMarksEmptyStaleLiveDraftsFailed() throws {
        let store = try makeStore()
        let id = try store.createLiveMeeting(title: "Empty Draft", calendarEventID: nil, startTime: Date())
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )

        controller.recoverStaleLiveMeetings()

        let meeting = try #require(try store.meeting(id: id))
        #expect(meeting.status == .failed)
    }

    @Test("startup recovery completes a finished meeting whose second pass was cut off")
    func startupRecoveryCompletesInterruptedRetranscription() throws {
        let store = try makeStore()
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let id = try store.insertMeeting(
            title: "Finished", calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(60),
            rawTranscript: "stored text", formattedNotes: "## Summary\nKept", micAudioPath: nil, systemAudioPath: nil
        )
        try store.updateMeetingStatus(id: id, status: .processing)
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )

        controller.recoverStaleLiveMeetings()

        let meeting = try #require(try store.meeting(id: id))
        #expect(meeting.status == .completed)
        #expect(meeting.rawTranscript == "stored text")
        #expect(meeting.wordCount == 2)
    }

    @Test("startup recovery uses live transcript checkpoints before failing stale meetings")
    func startupRecoveryUsesLiveTranscriptCheckpoints() throws {
        let store = try makeStore()
        let id = try store.createLiveMeeting(title: "Checkpoint Draft", calendarEventID: nil, startTime: Date())
        try store.appendLiveTranscriptCheckpoints(meetingID: id, entries: [
            LiveTranscriptCheckpointEntry(timestampLabel: "11:45:02", speaker: "Others", startSeconds: 2, endSeconds: 3, text: "The fallback transcript survived.")
        ])
        let controller = TranscriberController(
            runtime: RuntimePaths(
                repoRoot: FileManager.default.temporaryDirectory,
                menuIcon: nil,
                appIcon: nil,
                bundlePath: nil
            ),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )

        controller.recoverStaleLiveMeetings()

        let meeting = try #require(try store.meeting(id: id))
        #expect(meeting.status == .completed)
        #expect(meeting.notesState == .rawTranscriptFallback)
        #expect(meeting.rawTranscript == "[11:45:02] Others: The fallback transcript survived.")
        #expect(try store.liveTranscriptCheckpointText(meetingID: id) == nil)
    }

    @Test("showMeetingTemplatesManager opens the Templates page and keeps the meetings context")
    func showMeetingTemplatesManagerPresentsManager() {
        let controller = makeController()

        controller.appState.selectedTab = .settings
        controller.appState.meetingsNavigationState = .document(404)

        controller.showMeetingTemplatesManager()

        #expect(controller.appState.selectedTab == .templates)
        #expect(controller.appState.meetingsNavigationState == .document(404))
    }

    @Test("deleteCustomMeetingTemplate resets default template when deleting the active default")
    func deletingDefaultCustomTemplateResetsDefaultToAuto() {
        let controller = makeController()
        let customTemplate = CustomMeetingTemplate(
            id: "tmpl_customer_followup",
            name: "Customer Follow-Up",
            prompt: "## Summary",
            icon: "person.2.fill"
        )

        controller.updateConfig {
            $0.customMeetingTemplates = [customTemplate]
            $0.defaultMeetingTemplateID = customTemplate.id
        }

        controller.deleteCustomMeetingTemplate(id: customTemplate.id)

        #expect(controller.config.defaultMeetingTemplateID == MeetingTemplates.autoID)
        #expect(controller.appState.config.defaultMeetingTemplateID == MeetingTemplates.autoID)
        #expect(controller.config.customMeetingTemplates.isEmpty)
    }

    @Test("meeting transcription backend selection is independent from dictation backend")
    func meetingTranscriptionBackendSelectionIsIndependent() {
        let controller = makeController()

        controller.selectBackend(.parakeetEnglish)
        controller.selectMeetingTranscriptionBackend(.whisperLargeTurbo, requireDownloaded: false)

        #expect(controller.appState.selectedBackend == .parakeetEnglish)
        #expect(controller.appState.selectedMeetingTranscriptionBackend == .whisperLargeTurbo)
        #expect(controller.appState.config.sttModel == BackendOption.parakeetEnglish.model)
        #expect(controller.appState.config.meetingTranscriptionModel == BackendOption.whisperLargeTurbo.model)
    }

    @Test("selecting Gemma dictation replaces conflicting Gemma cleanup")
    func selectingGemmaDictationReplacesGemmaCleanup() {
        let controller = makeController()
        controller.selectPostProcessorBackend(.gemma4LiteRT)

        #expect(controller.appState.selectedPostProcessorBackend == .gemma4LiteRT)

        controller.selectBackend(.gemma4E2BLiteRT)

        #expect(controller.appState.selectedBackend == .gemma4E2BLiteRT)
        #expect(controller.appState.selectedPostProcessorBackend == .local)
        #expect(controller.appState.config.postProcessorBackend == TranscriptCleanupBackendOption.local.backend)
    }

    @Test("switching to Bodhan disables S1-mini cleanup")
    func switchingToBodhanDisablesS1MiniCleanup() {
        let controller = makeController()
        controller.updateConfig {
            $0.sttBackend = BackendOption.parakeetMultilingual.backend
            $0.sttModel = BackendOption.parakeetMultilingual.model
            $0.activePostProcessorId = PostProcessorOption.s1Mini.id
            $0.enablePostProcessor = true
        }

        controller.selectBackend(.bodhanFlex)

        #expect(controller.appState.config.activePostProcessorId == PostProcessorOption.s1Mini.id)
        #expect(!controller.appState.config.enablePostProcessor)
    }

    @Test("switching from hosted cleanup to local disables incompatible S1-mini cleanup")
    func switchingFromHostedCleanupToLocalDisablesIncompatibleS1MiniCleanup() {
        let controller = makeController()
        controller.updateConfig {
            $0.sttBackend = BackendOption.bodhanFlex.backend
            $0.sttModel = BackendOption.bodhanFlex.model
            $0.postProcessorBackend = LLMBackendOption.chatGPT.backend
            $0.activePostProcessorId = PostProcessorOption.s1Mini.id
            $0.enablePostProcessor = true
        }

        controller.selectPostProcessorBackend(.local)

        #expect(controller.selectedPostProcessorBackend == .local)
        #expect(!controller.appState.config.enablePostProcessor)
    }

    @Test("a retired cleanup choice with Bodhan never falls back to S1-mini", arguments: [true, false])
    func retiredCleanupChoiceWithBodhanSkipsS1Mini(basicDownloaded: Bool) throws {
        let configStore = makeTestConfigStore(supportDirectory: makeSupportDirectory())
        let json = #"{"stt_backend":"\#(BackendOption.bodhanFlex.backend)","stt_model":"\#(BackendOption.bodhanFlex.model)","active_post_processor_id":"lfm25-cleanup-v12","post_processor_backend":"local","enable_post_processor":true}"#
        configStore.save(try JSONDecoder().decode(AppConfig.self, from: Data(json.utf8)))
        let controller = makeController(configStore: configStore)
        #expect(controller.selectedBackend == .bodhanFlex)
        #expect(controller.config.activePostProcessorId == PostProcessorOption.finetunedV4.id)
        #expect(controller.config.enablePostProcessor)

        let basic = PostProcessorOption.qwen35_0_8b
        controller.refreshCleanupAvailability(downloadedIDs: Set([PostProcessorOption.s1Mini.id] + (basicDownloaded ? [basic.id] : [])))

        // Without a model that fits, nothing is chosen, which is what makes the app ask for one.
        #expect(controller.cachedCleanupOption() == (basicDownloaded ? basic : nil))
    }

    @Test("startup repairs a persisted Gemma dictation and cleanup conflict")
    func startupRepairsPersistedGemmaConflict() {
        let configStore = makeTestConfigStore(supportDirectory: makeSupportDirectory())
        var config = AppConfig()
        config.sttBackend = BackendOption.gemma4E2BLiteRT.backend
        config.sttModel = BackendOption.gemma4E2BLiteRT.model
        config.postProcessorBackend = TranscriptCleanupBackendOption.gemma4LiteRT.backend
        config.enablePostProcessor = true
        configStore.save(config)
        let persistedConfig = configStore.load()
        #expect(persistedConfig.sttBackend == BackendOption.gemma4E2BLiteRT.backend)
        #expect(persistedConfig.sttModel == BackendOption.gemma4E2BLiteRT.model)

        let controller = makeController(configStore: configStore)

        #expect(controller.selectedPostProcessorBackend == .local)
        #expect(controller.config.postProcessorBackend == TranscriptCleanupBackendOption.local.backend)
        #expect(!controller.config.enablePostProcessor)
        #expect(controller.selectedBackend == .gemma4E2BLiteRT)
    }

    @Test("updateConfig persists normalized meeting transcription backend")
    func updateConfigPersistsNormalizedMeetingTranscriptionBackend() {
        let controller = makeController()
        let originalConfig = controller.config
        defer {
            controller.updateConfig { config in
                config = originalConfig
            }
        }

        controller.updateConfig {
            $0.sttBackend = BackendOption.parakeetMultilingual.backend
            $0.sttModel = BackendOption.parakeetMultilingual.model
            $0.meetingTranscriptionBackend = BackendOption.cohereTranscribe.backend
            $0.meetingTranscriptionModel = BackendOption.cohereTranscribe.model
        }

        #expect(controller.appState.selectedMeetingTranscriptionBackend.supportsMeetingTranscription)
        #expect(controller.appState.config.meetingTranscriptionBackend != BackendOption.cohereTranscribe.backend)
        #expect(controller.appState.config.meetingTranscriptionModel != BackendOption.cohereTranscribe.model)
        #expect(controller.config.meetingTranscriptionBackend == controller.appState.selectedMeetingTranscriptionBackend.backend)
        #expect(controller.config.meetingTranscriptionModel == controller.appState.selectedMeetingTranscriptionBackend.model)
    }

    private func makeMeeting(
        id: Int64,
        title: String,
        formattedNotes: String = "## Summary",
        status: MeetingStatus = .completed,
        manualNotes: String = ""
    ) -> MeetingRecord {
        MeetingRecord(
            id: id,
            title: title,
            startTime: "2026-03-24 10:00",
            durationSeconds: 1800,
            rawTranscript: "Transcript",
            formattedNotes: formattedNotes,
            wordCount: 42,
            folderID: nil,
            calendarEventID: nil,
            micAudioPath: nil,
            systemAudioPath: nil,
            status: status,
            manualNotes: manualNotes,
            selectedTemplateID: MeetingTemplates.autoID,
            selectedTemplateName: "Auto",
            selectedTemplateKind: .auto,
            selectedTemplatePrompt: ""
        )
    }
}

@Suite("Meeting browser logic")
struct MeetingBrowserLogicTests {

    @Test("available filters expand with older meeting history")
    func availableFiltersExpandWithHistory() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let meetings = [
            makeMeeting(id: 1, daysAgo: 40, title: "Oldest"),
            makeMeeting(id: 2, daysAgo: 1, title: "Recent")
        ]

        let filters = MeetingBrowserLogic.availableFilters(for: meetings, now: now, calendar: calendar)

        #expect(filters == [.all, .last2Days, .lastWeek, .last2Weeks, .lastMonth, .last3Months])
    }

    @Test("filtering excludes invalid dates and sorts newest first")
    func filteringNewestFirst() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let meetings = [
            makeMeeting(id: 1, daysAgo: 10, title: "Too old"),
            makeMeeting(id: 2, daysAgo: 2, title: "Recent A"),
            makeMeeting(id: 3, daysAgo: 1, title: "Recent B"),
            makeMeeting(id: 4, rawDate: "not-a-date", title: "Invalid")
        ]

        let filtered = MeetingBrowserLogic.filteredMeetings(
            from: meetings,
            filter: .lastWeek,
            sort: .newestFirst,
            now: now,
            calendar: calendar
        )

        #expect(filtered.map(\.id) == [3, 2])
    }

    @Test("all filter keeps invalid dates and oldest-first pushes them to the front")
    func allFilterOldestFirst() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let meetings = [
            makeMeeting(id: 10, daysAgo: 2, title: "Recent"),
            makeMeeting(id: 11, daysAgo: 8, title: "Older"),
            makeMeeting(id: 12, rawDate: "invalid-date", title: "Invalid")
        ]

        let filtered = MeetingBrowserLogic.filteredMeetings(
            from: meetings,
            filter: .all,
            sort: .oldestFirst,
            now: now,
            calendar: calendar
        )

        #expect(filtered.map(\.id) == [12, 11, 10])
    }

    @Test("formatStartTime converts UTC ISO timestamps to the requested timezone")
    func formatStartTimeConvertsUTC() {
        let timeZone = TimeZone(identifier: "America/Los_Angeles")!
        guard let date = MeetingBrowserLogic.parseDate("2025-06-15T19:30:45Z") else {
            Issue.record("Expected ISO timestamp to parse")
            return
        }

        let formatted = MeetingBrowserLogic.formatStartTime(
            "2025-06-15T19:30:45Z",
            locale: Locale(identifier: "en_US"),
            timeZone: timeZone
        )

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)

        #expect(components.year == 2025)
        #expect(components.month == 6)
        #expect(components.day == 15)
        #expect(components.hour == 12)
        #expect(components.minute == 30)
        #expect(formatted.contains("Jun 15, 2025"))
        #expect(formatted.contains("12:30"))
        #expect(formatted.localizedCaseInsensitiveContains("PM"))
    }

    @Test("local timestamps follow time-zone changes while explicit offsets stay fixed")
    func localDatesFollowTimeZoneChanges() async {
        // Keep process-wide TZ changes isolated from other tests and macOS settings.
        await #expect(processExitsWith: .success) {
            setenv("TZ", "UTC", 1)
            tzset()
            NSTimeZone.resetSystemTimeZone()
            let local = "2025-01-01T12:00:00"
            let absolute = "2025-01-01T12:00:00Z"
            let before = try #require(MeetingBrowserLogic.parseDate(local))
            let fixed = try #require(MeetingBrowserLogic.parseDate(absolute))

            setenv("TZ", "America/Los_Angeles", 1)
            tzset()
            NSTimeZone.resetSystemTimeZone()
            let after = try #require(MeetingBrowserLogic.parseDate(local))
            #expect(after.timeIntervalSince(before) == 8 * 60 * 60)
            #expect(MeetingBrowserLogic.parseDate(absolute) == fixed)
        }
    }

    @Test("title query narrows meetings case and diacritic insensitively")
    func titleQueryNarrowsMeetings() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let meetings = [
            makeMeeting(id: 1, daysAgo: 1, title: "Quarterly planning"),
            makeMeeting(id: 2, daysAgo: 2, title: "Design review"),
            makeMeeting(id: 3, daysAgo: 3, title: "Planning retro")
        ]

        let matching = MeetingBrowserLogic.presentation(
            from: meetings,
            filter: .all,
            sort: .newestFirst,
            titleQuery: "plan",
            now: now,
            calendar: calendar
        )
        #expect(matching.meetings.map(\.id) == [1, 3])

        let paddedAndUppercased = MeetingBrowserLogic.presentation(
            from: meetings,
            filter: .all,
            sort: .newestFirst,
            titleQuery: "  PLAN ",
            now: now,
            calendar: calendar
        )
        #expect(paddedAndUppercased.meetings.map(\.id) == [1, 3])
    }

    @Test("title query ignores accents")
    func titleQueryIgnoresAccents() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let meetings = [
            makeMeeting(id: 1, daysAgo: 1, title: "resume sync"),
            makeMeeting(id: 2, daysAgo: 2, title: "Weekly sync")
        ]

        let filtered = MeetingBrowserLogic.presentation(
            from: meetings,
            filter: .all,
            sort: .newestFirst,
            titleQuery: "Résumé",
            now: now,
            calendar: calendar
        )

        #expect(filtered.meetings.map(\.id) == [1])
    }

    @Test("blank title queries keep every meeting and the chosen sort order")
    func blankTitleQueryKeepsAllMeetings() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let meetings = [
            makeMeeting(id: 1, daysAgo: 1, title: "Planning"),
            makeMeeting(id: 2, daysAgo: 2, title: "Review"),
            makeMeeting(id: 3, daysAgo: 3, title: "Retro")
        ]

        for query in ["", "   "] {
            let newestFirst = MeetingBrowserLogic.presentation(
                from: meetings,
                filter: .all,
                sort: .newestFirst,
                titleQuery: query,
                now: now,
                calendar: calendar
            )
            #expect(newestFirst.meetings.map(\.id) == [1, 2, 3])

            let oldestFirst = MeetingBrowserLogic.presentation(
                from: meetings,
                filter: .all,
                sort: .oldestFirst,
                titleQuery: query,
                now: now,
                calendar: calendar
            )
            #expect(oldestFirst.meetings.map(\.id) == [3, 2, 1])
        }
    }

    @Test("title query leaves the chosen sort order alone")
    func titleQueryKeepsSortOrder() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let meetings = [
            makeMeeting(id: 1, daysAgo: 1, title: "Planning A"),
            makeMeeting(id: 2, daysAgo: 2, title: "Planning B"),
            makeMeeting(id: 3, daysAgo: 3, title: "Design C")
        ]

        let newestFirst = MeetingBrowserLogic.presentation(
            from: meetings,
            filter: .all,
            sort: .newestFirst,
            titleQuery: "planning",
            now: now,
            calendar: calendar
        )
        #expect(newestFirst.meetings.map(\.id) == [1, 2])

        let oldestFirst = MeetingBrowserLogic.presentation(
            from: meetings,
            filter: .all,
            sort: .oldestFirst,
            titleQuery: "planning",
            now: now,
            calendar: calendar
        )
        #expect(oldestFirst.meetings.map(\.id) == [2, 1])
    }

    @Test("title query still marks follow-ups from meetings it hides")
    func titleQueryKeepsFollowUpMarkers() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        let meetings = [
            makeFollowUpMeeting(
                id: 1,
                rawDate: Self.isoDate(daysAgo: 3, now: now, calendar: calendar),
                title: "Quarterly planning",
                followUpToID: nil
            ),
            makeFollowUpMeeting(
                id: 2,
                rawDate: Self.isoDate(daysAgo: 2, now: now, calendar: calendar),
                title: "Unrelated follow-up",
                followUpToID: 1
            )
        ]

        let filtered = MeetingBrowserLogic.presentation(
            from: meetings,
            filter: .all,
            sort: .newestFirst,
            titleQuery: "plan",
            now: now,
            calendar: calendar
        )

        #expect(filtered.meetings.map(\.id) == [1])
        #expect(filtered.meetingIDsWithFollowUps == [1])
    }

    @Test("day groups split newest-first meetings at each start of day")
    func dayGroupsSplitNewestFirst() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Self.utcCalendar()
        guard let olderDay = calendar.date(byAdding: .day, value: -3, to: now) else {
            Issue.record("Expected a day three days before now")
            return
        }
        let olderStart = calendar.startOfDay(for: olderDay)
        let meetings = [
            makeMeeting(id: 1, rawDate: Self.isoDate(daysAgo: 0, now: now, calendar: calendar), title: "Today A"),
            makeMeeting(id: 2, rawDate: Self.isoDate(daysAgo: 0, now: now, calendar: calendar), title: "Today B"),
            makeMeeting(id: 3, rawDate: Self.isoDate(daysAgo: 1, now: now, calendar: calendar), title: "Yesterday"),
            makeMeeting(id: 4, rawDate: Self.isoDate(daysAgo: 3, now: now, calendar: calendar), title: "Older")
        ]

        let groups = MeetingBrowserLogic.dayGroups(meetings, now: now, calendar: calendar)

        #expect(groups.map(\.header) == [
            "Today",
            "Yesterday",
            olderStart.formatted(.dateTime.weekday(.wide).day().month(.wide))
        ])
        #expect(groups.map { $0.meetings.map(\.id) } == [[1, 2], [3], [4]])
    }

    @Test("day groups keep the oldest-first input order")
    func dayGroupsKeepOldestFirstOrder() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Self.utcCalendar()
        guard let olderDay = calendar.date(byAdding: .day, value: -2, to: now) else {
            Issue.record("Expected a day two days before now")
            return
        }
        let olderStart = calendar.startOfDay(for: olderDay)
        let meetings = [
            makeMeeting(id: 1, rawDate: Self.isoDate(daysAgo: 2, now: now, calendar: calendar), title: "Older"),
            makeMeeting(id: 2, rawDate: Self.isoDate(daysAgo: 1, now: now, calendar: calendar), title: "Yesterday"),
            makeMeeting(id: 3, rawDate: Self.isoDate(daysAgo: 0, now: now, calendar: calendar), title: "Today")
        ]

        let groups = MeetingBrowserLogic.dayGroups(meetings, now: now, calendar: calendar)

        #expect(groups.map(\.header) == [
            olderStart.formatted(.dateTime.weekday(.wide).day().month(.wide)),
            "Yesterday",
            "Today"
        ])
        #expect(groups.map { $0.meetings.map(\.id) } == [[1], [2], [3]])
    }

    @Test("unparseable start times group under distant past at their input position")
    func dayGroupsKeepUnparseableDatesInInputOrder() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Self.utcCalendar()
        let meetings = [
            makeMeeting(id: 1, rawDate: Self.isoDate(daysAgo: 0, now: now, calendar: calendar), title: "Today"),
            makeMeeting(id: 2, rawDate: Self.isoDate(daysAgo: 1, now: now, calendar: calendar), title: "Yesterday"),
            makeMeeting(id: 3, rawDate: "not-a-date", title: "Invalid")
        ]

        let groups = MeetingBrowserLogic.dayGroups(meetings, now: now, calendar: calendar)

        #expect(groups.count == 3)
        #expect(groups.last?.id == calendar.startOfDay(for: Date.distantPast))
        #expect(groups.last?.meetings.map(\.id) == [3])
    }

    private static func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    private func makeFollowUpMeeting(
        id: Int64,
        rawDate: String,
        title: String,
        followUpToID: Int64?
    ) -> MeetingRecord {
        MeetingRecord(
            id: id,
            title: title,
            startTime: rawDate,
            durationSeconds: 1800,
            rawTranscript: "Transcript",
            formattedNotes: "## Summary",
            wordCount: 42,
            folderID: nil,
            selectedTemplateID: MeetingTemplates.autoID,
            selectedTemplateName: "Auto",
            selectedTemplateKind: .auto,
            selectedTemplatePrompt: "",
            followUpToID: followUpToID
        )
    }

    private static func isoDate(daysAgo: Int, now: Date, calendar: Calendar) -> String {
        let date = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }

    private func makeMeeting(id: Int64, daysAgo: Int, title: String) -> MeetingRecord {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let calendar = Calendar(identifier: .gregorian)
        return makeMeeting(
            id: id,
            rawDate: Self.isoDate(daysAgo: daysAgo, now: now, calendar: calendar),
            title: title
        )
    }

    private func makeMeeting(id: Int64, rawDate: String, title: String) -> MeetingRecord {
        MeetingRecord(
            id: id,
            title: title,
            startTime: rawDate,
            durationSeconds: 1800,
            rawTranscript: "Transcript",
            formattedNotes: "## Summary",
            wordCount: 42,
            folderID: nil,
            calendarEventID: nil,
            micAudioPath: nil,
            systemAudioPath: nil,
            selectedTemplateID: MeetingTemplates.autoID,
            selectedTemplateName: "Auto",
            selectedTemplateKind: .auto,
            selectedTemplatePrompt: ""
        )
    }

    @Test("an empty list names its cause: the search first, then the filters, then the place")
    func emptyStateNamesItsCause() {
        func cause(_ query: String = "", _ location: MeetingsFolderLocation = .all, scope: String = "All meetings",
                   filters: Bool = false) -> MeetingsEmptyCause {
            .resolve(query: query, location: location, scope: scope, hasFilters: filters)
        }
        let search = cause(" launch ", .folder(4), scope: "Workshops", filters: true)
        #expect(search.title == "No matches for “launch”")
        #expect(search.detail == "Searched in Workshops.")
        #expect(search.actions == [.clearSearch, .searchAll, .clearFilters])
        #expect(cause("launch").actions == [.clearSearch])
        #expect(cause("launch", .unfiled).actions == [.clearSearch, .searchAll])
        #expect(cause(String(repeating: "a", count: 60)).title.count < 60)

        #expect(cause(filters: true).title == "No meetings match these filters")
        #expect(cause(filters: true).actions == [.clearFilters])
        // One source filter alone is named, so the page says why nothing shows.
        let phone = MeetingsEmptyCause.resolve(query: "", location: .all, scope: "All meetings", hasFilters: true, onlySource: .fromIPhone)
        #expect(phone.title == "No meetings from iPhone")
        #expect(phone.actions == [.clearFilters])
        #expect(cause("", .folder(4)).detail == "Drag a meeting here or start one in this folder.")
        #expect(cause("", .folder(4)).actions == [.create])
        #expect(cause("", .unfiled).title == "Everything is filed")
        #expect(cause("", .unfiled).actions.isEmpty)
        #expect(cause().title == "No meetings yet")
        #expect(cause().actions == [.create])
    }

    @Test("time until start counts minutes under an hour")
    func timeUntilLabelCountsMinutes() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)

        func label(startingIn minutes: Double) -> String? {
            let start = now.addingTimeInterval(minutes * 60)
            return MeetingBrowserLogic.timeUntilLabel(start: start, end: start.addingTimeInterval(1_800), now: now)
        }

        #expect(label(startingIn: 1) == "in 1 min")
        #expect(label(startingIn: 12) == "in 12 min")
        #expect(label(startingIn: 59) == "in 59 min")
    }

    @Test("time until start switches to hours at sixty minutes and stops after twelve")
    func timeUntilLabelCountsHours() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)

        func label(startingIn minutes: Double) -> String? {
            let start = now.addingTimeInterval(minutes * 60)
            return MeetingBrowserLogic.timeUntilLabel(start: start, end: start.addingTimeInterval(1_800), now: now)
        }

        #expect(label(startingIn: 60) == "in 1 h")
        #expect(label(startingIn: 65) == "in 1 h 5 min")
        #expect(label(startingIn: 719) == "in 11 h 59 min")
        #expect(label(startingIn: 720) == "in 12 h")
        #expect(label(startingIn: 721) == nil)
    }

    @Test("time until start rounds a partial minute up to the next hour")
    func timeUntilLabelRoundsPartialMinuteUp() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let start = now.addingTimeInterval(59.5 * 60)

        let label = MeetingBrowserLogic.timeUntilLabel(start: start, end: start.addingTimeInterval(1_800), now: now)

        #expect(label == "in 1 h")
    }

    @Test("time until start reports now from the start instant until the end")
    func timeUntilLabelReportsNowWhileRunning() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)

        #expect(MeetingBrowserLogic.timeUntilLabel(start: now, end: now.addingTimeInterval(1_800), now: now) == "now")

        let runningSince = now.addingTimeInterval(-10 * 60)
        #expect(
            MeetingBrowserLogic.timeUntilLabel(start: runningSince, end: runningSince.addingTimeInterval(1_800), now: now) == "now"
        )
    }

    @Test("time until start says nothing once the event has ended")
    func timeUntilLabelSilentAfterEnd() {
        let now = Date(timeIntervalSince1970: 1_710_000_000)
        let endedStart = now.addingTimeInterval(-60 * 60)
        let endedEnd = endedStart.addingTimeInterval(1_800)

        #expect(MeetingBrowserLogic.timeUntilLabel(start: endedStart, end: endedEnd, now: now) == nil)

        #expect(MeetingBrowserLogic.timeUntilLabel(start: now, end: now, now: now) == nil)
    }
}

/// The right click menu of a folder is one list for the sidebar and the Meetings page.
@MainActor
struct FolderMenuTests {
    private static func folder(_ id: Int64, _ name: String, parent: Int64? = nil) -> MeetingFolder {
        MeetingFolder(id: id, name: name, parentID: parent, createdAt: "")
    }

    private static let folders = [
        folder(1, "Client projects"), folder(2, "Workshops", parent: 1),
        folder(3, "Autumn", parent: 2), folder(4, "Hiring"),
    ]

    @Test func aFolderCannotMoveIntoItselfOrBelowItself() {
        let destinations = FolderMenu.destinations(for: Self.folders[0], in: Self.folders)
        #expect(destinations.map(\.folderID) == [4])
        // The present parent is left out and the top level is offered to a nested folder.
        #expect(FolderMenu.destinations(for: Self.folders[1], in: Self.folders).map(\.folderID) == [nil, 4])
    }

    @Test func theMenuListsItsRowsInOneOrderWithDeleteLast() {
        var moved: [Int64?] = []
        let commands = FolderMenu.Commands(open: {}, createBeside: {}, createInside: {}, rename: {},
                                           move: { moved.append($0) }, reorder: { _ in }, delete: {})
        let sections = FolderMenu.sections(for: Self.folders[1], in: Self.folders, commands: commands)
        #expect(sections.flatMap(\.actions).map(\.title) == [
            "Open folder", "New folder", "New subfolder", "Rename", "Move folder", "Move up", "Move down",
            "Delete folder…",
        ])
        sections.flatMap(\.actions).first { $0.title == "Move folder" }?.children?.first?.actions.first?.perform()
        #expect(moved == [nil])
    }
}
