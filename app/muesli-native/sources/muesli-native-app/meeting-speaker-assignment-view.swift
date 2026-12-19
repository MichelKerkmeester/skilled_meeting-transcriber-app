// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Speaker Assignment View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import MuesliCore

// MARK: - 2. MEETING SPEAKER NAMES MODEL

/// Reads the names of one meeting for the detail view.
typealias MeetingSpeakerNamesLoader = @MainActor (Int64, MuesliController) async -> MeetingSpeakerNamesModel

/// The names one meeting's speaker labels carry, plus every choice the operator makes about them.
///
/// The saved transcript keeps generic labels so it survives a rename, so every reader applies these
/// names at display time instead of rewriting the text. Voice prints are read only to learn which
/// route a label came from: no embedding is kept here, and names are never cached outside this model.
@MainActor
@Observable
final class MeetingSpeakerNamesModel {
    struct LoadKey: Equatable {
        let meetingID: Int64
        let transcript: String
    }

    private struct Snapshot: Sendable {
        let names: [String: String]
        let assignments: [SpeakerAssignment]
        let routes: [String: SpeakerAudioRoute]
        let personNames: [String: String]
    }

    let meetingID: Int64
    private let url: URL
    private var routes: [String: SpeakerAudioRoute] = [:]
    private(set) var names: [String: String] = [:]
    private(set) var assignments: [SpeakerAssignment] = []
    private(set) var personNames: [String: String] = [:]
    private(set) var errorMessage: String?

    init(meetingID: Int64, databaseURL: URL) {
        self.meetingID = meetingID
        self.url = databaseURL
    }

    /// A model whose first read is already done, so a view never shows generic labels first.
    static func loaded(meetingID: Int64, controller: MuesliController) async -> MeetingSpeakerNamesModel {
        let model = MeetingSpeakerNamesModel(
            meetingID: meetingID,
            databaseURL: controller.speakerIdentityStore.resolvedDatabaseURL
        )
        await model.reload()
        return model
    }

    /// Nil when the caller's task was cancelled during the read, so an older meeting's names never replace a newer one's.
    static func loadedUnlessCancelled(
        meetingID: Int64,
        controller: MuesliController,
        load: MeetingSpeakerNamesLoader? = nil
    ) async -> MeetingSpeakerNamesModel? {
        let model: MeetingSpeakerNamesModel
        if let load {
            model = await load(meetingID, controller)
        } else {
            model = await loaded(meetingID: meetingID, controller: controller)
        }
        return Task.isCancelled ? nil : model
    }

    /// Re-reads the names and the suggestions. A failed read keeps what is already on screen.
    func reload() async {
        let meetingID = self.meetingID
        let url = databaseURL
        let snapshot = try? await Task.detached(priority: .userInitiated) { () -> Snapshot in
            let store = DictationStore(databaseURL: url)
            let names = try store.speakerDisplayNames(meetingID: meetingID)
            let assignments = try store.speakerAssignments(meetingID: meetingID)
            let prints = try store.speakerVoiceprints(meetingID: meetingID)
            var routes: [String: SpeakerAudioRoute] = [:]
            // The route is the only thing worth keeping from a print; the vector stays in this task.
            for voiceprint in prints where routes[voiceprint.speakerLabel] == nil {
                routes[voiceprint.speakerLabel] = voiceprint.route
            }
            var personNames: [String: String] = [:]
            for person in try store.peopleWithVoices() where personNames[person.personID] == nil {
                personNames[person.personID] = person.displayName
            }
            return Snapshot(
                names: names,
                assignments: assignments,
                routes: routes,
                personNames: personNames
            )
        }.value
        guard let snapshot else {
            errorMessage = "Speaker names could not be loaded."
            return
        }
        names = snapshot.names
        assignments = snapshot.assignments
        routes = snapshot.routes
        personNames = snapshot.personNames
        errorMessage = nil
    }

    func displayName(for label: String) -> String {
        SpeakerNameLayer.displayName(for: label, names: names)
    }

    /// A stored voice earned this name, which is what the waveform beside the label marks.
    func isVoiceName(_ label: String) -> Bool {
        assignments.contains {
            $0.speakerLabel == label && $0.state == .applied && $0.source == .voice
        }
    }

    func assignedPersonID(for label: String) -> String? {
        assignments.first { $0.speakerLabel == label && $0.state == .applied }?.personID
    }

    var suggestions: [SpeakerAssignment] {
        assignments
            .filter { $0.state == .suggested }
            .sorted { $0.speakerLabel < $1.speakerLabel }
    }

    /// The route a label was recorded on, which every write needs because a label alone is ambiguous.
    func route(for label: String) -> SpeakerAudioRoute {
        if let route = routes[label] {
            return route
        }
        if let route = assignments.first(where: { $0.speakerLabel == label })?.route {
            return route
        }
        return label.hasPrefix("Local speaker") ? .microphone : .system
    }

    /// The route of the row a label already carries, which can sit on another route than the label's
    /// print. The applied row wins, because a rejection or a clear from the label acts on the shown name.
    private func assignmentRoute(for label: String) -> SpeakerAudioRoute {
        assignments.first(where: { $0.speakerLabel == label && $0.state == .applied })?.route
            ?? assignments.first(where: { $0.speakerLabel == label })?.route
            ?? route(for: label)
    }

    func assign(label: String, personID: String) async {
        let route = route(for: label)
        let meetingID = self.meetingID
        let saved = await save { store in
            // These choices never run the matcher, so the config closure is never read.
            let service = SpeakerAssignmentService(store: store, config: { AppConfig() })
            try service.assign(meetingID: meetingID, route: route, label: label, personID: personID)
        }
        await reload()
        // A successful reload clears the message, so a failed change is reported after it.
        if !saved {
            errorMessage = "That change could not be saved."
        }
    }

    func accept(label: String, route: SpeakerAudioRoute? = nil, personID: String? = nil) async {
        let chosenRoute = route ?? assignmentRoute(for: label)
        let meetingID = self.meetingID
        let saved = await save { store in
            // These choices never run the matcher, so the config closure is never read.
            let service = SpeakerAssignmentService(store: store, config: { AppConfig() })
            try service.accept(meetingID: meetingID, route: chosenRoute, label: label, personID: personID)
        }
        await reload()
        if !saved {
            errorMessage = "That change could not be saved."
        }
    }

    func reject(label: String, personID: String, route: SpeakerAudioRoute? = nil) async {
        let chosenRoute = route ?? assignmentRoute(for: label)
        let meetingID = self.meetingID
        let saved = await save { store in
            // These choices never run the matcher, so the config closure is never read.
            let service = SpeakerAssignmentService(store: store, config: { AppConfig() })
            try service.reject(meetingID: meetingID, route: chosenRoute, label: label, personID: personID)
        }
        await reload()
        if !saved {
            errorMessage = "That change could not be saved."
        }
    }

    /// Clearing drops the name and stops the label's own print teaching, so the next match cannot put the
    /// name back from it. A transcript that was already written is left untouched.
    func clear(label: String) async {
        let route = assignmentRoute(for: label)
        let meetingID = self.meetingID
        let saved = await save { store in
            // These choices never run the matcher, so the config closure is never read.
            let service = SpeakerAssignmentService(store: store, config: { AppConfig() })
            try service.clear(meetingID: meetingID, route: route, label: label)
        }
        await reload()
        if !saved {
            errorMessage = "That change could not be saved."
        }
    }

    /// Names a label after a person nobody has yet, in one write that also adds them to the meeting's
    /// people, and throws, writing nothing, when it cannot: a blank name, an address, a number, a speaker
    /// label, a label that is not a numbered speaker, or a name someone already has.
    func addPerson(label: String, name: String) async throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw MeetingSpeakerNamesError.blankName }
        if let problem = SpeakerNameLayer.newPersonNameProblem(trimmed) { throw problem }
        // A reserved or unnumbered label describes the recording, so no person is ever named after it.
        guard SpeakerNameLayer.isGenericSpeakerLabel(label) else { throw MeetingSpeakerNamesError.unnameableLabel }
        let route = route(for: label)
        let meetingID = self.meetingID
        let url = databaseURL
        try await Task.detached(priority: .userInitiated) {
            _ = try DictationStore(databaseURL: url).confirmSpeakerAsNewPerson(
                meetingID: meetingID, route: route, label: label, name: trimmed
            )
        }.value
        await reload()
    }

    var databaseURL: URL { url }

    /// Runs one speaker choice off the main actor, so a store write never stalls the transcript.
    private func save(_ change: @escaping @Sendable (DictationStore) throws -> Void) async -> Bool {
        let url = databaseURL
        do {
            try await Task.detached(priority: .userInitiated) {
                try change(DictationStore(databaseURL: url))
            }.value
            return true
        } catch {
            return false
        }
    }
}

/// Why the model refused to add a person before it wrote anything.
enum MeetingSpeakerNamesError: Error, Equatable {
    case blankName
    case unnameableLabel
}

// MARK: - 3. MEETING SPEAKER ASSIGNMENT VIEW

/// The person picker a speaker chip opens, sized as a popover that never covers the transcript.
struct MeetingSpeakerAssignmentView: View {
    let label: String
    let currentPersonID: String?
    let databaseURL: URL
    let onChoose: (String) -> Void
    let onCancel: () -> Void
    /// Names the label after a new person with this name. Nil leaves the Add row out.
    var onAddPerson: ((String) async throws -> Void)?
    /// A person already chosen explicitly when the picker opens, for a deterministic reference picture.
    var initialExplicitPersonID: String?

    init(label: String, currentPersonID: String?, databaseURL: URL,
         onChoose: @escaping (String) -> Void, onCancel: @escaping () -> Void,
         onAddPerson: ((String) async throws -> Void)? = nil, initialExplicitPersonID: String? = nil) {
        self.label = label
        self.currentPersonID = currentPersonID
        self.databaseURL = databaseURL
        self.onChoose = onChoose
        self.onCancel = onCancel
        self.onAddPerson = onAddPerson
        self.initialExplicitPersonID = initialExplicitPersonID
        _explicitID = State(initialValue: initialExplicitPersonID)
    }

    /// A person row of plain strings, because the store read happens off the main actor.
    private struct Row: Identifiable, Sendable, Equatable {
        let personID: String
        let displayName: String
        let cue: MeetingPersonCue?
        let meetingCount: Int
        var id: String { personID }

        var cueText: String {
            guard let cue else { return "" }
            let date = MeetingSpeakerAssignmentView.cueDateText(cue.startTime)
            return cue.title.isEmpty ? date : cue.title + " · " + date
        }

        /// The fuller context read by VoiceOver and shown when the pointer rests on a row.
        var contextText: String {
            var parts = [displayName]
            if !cueText.isEmpty { parts.append(cueText) }
            parts.append(meetingCount == 1 ? "1 meeting" : "\(meetingCount) meetings")
            return parts.joined(separator: " · ")
        }
    }

    static var width: CGFloat { rem(300) }
    static var rowHeight: CGFloat { rem(44) }
    /// Rows shown before the list scrolls, so a long list keeps the popover about one screen tall.
    static let visibleRowLimit = 8
    /// The height a message takes in place of rows, so a state change barely moves the popover.
    static var messageHeight: CGFloat { rem(64) }
    /// The most people one read returns; a full read says so instead of cutting the list silently.
    static let readLimit = 50

    @State private var query = ""
    @State private var rows: [Row] = []
    @State private var loadedQuery: String?
    @State private var loadFailed = false
    @State private var hasLoaded = false
    /// The keyboard or pointer highlight, distinct from the confirmed choice below.
    @State private var highlightedID: String?
    /// The person the operator chose explicitly, marked with the checkmark.
    @State private var explicitID: String?
    @State private var addError: String?
    @State private var isAdding = false
    @FocusState private var queryFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Who is \(label)?")
                    .font(MuesliTheme.paneTitle())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .accessibilityAddTraits(.isHeader)
                MuesliSearchField(
                    "Search or add a name",
                    text: $query,
                    isFocused: $queryFocused,
                    accessibilityLabel: "Search or add a name",
                    keys: MuesliSearchFieldKeys(
                        onMove: { delta in
                            highlightedID = Self.movedHighlight(
                                highlightedID, by: delta, in: Self.rowIDs(personIDs: rows.map(\.personID), addName: addName)
                            )
                        },
                        onSubmit: chooseHighlighted,
                        onEscape: onCancel
                    ),
                    chrome: .boxed,
                    font: MuesliTheme.callout()
                )
                .frame(maxWidth: .infinity)
                .padding(.top, MuesliTheme.spacing12)
                .padding(.bottom, MuesliTheme.spacing8)
                list
                if let addError {
                    PeopleErrorLine(message: addError)
                }
                Text("↑ ↓  Choose a person")
                    .font(MuesliTheme.caption())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .padding(.vertical, MuesliTheme.spacing8)
            }
            .padding(.horizontal, MuesliTheme.spacing16)
            .padding(.top, MuesliTheme.spacing16)
            Spacer(minLength: 0)
            footer
        }
        .frame(width: Self.width)
        .background(MuesliTheme.backgroundBase)
        .task(id: query) { await loadRows() }
        .onChange(of: query) { _, _ in addError = nil }
        .onAppear { queryFocused = true }
    }

    private var footer: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Spacer(minLength: 0)
            Button { onCancel() } label: { footerLabel("Cancel") }
                .buttonStyle(.muesli(.secondary))
            Button {
                if let target = assignTargetID { onChoose(target) }
            } label: {
                HStack(spacing: MuesliTheme.spacing6) {
                    Text("Assign")
                        .font(MuesliTheme.headline())
                    MuesliShortcutHint(shortcut: .returnKey)
                }
                .padding(.horizontal, MuesliTheme.spacing12)
                .frame(minHeight: rem(28))
            }
            .buttonStyle(.muesli(.primary))
            .disabled(assignTargetID == nil)
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .frame(height: rem(50))
        .background(MuesliTheme.backgroundRaised)
        .overlay(alignment: .top) {
            MuesliDivider(tone: .list)
        }
    }

    private func footerLabel(_ title: String) -> some View {
        Text(title)
            .font(MuesliTheme.headline())
            .lineLimit(1)
            .padding(.horizontal, MuesliTheme.spacing12)
            .frame(minHeight: rem(28))
    }

    /// The name the Add row offers right now, or nil when the row is hidden.
    private var addName: String? {
        Self.offeredAddName(canAdd: onAddPerson != nil, query: query, loadedQuery: loadedQuery, names: rows.map(\.displayName))
    }

    /// The person identity table used by the pure ambiguity rules.
    private var namesByID: [String: String] {
        Dictionary(uniqueKeysWithValues: rows.map { ($0.personID, $0.displayName) })
    }

    private var assignTargetID: String? {
        Self.assignTarget(highlighted: highlightedID, explicit: explicitID, names: namesByID)
    }

    @ViewBuilder
    private var list: some View {
        let addName = self.addName
        switch Self.listState(loaded: hasLoaded, failed: loadFailed, rowCount: rows.count, query: query, showsAdd: addName != nil) {
        case .failed:
            message { PeopleErrorLine(message: "People could not be loaded.") }
        case .loading:
            message {
                ProgressView()
                    .controlSize(MuesliTheme.controlSize(.small))
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("Loading people")
            }
        case .empty(let text):
            message {
                Text(text)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .rows:
            // A popover takes its content's ideal height, and a bare scroll view has almost none,
            // so the list states its own height: one row per person up to the limit, then it scrolls.
            // With no people the Add row takes the place of the no-match message, in the message's height.
            if rows.isEmpty, let addName {
                addButton(addName)
                    .frame(maxWidth: .infinity, minHeight: Self.messageHeight, alignment: .center)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(rows) { row in
                                personRow(row)
                                    .id(row.personID)
                            }
                            if let addName {
                                addButton(addName)
                                    .id(Self.addRowID)
                            }
                        }
                    }
                    .frame(height: Self.listHeight(rowCount: rows.count, showsAdd: addName != nil))
                    // Keyboard movement is instant, so the highlighted row scrolls in without animation.
                    .onChange(of: highlightedID) { _, id in
                        if let id { proxy.scrollTo(id) }
                    }
                }
            }
        }
    }

    private func message<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(maxWidth: .infinity, minHeight: Self.messageHeight, alignment: .leading)
    }

    /// What the picker list shows.
    enum ListState: Equatable {
        case failed
        case loading
        case empty(String)
        case rows
    }

    static func listState(loaded: Bool, failed: Bool, rowCount: Int, query: String, showsAdd: Bool = false) -> ListState {
        if failed { return .failed }
        guard rowCount == 0, !showsAdd else { return .rows }
        // The first read waits out the typing pause, so until it lands an empty list says nothing.
        guard loaded else { return .loading }
        return .empty(
            query.isEmpty
                ? "No people yet. Add people to a meeting first."
                : "No one matches that search."
        )
    }

    /// The list grows one row per person and scrolls past the limit; without rows a message
    /// takes the same place.
    static func listHeight(rowCount: Int, showsAdd: Bool = false) -> CGFloat {
        guard rowCount > 0 else { return messageHeight }
        return CGFloat(min(rowCount + (showsAdd ? 1 : 0), visibleRowLimit)) * rowHeight
    }

    static func isReadCapped(rowCount: Int) -> Bool {
        rowCount >= readLimit
    }

    /// Up and Down move one row and stop at the ends, the way the app's global search does.
    static func movedHighlight(_ current: String?, by delta: Int, in ids: [String]) -> String? {
        guard !ids.isEmpty else { return nil }
        guard let current, let index = ids.firstIndex(of: current) else {
            return delta < 0 ? ids.last : ids.first
        }
        return ids[max(0, min(ids.count - 1, index + delta))]
    }

    /// A new read keeps the highlighted person when they are still listed, and otherwise starts at
    /// the first match, so typing part of a name and pressing Return picks the best match.
    static func keptHighlight(_ current: String?, in ids: [String]) -> String? {
        if let current, ids.contains(current) { return current }
        return ids.first
    }

    /// Return picks only from rows read for the text now in the field. Within the typing pause the
    /// rows still answer the previous text, and picking from them would name the wrong person.
    static func returnChoice(highlighted: String?, ids: [String], loadedQuery: String?, query: String) -> String? {
        guard loadedQuery == query, let highlighted, ids.contains(highlighted) else { return nil }
        return highlighted
    }

    /// The row id the Add row takes in the highlight. Person ids carry a prefix, so none can equal it.
    static let addRowID = "add-person"

    /// What Return picks.
    enum Choice: Equatable {
        case person(String)
        case addPerson(String)
    }

    /// The name the Add row offers, or nil when the row stays hidden: nothing typed, rows that answer an
    /// earlier text, a person who already has the name (compared without case or accents), or a value that
    /// is an address, a number or a speaker label and so is never a name.
    static func addRowName(query: String, loadedQuery: String?, names: [String]) -> String? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, loadedQuery == query else { return nil }
        guard SpeakerNameLayer.newPersonNameProblem(trimmed) == nil else { return nil }
        let taken = names.contains {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
                .compare(trimmed, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
        return taken ? nil : trimmed
    }

    /// The Add row's name, or nil when the picker was given no way to add.
    static func offeredAddName(canAdd: Bool, query: String, loadedQuery: String?, names: [String]) -> String? {
        guard canAdd else { return nil }
        return addRowName(query: query, loadedQuery: loadedQuery, names: names)
    }

    /// Every row the keys move over, the Add row last.
    static func rowIDs(personIDs: [String], addName: String?) -> [String] {
        addName == nil ? personIDs : personIDs + [addRowID]
    }

    /// The highlight after a read. An Add highlight does not outlive a read that lists people, so typing
    /// on from the Add row, then pressing Return, picks the best match and never adds by accident.
    static func highlightAfterRead(_ current: String?, personIDs: [String], addName: String?) -> String? {
        let kept = current == addRowID && !personIDs.isEmpty ? nil : current
        return keptHighlight(kept, in: rowIDs(personIDs: personIDs, addName: addName))
    }

    /// Whether two listed people share one display name, compared without case or accents.
    static func isAmbiguous(name: String, names: [String: String]) -> Bool {
        let wanted = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        return names.values.filter {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
                .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) == wanted
        }.count > 1
    }

    /// The person Assign commits: an explicit choice always wins; otherwise only an unambiguous
    /// highlighted name may be assigned.
    static func assignTarget(highlighted: String?, explicit: String?, names: [String: String]) -> String? {
        if let explicit, names[explicit] != nil { return explicit }
        guard let highlighted, let name = names[highlighted], !isAmbiguous(name: name, names: names) else { return nil }
        return highlighted
    }

    /// What Return picks: a person as `returnChoice` decides, or the Add row once the rows answer the text.
    /// A display name shared by two people needs an explicit selection before Return commits it.
    static func returnSelection(
        highlighted: String?, explicit: String? = nil, names: [String: String] = [:], ids: [String],
        addName: String?, loadedQuery: String?, query: String
    ) -> Choice? {
        if highlighted == addRowID {
            guard let addName, loadedQuery == query else { return nil }
            return .addPerson(addName)
        }
        guard let id = returnChoice(highlighted: highlighted, ids: ids, loadedQuery: loadedQuery, query: query) else {
            return nil
        }
        if let name = names[id], isAmbiguous(name: name, names: names), explicit != id { return nil }
        return .person(id)
    }

    /// The error line when an add fails.
    static func addFailureMessage(_ error: Error) -> String {
        if case DictationStoreError.personNameTaken = error {
            return "Someone already has that name."
        }
        return "That person could not be added."
    }

    /// Runs one add and returns the error line to show, or nil when it went through.
    static func performAdd(name: String, using add: (String) async throws -> Void) async -> String? {
        do {
            try await add(name)
            return nil
        } catch {
            return addFailureMessage(error)
        }
    }

    /// The short meeting date on a person cue, day and short month without a year.
    static func cueDateText(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        var style = Date.FormatStyle().day().month(.abbreviated)
        style.locale = locale
        style.timeZone = timeZone
        return date.formatted(style)
    }

    private func chooseAdd(_ name: String) {
        guard let onAddPerson, !isAdding else { return }
        isAdding = true
        addError = nil
        Task {
            let message = await Self.performAdd(name: name, using: onAddPerson)
            isAdding = false
            addError = message
        }
    }

    private func chooseHighlighted() {
        guard let choice = Self.returnSelection(
            highlighted: highlightedID,
            explicit: explicitID,
            names: namesByID,
            ids: rows.map(\.personID),
            addName: addName,
            loadedQuery: loadedQuery,
            query: query
        ) else { return }
        switch choice {
        case .person(let personID): onChoose(personID)
        case .addPerson(let name): chooseAdd(name)
        }
    }

    private func personRow(_ row: Row) -> some View {
        let isHighlighted = row.personID == highlightedID
        let isExplicit = row.personID == explicitID
        var accessories: [MuesliListAccessory] = []
        if isExplicit {
            accessories.append(.symbol("checkmark", label: "Selected"))
        }
        return MuesliListRow(
            icon: .avatar(row.displayName),
            title: row.displayName,
            subtitle: row.cueText.isEmpty ? nil : row.cueText,
            stacksSubtitle: true,
            accessories: accessories,
            rowHeight: MuesliListMetrics.avatarRowHeight,
            isSelected: isHighlighted,
            accessibilityHint: row.contextText,
            onSelect: {
                highlightedID = row.personID
                if Self.isAmbiguous(name: row.displayName, names: namesByID) {
                    explicitID = row.personID
                } else {
                    onChoose(row.personID)
                }
            },
            onActivate: { onChoose(row.personID) }
        )
        .help(row.contextText)
        .onHover { inside in
            if inside { highlightedID = row.personID }
        }
    }

    /// The row that adds the typed name as a new person, drawn as a person row so the list reads as one.
    private func addButton(_ name: String) -> some View {
        let isHighlighted = highlightedID == Self.addRowID
        return Button {
            chooseAdd(name)
        } label: {
            HStack(spacing: MuesliTheme.spacing8) {
                MuesliAvatar(name: name)
                Text("Add \"\(name)\"")
                    .font(MuesliTheme.body())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: MuesliTheme.spacing8)
            }
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(maxWidth: .infinity, minHeight: Self.rowHeight, maxHeight: Self.rowHeight, alignment: .leading)
            .background(MuesliSelectionPlate(isSelected: isHighlighted, radius: rem(7)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in
            if inside { highlightedID = Self.addRowID }
        }
        .accessibilityLabel("Add \(name) as a new person")
        .accessibilityAddTraits(isHighlighted ? .isSelected : [])
    }

    /// A pause after the last keystroke keeps typing from starting one query per key.
    private func loadRows() async {
        do {
            try await Task.sleep(for: .milliseconds(200))
        } catch {
            return
        }
        let text = query
        let url = databaseURL
        let limit = Self.readLimit
        let found = try? await Task.detached(priority: .userInitiated) { () -> [Row] in
            let store = DictationStore(databaseURL: url)
            let hits = try store.searchMeetingPeopleWithMeetingCounts(query: text, limit: limit)
            let cues = try store.meetingPersonCues(forPersonIDs: hits.compactMap(\.person.personID))
            return hits.compactMap { hit -> Row? in
                guard let personID = hit.person.personID else { return nil }
                return Row(personID: personID, displayName: hit.person.displayName,
                           cue: cues[personID], meetingCount: hit.meetingCount)
            }
        }.value
        // A newer keystroke owns the list now, so this stale answer is dropped.
        guard !Task.isCancelled else { return }
        guard let found else {
            loadFailed = true
            rows = []
            loadedQuery = nil
            highlightedID = nil
            explicitID = nil
            return
        }
        loadFailed = false
        rows = found
        loadedQuery = text
        let add = Self.offeredAddName(canAdd: onAddPerson != nil, query: text, loadedQuery: text, names: found.map(\.displayName))
        highlightedID = Self.highlightAfterRead(highlightedID, personIDs: found.map(\.personID), addName: add)
        if let explicitID, !found.contains(where: { $0.personID == explicitID }) {
            self.explicitID = nil
        }
        hasLoaded = true
    }
}

// MARK: - 4. MEETING SPEAKER LABEL MENU

/// Who is talking in a transcript turn, as a chip that sits above the message and never inside
/// it. A numbered label the name layer can name opens the person picker on click, with the way
/// back from a name above the list once one is set. Any other speaker, your own lines, a channel,
/// a name the transcript already holds or a line with no speaker, is a quiet chip with no action.
struct MeetingSpeakerChip: View {
    /// The stored label, or nil for a line that names no speaker.
    let label: String?
    let model: MeetingSpeakerNamesModel?

    @State private var showPicker = false
    @State private var isHovered = false
    @State private var pickerAnchor = MuesliMenuAnchorModel()

    static let unknownSpeaker = "Unknown speaker"

    /// What the chip reads: the applied name, the label itself when unassigned, or Unknown speaker.
    static func title(label: String?, model: MeetingSpeakerNamesModel?) -> String {
        guard let label else { return unknownSpeaker }
        return model?.displayName(for: label) ?? label
    }

    /// Only a numbered label can carry a name, so only that chip opens the picker.
    static func isAssignable(label: String?, hasModel: Bool) -> Bool {
        guard hasModel, let label else { return false }
        return SpeakerNameLayer.isGenericSpeakerLabel(label)
    }

    var body: some View {
        if let label, let model, Self.isAssignable(label: label, hasModel: true) {
            Button {
                showPicker = true
            } label: {
                MeetingSpeakerChipLabel(
                    title: model.displayName(for: label),
                    isNamed: model.assignedPersonID(for: label) != nil,
                    isVoiceName: model.isVoiceName(label),
                    isAssignable: true,
                    isHovered: isHovered || showPicker
                )
            }
            // The chip draws its own fill, so the button adds no second plate around it.
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .help(model.assignedPersonID(for: label) == nil ? "Who is this?" : "Change who this is")
            .accessibilityLabel("Speaker \(model.displayName(for: label)), change name")
            .muesliMenuAnchor(pickerAnchor)
            .muesliItemContextMenu(
                itemID: "speaker-\(label)",
                title: model.displayName(for: label),
                sections: [MuesliActionSection(id: "speaker", title: model.displayName(for: label), actions: [
                    MuesliAction(id: "change-speaker", title: "Change who this is", symbol: "person.crop.circle") {
                        showPicker = true
                    },
                ])]
            )
            .onChange(of: showPicker) { _, show in
                if show {
                    presentPicker(label: label, model: model)
                } else {
                    MuesliCustomPanelHost.shared.close(notify: false)
                }
            }
        } else {
            MeetingSpeakerChipLabel(
                title: Self.title(label: label, model: model),
                isNamed: label != nil && label != Self.unknownSpeaker,
                isVoiceName: false,
                isAssignable: false
            )
            .help(label == nil ? "This line names no speaker." : "")
            .accessibilityLabel("Speaker \(Self.title(label: label, model: model))")
        }
    }

    /// Shows the speaker picker on the floating Menu panel surface, a list with its field.
    private func presentPicker(label: String, model: MeetingSpeakerNamesModel) {
        MuesliCustomPanelHost.shared.present(width: 300, anchor: .list(trigger: pickerAnchor.screenFrame),
                                             parent: pickerAnchor.window,
                                             onDismiss: { showPicker = false }) {
            VStack(alignment: .leading, spacing: 0) {
                if let personID = model.assignedPersonID(for: label) {
                    HStack(spacing: MuesliTheme.spacing8) {
                        Button("Not \(model.displayName(for: label))") {
                            showPicker = false
                            Task { await model.reject(label: label, personID: personID) }
                        }
                        .buttonStyle(.muesli(.quiet))
                        Button("Clear name") {
                            showPicker = false
                            Task { await model.clear(label: label) }
                        }
                        .buttonStyle(.muesli(.quiet))
                    }
                    .padding(.horizontal, MuesliTheme.spacing16)
                    .padding(.top, MuesliTheme.spacing12)
                }
                MeetingSpeakerAssignmentView(
                    label: label,
                    currentPersonID: model.assignedPersonID(for: label),
                    databaseURL: model.databaseURL,
                    onChoose: { personID in
                        showPicker = false
                        Task { await model.assign(label: label, personID: personID) }
                    },
                    onCancel: { showPicker = false },
                    onAddPerson: { name in
                        try await model.addPerson(label: label, name: name)
                        showPicker = false
                    }
                )
            }
        }
    }
}

/// The look of a speaker chip: the Badge Tag of the style reference, a chip fill with a hairline
/// and the small corner. An unnamed speaker reads in the secondary tone, and a chip that opens
/// the picker carries a small chevron.
struct MeetingSpeakerChipLabel: View {
    let title: String
    let isNamed: Bool
    let isVoiceName: Bool
    let isAssignable: Bool
    var isHovered = false

    var body: some View {
        HStack(spacing: MuesliTheme.spacing4) {
            MuesliIcon((isNamed) ? .user : .userCircleDashed, size: MuesliTheme.glyphSmall, weight: (isNamed) ? .state : .line)
                .foregroundStyle(MuesliTheme.textTertiary)
                .accessibilityHidden(true)
            Text(title)
                .font(MuesliTheme.font(size: 12, weight: .medium))
                .foregroundStyle(isNamed ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                .lineLimit(1)
            if isVoiceName {
                MuesliIcon(.waveform, size: MuesliTheme.glyphSmall, label: "Named from a stored voice")
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .help("Named from a stored voice")
            }
            if isAssignable {
                MuesliIcon(.caretDown, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textTertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, rem(6))
        .frame(minHeight: rem(22))
        .background(isHovered ? MuesliTheme.surfaceSelected : MuesliTheme.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: rem(6)))
        .overlay(
            RoundedRectangle(cornerRadius: rem(6))
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        )
        // The drawn chip is small; the target around it keeps the full 28 point height.
        .frame(minHeight: rem(28))
        .contentShape(Rectangle())
    }
}

// MARK: - 5. MEETING SPEAKER SUGGESTION CHIPS

/// Proposed names waiting for review, shown above the transcript they would rename.
struct MeetingSpeakerSuggestionChips: View {
    let model: MeetingSpeakerNamesModel

    var body: some View {
        if model.suggestions.isEmpty && model.errorMessage == nil {
            EmptyView()
        } else {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing4) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: MuesliTheme.spacing8) {
                        // One label can be suggested on more than one route, so rows key on position.
                        ForEach(Array(model.suggestions.enumerated()), id: \.offset) { _, row in
                            chip(for: row)
                        }
                    }
                }
                if let message = model.errorMessage {
                    PeopleErrorLine(message: message)
                }
            }
            .padding(.vertical, MuesliTheme.spacing8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func chip(for row: SpeakerAssignment) -> some View {
        let name = model.personNames[row.personID] ?? "a known voice"
        return HStack(spacing: MuesliTheme.spacing8) {
            // The proposed name is the decision, so it carries the weight and the label reads as context.
            Text("\(row.speakerLabel) may be \(Text(name).font(MuesliTheme.captionMedium()))")
                .font(MuesliTheme.caption())
                .foregroundStyle(MuesliTheme.accentText)
                .lineLimit(1)
            Button {
                Task { await model.accept(label: row.speakerLabel, route: row.route, personID: row.personID) }
            } label: {
                MuesliIcon(.check, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.accentText)
                    .frame(width: rem(28), height: rem(28))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
            .help("Use this name")
            .accessibilityLabel("Use \(name) for \(row.speakerLabel)")
            Button {
                Task { await model.reject(label: row.speakerLabel, personID: row.personID, route: row.route) }
            } label: {
                MuesliIcon(.x, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.accentText)
                    .frame(width: rem(28), height: rem(28))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
            .help("Not this person")
            .accessibilityLabel("\(row.speakerLabel) is not \(name)")
        }
        .padding(.leading, MuesliTheme.spacing12)
        .padding(.trailing, MuesliTheme.spacing4)
        .background(MuesliTheme.accentSubtle)
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        .overlay(
            RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        )
    }
}
