// ───────────────────────────────────────────────────────────────
// MODULE: Speaker Backfill Review View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore

// MARK: - 1b. COPY AND IDLE IDENTITY
/// One eligible meeting, named before the review starts so the reader knows what will run.
struct SpeakerBackfillIdleMeeting: Equatable, Sendable {
    let id: Int64
    let title: String
    let startTime: String
    let durationSeconds: Double
}

/// The review sheet's copy and formatting rules.
enum SpeakerBackfillReviewCopy {
    static let title = "Review older meetings"
    static let detail = "Compare the recording with saved voices on this Mac. Names change only when you accept them."

    static func countLabel(_ count: Int) -> String {
        switch count {
        case 0: return "No meetings to review"
        case 1: return "1 meeting to review"
        default: return "\(count) meetings to review"
        }
    }

    static func durationLabel(_ seconds: Double) -> String {
        MeetingsListFormatting.recordingLength(seconds) ?? "0s"
    }

    /// A recording's date and length, such as "8 Oct 2026 · 32m".
    static func meetingDetail(startTime: String, durationSeconds: Double,
                              locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let standard = ISO8601DateFormatter()
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let date = standard.date(from: startTime) ?? fractional.date(from: startTime)
        var style = Date.FormatStyle().day().month(.abbreviated).year()
        style.locale = locale
        style.timeZone = timeZone
        let dateText = date.map { $0.formatted(style) } ?? startTime
        return dateText + " · " + durationLabel(durationSeconds)
    }

    /// Every detail padded in front to the width of the widest one. A list column sizes itself to
    /// its own value, and one width for all rows lets every long title end at the same place.
    @MainActor
    static func columnDetails(_ details: [String]) -> [String] {
        // The hair space is the narrowest space, so the widths differ by less than a reader sees.
        let pad = "\u{200A}"
        let widths = details.map { TranscriberListColumn.tabularWidth($0) }
        let widest = widths.max() ?? 0
        // A width is rounded up to a whole point and a hair space is narrower than one, so many are
        // measured together.
        let sample = 50
        let room = TranscriberListColumn.tabularWidth(String(repeating: pad, count: sample) + "0")
            - TranscriberListColumn.tabularWidth("0")
        let step = max(room / CGFloat(sample), 0.1)
        return zip(details, widths).map { detail, width in
            String(repeating: pad, count: Int(((widest - width) / step).rounded())) + detail
        }
    }
}

// MARK: - 2. SPEAKER BACKFILL REVIEW MODEL

/// Listing candidates and undoing a batch never diarize, yet the service only exists
/// with a diarizer.
private let inertDiarize: @Sendable (URL) async throws -> SpeakerBackfillDiarization = { _ in
    (segments: [], prints: [:])
}

/// The undo of a cancelled run outlives the sheet that started it, so a reopened sheet
/// finds it here and keeps Start off until it ends. Keyed by database, so two stores
/// never share an entry. An entry removes itself when its undo ends.
@MainActor
enum SpeakerBackfillPendingUndo {
    private static var pending: [URL: (token: UUID, task: Task<Bool, Never>)] = [:]

    static func task(for databaseURL: URL) -> Task<Bool, Never>? {
        Self.pending[databaseURL.standardizedFileURL]?.task
    }

    static func track(_ task: Task<Bool, Never>, for databaseURL: URL) {
        let key = databaseURL.standardizedFileURL
        let token = UUID()
        Self.pending[key] = (token: token, task: task)
        Task { @MainActor in
            _ = await task.value
            if Self.pending[key]?.token == token { Self.pending[key] = nil }
        }
    }
}

/// The report and the decisions of the last finished review, kept after its sheet closes
/// so the names that review wrote stay undoable. One entry per database: a newer finished
/// review replaces the older one, and only the newest review stays undoable.
@MainActor
@Observable
final class SpeakerBackfillLastReviews {
    struct Entry: Equatable {
        let report: SpeakerBackfillReport
        let decisions: [String: Bool]
    }

    static let shared = SpeakerBackfillLastReviews()

    private(set) var entries: [URL: Entry] = [:]

    func entry(for databaseURL: URL) -> Entry? {
        entries[databaseURL.standardizedFileURL]
    }

    func record(report: SpeakerBackfillReport, decisions: [String: Bool], for databaseURL: URL) {
        entries[databaseURL.standardizedFileURL] = Entry(report: report, decisions: decisions)
    }

    func clear(for databaseURL: URL) {
        entries[databaseURL.standardizedFileURL] = nil
    }

    /// The sheet and the page undo through this one write, so a review is removed the same
    /// way wherever it is undone from.
    nonisolated static func undoWrite(
        batchID: String,
        rejected: [(meetingID: Int64, rejection: SpeakerRejection)],
        databaseURL: URL,
        config: AppConfig
    ) async throws {
        try await Task.detached(priority: .userInitiated) {
            let store = DictationStore(databaseURL: databaseURL)
            try SpeakerBackfillService(
                store: store,
                config: { config },
                diarize: inertDiarize
            ).undo(batchID: batchID, removing: rejected)
        }.value
    }

    /// False keeps the entry, so a store that refused the delete can be asked again.
    func undo(for databaseURL: URL, config: AppConfig) async -> Bool {
        guard let entry = entry(for: databaseURL) else { return false }
        // A rejection row carries no batch id, so the ones the review recorded are named here.
        let rejected = entry.report.suggestions.filter { entry.decisions[$0.id] == false }.map {
            (meetingID: $0.meetingID, rejection: SpeakerRejection(route: $0.route, speakerLabel: $0.label, personID: $0.personID))
        }
        do {
            try await Self.undoWrite(
                batchID: entry.report.batchID,
                rejected: rejected,
                databaseURL: databaseURL,
                config: config
            )
        } catch {
            return false
        }
        clear(for: databaseURL)
        return true
    }
}

/// Owns one review pass: it counts what can be reviewed, runs the backfill on a store of
/// its own, and records a decision only after the store took it.
@MainActor
@Observable
final class SpeakerBackfillReviewModel {
    enum Phase: Equatable {
        case idle
        case running(done: Int, total: Int)
        case finished
    }

    private(set) var phase: Phase = .idle
    private(set) var candidateCount: Int?
    /// The eligible recordings with their title, date and length, kept until a run starts.
    private(set) var idleMeetings: [SpeakerBackfillIdleMeeting] = []
    private(set) var report: SpeakerBackfillReport?
    private(set) var decisions: [String: Bool] = [:]
    private(set) var errorMessage: String?
    private(set) var isWorking = false

    private let controller: TranscriberController
    /// Names the current pass, so a stopped one cannot deliver a report over a newer run.
    private var runID = UUID()
    private var runTask: Task<SpeakerBackfillReport, Error>?
    /// The batch of the run in flight, so a Cancel that lands after the run finished can still undo it.
    private var runBatchID: String?

    typealias CancelUndo = @Sendable (Task<SpeakerBackfillReport, Error>, String) async throws -> Void
    /// Nil runs the service's own cancel. Tests pass a closure that can hold the undo.
    private let cancelUndo: CancelUndo?
    /// Nil diarizes through the controller. Tests pass a closure that yields fixed prints.
    private let diarize: (@Sendable (URL) async throws -> SpeakerBackfillDiarization)?
    /// Holds a finished review past its sheet, so the page can still undo what it wrote.
    private let lastReviews: SpeakerBackfillLastReviews
    /// Set once a render pinned the state, so the sheet's own load leaves it alone.
    private var isPinned = false

    init(
        controller: TranscriberController,
        cancelUndo: CancelUndo? = nil,
        diarize: (@Sendable (URL) async throws -> SpeakerBackfillDiarization)? = nil,
        lastReviews: SpeakerBackfillLastReviews = .shared
    ) {
        self.controller = controller
        self.cancelUndo = cancelUndo
        self.diarize = diarize
        self.lastReviews = lastReviews
        // A sheet reopened while an earlier sheet's undo still runs waits for that undo.
        if let pending = SpeakerBackfillPendingUndo.task(for: controller.speakerIdentityStore.resolvedDatabaseURL) {
            isWorking = true
            Task { @MainActor [weak self] in
                let undone = await pending.value
                guard let self else { return }
                await self.loadCandidates()
                if !undone { self.errorMessage = "The review could not be undone." }
                self.isWorking = false
            }
        }
    }

    var voiceMemoryEnabled: Bool { controller.config.speakerVoiceMemoryEnabled }

    /// Start stays off while a cancelled run's undo is pending, so a new run never
    /// overlaps the rows that undo removes.
    var canStart: Bool { (candidateCount ?? 0) > 0 && !isWorking }

    /// Holds the sheet in one fixed state for a render, which is drawn at once and cannot wait
    /// for a run to get there. Only renders call it.
    func pinForRender(
        phase: Phase,
        meetings: [SpeakerBackfillIdleMeeting] = [],
        report: SpeakerBackfillReport? = nil,
        decisions: [String: Bool] = [:]
    ) {
        self.phase = phase
        candidateCount = meetings.count
        idleMeetings = meetings
        self.report = report
        self.decisions = decisions
        isPinned = true
    }

    /// A skipped meeting may lack a recording or a readable start time, and its transcript
    /// may hold no time stamps, so the line names both the recording and the transcript.
    static func skippedSummary(_ count: Int) -> String {
        "\(count) skipped: the recording or the transcript could not be used."
    }

    /// The line a finished review shows when it has no suggestion.
    static func noSuggestionNote(_ report: SpeakerBackfillReport) -> String {
        // With every meeting skipped no voice was compared, so nothing can be said about matches.
        report.reviewedMeetingIDs.isEmpty ? "No meeting could be reviewed." : "No stored voice matched these meetings."
    }

    /// The idle state keeps each eligible recording's title, date and length, so the reader sees
    /// what will run before processing starts.
    func loadCandidates() async {
        guard !isPinned else { return }
        let databaseURL = controller.speakerIdentityStore.resolvedDatabaseURL
        let config = controller.config
        do {
            let loaded = try await Task.detached(priority: .userInitiated) { () -> (count: Int, meetings: [SpeakerBackfillIdleMeeting]) in
                let store = DictationStore(databaseURL: databaseURL)
                let candidates = try SpeakerBackfillService(
                    store: store,
                    config: { config },
                    diarize: inertDiarize
                ).candidates()
                let meetings = try candidates.compactMap { candidate -> SpeakerBackfillIdleMeeting? in
                    guard let record = try store.meeting(id: candidate.meetingID) else { return nil }
                    return SpeakerBackfillIdleMeeting(
                        id: candidate.meetingID,
                        title: record.title.isEmpty ? candidate.title : record.title,
                        startTime: record.startTime,
                        durationSeconds: record.durationSeconds
                    )
                }
                return (candidates.count, meetings)
            }.value
            candidateCount = loaded.count
            idleMeetings = loaded.meetings
            errorMessage = nil
        } catch {
            // A count that can no longer be read must not keep Start enabled.
            candidateCount = nil
            idleMeetings = []
            errorMessage = "Older meetings could not be listed."
        }
    }

    func start() {
        guard phase == .idle, runTask == nil, !isWorking, voiceMemoryEnabled else { return }
        let config = controller.config
        let databaseURL = controller.speakerIdentityStore.resolvedDatabaseURL
        let diarize: @Sendable (URL) async throws -> SpeakerBackfillDiarization
        if let injected = self.diarize {
            diarize = injected
        } else {
            diarize = { [controller] url in
                try await controller.diarizeRecordingWithSpeakerPrints(at: url)
            }
        }
        let token = UUID()
        let batchID = UUID().uuidString
        runID = token
        runBatchID = batchID
        errorMessage = nil
        // Cancel shows before the run reports any progress.
        phase = .running(done: 0, total: candidateCount ?? 0)
        let run = Task.detached(priority: .utility) {
            let service = SpeakerBackfillService(
                store: DictationStore(databaseURL: databaseURL),
                config: { config },
                diarize: diarize
            )
            let candidates = try service.candidates()
            return try await service.run(candidates, batchID: batchID) { done, total in
                Task { @MainActor [weak self] in
                    guard let self, self.runID == token, self.runTask != nil else { return }
                    self.phase = .running(done: done, total: total)
                }
            }
        }
        runTask = run
        Task { @MainActor [weak self] in
            do {
                let report = try await run.value
                guard let self, self.runID == token else { return }
                self.report = report
                self.decisions = [:]
                self.phase = .finished
                // A cancelled pass removed its own rows, so it must not hide the review before it.
                if !report.cancelled {
                    self.lastReviews.record(report: report, decisions: [:], for: databaseURL)
                }
                self.runTask = nil
                self.runBatchID = nil
            } catch {
                guard let self, self.runID == token else { return }
                self.errorMessage = "The review stopped: a meeting could not be read."
                self.phase = .idle
                self.runTask = nil
                self.runBatchID = nil
            }
        }
    }

    /// A run still going drops its own rows. A run that finished before its report showed is
    /// undone by its batch id here, because that report is never shown. Start stays off until
    /// that undo ends, also when it fails, and also in a sheet reopened meanwhile.
    func cancel() {
        if let run = runTask, let batchID = runBatchID {
            let config = controller.config
            let databaseURL = controller.speakerIdentityStore.resolvedDatabaseURL
            let undo: CancelUndo = cancelUndo ?? { pending, batch in
                try await SpeakerBackfillService(
                    store: DictationStore(databaseURL: databaseURL),
                    config: { config },
                    diarize: inertDiarize
                ).cancel(run: pending, batchID: batch)
            }
            isWorking = true
            let pending = Task.detached(priority: .userInitiated) { () -> Bool in
                do {
                    try await undo(run, batchID)
                    return true
                } catch {
                    return false
                }
            }
            SpeakerBackfillPendingUndo.track(pending, for: databaseURL)
            Task { @MainActor [weak self] in
                guard await pending.value else {
                    self?.errorMessage = "The review could not be undone."
                    self?.isWorking = false
                    return
                }
                await self?.loadCandidates()
                self?.isWorking = false
            }
        }
        runTask = nil
        runBatchID = nil
        runID = UUID()
        report = nil
        phase = .idle
    }

    /// A sheet closed during a run cancels it, so its rows are undone like a pressed Cancel.
    /// A finished review keeps its suggestions.
    func sheetClosed() {
        guard runTask != nil, runBatchID != nil else { return }
        cancel()
    }

    func accept(_ suggestion: SpeakerBackfillSuggestion) async {
        await record(suggestion, accepted: true) { service in
            try service.accept(meetingID: suggestion.meetingID, route: suggestion.route, label: suggestion.label)
        }
    }

    func reject(_ suggestion: SpeakerBackfillSuggestion) async {
        await record(suggestion, accepted: false) { service in
            try service.reject(
                meetingID: suggestion.meetingID,
                route: suggestion.route,
                label: suggestion.label,
                personID: suggestion.personID
            )
        }
    }

    func acceptAll() async {
        for suggestion in report?.suggestions ?? [] where decisions[suggestion.id] == nil {
            await accept(suggestion)
            // A failed write leaves the rest undecided, so the message it set stays true.
            if errorMessage != nil { return }
        }
    }

    /// One delete removes every row this pass wrote, including the names accepted here, and
    /// drops the rejections this pass recorded.
    func undo() async {
        guard let report else { return }
        let batchID = report.batchID
        // A rejection row carries no batch id, so the ones this pass recorded are named here.
        let rejected = report.suggestions.filter { decisions[$0.id] == false }.map {
            (meetingID: $0.meetingID, rejection: SpeakerRejection(route: $0.route, speakerLabel: $0.label, personID: $0.personID))
        }
        let config = controller.config
        let databaseURL = controller.speakerIdentityStore.resolvedDatabaseURL
        isWorking = true
        defer { isWorking = false }
        do {
            try await SpeakerBackfillLastReviews.undoWrite(
                batchID: batchID,
                rejected: rejected,
                databaseURL: databaseURL,
                config: config
            )
        } catch {
            errorMessage = "The review could not be undone."
            return
        }
        // A review that is undone leaves no entry, so the page stops offering its undo. A pass
        // that holds no entry of its own must leave the entry of an earlier review alone.
        if lastReviews.entry(for: databaseURL)?.report.batchID == batchID {
            lastReviews.clear(for: databaseURL)
        }
        self.report = nil
        decisions = [:]
        phase = .idle
        errorMessage = nil
        await loadCandidates()
    }

    /// One write at a time keeps the decision record in step with the store.
    private func record(
        _ suggestion: SpeakerBackfillSuggestion,
        accepted: Bool,
        _ apply: @escaping @Sendable (SpeakerAssignmentService) throws -> Void
    ) async {
        guard !isWorking else { return }
        isWorking = true
        errorMessage = nil
        let config = controller.config
        let databaseURL = controller.speakerIdentityStore.resolvedDatabaseURL
        defer { isWorking = false }
        do {
            try await Task.detached(priority: .userInitiated) {
                let service = SpeakerAssignmentService(
                    store: DictationStore(databaseURL: databaseURL),
                    config: { config }
                )
                try apply(service)
            }.value
            decisions[suggestion.id] = accepted
            // The page reads this entry, so every decision the store took is filed with the report.
            if let report {
                lastReviews.record(report: report, decisions: decisions, for: databaseURL)
            }
        } catch {
            errorMessage = "That choice could not be saved."
        }
    }
}

// MARK: - 3. SPEAKER BACKFILL REVIEW VIEW

/// A page hands this view a controller and nothing else; every write it makes goes
/// through its own store connection off the main actor.
struct SpeakerBackfillReviewView: View {
    @State private var model: SpeakerBackfillReviewModel
    private let onCancel: (() -> Void)?

    init(controller: TranscriberController, onCancel: (() -> Void)? = nil) {
        _model = State(initialValue: SpeakerBackfillReviewModel(controller: controller))
        self.onCancel = onCancel
    }

    /// Tests supply a model built with fixed diarization and undo closures.
    init(model: SpeakerBackfillReviewModel, onCancel: (() -> Void)? = nil) {
        _model = State(initialValue: model)
        self.onCancel = onCancel
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header and actions stay; only the list scrolls, so no length of review pushes them out.
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
                    Text(SpeakerBackfillReviewCopy.title)
                        .font(TranscriberTheme.title3())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: TranscriberTheme.spacing8)
                    if model.phase == .idle, let count = model.candidateCount {
                        Text(SpeakerBackfillReviewCopy.countLabel(count))
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                Text(SpeakerBackfillReviewCopy.detail)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, TranscriberTheme.spacing4)
                if model.voiceMemoryEnabled, model.phase == .finished, let report = model.report {
                    footer(report)
                        .padding(.top, TranscriberTheme.spacing8)
                }
                if let errorMessage = model.errorMessage {
                    Text(errorMessage)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.destructiveText)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, TranscriberTheme.spacing8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, TranscriberTheme.spacing20)
            .padding(.top, TranscriberTheme.spacing12)
            // Rows rest whole above the fixed footer, and a band says when more wait below.
            SidebarFadingScroll(surface: TranscriberTheme.backgroundBase,
                                cue: .words(leadingInset: TranscriberTheme.spacing20),
                                keepsSystemScroller: true) {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    if model.voiceMemoryEnabled {
                        phaseContent
                    } else {
                        Text("Voice memory is off. Turn it on to review older meetings.")
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, TranscriberTheme.spacing20)
                .padding(.vertical, TranscriberTheme.spacing8)
            }
            .scrollBounceBehavior(.basedOnSize)
            bottomBar
        }
        .background(TranscriberTheme.backgroundBase)
        .task { await model.loadCandidates() }
        .onDisappear { model.sheetClosed() }
    }

    @ViewBuilder
    private var phaseContent: some View {
        switch model.phase {
        case .idle:
            idleControls
        case .running(let done, let total):
            runningControls(done: done, total: total)
        case .finished:
            finishedContent
        }
    }

    @ViewBuilder
    private var idleControls: some View {
        if model.idleMeetings.isEmpty {
            if model.candidateCount == 0 {
                Text(SpeakerBackfillReviewCopy.countLabel(0))
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        } else {
            let details = SpeakerBackfillReviewCopy.columnDetails(model.idleMeetings.map {
                SpeakerBackfillReviewCopy.meetingDetail(startTime: $0.startTime, durationSeconds: $0.durationSeconds)
            })
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(model.idleMeetings.enumerated()), id: \.element.id) { index, meeting in
                    TranscriberListRow(
                        icon: .symbol("waveform"),
                        title: meeting.title,
                        // The growing column, because a date with its year is wider than the date column.
                        accessories: [.column(details[index], .length)],
                        isSelected: false,
                        isInteractive: false,
                        onSelect: {},
                        onActivate: {}
                    )
                    // The row's own side inset would stand the glyph right of the title.
                    .padding(.horizontal, -rem(TranscriberListMetrics.rowInset))
                    .modifier(SidebarWholeRow())
                }
            }
        }
    }

    private var bottomBar: some View {
        TranscriberSheetFooter(height: 50, horizontalPadding: TranscriberTheme.spacing20) {
            Spacer(minLength: 0)
            switch model.phase {
            case .idle:
                Button { onCancel?() } label: { TranscriberSheetActionLabel("Cancel") }
                    .buttonStyle(.transcriber(.secondary))
                    .keyboardShortcut(.cancelAction)
                Button { model.start() } label: { TranscriberSheetActionLabel("Start review") }
                    .buttonStyle(.transcriber(.primary))
                    .keyboardShortcut(.defaultAction)
                    .disabled(!model.canStart || !model.voiceMemoryEnabled)
            case .running:
                Button { model.cancel() } label: { TranscriberSheetActionLabel("Cancel") }
                    .buttonStyle(.transcriber(.secondary))
                    .keyboardShortcut(.cancelAction)
            case .finished:
                Button { onCancel?() } label: { TranscriberSheetActionLabel("Done") }
                    .buttonStyle(.transcriber(.primary))
                    .keyboardShortcut(.defaultAction)
            }
        }
        // Return runs Done once the review has finished, and Escape closes it the same way.
        .background {
            if model.phase == .finished {
                Button("Close") { onCancel?() }
                    .keyboardShortcut(.cancelAction)
                    .opacity(0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private func runningControls(done: Int, total: Int) -> some View {
        TranscriberProgressBar(fraction: Double(done) / Double(max(total, 1)))

        Text("Meeting \(min(done + 1, total)) of \(total)")
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
    }

    @ViewBuilder
    private var finishedContent: some View {
        if let report = model.report {
            if report.suggestions.isEmpty {
                Text(SpeakerBackfillReviewModel.noSuggestionNote(report))
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    ForEach(report.suggestions) { suggestion in
                        row(suggestion)
                            .modifier(SidebarWholeRow())
                    }
                }
            }

            if !report.skippedMeetingIDs.isEmpty {
                Text(SpeakerBackfillReviewModel.skippedSummary(report.skippedMeetingIDs.count))
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func row(_ suggestion: SpeakerBackfillSuggestion) -> some View {
        HStack(spacing: TranscriberTheme.spacing12) {
            VStack(alignment: .leading, spacing: SpeakerBackfillReviewMetrics.suggestionTitleSpacing) {
                Text(suggestion.meetingTitle)
                    .font(TranscriberTheme.body())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text("\(suggestion.label) may be \(suggestion.displayName)")
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }

            Spacer(minLength: TranscriberTheme.spacing8)

            rowActions(suggestion)
        }
        .padding(TranscriberTheme.spacing12)
        .background(TranscriberTheme.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay(
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func rowActions(_ suggestion: SpeakerBackfillSuggestion) -> some View {
        if let accepted = model.decisions[suggestion.id] {
            Text(accepted ? "Accepted" : "Rejected")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
        } else {
            // A narrow window stacks the two choices rather than clipping one of them.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    choiceButtons(suggestion)
                }
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    choiceButtons(suggestion)
                }
            }
        }
    }

    @ViewBuilder
    private func choiceButtons(_ suggestion: SpeakerBackfillSuggestion) -> some View {
        Button {
            Task { await model.accept(suggestion) }
        } label: {
            TranscriberButtonLabel("Accept")
        }
        .buttonStyle(.transcriber(.tinted))
        .disabled(model.isWorking)

        Button {
            Task { await model.reject(suggestion) }
        } label: {
            TranscriberButtonLabel("Not this person")
        }
        .buttonStyle(.transcriber(.quiet))
        .disabled(model.isWorking)
    }

    private func footer(_ report: SpeakerBackfillReport) -> some View {
        let allDecided = report.suggestions.allSatisfy { model.decisions[$0.id] != nil }
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            HStack(spacing: TranscriberTheme.spacing8) {
                Button {
                    Task { await model.acceptAll() }
                } label: {
                    TranscriberButtonLabel("Accept all")
                }
                .buttonStyle(.transcriber(.secondary))
                .disabled(allDecided || model.isWorking)

                Spacer(minLength: TranscriberTheme.spacing8)

                Button {
                    Task { await model.undo() }
                } label: {
                    TranscriberButtonLabel("Undo this review")
                }
                .buttonStyle(.transcriber(.destructiveTinted))
                .disabled(model.isWorking)
            }

            Text("Undo also removes names you accepted in this review.")
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - SPEAKER BACKFILL REVIEW VIEW METRICS
/// Local spacing between a suggestion's title and its detail. The theme applies the window zoom
/// when it reads a length.
private enum SpeakerBackfillReviewMetrics {
    static var suggestionTitleSpacing: CGFloat { rem(2) }
}
