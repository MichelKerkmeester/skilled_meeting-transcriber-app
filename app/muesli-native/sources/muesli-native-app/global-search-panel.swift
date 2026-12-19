// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import MuesliCore

// MARK: - EXCERPT HIGHLIGHT
/// Tints the words a query matched so a reader can see why a row came back. The tint is a
/// background fill rather than coloured text, which keeps the excerpt inside the secondary text
/// role the rest of the row uses.
enum SearchExcerptHighlight {
    /// Marks that join two words into one, as in "follow-up" or "team's": a match on each side
    /// of one of these reads as one word, so the tint runs through the mark.
    static let joiners: Set<Character> = ["-", "\u{2010}", "\u{2011}", "\u{2013}", "'", "\u{2019}"]

    /// The query's words of 2 or more letters, lowercased, without duplicates, longest first. A
    /// joined word such as "follow-up" also counts whole, so the text's own "follow-up" tints as
    /// one run, while its parts still find "follow up" written apart.
    static func terms(in query: String) -> [String] {
        var seen = Set<String>()
        for word in query.split(whereSeparator: { !($0.isLetter || $0.isNumber) }) {
            let term = word.lowercased()
            guard term.count >= 2 else { continue }
            seen.insert(term)
        }
        for token in query.split(whereSeparator: \.isWhitespace) {
            let trimmed = token.drop { !($0.isLetter || $0.isNumber) }
            let whole = String(trimmed.reversed().drop { !($0.isLetter || $0.isNumber) }.reversed()).lowercased()
            guard whole.contains(where: joiners.contains), whole.count >= 2 else { continue }
            seen.insert(whole)
        }
        return seen.sorted { left, right in
            left.count == right.count ? left < right : left.count > right.count
        }
    }

    /// Ranges in `text` that match any term, case and diacritic insensitive, merged where they
    /// overlap, in text order.
    static func ranges(in text: String, terms: [String]) -> [Range<String.Index>] {
        var found: [Range<String.Index>] = []
        for term in terms where !term.isEmpty {
            var start = text.startIndex
            while start < text.endIndex,
                let match = text.range(of: term, options: [.caseInsensitive, .diacriticInsensitive],
                    range: start..<text.endIndex) {
                found.append(match)
                start = match.upperBound
            }
        }
        return merged(found, in: text)
    }

    /// Builds an AttributedString of `text` with every matching range drawn in primary text on
    /// the search match tint, which stays visible on a selected row as well as on a plain one.
    static func attributed(_ text: String, terms: [String],
                           background: Color = MuesliTheme.searchMatch) -> AttributedString {
        var attributed = AttributedString(text)
        for range in ranges(in: text, terms: terms) {
            guard let lower = AttributedString.Index(range.lowerBound, within: attributed),
                let upper = AttributedString.Index(range.upperBound, within: attributed) else { continue }
            attributed[lower..<upper].backgroundColor = background
            attributed[lower..<upper].foregroundColor = MuesliTheme.textPrimary
        }
        return attributed
    }

    /// Whether one joining mark alone sits between two matches, as the hyphen of "follow-up"
    /// does when the query wrote "follow up".
    private static func joins(_ left: Range<String.Index>, _ right: Range<String.Index>, in text: String) -> Bool {
        guard left.upperBound < right.lowerBound, text.index(after: left.upperBound) == right.lowerBound else {
            return false
        }
        return joiners.contains(text[left.upperBound])
    }

    /// Sorts the ranges and folds the ones that touch, overlap or sit across one joining mark, so
    /// a term that contains another leaves one tinted run instead of two stacked fills, and a
    /// joined word never shows a gap at its hyphen.
    private static func merged(_ ranges: [Range<String.Index>], in text: String) -> [Range<String.Index>] {
        let ordered = ranges.sorted { left, right in
            left.lowerBound == right.lowerBound
                ? left.upperBound > right.upperBound : left.lowerBound < right.lowerBound
        }
        var result: [Range<String.Index>] = []
        for range in ordered {
            if let last = result.last, range.lowerBound <= last.upperBound || joins(last, range, in: text) {
                result[result.count - 1] = last.lowerBound..<Swift.max(last.upperBound, range.upperBound)
            } else {
                result.append(range)
            }
        }
        return result
    }
}

// MARK: - 2. KIND PRESENTATION
extension GlobalSearchKind {
    var searchLabel: String {
        switch self {
        case .dictation: "Dictations"
        case .meeting: "Meetings"
        case .command: "Commands"
        case .quill: "Quill"
        case .cotypist: "Cotypist"
        case .screenHistory: "Screen history"
        case .chat: "Chat"
        case .recap: "Recaps"
        case .vidshot: "Vidshots"
        }
    }
    /// The SF Symbol a one-line result row and the scope menu draw for this kind.
    var listSymbol: String {
        switch self {
        case .dictation: "waveform"
        case .meeting: "person.2"
        case .command: "cursorarrow"
        case .quill: "feather"
        case .cotypist: "text.cursor"
        case .screenHistory: "clock.arrow.circlepath"
        case .chat: "bubble.left.and.bubble.right"
        case .recap: "doc.text"
        case .vidshot: "viewfinder"
        }
    }
}

// MARK: - 3. REQUEST
struct GlobalSearchRequest: Equatable {
    var text = ""
    var kind: GlobalSearchKind?
    var app = ""
    var person: MeetingParticipantDraft?
    var period: GlobalSearchPeriod = .all
    var retry = 0
    var showsPeople = false
    func query(now: Date = Date(), calendar: Calendar = .current) -> GlobalSearchQuery {
        let from: Date
        switch period {
        case .all: from = .distantPast
        case .today: from = calendar.startOfDay(for: now)
        case .week: from = calendar.date(byAdding: .day, value: -7, to: now) ?? now
        case .month: from = calendar.date(byAdding: .day, value: -30, to: now) ?? now
        }
        let app = app.trimmingCharacters(in: .whitespacesAndNewlines)
        return .init(text: text, kinds: kind.map { [$0] } ?? Set(GlobalSearchKind.allCases),
                     from: from, until: now, app: app.isEmpty ? nil : app, person: person, limit: person == nil ? 100 : 101)
    }
}

// MARK: - 4. PERIOD
enum GlobalSearchPeriod: String, CaseIterable {
    case all = "Any time", today = "Today", week = "Past 7 days", month = "Past 30 days"
}

// MARK: - 5. PRESENTATION
@MainActor @Observable
final class GlobalSearchPresentation {
    var results: [GlobalSearchResult] = []
    /// The results in the search's own order, grouped by kind, so the date sort can come back
    /// after a matches sort.
    private var ranked: [GlobalSearchResult] = []
    /// The order within each kind section, chosen in the scope chip.
    var sort: GlobalSearchSort = .date {
        didSet { if sort != oldValue { results = GlobalSearchRowLogic.grouped(ranked, sort: sort) } }
    }
    var people: [MeetingParticipantDraft] = []
    /// How many meetings each listed person is in, by participant identifier.
    var peopleMeetingCounts: [String: Int] = [:]
    private var showingPeople = false
    var selection: String?
    var isLoading = false
    var hasMore = false
    var error: String?
    var unavailableKinds: Set<GlobalSearchKind> = []
    var availabilityMessage: String? {
        guard !unavailableKinds.isEmpty else { return nil }
        let names = unavailableKinds.map(\.searchLabel).sorted().joined(separator: ", ")
        return "Some results unavailable: " + names
    }
    private var generation = UUID()
    private var displayedRevision: [Int64]?

    func refresh(_ request: GlobalSearchRequest, using worker: GlobalSearchWorker, debounce: Bool) async {
        if request.showsPeople && request.person == nil {
            let text = request.text
            await refreshPeopleCounted(debounce: debounce) { try await worker.peopleWithMeetingCounts(matching: text) }
            return
        }
        let revision: (@Sendable () async throws -> [Int64])?
        if request.person != nil { revision = { try await worker.changeToken() } }
        else { revision = nil }
        await refreshResponse(request, debounce: debounce, revision: revision,
                              summarize: { try await worker.summarized($0, text: $1) }) { try await worker.searchResponse($0) }
    }

    func refreshPeople(debounce: Bool, search: @Sendable () async throws -> [MeetingParticipantDraft]) async {
        await refreshPeopleCounted(debounce: debounce) {
            try await search().map { MeetingPersonSearchHit(person: $0, meetingCount: 0) }
        }
    }

    /// Lists the people a search finds with the number of meetings each is in.
    func refreshPeopleCounted(debounce: Bool, search: @Sendable () async throws -> [MeetingPersonSearchHit]) async {
        let token = UUID()
        generation = token; showingPeople = true; error = nil; unavailableKinds = []; hasMore = false
        if debounce { people = []; peopleMeetingCounts = [:]; selection = nil }
        setRanked([]); isLoading = true
        defer { if generation == token { isLoading = false } }
        do {
            if debounce { try await Task.sleep(for: .milliseconds(200)) }
            let hits = try await search()
            try Task.checkCancellation()
            guard generation == token else { return }
            let found = hits.map(\.person)
            people = found
            peopleMeetingCounts = Dictionary(hits.filter { $0.meetingCount > 0 }.map { ($0.person.participantIdentifier, $0.meetingCount) },
                                             uniquingKeysWith: { first, _ in first })
            if !found.contains(where: { $0.participantIdentifier == selection }) { selection = found.first?.participantIdentifier }
        } catch is CancellationError {} catch {
            guard generation == token, !Task.isCancelled else { return }
            people = []; peopleMeetingCounts = [:]; selection = nil; self.error = "People couldn’t load. Try again."
        }
    }

    func refresh(_ request: GlobalSearchRequest, debounce: Bool,
                 search: @Sendable (GlobalSearchQuery) async throws -> [GlobalSearchResult]) async {
        await refreshResponse(request, debounce: debounce) { .init(results: try await search($0)) }
    }

    /// Fills in the match counts and sentences of a page that is already on screen.
    typealias Summarize = @Sendable ([GlobalSearchResult], String) async throws -> [GlobalSearchResult]

    func refreshResponse(_ request: GlobalSearchRequest, debounce: Bool,
                         revision: (@Sendable () async throws -> [Int64])? = nil,
                         summarize: Summarize? = nil,
                         search: @Sendable (GlobalSearchQuery) async throws -> GlobalSearchResponse) async {
        let token = UUID()
        generation = token
        let countsFirst = sort == .matches
        showingPeople = false; people = []; peopleMeetingCounts = [:]; hasMore = false; displayedRevision = nil
        error = nil
        if request.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && request.person == nil {
            setRanked([]); selection = nil; unavailableKinds = []; isLoading = false; return
        }
        isLoading = true
        if debounce { setRanked([]); selection = nil; unavailableKinds = [] }
        defer { if generation == token { isLoading = false } }
        do {
            if debounce { try await Task.sleep(for: .milliseconds(200)) }
            try Task.checkCancellation()
            var before = try await revision?()
            var response = try await search(request.query())
            var after = try await revision?()
            // Index installation or a concurrent write can change the revision
            // during the initial read. Retry once before publishing a page.
            if before != after {
                try Task.checkCancellation()
                guard generation == token else { return }
                before = after
                response = try await search(request.query())
                after = try await revision?()
            }
            let found = request.person == nil ? response.results : Array(response.results.prefix(100))
            try Task.checkCancellation()
            guard generation == token else { return }
            guard before == after else { throw GlobalSearchError.changedSources }
            var page = GlobalSearchRowLogic.groupedByKind(found)
            // Sorting by matches needs the counts, so that page waits for them and appears once,
            // already in order, rather than reordering under the user half a second later.
            if countsFirst, let filled = await summaries(of: page, text: request.text, summarize: summarize) {
                try Task.checkCancellation()
                guard generation == token else { return }
                page = filled
            }
            setRanked(page)
            displayedRevision = after
            hasMore = request.person != nil && response.results.count > 100
            unavailableKinds = response.unavailableKinds
            if !results.contains(where: { $0.id == selection }) { selection = results.first?.id }
        } catch is CancellationError { return } catch {
            guard generation == token, !Task.isCancelled else { return }
            setRanked([]); selection = nil; unavailableKinds = []
            self.error = "Search couldn’t load. Try again."
            return
        }
        isLoading = false
        if !countsFirst { await fillSummaries(of: ranked, text: request.text, token: token, summarize: summarize) }
    }

    /// The second pass: the page is on screen with the index snippet, and this reads the match
    /// counts and sentences for it. A new keystroke cancels the task or moves the generation on,
    /// and either drops the answer. A failed read leaves the rows without counts.
    /// The counts fill rows in place: the listed order stays as it is until the next search or
    /// sort change, so a row never moves under the pointer or the selection. The one exception is
    /// a switch to Sort by matches while this pass ran: that sort found no counts to order by, so
    /// the rows take the order the user just asked for once the counts arrive.
    private func fillSummaries(of page: [GlobalSearchResult], text: String, token: UUID, summarize: Summarize?) async {
        let sortAtStart = sort
        guard let filled = await summaries(of: page, text: text, summarize: summarize),
              !Task.isCancelled, generation == token else { return }
        let byID = Dictionary(filled.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        ranked = ranked.map { byID[$0.id] ?? $0 }
        if sort == .matches && sortAtStart != .matches {
            results = GlobalSearchRowLogic.grouped(ranked, sort: sort)
        } else {
            results = results.map { byID[$0.id] ?? $0 }
        }
    }

    /// The page with its counts and sentences, or nil when there is nothing to count or the read
    /// failed, which leaves the rows without counts.
    private func summaries(of page: [GlobalSearchResult], text: String, summarize: Summarize?) async -> [GlobalSearchResult]? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let summarize, !text.isEmpty, !page.isEmpty,
              let filled = try? await summarize(page, text) else { return nil }
        let byID = Dictionary(filled.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return page.map { byID[$0.id] ?? $0 }
    }

    func loadMore(_ request: GlobalSearchRequest, using worker: GlobalSearchWorker) async {
        guard request.person != nil, hasMore, !isLoading else { return }
        let token = generation
        isLoading = true
        defer { if generation == token { isLoading = false } }
        do {
            let revision = try await worker.changeToken()
            guard !Task.isCancelled, generation == token else { return }
            guard displayedRevision == revision else {
                await refresh(request, using: worker, debounce: false)
                return
            }
            var query = request.query(); query.offset = results.count
            let response = try await worker.searchResponse(query)
            guard !Task.isCancelled, generation == token else { return }
            let currentRevision = try await worker.changeToken()
            guard !Task.isCancelled, generation == token else { return }
            guard currentRevision == revision else {
                await refresh(request, using: worker, debounce: false)
                return
            }
            let added = Array(response.results.prefix(100))
            setRanked(ranked + added)
            hasMore = response.results.count > 100
            unavailableKinds = response.unavailableKinds
            isLoading = false
            await fillSummaries(of: added, text: request.text, token: token,
                                summarize: { try await worker.summarized($0, text: $1) })
        } catch is CancellationError {} catch {
            guard generation == token, !Task.isCancelled else { return }
            self.error = "Search couldn’t load. Try again."
        }
    }

    /// Keeps the search's order and shows it in the chosen sort.
    private func setRanked(_ found: [GlobalSearchResult]) {
        ranked = found
        results = GlobalSearchRowLogic.grouped(found, sort: sort)
    }

    func move(_ delta: Int) {
        let ids = showingPeople ? people.map(\.participantIdentifier) : results.map(\.id)
        guard !ids.isEmpty else { return }
        let current = ids.firstIndex { $0 == selection } ?? 0
        selection = ids[max(0, min(ids.count - 1, current + delta))]
    }
}

// MARK: - 6. PREVIEW
/// Retain readable text across transient errors, but only a fresh successful
/// resolution permits copying. Navigation/close invalidates in-flight refreshes.
@MainActor @Observable
final class GlobalSearchPreview {
    var text: String?
    var source: GlobalSearchResult?
    var error: String?
    private var generation = UUID()
    func clear() { generation = UUID(); text = nil; source = nil; error = nil }
    func show(_ text: String, source: GlobalSearchResult) {
        clear(); self.text = text; self.source = source
    }
    func refresh(resolve: (GlobalSearchResult) async throws -> GlobalSearchDestination?) async -> Bool {
        guard let source else { return true }
        let token = generation
        do {
            let current = try await resolve(source)
            guard !Task.isCancelled, token == generation else { return true }
            if case .text(let text) = current { self.text = text; error = nil }
            else { clear(); error = "This item is no longer available." }
            return true
        } catch {
            guard !Task.isCancelled, token == generation else { return true }
            self.error = "Preview couldn’t refresh. Retrying…"
            return false
        }
    }
}

// MARK: - 7. PANEL
struct GlobalSearchPanel: View {
    let controller: MuesliController
    let appState: AppState
    /// The window content the panel floats over, which bounds its size; nil sizes it to the screen.
    var containerSize: CGSize?
    /// The screenshot reference opens the action panel as the panel appears; the app never does.
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.globalSearchPresetSearch) private var presetSearch
    /// A fixed clock for the reference pictures; the live panel reads the time of day.
    @Environment(\.meetingsTodayNow) private var fixedNow
    @State private var analyticsOpenedResult = false
    /// The fitted height of the last search that finished, held while the next one loads, so
    /// the sheet does not shrink and regrow on every keystroke.
    @State private var settledHeight: CGFloat?
    /// The open action panel's own height, so the sheet grows only as far as the panel needs.
    @State private var actionPanelHeight: CGFloat = 0
    @State private var analyticsReported = false
    @State private var analyticsConsent: String?
    @State private var request: GlobalSearchRequest
    @State private var model = GlobalSearchPresentation()
    @State private var opening = false
    @State private var openTask: Task<Void, Never>?
    @State private var preview = GlobalSearchPreview()
    @State private var copied = false
    @State private var navigationError: String?
    @State private var peopleSearchText = ""
    @State private var actions = MuesliActionPanelState()
    /// The search field holds the caret while the panel is open, and takes it back when the
    /// action panel or the app filter lets go.
    @FocusState private var fieldFocused: Bool
    @FocusState private var appFilterFocused: Bool
    /// The app filter row shows once asked for from the action panel, or while it filters.
    @State private var showsAppFilter = false

    /// `initialText` is the query the panel opens with; the app opens it empty. `initialSort` is
    /// the order a reference picture opens with.
    init(controller: MuesliController, appState: AppState, initialText: String = "",
         initialSort: GlobalSearchSort = .date, containerSize: CGSize? = nil) {
        self.controller = controller
        self.appState = appState
        self.containerSize = containerSize
        _request = State(initialValue: GlobalSearchRequest(text: initialText))
        let model = GlobalSearchPresentation()
        model.sort = initialSort
        _model = State(initialValue: model)
    }

    private var showsPeopleList: Bool { request.showsPeople && request.person == nil }

    /// The panel's height in unzoomed points, fitted to the rows it lists.
    /// The height the sheet shows: the settled height while a search loads, and room for the
    /// action panel above the bar while it is open.
    private var contentHeight: CGFloat {
        let base = model.isLoading ? (settledHeight ?? fittedHeight) : fittedHeight
        guard actions.isOpen else { return base }
        return GlobalSearchPanelLayout.height(withActionPanel: actionPanelHeight / MuesliTheme.zoom.factor, over: base)
    }

    /// The height that fits what the panel lists now.
    private var fittedHeight: CGFloat {
        let showsResults = preview.text == nil && model.error == nil && !showsPeopleList && !model.results.isEmpty
        let extra: CGFloat = (showsFilterRow ? 44 : 0) + ((navigationError ?? model.availabilityMessage) == nil ? 0 : 36)
        return GlobalSearchPanelLayout.height(
            sections: showsResults ? GlobalSearchRowLogic.sections(model.results).count : 0,
            rows: showsResults ? model.results.count : 0,
            hasMore: showsResults && model.hasMore,
            extraLines: extra,
            fillsCap: preview.text != nil || model.error != nil || showsPeopleList)
    }

    var body: some View {
        VStack(spacing: 0) {
            // The shared search bar of every list. The panel routes the arrows, Return and Escape
            // itself through its key monitor, and keeps Tab inside the panel.
            MuesliSearchBar("Search all history…", text: $request.text, isFocused: $fieldFocused,
                            accessibilityLabel: "Search all history", accessibilityIdentifier: "globalSearch.field",
                            dragsWindow: false, onTab: tabFromField) {
                if model.isLoading || opening { ProgressView().controlSize(MuesliTheme.controlSize(.small)) }
                scopeMenu
            }
            .background(GlobalSearchFocusReturn { fieldFocused = true }.accessibilityHidden(true))
            // The date range lives in the action panel; the app filter and the way back from one
            // person's meetings show here only while they are in use.
            if showsFilterRow {
            HStack(spacing: MuesliTheme.spacing12) {
                if !request.showsPeople {
                // The panel holds the keyboard: Tab from the app filter goes back to the search
                // field instead of to a control under the scrim.
                MuesliSearchField("Filter by app…", text: $request.app, isFocused: $appFilterFocused,
                                  accessibilityLabel: "Filter by app name or bundle ID",
                                  accessibilityIdentifier: "globalSearch.appFilter",
                                  onTab: { fieldFocused = true })
                    .frame(maxWidth: rem(220))
                }
                if let person = request.person {
                    Button { backToPeople() } label: {
                        Label { Text(person.displayName) } icon: { MuesliIcon(.caretLeft, size: MuesliTheme.glyphMedium) }
                    }.buttonStyle(.muesli(.quiet)).help("Back to people")
                }
                Spacer()
            }
            .padding(.horizontal, MuesliTheme.spacing16).padding(.vertical, MuesliTheme.spacing8)
            .overlay(alignment: .bottom) {
                Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
            }
            }
            if let message = navigationError ?? model.availabilityMessage {
                HStack {
                    Text(message).font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
                    Spacer()
                    Button("Retry") { request.retry += 1 }.buttonStyle(.muesli(.quiet))
                }.padding(.horizontal, MuesliTheme.spacing16).padding(.vertical, MuesliTheme.spacing8)
            }
            if let text = preview.text {
                previewView(text)
            } else if let error = model.error {
                VStack {
                    empty(error)
                    Button("Retry") { request.retry += 1 }.buttonStyle(.muesli(.quiet)).padding(.bottom, MuesliTheme.spacing24)
                }
            } else if showsPeopleList {
                if model.people.isEmpty {
                    empty(model.isLoading ? "Searching…" : "No people found.")
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(model.people, id: \.participantIdentifier) { person in
                                    personRow(person).id(person.participantIdentifier)
                                }
                            }.padding(.horizontal, MuesliTheme.spacing8).padding(.vertical, MuesliTheme.spacing6)
                        }.onChange(of: model.selection) { _, id in
                            if let id { proxy.scrollTo(id) }
                        }
                    }
                }
            } else if request.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && request.person == nil {
                empty("Search your words, meetings, chats and screen history")
            } else if model.results.isEmpty {
                empty(model.isLoading ? "Searching…" : (model.unavailableKinds.isEmpty
                    ? "No matches. Try another word or filter." : "No verified matches in the available sources."))
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        let terms = SearchExcerptHighlight.terms(in: request.text)
                        LazyVStack(spacing: 0) {
                            ForEach(GlobalSearchRowLogic.sections(model.results), id: \.kind) { section in
                                MuesliListSectionHeader(title: section.kind.searchLabel)
                                ForEach(section.results) { result in resultRow(result, terms: terms).id(result.id) }
                            }
                            if model.hasMore {
                                Button("Show more meetings") { loadMore() }
                                    .disabled(model.isLoading).padding(MuesliTheme.spacing12)
                            }
                        }.padding(.horizontal, MuesliTheme.spacing6).padding(.bottom, MuesliTheme.spacing8)
                    }
                    .onChange(of: model.selection) { _, id in
                        if let id { proxy.scrollTo(id) }
                    }
                }
            }
            MuesliActionBar(
                title: "Search",
                detail: GlobalSearchRowLogic.countLine(
                    count: showsPeopleList ? model.people.count : model.results.count,
                    showsPeopleList: showsPeopleList, hasPerson: request.person != nil, hasMore: model.hasMore),
                primaryLabel: primaryLabel,
                onPrimary: openSelection,
                onActions: toggleActions,
                onClose: close
            )
        }
        .overlay(alignment: .bottomTrailing) {
            if actions.isOpen { actionPanelOverlay }
        }
        .muesliKeyMonitor(isActive: true) { command, _ in handleKey(command) }
        .onChange(of: actions.isOpen) { _, open in
            if !open { fieldFocused = true }
        }
        .onChange(of: actions.query) { _, _ in actions.selection = nil }
        .onChange(of: fittedHeight, initial: true) { _, height in
            if !model.isLoading { settledHeight = height }
        }
        .onChange(of: model.isLoading) { _, loading in
            if !loading { settledHeight = fittedHeight }
        }
        .font(MuesliTheme.body()).foregroundStyle(MuesliTheme.textPrimary)
        .background(MuesliTheme.backgroundBase)
        // The 80 point screen margin and the 900 point fallback screen stay fixed: they describe the
        // display, not the content. The zoomed height is capped to the screen like the width, but
        // never below the 100% height, so 100% keeps its exact size on every screen.
        .frame(width: min(rem(GlobalSearchPanelLayout.width), availableSize.width),
               height: min(rem(contentHeight), max(contentHeight, availableSize.height)))
        .onAppear {
            analyticsConsent = ProductAnalytics.emitter.token()
            if let presetSearch { request.text = presetSearch }
            if openPanelOnAppear == .actions { actions.open() }
        }
        .onDisappear {
            guard !analyticsReported else { return }
            analyticsReported = true
            ProductAnalytics.emitter.emit(.init(feature: .search, kind: .session_finished,
                fields: [.results: ProductAnalytics.bucket(model.results.count), .opened: analyticsOpenedResult ? .yes : .no]), token: analyticsConsent)
        }
        .task(id: request) {
            openTask?.cancel(); opening = false; preview.clear(); navigationError = nil
            var partialRetryAt = Date().addingTimeInterval(30)
            var revision = try? await controller.globalSearchWorker.changeToken()
            await model.refresh(request, using: controller.globalSearchWorker, debounce: true)
            // Refresh only this bounded, visible query; preserve selection across new captures.
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
                let updated = try? await controller.globalSearchWorker.changeToken()
                let retryPartial = !model.unavailableKinds.isEmpty && Date() >= partialRetryAt
                guard updated == nil || updated != revision || retryPartial else { continue }
                revision = updated
                partialRetryAt = Date().addingTimeInterval(30)
                await model.refresh(request, using: controller.globalSearchWorker, debounce: false)
                let refreshed = await preview.refresh { try await controller.globalSearchWorker.destination(for: $0) }
                if !refreshed { revision = nil }
                if preview.text == nil, let error = preview.error { navigationError = error }

            }
        }
        .onDisappear { openTask?.cancel(); preview.clear() }
        .onExitCommand(perform: close)
    }

    /// The room the panel may take: the window content inside its margins when it floats over the
    /// window, else the screen. The 80 point screen margin and the 900 point fallback screen
    /// describe the display, not the content.
    private var availableSize: CGSize {
        if let containerSize {
            return CGSize(width: containerSize.width - 2 * rem(GlobalSearchTransition.sideInset),
                          height: containerSize.height - rem(GlobalSearchTransition.topInset) - rem(GlobalSearchTransition.sideInset))
        }
        return CGSize(width: (NSScreen.main?.visibleFrame.width ?? 900) - 80,
                      height: (NSScreen.main?.visibleFrame.height ?? 900) - 80)
    }

    // MARK: - Scope menu

    /// The scope as a pull-down accessory of the search field, drawn like the Meetings scope
    /// chip, with the order of the results under it. The People list has no order to choose.
    private var scopeMenu: some View {
        let current = GlobalSearchScope(request)
        let scopeTitle = current == .all ? "All kinds" : current.label
        var sections: [MuesliActionSection] = [
            MuesliActionSection(id: "search-scope-all", actions: [
                MuesliAction(id: "search-scope-all-row", title: GlobalSearchScope.all.label, symbol: GlobalSearchScope.all.symbol,
                             mark: current == .all ? .on : .off) {
                    request = GlobalSearchScope.all.applied(to: request)
                },
            ], kind: .radio),
        ]
        let kinds = GlobalSearchScope.options.filter { $0 != .all }
        sections.append(MuesliActionSection(id: "search-scope-kinds", actions: kinds.map { scope in
            MuesliAction(id: "search-scope-\(scope.label)", title: scope.label, symbol: scope.symbol,
                         mark: scope == current ? .on : .off) {
                request = scope.applied(to: request)
            }
        }, kind: .radio))
        if !showsPeopleList {
            sections.append(MuesliActionSection(id: "search-sort", title: "Sort by", actions: GlobalSearchSort.allCases.map { sort in
                MuesliAction(id: "search-sort-\(sort.rawValue)", title: sort.rawValue, symbol: sort.symbol,
                             mark: model.sort == sort ? .on : .off) {
                    model.sort = sort
                }
            }, kind: .radio))
        }
        return MuesliMenuTrigger(itemID: "global-search.scope", title: "Search scope", sections: sections,
                                 keepsSectionTitles: true, help: "Choose what to search", variant: .list) {
            MuesliScopeChipLabel(title: showsPeopleList ? scopeTitle : GlobalSearchSort.chipTitle(scope: scopeTitle, sort: model.sort))
                .muesliScopeChip()
        }
        .accessibilityLabel("Search scope")
        .accessibilityValue(current.label)
    }

    // MARK: - Rows

    private func personRow(_ person: MeetingParticipantDraft) -> some View {
        MuesliListRow(
            icon: .avatar(person.displayName),
            title: person.displayName,
            subtitle: person.emailAddress,
            accessories: model.peopleMeetingCounts[person.participantIdentifier]
                .map { [.text(GlobalSearchRowLogic.meetingCountLabel($0))] } ?? [],
            isSelected: person.participantIdentifier == model.selection,
            accessibilityHint: "Show meetings",
            onSelect: { model.selection = person.participantIdentifier },
            onActivate: { model.selection = person.participantIdentifier; openSelection() }
        )
        .muesliItemContextMenu(
            itemID: person.participantIdentifier,
            title: person.displayName,
            sections: rowActionSections(title: person.displayName),
            onSelect: { model.selection = person.participantIdentifier },
            onClose: { fieldFocused = true }
        )
    }

    private func resultRow(_ result: GlobalSearchResult, terms: [String]) -> some View {
        let row = GlobalSearchRowLogic.row(for: result, now: fixedNow ?? Date())
        return MuesliListRow(
            icon: row.icon,
            title: row.title,
            subtitle: row.subtitle,
            subtitleHighlights: terms,
            accessories: row.accessories,
            isSelected: result.id == model.selection,
            onSelect: { model.selection = result.id },
            onActivate: { model.selection = result.id; openSelection() }
        )
        .muesliItemContextMenu(
            itemID: result.id,
            title: row.title,
            sections: rowActionSections(title: row.title),
            onSelect: { model.selection = result.id },
            onClose: { fieldFocused = true }
        )
    }

    private var selectedItemTitle: String? {
        if showsPeopleList {
            return model.people.first(where: { $0.participantIdentifier == model.selection })?.displayName
        }
        guard let selection = model.selection,
              let result = model.results.first(where: { $0.id == selection }) else { return nil }
        return GlobalSearchRowLogic.row(for: result, now: fixedNow ?? Date()).title
    }

    // MARK: - Actions

    /// Tab never leaves the panel: it moves to the app filter while that row shows it, and
    /// otherwise stays in the search field.
    private func tabFromField() {
        if showsFilterRow && !request.showsPeople { appFilterFocused = true }
    }

    private var showsFilterRow: Bool {
        request.person != nil || (!request.showsPeople && (showsAppFilter || !request.app.isEmpty))
    }

    private var hasSelection: Bool {
        showsPeopleList
            ? model.people.contains { $0.participantIdentifier == model.selection }
            : model.results.contains { $0.id == model.selection }
    }

    private var primaryLabel: String? {
        guard preview.text == nil, hasSelection else { return nil }
        return showsPeopleList ? "Show meetings" : "Open"
    }

    private var actionContext: GlobalSearchActionContext {
        GlobalSearchActionContext(
            scope: GlobalSearchScope(request),
            period: request.period,
            hasSelection: hasSelection,
            showsPeopleList: showsPeopleList,
            hasPerson: request.person != nil,
            hasMore: model.hasMore,
            isPreviewing: preview.text != nil,
            canCopyPreview: preview.error == nil
        )
    }

    private var actionSections: [MuesliActionSection] {
        itemActionSections(for: actionContext, title: selectedItemTitle ?? "Actions")
    }

    private func rowActionSections(title: String) -> [MuesliActionSection] {
        let context = GlobalSearchActionContext(
            scope: GlobalSearchScope(request),
            period: request.period,
            hasSelection: true,
            showsPeopleList: showsPeopleList,
            hasPerson: request.person != nil,
            hasMore: model.hasMore,
            isPreviewing: preview.text != nil,
            canCopyPreview: preview.error == nil
        )
        return itemActionSections(for: context, title: title)
    }

    private func itemActionSections(for context: GlobalSearchActionContext, title: String) -> [MuesliActionSection] {
        var filters = [
            MuesliAction(id: "scope", title: GlobalSearchActionLogic.scopeTitle,
                         symbol: "line.3.horizontal.decrease.circle",
                         children: [MuesliActionSection(id: "scopes", actions: GlobalSearchActionLogic.scopes(context).map(action),
                                                        kind: .radio)]),
        ]
        let periods = GlobalSearchActionLogic.periods(context)
        if !periods.isEmpty {
            filters.append(MuesliAction(id: "period", title: GlobalSearchActionLogic.periodTitle, symbol: "calendar",
                                        children: [MuesliActionSection(id: "periods", actions: periods.map(action),
                                                                       kind: .radio)]))
        }
        if !context.showsPeopleList {
            filters.append(MuesliAction(id: "app-filter", title: GlobalSearchActionLogic.appFilterTitle, symbol: "app.badge") {
                showsAppFilter = true
                appFilterFocused = true
            })
        }
        return [
            MuesliActionSection(id: "primary", title: title,
                                actions: GlobalSearchActionLogic.primary(context).map(action)),
            MuesliActionSection(id: "filters", title: "Search", actions: filters),
        ]
    }

    private func action(_ item: GlobalSearchActionItem) -> MuesliAction {
        MuesliAction(id: String(describing: item.id), title: item.title, symbol: item.symbol,
                     shortcut: item.shortcut, isEnabled: item.isEnabled, mark: item.mark) { perform(item.id) }
    }

    private func perform(_ id: GlobalSearchActionItem.ID) {
        switch id {
        case .open, .showMeetings: openSelection()
        case .copyText:
            guard let text = preview.text, preview.error == nil else { return }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            copied = true
        case .backToResults: preview.clear()
        case .backToPeople: backToPeople()
        case .showMore: loadMore()
        case .scope(let scope): request = scope.applied(to: request)
        case .period(let period): request.period = period
        }
    }

    private func toggleActions() {
        if actions.isOpen { actions.close() } else { actions.open() }
    }

    private func run(_ action: MuesliAction) {
        guard let action = actions.run(action) else { return }
        action.perform()
    }

    /// Keys of the panel's window. While the action panel is open it takes the arrows, Return and
    /// Escape; otherwise the search field keeps them and only Command-K and action keys come here.
    private func handleKey(_ command: MuesliListCommand) -> Bool {
        if MuesliContextMenuCoordinator.isAnyOpen { return false }
        let root = actionSections
        if actions.isOpen {
            switch command {
            case .moveUp, .moveDown:
                actions.move(by: command == .moveUp ? -1 : 1, root: root)
            case .activate:
                let current = actions.selectedID(root: root)
                if let action = MuesliActionPanelLogic.flattened(actions.visibleSections(root: root)).first(where: { $0.id == current }) {
                    run(action)
                }
            case .escape:
                actions.back()
            case .itemMenu:
                return false
            case .shortcut(let shortcut):
                if shortcut == GlobalSearchShortcuts.actions { actions.close(); return true }
                guard let action = MuesliActionPanelLogic.action(for: shortcut, in: actions.currentSections(root: root)) else { return false }
                run(action)
            }
            return true
        }
        switch GlobalSearchKeyLogic.outcome(for: command) {
        case .passThrough:
            return false
        case .move(let delta):
            guard fieldFocused, !MuesliSearchFieldLogic.isComposing(in: NSApp.keyWindow) else { return false }
            model.move(delta)
            return true
        case .open:
            guard fieldFocused, !MuesliSearchFieldLogic.isComposing(in: NSApp.keyWindow) else { return false }
            openSelection()
            return true
        case .escape:
            guard fieldFocused, !MuesliSearchFieldLogic.isComposing(in: NSApp.keyWindow) else { return false }
            escape()
            return true
        case .toggleActions:
            toggleActions()
            return true
        case .itemMenu:
            guard let selection = model.selection else { return false }
            return MuesliSecondaryClickRegistry.shared.trigger(itemID: selection)
        case .action(let shortcut):
            guard let action = MuesliActionPanelLogic.action(for: shortcut, in: root) else { return false }
            run(action)
            return true
        }
    }

    private var actionPanelOverlay: some View {
        let root = actionSections
        return ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { actions.close() }
                .accessibilityHidden(true)
            MuesliActionPanel(
                pageTitle: actions.pageTitle,
                sections: actions.visibleSections(root: root),
                selectedID: actions.selectedID(root: root),
                query: $actions.query,
                onRun: { run($0) }
            )
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { actionPanelHeight = $0 }
            .padding(.trailing, MuesliTheme.spacing8)
            .padding(.bottom, rem(MuesliActionBar.height) + rem(6))
        }
    }

    private func backToPeople() {
        request.person = nil
        request.text = peopleSearchText
    }

    private func loadMore() {
        Task { await model.loadMore(request, using: controller.globalSearchWorker) }
    }

    private func empty(_ message: String) -> some View {
        Text(message).font(MuesliTheme.body()).foregroundStyle(MuesliTheme.textSecondary)
            .multilineTextAlignment(.center).padding(GlobalSearchPanelMetrics.emptyStateInset).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func previewView(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            HStack {
                Button("Back to results") { preview.clear() }
                Spacer()
                Button(copied ? "Copied" : "Copy text") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    copied = true
                }.disabled(preview.error != nil)
            }.buttonStyle(.muesli(.quiet))
            if let error = preview.error {
                Text(error).font(MuesliTheme.caption()).foregroundStyle(MuesliTheme.textSecondary)
            }
            if let result = preview.source {
                Text(result.kind.searchLabel + " · " + result.date.formatted(date: .abbreviated, time: .shortened))
                    .font(MuesliTheme.headline())
            }
            ScrollView { Text(text).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
        }.padding(MuesliTheme.spacing20).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func close() { openTask?.cancel(); hide() }

    /// Takes the panel off the window; the overlay fades it out.
    private func hide() { appState.globalSearchPresented = false }

    /// Escape empties a typed search first and closes the panel only when the field is empty.
    private func escape() {
        switch MuesliSearchFieldLogic.escape(text: request.text) {
        case .clear: request.text = ""
        case .release: close()
        }
    }

    private func openSelection() {
        if request.showsPeople && request.person == nil {
            guard let person = model.people.first(where: { $0.participantIdentifier == model.selection }) else { return }
            peopleSearchText = request.text
            request.text = ""; request.person = person; request.kind = .meeting; request.period = .all
            return
        }
        guard !opening, let result = model.results.first(where: { $0.id == model.selection }) else { return }
        opening = true
        navigationError = nil
        openTask = Task { @MainActor in
            defer { if !Task.isCancelled { opening = false } }
            do {
                let resolved = try await controller.globalSearchWorker.resolveDestination(for: result)
                guard !Task.isCancelled else { return }
                let destination: GlobalSearchDestination
                switch resolved {
                case .available(let value): destination = value
                case .missing: navigationError = "This item is no longer available."; return
                case .unavailable: navigationError = "This item is temporarily unavailable. Try again."; return
                }
                analyticsOpenedResult = true
                switch destination {
                case .text(let text): preview.show(text, source: result); copied = false
                case .meeting(let record):
                    controller.clearSearch()
                    appState.selectedTab = .meetings
                    appState.selectedMeetingID = record.id
                    appState.selectedMeetingRecord = record
                    appState.meetingChatDocumentTarget = nil
                    // A search result carries the words the operator typed, so the meeting can show them.
                    appState.meetingSearchTarget = MeetingSearchTarget(meetingID: record.id, query: request.text)
                    appState.meetingsNavigationState = .document(record.id)
                    hide()
                case .chat(let id):
                    controller.clearSearch()
                    controller.showMeetingChat()
                    controller.meetingChatCoordinator.selectChat(id: id)
                    hide()
                case .capture(let capture):
                    controller.clearSearch()
                    appState.openTimeTurnerCapture(capture)
                    hide()
                case .vidshot(let id):
                    controller.clearSearch()
                    appState.vidshotDetailReturnsToMeetings = false
                    appState.selectedVidshotID = id
                    appState.selectedTab = .vidshots
                    hide()
                case .recap(let recap):
                    controller.clearSearch()
                    appState.openTimeTurnerRecap(recap)
                    hide()
                }
            } catch {
                guard !Task.isCancelled else { return }
                navigationError = "This item couldn’t be opened. Try again."
            }
        }
    }
}

// MARK: - 7a. PRESET SEARCH
/// A search the panel opens with when it floats over the window. The app never sets one; the
/// screenshot reference sets one to draw the panel with results over the dimmed window.
private struct GlobalSearchPresetSearchKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var globalSearchPresetSearch: String? {
        get { self[GlobalSearchPresetSearchKey.self] }
        set { self[GlobalSearchPresetSearchKey.self] = newValue }
    }
}

// MARK: - 7b. OVERLAY
/// The panel floating over the dashboard window: the window dims behind it and the panel sits
/// near the top. It comes and goes with an opacity fade only, no slide and no scale, and with
/// Reduce Motion on it appears and leaves at once. A click on the dimmed window closes it.
struct GlobalSearchOverlay: View {
    let controller: MuesliController
    let appState: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if appState.globalSearchPresented {
                GeometryReader { proxy in
                    ZStack(alignment: .top) {
                        MuesliTheme.shadow.opacity(GlobalSearchTransition.scrimOpacity)
                            .contentShape(Rectangle())
                            .onTapGesture { appState.globalSearchPresented = false }
                            .accessibilityHidden(true)
                        GlobalSearchPanel(controller: controller, appState: appState, containerSize: proxy.size)
                            .muesliTopHighlight(radius: rem(GlobalSearchTransition.cornerRadius))
                            .overlay {
                                RoundedRectangle(cornerRadius: rem(GlobalSearchTransition.cornerRadius))
                                    .strokeBorder(MuesliTheme.listBorder, lineWidth: 1)
                                    .allowsHitTesting(false)
                            }
                            .shadow(color: .black.opacity(GlobalSearchTransition.shadowOpacity),
                                    radius: rem(GlobalSearchTransition.shadowRadius), y: rem(GlobalSearchTransition.shadowOffset))
                            .padding(.top, rem(GlobalSearchTransition.topInset))
                            .accessibilityAddTraits(.isModal)
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
                }
                .transition(GlobalSearchTransition.transition)
            }
        }
        .animation(GlobalSearchTransition.animation(reduceMotion: reduceMotion), value: appState.globalSearchPresented)
    }
}

// MARK: - 8. FOCUS RETURN
/// Remembers what had the keyboard before the panel opened, then hands the caret to the search
/// field, and gives the keyboard back to that view when the panel closes.
private struct GlobalSearchFocusReturn: NSViewRepresentable {
    let focusField: () -> Void

    final class Coordinator {
        weak var previousResponder: NSView?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        let coordinator = context.coordinator
        let focusField = focusField
        DispatchQueue.main.async { [weak view] in
            if let window = view?.window {
                coordinator.previousResponder = GlobalSearchFocusReturn.returnTarget(for: window.firstResponder)
            }
            focusField()
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}

    /// What should have the keyboard again when the panel closes: the field behind a shared
    /// field editor, or the responder itself.
    static func returnTarget(for responder: NSResponder?) -> NSView? {
        if let editor = responder as? NSTextView, editor.isFieldEditor {
            return editor.delegate as? NSView
        }
        return responder as? NSView
    }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) {
        guard let target = coordinator.previousResponder, let window = target.window else { return }
        DispatchQueue.main.async { window.makeFirstResponder(target) }
    }
}

// MARK: - 9. GLOBAL SEARCH PANEL METRICS
/// The empty state inset beside the shared theme spacing roles. The theme applies the window
/// zoom when it reads a length.
private enum GlobalSearchPanelMetrics {
    static var emptyStateInset: CGFloat { rem(28) }
}
