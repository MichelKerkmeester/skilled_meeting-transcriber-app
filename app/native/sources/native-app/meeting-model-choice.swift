// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Model Choice
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import TranscriberCore

// MARK: - 2. FINAL MODEL
/// The model that writes the finished transcript of a whole recording.
enum MeetingFinalModel: Equatable, Sendable {
    case local(BackendOption)
    case mistral

    static let mistralID = MistralTranscription.providerID + ":" + MistralTranscription.fileModel

    /// Stable across launches, and what a meeting stores as the model that made its transcript.
    var id: String {
        switch self {
        case .local(let option): return Self.id(for: option)
        case .mistral: return Self.mistralID
        }
    }

    static func id(for option: BackendOption) -> String { option.backend + ":" + option.model }

    init?(id: String) {
        if id == Self.mistralID { self = .mistral; return }
        guard let option = BackendOption.all.first(where: { Self.id(for: $0) == id }) else { return nil }
        self = .local(option)
    }

    var label: String {
        switch self {
        case .local(let option): return option.label
        case .mistral: return MistralTranscription.fileModelLabel
        }
    }

    var isHosted: Bool { self == .mistral }

    /// The name of the model behind a stored id. A model this version no longer lists keeps the
    /// name it was stored under, so an old meeting still says what made its transcript.
    static func label(forStoredID id: String?) -> String? {
        guard let id, !id.isEmpty else { return nil }
        if let model = MeetingFinalModel(id: id) { return model.label }
        return id.split(separator: ":", maxSplits: 1).last.map(String.init)
    }
}

// MARK: - 3. LIVE MODEL
/// The model that writes text while a meeting runs.
enum MeetingLiveModel: Equatable, Hashable, Sendable {
    case off
    case backend(MeetingLiveCaptionBackend)

    static let offID = "off"

    var id: String {
        switch self {
        case .off: return Self.offID
        case .backend(let backend): return backend.rawValue
        }
    }

    init?(id: String) {
        if id == Self.offID { self = .off; return }
        guard let backend = MeetingLiveCaptionBackend(rawValue: id) else { return nil }
        self = .backend(backend)
    }

    /// The one name every list, control, note and page uses, short enough for a chip.
    var label: String {
        switch self {
        case .off: return MeetingModelCopy.offTitle
        case .backend(let backend): return backend.label
        }
    }

    var isHosted: Bool {
        if case .backend(let backend) = self { return backend.isHosted }
        return false
    }

    var producesFinalTranscript: Bool {
        if case .backend(let backend) = self { return backend.producesFinalTranscript }
        return false
    }
}

extension AppConfig {
    /// The live model new meetings start with.
    var defaultMeetingLiveModel: MeetingLiveModel {
        enableLiveStreamingPartials ? .backend(resolvedMeetingLiveCaptionBackend) : .off
    }
}

// MARK: - 4. CHOICE
/// What a person picked for one meeting. An empty side follows the default.
struct MeetingModelChoice: Codable, Equatable, Sendable {
    var finalID: String?
    var liveID: String?

    var isEmpty: Bool { finalID == nil && liveID == nil }

    /// Each side of this choice, or the other's side where this one has none.
    func over(_ other: MeetingModelChoice?) -> MeetingModelChoice {
        MeetingModelChoice(finalID: finalID ?? other?.finalID, liveID: liveID ?? other?.liveID)
    }

    /// What is left without the sides that send audio away.
    var localOnly: MeetingModelChoice {
        MeetingModelChoice(
            finalID: finalID.flatMap { MeetingFinalModel(id: $0)?.isHosted == true ? nil : $0 },
            liveID: liveID.flatMap { MeetingLiveModel(id: $0)?.isHosted == true ? nil : $0 }
        )
    }
}

/// Which meeting a choice made beforehand belongs to.
enum MeetingModelChoiceTarget: Equatable, Hashable, Sendable {
    /// The next meeting started without a calendar event.
    case nextMeeting
    /// One calendar event under its `CalendarAnswers.key`, which tells the occurrences of a series apart.
    case event(key: String, end: Date)
    /// A meeting that was recorded before, so resuming it keeps what was picked for it.
    case meeting(id: Int64)

    static func event(_ event: UnifiedCalendarEvent) -> MeetingModelChoiceTarget {
        .event(key: CalendarAnswers.key(event), end: event.endDate)
    }

    var key: String {
        switch self {
        case .nextMeeting: return MeetingModelChoices.nextMeetingKey
        case .event(let key, _): return key
        case .meeting(let id): return MeetingModelChoices.meetingPrefix + String(id)
        }
    }
}

// MARK: - 5. STORED CHOICES
/// Choices made before a meeting starts. They live in the settings file, so they survive a
/// restart, and an event's choice is dropped once the event is over.
struct MeetingModelChoices: Codable, Equatable, Sendable {
    static let nextMeetingKey = "next-meeting"
    static let meetingPrefix = "meeting:"
    /// Recorded meetings with a pick of their own that are remembered, the newest first.
    static let meetingLimit = 200
    /// A meeting can start late or run over, so its choice outlives the scheduled end by a day.
    static let retention: TimeInterval = 24 * 60 * 60

    struct Entry: Codable, Equatable, Sendable {
        var choice: MeetingModelChoice
        var expiresAt: Date?
        /// All that the meeting was known by when it was last listed. After a restart, or while an account
        /// does not answer, nothing else tells that another calendar's copy is the same meeting.
        var copies: Set<String>?
    }

    private(set) var entries: [String: Entry] = [:]

    init() {}

    init(from decoder: Decoder) throws {
        entries = try decoder.singleValueContainer().decode([String: Entry].self)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(entries)
    }

    func choice(for target: MeetingModelChoiceTarget) -> MeetingModelChoice? {
        choice(occurrenceKey: target.key)
    }

    /// The choice for one occurrence, whichever calendar's copy of it was picked for. The occurrences of a
    /// series can share one event id, so only an exact key counts: a choice for next week must never start today.
    func choice(occurrenceKey: String?) -> MeetingModelChoice? {
        guard let occurrenceKey else { return nil }
        return (entries[occurrenceKey] ?? holder(of: occurrenceKey).flatMap { entries[$0] })?.choice
    }

    /// The copy that holds the choice of a meeting which is also known by this key.
    private func holder(of key: String) -> String? {
        entries.keys.sorted().first { entries[$0]?.copies?.contains(key) == true }
    }

    /// `copies` is all that the meeting is known by, so the choice is found from each of its copies.
    mutating func set(_ choice: MeetingModelChoice?, for target: MeetingModelChoiceTarget, copies: Set<String> = []) {
        // A pick or a reset holds for the meeting, so none stays under another copy to come back later.
        for (key, entry) in entries where key != target.key && entry.copies?.contains(target.key) == true { entries[key] = nil }
        guard let choice, !choice.isEmpty else {
            entries[target.key] = nil
            return
        }
        let known = copies.union(entries[target.key]?.copies ?? [])
        defer { if !known.isEmpty { entries[target.key]?.copies = known } }
        switch target {
        case .nextMeeting:
            entries[target.key] = Entry(choice: choice)
        case .event(_, let end):
            entries[target.key] = Entry(choice: choice, expiresAt: end.addingTimeInterval(Self.retention))
        case .meeting:
            entries[target.key] = Entry(choice: choice)
            forgetOldestMeetings()
        }
    }

    /// Moves the choice for one occurrence along with it, after its calendar gave it another time. What
    /// was picked at the new time wins. Either way nothing stays behind that could come back later.
    mutating func move(from key: String, to event: UnifiedCalendarEvent) {
        let target = MeetingModelChoiceTarget.event(event)
        guard target.key != key, let entry = entries.removeValue(forKey: key),
              entries[target.key] == nil else { return }
        set(entry.choice, for: target)
    }

    private mutating func forgetOldestMeetings() {
        let ids = entries.keys.filter { $0.hasPrefix(Self.meetingPrefix) }
            .compactMap { Int64($0.dropFirst(Self.meetingPrefix.count)) }
        for id in ids.sorted(by: >).dropFirst(Self.meetingLimit) { entries[Self.meetingPrefix + String(id)] = nil }
    }

    /// Takes the hosted side out of every choice, for when the connection is removed.
    mutating func dropHosted() {
        entries = entries.compactMapValues { entry in
            var entry = entry
            entry.choice = entry.choice.localOnly
            return entry.choice.isEmpty ? nil : entry
        }
    }

    /// Moves each choice to the copy that its meeting is listed as now, given all that each listed
    /// meeting is known by. A calendar that reports a move first puts its own copy in the list. The
    /// end follows too, so a choice for a meeting that moved to another day lives until then. When two copies
    /// were picked for apart, each side comes from the listed one, and from the other where that has none.
    mutating func follow(_ events: [UnifiedCalendarEvent], known: [String: Set<String>]) {
        guard entries.values.contains(where: { $0.expiresAt != nil }) else { return }
        for event in events {
            let key = CalendarAnswers.key(event)
            let names = known[key] ?? []
            // An earlier version stored the choice under the identity of the copy that was shown.
            let own = [event.resolvedCalendarOccurrence.identityKey] + names.sorted()
            let remembered = entries.keys.sorted().filter { entries[$0]?.copies?.isDisjoint(with: names.union([key])) == false }
            for former in own + remembered where former != key && known[former] == nil && entries[former]?.expiresAt != nil {
                guard let earlier = entries.removeValue(forKey: former) else { continue }
                var entry = entries[key] ?? earlier
                entry.choice = entry.choice.over(earlier.choice)
                entry.copies = (entry.copies ?? []).union(earlier.copies ?? []).union([former])
                entries[key] = entry
            }
            guard var entry = entries[key] else { continue }
            entry.expiresAt = event.endDate.addingTimeInterval(Self.retention)
            // A copy that is listed on its own is another meeting now.
            let copies = (entry.copies ?? []).union(names).filter { $0 == key || known[$0] == nil }
            entry.copies = copies.isEmpty ? nil : copies
            entries[key] = entry
        }
    }

    /// Drops the one-time choice for a meeting without an event, once one started with it.
    mutating func consumeNextMeeting() { entries[Self.nextMeetingKey] = nil }

    mutating func prune(now: Date = Date()) {
        entries = entries.filter { ($0.value.expiresAt ?? .distantFuture) > now }
    }
}

// MARK: - 6. AVAILABILITY
/// Why a model cannot run now, with the one step that fixes it.
enum MeetingModelAvailability: Equatable, Sendable {
    case ready
    case notDownloaded
    case notConnected
    case blocked(String)

    var isReady: Bool { self == .ready }

    var reason: String? {
        switch self {
        case .ready: return nil
        case .notDownloaded: return "Not downloaded"
        case .notConnected: return "Mistral is not connected"
        case .blocked(let reason): return reason
        }
    }
}

/// The rules every use of Mistral shares, so dictation, live text and finished transcripts can
/// never disagree about when audio may leave this Mac.
public enum MistralAccess {
    /// Public so the command line tool refuses with the words the app uses.
    public static let privateModeReason = "Privacy mode sends no audio to Mistral."
    static let consentReason = "Choose a Mistral model first, so you can agree to send audio."

    static func availability(apiKey: String, isPrivateMode: Bool) -> MeetingModelAvailability {
        if isPrivateMode { return .blocked(privateModeReason) }
        return apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .notConnected : .ready
    }

    /// The gate in front of every send. A list still offers a model that waits for the yes, but
    /// nothing leaves this Mac before it.
    static func permission(apiKey: String, isPrivateMode: Bool, hasConsent: Bool) -> MeetingModelAvailability {
        let state = availability(apiKey: apiKey, isPrivateMode: isPrivateMode)
        return state.isReady && !hasConsent ? .blocked(consentReason) : state
    }
}

// MARK: - 7. RESOLUTION
/// The models one recording uses, and what to tell the person when a pick could not be kept.
struct MeetingModelResolution: Equatable, Sendable {
    enum Source: Equatable, Sendable { case duringMeeting, storedForMeeting, standard }

    var final: MeetingFinalModel
    var finalSource: Source
    var live: MeetingLiveModel
    var liveSource: Source
    var note: String?
}

enum MeetingModelResolver {
    struct Defaults: Equatable, Sendable {
        /// The default for finished transcripts, which may be hosted.
        var final: MeetingFinalModel
        /// The downloaded local model that stands in when the default itself cannot run.
        var localFinal: BackendOption
        var live: MeetingLiveModel
        /// What writes live text when the default live model cannot run.
        var localLive: MeetingLiveModel = .off
    }

    /// The choice made during the meeting wins, then the one stored for it, then the default.
    /// A pick that cannot run falls back to the default and says so.
    static func resolve(
        during: MeetingModelChoice?,
        stored: MeetingModelChoice?,
        defaults: Defaults,
        finalAvailability: (MeetingFinalModel) -> MeetingModelAvailability,
        liveAvailability: (MeetingLiveModel) -> MeetingModelAvailability
    ) -> MeetingModelResolution {
        var notes: [String] = []
        func pick<Model>(
            _ duringID: String?, _ storedID: String?, standard: Model,
            make: (String) -> Model?, availability: (Model) -> MeetingModelAvailability,
            label: (Model) -> String
        ) -> (Model, MeetingModelResolution.Source, unavailable: String?) {
            let picks: [(String, MeetingModelResolution.Source)] =
                [(duringID, .duringMeeting), (storedID, .storedForMeeting)].compactMap { id, source in id.map { ($0, source) } }
            guard let (id, source) = picks.first else { return (standard, .standard, nil) }
            guard let model = make(id) else {
                return (standard, .standard, MeetingFinalModel.label(forStoredID: id) ?? id)
            }
            return availability(model).isReady ? (model, source, nil) : (standard, .standard, label(model))
        }

        var (final, finalSource, missingFinal) = pick(
            during?.finalID, stored?.finalID, standard: defaults.final,
            make: { MeetingFinalModel(id: $0) }, availability: finalAvailability, label: { $0.label }
        )
        if finalSource == .standard, !finalAvailability(final).isReady {
            missingFinal = missingFinal ?? final.label
            final = .local(defaults.localFinal)
        }
        if let missingFinal {
            notes.append("\(missingFinal) isn't available, so \(final.label) writes the final transcript.")
        }

        var (live, liveSource, missingLive) = pick(
            during?.liveID, stored?.liveID, standard: defaults.live,
            make: { MeetingLiveModel(id: $0) }, availability: liveAvailability, label: { $0.label }
        )
        if liveSource == .standard, !liveAvailability(live).isReady {
            missingLive = missingLive ?? live.label
            live = defaults.localLive
        }
        if let missingLive {
            notes.append(live == .off
                ? "\(missingLive) isn't available, so text appears after each part of the conversation."
                : "\(missingLive) isn't available, so \(live.label) writes the live text.")
        }
        return MeetingModelResolution(final: final, finalSource: finalSource, live: live, liveSource: liveSource,
                                      note: notes.isEmpty ? nil : notes.joined(separator: " "))
    }

    /// Whether the whole recording has to go through the final model again after the meeting.
    /// Text written while recording already comes from the model the meeting started with, so
    /// only a hosted model or a change made on the way needs the extra pass.
    static func needsFinalPass(
        final: MeetingFinalModel,
        source: MeetingModelResolution.Source,
        modelsUsedWhileRecording: Set<String>
    ) -> Bool {
        if final.isHosted { return true }
        guard source != .standard else { return false }
        return modelsUsedWhileRecording != [final.id]
    }

    /// The local model that takes over live text when a hosted one drops out.
    static func liveFallback(
        parakeetDownloaded: Bool,
        finalModelSupportsPreview: Bool
    ) -> MeetingLiveModel {
        if parakeetDownloaded { return .backend(.parakeetRealtimeEOU) }
        return finalModelSupportsPreview ? .backend(.selectedModelBuffered) : .off
    }
}
