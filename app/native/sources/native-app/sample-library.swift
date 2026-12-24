// ───────────────────────────────────────────────────────────────
// MODULE: Sample Library
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// One debug-only invented library that Xcode previews and the screenshot reference renders share.
// Everything reads a temporary store and config, an injected credential vault and invented
// calendars, so nothing here reaches the operator's library, Keychain or home folders.
#if DEBUG
import AppKit
import AVFoundation
import Foundation
import TranscriberCore

enum SampleLibraryError: LocalizedError {
    case missingPerson(String)
    case missingAudioFormat
    case missingAudioBuffer

    var errorDescription: String? {
        switch self {
        case .missingPerson(let name):
            return "The sample library did not store \(name)."
        case .missingAudioFormat:
            return "The sample library could not create its audio format."
        case .missingAudioBuffer:
            return "The sample library could not create its audio buffer."
        }
    }
}

/// Keeps credentials in memory so previews and renders never reach the login Keychain.
private final class SampleCredentialVault: CredentialVault, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: Data] = [:]

    func read(_ account: String) throws -> Data? {
        lock.lock()
        defer { lock.unlock() }
        return values[account]
    }

    func write(_ data: Data, account: String) throws {
        lock.lock()
        defer { lock.unlock() }
        values[account] = data
    }

    func remove(_ account: String) throws {
        lock.lock()
        defer { lock.unlock() }
        values.removeValue(forKey: account)
    }
}

/// A controller over a temporary store and config, seeded with invented meetings, a folder,
/// dictations, people with stored voices and dictionary words. Nothing here reads or writes the
/// operator's library.
@MainActor
struct SampleLibrary {
    let controller: TranscriberController
    let store: DictationStore
    let support: URL
    let openMeetingID: Int64
    let transcriptMeetingID: Int64
    let playerMeetingID: Int64
    let recordingMeetingID: Int64
    let processingMeetingID: Int64
    let recordingPath: String

    /// Fixed dates in the past, so no row reads as upcoming and grouping is stable within a day.
    static let base = Date(timeIntervalSince1970: 1_760_000_000)

    static let meetingTitles = [
        "Zorvane quarterly planning", "Quillet design review", "Brennix Labs onboarding",
        "Telodo roadmap sync", "Fen-Karu launch retro", "Silparth hiring loop",
    ]

    static let clientFolderName = "Client projects"

    static let folderBrowserPeople = [
        "Avery Quinn", "Jordan Vale", "Sam Ortega", "Riley Park", "Casey Moreno", "Harper Ines",
    ]

    static let people = ["Avery Quinn", "Jordan Vale", "Sam Ortega"]

    /// A long invented attendee list, as a calendar invite with bare addresses gives it.
    static let manyPeople = [
        "Avery Quinn", "jordan.vale@example.com", "sam_ortega@example.com", "riley.park@example.com",
        "Casey Moreno", "drew.lindqvist@example.com", "morgan.tate@example.com", "Harper Ines",
    ]

    /// Notes long enough to run past the pane, with every block the meeting page draws.
    static let longNotes = """
    ## Summary
    The team agreed to ship the **Quillet beta** on Friday and to collect feedback for *two weeks*.

    > Ship to the design partners first, then widen once the export path is settled.

    ## Decisions
    - Ship the beta to the design partners first.
    - Keep the old export path until the migration finishes.
      - Revisit after the second feedback round.
    - Hold the pricing page until legal signs off.

    ## Action items
    - [ ] Avery drafts the release note.
    - [x] Jordan checks the dictionary import on a clean install.
    - [ ] Sam books the partner calls for next week.
    - [ ] Riley updates the onboarding checklist.

    ## Open questions
    1. Does the export path need a deprecation notice?
    2. Who owns the partner feedback board?

    ## Next steps
    The next review is on Thursday. **Bring the partner list** and the first crash numbers.
    The store page copy is final; the screenshots are still in review and need one more pass.
    """

    /// Notes that use every block and inline form a model summary emits, so one picture shows
    /// how each reads: setext and all six heading levels, rules, the three bullet markers and
    /// their checkboxes, nested ordered and unordered lists, a table with aligned columns, an
    /// escaped pipe, a line break and a long cell, fenced code that stays verbatim, a quote that
    /// holds a list and a checkbox, a hard break, and a loose list item whose paragraph and code
    /// sit under its text.
    static let fullMarkdownNotes = """
    Launch plan
    ===========
    The team agreed to ship the **Quillet beta** on Friday, keep the *old export path* for ***two weeks*** and drop ~~the pricing page~~ for now.
    See [the rollout doc](https://example.com/rollout), run `transcriber-cli meetings list` and check ![the launch chart](https://example.com/chart.png).
    The first line ends with a hard break\\
    and this line follows it directly.

    ## Partner rollout
    ### Scope
    #### Platforms
    ##### Builds
    ###### Notes on builds

    ---

    ## Decisions
    * Ship the beta to the design partners first.
      * Keep the old export path until the migration finishes.
        1. Revisit after the second feedback round.
        2. Close the path once the numbers hold.
    + Hold the pricing page until legal signs off.

    ## Action items
    * [ ] Avery drafts the release note.
    + [x] Jordan checks the dictionary import on a clean install.
    - [ ] Sam books the partner calls for next week.
      - [ ] Riley updates the onboarding checklist.

    1. Freeze the build.

       Hold every merge until the partners sign off.
    1. Send it to the partners.
       ```
       transcriber-cli meetings list --limit 5
       ```
    1. Collect the crash numbers.

    ***

    ## Numbers
    | Area | Owner | Status | Crash rate |
    | :--- | :---: | :--- | ---: |
    | Export | Avery | **On track** | 0.4% |
    | Import | Jordan | Needs the `a|b` fix<br>then a rerun | 1.2% |
    | Sync \\| Backup | Sam | ~~Blocked~~ Ready | 0.0% |
    | Onboarding | Riley | A long cell that wraps, because the checklist has many steps and the partner list is still growing | 2.1% |

    ```swift
    let beta = Release<Build>(name: "Quillet", day: .friday)
    beta.ship(to: partners) // stays **verbatim**, no markdown here
    ```

    ~~~
    | not | a | table |
    - not a list
    ~~~

    > Ship to the design partners first, then widen once the export path is settled.
    > - Do the partners still need the old export path?
    > - [ ] Confirm the crash budget before the second round.

    ___

    ## Next steps
    The next review is on Thursday. **Bring the partner list** and the first crash numbers.
    """

    /// A steady swell for a waveform picture, the same shape the synthetic recording has.
    static let waveformPeaks: [UInt8] = (0..<240).map { index in
        let time = Double(index) / 8
        let envelope = 0.15 + 0.6 * abs(sin(time * 0.9)) * (0.5 + 0.5 * sin(time * 3.1))
        return UInt8(min(255, envelope * 290))
    }

    static let dictationTexts = [
        "Send the Quillet review notes to the design channel before the afternoon sync.",
        "Remind the Telodo team that the roadmap draft is ready for comments.",
        "Book a room for the Fen-Karu retro and add the launch metrics to the agenda.",
        "Draft a short reply to Brennix Labs about the onboarding timeline.",
        "Move the Silparth interview to Thursday and share the scorecard.",
        "Write down the three open questions from the Zorvane planning call.",
        "Check whether the vendor contract renews at the end of the quarter.",
        "Summarize the dictionary import results for the weekly update.",
    ]

    /// Calendars under invented accounts, in the colors of the calendar app's defaults.
    static let calendars: [AvailableCalendar] = [
        AvailableCalendar(id: "fixture-work", title: "Work", sourceTitle: "Jordan Vale",
                          colorHex: "#2B7DE9", typeLabel: "CalDAV"),
        AvailableCalendar(id: "fixture-team", title: "Team", sourceTitle: "Jordan Vale",
                          colorHex: "#59D499", typeLabel: "CalDAV"),
        AvailableCalendar(id: "fixture-holidays", title: "Holidays", sourceTitle: "Subscribed Calendars",
                          colorHex: "#FF9500", typeLabel: "Subscription"),
    ]

    static let calendarReader = CalendarReader(
        availableCalendars: { calendars },
        upcomingEvents: { _, _, _, _ in [] },
        accessStatus: { .fullAccess },
        requestAccess: { true }
    )

    /// Invented Google and Microsoft accounts so the settings renders show the account rows and
    /// their consent controls without reading any real account.
    static let calendarAccounts: [CalendarAccount] = [
        CalendarAccount(id: "google:jordan.vale@example.com", email: "jordan.vale@example.com", provider: .google),
        CalendarAccount(id: "ms:avery.quinn@example.com", email: "avery.quinn@example.com", provider: .microsoft),
    ]

    static func fixedID(_ index: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index))!
    }

    static let promptOnlyTemplateID = "fixture-template-follow-up"
    static let structuredTemplateID = "fixture-template-structured"

    static let promptOnlyTemplate = CustomMeetingTemplate(
        id: promptOnlyTemplateID,
        name: "Follow-up review",
        prompt: "Write a short follow-up with a brief summary and the next steps.",
        icon: "message.fill"
    )

    /// Invented instructions in the shape of a real instruction-only template: one level-two
    /// heading, then level-three headings, of which only three have a model placeholder.
    static let headedTemplatePrompt = """
    Use this structure exactly:

    ## Meeting Summary
    A short overview of the meeting.

    ### In Short
    - Three short bullets.

    ### Action items
    - [ ] Owner and task.

    ### Discussion Points
    - What was discussed.

    ### Decisions Made
    - What was decided.

    ### Notable Quotes
    - One or two lines.
    """

    static let structuredTemplate = CustomMeetingTemplate(
        id: structuredTemplateID,
        name: "Structured review",
        prompt: "Summarize the meeting using the structured skeleton below.",
        icon: "checklist",
        skeleton: "# {{title}}\n\nDate: {{date}}\nAttendees: {{attendees}}\n\n## Summary\n{{summary}}\n\n## Action items\n{{action_items}}\n\n## Decisions\n{{decisions}}\n"
    )

    static let dictionaryWords: [CustomWord] = [
        CustomWord(id: fixedID(1), word: "Zorvane", replacement: nil, addedAt: base, tags: ["Clients"]),
        CustomWord(id: fixedID(2), word: "quillet", replacement: "Quillet", matchingThreshold: 0.92, addedAt: base.addingTimeInterval(10), tags: ["Product", "Clients"]),
        CustomWord(id: fixedID(3), word: "brenix labs", replacement: "Brennix Labs", addedAt: base.addingTimeInterval(20)),
        CustomWord(id: fixedID(4), word: "Telodo", replacement: nil, matchingThreshold: 0.78, addedAt: base.addingTimeInterval(30), tags: ["Team"]),
        CustomWord(id: fixedID(5), word: "fenkaru", replacement: "Fen-Karu", addedAt: base.addingTimeInterval(40), tags: ["Product", "Team", "Clients"]),
        CustomWord(id: fixedID(6), word: "Silparth", replacement: nil, addedAt: base.addingTimeInterval(50)),
    ]

    static let notes = """
    ## Summary
    The team agreed to ship the Quillet beta on Friday and to collect feedback for two weeks.

    ## Decisions
    - Ship the beta to the design partners first.
    - Keep the old export path until the migration finishes.

    ## Action items
    - [ ] Avery drafts the release note.
    - [x] Jordan checks the dictionary import on a clean install.
    """

    static let transcript = """
    [00:00:05] You: Thanks for joining, the goal today is to agree on the beta date.
    [00:00:14] Speaker 1: Friday works if the export path stays as it is.
    [00:00:31] You: Then we keep it until the migration finishes.
    [00:00:48] Speaker 1: I will draft the release note and send it around.
    [00:01:02] You: Great, and someone checks the dictionary import on a clean install.
    [00:01:15] Speaker 2: I can take that one, I still have a clean machine from last week.
    [00:01:29] You: Perfect. Anything else before we close?
    [00:01:36] Speaker 1: Only that the partner list needs a final check.
    """

    /// A saved transcript as an import or a hand edit can leave it: written names as labels,
    /// two turns run together in one line, and a line with no speaker at all.
    static let mixedTranscript = """
    [00:00:05] You: Thanks for joining, the goal today is to agree on the beta date.
    [00:00:14] Speaker 1: Friday works if the export path stays as it is.
    [00:00:31] Avery Lund: Then we keep it until the migration finishes. Jordan Vale: Agreed, I will note it.
    [00:00:48] Jordan Vale: The release note goes out on Thursday.
    the partner list still needs a final check
    """

    /// The manual notes the sample recording meeting starts with, named once so a shot that
    /// replaces them can be reset to them.
    static let recordingManualNotes = "Launch checklist\n- Store page copy\n- Screenshots"

    static let liveTranscript = """
    [04:03] You: Let us start with the launch checklist.
    [12:11] Others: The store page copy is final, the screenshots are still in review.
    [20:36] You: Then the screenshots are the one open item.
    """

    /// Two invented custom templates for the chat skills pictures, one written by hand and one imported.
    static let chatSkillTemplates = [
        CustomMeetingTemplate(id: "fixture-meeting", name: "Meeting", prompt: "## Summary\n## Decisions\n## Action items",
                              icon: "doc.text", summary: "Your general meeting summary layout.", origin: .made),
        CustomMeetingTemplate(id: "fixture-daily", name: "Daily", prompt: "## Yesterday\n## Today\n## Blockers",
                              icon: "sun.max", summary: "Your daily stand-up summary layout.", origin: .imported),
    ]

    static let chatHiddenSkillIDs = ["template-hiring"]

    /// Invented questions for the saved chats of the Chat list pictures.
    static let chatQuestions = [
        "Quarterly planning follow-ups", "Who owns the launch checklist?",
        "Summarize the hiring review", "Draft the follow-up for the Quillet design review",
        "Which risks came up in the Telodo roadmap sync?", "What did the Brennix Labs team ask for?",
        "List the hiring loop feedback for Silparth", "When is the Fen-Karu launch retro due?",
        "What changed in the quarterly planning budget?", "Who presents at the next design review?",
        "Compare the two planning sessions", "Which action items are overdue?",
    ]

    /// Installs the two invented custom templates, one prompt-only and one structured, and makes
    /// the structured template the default.
    static func installCustomTemplates(in controller: TranscriberController) {
        _ = controller.updateConfig {
            $0.customMeetingTemplates = [promptOnlyTemplate, structuredTemplate]
            $0.defaultMeetingTemplateID = structuredTemplateID
        }
    }

    /// Builds a fresh library over a temporary support folder and an in-memory vault for a
    /// SwiftUI preview, with its state synchronized.
    static func preview() -> SampleLibrary {
        preview { _ in }
    }

    /// Builds a fresh preview library and runs the preview's page setup before returning it.
    static func preview(_ prepare: (SampleLibrary) -> Void) -> SampleLibrary {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-preview-\(UUID().uuidString)", isDirectory: true)
        do {
            let library = try make(support: support, vault: SampleCredentialVault())
            library.controller.syncAppState()
            prepare(library)
            return library
        } catch {
            fatalError("The sample library could not be built: \(error)")
        }
    }

    /// Builds the invented library over the given support folder with the injected credential
    /// vault. An empty build seeds no content and no dictionary words.
    static func make(support: URL, vault: any CredentialVault, empty: Bool = false) throws -> SampleLibrary {
        _ = NSApplication.shared
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        let configStore = ConfigStore(supportDirectory: support, vault: vault)
        configStore.save(AppConfig())
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: configStore
        )
        // Invented calendars and no events, so no preview or picture reads this Mac's calendars.
        controller.calendarReader = calendarReader
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: calendarAccounts)
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.microsoftCalendarConfiguredProvider = { true }
        controller.microsoftCalendarClientIDProvider = { "fixture-client-id" }
        controller.refreshCalendarAccounts()
        var openMeetingID: Int64 = 0
        var transcriptMeetingID: Int64 = 0
        var playerMeetingID: Int64 = 0
        var recordingMeetingID: Int64 = 0
        var processingMeetingID: Int64 = 0
        var recordingPath = ""
        if !empty {
            let seeded = try seed(store: store, support: support)
            openMeetingID = seeded.openMeetingID
            transcriptMeetingID = seeded.transcriptMeetingID
            playerMeetingID = seeded.playerMeetingID
            recordingMeetingID = seeded.recordingMeetingID
            processingMeetingID = seeded.processingMeetingID
            recordingPath = seeded.recordingPath
        }
        controller.updateConfig {
            $0.customWords = empty ? [] : dictionaryWords
            $0.dictionarySuggestions = []
            $0.agentTerminalFolder = "/private/tmp/synthetic-agent-folder"
            $0.agentTerminalSkillFolder = "/private/tmp/synthetic-skill-folder"
        }
        DictionaryBrowserState.shared.query = DictionaryQuery()
        return SampleLibrary(
            controller: controller,
            store: store,
            support: support,
            openMeetingID: openMeetingID,
            transcriptMeetingID: transcriptMeetingID,
            playerMeetingID: playerMeetingID,
            recordingMeetingID: recordingMeetingID,
            processingMeetingID: processingMeetingID,
            recordingPath: recordingPath
        )
    }

    private struct Seeded {
        let openMeetingID: Int64
        let transcriptMeetingID: Int64
        let playerMeetingID: Int64
        let recordingMeetingID: Int64
        let processingMeetingID: Int64
        let recordingPath: String
    }

    private static func seed(store: DictationStore, support: URL) throws -> Seeded {
        let folderID = try store.createFolder(name: clientFolderName)
        var ids: [Int64] = []
        for (index, title) in meetingTitles.enumerated() {
            let start = base.addingTimeInterval(Double(index) * -86_400 - 3_600)
            let id = try store.insertMeeting(
                title: title,
                calendarEventID: nil,
                startTime: start,
                endTime: start.addingTimeInterval(Double(25 + index * 5) * 60),
                rawTranscript: transcript,
                // The fourth meeting has no notes, so it opens on its transcript.
                formattedNotes: index == 3 ? "" : notes,
                micAudioPath: nil,
                systemAudioPath: nil,
                savedRecordingPath: nil,
                folderID: index % 3 == 2 ? folderID : nil
            )
            ids.append(id)
        }
        let openMeetingID = ids[0]
        let transcriptMeetingID = ids[3]

        let recordingPath = try writeSyntheticRecording(in: support)
        let playerStart = base.addingTimeInterval(-7 * 86_400)
        let playerMeetingID = try store.insertMeeting(
            title: "Orvel partner check-in",
            calendarEventID: nil,
            startTime: playerStart,
            endTime: playerStart.addingTimeInterval(1_800),
            rawTranscript: transcript,
            formattedNotes: notes,
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: recordingPath
        )

        let recordingStart = base.addingTimeInterval(600)
        let recordingMeetingID = try store.insertMeeting(
            title: "Halvik launch standup",
            calendarEventID: nil,
            startTime: recordingStart,
            endTime: recordingStart,
            rawTranscript: "",
            formattedNotes: "",
            micAudioPath: nil,
            systemAudioPath: nil
        )
        try store.updateMeetingStatus(id: recordingMeetingID, status: .recording)
        try store.updateMeetingManualNotes(id: recordingMeetingID, manualNotes: recordingManualNotes)

        let processingStart = base.addingTimeInterval(-2 * 3_600)
        let processingMeetingID = try store.insertMeeting(
            title: "Vantor budget review",
            calendarEventID: nil,
            startTime: processingStart,
            endTime: processingStart.addingTimeInterval(1_500),
            rawTranscript: transcript,
            formattedNotes: "",
            micAudioPath: nil,
            systemAudioPath: nil
        )
        try store.updateMeetingStatus(id: processingMeetingID, status: .processing)

        try seedPeople(meetingID: openMeetingID, store: store)

        for (index, text) in dictationTexts.enumerated() {
            let start = base.addingTimeInterval(Double(index) * -5_400)
            _ = try store.insertDictation(
                text: text,
                durationSeconds: Double(6 + index),
                targetAppName: ["Notes", "Mail", "Slack"][index % 3],
                targetAppBundleID: ["com.example.notes", "com.example.mail", "com.example.chat"][index % 3],
                startedAt: start,
                endedAt: start.addingTimeInterval(Double(6 + index))
            )
        }
        return Seeded(
            openMeetingID: openMeetingID,
            transcriptMeetingID: transcriptMeetingID,
            playerMeetingID: playerMeetingID,
            recordingMeetingID: recordingMeetingID,
            processingMeetingID: processingMeetingID,
            recordingPath: recordingPath
        )
    }

    /// Invented people attached to the open meeting, each with one confirmed synthetic voice. The
    /// second comes from a calendar invitation with an address, so the People table shows a name
    /// it can edit beside one Contacts owns.
    private static func seedPeople(meetingID: Int64, store: DictationStore) throws {
        for (index, name) in people.enumerated() {
            let email = index == 1 ? "jordan.vale@example.com" : nil
            try store.attachMeetingParticipant(
                meetingID: meetingID,
                participant: MeetingParticipantDraft(
                    participantIdentifier: email.map { "email:\($0)" } ?? "contact:fixture-\(index)",
                    displayName: name,
                    emailAddress: email
                )
            )
            guard let personID = try store.searchMeetingPeople(query: name).first?.personID else {
                throw SampleLibraryError.missingPerson(name)
            }
            let label = "Speaker \(index + 1)"
            _ = try store.insertSpeakerVoiceprints([
                SpeakerVoiceprint(
                    meetingID: meetingID,
                    route: .system,
                    speakerLabel: label,
                    speakerKey: "system:\(index + 1)",
                    embedding: [Float](repeating: 0.1 + Float(index) * 0.05, count: SpeakerVoiceprintModel.dimension),
                    modelKey: SpeakerVoiceprintModel.currentKey,
                    speechSeconds: 12 + Double(index) * 4,
                    sampleStart: 5,
                    sampleEnd: 17
                )
            ])
            if index < 2 {
                try store.confirmSpeaker(meetingID: meetingID, route: .system, label: label, personID: personID)
            }
        }
    }

    /// Thirty seconds of a swelling and fading tone, so the player has a waveform to draw.
    static func writeSyntheticRecording(in folder: URL) throws -> String {
        let url = folder.appendingPathComponent("synthetic-recording.wav")
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1) else {
            throw SampleLibraryError.missingAudioFormat
        }
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let frames = AVAudioFrameCount(16_000 * 30)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else {
            throw SampleLibraryError.missingAudioBuffer
        }
        buffer.frameLength = frames
        guard let samples = buffer.floatChannelData?[0] else {
            throw SampleLibraryError.missingAudioBuffer
        }
        for index in 0..<Int(frames) {
            let time = Double(index) / 16_000
            let envelope = 0.15 + 0.6 * abs(sin(time * 0.9)) * (0.5 + 0.5 * sin(time * 3.1))
            samples[index] = Float(envelope * sin(2 * .pi * 220 * time))
        }
        try file.write(from: buffer)
        return url.path
    }
}
#endif
