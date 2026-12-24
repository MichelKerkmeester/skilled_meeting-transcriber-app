// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model Controller Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation
import SQLite3
import Testing
import TranscriberCore
import os
@testable import TranscriberApp

/// Notes what the automatic export was asked to write.
private final class RecordingExporter: MeetingMarkdownAutoExporting {
    private(set) var transcripts: [String] = []
    private(set) var speakerNames: [[String: String]] = []
    func exportIfConfigured(meeting: MeetingRecord, config: AppConfig) {
        exportIfConfigured(meeting: meeting, config: config, speakerNames: [:])
    }
    func exportIfConfigured(meeting: MeetingRecord, config: AppConfig, speakerNames: [String: String]) {
        transcripts.append(meeting.rawTranscript)
        self.speakerNames.append(speakerNames)
    }
    func recordMeetingLookupFailure(meetingID: Int64, error: Error?) {}
}

@Suite("Meeting models in the app", .serialized)
@MainActor
struct MeetingModelControllerTests {
    private struct Fixture {
        let controller: TranscriberController
        let store: DictationStore
        let directory: URL
    }

    private func fixture(connected: Bool = true, consent: Bool = true, stub: StubMistralHTTP = StubMistralHTTP([]),
                         exporter: MeetingMarkdownAutoExporting = MeetingMarkdownAutoExporter()) throws -> Fixture {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("meeting-models-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let configStore = makeTestConfigStore(supportDirectory: directory)
        var config = AppConfig()
        config.mistralAPIKey = connected ? mistralTestKey : ""
        config.mistralAudioConsent = consent
        config.meetingSummaryBackend = MeetingSummaryBackendOption.customLLM.backend
        config.customLLMURL = ""
        config.customLLMModel = ""
        config.meetingSummaryRetryCount = 0
        configStore.save(config)
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store, configStore: configStore, meetingMarkdownAutoExporter: exporter,
            downloadedBackendOptions: { [.parakeetMultilingual] }
        )
        controller.meetingModels.makesVoicePrints = false
        controller.meetingModels.makeClient = { MistralTranscriptionClient(apiKey: $0, transport: stub, sleep: { _ in }) }
        return Fixture(controller: controller, store: store, directory: directory)
    }

    private func insertMeeting(_ fixture: Fixture, recording: URL?, transcript: String = "Live words") throws -> Int64 {
        try fixture.store.insertMeeting(
            title: "Synthetic", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
            rawTranscript: transcript, formattedNotes: "", micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: recording?.path
        )
    }

    private func occurrence(week: Int) -> CalendarOccurrenceReference {
        .init(provider: .eventKit, calendarID: "calendar", eventID: "series", seriesID: "series",
              originalStartTime: Date(timeIntervalSince1970: 2_000_000_000 + Double(week) * 604_800))
    }

    private let answer = #"{"model":"m","text":" Hosted words.","segments":[{"text":" Hosted words.","start":0,"end":1,"speaker_id":"speaker_1"}]}"#

    // MARK: CONNECTION
    @Test("Test connection reports the answer, and Remove takes every hosted default with it")
    func connection() async throws {
        let stub = StubMistralHTTP([StubMistralHTTP.status(200, body: #"{"data":[]}"#), StubMistralHTTP.status(401)])
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.testMistralConnection()
        #expect(c.appState.meetingModels.connection == .testing)
        #expect(await eventually { c.appState.meetingModels.connection == .connected })
        c.testMistralConnection()
        #expect(await eventually { c.appState.meetingModels.connection == .failed(MistralTranscriptionError.refusedKey.localizedDescription) })

        c.setDefaultFinalModel(.mistral)
        c.setDefaultLiveModel(.backend(.mistralRealtime))
        #expect(c.defaultFinalModel == .mistral)
        c.removeMistralConnection()
        #expect(c.config.mistralAPIKey.isEmpty && !c.config.mistralAudioConsent)
        // Live text goes to whatever this Mac has, so only the hosted model must be gone.
        #expect(!c.defaultFinalModel.isHosted && !c.config.defaultMeetingLiveModel.isHosted)
        #expect(c.appState.meetingModels.connection == .idle)
        #expect(c.mistralAvailability == .notConnected)
    }

    // MARK: CONSENT
    @Test("a hosted setting waits for the yes, once for all three uses")
    func consent() async throws {
        let f = try fixture(consent: false)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let row = try #require(c.settingsDefinitions().first { $0.id == "meeting_model" })
        try await row.apply(MeetingFinalModel.mistralID)
        #expect(c.appState.meetingModels.consentSettingID == "meeting_model")
        #expect(!c.defaultFinalModel.isHosted, "nothing changes before the yes")
        c.confirmHostedSetting()
        #expect(c.defaultFinalModel == .mistral && c.config.mistralAudioConsent)
        #expect(c.appState.meetingModels.consentSettingID == nil)
        let dictation = try #require(c.settingsDefinitions().first { $0.id == "dictation_provider" })
        try await dictation.apply(DictationProvider.mistral.rawValue)
        #expect(c.selectedDictationProvider == .mistral && c.appState.meetingModels.consentSettingID == nil)
    }

    // MARK: DEFAULT AND STORED CHOICES
    @Test("changing the default leaves a stored choice and a past meeting alone")
    func defaultLeavesChoices() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let past = try insertMeeting(f, recording: nil)
        c.recordTranscriptModel(meetingID: past, model: "whisper:small")
        let occurrence = occurrence(week: 1)
        let target = MeetingModelChoiceTarget.event(key: CalendarAnswers.key(occurrence), end: Date().addingTimeInterval(600))
        c.meetingModelMenu(for: target).onLive(.off)
        c.meetingModelMenu(for: target).onFinal(.mistral)
        #expect(c.meetingModelMenu(for: target).hasOwnChoice)
        let stored = c.config.meetingModelChoices.choice(for: target)
        c.meetingModelMenu(for: target).onMakeDefault()
        #expect(c.defaultFinalModel == .mistral)
        c.setDefaultFinalModel(.local(.parakeetMultilingual))
        #expect(c.config.meetingModelChoices.choice(for: target) == stored)
        #expect(try f.store.meeting(id: past)?.transcriptionModel == "whisper:small")
        #expect(c.beginMeetingModels(occurrence: occurrence, eventID: "series").final == .mistral)
        // The occurrences of a series share the event id, so today must not take next week's pick.
        #expect(c.beginMeetingModels(occurrence: self.occurrence(week: 0), eventID: "series").final == .local(.parakeetMultilingual))
        c.meetingModelMenu(for: target).onUseDefault()
        #expect(!c.meetingModelMenu(for: target).hasOwnChoice)
    }

    @Test("Privacy mode keeps a hosted choice from starting and says so")
    func privacyMode() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.setDefaultFinalModel(.mistral)
        c.appState.privateMode = true
        let resolution = c.beginMeetingModels(occurrence: nil, eventID: nil)
        #expect(!resolution.final.isHosted)
        #expect(resolution.note?.contains(MeetingFinalModel.mistral.label) == true)
        #expect(c.config.mistralRealtimeConfiguration != nil)
        #expect(!c.hostedDictationModelVisibility.shows(.mistral))
    }

    @Test("Make this the default takes a hosted default back when the live model also writes the final text")
    func makeDefaultClearsHosted() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.setDefaultFinalModel(.mistral)
        let nemotron = MeetingModelChoice(finalID: MeetingFinalModel.local(.nemotron35Multilingual).id,
                                          liveID: MeetingLiveCaptionBackend.nemotron35.rawValue)
        c.storeMeetingModelChoice(nemotron, for: .nextMeeting)
        c.meetingModelMenu(for: .nextMeeting).onMakeDefault()
        #expect(!c.defaultFinalModel.isHosted && c.config.defaultMeetingLiveModel == .backend(.nemotron35))
    }

    @Test("Remove also takes stored picks, and nothing is sent before the question is answered again")
    func removeForgetsStoredPicks() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let event = MeetingModelChoiceTarget.event(key: CalendarAnswers.key(occurrence(week: 0)), end: Date().addingTimeInterval(600))
        c.storeMeetingModelChoice(.init(finalID: MeetingFinalModel.mistralID), for: event)
        c.storeMeetingModelChoice(.init(finalID: MeetingFinalModel.mistralID), for: .nextMeeting)
        c.removeMistralConnection()
        #expect(c.config.meetingModelChoices.entries.isEmpty)
        c.setMistralAPIKey(mistralTestKey)
        // A pick that came back another way, such as an edited settings file, still has no yes.
        c.storeMeetingModelChoice(.init(finalID: MeetingFinalModel.mistralID), for: event)
        let resolution = c.beginMeetingModels(occurrence: occurrence(week: 0), eventID: "series")
        #expect(!resolution.final.isHosted && resolution.note != nil)
        #expect(c.mistralAvailability == .ready && c.mistralPermission == .blocked(MistralAccess.consentReason))
        #expect(throws: (any Error).self) {
            _ = try c.hostedTranscriber(for: .mistral, recording: f.directory, snapshot: c.config, diarizeMicrophone: false)
        }
    }

    @Test("the choice for the next meeting survives a failed start, and a resumed meeting keeps its own")
    func nextAndResumedChoice() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.setDefaultFinalModel(.mistral)
        let local = MeetingFinalModel.local(.parakeetMultilingual)
        c.storeMeetingModelChoice(.init(finalID: local.id), for: .nextMeeting)
        #expect(c.beginMeetingModels(occurrence: nil, eventID: nil).final == local)
        #expect(c.beginMeetingModels(occurrence: nil, eventID: nil).final == local, "the first try never recorded")
        c.commitMeetingModels(meetingID: 5)
        #expect(c.config.meetingModelChoices.choice(for: .nextMeeting) == nil)
        #expect(c.beginMeetingModels(occurrence: nil, eventID: nil).final == .mistral)

        #expect(c.beginMeetingModels(occurrence: nil, eventID: nil, resuming: 5).final == local, "resumed with its own pick")
        c.storeMeetingModelChoice(.init(liveID: "off"), for: .nextMeeting)
        #expect(c.beginMeetingModels(occurrence: nil, eventID: nil, resuming: 6).final == .mistral)
        c.commitMeetingModels(meetingID: 6)
        #expect(c.config.meetingModelChoices.choice(for: .nextMeeting)?.liveID == "off", "a resumed meeting is not the next one")
    }

    // MARK: SETTINGS ROWS
    @Test("a Mistral row in Settings says that it sends audio and offers the step that is missing")
    func settingsRows() throws {
        let f = try fixture(connected: false)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        for (id, value) in [("dictation_provider", DictationProvider.mistral.rawValue), ("meeting_model", MeetingFinalModel.mistralID),
                            ("live_transcript", MeetingLiveCaptionBackend.mistralRealtime.rawValue)] {
            let row = try #require(c.settingsDefinitions().first { $0.id == id })
            let missing = try #require(row.choiceHint(value))
            #expect(missing.detail?.contains(MistralSettingsCopy.sendsAudio) == true && missing.fixTitle == "Connect" && missing.fix != nil)
        }
        c.setMistralAPIKey(mistralTestKey)
        let ready = try #require(c.settingsDefinitions().first { $0.id == "meeting_model" })
        #expect(ready.choiceHint(MeetingFinalModel.mistralID)?.detail == MistralSettingsCopy.sendsAudio)
        #expect(ready.choiceHint(MeetingFinalModel.mistralID)?.fix == nil)
        #expect(ready.choiceHint(MeetingFinalModel.id(for: .whisperSmall))?.fixTitle == "Download")

        // Names stay whole beside a Download, so what a model writes stands under its name.
        let live = try #require(c.settingsDefinitions().first { $0.id == "live_transcript" })
        let choices = live.snapshot(config: c.config, source: .manualUI).choices
        #expect(choices.map(\.label) == ["Off"] + MeetingLiveCaptionBackend.allCases.map { MeetingLiveModel.backend($0).label })
        for backend in MeetingLiveCaptionBackend.allCases where !backend.isHosted {
            #expect(live.choiceHint(backend.rawValue)?.detail?.hasPrefix(backend.settingsRole) == true)
        }
    }

    // Fails when a missing model reads as a sentence about Models with no button, or when a row
    // offers Review access for a reason that no grant lifts.
    @Test("a missing model is one reason and one Download; only a missing grant offers Review access")
    func missingModelRow() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let definitions = c.settingsDefinitions()
        var config = c.config
        config.meetingFinalHostedModel = ""
        config.meetingTranscriptionBackend = BackendOption.whisperSmall.backend
        config.meetingTranscriptionModel = BackendOption.whisperSmall.model
        let model = try #require(definitions.first { $0.id == "meeting_model" })
        let missing = try #require(TranscriberSettingControl.availability(for: model, config: config))
        #expect(missing.reason == SettingAvailabilityReason.notDownloaded)
        #expect(missing.recoveryTitle == MistralSettingsCopy.downloadTitle && missing.recovery != nil)

        #expect(!c.config.enableScreenContext)
        let ocr = try #require(definitions.first { $0.id == "ocr_context" })
        let blocked = try #require(TranscriberSettingControl.availability(for: ocr, config: c.config))
        #expect(blocked.reason == SettingAvailabilityReason.appContextFirst)
        #expect(blocked.recoveryTitle == nil && blocked.recovery == nil)
    }

    // MARK: FINAL PASS
    @Test("the hosted final pass replaces the live text, names its model and drops the kept recording")
    func hostedPass() async throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let recording = try MistralTestAudio.write(levels: [0, 0.3], in: f.directory)
        let id = try insertMeeting(f, recording: nil)
        f.controller.startFinalPass(.init(model: .mistral, isRequired: true, temporaryRecording: recording),
                                    meetingID: id, awaitingRetentionDecision: false)
        #expect(await eventually { (try? f.store.meeting(id: id)?.transcriptionModel) == MeetingFinalModel.mistralID })
        let meeting = try #require(try f.store.meeting(id: id))
        #expect(meeting.rawTranscript.contains("Hosted words."))
        #expect(meeting.rawTranscript.contains("Speaker 1"))
        #expect(await eventually { !FileManager.default.fileExists(atPath: recording.path) })
        #expect(stub.sent.count == 1, "the silent microphone side is not sent")
        #expect(f.controller.appState.meetingModels.retryModelIDs.isEmpty)
    }

    // Fails when the pass leaves 00:00:00 in the text and drops the pauses, so no line plays or splits right.
    @Test("a pass writes clock times and keeps the pauses, an import and a resumed meeting count from zero")
    func passWritesTheClock() async throws {
        for (kind, stamp) in [("single", "[14:00:00]"), ("resumed", "[00:00:00]"), ("import", "[00:00:00]")] {
            let stub = StubMistralHTTP(json: answer)
            let f = try fixture(stub: stub)
            defer { try? FileManager.default.removeItem(at: f.directory) }
            let start = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 4, hour: 14))!
            let id = try f.store.insertMeeting(
                title: "Synthetic", calendarEventID: nil, startTime: start, endTime: start.addingTimeInterval(120),
                rawTranscript: "Live words", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil,
                source: kind == "import" ? .audioImport : .meeting
            )
            if kind == "resumed" { try f.store.addSessionRecording(meetingID: id, path: "/fixture/first.m4a") }
            let paused = MeetingPausedSession(start: start, end: start.addingTimeInterval(120), pauses: [.init(at: 40, seconds: 30)])
            if kind == "single" { try f.store.addMeetingPauses(id: id, session: paused) }
            let recording = try MistralTestAudio.write(levels: [0, 0.3], in: f.directory)
            f.controller.startFinalPass(.init(model: .mistral, isRequired: true, temporaryRecording: recording),
                                        meetingID: id, awaitingRetentionDecision: false)
            #expect(await eventually { (try? f.store.meeting(id: id)?.transcriptionModel) == MeetingFinalModel.mistralID })
            let meeting = try #require(try f.store.meeting(id: id))
            // A resumed meeting keeps the text of its earlier session. The pass covers the new session alone,
            // which counts from zero after the resume line.
            let passed = try #require(TranscriptTimeBase.sessions(of: meeting.rawTranscript).last)
            #expect(passed.hasPrefix(stamp), "\(kind): \(meeting.rawTranscript)")
            if kind == "resumed" { #expect(meeting.rawTranscript.hasPrefix("Live words"), "\(meeting.rawTranscript)") }
            #expect(meeting.pauses == (kind == "single" ? MeetingPauses(sessions: [paused]) : MeetingPauses()))
        }
    }

    @Test("a refused payment is asked once, keeps the live text and offers Retry")
    func failureAndRetry() async throws {
        let stub = StubMistralHTTP([StubMistralHTTP.status(402), .success(.init(status: 200, body: Data(answer.utf8)))])
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let recording = try MistralTestAudio.write(levels: [0, 0.3], in: f.directory)
        let id = try insertMeeting(f, recording: nil)
        let c = f.controller
        c.startFinalPass(.init(model: .mistral, isRequired: true, temporaryRecording: recording), meetingID: id, awaitingRetentionDecision: false)
        #expect(await eventually { c.appState.meetingModels.retryModelIDs[id] == MeetingFinalModel.mistralID })
        #expect(stub.sent.count == 1)
        #expect(try f.store.meeting(id: id)?.rawTranscript == "Live words")
        let message = c.appState.meetingRetranscriptions[id]?.message ?? ""
        #expect(message.contains("payment"), "the strip says: \(message)")
        #expect(FileManager.default.fileExists(atPath: recording.path), "Retry still needs it")
        #expect(await eventually { c.canRetranscribeMeeting(c.meeting(id: id)!) })
        c.retryFinalPass(meetingID: id)
        #expect(await eventually { (try? f.store.meeting(id: id)?.transcriptionModel) == MeetingFinalModel.mistralID })
        #expect(await eventually { !FileManager.default.fileExists(atPath: recording.path) })
    }

    // Fails when a pass reads a recording that lost a part: its text would replace the whole
    // transcript, and nothing else holds the rest.
    @Test("a pass over an incomplete recording never starts, for a saved and for a temporary one",
          arguments: [true, false], [true, false])
    func incompleteRecordingKeepsLiveText(isRequired: Bool, isSaved: Bool) throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recording = try MistralTestAudio.write(levels: [0.3], in: f.directory)
        let id = try insertMeeting(f, recording: isSaved ? recording : nil)
        c.startFinalPass(.init(model: .mistral, isRequired: isRequired, recordingIsIncomplete: true,
                               temporaryRecording: isSaved ? nil : recording),
                         meetingID: id, awaitingRetentionDecision: false)
        // Without a saved recording an automatic pass was never due, so there is nothing to say.
        let isDue = isRequired || isSaved
        #expect(c.appState.meetingRetranscriptions[id]?.message == (isDue ? MeetingModelCopy.incompleteRecording(.mistral) : nil))
        #expect(c.appState.meetingRetranscriptions[id]?.isRunning != true)
        #expect(c.appState.meetingModels.retryModelIDs.isEmpty, "a second try reads the same recording")
        #expect(c.meetingModels.waitingPasses.isEmpty && c.meetingModels.lastPasses.isEmpty && stub.sent.isEmpty)
        #expect(try f.store.meeting(id: id)?.rawTranscript == "Live words")
        #expect(FileManager.default.fileExists(atPath: recording.path) == isSaved)
        c.dismissFinalPass(meetingID: id)
        #expect(c.appState.meetingRetranscriptions[id] == nil)
    }

    @Test("a recording that broke off while the meeting went on reaches the final pass as incomplete")
    func brokenRecordingAtStop() async throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        await c.transcriptionCoordinator.testingInstallASR(prepare: { _ in }, infer: { _, _ in
            .init(text: "Synthetic speech.", segments: [])
        })
        let id = try insertMeeting(f, recording: nil, transcript: "")
        try #require(id == 1, "the test hook installs the session for this meeting")
        var config = c.config
        config.enableLiveStreamingPartials = false
        config.enableScreenContext = false
        let system = ContractSystemAudio()
        let session = MeetingSession(title: "Synthetic", calendarEventID: nil, backend: .parakeetMultilingual,
            runtime: RuntimePaths(repoRoot: f.directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            config: config, templateSnapshot: .init(id: "test", name: "test", kind: .custom, prompt: ""),
            transcriptionCoordinator: c.transcriptionCoordinator,
            meetingMicRecorder: RouteAwareMeetingMicRecorder(systemDefaultRecorder:
                StreamingMeetingMicRecorderAdapter(recorder: ContractProducer(useQueue: false), kind: .systemDefaultStreaming)),
            systemAudioCapture: system, aec: MeetingNeuralAec(preloadedProcessor: ContractAecProcessor()))
        // The header and two blocks fit, then the disk is full. The chunk of one side takes the same
        // 1600 samples in half the bytes, and it does not count here.
        let writes = OSAllocatedUnfairLock(initialState: 0)
        session.recordingWrite = { handle, data in
            guard data.count == WavWriter.headerSize || data.count == 3200 || writes.withLock({ $0 += 1; return $0 <= 2 }) else {
                throw CocoaError(.fileWriteOutOfSpace)
            }
            try handle.write(contentsOf: data)
        }
        try await session.testingStartCapture()
        // Above five seconds the recording writes the side that is there.
        for _ in 0..<60 { system.onPCMSamples?([Int16](repeating: 9, count: 1600)) }
        session.testingPipelineBarrier()
        #expect(writes.withLock { $0 } == 3, "it takes nothing more after the first error")
        _ = installDictation(on: c, meeting: session)
        c.appState.meetingModels.active = .init(meetingID: id, final: .mistral, live: .off)

        c.stopMeetingRecording()
        #expect(await eventually { c.appState.meetingRetranscriptions[id]?.message == MeetingModelCopy.incompleteRecording(.mistral) })
        #expect(try f.store.meeting(id: id)?.rawTranscript.contains("Synthetic speech.") == true)
        #expect(stub.sent.isEmpty && c.meetingModels.lastPasses.isEmpty)
    }

    @Test("Re-transcribe warns when the recording is shorter than the meeting")
    func shortRecordingWarning() throws {
        #expect(MeetingModelCopy.shortRecording(3_600, meeting: 3_610) == nil)
        #expect(MeetingModelCopy.shortRecording(0, meeting: 3_600) == nil)
        let warning = try #require(MeetingModelCopy.shortRecording(1_200, meeting: 3_600))
        #expect(warning.contains("20:00") && warning.contains("1:00:00"))
        // An older meeting of an hour with twenty minutes of pause has a complete recording. The line
        // may not state a loss as a fact there.
        let paused = try #require(MeetingModelCopy.shortRecording(2_400, meeting: 3_600))
        #expect(paused == "The recording is 40:00 long and the meeting 1:00:00. "
            + "Unless the difference is paused time, text from the part without a recording will be lost.")

        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        // The meeting lasted a minute and this recording a few seconds.
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        #expect(f.controller.retranscriptionWarning(for: try #require(f.controller.meeting(id: id))) != nil)
        let without = try insertMeeting(f, recording: nil)
        #expect(f.controller.retranscriptionWarning(for: try #require(f.controller.meeting(id: without))) == nil)
    }

    @Test("an edit made while the pass waits is kept, and nothing is sent")
    func editWhileWaiting() async throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recording = try MistralTestAudio.write(levels: [0.3], in: f.directory)
        let id = try insertMeeting(f, recording: nil)
        c.appState.activeAudioImportCount = 1
        c.startFinalPass(.init(model: .mistral, isRequired: true, temporaryRecording: recording), meetingID: id, awaitingRetentionDecision: false)
        #expect(c.meetingModels.waitingPasses[id] != nil)
        c.updateMeetingTranscript(id: id, transcript: "Corrected words")
        c.appState.activeAudioImportCount = 0
        c.runWaitingFinalPasses()
        #expect(c.meetingModels.waitingPasses.isEmpty && stub.sent.isEmpty)
        #expect(try f.store.meeting(id: id)?.rawTranscript == "Corrected words")
        #expect(c.appState.meetingRetranscriptions[id]?.message == MeetingRetranscriptionError.editedDuringPass.localizedDescription)
        #expect(c.appState.meetingModels.retryModelIDs.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: recording.path))
    }

    @Test("an edit during the pass or before Retry is kept, and no Retry offers to replace it")
    func editDuringPass() async throws {
        let stub = StubMistralHTTP([StubMistralHTTP.status(402), .success(.init(status: 200, body: Data(answer.utf8)))])
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        let other = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        let message = MeetingRetranscriptionError.editedDuringPass.localizedDescription

        c.startFinalPass(.init(model: .mistral, isRequired: true), meetingID: id, awaitingRetentionDecision: false)
        #expect(await eventually { c.appState.meetingModels.retryModelIDs[id] != nil && c.canRetranscribeMeeting(c.meeting(id: id)!) })
        c.updateMeetingTranscript(id: id, transcript: "Corrected words")
        c.retryFinalPass(meetingID: id)
        #expect(stub.sent.count == 1 && c.appState.meetingRetranscriptions[id]?.message == message)

        stub.whileSending = { await MainActor.run { c.updateMeetingTranscript(id: other, transcript: "Corrected too") } }
        c.startFinalPass(.init(model: .mistral, isRequired: true), meetingID: other, awaitingRetentionDecision: false)
        #expect(await eventually { c.appState.meetingRetranscriptions[other]?.message == message })
        #expect(try f.store.meeting(id: other)?.rawTranscript == "Corrected too")
        #expect(c.appState.meetingModels.retryModelIDs.isEmpty)
        #expect(try f.store.meeting(id: id)?.rawTranscript == "Corrected words")
    }

    // Fails when Done writes its draft over the joined text after a save that Resume refused.
    @Test("a correction refused during a resumed recording never replaces the new session and is offered")
    func correctionAcrossResume() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let id = try insertMeeting(f, recording: nil)
        let edit = f.controller.beginTranscriptEdit(of: try #require(try f.store.meeting(id: id)))
        let prior = try f.store.prepareMeetingForResume(id: id)
        edit.typed = "Corrected words"
        #expect(f.controller.saveTranscriptEdit(edit) == .refused)
        #expect(try f.store.meeting(id: id)?.rawTranscript == prior)

        try f.store.updateMeetingStatus(id: id, status: .completed)
        let joined = MeetingResumePolicy.combinedResumeTranscript(prior: prior, new: "Second session")
        try f.store.updateMeetingTranscript(id: id, rawTranscript: joined)
        #expect(f.controller.saveTranscriptEdit(edit) == .superseded)
        #expect(try f.store.meeting(id: id)?.rawTranscript == joined)
        #expect(f.controller.appState.supersededMeetingEdits.map(\.text) == ["Corrected words"])
    }

    // MARK: AUTOMATIC PASS
    @Test("a finished meeting stays readable during the pass that runs by itself, and not during one the person starts",
          arguments: [true, false])
    func statusDuringPass(automatic: Bool) async throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        let release = AsyncStream<Void>.makeStream()
        stub.whileSending = { for await _ in release.stream { break } }
        if automatic {
            c.startFinalPass(.init(model: .mistral, isRequired: false), meetingID: id, awaitingRetentionDecision: false)
        } else {
            c.retranscribe(meeting: try #require(c.meeting(id: id)), model: .mistral)
        }
        #expect(await eventually { stub.sent.count == 1 })
        #expect(try f.store.meeting(id: id)?.status == (automatic ? .completed : .processing))
        #expect(c.appState.meetingRetranscriptions[id]?.isRunning == true, "the status row still shows the progress")
        // The page is open again, so everything that relied on the stored status asks for the task.
        let meeting = try #require(c.meeting(id: id))
        #expect(!c.canDeleteMeeting(meeting) && !c.canRetranscribeMeeting(meeting) && !c.canResumeFinishedMeeting(meeting))
        // A pass the person started ends with a notification on the screen, so the test cancels it.
        if !automatic { c.cancelMeetingRetranscription(id: id) }
        release.continuation.finish()
        #expect(await eventually { c.appState.meetingRetranscriptions[id]?.phase == (automatic ? .completed : .cancelled) })
        #expect(try f.store.meeting(id: id)?.status == .completed)
        #expect(try f.store.meeting(id: id)?.rawTranscript.contains("Hosted words.") == automatic)
    }

    // MARK: RESUMED MEETINGS
    @Test("no pass runs over the recording of an earlier session when the resumed one saved none", arguments: [true, false])
    func noPassOverAnEarlierSession(required: Bool) throws {
        let stub = StubMistralHTTP([])
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        f.controller.startFinalPass(.init(model: .mistral, isRequired: required, priorTranscript: "First part", hasSavedRecording: false),
                                    meetingID: id, awaitingRetentionDecision: false)
        #expect(f.controller.appState.meetingRetranscriptions[id] == nil)
        #expect(try f.store.meeting(id: id)?.rawTranscript == "Live words")
    }

    /// A resumed meeting that kept the audio of both sessions. The first recording is stereo and the
    /// second mono, so the number of requests tells which one a pass sent.
    private func insertResumedMeeting(_ f: Fixture) throws -> (id: Int64, first: URL, second: URL) {
        let folder = f.directory.appendingPathComponent("meeting-recordings", isDirectory: true)
        let first = try MistralTestAudio.write(levels: [0.3, 0.3], in: folder)
        let second = try MistralTestAudio.write(levels: [0.3], in: folder)
        let id = try insertMeeting(f, recording: second, transcript: "First part\nLive words")
        try f.store.addSessionRecording(meetingID: id, path: first.path)
        f.controller.meetingModels.passAudioFolder = f.directory.appendingPathComponent("pass")
        return (id, first, second)
    }

    // Guards the words of a resumed session. "Don't Keep Audio" after a sleep stop puts the recording
    // of the earlier session back on the row, and the open pass wrote that session twice over this one.
    @Test("a pass that failed or waits when its audio is refused still writes its own session", arguments: [true, false])
    func refusedAudioStaysWithItsPass(failed: Bool) async throws {
        let ok = StubMistralHTTP.status(200, body: answer)
        let stub = StubMistralHTTP(failed ? [StubMistralHTTP.status(402), ok] : [ok])
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let (id, first, second) = try insertResumedMeeting(f)
        if !failed { c.appState.activeAudioImportCount = 1 }
        // The new lines of this session count from 00:00:00, so only the earlier session keeps its pauses.
        let earlier = MeetingPausedSession(start: Date(timeIntervalSince1970: 1_800_000_000), pauses: [.init(at: 60, seconds: 30)])
        for session in [earlier, .init(start: earlier.start + 7200, pauses: [.init(at: 5, seconds: 9)])] {
            try f.store.addMeetingPauses(id: id, session: session)
        }
        let priorPauses = MeetingPauses(sessions: [earlier])
        c.startFinalPass(.init(model: .mistral, isRequired: true, priorTranscript: "First part", priorPauses: priorPauses),
                         meetingID: id, awaitingRetentionDecision: true)
        if failed {
            #expect(await eventually { c.appState.meetingModels.retryModelIDs[id] != nil && c.canRetranscribeMeeting(c.meeting(id: id)!) })
        } else {
            #expect(c.meetingModels.waitingPasses[id] != nil)
        }

        let current = try #require(c.meeting(id: id))
        #expect(try c.removeRefusedMeetingRecording(of: current, at: second.path))
        #expect(!FileManager.default.fileExists(atPath: second.path))
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == first.path)
        let pass = try #require(c.meetingModels.waitingPasses[id] ?? c.meetingModels.lastPasses[id])
        let copy = try #require(pass.temporaryRecording)

        c.appState.activeAudioImportCount = 0
        if failed { c.retryFinalPass(meetingID: id) } else { c.runWaitingFinalPasses() }
        #expect(await eventually { (try? f.store.meeting(id: id)?.transcriptionModel) == MeetingFinalModel.mistralID })
        let transcript = try #require(try f.store.meeting(id: id)).rawTranscript
        #expect(transcript.contains("First part") && transcript.contains("Hosted words."))
        #expect(try f.store.meeting(id: id)?.pauses == priorPauses)
        #expect(stub.sent.count == (failed ? 2 : 1), "one request per try, so the stereo recording was not sent")
        #expect(await eventually { !FileManager.default.fileExists(atPath: copy.path) }, "the refused audio goes with its pass")
        #expect(FileManager.default.fileExists(atPath: first.path))
    }

    // Guards a meeting that was never resumed. The pass asked for the place of its private copy, found
    // none, and wrote the final text behind the live text as if it were a resumed part.
    @Test("a pass whose audio is refused replaces the live text of a meeting with one session", arguments: [true, false])
    func refusedAudioOfOneSession(failed: Bool) async throws {
        let ok = StubMistralHTTP.status(200, body: answer)
        let f = try fixture(stub: StubMistralHTTP(failed ? [StubMistralHTTP.status(402), ok] : [ok]))
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recording = try MistralTestAudio.write(
            levels: [0.3], in: f.directory.appendingPathComponent("meeting-recordings", isDirectory: true))
        let id = try insertMeeting(f, recording: recording)
        c.meetingModels.passAudioFolder = f.directory.appendingPathComponent("pass")
        if !failed { c.appState.activeAudioImportCount = 1 }
        c.startFinalPass(.init(model: .mistral, isRequired: true), meetingID: id, awaitingRetentionDecision: true)
        if failed {
            #expect(await eventually { c.appState.meetingModels.retryModelIDs[id] != nil && c.canRetranscribeMeeting(c.meeting(id: id)!) })
        } else {
            #expect(c.meetingModels.waitingPasses[id] != nil)
        }

        let current = try #require(c.meeting(id: id))
        #expect(try c.removeRefusedMeetingRecording(of: current, at: recording.path))
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == nil)
        c.appState.activeAudioImportCount = 0
        if failed { c.retryFinalPass(meetingID: id) } else { c.runWaitingFinalPasses() }
        #expect(await eventually { (try? f.store.meeting(id: id)?.transcriptionModel) == MeetingFinalModel.mistralID })
        let transcript = try #require(try f.store.meeting(id: id)).rawTranscript
        #expect(transcript.contains("Hosted words."))
        #expect(!transcript.contains("Live words") && !transcript.contains("— Resumed —"))
        #expect(try f.store.recordedSession(meetingID: id, path: recording.path, transcript: transcript) == .at(0))
    }

    enum PassEnd: CaseIterable { case done, failed, cancelled }

    // Guards the answer itself. "Don't Keep Audio" during the pass was dropped, because nothing took it
    // up when the pass ended, so the refused recording stayed on the meeting.
    @Test("audio refused while its pass runs goes when that pass ends", arguments: PassEnd.allCases)
    func refusedAudioOfARunningPass(end: PassEnd) async throws {
        let stub = StubMistralHTTP([end == .failed ? StubMistralHTTP.status(402) : StubMistralHTTP.status(200, body: answer)])
        let release = AsyncStream<Void>.makeStream()
        stub.whileSending = { for await _ in release.stream { break } }
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let (id, first, second) = try insertResumedMeeting(f)
        let current = try #require(try f.store.meeting(id: id))
        try c.preserveMeetingRecordingReference(meeting: current, path: second.path, pendingRetentionDecision: true)
        let reference = MeetingRecordingRecoveryReference.url(for: second)
        c.startFinalPass(.init(model: .mistral, isRequired: true, priorTranscript: "First part"),
                         meetingID: id, awaitingRetentionDecision: true)
        #expect(await eventually { stub.sent.count == 1 })

        #expect(try !c.removeRefusedMeetingRecording(of: current, at: second.path), "the pass still reads it")
        let answered = Task { await c.settleMeetingRecordingDecision(id: id, path: second.path, keep: false) }
        await Task.yield()
        #expect(FileManager.default.fileExists(atPath: second.path) && FileManager.default.fileExists(atPath: reference.path))
        if end == .cancelled { c.cancelMeetingRetranscription(id: id) }
        release.continuation.finish()
        await answered.value

        #expect(!FileManager.default.fileExists(atPath: second.path) && !FileManager.default.fileExists(atPath: reference.path))
        #expect(FileManager.default.fileExists(atPath: first.path))
        let meeting = try #require(try f.store.meeting(id: id))
        #expect(meeting.savedRecordingPath == first.path)
        #expect(meeting.rawTranscript.contains("Hosted words.") == (end == .done))
        // Retry still needs the words of this session, so a pass that did not finish has its own copy.
        let copy = c.meetingModels.lastPasses[id]?.temporaryRecording
        #expect((copy != nil) == (end != .done))
        if let copy { #expect(FileManager.default.fileExists(atPath: copy.path)) }
    }

    // Guards the same answer when the meeting was resumed first. The row then names the newer recording,
    // and that one must stay.
    @Test("audio refused while its meeting records again goes when that session is saved")
    func refusedAudioOfAResumedMeeting() async throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let first = f.directory.appendingPathComponent("first.wav")
        let second = f.directory.appendingPathComponent("second.wav")
        for file in [first, second] { try Data("audio".utf8).write(to: file) }
        let id = try insertMeeting(f, recording: first)
        _ = try f.store.prepareMeetingForResume(id: id)
        let recording = try #require(try f.store.meeting(id: id))
        #expect(try !c.removeRefusedMeetingRecording(of: recording, at: first.path))
        let answered = Task { await c.settleMeetingRecordingDecision(id: id, path: first.path, keep: false) }
        await Task.yield()
        #expect(FileManager.default.fileExists(atPath: first.path))

        try f.store.completeLiveMeeting(
            id: id, title: "Synthetic", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
            rawTranscript: "First part and second part", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: second.path
        )
        #expect(try f.store.sessionRecordings(meetingID: id) == [first.path])
        await answered.value
        #expect(!FileManager.default.fileExists(atPath: first.path) && FileManager.default.fileExists(atPath: second.path))
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == second.path)
        #expect(try f.store.sessionRecordings(meetingID: id).isEmpty)
        #expect(c.appState.sessionRecordingsRevision == 1, "an open page reads its parts again")
    }

    @Test("a pass that lost its audio never reads the recording of an earlier session", arguments: [true, false])
    func lostAudioIsNotReplaced(refused: Bool) async throws {
        let stub = StubMistralHTTP([StubMistralHTTP.status(402), StubMistralHTTP.status(200, body: answer), StubMistralHTTP.status(200, body: answer)])
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let (id, first, second) = try insertResumedMeeting(f)
        c.startFinalPass(.init(model: .mistral, isRequired: true, priorTranscript: "First part"),
                         meetingID: id, awaitingRetentionDecision: true)
        #expect(await eventually { c.appState.meetingModels.retryModelIDs[id] != nil && c.canRetranscribeMeeting(c.meeting(id: id)!) })

        try FileManager.default.removeItem(at: second)
        if refused {
            // No copy can be made, so the pass ends with its Retry and its status line.
            let current = try #require(c.meeting(id: id))
            #expect(try c.removeRefusedMeetingRecording(of: current, at: second.path))
            #expect(c.meetingModels.lastPasses[id] == nil && c.appState.meetingRetranscriptions[id] == nil)
            #expect(c.appState.meetingModels.retryModelIDs[id] == nil)
        } else {
            // Whatever else changes the row, the pass keeps to the file it was made for.
            try f.store.updateMeetingSavedRecordingPath(id: id, path: first.path)
        }
        c.refreshLibrary()
        c.retryFinalPass(meetingID: id)
        if !refused {
            let message = MeetingRetranscriptionError.recordingUnavailable.localizedDescription
            #expect(await eventually { c.appState.meetingRetranscriptions[id]?.message == message })
        }
        #expect(await eventually { c.canRetranscribeMeeting(c.meeting(id: id)!) })
        #expect(stub.sent.count == 1)
        #expect(try f.store.meeting(id: id)?.rawTranscript == "First part\nLive words")
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == first.path)
    }

    // Guards the transcript of a meeting that is resumed while its automatic pass waits. When that
    // session fails, the old text comes back. A pass that then read the resumed session would write it
    // over the whole transcript, so the row and the pass both have to name the first recording.
    @Test("a waiting automatic pass keeps to its own recording after a resume that did not finish")
    func unfinishedResumeKeepsRecordingOfPass() async throws {
        let stub = StubMistralHTTP(json: answer, answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        // Two channels against one, so the number of requests tells which recording was sent.
        let own = try MistralTestAudio.write(levels: [0.3, 0.3], in: f.directory)
        let resumed = try MistralTestAudio.write(levels: [0.3], in: f.directory)
        let id = try insertMeeting(f, recording: own)
        c.meetingModels.editedTranscriptID = id
        c.startFinalPass(.init(model: .mistral, isRequired: false), meetingID: id, awaitingRetentionDecision: false)
        #expect(c.meetingModels.waitingPasses[id] != nil)
        c.meetingModels.transcriptEditorClosed(meetingID: id)
        let meeting = try #require(c.meeting(id: id))
        #expect(c.canResumeFinishedMeeting(meeting), "a waiting pass does not block Resume")

        // What a resume, its stop and a failure during processing do to the row.
        c.pendingResumePriorTranscript[id] = try f.store.prepareMeetingForResume(id: id)
        c.refreshLibrary()
        #expect(c.attachEarlyMeetingRecording(id: id, path: resumed.path))
        c.runWaitingFinalPasses()
        #expect(stub.sent.isEmpty && c.meetingModels.lastPasses[id] == nil, "nothing runs during the resumed session")
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == resumed.path)
        #expect(c.meetingModels.waitingPasses[id]?.savedRecordingPath == own.path, "the pass does not follow the row")
        c.resolveLiveMeetingAfterStopFailure(id: id, retainedRecordingPath: resumed.path)
        let restored = try #require(try f.store.meeting(id: id))
        #expect(restored.rawTranscript == "Live words" && restored.status == .completed)
        #expect(restored.savedRecordingPath == own.path)
        #expect(try f.store.sessionRecordings(meetingID: id) == [resumed.path])

        c.runWaitingFinalPasses()
        #expect(await eventually { (try? f.store.meeting(id: id)?.transcriptionModel) == MeetingFinalModel.mistralID })
        #expect(await eventually { c.canRetranscribeMeeting(restored) })
        #expect(stub.sent.count == 2, "both channels of its own recording were sent")
        #expect(c.meetingModels.waitingPasses.isEmpty)
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == own.path)
        #expect(FileManager.default.fileExists(atPath: resumed.path), "the audio of the failed session stays")
    }

    @Test("deleting a meeting also removes the audio that was kept for its open pass")
    func deletedMeetingEndsItsPass() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let kept = try MistralTestAudio.write(levels: [0.3], in: f.directory)
        let id = try insertMeeting(f, recording: nil)
        // An open transcript editor makes the pass wait, and Delete is not blocked by it.
        c.meetingModels.editedTranscriptID = id
        c.startFinalPass(.init(model: .mistral, isRequired: true, temporaryRecording: kept), meetingID: id, awaitingRetentionDecision: false)
        #expect(c.meetingModels.waitingPasses[id] != nil)
        c.refreshLibrary()
        c.deleteMeeting(id: id)
        #expect(try f.store.meeting(id: id) == nil)
        #expect(c.meetingModels.waitingPasses.isEmpty && !FileManager.default.fileExists(atPath: kept.path))
    }

    @Test("discarding a resumed stop deletes its audio only, and Delete removes the audio of every session")
    func resumedAudioFollowsItsMeeting() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let folder = f.directory.appendingPathComponent("meeting-recordings")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let files = ["first", "second", "third"].map { folder.appendingPathComponent("\($0).wav") }
        for file in files { try Data("audio".utf8).write(to: file) }
        func exists(_ index: Int) -> Bool { FileManager.default.fileExists(atPath: files[index].path) }

        let id = try insertMeeting(f, recording: files[0])
        _ = try f.store.prepareMeetingForResume(id: id)
        try f.store.updateMeetingSavedRecordingPath(id: id, path: files[1].path)
        f.controller.resolveProcessingMeetingAfterDiscard(id: id, earlyRecordingPath: files[1].path, screenSessionID: UUID())
        #expect(exists(0) && !exists(1))
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == files[0].path)

        _ = try f.store.prepareMeetingForResume(id: id)
        f.controller.resolveLiveMeetingAfterStopFailure(id: id, retainedRecordingPath: files[2].path)
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == files[0].path)
        let restored = try #require(try f.store.meeting(id: id))
        #expect(f.controller.recordingParts(of: restored).count == 2)

        f.controller.refreshLibrary()
        f.controller.deleteMeeting(id: id)
        #expect(!exists(0) && !exists(2))
        #expect(try f.store.meeting(id: id) == nil)
    }

    // Guards audio the person discarded: the row went back to the earlier recording, so a file that
    // could not be deleted stayed on disk without a row, a message or a way for Delete to reach it.
    @Test("a discarded resume whose audio cannot be deleted says so and leaves it to Delete meeting")
    func undeletedDiscardStaysReachable() throws {
        let f = try fixture()
        let folder = f.directory.appendingPathComponent("meeting-recordings", isDirectory: true)
        func allowDeletes(_ allowed: Bool) throws {
            try FileManager.default.setAttributes([.posixPermissions: allowed ? 0o700 : 0o500], ofItemAtPath: folder.path)
        }
        defer {
            try? allowDeletes(true)
            try? FileManager.default.removeItem(at: f.directory)
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let files = ["first", "second"].map { folder.appendingPathComponent("\($0).wav") }
        for file in files { try Data("audio".utf8).write(to: file) }
        let id = try insertMeeting(f, recording: files[0])
        _ = try f.store.prepareMeetingForResume(id: id)
        try f.store.updateMeetingSavedRecordingPath(id: id, path: files[1].path)

        try allowDeletes(false)
        // The message is read here instead of shown, because an alert would come up on the screen.
        let message = f.controller.settleProcessingMeetingDiscard(id: id, earlyRecordingPath: files[1].path, screenSessionID: UUID())
        #expect(message?.contains(files[1].path) == true)
        #expect(FileManager.default.fileExists(atPath: files[1].path))
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == files[0].path)
        #expect(try f.store.meeting(id: id)?.status == .completed)
        #expect(try f.store.sessionRecordings(meetingID: id) == [files[1].path])

        try allowDeletes(true)
        f.controller.refreshLibrary()
        f.controller.deleteMeeting(id: id)
        #expect(!files.contains { FileManager.default.fileExists(atPath: $0.path) })
        #expect(try f.store.meeting(id: id) == nil)
    }

    @Test("Delete takes the transcript copies of that meeting only, and clearing takes all of them")
    func transcriptCopiesGoWithTheirMeeting() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let first = try insertMeeting(f, recording: nil)
        let second = try insertMeeting(f, recording: nil)
        func copy(_ id: Int64) -> URL { f.directory.appendingPathComponent("transcript-backup-\(id)-before-bleed-20260101-100000.txt") }
        // The longer id starts with the same digits, so the match has to end at the dash.
        let longer = Int64("\(first)0") ?? 0
        for id in [first, second, longer] { try Data("words".utf8).write(to: copy(id)) }
        f.controller.refreshLibrary()
        f.controller.deleteMeeting(id: first)
        #expect(!FileManager.default.fileExists(atPath: copy(first).path))
        #expect(FileManager.default.fileExists(atPath: copy(second).path))
        #expect(FileManager.default.fileExists(atPath: copy(longer).path))
        f.controller.clearMeetingHistory()
        #expect(!FileManager.default.fileExists(atPath: copy(second).path))
        #expect(!FileManager.default.fileExists(atPath: copy(longer).path))
    }

    // Guards the order: the recordings used to go first and a failed clear was swallowed, so every
    // meeting stayed in the list without its audio.
    @Test("a clear the library refuses deletes no recording, and files that stay are reported")
    func clearKeepsRecordingsWhenTheLibraryRefuses() throws {
        let f = try fixture()
        let folder = f.directory.appendingPathComponent("meeting-recordings", isDirectory: true)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
            try? FileManager.default.removeItem(at: f.directory)
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let recording = folder.appendingPathComponent("meeting.m4a")
        try Data("recording".utf8).write(to: recording)
        let id = try insertMeeting(f, recording: recording)
        func run(_ sql: String) throws {
            var db: OpaquePointer?
            defer { sqlite3_close(db) }
            try #require(sqlite3_open(f.store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
            try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK)
        }
        try run("CREATE TRIGGER refuse_clear BEFORE UPDATE ON meetings BEGIN SELECT RAISE(ABORT,'injected failure'); END")
        #expect(throws: (any Error).self) { try f.controller.eraseMeetingHistory() }
        #expect(FileManager.default.fileExists(atPath: recording.path))
        #expect(try f.store.meeting(id: id)?.savedRecordingPath == recording.path)

        try run("DROP TRIGGER refuse_clear")
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
        #expect(try f.controller.eraseMeetingHistory() != nil)
        #expect(try f.store.recentMeetings(limit: 10).isEmpty)
        // The second try finishes what the first one left.
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
        #expect(try f.controller.eraseMeetingHistory() == nil)
        #expect(!FileManager.default.fileExists(atPath: folder.path))
    }

    @Test("an edit during the pass that runs by itself wins without a message")
    func editEndsAutomaticPassQuietly() async throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        stub.whileSending = { await MainActor.run { c.updateMeetingTranscript(id: id, transcript: "Corrected words") } }
        c.startFinalPass(.init(model: .mistral, isRequired: false), meetingID: id, awaitingRetentionDecision: false)
        #expect(await eventually { stub.sent.count == 1 && c.appState.meetingRetranscriptions[id] == nil })
        #expect(try f.store.meeting(id: id)?.rawTranscript == "Corrected words")
        #expect(try f.store.meeting(id: id)?.status == .completed)
        #expect(c.appState.meetingModels.retryModelIDs.isEmpty)
    }

    @Test("notes that another process writes during the pass win, though the app still shows the older row")
    func otherProcessEndsAutomaticPassQuietly() async throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        // Loaded before the write, so the app holds the row a command replaces behind its back.
        c.refreshLibrary()
        let other = DictationStore(databaseURL: f.store.resolvedDatabaseURL)
        stub.whileSending = { try? other.updateMeetingNotes(id: id, formattedNotes: "Notes of a command") }
        c.startFinalPass(.init(model: .mistral, isRequired: false), meetingID: id, awaitingRetentionDecision: false)
        #expect(await eventually { stub.sent.count == 1 && c.appState.meetingRetranscriptions[id] == nil })
        #expect(try f.store.meeting(id: id)?.formattedNotes == "Notes of a command")
        #expect(try f.store.meeting(id: id)?.rawTranscript == "Live words")
    }

    // Guards an exported file that keeps the text from before the pass: the export ran once, at the
    // first save, and nothing asked for it again.
    @Test("the automatic export follows the text of the pass, and an edit that wins is not exported")
    func passExportsItsText() async throws {
        for edited in [false, true] {
            let exporter = RecordingExporter()
            let stub = StubMistralHTTP(json: answer)
            let f = try fixture(stub: stub, exporter: exporter)
            defer { try? FileManager.default.removeItem(at: f.directory) }
            let c = f.controller
            c.updateConfig { $0.autoExportMarkdownEnabled = true }
            let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
            if edited { stub.whileSending = { await MainActor.run { c.updateMeetingTranscript(id: id, transcript: "Corrected words") } } }
            c.startFinalPass(.init(model: .mistral, isRequired: false), meetingID: id, awaitingRetentionDecision: false)
            #expect(await eventually {
                stub.sent.count == 1 && (c.appState.meetingRetranscriptions[id] == nil || c.appState.meetingRetranscriptions[id]?.phase == .completed)
            })
            #expect(exporter.transcripts.count == (edited ? 0 : 1))
            #expect(exporter.transcripts.allSatisfy { $0.contains("Hosted words.") })
        }
    }

    @Test("an imported recording is exported once with its stored text, and not while the export is off")
    func importIsExported() throws {
        let exporter = RecordingExporter()
        let f = try fixture(exporter: exporter)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        func importAudio(_ words: String) throws {
            _ = try f.controller.persistImportedAudioMeeting(
                title: "Fixture import", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
                rawTranscript: words, formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil,
                selectedTemplateID: nil, selectedTemplateName: nil, selectedTemplateKind: nil, selectedTemplatePrompt: nil
            )
        }
        try importAudio("Before")
        #expect(exporter.transcripts.isEmpty)
        f.controller.updateConfig { $0.autoExportMarkdownEnabled = true }
        try importAudio("Imported words")
        #expect(exporter.transcripts == ["Imported words"])
    }

    // Guards an exported file that keeps "Speaker 1" while the meeting page shows the name: the export
    // of an import ran before the matched names were stored.
    @Test("the export of an import carries the name of a voice the app knows")
    func importIsExportedWithSpeakerNames() throws {
        let exporter = RecordingExporter()
        let f = try fixture(exporter: exporter)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        var voice = [Float](repeating: 0, count: SpeakerVoiceprintModel.dimension)
        voice[0] = 1
        let known = try insertMeeting(f, recording: nil)
        try f.store.insertSpeakerVoiceprints([
            SpeakerVoiceprint(meetingID: known, route: .system, speakerLabel: "Speaker 1", speakerKey: "system:7",
                              embedding: voice, modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: 12)
        ])
        _ = try f.store.confirmSpeakerAsNewPerson(meetingID: known, route: .system, label: "Speaker 1", name: "person-a")
        f.controller.updateConfig { $0.autoExportMarkdownEnabled = true }
        let segments = [("7", 0, 5), ("3", 5, 10)].map { id, start, end in
            TimedSpeakerSegment(speakerId: id, embedding: [], startTimeSeconds: Float(start), endTimeSeconds: Float(end), qualityScore: 1)
        }
        let transcript = "[00:00:00] Speaker 1: Synthetic one\n[00:00:05] Speaker 2: Synthetic two"
        let id = try f.controller.persistImportedAudioMeeting(
            title: "Fixture import", calendarEventID: nil, startTime: Date(), endTime: Date().addingTimeInterval(60),
            rawTranscript: transcript, formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil,
            selectedTemplateID: nil, selectedTemplateName: nil, selectedTemplateKind: nil, selectedTemplatePrompt: nil,
            speakerRoutes: [SpeakerRoutePrints(
                route: .mixed,
                prints: ["7": SpeakerPrint(embedding: voice, speechSeconds: 12, longestStart: 0, longestEnd: 5)],
                segments: segments
            )]
        )
        #expect(f.controller.speakerDisplayNames(meetingID: id) == ["Speaker 1": "person-a"])
        #expect(exporter.speakerNames == [["Speaker 1": "person-a"]])
        #expect(exporter.transcripts == [transcript], "the stored transcript keeps its generic labels")
    }

    // MARK: DICTATION DURING A PASS
    /// A dictation key on a synthetic recorder. The test callback only admits it, nothing is pasted.
    private func installDictation(on controller: TranscriberController, meeting: MeetingSession? = nil) -> FakeDictationRecorder {
        let recorder = FakeDictationRecorder()
        let manager = DictationAudioSessionManager(
            recorder: recorder, duckingController: FakeDuckingManager(),
            routingController: FakeDictationRoute(routeKind: .headphoneLike, preferredInputDeviceID: nil),
            queue: DispatchQueue(label: "pass-dictation.manager"),
            eventQueue: DispatchQueue(label: "pass-dictation.events")
        )
        controller.testingPermissionSnapshot = .init(microphone: true, accessibility: true,
            inputMonitoring: true, systemAudio: true, screenRecording: true)
        controller.testingIndicator.presentsWindows = false
        controller.dictationTestCallback = { _ in }
        let scheduler = HotkeyMonitorTests.ManualHotkeyScheduler()
        controller.testingInstallDictationCapture(manager, meeting: meeting, hotkey: scheduler.makeMonitor())
        return recorder
    }

    /// The hosted stub stands in for a pass on this Mac, which would need a downloaded model.
    /// Taking it off the list of hosted runs makes it count as one that holds the models here.
    private func startLocalStandIn(_ f: Fixture, stub: StubMistralHTTP) async throws -> Int64 {
        stub.whileSending = { try await Task.sleep(for: .seconds(600)) }
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        f.controller.startFinalPass(.init(model: .mistral, isRequired: false), meetingID: id, awaitingRetentionDecision: false)
        #expect(await eventually { stub.sent.count == 1 })
        f.controller.meetingModels.hostedRuns = []
        return id
    }

    @Test("a held dictation key takes the models from the automatic pass, which runs again once")
    func dictationTakesModels() async throws {
        let stub = StubMistralHTTP(json: answer, answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recorder = installDictation(on: c)
        let id = try await startLocalStandIn(f, stub: stub)
        let meeting = try #require(c.meeting(id: id))

        c.testingDictationAction("start")
        #expect(recorder.startCalls == 0 && c.appState.dictationState == .idle, "the pass has not let go of the models yet")
        #expect(!c.canRetranscribeMeeting(meeting), "its task counts as running until then")
        #expect(c.meetingModels.waitingPasses[id] != nil)

        stub.whileSending = nil
        #expect(await eventually { recorder.startCalls == 1 }, "the held key starts without a second press")
        #expect(c.appState.meetingRetranscriptions[id] == nil, "no page says cancelled")
        c.runWaitingFinalPasses()
        #expect(stub.sent.count == 1, "the pass waits while the dictation runs")

        c.testingDictationAction("cancel")
        #expect(await eventually {
            c.runWaitingFinalPasses()
            return (try? f.store.meeting(id: id)?.transcriptionModel) == MeetingFinalModel.mistralID
        })
        #expect(await eventually { c.canRetranscribeMeeting(meeting) })
        c.runWaitingFinalPasses()
        #expect(stub.sent.count == 2 && c.meetingModels.waitingPasses.isEmpty, "it ran again once")
    }

    @Test("a waiting pass leaves an open transcript editor alone and starts once it closes", arguments: [false, true])
    func openEditorDelaysPass(corrected: Bool) async throws {
        let stub = StubMistralHTTP(json: answer, answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recorder = installDictation(on: c)
        let id = try await startLocalStandIn(f, stub: stub)
        c.testingDictationAction("start")
        stub.whileSending = nil
        #expect(await eventually { recorder.startCalls == 1 })
        // The progress line is gone, so the page lets the person open the editor.
        c.meetingModels.editedTranscriptID = id
        c.testingDictationAction("cancel")
        let meeting = try #require(c.meeting(id: id))
        #expect(await eventually { c.canRetranscribeMeeting(meeting) })
        c.meetingModels.waitingPassesRestUntil = .distantPast
        c.runWaitingFinalPasses()
        c.retryFinalPass(meetingID: id)
        #expect(stub.sent.count == 1 && c.appState.meetingRetranscriptions[id] == nil)
        #expect(c.meetingModels.waitingPasses[id] != nil, "it is delayed, not dropped")

        if corrected { c.updateMeetingTranscript(id: id, transcript: "Corrected words") }
        c.meetingModels.transcriptEditorClosed(meetingID: id + 1)
        #expect(c.meetingModels.editedTranscriptID == id, "another page does not end this edit")
        c.meetingModels.transcriptEditorClosed(meetingID: id)
        #expect(await eventually {
            c.runWaitingFinalPasses()
            return c.meetingModels.waitingPasses.isEmpty && c.canRetranscribeMeeting(meeting)
        })
        let transcript = try #require(try f.store.meeting(id: id)).rawTranscript
        #expect(stub.sent.count == (corrected ? 1 : 2))
        #expect(corrected ? transcript == "Corrected words" : transcript.contains("Hosted words."))
    }

    @Test("a pass that would start under an open transcript editor waits, also one nobody picked")
    func newPassWaitsForEditor() throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        c.meetingModels.editedTranscriptID = id
        c.startFinalPass(.init(model: .mistral, isRequired: false), meetingID: id, awaitingRetentionDecision: false)
        #expect(c.meetingModels.waitingPasses[id] != nil && stub.sent.isEmpty)
        #expect(c.appState.meetingRetranscriptions[id] == nil)
        // A closed window keeps its page and the open editor, and must not hold the pass for good.
        c.noteWindowClosed()
        #expect(c.meetingModels.editedTranscriptID == nil)
        c.meetingModels.waitingPasses = [:]
    }

    @Test("a key that came up too early records nothing, and the pass leaves time for the next press")
    func releasedKeyRecordsNothing() async throws {
        let stub = StubMistralHTTP(json: answer, answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recorder = installDictation(on: c)
        let id = try await startLocalStandIn(f, stub: stub)
        let meeting = try #require(c.meeting(id: id))
        c.testingDictationAction("start")
        c.testingDictationAction("stop")
        #expect(await eventually { c.meetingModels.waitingPassesRestUntil > Date() && c.canRetranscribeMeeting(meeting) })
        c.runWaitingFinalPasses()
        #expect(recorder.startCalls == 0 && c.appState.dictationState == .idle)
        #expect(stub.sent.count == 1 && c.meetingModels.waitingPasses[id] != nil)
        c.testingDictationAction("start")
        #expect(await eventually { recorder.startCalls == 1 })
        c.testingDictationAction("cancel")
        c.meetingModels.waitingPasses = [:]
    }

    @Test("a dictation key never stops a pass that sends audio or one the person started", arguments: [true, false])
    func dictationLeavesOtherPasses(hosted: Bool) async throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recorder = installDictation(on: c)
        let release = AsyncStream<Void>.makeStream()
        stub.whileSending = { for await _ in release.stream { break } }
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3], in: f.directory))
        if hosted {
            c.startFinalPass(.init(model: .mistral, isRequired: false), meetingID: id, awaitingRetentionDecision: false)
        } else {
            c.retranscribe(meeting: try #require(c.meeting(id: id)), model: .mistral)
        }
        #expect(await eventually { stub.sent.count == 1 })
        if !hosted { c.meetingModels.hostedRuns = [] }
        c.testingDictationAction("start")
        #expect(c.meetingModels.waitingPasses.isEmpty && recorder.startCalls == 0)
        #expect(c.appState.meetingRetranscriptions[id]?.isRunning == true)
        // A pass the person started ends with a notification on the screen, so the test cancels it.
        if !hosted { c.cancelMeetingRetranscription(id: id) }
        release.continuation.finish()
        #expect(await eventually { c.appState.meetingRetranscriptions[id]?.phase == (hosted ? .completed : .cancelled) })
        #expect(stub.sent.count == 1 && recorder.startCalls == 0)
    }

    /// The pill of a running meeting turns every stage name back into its own recording state, so
    /// the reason has to come as a notice. Without that a second meeting in a row gives no answer.
    @Test("a refused dictation key answers on the pill of a running meeting", arguments: [true, false])
    func waitReasonDuringMeeting(hosted: Bool) async throws {
        let stub = StubMistralHTTP(json: answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recorder = installDictation(on: c)
        // The try-it page of the setup leaves the pill alone, and this test is about the pill.
        c.dictationTestCallback = nil
        let id = try await startLocalStandIn(f, stub: stub)
        let meeting = try #require(c.meeting(id: id))
        if hosted { c.meetingModels.hostedRuns = [id] }
        let pill = c.testingIndicator
        pill.setMeetingRecording(true, config: c.config)
        #expect(pill.meetingFeedbackMessage == nil)

        c.testingDictationAction("toggle")
        #expect(pill.meetingFeedbackMessage == (hosted ? DictationWaitCopy.transcript : DictationWaitCopy.makingRoom))
        #expect(pill.state == .recording && recorder.startCalls == 0, "the meeting keeps its pill")
        if hosted {
            c.cancelMeetingRetranscription(id: id)
        } else {
            #expect(await eventually { pill.meetingFeedbackMessage == DictationWaitCopy.ready })
        }
        #expect(await eventually { c.canRetranscribeMeeting(meeting) })
        #expect(pill.state == .recording && recorder.startCalls == 0)
        c.meetingModels.waitingPasses = [:]
        pill.setMeetingRecording(false, config: c.config)
    }

    @Test("Privacy mode and Remove stop a pass that is sending", arguments: [true, false])
    func stopWhileSending(byPrivacyMode: Bool) async throws {
        let stub = StubMistralHTTP(json: answer, answer)
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        stub.whileSending = { try await Task.sleep(for: .seconds(600)) }
        let id = try insertMeeting(f, recording: MistralTestAudio.write(levels: [0.3, 0.3], in: f.directory))
        c.startFinalPass(.init(model: .mistral, isRequired: true), meetingID: id, awaitingRetentionDecision: false)
        #expect(await eventually { stub.sent.count == 1 })
        if byPrivacyMode {
            c.appState.privateMode = true
            c.stopHostedMeetingModelsIfUnavailable()
        } else {
            c.removeMistralConnection()
        }
        #expect(await eventually { c.appState.meetingRetranscriptions[id]?.message == MeetingModelCopy.hostedPassStopped })
        #expect(stub.sent.count == 1, "the second side is never sent")
        #expect(try f.store.meeting(id: id)?.rawTranscript == "Live words")
        #expect(await eventually { c.meetingModels.hostedRuns.isEmpty })
    }

    @Test("Privacy mode and Remove stop a Quill question and a dictation that are sending", arguments: [true, false])
    func stopSpeech(byPrivacyMode: Bool) async throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let transport = StubMistralSockets()
        let configuration = MistralRealtimeConfiguration(apiKey: mistralTestKey, language: .automatic, biasTerms: [])
        let question = QuillQuestionRecognition(
            hostedSession: MistralHostedDictationSession(configuration: configuration, transport: transport),
            transcribeFile: { _ in "Question from this Mac" }
        )
        let dictation = MistralHostedDictationSession(configuration: configuration, transport: transport)
        c.installHostedQuillQuestionForTesting(question)
        c.installHostedDictationSessionsForTesting(recording: dictation)
        #expect(await eventually { transport.sockets.count == 2 })
        if byPrivacyMode {
            c.appState.privateMode = true
            c.stopHostedMeetingModelsIfUnavailable()
        } else {
            c.removeMistralConnection()
        }
        #expect(await eventually { transport.sockets.allSatisfy(\.closed) })
        #expect(!c.hostedDictationSessionPresenceForTesting.recording)
        #expect(try await question.finish(recordedURL: URL(fileURLWithPath: "/unused.wav")) == "Question from this Mac")
    }

    @Test("Remove during a dictation takes the provider back at once and loads the local model after it")
    func removeWhileDictating() throws {
        let f = try fixture()
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        c.selectDictationProvider(.mistral)
        #expect(c.selectedDictationProvider == .mistral)
        c.setDictationStateForTesting(.recording)
        c.removeMistralConnection()
        #expect(c.selectedDictationProvider == .local && c.config.resolvedDictationProvider == .local)
        #expect(c.meetingModels.localDictationWaits, "the running dictation keeps the models it uses")
        #expect(c.dictationBackendReadiness == .ready)
        c.setDictationStateForTesting(.idle)
        #expect(!c.meetingModels.localDictationWaits && c.dictationBackendReadiness == .preparing)
        // The load is only scheduled here. A hosted provider drops it, so no test fetches a model.
        c.selectDictationProvider(.openAI)
        #expect(c.dictationBackendReadiness == .ready)
    }

    @Test("a resumed meeting drops the pass its earlier session still had waiting")
    func resumeSupersedesWaitingPass() throws {
        let stub = StubMistralHTTP([])
        let f = try fixture(stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recording = try MistralTestAudio.write(levels: [0.3], in: f.directory)
        let id = try insertMeeting(f, recording: nil)
        c.appState.activeAudioImportCount = 1
        c.startFinalPass(.init(model: .mistral, isRequired: true, temporaryRecording: recording), meetingID: id, awaitingRetentionDecision: false)
        c.startFinalPass(.init(model: .local(.parakeetMultilingual), isRequired: false), meetingID: id, awaitingRetentionDecision: false)
        #expect(c.meetingModels.waitingPasses.isEmpty && !FileManager.default.fileExists(atPath: recording.path))
        c.appState.activeAudioImportCount = 0
    }

    @Test("a pass that is not wanted or not possible sends nothing")
    func skippedPass() throws {
        let stub = StubMistralHTTP([])
        let f = try fixture(connected: false, stub: stub)
        defer { try? FileManager.default.removeItem(at: f.directory) }
        let c = f.controller
        let recording = try MistralTestAudio.write(levels: [0.3], in: f.directory)
        let id = try insertMeeting(f, recording: nil)
        c.startFinalPass(.init(model: .local(.parakeetMultilingual), isRequired: false, temporaryRecording: recording),
                         meetingID: id, awaitingRetentionDecision: false)
        #expect(!FileManager.default.fileExists(atPath: recording.path))
        let second = try MistralTestAudio.write(levels: [0.3], in: f.directory)
        c.startFinalPass(.init(model: .mistral, isRequired: true, temporaryRecording: second), meetingID: id, awaitingRetentionDecision: false)
        #expect(c.appState.meetingRetranscriptions[id]?.phase == .failed)
        #expect(c.appState.meetingModels.retryModelIDs[id] == MeetingFinalModel.mistralID)
        c.dismissFinalPass(meetingID: id)
        #expect(!FileManager.default.fileExists(atPath: second.path))
        #expect(c.appState.meetingRetranscriptions[id] == nil && stub.sent.isEmpty)
    }

    @Test("a resumed meeting keeps its earlier transcript and moves the new speakers past it")
    func resumedMeeting() {
        var routes: [SpeakerRoutePrints] = []
        let joined = SpeakerResumeLabels.join(
            prior: "[10:00:00] Speaker 1: Earlier.", new: "[11:00:00] Speaker 1: Later.", routes: &routes)
        #expect(joined.contains("Speaker 1: Earlier."))
        #expect(joined.contains("Speaker 2: Later."))
    }

    @Test("a recording kept for its pass is moved to a private folder that can be emptied")
    func keptRecording() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("kept-\(UUID().uuidString)")
        let recording = try MistralTestAudio.write(levels: [0.1], in: directory)
        let folder = directory.appendingPathComponent("pass")
        let kept = try #require(MeetingFinalPassAudio.keep(recording, in: folder))
        #expect(!FileManager.default.fileExists(atPath: recording.path) && FileManager.default.fileExists(atPath: kept.path))
        let mode = try FileManager.default.attributesOfItem(atPath: folder.path)[.posixPermissions] as? Int
        #expect(mode == 0o700)
        MeetingFinalPassAudio.removeAll(in: folder)
        #expect(!FileManager.default.fileExists(atPath: folder.path))
        try? FileManager.default.removeItem(at: directory)
    }

    // MARK: SETTINGS TEXT
    @Test("the languages field reads any separator and names what Mistral does not list")
    func languagesField() {
        #expect(MistralSettingsCopy.languageCodes(from: " NL, en;en / yue ") == ["nl", "en", "yue"])
        #expect(MistralSettingsCopy.invalidLanguages(["nl", "en"]) == nil)
        #expect(MistralSettingsCopy.invalidLanguages(["zz"])?.contains("zz") == true)
        #expect(MistralSettingsCopy.invalidLanguages(["nl", "en", "de", "fr", "es", "it"]) != nil)
    }

    // Fails when a sixth language can be ticked, a chosen one cannot be unticked, an unknown
    // stored code vanishes, or the row reads codes instead of names.
    @Test("the language checklist offers full names, filters them and stops at five")
    func languageChecklist() {
        let listed = MistralLanguageChoices.listed(selected: ["zz"])
        #expect(listed.first == "zz" && listed.count == MistralTranscription.fileLanguages.count + 1)
        #expect(MistralLanguageChoices.listed(selected: [], matching: "dut") == ["nl"])
        let five = ["nl", "en", "de", "fr", "es"]
        #expect(MistralLanguageChoices.isBlocked("it", selected: five))
        #expect(MistralLanguageChoices.toggled("it", in: five) == five)
        #expect(MistralLanguageChoices.toggled("nl", in: five) == ["en", "de", "fr", "es"])
        #expect(MistralLanguageChoices.toggled("it", in: ["nl"]) == ["nl", "it"])
        #expect(MistralLanguageChoices.summary(["nl", "en"]) == "Dutch, English")
        #expect(MistralLanguageChoices.summary([]) == MistralSettingsCopy.chooseLanguages)
    }

    // Fails when the open panel keeps the rows it was opened with, so a sixth language still
    // looks open after the fifth tick, or a blocked row does not say why.
    @Test("a tick hands the open language panel rows that show the limit of five")
    func languagePanelRows() throws {
        var saved: [String] = []
        var shown: [TranscriberActionSection] = []
        let start = ["nl", "en", "de", "fr"]
        let first = MistralLanguageChoices.sections(selected: start, onChange: { saved = $0 },
                                                    refresh: { shown = $0 })
        let section = try #require(first.first)
        #expect(section.kind == .checkbox && section.staysOpen && section.isSearchable)
        #expect(section.title == MistralSettingsCopy.languageAllowance)
        #expect(section.actions.allSatisfy { $0.isEnabled })

        try #require(section.actions.first { $0.id == "mistral.language.es" }).perform()
        #expect(saved == start + ["es"])
        let full = try #require(shown.first)
        #expect(full.title == MistralSettingsCopy.languageLimit)
        let italian = try #require(full.actions.first { $0.id == "mistral.language.it" })
        #expect(!italian.isEnabled && italian.valueText == MistralSettingsCopy.languageBlocked)
        #expect(full.actions.filter(\.isEnabled).map(\.mark) == Array(repeating: .on, count: 5))

        try #require(full.actions.first { $0.id == "mistral.language.nl" }).perform()
        #expect(saved == ["en", "de", "fr", "es"])
        #expect(shown.first?.actions.allSatisfy(\.isEnabled) == true)
    }
}
