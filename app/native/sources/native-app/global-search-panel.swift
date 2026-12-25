// ───────────────────────────────────────────────────────────────
// MODULE: Global Search Panel
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

// MARK: - 2. KIND PRESENTATION
extension GlobalSearchKind {
    var searchLabel: String {
        switch self {
        case .dictation: "Dictations"
        case .meeting: "Meetings"
        case .command: "Commands"
        case .quill: "Quill"
        case .cotypist: "Cotypist"
        case .chat: "Chats"
        }
    }
    /// The SF Symbol the scope menu and the kind buttons draw for this kind.
    var listSymbol: String {
        switch self {
        case .dictation: "mic"
        case .meeting: "person.wave.2"
        case .command: "cursorarrow"
        case .quill: "pencil.tip"
        case .cotypist: "text.cursor"
        case .chat: "bubble.left.and.bubble.right"
        }
    }
    /// The SF Symbol one result row draws. A meeting is the waveform, as in every other list, and
    /// the speaking person stands for the Meetings page and kind alone.
    var rowSymbol: String {
        self == .meeting ? "waveform" : listSymbol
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
    /// The request with every narrowing filter off. An opened person stays, and so does the People
    /// scope behind them, which is the way back to the list.
    func clearingFilters() -> GlobalSearchRequest {
        var request = self
        request.kind = nil
        request.period = .all
        request.app = ""
        if request.person == nil { request.showsPeople = false }
        return request
    }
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
    /// Counts the answers to typed queries. Each one selects its best hit, so the list also goes
    /// back to its top, even when the selection did not move.
    private(set) var typedAnswers = 0
    var isLoading = false
    /// True while the listed rows answer the query before the one that is loading. A row can still
    /// be clicked, but Return and the bar wait for the answer to what is typed now.
    private(set) var answersEarlierQuery = false
    /// The request the listed rows answer, or nil when none do.
    private var listedRequest: GlobalSearchRequest?
    /// Whether a count under the list is true: the rows answer what is typed now and no error took
    /// their place. A live refresh of the same rows keeps it.
    var isSettled: Bool {
        guard error == nil else { return false }
        return !isLoading || (!answersEarlierQuery && !(results.isEmpty && people.isEmpty))
    }
    /// True once a non-blank search has answered. The bar reads All history until then.
    private(set) var hasCompletedSearch = false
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
        let listedPeople = showingPeople
        generation = token; showingPeople = true; error = nil; unavailableKinds = []; hasMore = false
        // Typing keeps the people on screen until the next answer. Coming from results, none are.
        if debounce && !listedPeople { people = []; peopleMeetingCounts = [:]; selection = nil }
        answersEarlierQuery = debounce && !people.isEmpty
        setRanked([]); listedRequest = nil; isLoading = true
        defer { if generation == token { isLoading = false } }
        do {
            if debounce { try await Task.sleep(for: .milliseconds(200)) }
            let hits = try await search()
            try Task.checkCancellation()
            guard generation == token else { return }
            let found = hits.map(\.person)
            hasCompletedSearch = true
            answersEarlierQuery = false
            people = found
            peopleMeetingCounts = Dictionary(hits.filter { $0.meetingCount > 0 }.map { ($0.person.participantIdentifier, $0.meetingCount) },
                                             uniquingKeysWith: { first, _ in first })
            // A typed query takes its own best match. Only a live refresh keeps the choice.
            if debounce || !found.contains(where: { $0.participantIdentifier == selection }) {
                selection = found.first?.participantIdentifier
            }
            if debounce { typedAnswers += 1 }
        } catch is CancellationError {} catch {
            guard generation == token, !Task.isCancelled else { return }
            people = []; peopleMeetingCounts = [:]; selection = nil; answersEarlierQuery = false
            self.error = "People couldn’t load."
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
            setRanked([]); selection = nil; unavailableKinds = []; isLoading = false
            hasCompletedSearch = false; listedRequest = nil; answersEarlierQuery = false
            return
        }
        isLoading = true
        if debounce {
            // Typing keeps the rows on screen until the next answer. Another kind or person is
            // another list, so its old rows leave at once.
            if listedRequest.map({ $0.kind != request.kind || $0.person != request.person }) ?? true {
                setRanked([]); selection = nil; unavailableKinds = []
            }
            answersEarlierQuery = !results.isEmpty
        }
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
            listedRequest = request; answersEarlierQuery = false
            hasCompletedSearch = true
            displayedRevision = after
            hasMore = request.person != nil && response.results.count > 100
            unavailableKinds = response.unavailableKinds
            // The order is ranked per query, so a row picked for the words before is not the best hit
            // for these. Only a live refresh keeps the choice.
            if debounce || !results.contains(where: { $0.id == selection }) { selection = results.first?.id }
            if debounce { typedAnswers += 1 }
        } catch is CancellationError { return } catch {
            guard generation == token, !Task.isCancelled else { return }
            setRanked([]); selection = nil; unavailableKinds = []
            listedRequest = nil; answersEarlierQuery = false
            self.error = "Search couldn’t load."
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
            self.error = "Search couldn’t load."
        }
    }

    /// Draws one state for the screenshot reference. The app never calls it.
    func draw(_ state: GlobalSearchRenderState) {
        hasCompletedSearch = true
        error = state.error
        people = state.people
        showingPeople = !state.people.isEmpty
        peopleMeetingCounts = state.peopleMeetingCounts
        setRanked(GlobalSearchRowLogic.groupedByKind(state.results))
        selection = people.first?.participantIdentifier ?? results.first?.id
        isLoading = state.isLoading
        answersEarlierQuery = state.isLoading && !(results.isEmpty && people.isEmpty)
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
    let controller: TranscriberController
    let appState: AppState
    /// The window content the panel floats over, which bounds its size; nil sizes it to the screen.
    var containerSize: CGSize?
    /// The screenshot reference opens the action panel as the panel appears; the app never does.
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.globalSearchPresetSearch) private var presetSearch
    @Environment(\.globalSearchRenderState) private var renderState
    /// The one kind button a picture rings, as Tab would focus it. Nil leaves focus to the app.
    @Environment(\.globalSearchPictureFocusedStartScope) private var pictureFocusedStartScope: GlobalSearchScope?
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
    @State private var actions = TranscriberActionPanelState()
    /// The search field holds the caret while the panel is open, and takes it back when the
    /// action panel or the app filter lets go.
    @FocusState private var fieldFocused: Bool
    @FocusState private var appFilterFocused: Bool
    /// The kind button under the empty field that holds the keyboard.
    @FocusState private var focusedStartScope: GlobalSearchScope?
    /// True once the running search has outlasted the shimmer's delay.
    @State private var showsShimmer = false
    /// The app filter row shows once asked for from the action panel, or while it filters.
    @State private var showsAppFilter = false

    /// `initialText` is the query the panel opens with; the app opens it empty. `initialSort` is
    /// the order and `initialScope` the kind a reference picture opens with.
    init(controller: TranscriberController, appState: AppState, initialText: String = "",
         initialSort: GlobalSearchSort = .date, initialScope: GlobalSearchScope = .all, containerSize: CGSize? = nil) {
        self.controller = controller
        self.appState = appState
        self.containerSize = containerSize
        _request = State(initialValue: initialScope.applied(to: GlobalSearchRequest(text: initialText)))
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
        let measured = actionPanelHeight / TranscriberTheme.zoom.factor
        let panel = max(measured, GlobalSearchPanelLayout.rootActionPanelHeight)
        return GlobalSearchPanelLayout.height(withActionPanel: panel, over: base)
    }

    /// The height that fits what the panel lists now.
    private var fittedHeight: CGFloat {
        let showsResults = preview.text == nil && model.error == nil && !showsPeopleList && !model.results.isEmpty
        let extra = extraLineHeight
        if showsEmptyBlock { return GlobalSearchPanelLayout.emptyHeight(extraLines: extra) }
        let showsPeople = preview.text == nil && model.error == nil && showsPeopleList && !model.people.isEmpty
        return GlobalSearchPanelLayout.height(
            sections: showsResults ? GlobalSearchRowLogic.sections(model.results).count : 0,
            rows: showsResults ? model.results.count : (showsPeople ? model.people.count : 0),
            hasMore: showsResults && model.hasMore,
            extraLines: extra + (showsPeople ? GlobalSearchPanelLayout.peopleListTopPadding : 0),
            fillsCap: preview.text != nil)
    }

    /// The filter row and the unavailable line over the list, in unzoomed points.
    private var extraLineHeight: CGFloat {
        (showsFilterRow ? GlobalSearchPanelLayout.filterRowHeight : 0)
            + ((navigationError ?? model.availabilityMessage) == nil ? 0 : GlobalSearchPanelLayout.messageRowHeight)
    }

    /// Whether the list area holds an error, an empty list or no match instead of rows.
    private var showsEmptyBlock: Bool {
        guard preview.text == nil else { return false }
        if model.error != nil { return true }
        if showsPeopleList { return model.people.isEmpty && !model.isLoading }
        return !showsStartChoices && model.results.isEmpty && !model.isLoading
    }

    /// The panel before a cut list sets it on a whole row.
    private var roomHeight: CGFloat {
        GlobalSearchPanelLayout.drawnHeight(content: contentHeight, zoom: TranscriberTheme.zoom.factor,
                                            available: availableSize.height, inWindow: containerSize != nil)
    }

    /// How the listed rows are cut at this height, nil when they all show.
    private var listFit: GlobalSearchListFit? {
        guard preview.text == nil, model.error == nil else { return nil }
        let edges = showsPeopleList
            ? GlobalSearchPanelLayout.rowEdges(people: model.people.count)
            : GlobalSearchPanelLayout.rowEdges(sections: GlobalSearchRowLogic.sections(model.results).map(\.results.count))
        return GlobalSearchPanelLayout.listFit(
            panel: roomHeight / TranscriberTheme.zoom.factor,
            chrome: GlobalSearchPanelLayout.searchLineHeight + GlobalSearchPanelLayout.actionBarHeight + extraLineHeight,
            edges: edges,
            trailing: !showsPeopleList && model.hasMore ? GlobalSearchPanelLayout.showMoreHeight : 0)
    }

    private var drawnHeight: CGFloat {
        // An open action panel sized the sheet for itself, so the list only cuts inside it.
        guard !actions.isOpen, let fit = listFit else { return roomHeight }
        return fit.panel * TranscriberTheme.zoom.factor
    }

    /// The one sign that a search is running, in the foot, once it takes longer than a glance.
    private var showsWaitingSign: Bool {
        preview.text == nil && !model.isSettled && model.isLoading && showsShimmer
    }

    private var footLine: String {
        opening ? GlobalSearchRowLogic.openingMessage : GlobalSearchRowLogic.countLine(
            count: showsPeopleList ? model.people.count : model.results.count,
            showsPeopleList: showsPeopleList, hasPerson: request.person != nil, hasMore: model.hasMore,
            hasCompleted: showsPeopleList || request.person != nil || model.hasCompletedSearch,
            scope: GlobalSearchScope(request), isSettled: model.isSettled)
    }

    var body: some View {
        VStack(spacing: 0) {
            // The shared search bar of every list. The panel routes the arrows, Return and Escape
            // itself through its key monitor, and keeps Tab inside the panel.
            let scope = GlobalSearchScope(request)
            TranscriberSearchBar(GlobalSearchRowLogic.searchPlaceholder(for: scope), text: $request.text, isFocused: $fieldFocused,
                            accessibilityLabel: GlobalSearchRowLogic.searchPlaceholder(for: scope), accessibilityIdentifier: "globalSearch.field",
                            dragsWindow: false, onTab: tabFromField) {
                scopeMenu
            }
            .background(GlobalSearchFocusReturn { fieldFocused = true }.accessibilityHidden(true))
            // The date range lives in the action panel; the app filter and the way back from one
            // person's meetings show here only while they are in use.
            if showsFilterRow {
            HStack(spacing: TranscriberTheme.spacing12) {
                if !request.showsPeople {
                // The panel holds the keyboard: Tab from the app filter goes back to the search
                // field instead of to a control under the scrim.
                TranscriberSearchField("Filter by app…", text: $request.app, isFocused: $appFilterFocused,
                                  accessibilityLabel: "Filter by app name or bundle ID",
                                  accessibilityIdentifier: "globalSearch.appFilter",
                                  onTab: { fieldFocused = true })
                    .frame(maxWidth: GlobalSearchPanelMetrics.appFilterWidth)
                }
                if let person = request.person {
                    Button { backToPeople() } label: {
                        Label { Text(person.displayName) } icon: { TranscriberIcon(.caretLeft, size: TranscriberTheme.glyphMedium) }
                            .padding(.horizontal, TranscriberTheme.spacing8)
                    }.buttonStyle(.transcriber(.quiet)).help("Back to people")
                }
                Spacer()
            }
            .padding(.horizontal, TranscriberTheme.spacing16).padding(.vertical, TranscriberTheme.spacing8)
            .overlay(alignment: .bottom) {
                Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1).allowsHitTesting(false)
            }
            }
            if let message = navigationError ?? model.availabilityMessage {
                HStack {
                    Text(message).font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                    Spacer()
                    Button { request.retry += 1 } label: { TranscriberButtonLabel(GlobalSearchRowLogic.retryTitle) }
                        .buttonStyle(.transcriber(.quiet))
                }.padding(.horizontal, TranscriberTheme.spacing16).padding(.vertical, TranscriberTheme.spacing8)
            }
            if let text = preview.text {
                previewView(text)
            } else if let error = model.error {
                errorView(error)
            } else if showsPeopleList {
                if model.people.isEmpty {
                    if model.isLoading {
                        waitingView
                    } else if request.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        noPeopleView
                    } else {
                        noMatchesView
                    }
                } else {
                    ScrollViewReader { proxy in
                        GlobalSearchCutList(rows: listFit?.rows) {
                            LazyVStack(spacing: 0) {
                                ForEach(model.people, id: \.participantIdentifier) { person in
                                    personRow(person).id(person.participantIdentifier)
                                }
                            }.padding(.horizontal, TranscriberTheme.spacing6)
                                .padding(.top, rem(GlobalSearchPanelLayout.peopleListTopPadding))
                                .padding(.bottom, rem(GlobalSearchPanelLayout.listBottomPadding))
                                .id(GlobalSearchPanelMetrics.listTop)
                        }.onChange(of: model.selection) { _, id in
                            if let id { proxy.scrollTo(id) }
                        }.onChange(of: model.typedAnswers) { _, _ in
                            proxy.scrollTo(GlobalSearchPanelMetrics.listTop, anchor: .top)
                        }
                    }
                }
            } else if showsStartChoices {
                startChoices
            } else if model.results.isEmpty {
                if model.isLoading {
                    waitingView
                } else if !model.unavailableKinds.isEmpty {
                    unavailableView
                } else {
                    noMatchesView
                }
            } else {
                ScrollViewReader { proxy in
                    GlobalSearchCutList(rows: listFit?.rows) {
                        let highlightTerms = TranscriberSearchHighlightLogic.terms(in: request.text)
                        let isCut = GlobalSearchRowLogic.isCut(count: model.results.count, hasPerson: request.person != nil,
                                                               hasMore: model.hasMore)
                        let sections = GlobalSearchRowLogic.sections(model.results)
                        let heightCuts = GlobalSearchPanelLayout.sectionsCut(
                            sections: sections.map(\.results.count), shownRows: listFit?.rows)
                        LazyVStack(spacing: 0) {
                            ForEach(Array(sections.enumerated()), id: \.element.kind) { index, section in
                                TranscriberListSectionHeader(title: GlobalSearchRowLogic.sectionTitle(
                                    kind: section.kind, count: section.results.count,
                                    hasMore: isCut || heightCuts[index]))
                                ForEach(section.results) { result in resultRow(result, highlightTerms: highlightTerms).id(result.id) }
                            }
                            if model.hasMore {
                                Button { loadMore() } label: { TranscriberButtonLabel(model.isLoading ? GlobalSearchRowLogic.loadingMoreTitle : "Show more meetings") }
                                    .buttonStyle(.transcriber(.secondary, size: .regular))
                                    .disabled(model.isLoading).padding(TranscriberTheme.spacing12)
                            }
                        }.padding(.horizontal, TranscriberTheme.spacing6).padding(.bottom, TranscriberTheme.spacing8)
                            .id(GlobalSearchPanelMetrics.listTop)
                    }
                    .onChange(of: model.selection) { _, id in
                        if let id { proxy.scrollTo(id) }
                    }
                    .onChange(of: model.typedAnswers) { _, _ in
                        proxy.scrollTo(GlobalSearchPanelMetrics.listTop, anchor: .top)
                    }
                }
            }
            TranscriberActionBar(
                title: showsWaitingSign ? GlobalSearchRowLogic.searchingMessage : "Search",
                detail: showsWaitingSign ? nil : footLine,
                titleSymbol: .magnifyingGlass,
                shimmersTitle: showsWaitingSign,
                primaryLabel: primaryLabel,
                onPrimary: openSelection,
                onActions: toggleActions,
                onClose: close,
                placement: .footer
            )
        }
        .overlay(alignment: .bottomTrailing) {
            if actions.isOpen { actionPanelOverlay }
        }
        .transcriberKeyMonitor(isActive: true) { command, _ in handleKey(command) }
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
        .task(id: model.isLoading) {
            guard renderState == nil else { return }
            showsShimmer = false
            guard model.isLoading else { return }
            do { try await Task.sleep(for: GlobalSearchPanelLayout.shimmerDelay) } catch { return }
            showsShimmer = true
        }
        .font(TranscriberTheme.body()).foregroundStyle(TranscriberTheme.textPrimary)
        .background(TranscriberTheme.backgroundBase)
        // The 80 point screen margin and the 900 point fallback screen stay fixed: they describe the
        // display, not the content.
        .frame(width: min(rem(GlobalSearchPanelLayout.width), availableSize.width),
               height: drawnHeight)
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
            if let renderState { draw(renderState); return }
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

    private func draw(_ state: GlobalSearchRenderState) {
        model.draw(state)
        if let text = state.previewText, let source = model.results.first { preview.show(text, source: source) }
        settledHeight = fittedHeight
        showsShimmer = state.isLoading
    }

    // MARK: - Scope menu

    /// The scope as a pull-down accessory of the search field, drawn like the Meetings scope
    /// chip, with the order of the results under it. The People list has no order to choose.
    private var scopeMenu: some View {
        let current = GlobalSearchScope(request)
        let scopeTitle = current == .all ? "All kinds" : current.label
        var sections: [TranscriberActionSection] = [
            TranscriberActionSection(id: "search-scope-all", actions: [
                TranscriberAction(id: "search-scope-all-row", title: GlobalSearchScope.all.label, symbol: GlobalSearchScope.all.symbol,
                             mark: current == .all ? .on : .off) {
                    request = GlobalSearchScope.all.applied(to: request)
                },
            ], kind: .radio),
        ]
        let kinds = GlobalSearchScope.options.filter { $0 != .all }
        sections.append(TranscriberActionSection(id: "search-scope-kinds", actions: kinds.map { scope in
            TranscriberAction(id: "search-scope-\(scope.label)", title: scope.label, symbol: scope.symbol,
                         mark: scope == current ? .on : .off) {
                request = scope.applied(to: request)
            }
        }, kind: .radio))
        if !showsPeopleList {
            sections.append(TranscriberActionSection(id: "search-sort", title: "Sort by", actions: GlobalSearchSort.allCases.map { sort in
                TranscriberAction(id: "search-sort-\(sort.rawValue)", title: sort.rawValue, symbol: sort.symbol,
                             mark: model.sort == sort ? .on : .off) {
                    model.sort = sort
                }
            }, kind: .radio))
        }
        return TranscriberMenuTrigger(itemID: "global-search.scope", title: "Search scope", sections: sections,
                                 keepsSectionTitles: true, help: "Choose what to search", variant: .list) {
            TranscriberScopeChipLabel(title: showsPeopleList ? scopeTitle : GlobalSearchSort.chipTitle(scope: scopeTitle, sort: model.sort))
                .transcriberScopeChip()
        }
        .accessibilityLabel("Search scope")
        .accessibilityValue(current.label)
    }

    // MARK: - Rows

    private func personRow(_ person: MeetingParticipantDraft) -> some View {
        let highlightTerms = TranscriberSearchHighlightLogic.terms(in: request.text)
        return TranscriberListRow(
            icon: .avatar(person.displayName),
            title: person.displayName,
            subtitle: person.emailAddress,
            titleHighlights: highlightTerms,
            subtitleHighlights: highlightTerms,
            accessories: model.peopleMeetingCounts[person.participantIdentifier]
                .map { [.text(GlobalSearchRowLogic.meetingCountLabel($0))] } ?? [],
            isSelected: person.participantIdentifier == model.selection,
            accessibilityHint: "Show meetings",
            onSelect: { model.selection = person.participantIdentifier },
            onActivate: { model.selection = person.participantIdentifier; openSelection() }
        )
        .transcriberItemContextMenu(
            itemID: person.participantIdentifier,
            title: person.displayName,
            sections: rowActionSections(title: person.displayName),
            onSelect: { model.selection = person.participantIdentifier },
            onClose: { fieldFocused = true }
        )
    }

    private func resultRow(_ result: GlobalSearchResult, highlightTerms: [String]) -> some View {
        let row = GlobalSearchRowLogic.row(for: result, now: fixedNow ?? Date())
        return TranscriberListRow(
            icon: row.icon,
            title: row.title,
            subtitle: row.subtitle,
            titleHighlights: highlightTerms,
            subtitleHighlights: highlightTerms,
            accessories: row.accessories,
            isSelected: result.id == model.selection,
            onSelect: { model.selection = result.id },
            onActivate: { model.selection = result.id; openSelection() }
        )
        .transcriberItemContextMenu(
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
        else if showsStartChoices { focusedStartScope = GlobalSearchRowLogic.startScopes.first }
    }

    /// Whether the panel stands before a search: nothing typed, no person opened, no people list,
    /// preview or error in the way.
    private var showsStartChoices: Bool {
        preview.text == nil && model.error == nil && !showsPeopleList && request.person == nil
            && request.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var showsFilterRow: Bool {
        request.person != nil || (!request.showsPeople && (showsAppFilter || !request.app.isEmpty))
    }

    private var hasSelection: Bool {
        guard !model.answersEarlierQuery else { return false }
        return showsPeopleList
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
            canCopyPreview: preview.error == nil,
            appFilter: request.app
        )
    }

    private var hasActiveFilters: Bool {
        GlobalSearchActionLogic.hasActiveFilters(actionContext)
    }

    /// Before typing: what search covers, then the kinds as buttons, so no choice hides in the
    /// scope chip. A press sets the kind and leaves the caret in the field.
    private var startChoices: some View {
        let current = GlobalSearchScope(request)
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            Text(GlobalSearchRowLogic.preSearchMessage(for: current))
                .font(TranscriberTheme.body())
                .foregroundStyle(TranscriberTheme.textSecondary)
            ViewThatFits(in: .horizontal) {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    ForEach(GlobalSearchRowLogic.startRows, id: \.self) { row in
                        HStack(spacing: TranscriberTheme.spacing8) {
                            ForEach(row, id: \.self) { startButton($0, current: current) }
                        }
                    }
                }
                TranscriberWordFlowLayout(spacing: TranscriberTheme.spacing8) {
                    ForEach(GlobalSearchRowLogic.startScopes, id: \.self) { startButton($0, current: current) }
                }
            }
        }
        // On the text line of the search field and the rows, with equal room above and below.
        .padding(.horizontal, TranscriberTheme.spacing16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func startButton(_ scope: GlobalSearchScope, current: GlobalSearchScope) -> some View {
        let button = Button { choose(scope) } label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberStoredIcon(symbol: scope.symbol, size: TranscriberTheme.glyphSmall)
                    .accessibilityHidden(true)
                Text(scope.label).font(TranscriberTheme.captionMedium()).lineLimit(1)
            }
            .padding(.horizontal, rem(TranscriberControlSize.regular.sidePadding))
        }
        .buttonStyle(.transcriber(scope == current ? .tinted : .secondary, size: .regular))
        .fixedSize()
        .focused($focusedStartScope, equals: scope)
        // Shift-Tab arrives as the back tab character, not as Tab with Shift.
        .onKeyPress(keys: [.tab, KeyEquivalent("\u{19}")]) { press in
            tabFromStart(scope, backwards: press.modifiers.contains(.shift))
        }
        .accessibilityAddTraits(scope == current ? .isSelected : [])
        // A picture rings the one kind Tab would focus, so only the focused control carries the ring.
        if let pictureFocusedStartScope {
            let state: TranscriberPictureState? = scope == pictureFocusedStartScope ? .focused : nil
            return AnyView(button.transcriberPictureState(state))
        }
        return AnyView(button)
    }

    private func choose(_ scope: GlobalSearchScope) {
        request = scope.applied(to: request)
        fieldFocused = true
    }

    /// Tab walks the kind buttons and comes back to the field at either end, so it stays in the panel.
    private func tabFromStart(_ scope: GlobalSearchScope, backwards: Bool) -> KeyPress.Result {
        let scopes = GlobalSearchRowLogic.startScopes
        let next = (scopes.firstIndex(of: scope) ?? 0) + (backwards ? -1 : 1)
        if scopes.indices.contains(next) { focusedStartScope = scopes[next] } else { fieldFocused = true }
        return .handled
    }

    /// The first answer to a query is on its way and nothing is listed yet. The foot says so, so
    /// nothing moves here.
    private var waitingView: some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
    }

    private func errorView(_ reason: String) -> some View {
        emptyBlock(symbol: "exclamationmark.circle", title: GlobalSearchRowLogic.errorTitle(reason),
                   detail: GlobalSearchRowLogic.errorDetail, button: GlobalSearchRowLogic.retryTitle) { request.retry += 1 }
    }

    /// A complete search with nothing left names the words, and a narrowed one offers to clear.
    private var noMatchesView: some View {
        let narrowed = hasActiveFilters
        return emptyBlock(symbol: "magnifyingglass", title: GlobalSearchRowLogic.noMatchMessage(query: request.text),
                          detail: narrowed ? GlobalSearchRowLogic.noMatchFilteredDetail : GlobalSearchRowLogic.noMatchDetail,
                          button: narrowed ? GlobalSearchRowLogic.clearFiltersTitle : GlobalSearchRowLogic.clearSearchTitle) {
            if narrowed { clearFilters() } else { request.text = "" }
        }
    }

    private var noPeopleView: some View {
        emptyBlock(symbol: "person.2", title: GlobalSearchRowLogic.noPeopleTitle, detail: GlobalSearchRowLogic.noPeopleDetail,
                   button: GlobalSearchRowLogic.clearFiltersTitle) { clearFilters() }
    }

    private var unavailableView: some View {
        emptyBlock(symbol: "magnifyingglass", title: GlobalSearchRowLogic.unavailableTitle,
                   detail: GlobalSearchRowLogic.unavailableMessage, button: GlobalSearchRowLogic.retryTitle) { request.retry += 1 }
    }

    /// The one empty, no results and error part of the app, at its shared place and gaps.
    private func emptyBlock(symbol: String, title: String, detail: String, button: String,
                            action: @escaping () -> Void) -> some View {
        TranscriberEmptyState(symbol: symbol, title: title, detail: detail) {
            Button(action: action) { TranscriberButtonLabel(button) }
                .buttonStyle(.transcriber(.secondary, size: .regular))
        }
        // The panel is as high as its shortest list, so a long query ends in dots on the title's
        // one line and the button stays in sight. The field above still shows all of it.
        .lineLimit(1)
        .padding(.horizontal, TranscriberTheme.spacing24)
        .transcriberEmptyPlacement()
    }

    private func clearFilters() {
        request = request.clearingFilters()
        showsAppFilter = false
    }

    private var actionSections: [TranscriberActionSection] {
        itemActionSections(for: actionContext, title: selectedItemTitle ?? "Actions")
    }

    private func rowActionSections(title: String) -> [TranscriberActionSection] {
        let context = GlobalSearchActionContext(
            scope: GlobalSearchScope(request),
            period: request.period,
            hasSelection: true,
            showsPeopleList: showsPeopleList,
            hasPerson: request.person != nil,
            hasMore: model.hasMore,
            isPreviewing: preview.text != nil,
            canCopyPreview: preview.error == nil,
            appFilter: request.app
        )
        return itemActionSections(for: context, title: title)
    }

    private func itemActionSections(for context: GlobalSearchActionContext, title: String) -> [TranscriberActionSection] {
        var filterRows = [
            TranscriberAction(id: "scope", title: GlobalSearchActionLogic.scopeTitle,
                         symbol: "line.3.horizontal.decrease.circle",
                         children: [TranscriberActionSection(id: "scopes", actions: GlobalSearchActionLogic.scopes(context).map(action),
                                                        kind: .radio)]),
        ]
        let periods = GlobalSearchActionLogic.periods(context)
        if !periods.isEmpty {
            filterRows.append(TranscriberAction(id: "period", title: GlobalSearchActionLogic.periodTitle, symbol: "calendar",
                                           children: [TranscriberActionSection(id: "periods", actions: periods.map(action),
                                                                          kind: .radio)]))
        }
        if !context.showsPeopleList {
            filterRows.append(TranscriberAction(id: "app-filter", title: GlobalSearchActionLogic.appFilterTitle, symbol: "app.badge") {
                showsAppFilter = true
                appFilterFocused = true
            })
        }
        let filters = TranscriberAction(id: "search-filters", title: GlobalSearchActionLogic.filtersTitle,
                                   symbol: "line.3.horizontal.decrease.circle",
                                   children: [TranscriberActionSection(id: "search-filters-page", actions: filterRows)])
        return [
            TranscriberActionSection(id: "primary", title: title,
                                actions: GlobalSearchActionLogic.primary(context).map(action)),
            TranscriberActionSection(id: "filters", actions: [filters]),
        ]
    }

    private func action(_ item: GlobalSearchActionItem) -> TranscriberAction {
        TranscriberAction(id: String(describing: item.id), title: item.title, symbol: item.symbol,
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

    private func run(_ action: TranscriberAction) {
        guard let action = actions.run(action) else { return }
        action.perform()
    }

    /// Keys of the panel's window. While the action panel is open it takes the arrows, Return and
    /// Escape; otherwise the search field keeps them and only Command-K and action keys come here.
    private func handleKey(_ command: TranscriberListCommand) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        let root = actionSections
        if actions.isOpen {
            switch command {
            case .moveUp, .moveDown:
                actions.move(by: command == .moveUp ? -1 : 1, root: root)
            case .activate:
                let current = actions.selectedID(root: root)
                if let action = TranscriberActionPanelLogic.flattened(actions.visibleSections(root: root)).first(where: { $0.id == current }) {
                    run(action)
                }
            case .escape:
                actions.back()
            case .itemMenu:
                return false
            case .shortcut(let shortcut):
                if shortcut == GlobalSearchShortcuts.actions { actions.close(); return true }
                guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: actions.currentSections(root: root)) else { return false }
                run(action)
            }
            return true
        }
        switch GlobalSearchKeyLogic.outcome(for: command) {
        case .passThrough:
            return false
        case .move(let delta):
            guard routesListKey else { return false }
            model.move(delta)
            return true
        case .open:
            guard routesListKey else { return false }
            // The rows of an earlier query do not answer what is typed now.
            if !model.answersEarlierQuery { openSelection() }
            return true
        case .escape:
            guard routesListKey else { return false }
            escape()
            return true
        case .toggleActions:
            toggleActions()
            return true
        case .itemMenu:
            guard let selection = model.selection else { return false }
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: selection)
        case .action(let shortcut):
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: root) else { return false }
            run(action)
            return true
        }
    }

    private var routesListKey: Bool {
        GlobalSearchFocusLogic.routesListKey(fieldFocused: fieldFocused,
                                             composing: TranscriberSearchFieldLogic.isComposing(in: NSApp.keyWindow))
    }

    private var actionPanelOverlay: some View {
        let root = actionSections
        return ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { actions.close() }
                .accessibilityHidden(true)
            TranscriberActionPanel(
                pageTitle: actions.pageTitle,
                sections: actions.visibleSections(root: root),
                selectedID: actions.selectedID(root: root),
                query: $actions.query,
                maximumHeight: GlobalSearchPanelLayout.actionPanelMaximumHeight(panelHeight: drawnHeight / TranscriberTheme.zoom.factor),
                listedSections: actions.currentSections(root: root),
                onRun: { run($0) }
            )
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { actionPanelHeight = $0 }
            .padding(.trailing, TranscriberTheme.spacing8)
            .padding(.bottom, rem(TranscriberActionBar.height) + rem(GlobalSearchPanelLayout.actionPanelBottomGap))
        }
    }

    private func backToPeople() {
        request.person = nil
        request.text = peopleSearchText
    }

    private func loadMore() {
        Task { await model.loadMore(request, using: controller.globalSearchWorker) }
    }

    private func previewView(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            HStack {
                Button { preview.clear() } label: { TranscriberButtonLabel("Back to results") }
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    copied = true
                } label: { TranscriberButtonLabel(copied ? "Copied" : "Copy text") }
                    .disabled(preview.error != nil)
            }.buttonStyle(.transcriber(.quiet, size: .regular))
            // The quiet buttons' side room hangs outside, so their words stand on the title's lines.
            .padding(.horizontal, -rem(TranscriberControlSize.regular.sidePadding))
            if let error = preview.error {
                Text(error).font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
            }
            if let result = preview.source {
                Text(result.kind.searchLabel + " · " + result.date.formatted(date: .abbreviated, time: .shortened))
                    .font(TranscriberTheme.headline())
            }
            // The words the rows marked stay marked in the text they opened.
            ScrollView {
                TranscriberSearchHighlight(text, terms: TranscriberSearchHighlightLogic.terms(in: request.text),
                                           font: TranscriberTheme.body())
                    .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        // The text line of the panel's rows and field.
        .padding(.horizontal, TranscriberTheme.spacing16).padding(.vertical, TranscriberTheme.spacing20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func close() { openTask?.cancel(); hide() }

    /// Takes the panel off the window; the overlay fades it out.
    private func hide() { appState.globalSearchPresented = false }

    /// Escape empties a typed search first and closes the panel only when the field is empty.
    private func escape() {
        switch TranscriberSearchFieldLogic.escape(text: request.text) {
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
                case .unavailable: navigationError = "This item is temporarily unavailable."; return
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
                }
            } catch {
                guard !Task.isCancelled else { return }
                navigationError = "This item couldn’t be opened."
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

/// One state of the panel for the screenshot reference: a search that fails or hangs, a full list,
/// people or a text preview. The app never sets it.
struct GlobalSearchRenderState {
    var results: [GlobalSearchResult] = []
    var people: [MeetingParticipantDraft] = []
    var peopleMeetingCounts: [String: Int] = [:]
    var error: String?
    var isLoading = false
    var previewText: String?
}

private struct GlobalSearchRenderStateKey: EnvironmentKey {
    static let defaultValue: GlobalSearchRenderState? = nil
}

/// The one kind button a picture rings, as Tab would focus it walking from the field. The app
/// never sets it. Nil leaves every control to its own focus.
private struct GlobalSearchPictureFocusedStartScopeKey: EnvironmentKey {
    static let defaultValue: GlobalSearchScope? = nil
}

extension EnvironmentValues {
    var globalSearchRenderState: GlobalSearchRenderState? {
        get { self[GlobalSearchRenderStateKey.self] }
        set { self[GlobalSearchRenderStateKey.self] = newValue }
    }

    var globalSearchPictureFocusedStartScope: GlobalSearchScope? {
        get { self[GlobalSearchPictureFocusedStartScopeKey.self] }
        set { self[GlobalSearchPictureFocusedStartScopeKey.self] = newValue }
    }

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
    let controller: TranscriberController
    let appState: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if appState.globalSearchPresented {
                GeometryReader { proxy in
                    ZStack(alignment: .top) {
                        TranscriberTheme.shadow.opacity(GlobalSearchTransition.scrimOpacity)
                            .contentShape(Rectangle())
                            .onTapGesture { appState.globalSearchPresented = false }
                            .accessibilityHidden(true)
                        GlobalSearchPanel(controller: controller, appState: appState, containerSize: proxy.size)
                            .transcriberTopHighlight(radius: rem(GlobalSearchTransition.cornerRadius))
                            .overlay {
                                RoundedRectangle(cornerRadius: rem(GlobalSearchTransition.cornerRadius))
                                    .strokeBorder(TranscriberTheme.listBorder, lineWidth: 1)
                                    .allowsHitTesting(false)
                            }
                            .transcriberElevation(.spotlight)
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
struct GlobalSearchFocusReturn: NSViewRepresentable {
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
/// Local names of the panel. The theme applies the window zoom when it reads a length.
private enum GlobalSearchPanelMetrics {
    /// The scroll target above a list's first row and its section title.
    static let listTop = "globalSearch.listTop"
    /// The space a cut list measures its rows against.
    static let cutListSpace = "globalSearch.cutList"
    static var appFilterWidth: CGFloat { rem(220) }
}

// MARK: - 10. CUT LIST
/// A list longer than its panel: whole rows at rest over the More below line, which goes once the
/// last row is in view and leaves the rows its place, and a fade at an edge a scrolled list cuts.
private struct GlobalSearchCutList<Content: View>: View {
    /// The whole rows' height in unzoomed points, nil when every row shows.
    let rows: CGFloat?
    @ViewBuilder let content: () -> Content
    /// The list's top and bottom against the viewport, in drawn points.
    @State private var start: CGFloat = 0
    @State private var end: CGFloat = .greatestFiniteMagnitude

    var body: some View {
        let showsEnd = rows.map { TranscriberActionPanelLogic.listEndIsInView(end: end / rem(1), rowsHeight: $0) } ?? true
        let isScrolled = start < -TranscriberTheme.hairline
        VStack(spacing: 0) {
            ScrollView {
                content()
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(GlobalSearchPanelMetrics.cutListSpace)) } action: {
                        start = $0.minY
                        end = $0.maxY
                    }
            }
            .coordinateSpace(name: GlobalSearchPanelMetrics.cutListSpace)
            .frame(maxHeight: rows.map { rem($0 + (showsEnd ? TranscriberListMetrics.actionPanelMoreHeight : 0)) } ?? .infinity)
            .overlay(alignment: .top) {
                if rows != nil, isScrolled { fade(from: .top, to: .bottom) }
            }
            .overlay(alignment: .bottom) {
                if isScrolled, !showsEnd { fade(from: .bottom, to: .top) }
            }
            if !showsEnd { TranscriberActionPanelMore() }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func fade(from: UnitPoint, to: UnitPoint) -> some View {
        LinearGradient(colors: [TranscriberTheme.backgroundBase, TranscriberTheme.backgroundBase.opacity(0)],
                       startPoint: from, endPoint: to)
            .frame(height: rem(TranscriberListMetrics.actionPanelFadeHeight))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
