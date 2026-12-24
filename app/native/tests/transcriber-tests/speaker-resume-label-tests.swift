// ───────────────────────────────────────────────────────────────
// MODULE: Speaker Resume Label Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import FluidAudio
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

/// A resumed session numbers its speakers from 1, so its labels have to be set
/// apart from the earlier session's before the two transcripts are joined.
@MainActor
@Suite("Speaker resume labels")
struct SpeakerResumeLabelTests {
    private let meetingStart = Date(timeIntervalSince1970: 1_775_000_000)

    private func makeStore() throws -> DictationStore {
        let supportDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-speaker-resume-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: supportDirectory.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        return store
    }

    private func basisVector(at index: Int) -> [Float] {
        var values = [Float](repeating: 0, count: SpeakerVoiceprintModel.dimension)
        values[index] = 1
        return values
    }

    private func speakerPrint(embedding: [Float]) -> SpeakerPrint {
        SpeakerPrint(embedding: embedding, speechSeconds: 12, longestStart: 0, longestEnd: 5)
    }

    /// One session's transcript with the prints behind the labels it shows, in
    /// the order the diarizer first heard each voice.
    private func makeSession(
        _ speakers: [(id: String, embedding: [Float])]
    ) -> (transcript: String, routes: [SpeakerRoutePrints]) {
        let diarization = speakers.enumerated().map { index, speaker in
            TimedSpeakerSegment(
                speakerId: speaker.id,
                embedding: [],
                startTimeSeconds: Float(index) * 5,
                endTimeSeconds: Float(index) * 5 + 5,
                qualityScore: 1
            )
        }
        let speech = speakers.enumerated().map { index, _ in
            SpeechSegment(
                start: Double(index) * 5 + 0.5,
                end: Double(index) * 5 + 4.5,
                text: "Synthetic line \(index + 1)"
            )
        }
        var prints: [String: SpeakerPrint] = [:]
        for speaker in speakers {
            prints[speaker.id] = speakerPrint(embedding: speaker.embedding)
        }
        let transcript = TranscriptFormatter.merge(
            micSegments: [],
            systemSegments: speech,
            diarizationSegments: diarization,
            meetingStart: meetingStart
        )
        return (transcript, [SpeakerRoutePrints(route: .system, prints: prints, segments: diarization)])
    }

    private func makeResult(
        _ session: (transcript: String, routes: [SpeakerRoutePrints])
    ) -> MeetingSessionResult {
        MeetingSessionResult(
            title: "synthetic",
            originalTitle: "synthetic",
            calendarEventID: nil,
            startTime: meetingStart,
            endTime: meetingStart.addingTimeInterval(60),
            durationSeconds: 60,
            rawTranscript: session.transcript,
            formattedNotes: "synthetic notes",
            retainedRecordingURL: nil,
            retainedRecordingError: nil,
            systemRecordingURL: nil,
            templateSnapshot: MeetingTemplates.auto.snapshot,
            speakerRoutePrints: session.routes
        )
    }

    /// The flow the app runs when a stopped session resumes a saved meeting.
    private func runResumeFlow(
        _ session: MeetingSessionResult,
        meetingID: Int64,
        prior: String,
        config: AppConfig,
        store: DictationStore
    ) throws -> (apart: MeetingSessionResult, combined: String, shown: String) {
        let apart = SpeakerResumeLabels.setApart(
            session,
            meetingID: meetingID,
            prior: prior,
            config: config,
            store: store
        )
        let combined = MeetingResumePolicy.combinedResumeTranscript(prior: prior, new: apart.rawTranscript)
        let merged = apart.overriding(rawTranscript: combined, formattedNotes: "notes")
        _ = SpeakerIdentityCapture.capture(
            meetingID: meetingID,
            transcript: merged.rawTranscript,
            routes: merged.speakerRoutePrints,
            config: config,
            store: store
        )
        let names = try store.speakerDisplayNames(meetingID: meetingID)
        let shown = SpeakerNameLayer.resolve(transcript: combined, names: names)
        return (apart, combined, shown)
    }

    private func parts(of combined: String) throws -> (prior: String, resumed: String) {
        let pieces = combined.components(separatedBy: MeetingResumePolicy.resumeSeparator)
        try #require(pieces.count == 2)
        return (pieces[0], pieces[1])
    }

    private func transcriptLines(_ text: String) -> [String] {
        text
            .components(separatedBy: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private func makePerson(
        in store: DictationStore,
        meetingID: Int64,
        identifier: String,
        name: String
    ) throws -> String {
        try store.attachMeetingParticipant(
            meetingID: meetingID,
            participant: MeetingParticipantDraft(
                participantIdentifier: identifier,
                displayName: name,
                emailAddress: nil
            )
        )
        let matches = try store.searchMeetingPeople(query: name)
        return try #require(matches.first { $0.displayName == name }?.personID)
    }

    /// A person learns a voice only from a confirmed print, so teaching uses its
    /// own meeting and an explicit confirmation.
    private func teach(person: String, embedding: [Float], in store: DictationStore) throws -> String {
        let meetingID = try store.insertMeeting(
            title: "synthetic",
            calendarEventID: nil,
            startTime: meetingStart,
            endTime: meetingStart.addingTimeInterval(60),
            rawTranscript: "",
            formattedNotes: "",
            micAudioPath: nil,
            systemAudioPath: nil
        )
        let personID = try makePerson(
            in: store,
            meetingID: meetingID,
            identifier: "contact:\(person)",
            name: person
        )
        try store.insertSpeakerVoiceprints([
            SpeakerVoiceprint(
                meetingID: meetingID,
                route: .system,
                speakerLabel: "Speaker 1",
                speakerKey: "system:1",
                embedding: embedding,
                modelKey: SpeakerVoiceprintModel.currentKey,
                speechSeconds: 12
            )
        ])
        try store.confirmSpeaker(
            meetingID: meetingID,
            route: .system,
            label: "Speaker 1",
            personID: personID
        )
        return personID
    }

    /// A completed meeting whose two speaker labels already carry names and prints.
    private func seedPriorMeeting(in store: DictationStore) throws -> (meetingID: Int64, transcript: String) {
        let session = makeSession([
            (id: "7", embedding: basisVector(at: 0)),
            (id: "3", embedding: basisVector(at: 5)),
        ])
        let meetingID = try store.insertMeeting(
            title: "synthetic",
            calendarEventID: nil,
            startTime: meetingStart,
            endTime: meetingStart.addingTimeInterval(60),
            rawTranscript: session.transcript,
            formattedNotes: "earlier notes",
            micAudioPath: nil,
            systemAudioPath: nil
        )
        let personA = try makePerson(
            in: store,
            meetingID: meetingID,
            identifier: "contact:person-a",
            name: "person-a"
        )
        let personB = try makePerson(
            in: store,
            meetingID: meetingID,
            identifier: "contact:person-b",
            name: "person-b"
        )
        try store.insertSpeakerVoiceprints([
            SpeakerVoiceprint(
                meetingID: meetingID,
                route: .system,
                speakerLabel: "Speaker 1",
                speakerKey: "system:7",
                embedding: basisVector(at: 0),
                modelKey: SpeakerVoiceprintModel.currentKey,
                speechSeconds: 12
            ),
            SpeakerVoiceprint(
                meetingID: meetingID,
                route: .system,
                speakerLabel: "Speaker 2",
                speakerKey: "system:3",
                embedding: basisVector(at: 5),
                modelKey: SpeakerVoiceprintModel.currentKey,
                speechSeconds: 12
            ),
        ])
        try store.confirmSpeaker(
            meetingID: meetingID,
            route: .system,
            label: "Speaker 1",
            personID: personA
        )
        try store.upsertSpeakerAssignment(
            SpeakerAssignment(
                meetingID: meetingID,
                route: .system,
                speakerLabel: "Speaker 2",
                personID: personB,
                score: 0.9,
                source: .voice,
                state: .applied
            )
        )
        return (meetingID, session.transcript)
    }

    private func unnumberedTranscript() -> String {
        TranscriptFormatter.merge(
            micSegments: [SpeechSegment(start: 0.5, end: 4.5, text: "Synthetic one")],
            systemSegments: [SpeechSegment(start: 5.5, end: 9.5, text: "Synthetic two")],
            meetingStart: meetingStart
        )
    }

    @Test("A resumed session's other voice never renames the earlier session's label")
    func otherVoiceNeverRenamesEarlierLabel() throws {
        let store = try makeStore()
        let (meetingID, prior) = try seedPriorMeeting(in: store)
        _ = try teach(person: "person-c", embedding: basisVector(at: 10), in: store)
        var config = AppConfig()
        config.speakerVoiceMemoryEnabled = true
        config.speakerAutoNamingEnabled = true
        let session = makeResult(makeSession([
            (id: "11", embedding: basisVector(at: 11)),
            (id: "12", embedding: basisVector(at: 10)),
        ]))

        let (_, _, shown) = try runResumeFlow(
            session,
            meetingID: meetingID,
            prior: prior,
            config: config,
            store: store
        )

        let shownParts = try parts(of: shown)
        #expect(shownParts.prior.contains("person-a:"))
        #expect(shownParts.prior.contains("person-b:"))
        #expect(!shownParts.prior.contains("person-c"))
        #expect(shownParts.resumed.contains("Speaker 3:"))
        #expect(shownParts.resumed.contains("person-c:"))
        #expect(!shownParts.resumed.contains("person-a"))
        #expect(!shownParts.resumed.contains("person-b"))
        #expect(try store.speakerDisplayNames(meetingID: meetingID)["Speaker 2"] == "person-b")
    }

    @Test("A resumed session's same voice keeps the earlier label and its name")
    func sameVoiceKeepsEarlierLabelAndName() throws {
        let store = try makeStore()
        let (meetingID, prior) = try seedPriorMeeting(in: store)
        var config = AppConfig()
        config.speakerVoiceMemoryEnabled = true
        config.speakerAutoNamingEnabled = true
        let session = makeResult(makeSession([
            (id: "11", embedding: basisVector(at: 5)),
            (id: "12", embedding: basisVector(at: 0)),
        ]))

        let (apart, _, shown) = try runResumeFlow(
            session,
            meetingID: meetingID,
            prior: prior,
            config: config,
            store: store
        )

        let apartLines = transcriptLines(apart.rawTranscript)
        try #require(apartLines.count == 2)
        #expect(apartLines[0].contains("Speaker 2:"))
        #expect(apartLines[1].contains("Speaker 1:"))

        let shownParts = try parts(of: shown)
        let resumedLines = transcriptLines(shownParts.resumed)
        try #require(resumedLines.count == 2)
        #expect(resumedLines[0].contains("person-b:"))
        #expect(resumedLines[1].contains("person-a:"))
    }

    @Test("Without voice memory a resumed session never shares an earlier label")
    func voiceMemoryOffNeverSharesEarlierLabel() throws {
        let store = try makeStore()
        let (meetingID, prior) = try seedPriorMeeting(in: store)
        var config = AppConfig()
        config.speakerVoiceMemoryEnabled = false
        config.speakerAutoNamingEnabled = true
        let session = makeResult(makeSession([
            (id: "11", embedding: basisVector(at: 0)),
            (id: "12", embedding: basisVector(at: 5)),
        ]))

        let (apart, _, shown) = try runResumeFlow(
            session,
            meetingID: meetingID,
            prior: prior,
            config: config,
            store: store
        )

        let apartLines = transcriptLines(apart.rawTranscript)
        #expect(apartLines.contains(where: { $0.contains("Speaker 3:") }))
        #expect(apartLines.contains(where: { $0.contains("Speaker 4:") }))

        let shownParts = try parts(of: shown)
        #expect(!shownParts.resumed.contains("person-a"))
        #expect(!shownParts.resumed.contains("person-b"))
    }

    @Test("A resumed session after an unnumbered transcript keeps its labels")
    func unnumberedPriorKeepsLabels() throws {
        let store = try makeStore()
        let prior = unnumberedTranscript()
        let meetingID = try store.insertMeeting(
            title: "synthetic",
            calendarEventID: nil,
            startTime: meetingStart,
            endTime: meetingStart.addingTimeInterval(60),
            rawTranscript: prior,
            formattedNotes: "earlier notes",
            micAudioPath: nil,
            systemAudioPath: nil
        )
        var config = AppConfig()
        config.speakerVoiceMemoryEnabled = true
        config.speakerAutoNamingEnabled = true
        let session = makeResult(makeSession([(id: "7", embedding: basisVector(at: 0))]))

        let (apart, _, _) = try runResumeFlow(
            session,
            meetingID: meetingID,
            prior: prior,
            config: config,
            store: store
        )

        #expect(apart.rawTranscript == session.rawTranscript)
    }

    // MARK: ONE SESSION TRANSCRIBED AGAIN

    /// The old code wrote the text of the one recording over the whole transcript, so every earlier
    /// session of the meeting was gone.
    @Test("a new pass over the last recording keeps the text of the earlier session")
    func secondPassKeepsEarlierSession() {
        let earlier = "[10:00:00] Speaker 1: we go through the budget\n[10:00:05] Speaker 2: that is fine"
        let stored = MeetingResumePolicy.combinedResumeTranscript(
            prior: earlier, new: "[15:00:00] Speaker 3: the garden needs a new fence"
        )
        let session = makeSession([(id: "7", embedding: basisVector(at: 0))])
        var routes = session.routes
        let placed = SpeakerResumeLabels.replacingSession(in: stored, with: session.transcript, recorded: .at(1), routes: &routes)

        let sessions = TranscriptTimeBase.sessions(of: placed.transcript)
        #expect(sessions.count == 2 && sessions.first == earlier)
        #expect(sessions.last?.contains("Speaker 3: Synthetic line 1") == true)
        #expect(placed.keptLabels == ["Speaker 1", "Speaker 2"])
        #expect(routes.first?.relabels == ["Speaker 1": "Speaker 3"])
    }

    @Test("a meeting recorded in one session takes the new text as it is")
    func singleSessionIsReplaced() {
        let session = makeSession([(id: "7", embedding: basisVector(at: 0))])
        var routes = session.routes
        let placed = SpeakerResumeLabels.replacingSession(in: "[10:00:00] Speaker 1: old", with: session.transcript, recorded: .at(0), routes: &routes)
        #expect(placed.transcript == session.transcript)
        #expect(placed.keptLabels.isEmpty && routes.first?.relabels.isEmpty == true)
    }

    @Test("a session the live model heard nothing in is added by the pass")
    func silentSessionIsAdded() {
        let earlier = "[10:00:00] Speaker 1: we go through the budget"
        var routes: [SpeakerRoutePrints] = []
        let placed = SpeakerResumeLabels.replacingSession(
            in: earlier, with: "[00:00:01] Speaker 1: the garden needs a fence", recorded: .missing, routes: &routes
        )
        #expect(TranscriptTimeBase.sessions(of: placed.transcript) == [earlier, "[00:00:01] Speaker 2: the garden needs a fence"])
        #expect(placed.session == 1)
        // The dialog already says that a part without text is added.
        #expect(placed.notice == nil)
    }

    @Test("text of a recording nobody knows the session of is added and the person is told", arguments: [1, 2])
    func unknownRecordingReplacesNothing(count: Int) {
        let sessions = ["[10:00:00] Speaker 1: we go through the budget", "[15:00:00] Speaker 2: we water the garden"].prefix(count)
        let stored = sessions.joined(separator: MeetingResumePolicy.resumeSeparator)
        var routes: [SpeakerRoutePrints] = []
        let placed = SpeakerResumeLabels.replacingSession(
            in: stored, with: "[00:00:01] Speaker 1: iets in een andere taal", recorded: .unknown, routes: &routes
        )
        #expect(placed.transcript.hasPrefix(stored) && placed.session == count)
        #expect(placed.notice == MeetingResumePolicy.unknownSessionNotice)

        let known = SpeakerResumeLabels.replacingSession(in: stored, with: String(sessions[0]), recorded: .unknown, routes: &routes)
        #expect(known.session == 0 && known.notice == nil)
    }

    /// A pass rebuilds the speaker rows from the voices it hears. It does not hear the earlier session,
    /// so without the kept labels every name there would be dropped.
    @Test("a new pass over the last recording keeps the names of the earlier session")
    func secondPassKeepsEarlierNames() throws {
        let store = try makeStore()
        let prior = try seedPriorMeeting(in: store)
        let namesBefore = try store.speakerDisplayNames(meetingID: prior.meetingID)
        try #require(!namesBefore.isEmpty)
        var config = AppConfig()
        config.speakerVoiceMemoryEnabled = true
        let session = makeSession([(id: "9", embedding: basisVector(at: 9))])
        let stored = MeetingResumePolicy.combinedResumeTranscript(prior: prior.transcript, new: "[15:00:00] Speaker 3: Synthetic line 1")

        var routes = session.routes
        let placed = SpeakerResumeLabels.replacingSession(in: stored, with: session.transcript, recorded: .at(1), routes: &routes)
        SpeakerRetranscriptionNaming.refreshAndApply(
            meetingID: prior.meetingID,
            transcript: placed.transcript,
            routes: routes,
            keptLabels: placed.keptLabels,
            config: config,
            store: store
        )
        #expect(try store.speakerDisplayNames(meetingID: prior.meetingID) == namesBefore)
        let labels = Set(try store.speakerVoiceprints(meetingID: prior.meetingID).map(\.speakerLabel))
        #expect(labels == ["Speaker 1", "Speaker 2", "Speaker 3"])
    }

    /// The automatic pass runs after nearly every stop. It once numbered each voice of the resumed part
    /// afresh, so one person read as two speakers and the name stayed on the first.
    @Test("a voice of both sessions keeps its label, name and rejection in a second pass")
    func secondPassKeepsTheSharedVoice() throws {
        let store = try makeStore()
        let prior = try seedPriorMeeting(in: store)
        let namesBefore = try store.speakerDisplayNames(meetingID: prior.meetingID)
        try #require(namesBefore["Speaker 1"] != nil)
        let rejected = try makePerson(in: store, meetingID: prior.meetingID, identifier: "contact:person-c", name: "person-c")
        try store.rejectSpeaker(meetingID: prior.meetingID, route: .system, label: "Speaker 2", personID: rejected)
        let rejectionsBefore = try store.speakerRejections(meetingID: prior.meetingID)
        try #require(rejectionsBefore["Speaker 2"] == [rejected])
        var config = AppConfig()
        config.speakerVoiceMemoryEnabled = true
        config.speakerAutoNamingEnabled = false
        // The resumed part numbers from one again and hears the second voice first, then the first, then a new one.
        let session = makeSession([
            (id: "4", embedding: basisVector(at: 5)), (id: "8", embedding: basisVector(at: 0)), (id: "9", embedding: basisVector(at: 9)),
        ])
        let stored = MeetingResumePolicy.combinedResumeTranscript(
            prior: prior.transcript, new: "[15:00:00] Speaker 2: old words\n[15:00:05] Speaker 1: old words"
        )

        var routes = session.routes
        let placed = SpeakerResumeLabels.replacingSession(
            in: stored, with: session.transcript, recorded: .at(1),
            prints: try store.speakerVoiceprints(meetingID: prior.meetingID),
            limits: SpeakerIdentityCapture.thresholds(from: config), routes: &routes
        )
        #expect(routes.first?.relabels == ["Speaker 1": "Speaker 2", "Speaker 2": "Speaker 1", "Speaker 3": "Speaker 3"])
        SpeakerRetranscriptionNaming.refreshAndApply(
            meetingID: prior.meetingID, transcript: placed.transcript, routes: routes,
            keptLabels: placed.keptLabels, config: config, store: store
        )
        #expect(try store.speakerDisplayNames(meetingID: prior.meetingID) == namesBefore)
        #expect(try store.speakerRejections(meetingID: prior.meetingID) == rejectionsBefore)
    }

    /// Without a label of its own voice, as when two earlier labels are too close, the new label gets a
    /// new number. The refused name must not come back there.
    @Test("a rejection of a kept label also holds for a new label with the same voice")
    func rejectionFollowsTheVoiceToANewLabel() throws {
        let store = try makeStore()
        let prior = try seedPriorMeeting(in: store)
        let rejected = try makePerson(in: store, meetingID: prior.meetingID, identifier: "contact:person-c", name: "person-c")
        try store.rejectSpeaker(meetingID: prior.meetingID, route: .system, label: "Speaker 2", personID: rejected)
        var config = AppConfig()
        config.speakerVoiceMemoryEnabled = true
        let session = makeSession([(id: "4", embedding: basisVector(at: 5))])
        let stored = MeetingResumePolicy.combinedResumeTranscript(prior: prior.transcript, new: "[15:00:00] Speaker 3: old words")

        var routes = session.routes
        let placed = SpeakerResumeLabels.replacingSession(in: stored, with: session.transcript, recorded: .at(1), routes: &routes)
        SpeakerRetranscriptionNaming.refreshAndApply(
            meetingID: prior.meetingID, transcript: placed.transcript, routes: routes,
            keptLabels: placed.keptLabels, config: config, store: store
        )
        let rejections = try store.speakerRejections(meetingID: prior.meetingID)
        #expect(rejections["Speaker 2"] == [rejected] && rejections["Speaker 3"] == [rejected])
    }

    /// Fails when a replaced session keeps its pauses, or a kept one loses them: its lines would play at the wrong place.
    @Test("a new pass keeps the pauses of the sessions it did not read")
    func keptSessionsKeepTheirPauses() {
        let start = Date(timeIntervalSince1970: 1_774_100_000)
        let first = MeetingPausedSession(start: start, end: start.addingTimeInterval(600), pauses: [MeetingPause(at: 60, seconds: 120)])
        let second = MeetingPausedSession(start: start.addingTimeInterval(7_200), pauses: [MeetingPause(at: 30, seconds: 40)])
        let both = MeetingPauses(sessions: [first, second]), only = MeetingPauses(sessions: [first])
        #expect(SpeakerResumeLabels.keptPauses(both, replacing: 1, of: 2, meetingStart: start) == only)
        #expect(SpeakerResumeLabels.keptPauses(both, replacing: 0, of: 2, meetingStart: start) == MeetingPauses(sessions: [second]))
        #expect(SpeakerResumeLabels.keptPauses(only, replacing: 1, of: 2, meetingStart: start) == only)
        #expect(SpeakerResumeLabels.keptPauses(only, replacing: 0, of: 2, meetingStart: start).isEmpty)
        // Only sessions with a pause are listed, so the pauses of a middle one cannot be told apart and all stay.
        #expect(SpeakerResumeLabels.keptPauses(both, replacing: 1, of: 3, meetingStart: start) == both)
    }
}
