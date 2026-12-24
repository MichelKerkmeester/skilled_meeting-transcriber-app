// ───────────────────────────────────────────────────────────────
// MODULE: People View Model
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore
import Observation

// MARK: - 2. PEOPLE VALUES

struct PersonWithVoice: Sendable, Equatable, Identifiable {
    let personID: String
    let displayName: String
    let sampleCount: Int
    let lastHeardAt: Date
    /// The meetings this person took part in, as a participant, a named speaker or a voice.
    var meetingCount = 0
    /// Contacts owns this name, so it is changed there rather than renamed here.
    var namedByContacts = false
    /// The email address the row shows: the one typed on the People page, otherwise the first
    /// address a calendar invitation or contact stored.
    var email: String? = nil
    var source: MeetingPersonSource = .local
    /// True when `email` was typed on the People page, which no calendar sync replaces.
    var emailIsManual = false
    /// The start of the newest meeting this person took part in, by any route.
    var lastMeetingAt: Date? = nil

    var id: String { personID }

    /// Last met: the newest of the last confirmed voice and the newest meeting, so the column
    /// never shows an older day than the first meeting folded out under the row.
    var lastMetAt: Date { max(lastHeardAt, lastMeetingAt ?? .distantPast) }
}

/// One meeting of the open person, as the detail pane lists it.
struct PersonMeetingRow: Sendable, Equatable, Identifiable {
    let id: Int64
    let title: String
    let date: Date?
}

/// One stored voice sample as plain values, so no vector and no print leaves the read task.
struct PersonVoiceSample: Sendable, Equatable, Identifiable {
    let id: Int64
    let meetingID: Int64
    let meetingTitle: String
    let speakerLabel: String
    let speechSeconds: Double
    let sampleStart: Double?
    let sampleEnd: Double?
    let recordingPath: String?
    let createdAt: Date

    var recordingURL: URL? {
        guard let recordingPath, !recordingPath.isEmpty else { return nil }
        return URL(fileURLWithPath: recordingPath)
    }
}

/// Which recording of a meeting holds the voice of a label.
///
/// A sample keeps its place in the recording of its own session. A resumed meeting has one recording per
/// session, and its row names the newest, so that one would play whoever speaks there at that moment.
struct VoiceSampleRecordings: Sendable {
    private var whole: String?
    private var byLabel: [String: String] = [:]

    init(meeting: MeetingRecord?, store: DictationStore) {
        guard let meeting else { return }
        // Without any text no session stands beside the recording, so the only one is the right one.
        let isOnlyRecording = RecordedSession.count(in: meeting.rawTranscript) == 0
            && (try? store.sessionRecordings(meetingID: meeting.id).isEmpty) == true
        if isOnlyRecording || (try? store.recordingHoldsTranscript(of: meeting)) == true {
            whole = meeting.savedRecordingPath
            return
        }
        let sessions = TranscriptTimeBase.sessions(of: meeting.rawTranscript).map(SpeakerIdentityCapture.transcriptLabels(in:))
        let recordings = [meeting.savedRecordingPath].compactMap { $0 }
            + ((try? store.sessionRecordings(meetingID: meeting.id)) ?? [])
        for path in recordings {
            guard case .at(let index)? = try? store.recordedSession(
                meetingID: meeting.id, path: path, transcript: meeting.rawTranscript
            ), sessions.indices.contains(index) else { continue }
            // A label that two sessions show does not tell which of them the sample comes from.
            for label in sessions[index] where sessions.filter({ $0.contains(label) }).count == 1 {
                byLabel[label] = path
            }
        }
    }

    /// Nil when nothing tells the recording, so that no other voice is played for the sample.
    func path(ofLabel label: String) -> String? { whole ?? byLabel[label] }
}

struct UnnamedVoiceRow: Sendable, Equatable, Identifiable {
    let id: Int64
    let meetingID: Int64
    let meetingTitle: String
    let speakerLabel: String
    let createdAt: Date
    /// Where the voice sits in the meeting's kept recording, so its row can play it.
    var sampleStart: Double? = nil
    var sampleEnd: Double? = nil
    var recordingPath: String? = nil

    var recordingURL: URL? {
        guard let recordingPath, !recordingPath.isEmpty else { return nil }
        return URL(fileURLWithPath: recordingPath)
    }
}

struct VoiceCalibrationSummary: Sendable, Equatable {
    let sampleCount: Int
    let meetingCount: Int
    let rows: [SpeakerThresholdCalibration.Row]
}

/// What the calibration card shows.
enum VoiceCalibrationCard: Equatable {
    case table(VoiceCalibrationSummary)
    case loading
    case failed
    case tooFew
}

struct PeopleSpeakerSwitch: Sendable, Equatable, Identifiable {
    let id: String
    let label: String
    let description: String
}

// MARK: - 2b. EDIT FLOW
/// The one name or address being edited, from its first key until the store has taken it. Only a
/// stored value closes the field: a refused one keeps its text and says why, also when the keyboard
/// has left the cell while the store was answering.
struct PeopleEditFlow: Equatable {
    typealias Edit = TranscriberInlineEdit<PeopleCell>

    /// A value that was not saved, with the reason shown under its field.
    struct Refusal: Equatable {
        let edit: Edit
        let message: String
        /// The store failed and the text itself is fine, so Save stays live.
        var canRetry: Bool { message == PeopleTable.saveFailedMessage }
    }

    enum Step: Equatable {
        /// Nothing to store, the field closed.
        case closed
        /// The same text is on its way to the store.
        case saving
        /// Store this value, then answer with `stored` or `failed`.
        case save(String)
        case refused(String)
    }

    private(set) var edit: Edit?
    private(set) var saving: Edit?
    private(set) var refusal: Refusal?
    /// A refusal that came back while another cell held typed text. It opens again after that one.
    private(set) var waiting: Refusal?

    var isSaving: Bool { edit != nil && saving?.cell == edit?.cell }

    func message(for cell: PeopleCell) -> String? {
        refusal?.edit.cell == cell ? refusal?.message : nil
    }

    /// Opens a cell from its stored value, or with the text that was refused there before.
    mutating func begin(_ cell: PeopleCell, original: String) {
        guard edit?.cell != cell else { return }
        if let refusal, let edit { waiting = Refusal(edit: edit, message: refusal.message) }
        refusal = nil
        if let waiting, waiting.edit.cell == cell {
            edit = waiting.edit
            refusal = waiting
            self.waiting = nil
        } else {
            edit = Edit(cell: cell, original: original)
        }
    }

    mutating func type(_ text: String) {
        guard edit?.text != text else { return }
        edit?.text = text
        refusal = nil
    }

    mutating func revert() {
        edit = edit?.reverted()
        refusal = nil
    }

    /// Drops the open edit. One that waited behind it opens next.
    mutating func close() {
        edit = waiting?.edit
        refusal = waiting
        waiting = nil
    }

    mutating func submit() -> Step {
        guard let open = edit else { return .closed }
        if saving == open { return .saving }
        let value: String
        if open.cell.column == .email {
            switch PeopleTable.emailCommit(text: open.text, original: open.original) {
            case .unchanged:
                close()
                return .closed
            case .invalid(let message): return refuse(open, message)
            case .clear: value = ""
            case .save(let address): value = address
            }
        } else {
            switch open.commit(allowsEmpty: false) {
            case .unchanged:
                close()
                return .closed
            case .refuse: return refuse(open, PeopleTable.emptyNameMessage)
            case .save(let name): value = name
            }
        }
        saving = open
        refusal = nil
        return .save(value)
    }

    private mutating func refuse(_ open: Edit, _ message: String) -> Step {
        refusal = Refusal(edit: open, message: message)
        return .refused(message)
    }

    /// The store took `value`. Text typed while it was saving stays open over the new value.
    /// Returns true when the field closed.
    @discardableResult
    mutating func stored(_ open: Edit, value: String) -> Bool {
        if saving == open { saving = nil }
        guard let now = edit, now.cell == open.cell else { return false }
        if now.text == open.text {
            close()
            return true
        }
        edit = Edit(cell: open.cell, original: value, text: now.text)
        return false
    }

    /// The store refused the edit. Returns true when its field is open with the typed text, false
    /// while another cell with typed text goes first.
    @discardableResult
    mutating func failed(_ open: Edit, message: String) -> Bool {
        if saving == open { saving = nil }
        if let now = edit, now.cell != open.cell, now.isChanged {
            waiting = Refusal(edit: open, message: message)
            return false
        }
        if edit?.cell != open.cell { edit = open }
        refusal = Refusal(edit: open, message: message)
        return true
    }

    /// The edit a reference picture opens with.
    static func rendered(_ edit: Edit, error: String?) -> PeopleEditFlow {
        var flow = PeopleEditFlow()
        flow.edit = edit
        flow.refusal = error.map { Refusal(edit: edit, message: $0) }
        return flow
    }
}

// MARK: - 3. PEOPLE VIEW MODEL

@MainActor
@Observable
final class PeopleViewModel {
    // The People page header and the Settings page render the same setting definitions by
    // these ids, so both write the same config fields.
    nonisolated static let switches: [PeopleSpeakerSwitch] = [
        PeopleSpeakerSwitch(id: "speaker_voice_memory", label: "Remember voices",
            description: "Keeps one voice sample per speaker on this Mac to recognize people later."),
        PeopleSpeakerSwitch(id: "speaker_auto_naming", label: "Name speakers automatically",
            description: "Applies a name only when a voice clearly matches a known person."),
        PeopleSpeakerSwitch(id: "speaker_live_names", label: "Show live speaker names",
            description: "Shows a provisional name while the meeting runs.")
    ]
    /// The line under an empty calibration card. A failed read must not claim the samples are too few.
    nonisolated static func emptyCalibrationNote(failed: Bool) -> String {
        failed
            ? "Calibration could not be computed."
            : "Calibration needs confirmed voice samples from at least two meetings."
    }
    /// The state of the calibration card for what the page knows so far.
    nonisolated static func calibrationCard(
        summary: VoiceCalibrationSummary?,
        failed: Bool,
        peopleLoaded: Bool,
        peopleLoadFailed: Bool,
        peopleCount: Int
    ) -> VoiceCalibrationCard {
        if let summary, summary.meetingCount >= 2, !summary.rows.isEmpty {
            return .table(summary)
        }
        // Without a People read there is nothing to count, so a failed or pending read must not
        // claim the samples are too few. A page with voices and no summary has not replayed yet.
        // A forget clears the summary before its re-read, and a failed re-read starts no replay.
        if failed || (peopleLoadFailed && summary == nil) { return .failed }
        if !peopleLoaded || (summary == nil && peopleCount > 0) { return .loading }
        return .tooFew
    }
    nonisolated static let calibrationFailureMessage = "Calibration could not be computed."
    nonisolated static let calibrationSteps: [Float] = [0.40, 0.45, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75]
    nonisolated static let unnamedVoiceLimit = 20

    let databaseURL: URL
    private let config: @MainActor () -> AppConfig

    /// A person the meetings browser opened People for. They may have no confirmed voice yet, so
    /// the reload adds them to the list rather than leaving the link with nowhere to land.
    var linkedParticipant: MeetingParticipantDraft?
    private(set) var people: [PersonWithVoice] = []
    private(set) var unnamedVoices: [UnnamedVoiceRow] = []
    /// Applied speaker names by meeting, so the empty page knows which transcripts still hold
    /// an unnamed speaker label without reading the store for every render.
    private(set) var speakerNamesByMeeting: [Int64: [String: String]] = [:]
    private(set) var unnamedTruncated = false
    private(set) var selectedPersonID: String?
    private(set) var samples: [PersonVoiceSample] = []
    private(set) var meetings: [PersonMeetingRow] = []
    /// Other people this one may be the same as, by a shared contact or email address.
    private(set) var mergeCandidates: [DuplicateMeetingPeople] = []
    private(set) var calibration: VoiceCalibrationSummary?
    private(set) var calibrationFailed = false
    private(set) var hasLoaded = false
    private(set) var loadFailed = false
    private(set) var hasLoadedSamples = false
    private(set) var samplesFailed = false
    private(set) var errorMessage: String?
    /// The meetings of each person folded out in the table, read when the row opens.
    private(set) var foldedMeetings: [String: [PersonMeetingRow]] = [:]

    // Only the newest calibration run may assign its summary, so a slow earlier run cannot
    // overwrite a fresher one and a forgotten voice is never described after it is gone.
    private var calibrationRun = 0
    // Following name changes starts reads of its own. A read older than one that already landed is
    // dropped, so a caller that awaited a read still finds state at least that fresh.
    private var peopleRun = 0
    private var peopleLanded = 0
    private var samplesRun = 0
    private var samplesLanded = 0

    init(databaseURL: URL, config: @escaping @MainActor () -> AppConfig = { AppConfig() }) {
        self.databaseURL = databaseURL
        self.config = config
    }

    /// Re-reads the people and the open person's samples after every change of a speaker name, until
    /// the caller's task is cancelled. A stop, a meeting view or the review sheet can name or forget a
    /// voice while the page is open, and the page must show what the store now holds. `onListening`
    /// runs once the observer is in place, so a caller can tell a change from now on is seen.
    func followNameChanges(onListening: @MainActor () -> Void = {}) async {
        let (changes, continuation) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let observer = NotificationCenter.default.addObserver(
            forName: SpeakerNameChanges.didChange,
            object: nil,
            queue: nil
        ) { _ in
            continuation.yield(())
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        onListening()
        for await _ in changes {
            guard !Task.isCancelled else { return }
            await reload()
            if let selectedPersonID {
                await loadSamples(personID: selectedPersonID)
            }
        }
    }

    convenience init(controller: TranscriberController) {
        self.init(
            databaseURL: controller.speakerIdentityStore.resolvedDatabaseURL,
            config: { controller.config }
        )
    }

    var calibrationCard: VoiceCalibrationCard {
        Self.calibrationCard(
            summary: calibration,
            failed: calibrationFailed,
            peopleLoaded: hasLoaded,
            peopleLoadFailed: loadFailed,
            peopleCount: people.count
        )
    }

    var selectedPerson: PersonWithVoice? {
        people.first { $0.personID == selectedPersonID }
    }

    /// Re-reads the people and the voices nobody has named yet. A failed read keeps what is shown.
    func reload() async {
        peopleRun += 1
        let run = peopleRun
        let url = databaseURL
        // One row beyond the shown limit proves more voices follow, so the note appears only
        // when rows are actually held back.
        let linked = linkedParticipant
        let fetchLimit = Self.unnamedVoiceLimit + 1
        // A voice print carries an embedding vector, so every read stays inside the detached
        // task: only these plain rows cross back, and no vector is kept on the model.
        do {
            let loaded = try await Task.detached(priority: .userInitiated) {
                () -> ([PersonWithVoice], [UnnamedVoiceRow], [Int64: [String: String]]) in
                let store = DictationStore(databaseURL: url)
                let counts = try store.meetingCountsByPerson()
                let contactNamed = try store.contactNamedPeople()
                let facts = try store.meetingPersonFacts()
                let lastMeetings = try store.lastMeetingStartByPerson()
                let speakerNames = try store.speakerDisplayNamesByMeeting()
                var people = try store.peopleWithVoices().map { person in
                    PersonWithVoice(
                        personID: person.personID,
                        displayName: person.displayName,
                        sampleCount: person.sampleCount,
                        lastHeardAt: person.lastHeardAt,
                        meetingCount: counts[person.personID] ?? 0,
                        namedByContacts: contactNamed.contains(person.personID),
                        email: facts[person.personID]?.email,
                        source: facts[person.personID]?.source ?? .local,
                        emailIsManual: facts[person.personID]?.emailIsManual ?? false,
                        lastMeetingAt: lastMeetings[person.personID]
                    )
                }
                // A participant can be linked before they have a confirmed voice.
                if let linked, let id = linked.personID, !people.contains(where: { $0.personID == id }),
                   let latest = try store.personMeetings(personID: id, limit: 1).first {
                    people.append(PersonWithVoice(personID: id, displayName: linked.displayName,
                                                  sampleCount: 0, lastHeardAt: MeetingBrowserLogic.parseDate(latest.startTime) ?? .distantPast,
                                                  meetingCount: counts[id] ?? 0, namedByContacts: contactNamed.contains(id),
                                                  email: facts[id]?.email, source: facts[id]?.source ?? .local,
                                                  emailIsManual: facts[id]?.emailIsManual ?? false,
                                                  lastMeetingAt: lastMeetings[id]))
                }
                var meetings: [Int64: (title: String, recordings: VoiceSampleRecordings)] = [:]
                func meetingEntry(_ meetingID: Int64) -> (title: String, recordings: VoiceSampleRecordings) {
                    if let cached = meetings[meetingID] { return cached }
                    let record = try? store.meeting(id: meetingID)
                    let trimmed = record?.title.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    let entry = (
                        title: trimmed.isEmpty ? "Untitled meeting" : trimmed,
                        recordings: VoiceSampleRecordings(meeting: record, store: store)
                    )
                    meetings[meetingID] = entry
                    return entry
                }
                let unnamed = try store.unnamedVoiceprints()
                    .filter { $0.id != nil }
                    .prefix(fetchLimit)
                    .compactMap { voiceprint -> UnnamedVoiceRow? in
                        guard let id = voiceprint.id else { return nil }
                        let entry = meetingEntry(voiceprint.meetingID)
                        return UnnamedVoiceRow(
                            id: id,
                            meetingID: voiceprint.meetingID,
                            meetingTitle: entry.title,
                            speakerLabel: voiceprint.speakerLabel,
                            createdAt: voiceprint.createdAt,
                            sampleStart: voiceprint.sampleStart,
                            sampleEnd: voiceprint.sampleEnd,
                            recordingPath: entry.recordings.path(ofLabel: voiceprint.speakerLabel)
                        )
                    }
                return (people, unnamed, speakerNames)
            }.value
            guard run > peopleLanded else { return }
            peopleLanded = run
            people = loaded.0
            unnamedVoices = Array(loaded.1.prefix(Self.unnamedVoiceLimit))
            speakerNamesByMeeting = loaded.2
            unnamedTruncated = loaded.1.count > Self.unnamedVoiceLimit
            errorMessage = nil
            hasLoaded = true
            loadFailed = false
            if let selectedPersonID, !people.contains(where: { $0.personID == selectedPersonID }) {
                self.selectedPersonID = nil
                clearDetail()
            }
        } catch {
            guard run > peopleLanded else { return }
            peopleLanded = run
            loadFailed = true
            errorMessage = "Voices could not be loaded."
        }
    }

    /// Picks the person whose samples the page shows. A nil choice clears the detail list.
    func select(personID: String?) async {
        selectedPersonID = personID
        clearDetail()
        // A failed People read leaves an outdated list on screen, and its note is the only marker.
        if !loadFailed { errorMessage = nil }
        guard let personID else { return }
        await loadSamples(personID: personID)
    }

    private func clearDetail() {
        samples = []
        meetings = []
        mergeCandidates = []
        hasLoadedSamples = false
        samplesFailed = false
    }

    private func loadSamples(personID: String) async {
        samplesRun += 1
        let run = samplesRun
        let url = databaseURL
        if !loadFailed { errorMessage = nil }
        do {
            let loaded = try await Task.detached(priority: .userInitiated) {
                () -> ([PersonVoiceSample], [PersonMeetingRow], [DuplicateMeetingPeople]) in
                let store = DictationStore(databaseURL: url)
                let personMeetings = try store.personMeetings(personID: personID).map { meeting in
                    PersonMeetingRow(id: meeting.meetingID, title: meeting.title.isEmpty ? "Untitled meeting" : meeting.title,
                                     date: MeetingBrowserLogic.parseDate(meeting.startTime))
                }
                // A merge needs a shared contact or email, which only these pairs carry.
                let candidates = try store.duplicateMeetingPeople().filter {
                    $0.first.personID == personID || $0.second.personID == personID
                }
                let rows = try store.voiceSamples(personID: personID).filter { $0.id != nil }
                var meetings: [Int64: (title: String, recordings: VoiceSampleRecordings)] = [:]
                func meetingEntry(_ meetingID: Int64) -> (title: String, recordings: VoiceSampleRecordings) {
                    if let cached = meetings[meetingID] { return cached }
                    let record = try? store.meeting(id: meetingID)
                    let trimmed = record?.title.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    let entry = (
                        title: trimmed.isEmpty ? "Untitled meeting" : trimmed,
                        recordings: VoiceSampleRecordings(meeting: record, store: store)
                    )
                    meetings[meetingID] = entry
                    return entry
                }
                let samples = rows.compactMap { voiceprint -> PersonVoiceSample? in
                    guard let id = voiceprint.id else { return nil }
                    let entry = meetingEntry(voiceprint.meetingID)
                    return PersonVoiceSample(
                        id: id,
                        meetingID: voiceprint.meetingID,
                        meetingTitle: entry.title,
                        speakerLabel: voiceprint.speakerLabel,
                        speechSeconds: voiceprint.speechSeconds,
                        sampleStart: voiceprint.sampleStart,
                        sampleEnd: voiceprint.sampleEnd,
                        recordingPath: entry.recordings.path(ofLabel: voiceprint.speakerLabel),
                        createdAt: voiceprint.createdAt
                    )
                }
                return (samples, personMeetings, candidates)
            }.value
            // A person picked while this read ran owns the list now, so the late answer is dropped.
            guard selectedPersonID == personID, run > samplesLanded else { return }
            samplesLanded = run
            samples = loaded.0
            meetings = loaded.1
            mergeCandidates = loaded.2
            hasLoadedSamples = true
            samplesFailed = false
        } catch {
            // A failure belongs to the person that was read, so a later choice keeps its own state.
            guard selectedPersonID == personID, run > samplesLanded else { return }
            samplesLanded = run
            samplesFailed = true
            errorMessage = "Voice samples could not be loaded."
        }
    }

    func deleteSample(id: Int64) async {
        let url = databaseURL
        let config = self.config()
        let personID = selectedPersonID
        // A successful reload clears the message, so a failure is reported after it.
        var failure: String?
        do {
            try await Task.detached(priority: .userInitiated) {
                guard let personID else {
                    // A sample list belongs to one selected person, so this is a fallback.
                    try DictationStore(databaseURL: url).deleteVoiceSample(id: id)
                    return
                }
                try SpeakerAssignmentService(
                    store: DictationStore(databaseURL: url),
                    config: { config }
                ).removeVoiceSample(id: id, personID: personID)
            }.value
        } catch {
            failure = "That sample could not be deleted."
        }
        // The sample is gone from the store, so a follow-up read that fails must not show it again.
        if failure == nil {
            samples.removeAll { $0.id == id }
        }
        await reload()
        if let selectedPersonID {
            await loadSamples(personID: selectedPersonID)
        }
        if let failure {
            errorMessage = failure
        }
    }

    /// Forgets every stored sample of one person. The detail page stays open when the write fails.
    @discardableResult
    func forgetVoices(personID: String) async -> Bool {
        let url = databaseURL
        let config = self.config()
        var failure: String?
        do {
            try await Task.detached(priority: .userInitiated) {
                try SpeakerAssignmentService(
                    store: DictationStore(databaseURL: url),
                    config: { config }
                ).forgetVoices(personID: personID)
            }.value
        } catch {
            failure = "That voice could not be forgotten."
        }
        if failure == nil, selectedPersonID == personID {
            selectedPersonID = nil
            clearDetail()
        }
        await reload()
        if let failure {
            // Nothing was removed, so the summary still describes the stored samples.
            errorMessage = failure
            return false
        }
        calibration = nil
        calibrationFailed = false
        calibrationRun += 1
        return true
    }

    func forgetAllVoices() async {
        let url = databaseURL
        var failure: String?
        do {
            try await Task.detached(priority: .userInitiated) {
                try DictationStore(databaseURL: url).forgetAllVoices()
            }.value
        } catch {
            failure = "Voices could not be forgotten."
        }
        // A failed write removed nothing, so the selection, the samples and the summary still describe stored voices.
        if failure == nil {
            selectedPersonID = nil
            clearDetail()
            calibration = nil
            calibrationFailed = false
            calibrationRun += 1
        }
        await reload()
        if let failure {
            errorMessage = failure
        }
    }

    /// Reads the meetings a person folds out under their row, newest first, as the pane once listed
    /// them. A failed read folds out nothing and leaves the page note to say so.
    func loadFoldedMeetings(personID: String, limit: Int = PeopleTable.foldedMeetingLimit) async {
        let url = databaseURL
        do {
            let rows = try await Task.detached(priority: .userInitiated) { () -> [PersonMeetingRow] in
                try DictationStore(databaseURL: url).personMeetings(personID: personID, limit: limit).map { meeting in
                    PersonMeetingRow(id: meeting.meetingID, title: meeting.title.isEmpty ? "Untitled meeting" : meeting.title,
                                     date: MeetingBrowserLogic.parseDate(meeting.startTime))
                }
            }.value
            foldedMeetings[personID] = rows
        } catch {
            foldedMeetings[personID] = nil
            errorMessage = "The meetings of this person could not be loaded."
        }
    }

    /// Forgets the meetings of a row folded back in, so the next fold reads them fresh.
    func dropFoldedMeetings(personID: String) {
        foldedMeetings[personID] = nil
    }

    /// The sample a person's row plays: the newest, from the open person's list when it is
    /// loaded, or read on its own for any other row, so Space and the play button work on a row
    /// without waiting for a selection to load.
    func firstSample(personID: String) async -> PersonVoiceSample? {
        if selectedPersonID == personID, hasLoadedSamples { return samples.first }
        let url = databaseURL
        return try? await Task.detached(priority: .userInitiated) { () -> PersonVoiceSample? in
            let store = DictationStore(databaseURL: url)
            guard let voiceprint = try store.voiceSamples(personID: personID).first(where: { $0.id != nil }),
                  let id = voiceprint.id else { return nil }
            let record = try? store.meeting(id: voiceprint.meetingID)
            let title = record?.title.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return PersonVoiceSample(
                id: id,
                meetingID: voiceprint.meetingID,
                meetingTitle: title.isEmpty ? "Untitled meeting" : title,
                speakerLabel: voiceprint.speakerLabel,
                speechSeconds: voiceprint.speechSeconds,
                sampleStart: voiceprint.sampleStart,
                sampleEnd: voiceprint.sampleEnd,
                recordingPath: VoiceSampleRecordings(meeting: record, store: store)
                    .path(ofLabel: voiceprint.speakerLabel),
                createdAt: voiceprint.createdAt
            )
        }.value
    }

    /// What stands under a field the store refused: the reason when the value is at fault, else that
    /// this Mac could not save it.
    nonisolated static func saveFailure(_ error: Error) -> String {
        if let refused = error as? DictationStoreError {
            switch refused {
            case .invalidPersonName, .personNamedByContacts, .personRenameTaken, .invalidPersonEmail:
                return refused.errorDescription ?? PeopleTable.saveFailedMessage
            default: break
            }
        }
        return PeopleTable.saveFailedMessage
    }

    /// Fills the page for a reference picture, without a read of the store.
    func show(_ content: PeopleRenderContent) {
        switch content {
        case .loading: break
        case .failed:
            loadFailed = true
            errorMessage = "Voices could not be loaded."
        case .rows(let people, let unnamed):
            self.people = people
            unnamedVoices = unnamed
            hasLoaded = true
        }
    }

    /// Renames one person. Returns the reason when the store refuses, and nil once the new name is stored.
    func rename(personID: String, to name: String) async -> String? {
        let url = databaseURL
        do {
            try await Task.detached(priority: .userInitiated) {
                try DictationStore(databaseURL: url).renamePerson(personID: personID, to: name)
            }.value
        } catch {
            return Self.saveFailure(error)
        }
        if let linked = linkedParticipant, linked.personID == personID {
            linkedParticipant = MeetingParticipantDraft(participantIdentifier: linked.participantIdentifier,
                                                       displayName: name, personID: personID)
        }
        await reload()
        return nil
    }

    /// Sets or clears the email address typed for a person. Returns the reason when the store
    /// refuses, and nil once the address is stored and the people are read again.
    func setEmail(personID: String, to email: String) async -> String? {
        let url = databaseURL
        do {
            try await Task.detached(priority: .userInitiated) {
                try DictationStore(databaseURL: url).setManualEmail(personID: personID, to: email)
            }.value
        } catch {
            return Self.saveFailure(error)
        }
        await reload()
        return nil
    }

    /// Merges two people who share a contact or an email address, keeping `targetID` and its name.
    /// Returns the reason when the store refuses, and nil once the merge is stored.
    func merge(targetID: String, sourceID: String) async -> String? {
        let url = databaseURL
        do {
            try await Task.detached(priority: .userInitiated) {
                try DictationStore(databaseURL: url).mergeMeetingPeople(targetID: targetID, sourceID: sourceID)
            }.value
        } catch {
            return (error as? LocalizedError)?.errorDescription ?? "These people could not be merged."
        }
        await reload()
        if selectedPersonID == sourceID {
            await select(personID: targetID)
        } else if let selectedPersonID {
            await loadSamples(personID: selectedPersonID)
        }
        return nil
    }

    /// Replays the naming thresholds over every confirmed sample and keeps only the summary.
    func loadCalibration(margin: Double) async {
        calibrationRun += 1
        let run = calibrationRun
        let url = databaseURL
        let steps = Self.calibrationSteps
        let stepMargin = Float(margin)
        // The replay must use the speech floors the live matcher uses, or a rate would describe
        // a threshold that no meeting is ever named by.
        let config = self.config()
        do {
            let summary = try await Task.detached(priority: .userInitiated) { () -> VoiceCalibrationSummary in
                let store = DictationStore(databaseURL: url)
                var samples: [SpeakerThresholdCalibration.Sample] = []
                for person in try store.peopleWithVoices() {
                    for sample in try store.voiceSamples(personID: person.personID) {
                        samples.append(
                            SpeakerThresholdCalibration.Sample(
                                meetingID: sample.meetingID,
                                personID: person.personID,
                                embedding: sample.embedding,
                                modelKey: sample.modelKey,
                                speechSeconds: sample.speechSeconds
                            )
                        )
                    }
                }
                let rows = SpeakerThresholdCalibration.leaveOneMeetingOut(
                    samples: samples,
                    steps: steps,
                    margin: stepMargin,
                    minimumSuggestSeconds: config.speakerMinimumSuggestSeconds,
                    minimumTeachSeconds: config.speakerMinimumTeachSeconds
                )
                return VoiceCalibrationSummary(
                    sampleCount: samples.count,
                    meetingCount: Set(samples.map(\.meetingID)).count,
                    rows: rows
                )
            }.value
            guard run == calibrationRun else { return }
            calibration = summary
            calibrationFailed = false
            // A replay that worked takes back the note an earlier failed replay left.
            if errorMessage == Self.calibrationFailureMessage { errorMessage = nil }
        } catch {
            guard run == calibrationRun else { return }
            calibration = nil
            calibrationFailed = true
            errorMessage = Self.calibrationFailureMessage
        }
    }
}
