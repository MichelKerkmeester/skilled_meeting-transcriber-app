// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Detail View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import Combine
import SwiftUI
import TranscriberCore
import os

// MARK: - 2. MEETING DOCUMENT MODE
enum MeetingDocumentMode: Hashable {
    case notes
    case transcript
}

// MARK: - 3. MEETING NOTES SOURCE
enum MeetingNotesSource {
    case summary
    case manual
}

// MARK: - 5. MANUAL NOTES SAVE STATUS
private enum ManualNotesSaveStatus {
    case saved
    case saving

    var label: String {
        switch self {
        case .saved: return "Saved"
        case .saving: return "Saving..."
        }
    }
}

// MARK: - 6. MEETING HEADER LAYOUT
enum MeetingHeaderLayout {
    static var contextControlHeight: CGFloat { rem(28) }
}

// MARK: - 7. COMPACT MEETING FORMATTING POLICY
enum CompactMeetingFormattingPolicy {
    static func showsFormattingControls(for status: MeetingStatus, isPreparing: Bool) -> Bool {
        switch status {
        case .recording:
            return !isPreparing
        case .noteOnly:
            return true
        case .processing, .completed, .failed:
            return false
        }
    }
}

// MARK: - 8. RESPONSIVE HORIZONTAL LAYOUT
struct ResponsiveHorizontalLayout<Wide: View, Compact: View>: View {
    let wideIdentifier: String
    let compactIdentifier: String
    @ViewBuilder let wide: () -> Wide
    @ViewBuilder let compact: () -> Compact

    var body: some View {
        ViewThatFits(in: .horizontal) {
            wide()
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(wideIdentifier)
            compact()
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(compactIdentifier)
        }
    }
}

// MARK: - REGENERATE UNDO

/// Keeps the notes a regenerate is about to replace so they can be put back.
struct MeetingRegenerateUndo: Equatable {
    private(set) var meetingID: Int64?
    private(set) var previousNotes: String?

    /// Keeps the notes a regenerate is about to replace. Blank notes are not kept: there is nothing to restore.
    mutating func capture(meetingID: Int64, notes: String) {
        guard !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        self.meetingID = meetingID
        previousNotes = notes
    }

    /// The notes to restore for this meeting, or nil when there is nothing to restore here.
    func restorableNotes(for meetingID: Int64, currentNotes: String) -> String? {
        guard self.meetingID == meetingID, let previousNotes, previousNotes != currentNotes else { return nil }
        return previousNotes
    }

    mutating func clear() {
        meetingID = nil
        previousNotes = nil
    }
}

// MARK: - SEARCH TARGET

/// One global search result opening a meeting: which meeting, and the words the
/// operator typed. Holding the words lets the meeting show the text that matched.
struct MeetingSearchTarget: Equatable {
    let meetingID: Int64
    let query: String

    private static let searchOptions: NSString.CompareOptions = [.caseInsensitive, .diacriticInsensitive]

    /// The place in the meeting the reader lands on. Notes are searched before the
    /// transcript because a summary is what the reader reads first. When the whole
    /// phrase is gone, the longest word of three or more letters is enough to land
    /// on: the phrase is usually a fragment the notes were rewritten from.
    static func locate(query: String, notes: String, transcript: String) -> MeetingSearchLocation {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .none }
        if let range = matchRange(of: trimmed, in: notes) { return .notes(range) }
        if matchRange(of: trimmed, in: transcript) != nil { return .transcript(trimmed) }
        for word in searchableWords(in: trimmed) {
            if let range = matchRange(of: word, in: notes) { return .notes(range) }
            if matchRange(of: word, in: transcript) != nil { return .transcript(word) }
        }
        return .none
    }

    private static func matchRange(of text: String, in haystack: String) -> NSRange? {
        let range = (haystack as NSString).range(of: text, options: searchOptions)
        return range.location == NSNotFound ? nil : range
    }

    /// Longest first, and query order between words of the same length.
    private static func searchableWords(in query: String) -> [String] {
        let words = query
            .components(separatedBy: .whitespacesAndNewlines)
            .map { (word: $0, letters: $0.filter(\.isLetter).count) }
            .filter { $0.letters >= 3 }
        return words.enumerated()
            .sorted { left, right in
                if left.element.letters != right.element.letters { return left.element.letters > right.element.letters }
                return left.offset < right.offset
            }
            .map { $0.element.word }
    }
}

enum MeetingSearchLocation: Equatable {
    case notes(NSRange)
    case transcript(String)
    case none
}

// MARK: - 10. MEETING DETAIL VIEW
private struct SplitRecordingPreview: Identifiable {
    let id = UUID()
    let plan: MeetingSplitPlan
}

struct MeetingDetailView: View {
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MeetingDetail")
    let meeting: MeetingRecord?
    let controller: TranscriberController
    /// The dashboard sidebar the Command-K panel offers to show or hide. Absent outside the
    /// dashboard, so a page drawn on its own lists no sidebar row.
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    let appState: AppState
    let onBack: (() -> Void)?
    let backLabel: String
    /// Shared with the dashboard, which draws the action bar and the one chat composer.
    let chrome: MeetingsListChrome?
    /// Stands in for the read of the shown meeting's speaker names.
    var speakerNamesLoader: MeetingSpeakerNamesLoader? = nil
    /// Receives the markdown the notes pane is given.
    var notesPaneProbe: (@MainActor (String) -> Void)? = nil
    /// Receives the shown meeting and the meeting of the names model the transcript is given.
    var transcriptNamesProbe: (@MainActor (Int64, Int64?) -> Void)? = nil
    /// Receives the name of each speaker-name notification the view handles and whether it ran on the main thread.
    var speakerNameChangeProbe: (@MainActor (Notification.Name, Bool) -> Void)? = nil
    /// Actions the screen around the page adds to its Command-K panel, such as the meetings column toggle.
    var extraActions: [TranscriberAction] = []
    /// Filters the Meetings browser to one of the header people and returns to the list.
    var onFilterPerson: ((MeetingParticipantDraft) -> Void)? = nil
    @Environment(\.usesCompactQuickNotes) private var usesCompactQuickNotes
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.meetingsListOpenPanelQuery) private var openPanelQuery
    @State private var panel = TranscriberActionPanelState()
    @State private var toast: String?
    @State private var toastActionLabel: String?
    @State private var toastAction: (() -> Void)?
    @State private var toastGeneration = 0
    @State private var splitPreview: SplitRecordingPreview?
    @State private var isSplitting = false
    @State private var renameText = ""
    @State private var showRename = false
    @State private var peopleOpenRequest = 0
    @State private var panelNewFolder = false
    @State private var panelNewFolderName = ""
    @State private var peopleNames: [String] = []
    @State private var speakerNameChanges = 0
    @State private var showsMyNotes = false
    /// The page width in points, read from the page container for the wide and narrow rules.
    @State private var pageContentWidth: CGFloat = 0
    /// The live notes and transcript layout chosen in the recording path bar.
    @State private var recordingLayout: RecordingLayoutMode = .sideBySide
    /// The words a notes search landed on, drawn through the shared highlight on the notes text.
    @State private var notesSearchTerms: [String] = []
    /// The source time a decision, chapter or note time link asked the transcript to reveal.
    @State private var transcriptSeekRequest: TranscriptSeekRequest?
    @State private var transcriptSeekSerial = 0
    /// The People, Chapters and In folder sections of the finished meeting rail.
    @State private var contextRail = ContextRailModel()
    @Environment(\.meetingPlayerRenderPreview) private var playerRenderPreview
    @Environment(\.meetingRecordingElapsedText) private var recordingElapsedText
    @Environment(\.meetingPageRenderDocumentMode) private var renderDocumentMode
    @Environment(\.meetingNotesEditorRender) private var notesEditorRender
    private var isInProgress: Bool { meeting?.status == .recording || meeting?.status == .processing }
    @State private var isSummarizing = false
    private var isRetranscribing: Bool {
        guard let id = meeting?.id else { return false }
        return appState.meetingRetranscriptions[id]?.isRunning == true
    }
    @State private var isEditingTranscript = false
    @State private var editableTitle: String
    @State private var editableNotes: String
    @State private var editableTranscript: String
    @State private var editableManualNotes: String
    @State private var loadedMeetingID: Int64?
    @State private var manualNotesSaveStatus: ManualNotesSaveStatus = .saved
    @State private var notesSaveStatus: NotesSavedStatus = .saved
    @State private var notesSavePending = false
    @State private var notesSaveReadbackTask: DispatchWorkItem?
    @State private var pendingTemplateID: String
    @State private var regenerateUndo = MeetingRegenerateUndo()
    @State private var documentMode: MeetingDocumentMode
    // The line global search landed on, and the words the transcript find bar keeps
    // showing after that landing. Both belong to one visit, not to the meeting.
    @State private var searchHighlight: NSRange?
    @State private var searchFindQuery: String?
    @State private var transcriptFindFocus = 0
    // One transport for the saved recording, so a transcript line can drive the player that
    // sits in the header above it. It is held, not observed: the player and the rows observe
    // it, so the clock ticks never re-evaluate this whole view.
    @State private var playback = MeetingPlaybackModel()
    @State private var titleSaveTask: DispatchWorkItem?
    @State private var notesSaveTask: DispatchWorkItem?
    @State private var transcriptSaveTask: DispatchWorkItem?
    @State private var manualNotesSaveStatusTask: DispatchWorkItem?
    @State private var summaryErrorMessage: String?
    @State private var retranscriptionErrorMessage: String?
    @State private var pendingRetranscriptionBackend: BackendOption?
    @State private var showDeleteConfirmation = false
    @State private var transcriptResummaryPromptMeetingID: Int64?
    @State private var transcriptEditOriginalTranscript: String?
    @State private var transcriptEditHadStructuredNotes = false
    @State private var showFolderPopover = false
    @State private var showNewFolderPrompt = false
    @State private var newFolderName = ""
    @State private var speakerNames: MeetingSpeakerNamesModel?
    @State private var droppedSpeakerNames: MeetingDroppedSpeakerNamesModel?

    init(
        meeting: MeetingRecord?,
        controller: TranscriberController,
        appState: AppState,
        onBack: (() -> Void)? = nil,
        backLabel: String = "Back to Meetings",
        chrome: MeetingsListChrome? = nil,
        extraActions: [TranscriberAction] = [],
        onFilterPerson: ((MeetingParticipantDraft) -> Void)? = nil
    ) {
        self.meeting = meeting
        self.controller = controller
        self.appState = appState
        self.onBack = onBack
        self.backLabel = backLabel
        self.chrome = chrome
        self.extraActions = extraActions
        self.onFilterPerson = onFilterPerson
        let sourceTarget = appState.meetingChatDocumentTarget
        let initialTemplateID = meeting.map { controller.meetingTemplateSnapshot(for: $0).id } ?? controller.defaultMeetingTemplate().id
        _editableTitle = State(initialValue: meeting?.title ?? "")
        _editableNotes = State(initialValue: meeting.map { Self.notesContent(for: $0, citation: sourceTarget?.citation) } ?? "")
        _editableTranscript = State(initialValue: meeting?.rawTranscript ?? "")
        _editableManualNotes = State(initialValue: meeting?.manualNotes ?? "")
        _loadedMeetingID = State(initialValue: meeting?.id)
        _pendingTemplateID = State(initialValue: initialTemplateID)
        if let sourceTarget, let meeting, sourceTarget.citation.meetingID == meeting.id {
            _documentMode = State(initialValue: sourceTarget.showsTranscript ? .transcript : .notes)
        } else {
            _documentMode = State(initialValue: meeting.map(Self.defaultDocumentMode(for:)) ?? .notes)
        }
    }

    var body: some View {
        meetingDocument
            // Command F reaches a running recording as well, but only a finished meeting
            // has a transcript to search, so the others keep their current document.
            .onChange(of: appState.transcriptFindRequest) { _, _ in focusTranscriptFind() }
            // A refused capture mode switch is named in the bar, where the page's notices go.
            .onChange(of: appState.meetingCaptureModeSwitch.notice, initial: true) { _, notice in
                if let notice { showToast(notice) }
            }
    }

    private var meetingDocument: some View {
        Group {
            if let meeting {
                pageAlerts(pageKeyboard(
                    VStack(alignment: .leading, spacing: 0) {
                        meetingPageContent(meeting)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        geometry.size.width
                    } action: { width in
                        pageContentWidth = width
                    },
                    meeting: meeting), meeting: meeting)
                .task(id: "\(meeting.id)-\(speakerNameChanges)-\(appState.folders.count)-\(meeting.formattedNotes.count)") {
                    await loadContextRail(for: meeting)
                }
                .onAppear {
                    if let renderDocumentMode { documentMode = renderDocumentMode }
                }
                .onChange(of: meeting.id) { previousID, _ in
                    if previousID != meeting.id, let old = controller.meeting(id: previousID) {
                        flushPendingNotesSave(for: old, meetingID: previousID)
                    }
                    searchHighlight = nil
                    searchFindQuery = nil
                    syncLocalState(with: meeting)
                }
                .onChange(of: meeting.status) { _, _ in
                    syncLocalState(with: meeting)
                }
                .onChange(of: meeting.manualNotes) { _, _ in
                    syncManualNotesState(with: meeting)
                }
                .onChange(of: showsMyNotes) { _, _ in
                    flushPendingNotesSave(for: meeting)
                    editableNotes = Self.notesContent(for: meeting, citation: nil, showsMyNotes: showsMyNotes)
                    notesSaveStatus = .saved
                    notesSavePending = false
                }
                .onChange(of: documentMode) { previous, current in
                    if previous == .notes, current != .notes {
                        flushPendingNotesSave(for: meeting)
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    flushPendingNotesSave(for: meeting)
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                    flushPendingNotesSave(for: meeting)
                }
                .onDisappear {
                    flushPendingNotesSave(for: meeting)
                }
                .task(id: MeetingSpeakerNamesModel.LoadKey(meetingID: meeting.id, transcript: meeting.rawTranscript)) {
                    // Switching meetings cancels this task, and a read that finishes late must not overwrite the new meeting's names.
                    let changesBeforeRead = speakerNameChanges
                    guard let names = await MeetingSpeakerNamesModel.loadedUnlessCancelled(meetingID: meeting.id, controller: controller, load: speakerNamesLoader) else { return }
                    speakerNames = names
                    let droppedNames = await MeetingDroppedSpeakerNamesModel.loaded(meetingID: meeting.id, transcript: meeting.rawTranscript, controller: controller)
                    if !Task.isCancelled {
                        droppedSpeakerNames = droppedNames
                        // A change that arrived during the read found no model to reload.
                        if speakerNameChanges != changesBeforeRead {
                            await reloadSpeakerNames(for: meeting.id)
                        }
                    }
                }
                // A rename elsewhere, a merge on the People page or an edit in another window changes the shown names.
                .onReceive(NotificationCenter.default.publisher(for: SpeakerNameChanges.didChange).receive(on: DispatchQueue.main)) { _ in
                    speakerNameChangeProbe?(SpeakerNameChanges.didChange, Thread.isMainThread)
                    speakerNameChanges += 1
                    Task { await reloadSpeakerNames(for: meeting.id) }
                }
                .onReceive(NotificationCenter.default.publisher(for: .meetingParticipantsDidChange).receive(on: DispatchQueue.main)) { _ in
                    speakerNameChangeProbe?(.meetingParticipantsDidChange, Thread.isMainThread)
                    speakerNameChanges += 1
                    Task { await reloadSpeakerNames(for: meeting.id) }
                    Task { await reloadPeople(meetingID: meeting.id) }
                }
                .onChange(of: appState.config.customMeetingTemplates) { _, _ in
                    syncPendingTemplateSelectionIfNeeded(for: meeting)
                }
                // A search that opens this meeting runs after the first render, and the
                // request carries the words that have to be shown once the text is on screen.
                .task(id: appState.meetingSearchTarget) {
                    applySearchTarget(for: meeting)
                }
            } else {
                VStack(spacing: TranscriberTheme.spacing12) {
                    Text("No meeting selected")
                        .font(TranscriberTheme.title3())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    Text("Choose a meeting from the Meetings browser to open it here.")
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(TranscriberTheme.backgroundBase)
            }
        }
        .alert("Couldn't Save Summary", isPresented: summaryErrorBinding) {
            Button("OK", role: .cancel) {
                summaryErrorMessage = nil
            }
        } message: {
            Text(summaryErrorMessage ?? "The updated meeting notes could not be saved.")
        }
        .confirmationDialog("Re-transcribe saved recording?", isPresented: Binding(
            get: { pendingRetranscriptionBackend != nil },
            set: { if !$0 { pendingRetranscriptionBackend = nil } }
        ), titleVisibility: .visible) {
            Button("Re-transcribe") {
                if let model = pendingRetranscriptionBackend, let meeting {
                    controller.retranscribe(meeting: controller.meeting(id: meeting.id) ?? meeting, backend: model) { result in
                        if case .failure(let error) = result, appState.meetingRetranscriptions[meeting.id] == nil {
                            retranscriptionErrorMessage = error.localizedDescription
                        }
                    }
                }
                pendingRetranscriptionBackend = nil
            }
            Button("Cancel", role: .cancel) { pendingRetranscriptionBackend = nil }
        } message: {
            Text("Replaces the transcript and regenerates notes from the saved audio. Written notes are retained. A resumed meeting's recording may cover only its latest session; audio that was not saved cannot be recovered. Processing continues while you navigate elsewhere, but not after quitting \(AppIdentity.displayName).")
        }
        .alert("Couldn't Re-transcribe Meeting", isPresented: retranscriptionErrorBinding) {
            Button("OK", role: .cancel) {
                retranscriptionErrorMessage = nil
            }
        } message: {
            Text(retranscriptionErrorMessage ?? "The saved recording could not be re-transcribed.")
        }
        .alert("Re-summarize Notes?", isPresented: transcriptResummaryPromptBinding) {
            if hasApiKey {
                Button("Re-summarize") {
                    resummarizeAfterTranscriptEdit()
                }
            } else {
                Button("Configure \(appState.selectedMeetingSummaryBackend.label) in Settings…") {
                    transcriptResummaryPromptMeetingID = nil
                    controller.openSettings(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"), source: "Meeting")
                }
            }
            Button("Not Now", role: .cancel) {
                transcriptResummaryPromptMeetingID = nil
            }
        } message: {
            if hasApiKey {
                Text("Your transcript edits may change the generated notes. Re-summarize now to update them from the edited transcript.")
            } else {
                Text("Your transcript edits were saved. Configure \(appState.selectedMeetingSummaryBackend.label) to regenerate notes. Existing notes are kept.")
            }
        }
        .alert("Delete Meeting", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                if let meeting {
                    controller.deleteMeeting(id: meeting.id)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this meeting? Saved notes, transcript, and any retained recording will be removed.")
        }
    }

    private var metadataDivider: some View {
        Text("·")
            .font(TranscriberTheme.callout())
            .foregroundStyle(TranscriberTheme.textTertiary)
    }

    // The content width, at actual size, that still leaves both recording panes room to read.
    private static let sideBySideMinimumContentWidth: CGFloat = 880

    /// True when the recording pane this wide can show the notes and the live transcript at once.
    /// The threshold is a layout width, so it scales with the zoom: the switch has to land at the
    /// same point in the layout at every zoom step, not when the type grows under it.
    static func usesRecordingSideBySide(contentWidth: CGFloat, zoomFactor: CGFloat) -> Bool {
        guard contentWidth > 0 else { return false }
        return contentWidth >= sideBySideMinimumContentWidth * zoomFactor
    }

    /// A transcript line can only play a recording that is saved on disk, so the model is
    /// handed to the transcript on that condition alone.
    private func transcriptPlayback(for meeting: MeetingRecord) -> MeetingPlaybackModel? {
        guard !isInProgress,
              let path = meeting.savedRecordingPath?.trimmingCharacters(in: .whitespacesAndNewlines),
              !path.isEmpty,
              FileManager.default.fileExists(atPath: path)
        else { return nil }
        return playback
    }

    private func focusTranscriptFind() {
        guard let meeting, TranscriptFind.offersFind(status: meeting.status, transcript: meeting.rawTranscript) else { return }
        documentMode = .transcript
        transcriptFindFocus += 1
    }

    private func citationText(_ meeting: MeetingRecord, kind: MeetingChatSourceKind) -> String {
        switch kind { case .title: meeting.title; case .transcript: meeting.rawTranscript; case .manualNotes: meeting.manualNotes; case .generatedNotes: meeting.formattedNotes }
    }

    /// A search result opens the meeting on the text it matched. The request is spent
    /// once shown, so a later visit to the same meeting opens the way it always did.
    private func applySearchTarget(for meeting: MeetingRecord) {
        guard let target = appState.meetingSearchTarget, target.meetingID == meeting.id else { return }
        let shownNames = speakerNames?.meetingID == meeting.id ? speakerNames : nil
        let location = MeetingSearchTarget.locate(
            query: target.query,
            notes: Self.notesDisplayContent(for: meeting, citation: citationTarget(for: meeting)?.citation, speakerNames: shownNames?.names ?? [:], showsMyNotes: showsMyNotes),
            transcript: meeting.rawTranscript
        )
        switch location {
        case .notes(let range):
            searchHighlight = range
            notesSearchTerms = TranscriberSearchHighlightLogic.terms(in: target.query)
            searchFindQuery = nil
            documentMode = .notes
        case .transcript(let text):
            searchHighlight = nil
            notesSearchTerms = []
            searchFindQuery = text
            documentMode = .transcript
        case .none:
            searchHighlight = nil
            notesSearchTerms = []
            searchFindQuery = nil
        }
        appState.meetingSearchTarget = nil
    }

    private func citationTarget(for meeting: MeetingRecord) -> MeetingChatDocumentTarget? {
        guard let target = appState.meetingChatDocumentTarget, target.citation.meetingID == meeting.id else { return nil }
        return target
    }

    private func showsManualNotesEditor(for meeting: MeetingRecord) -> Bool {
        switch meeting.status {
        case .recording, .processing, .noteOnly, .failed:
            return true
        case .completed:
            return false
        }
    }

    private func canEditManualNotes(for meeting: MeetingRecord) -> Bool {
        MeetingPageStatusPolicy.manualNotesEditable(status: meeting.status)
    }

    private func isPreparingThisMeeting(_ meeting: MeetingRecord) -> Bool {
        meeting.status == .recording
            && appState.isMeetingStarting
            && !appState.isMeetingRecording
    }

    private func beginSummary(for meeting: MeetingRecord, summaryConfig: AppConfig? = nil) {
        guard !isSummarizing else { return }
        regenerateUndo.capture(meetingID: meeting.id, notes: meeting.formattedNotes)
        isSummarizing = true
        let completion: (Result<Void, Error>) -> Void = { [meeting] result in
            isSummarizing = false
            switch result {
            case .success:
                if let updated = controller.meeting(id: meeting.id) {
                    syncLocalState(with: updated)
                }
            case .failure(let error):
                syncPendingTemplateSelectionIfNeeded(
                    for: controller.meeting(id: meeting.id) ?? meeting
                )
                summaryErrorMessage = error.localizedDescription
            }
        }
        if hasPendingTemplateChange(for: meeting) {
            controller.applyMeetingTemplate(id: pendingTemplateID, to: meeting, summaryConfig: summaryConfig, completion: completion)
        } else {
            controller.resummarize(meeting: meeting, summaryConfig: summaryConfig, completion: completion)
        }
    }

    @ViewBuilder
    private func editButton(for meeting: MeetingRecord) -> some View {
        iconButton(
            isEditingTranscript ? "checkmark.circle" : "pencil",
            label: editButtonLabel
        ) {
            toggleEditing(for: meeting)
        }
        .disabled(isRetranscribing && !isEditingTranscript)
    }

    private func toggleEditing(for meeting: MeetingRecord) {
        if isEditingTranscript {
            guard !isRetranscribing else { return }
            transcriptSaveTask?.cancel()
            transcriptSaveTask = nil
            let shouldPromptForResummary = Self.shouldPromptForTranscriptResummary(
                hadStructuredNotes: transcriptEditHadStructuredNotes,
                originalTranscript: transcriptEditOriginalTranscript,
                editedTranscript: editableTranscript
            )
            controller.updateMeetingTranscript(id: meeting.id, transcript: editableTranscript)
            isEditingTranscript = false
            transcriptEditOriginalTranscript = nil
            transcriptEditHadStructuredNotes = false
            if shouldPromptForResummary {
                transcriptResummaryPromptMeetingID = meeting.id
            }
        } else if documentMode == .transcript {
            editableTranscript = meeting.rawTranscript
            transcriptEditOriginalTranscript = meeting.rawTranscript
            transcriptEditHadStructuredNotes = meeting.notesState == .structuredNotes
            isEditingTranscript = true
        }
    }

    @ViewBuilder
    private func retranscriptionStatus(for meeting: MeetingRecord) -> some View {
        if appState.meetingRetranscriptions[meeting.id] != nil {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                HStack {
                    if let job = appState.meetingRetranscriptions[meeting.id] {
                        if job.isRunning { ProgressView().controlSize(TranscriberTheme.controlSize(.small)) }
                        Text(job.message).font(TranscriberTheme.font(.callout))
                        Spacer()
                        if job.isRunning {
                            Button("Cancel") { controller.cancelMeetingRetranscription(id: meeting.id) }
                        } else {
                            Button("Dismiss") { appState.meetingRetranscriptions[meeting.id] = nil }
                        }
                    }
                }
                if let job = appState.meetingRetranscriptions[meeting.id], job.isRunning {
                    if job.phase == .transcribing || job.phase == .diarizing { ProgressView(value: job.fraction) }
                    if !job.preview.isEmpty {
                        Text(job.preview).font(TranscriberTheme.font(.callout)).lineLimit(3).foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                if let warning = appState.meetingRetranscriptions[meeting.id]?.warning {
                    Label { Text(warning) } icon: { TranscriberIcon(.warning, size: TranscriberTheme.glyphMedium) }
                        .font(TranscriberTheme.font(.callout))
                        .foregroundStyle(TranscriberTheme.destructiveText)
                        .accessibilityIdentifier("meeting.retranscription.diarizationWarning")
                }
            }
            .padding(.horizontal, usesCompactQuickNotes ? rem(24) : rem(40))
            .padding(.bottom, TranscriberTheme.spacing12)
            .accessibilityIdentifier("meeting.retranscription.status")
        }
    }

    static func showsRecordingRecoveryAction(for meeting: MeetingRecord) -> Bool {
        meeting.status == .failed && meeting.savedRecordingPath?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    static func repairSummary(for result: MeetingTranscriptRepairResult) -> String {
        "Repair transcript: kept \(result.keptMicLines) of \(result.totalMicLines) mic lines, dropped \(result.droppedLines) lines"
    }

    private func selectTemplate(_ id: String, for meeting: MeetingRecord) {
        if meeting.status == .recording || meeting.status == .processing {
            do {
                try controller.selectRecordingTemplate(id: id, meetingID: meeting.id)
                pendingTemplateID = id
            } catch {
                summaryErrorMessage = error.localizedDescription
            }
        } else {
            pendingTemplateID = id
        }
    }

    /// The one row above the document that stays: the AI notes and My notes switch when the
    /// meeting has both, and Done while an edit is open. Copy, the template and Regenerate live
    /// in the bar and the action panel.
    @ViewBuilder
    private func contentToolbar(for meeting: MeetingRecord) -> some View {
        let offersSource = documentMode == .notes && Self.offersMyNotesSwitch(for: meeting)
        let isEditing = isEditingTranscript
        if offersSource || isEditing {
            HStack(spacing: TranscriberTheme.spacing8) {
                if offersSource {
                    TranscriberSegmentedControl(
                        options: [false, true],
                        selection: $showsMyNotes,
                        accessibilityLabel: "Notes shown",
                        selectedKind: .tinted,
                        size: .compact,
                        title: { $0 ? "My notes" : "AI notes" }
                    )
                    .accessibilityIdentifier("meeting.notes.sourceSwitch")
                }
                Spacer()
                if isEditing {
                    HStack(spacing: rem(TranscriberTheme.spacing6)) {
                        editButton(for: meeting)
                        TranscriberShortcutHint(shortcut: MeetingDetailShortcuts.edit)
                    }
                }
            }
            .frame(maxWidth: TranscriberTheme.pageMaxWidth, alignment: .leading)
        }
    }

    @ViewBuilder
    private func iconButton(_ systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberStoredIcon(symbol: systemImage, size: TranscriberTheme.glyphSmall)
                Text(label)
                    .font(TranscriberTheme.captionMedium())
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(minHeight: rem(28))
        }
        .buttonStyle(.transcriber(.secondary))
    }

    private func folderPillSections(for meeting: MeetingRecord) -> [TranscriberActionSection] {
        TranscriberFolderSections.sections(idPrefix: "meeting-pill", folders: appState.folders,
                                      selected: meeting.folderID, onPick: { folderID, _ in
            controller.moveMeeting(id: meeting.id, toFolder: folderID)
        }, onNewFolder: {
            newFolderName = ""
            showNewFolderPrompt = true
        })
    }

    private var hasApiKey: Bool {
        controller.canUseSummaryProvider(appState.selectedMeetingSummaryBackend)
    }

    private var primarySummaryActionLabel: String {
        guard let meeting else { return "Re-summarize" }
        return primarySummaryActionLabel(for: meeting)
    }

    private var editButtonLabel: String {
        isEditingTranscript ? "Done" : "Edit transcript"
    }

    private func primarySummaryActionLabel(for meeting: MeetingRecord) -> String {
        hasPendingTemplateChange(for: meeting) ? "Apply Template" : "Re-summarize"
    }

    private func activeCopyText(for meeting: MeetingRecord) -> String {
        switch documentMode {
        case .notes:
            return Self.copyContent(for: meeting, content: .notes,
                                    editedText: notesSavePending || editableNotes != Self.notesContent(for: meeting, citation: nil, showsMyNotes: showsMyNotes) ? editableNotes : nil,
                                    citation: citationTarget(for: meeting)?.citation,
                                    speakerNames: controller.speakerDisplayNames(meetingID: meeting.id),
                                    showsMyNotes: showsMyNotes)
        case .transcript:
            return Self.copyContent(for: meeting, content: .transcript,
                                    editedText: isEditingTranscript ? editableTranscript : nil,
                                    speakerNames: controller.speakerDisplayNames(meetingID: meeting.id))
        }
    }

    /// Composes exactly the body selected by Copy, including unsaved edits.
    static func copyContent(
        for meeting: MeetingRecord,
        content: MeetingDocumentMode,
        editedText: String? = nil,
        citation: MeetingChatCitation? = nil,
        speakerNames: [String: String] = [:],
        showsMyNotes: Bool = false
    ) -> String {
        var body: String
        switch content {
        case .notes:
            body = editedText ?? notesCopyContent(for: meeting, citation: citation, speakerNames: speakerNames, showsMyNotes: showsMyNotes)
            // The raw-notes editor includes a display-only title. Remove only
            // that exact leading heading before adding the metadata title.
            if editedText != nil, !usesManualNotes(for: meeting, citation: citation, showsMyNotes: showsMyNotes),
               meeting.notesState != .structuredNotes {
                let title = "# \(meeting.title)"
                if body == title {
                    body = ""
                } else {
                    for newline in ["\r\n", "\n"] {
                        let prefix = title + newline
                        if body.hasPrefix(prefix) {
                            body = String(body.dropFirst(prefix.count))
                            break
                        }
                    }
                }
            }
        case .transcript:
            body = editedText ?? SpeakerNameLayer.resolve(transcript: meeting.rawTranscript, names: speakerNames)
        }
        let wordCount = body.split(whereSeparator: { $0.isWhitespace }).count
        return MeetingExporter.metadataHeader(for: meeting, wordCount: wordCount) + "\n" + body
    }

    private func hasPendingTemplateChange(for meeting: MeetingRecord) -> Bool {
        resolvedPendingTemplateDefinition(for: meeting).id != controller.meetingTemplateSnapshot(for: meeting).id
    }

    static func notesContent(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation? = nil,
        showsMyNotes: Bool = false
    ) -> String {
        notesContent(for: meeting, citation: citation, transcript: meeting.rawTranscript, showsMyNotes: showsMyNotes)
    }

    /// The Notes pane and Copy show applied names in the raw transcript fallback. The editor keeps the stored text,
    /// so a saved edit never writes a name into storage.
    static func notesDisplayContent(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation? = nil,
        speakerNames: [String: String],
        showsMyNotes: Bool = false
    ) -> String {
        notesContent(
            for: meeting,
            citation: citation,
            transcript: SpeakerNameLayer.resolve(transcript: meeting.rawTranscript, names: speakerNames),
            showsMyNotes: showsMyNotes
        )
    }

    private static func notesContent(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation?,
        transcript: String,
        showsMyNotes: Bool = false
    ) -> String {
        if usesManualNotes(for: meeting, citation: citation, showsMyNotes: showsMyNotes) {
            return meeting.manualNotes
        }
        if meeting.source == .granolaImport { return meeting.formattedNotes }
        if meeting.notesState != .structuredNotes {
            return "# \(meeting.title)\n\n## Raw Transcript\n\n\(transcript)"
        }
        return meeting.formattedNotes
    }

    static func saveNotes(
        for meeting: MeetingRecord,
        notes: String,
        citation: MeetingChatCitation? = nil,
        source: MeetingNotesSource? = nil,
        controller: TranscriberController
    ) {
        if (source ?? notesSource(for: meeting, citation: citation)) == .manual {
            controller.updateMeetingManualNotes(id: meeting.id, notes: notes)
        } else {
            controller.updateMeetingNotes(id: meeting.id, notes: notes)
        }
    }

    /// Capture this on entering the editor; autosave can change the fallback predicate.
    static func notesSource(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation? = nil,
        showsMyNotes: Bool = false
    ) -> MeetingNotesSource {
        usesManualNotes(for: meeting, citation: citation, showsMyNotes: showsMyNotes) ? .manual : .summary
    }

    /// A completed meeting keeps two readings of its notes: what the operator typed while it
    /// ran and the summary written from it, so the view can offer the choice between them.
    static func offersMyNotesSwitch(for meeting: MeetingRecord) -> Bool {
        meeting.status == .completed
            && meeting.source == .meeting
            && !meeting.manualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !meeting.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private static func usesManualNotes(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation?,
        showsMyNotes: Bool = false
    ) -> Bool {
        if showsMyNotes, offersMyNotesSwitch(for: meeting) { return true }
        return meeting.status == .noteOnly || meeting.usesImportedManualNotes
            || (citation?.meetingID == meeting.id && citation?.kind == .manualNotes)
    }

    /// The notes action exports the same source the detail view displays. Other
    /// export modes retain their normal transcript/full-meeting composition.
    static func notesExportOverride(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation? = nil,
        showsMyNotes: Bool = false
    ) -> String? {
        if usesManualNotes(for: meeting, citation: citation, showsMyNotes: showsMyNotes) { return meeting.manualNotes }
        return meeting.source == .granolaImport ? meeting.formattedNotes : nil
    }

    static func notesCopyContent(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation? = nil,
        speakerNames: [String: String] = [:],
        showsMyNotes: Bool = false
    ) -> String {
        if usesManualNotes(for: meeting, citation: citation, showsMyNotes: showsMyNotes) {
            return meeting.manualNotes
        }
        if meeting.source == .granolaImport { return meeting.formattedNotes }
        if meeting.notesState != .structuredNotes {
            return "## Raw Transcript\n\n\(SpeakerNameLayer.resolve(transcript: meeting.rawTranscript, names: speakerNames))"
        }
        return meeting.formattedNotes
    }

    static func defaultDocumentMode(for meeting: MeetingRecord) -> MeetingDocumentMode {
        if meeting.status == .noteOnly || meeting.status == .recording || meeting.status == .processing || meeting.status == .failed {
            return .notes
        }
        if meeting.source == .granolaImport {
            return !meeting.manualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !meeting.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? .notes : .transcript
        }
        return meeting.notesState == .structuredNotes
            ? MeetingDocumentMode.notes
            : MeetingDocumentMode.transcript
    }

    private func debounceSaveTitle(meetingID: Int64) {
        titleSaveTask?.cancel()
        let title = editableTitle
        let c = controller
        c.cacheMeetingTitle(id: meetingID, title: title)
        let item = DispatchWorkItem { c.updateMeetingTitle(id: meetingID, title: title) }
        titleSaveTask = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: item)
    }

    private func flushTitleSave(meetingID: Int64) {
        titleSaveTask?.cancel()
        titleSaveTask = nil
        controller.updateMeetingTitle(id: meetingID, title: editableTitle)
    }

    /// Every note edit marks the local draft as saving at once, persists it through the
    /// existing local save path with a short debounce, and returns to saved only after the
    /// local store reads the same text back.
    private func notesDidChange(_ markdown: String, for meeting: MeetingRecord) {
        editableNotes = markdown
        notesSavePending = true
        notesSaveStatus = .saving
        notesSaveTask?.cancel()
        let item = DispatchWorkItem { [meeting] in
            commitNotesSave(for: meeting)
        }
        notesSaveTask = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: item)
    }

    private func commitNotesSave(for meeting: MeetingRecord, meetingID: Int64? = nil) {
        let targetID = meetingID ?? meeting.id
        guard notesSavePending, loadedMeetingID == targetID else { return }
        let notes = editableNotes
        let source = Self.notesSource(for: meeting, citation: nil, showsMyNotes: showsMyNotes)
        Self.saveNotes(for: meeting, notes: notes, citation: nil, source: source, controller: controller)
        notesSavePending = false
        scheduleNotesReadback(meetingID: targetID, notes: notes, source: source)
    }

    private func scheduleNotesReadback(meetingID: Int64, notes: String, source: MeetingNotesSource) {
        notesSaveReadbackTask?.cancel()
        let item = DispatchWorkItem { [controller] in
            guard loadedMeetingID == meetingID else { return }
            let current = controller.meeting(id: meetingID)
            let stored = source == .manual ? current?.manualNotes : current?.formattedNotes
            if stored == notes {
                notesSaveStatus = .saved
            }
        }
        notesSaveReadbackTask = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: item)
    }

    private func flushPendingNotesSave(for meeting: MeetingRecord, meetingID: Int64? = nil) {
        let targetID = meetingID ?? meeting.id
        notesSaveTask?.cancel()
        notesSaveTask = nil
        guard notesSavePending, loadedMeetingID == targetID else { return }
        commitNotesSave(for: meeting, meetingID: targetID)
    }

    private func debounceSaveTranscript(meetingID: Int64) {
        transcriptSaveTask?.cancel()
        let transcript = editableTranscript
        let c = controller
        let item = DispatchWorkItem { c.updateMeetingTranscript(id: meetingID, transcript: transcript) }
        transcriptSaveTask = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: item)
    }

    private func saveManualNotes(meetingID: Int64, notes: String) {
        manualNotesSaveStatus = .saving
        controller.cacheMeetingManualNotes(id: meetingID, notes: notes)
        scheduleManualNotesSaveStatusCheck(meetingID: meetingID, notes: notes)
    }

    private func scheduleManualNotesSaveStatusCheck(meetingID: Int64, notes: String) {
        manualNotesSaveStatusTask?.cancel()
        let item = DispatchWorkItem {
            guard loadedMeetingID == meetingID else { return }
            guard editableManualNotes == notes else { return }
            if controller.hasPersistedMeetingManualNotes(id: meetingID, notes: notes) {
                manualNotesSaveStatus = .saved
            }
        }
        manualNotesSaveStatusTask = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9, execute: item)
    }

    private var summaryErrorBinding: Binding<Bool> {
        Binding(
            get: { summaryErrorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    summaryErrorMessage = nil
                }
            }
        )
    }

    private var retranscriptionErrorBinding: Binding<Bool> {
        Binding(
            get: { retranscriptionErrorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    retranscriptionErrorMessage = nil
                }
            }
        )
    }

    private var transcriptResummaryPromptBinding: Binding<Bool> {
        Binding(
            get: { transcriptResummaryPromptMeetingID != nil },
            set: { isPresented in
                if !isPresented {
                    transcriptResummaryPromptMeetingID = nil
                }
            }
        )
    }

    private static func shouldPromptForTranscriptResummary(
        hadStructuredNotes: Bool,
        originalTranscript: String?,
        editedTranscript: String
    ) -> Bool {
        guard hadStructuredNotes, let originalTranscript else { return false }
        return originalTranscript != editedTranscript
    }

    private func resummarizeAfterTranscriptEdit() {
        guard let meetingID = transcriptResummaryPromptMeetingID else { return }
        transcriptResummaryPromptMeetingID = nil
        guard let updatedMeeting = controller.meeting(id: meetingID) else { return }
        isSummarizing = true
        controller.resummarize(meeting: updatedMeeting) { [meetingID] result in
            isSummarizing = false
            switch result {
            case .success:
                if let refreshed = controller.meeting(id: meetingID) {
                    syncLocalState(with: refreshed)
                }
            case .failure(let error):
                summaryErrorMessage = error.localizedDescription
            }
        }
    }

    private func resolvedPendingTemplateDefinition(for meeting: MeetingRecord) -> MeetingTemplateDefinition {
        if let resolved = MeetingTemplates.resolveExactDefinition(
            id: pendingTemplateID,
            customTemplates: appState.config.customMeetingTemplates
        ) {
            return resolved
        }
        return MeetingTemplates.resolveDefinition(
            id: controller.meetingTemplateSnapshot(for: meeting).id,
            customTemplates: appState.config.customMeetingTemplates
        )
    }

    private func syncPendingTemplateSelectionIfNeeded(for meeting: MeetingRecord?) {
        guard let meeting else { return }
        guard MeetingTemplates.resolveExactDefinition(
            id: pendingTemplateID,
            customTemplates: appState.config.customMeetingTemplates
        ) == nil else {
            return
        }
        pendingTemplateID = controller.meetingTemplateSnapshot(for: meeting).id
    }

    // Reads both speaker name models again after a name or a person changes. Nothing here writes.
    private func reloadSpeakerNames(for meetingID: Int64) async {
        if let speakerNames, speakerNames.meetingID == meetingID {
            await speakerNames.reload()
        }
        if let droppedSpeakerNames, droppedSpeakerNames.meetingID == meetingID {
            await droppedSpeakerNames.reload()
        }
    }

    private func syncLocalState(with meeting: MeetingRecord?) {
        let previousMeetingID = loadedMeetingID
        let meetingChanged = previousMeetingID != meeting?.id
        loadedMeetingID = meeting?.id
        editableTitle = meeting?.title ?? ""
        if meetingChanged {
            notesSavePending = false
            notesSaveStatus = .saved
            notesSaveTask?.cancel()
            notesSaveTask = nil
        }
        if meetingChanged || !notesSavePending {
            editableNotes = meeting.map { Self.notesContent(for: $0, citation: nil, showsMyNotes: showsMyNotes) } ?? ""
        }
        if meetingChanged || !isEditingTranscript {
            editableTranscript = meeting?.rawTranscript ?? ""
        }
        if meetingChanged {
            regenerateUndo.clear()
            editableManualNotes = meeting?.manualNotes ?? ""
            manualNotesSaveStatus = .saved
            transcriptResummaryPromptMeetingID = nil
            transcriptEditOriginalTranscript = nil
            transcriptEditHadStructuredNotes = false
        } else {
            syncManualNotesState(with: meeting)
        }
        pendingTemplateID = meeting.map { controller.meetingTemplateSnapshot(for: $0).id } ?? controller.defaultMeetingTemplate().id
        if meetingChanged {
            showsMyNotes = false
            notesSearchTerms = []
            transcriptSeekRequest = nil
            recordingLayout = .sideBySide
            documentMode = meeting.map(Self.defaultDocumentMode(for:)) ?? .notes
            isEditingTranscript = false
            showFolderPopover = false
            showNewFolderPrompt = false
            newFolderName = ""
        }
    }

    private func syncManualNotesState(with meeting: MeetingRecord?) {
        let persistedManualNotes = meeting?.manualNotes ?? ""
        if manualNotesSaveStatus == .saving, editableManualNotes != persistedManualNotes {
            return
        }
        editableManualNotes = persistedManualNotes
        manualNotesSaveStatus = .saved
    }
}

// MARK: - 11. SLIM HEADER AND KEYBOARD CHROME
extension MeetingDetailView {
    /// The live switch of this meeting as the controller reads it back, nil unless this meeting
    /// is the one capturing.
    func liveCaptureMode(for meeting: MeetingRecord) -> MeetingCaptureModePresentation? {
        guard meeting.status == .recording, appState.activeMeetingCaptureID == meeting.id else { return nil }
        let presentation = appState.meetingCaptureModeSwitch.presentation(active: appState.activeMeetingCaptureMode)
        return presentation.mode == nil ? nil : presentation
    }

    /// "Live meeting, then In person" once stored with a switch. A live meeting names its mode on
    /// the recording pill instead, so the meta line does not repeat it.
    private func captureModeText(_ meeting: MeetingRecord) -> String? {
        guard meeting.status != .recording else { return nil }
        return MeetingCaptureModeControl.summary(mode: meeting.captureMode, segments: meeting.captureModeSegments)
    }

    /// The page's keyboard, its action panel and the bar it publishes to the dashboard.
    func pageKeyboard<Content: View>(_ content: Content, meeting: MeetingRecord) -> some View {
        content
            .overlay(alignment: .bottomTrailing) {
                if panel.isOpen {
                    actionPanelOverlay(for: meeting)
                }
            }
            .transcriberKeyMonitor(isActive: chrome != nil || onBack != nil,
                              editorShortcuts: MeetingDetailKeyLogic.editorShortcuts(isLive: meeting.status == .recording)) { command, focus in
                handlePageKey(command, focus: focus, meeting: meeting)
            }
            .onChange(of: barContent(for: meeting), initial: true) { _, content in
                chrome?.bar = content
            }
            .onChange(of: chrome?.primaryRequest) { _, _ in runPrimary(for: meeting) }
            .onChange(of: chrome?.actionsRequest) { _, _ in togglePanel() }
            .onChange(of: chrome?.toastActionRequest) { _, _ in runToastAction() }
            .onChange(of: panel.query) { _, _ in panel.selection = nil }
            .task(id: meeting.id) { await reloadPeople(meetingID: meeting.id) }
            .onDisappear { chrome?.closeChatPanel() }
            .onAppear {
                switch openPanelOnAppear {
                case .actions:
                    panel.open()
                    if let openPanelQuery { panel.query = openPanelQuery }
                case .chat: chrome?.toggleChatPanel()
                case .none: break
                }
            }
    }

    /// The prompts the action panel opens: a rename and a new folder for a move.
    func pageAlerts<Content: View>(_ content: Content, meeting: MeetingRecord) -> some View {
        content
            .alert("Rename meeting", isPresented: $showRename) {
                TextField("Meeting title", text: $renameText)
                Button("Rename") { rename(meeting, to: renameText) }
                Button("Cancel", role: .cancel) {}
            }
            .alert("New Folder", isPresented: $panelNewFolder) {
                TextField("Folder name", text: $panelNewFolderName)
                Button("Create") {
                    let name = panelNewFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { return }
                    controller.createFolderAndMoveMeeting(name: name, meetingID: meeting.id)
                    showToast("Moved to \(name)")
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Create a new folder and move this meeting into it.")
            }
            .sheet(item: $splitPreview) { preview in
                MeetingSplitConfirmationView(
                    plan: preview.plan,
                    onCancel: { splitPreview = nil },
                    onConfirm: {
                        await applySplitRecording(meetingID: preview.plan.meetingID, cuts: preview.plan.cuts)
                    }
                )
            }
    }

    // MARK: - PAGE STATE

    private func chromeState(for meeting: MeetingRecord) -> MeetingDetailChromeState {
        let memory = controller.meetingScreenRecording
        let retranscribable = meeting.savedRecordingPath?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            && meeting.status != .recording && meeting.status != .noteOnly
        return MeetingDetailChromeState(
            status: meeting.status,
            documentMode: documentMode,
            isGranolaImport: meeting.source == .granolaImport,
            canResume: controller.canResumeFinishedMeeting(meeting) && !appState.isMeetingRecording && !appState.isMeetingStarting,
            hasSavedRecording: transcriptPlayback(for: meeting) != nil,
            canDelete: controller.canDeleteMeeting(meeting),
            canSummarize: hasApiKey,
            canRetranscribe: retranscribable && controller.canRetranscribeMeeting(meeting),
            canRepairTranscript: meeting.status == .completed
                && !meeting.rawTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && controller.canRetranscribeMeeting(meeting),
            hasFolders: !appState.folders.isEmpty,
            hasRestorableNotes: regenerateUndo.restorableNotes(for: meeting.id, currentNotes: meeting.formattedNotes) != nil,
            hasPendingTemplate: hasPendingTemplateChange(for: meeting),
            isCapturing: appState.isMeetingRecording,
            isPaused: appState.isMeetingRecordingPaused,
            isPreparing: isPreparingThisMeeting(meeting),
            captureMode: liveCaptureMode(for: meeting)?.mode,
            isSwitchingCaptureMode: liveCaptureMode(for: meeting)?.isSwitching ?? false,
            canRecordScreen: meeting.status == .recording && memory.recordingMeetingID != meeting.id
                && !memory.isPreparing && !memory.isFinalizing && !appState.isMeetingRecordingPaused
                && !isPreparingThisMeeting(meeting),
            isSummarizing: isSummarizing,
            isRetranscribing: isRetranscribing,
            isSplitting: isSplitting,
            isEditing: isEditingTranscript,
            canDiscardProcessing: meeting.status == .processing && appState.discardableStopMeetingIDs.contains(meeting.id)
        )
    }

    func barContent(for meeting: MeetingRecord) -> MeetingsActionBarContent {
        let state = chromeState(for: meeting)
        let title = MeetingPageStatusPolicy.actionBarTitle(status: meeting.status, documentMode: documentMode)
        return MeetingsActionBarContent(
            title: title,
            detail: nil,
            toast: toast,
            toastActionLabel: toastActionLabel,
            primaryLabel: MeetingDetailPrimaryAction.resolve(state).label
        )
    }

    // MARK: - ACTIONS

    private func actionSections(for meeting: MeetingRecord) -> [TranscriberActionSection] {
        let extra = extraActions.isEmpty ? [] : [TranscriberActionSection(id: "view", title: "View", actions: extraActions)]
        return pageActionSections(for: meeting) + extra
            + DashboardSidebarCommand.panelSections(dashboardSidebar)
    }

    private func pageActionSections(for meeting: MeetingRecord) -> [TranscriberActionSection] {
        MeetingDetailActionLogic.groups(chromeState(for: meeting)).map { group in
            TranscriberActionSection(id: group.id, title: group.id == "document" ? meeting.title : group.title, actions: group.items.map { item in
                TranscriberAction(
                    id: item.id.rawValue,
                    title: item.title,
                    symbol: item.symbol,
                    shortcut: item.shortcut,
                    role: item.isDestructive ? .destructive : .normal,
                    isEnabled: item.isEnabled,
                    shortcutIsMenuOwned: item.shortcutIsMenuOwned,
                    children: item.opensPage ? actionPage(item.id, meeting: meeting) : nil,
                    perform: { perform(item.id, meeting: meeting) }
                )
            })
        }
    }

    private func perform(_ id: MeetingDetailActionItem.ID, meeting: MeetingRecord) {
        switch id {
        case .copy: runPrimary(for: meeting)
        case .notes: documentMode = .notes
        case .transcript: documentMode = .transcript
        case .ask: controller.showMeetingChatWindow()
        case .resume: controller.resumeFinishedMeeting(meetingID: meeting.id)
        case .followUp: controller.startFollowUpMeeting(fromMeetingID: meeting.id)
        case .pauseRecording: controller.toggleMeetingRecordingPause()
        case .switchCaptureMode: controller.toggleActiveMeetingCaptureMode()
        case .stopRecording:
            flushTitleSave(meetingID: meeting.id)
            controller.requestStopMeetingRecording()
        case .markMoment:
            insertRecordingMark(meeting: meeting)
        case .recordScreen: controller.startMeetingScreenRecording()
        case .discardRecording: controller.discardMeetingWithConfirmation()
        case .discardProcessing: controller.discardProcessingMeetingWithConfirmation(id: meeting.id)
        case .playPause: playback.toggle()
        case .regenerate: beginSummary(for: meeting)
        case .applyRestore:
            if let previous = regenerateUndo.restorableNotes(for: meeting.id, currentNotes: meeting.formattedNotes) {
                controller.updateMeetingNotes(id: meeting.id, notes: previous)
                if let updated = controller.meeting(id: meeting.id) { syncLocalState(with: updated) }
                regenerateUndo.clear()
                showToast("Put back the notes from before the last Regenerate")
            }
        case .edit: toggleEditing(for: meeting)
        case .rename:
            renameText = editableTitle
            showRename = true
        case .people: peopleOpenRequest &+= 1
        case .showRecording:
            if let path = meeting.savedRecordingPath { controller.revealMeetingRecordingInFinder(path: path) }
        case .repairTranscript:
            controller.repairMeetingTranscript(meeting: meeting)
        case .splitRecording:
            beginSplitRecording(meeting: meeting)
        case .delete: showDeleteConfirmation = true
        case .export, .regenerateWith, .template, .retranscribe, .move:
            break
        }
    }

    /// The second page of an action that offers choices.
    private func actionPage(_ id: MeetingDetailActionItem.ID, meeting: MeetingRecord) -> [TranscriberActionSection]? {
        switch id {
        case .export: return exportPage(meeting)
        case .regenerateWith: return regeneratePage(meeting)
        case .template: return templatePage(meeting)
        case .retranscribe: return retranscribePage(meeting)
        case .move: return folderPage(meeting)
        default: return nil
        }
    }

    private func exportPage(_ meeting: MeetingRecord) -> [TranscriberActionSection] {
        let current: MeetingExportContent = documentMode == .transcript ? .transcript : .notes
        let choices = MeetingExporter.exportChoices(currentContent: current)
        let currentRows = choices.filter { $0.content == current }.map { choice in
            TranscriberAction(id: "export-\(choice.content.rawValue)-\(choice.format.rawValue)", title: choice.title,
                         symbol: choice.format == .pdf ? "doc.richtext" : "doc.text") {
                MeetingExporter.export(meeting: meeting, content: choice.content, format: choice.format,
                    notesOverride: Self.notesExportOverride(for: meeting, citation: citationTarget(for: meeting)?.citation, showsMyNotes: showsMyNotes),
                    speakerNames: controller.speakerDisplayNames(meetingID: meeting.id))
            }
        }
        let fullRows = choices.filter { $0.content == .fullMeeting }.map { choice in
            TranscriberAction(id: "export-full-\(choice.format.rawValue)", title: choice.title,
                         symbol: choice.format == .pdf ? "doc.richtext" : "doc.text") {
                MeetingExporter.export(meeting: meeting, content: .fullMeeting, format: choice.format,
                    speakerNames: controller.speakerDisplayNames(meetingID: meeting.id))
            }
        }
        return [
            TranscriberActionSection(id: "export-current", title: current == .transcript ? "Transcript" : "Notes", actions: currentRows),
            TranscriberActionSection(id: "export-full", title: "Full meeting", actions: fullRows),
        ]
    }

    private func regeneratePage(_ meeting: MeetingRecord) -> [TranscriberActionSection] {
        let configured = appState.selectedMeetingSummaryBackend
        var first: [TranscriberAction] = []
        if controller.canUseSummaryProvider(configured) {
            first.append(TranscriberAction(id: "summary-settings", title: "Use Settings (\(configured.label))", symbol: "sparkles") {
                beginSummary(for: meeting)
            })
        } else {
            first.append(TranscriberAction(id: "summary-configure", title: "Configure \(configured.label) in Settings…", symbol: "gearshape") {
                controller.openSettings(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"), source: "Meeting")
            })
        }
        let providers = MeetingSummaryBackendOption.all.filter { controller.canUseSummaryProvider($0) }.map { provider in
            var models = provider.summaryModels(config: appState.config).map { model in
                TranscriberAction(id: "summary-\(provider.backend)-\(model.id)", title: model.label, symbol: "cpu") {
                    beginSummary(for: meeting, summaryConfig: provider.summaryConfiguration(from: appState.config, model: model.id))
                }
            }
            return TranscriberAction(id: "summary-provider-\(provider.backend)", title: provider.label, symbol: "server.rack",
                                isEnabled: !models.isEmpty,
                                children: [TranscriberActionSection(id: "summary-models-\(provider.backend)", actions: models)])
        }
        var sections = [TranscriberActionSection(id: "summary-default", actions: first)]
        if !providers.isEmpty {
            sections.append(TranscriberActionSection(id: "summary-providers", title: "Providers", actions: providers))
        }
        return sections
    }

    private func templatePage(_ meeting: MeetingRecord) -> [TranscriberActionSection] {
        func option(_ id: String, _ title: String, _ icon: String) -> TranscriberAction {
            TranscriberAction(id: "template-\(id)", title: title, symbol: icon, isChosen: pendingTemplateID == id) {
                selectTemplate(id, for: meeting)
                // A finished meeting keeps its notes until the choice is applied with Regenerate.
                guard meeting.status == .completed, id != controller.meetingTemplateSnapshot(for: meeting).id else { return }
                showToast("\(title) chosen. Apply it with \(MeetingDetailShortcuts.regenerate.label)")
            }
        }
        var sections = [TranscriberActionSection(id: "template-auto", actions: [
            option(MeetingTemplates.autoID, MeetingTemplates.auto.title, MeetingTemplates.auto.icon),
        ])]
        sections.append(TranscriberActionSection(id: "template-builtin", title: "Built-in templates",
                                            actions: controller.builtInMeetingTemplates().map { option($0.id, $0.title, $0.icon) }))
        let custom = controller.customMeetingTemplates()
        if !custom.isEmpty {
            sections.append(TranscriberActionSection(id: "template-custom", title: "Custom templates", actions: custom.map { template in
                option(template.id, template.name, MeetingTemplates.customDefinition(from: template).icon)
            }))
        }
        sections.append(TranscriberActionSection(id: "template-manage", actions: [
            TranscriberAction(id: "template-manage", title: "Manage templates…", symbol: "slider.horizontal.3") {
                controller.showMeetingTemplatesManager()
            },
        ]))
        return sections
    }

    private func retranscribePage(_ meeting: MeetingRecord) -> [TranscriberActionSection] {
        let models = BackendOption.downloadedMeetingTranscription
        guard !models.isEmpty else {
            return [TranscriberActionSection(id: "retranscribe-none", actions: [
                TranscriberAction(id: "retranscribe-download", title: "Download a meeting model in Settings", symbol: "arrow.down.circle",
                             isEnabled: false),
            ])]
        }
        return [TranscriberActionSection(id: "retranscribe-models", actions: models.map { model in
            TranscriberAction(id: "retranscribe-\(model.model)", title: model.label, symbol: "waveform") {
                pendingRetranscriptionBackend = model
            }
        })]
    }

    private func folderPage(_ meeting: MeetingRecord) -> [TranscriberActionSection] {
        var folders = [
            TranscriberAction(id: "folder-none", title: "Unfiled", symbol: "tray", isChosen: meeting.folderID == nil) {
                controller.moveMeeting(id: meeting.id, toFolder: nil)
                showToast("Moved to Unfiled")
            },
        ]
        for folder in appState.folders {
            let path = MeetingsListLogic.folderPath(folder.id, folders: appState.folders) ?? folder.name
            folders.append(TranscriberAction(id: "folder-\(folder.id)", title: path,
                                        symbol: "folder", isChosen: meeting.folderID == folder.id) {
                controller.moveMeeting(id: meeting.id, toFolder: folder.id)
                showToast("Moved to \(folder.name)")
            })
        }
        return [
            TranscriberActionSection(id: "folders", actions: folders),
            TranscriberActionSection(id: "folder-create", actions: [
                TranscriberAction(id: "folder-new", title: "New folder…", symbol: "folder.badge.plus") {
                    panelNewFolderName = ""
                    panelNewFolder = true
                },
            ]),
        ]
    }

    // MARK: - PANEL AND KEYS

    private func actionPanelOverlay(for meeting: MeetingRecord) -> some View {
        let root = actionSections(for: meeting)
        return ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { panel.close() }
                .accessibilityHidden(true)
            TranscriberActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: { run($0) }
            )
            .padding(.trailing, TranscriberTheme.spacing8)
            .padding(.bottom, TranscriberTheme.spacing6)
        }
    }

    private func togglePanel() {
        if panel.isOpen {
            panel.close()
        } else {
            chrome?.closeChatPanel()
            panel.open()
        }
    }

    private func run(_ action: TranscriberAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    /// Return copies what the page shows, with a toast in the bar to say so.
    func runPrimary(for meeting: MeetingRecord) {
        let primary = MeetingDetailPrimaryAction.resolve(chromeState(for: meeting))
        controller.copyToClipboard(activeCopyText(for: meeting))
        showToast(primary.copiedToast)
    }

    private func handlePageKey(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus, meeting: MeetingRecord) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        let root = actionSections(for: meeting)
        if panel.isOpen {
            switch command {
            case .moveUp, .moveDown:
                panel.move(by: command == .moveUp ? -1 : 1, root: root)
            case .activate:
                let current = panel.selectedID(root: root)
                if let action = TranscriberActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
                    run(action)
                }
            case .escape:
                panel.back()
            case .itemMenu:
                return false
            case .shortcut(let shortcut):
                if shortcut == MeetingsBottomEdge.actionsShortcut { panel.close(); return true }
                if shortcut == MeetingsBottomEdge.askShortcut { panel.close(); controller.showMeetingChatWindow(); return true }
                guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
                run(action)
            }
            return true
        }
        switch MeetingDetailKeyLogic.outcome(for: command, focus: focus,
                                             chatOpen: chrome?.chatPanelOpen == true, canGoBack: onBack != nil,
                                             editorShortcuts: MeetingDetailKeyLogic.editorShortcuts(isLive: meeting.status == .recording)) {
        case .back:
            onBack?()
        case .closeChat:
            chrome?.closeChatPanel()
        case .toggleChat:
            controller.showMeetingChatWindow()
        case .toggleActions:
            togglePanel()
        case .itemMenu:
            return TranscriberSecondaryClickRegistry.shared.trigger(itemID: "meeting-page-\(meeting.id)")
        case .runPrimary:
            runPrimary(for: meeting)
        case .action(let shortcut):
            guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: root) else { return false }
            run(action)
        case .ignore:
            return false
        }
        return true
    }

    // MARK: - HELPERS

    private func rename(_ meeting: MeetingRecord, to text: String) {
        let title = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, title != meeting.title else { return }
        titleSaveTask?.cancel()
        editableTitle = title
        controller.updateMeetingTitle(id: meeting.id, title: title)
        showToast("Renamed to \(title)")
    }

    private func showToast(
        _ text: String,
        actionLabel: String? = nil,
        duration: TimeInterval = 3,
        action: (() -> Void)? = nil
    ) {
        toast = text
        toastActionLabel = actionLabel
        toastAction = action
        toastGeneration &+= 1
        let generation = toastGeneration
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duration))
            if toastGeneration == generation {
                toast = nil
                toastActionLabel = nil
                toastAction = nil
            }
        }
    }

    private func runToastAction() {
        let action = toastAction
        toastAction = nil
        toastActionLabel = nil
        toast = nil
        toastGeneration &+= 1
        action?()
    }

    /// Dry runs the split off the main actor and shows the confirmation sheet with its plan.
    private func beginSplitRecording(meeting: MeetingRecord) {
        guard !isSplitting else { return }
        let meetingID = meeting.id
        isSplitting = true
        Task { @MainActor in
            let plan = await controller.previewMeetingSplit(id: meetingID)
            isSplitting = false
            guard let plan else { return }
            splitPreview = SplitRecordingPreview(plan: plan)
        }
    }

    private func applySplitRecording(meetingID: Int64, cuts: [TimeInterval]) async -> Bool {
        guard !isSplitting else { return false }
        isSplitting = true
        let result = await controller.applyMeetingSplit(id: meetingID, cuts: cuts)
        isSplitting = false
        guard let result else { return false }
        if let updated = controller.meeting(id: meetingID) { syncLocalState(with: updated) }
        splitPreview = nil
        showToast(result.summaryMessage, actionLabel: "Undo", duration: 8) {
            Task { @MainActor in await undoSplitRecording(meetingID: meetingID) }
        }
        return true
    }

    private func undoSplitRecording(meetingID: Int64) async {
        let undone = await controller.undoMeetingSplit(id: meetingID)
        guard undone else { return }
        if let updated = controller.meeting(id: meetingID) { syncLocalState(with: updated) }
        showToast("Split undone")
    }

    private func reloadPeople(meetingID: Int64) async {
        let found: [MeetingParticipant]
        do {
            found = try await controller.meetingParticipants(meetingID: meetingID)
        } catch {
            Self.logger.error("meeting_participants_failed meeting=\(meetingID, privacy: .public) error=\(String(describing: error), privacy: .private)")
            return
        }
        guard !Task.isCancelled, meeting?.id == meetingID else { return }
        peopleNames = found.map(\.displayName)
    }
}

// MARK: - 11b. APPROVED MEETING PAGE

extension MeetingDetailView {
    private var pageIsNarrow: Bool {
        pageContentWidth > 0 && MeetingPageLayout.isNarrow(width: pageContentWidth)
    }

    @ViewBuilder
    func meetingPageContent(_ meeting: MeetingRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            pagePathBar(meeting)
            pageHeader(meeting)
                .transcriberItemContextMenu(
                    itemID: "meeting-page-\(meeting.id)",
                    title: meeting.title,
                    sections: pageActionSections(for: meeting)
                )
            retranscriptionStatus(for: meeting)
            citationBanner(meeting)
            pageBody(meeting)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            pageActionBar(meeting)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Path bar

    private func pagePathBar(_ meeting: MeetingRecord) -> some View {
        var crumbs: [FolderBrowserCrumb] = [
            FolderBrowserCrumb(kind: .root, title: "Meetings", symbol: "person.wave.2", isLocation: true, hasMenu: false),
        ]
        if let folderID = meeting.folderID,
           let path = MeetingsListLogic.folderPath(folderID, folders: appState.folders) {
            crumbs.append(FolderBrowserCrumb(kind: .folder(folderID), title: path, symbol: "folder",
                                             isLocation: true, hasMenu: false))
        }
        crumbs.append(FolderBrowserCrumb(kind: .meeting(meeting.id), title: meeting.title, symbol: "waveform",
                                         isLocation: false, hasMenu: false))
        let history = FolderBrowserHistory(location: .all, back: onBack == nil ? [] : [.all], forward: [])
        return TranscriberPathBar(crumbs: crumbs, meta: "", history: history,
                             onBack: { onBack?() }, onForward: {},
                             menuSections: { _ in [] }) {
            pathBarControls(meeting)
        }
    }

    private func pathBarControls(_ meeting: MeetingRecord) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            if meeting.status == .recording {
                TranscriberSegmentedControl(
                    options: RecordingLayoutMode.allCases,
                    selection: $recordingLayout,
                    accessibilityLabel: "Recording layout",
                    selectedKind: .tinted,
                    size: .compact,
                    title: { _ in "" },
                    symbol: { $0.symbol },
                    accessibilityTitle: { $0.title }
                )
                .fixedSize()
            }
            Button { togglePanel() } label: {
                TranscriberIcon(.dotsThree, size: TranscriberTheme.glyphMedium)
                    .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize), height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .help("Actions (\(MeetingsBottomEdge.actionsShortcut.label))")
            .accessibilityLabel("Actions")
            .accessibilityIdentifier("meeting.actions.button")
        }
    }

    // MARK: - Header

    private func pageHeader(_ meeting: MeetingRecord) -> some View {
        let padding = MeetingPageLayout.headerHorizontalPadding(width: pageContentWidth, factor: TranscriberTheme.zoom.factor)
        let people = headerPeople(for: meeting)
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
            HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
                MarqueeTitleTextField(
                    text: $editableTitle,
                    titleSize: MeetingPageMetrics.titleSize,
                    titleWeight: .medium,
                    titleTracking: MeetingPageMetrics.titleTracking,
                    onSubmit: { controller.updateMeetingTitle(id: meeting.id, title: editableTitle) },
                    onTextChange: { debounceSaveTitle(meetingID: meeting.id) }
                )
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
                HeaderPeopleControl(links: personLinks(for: meeting), meetingID: meeting.id, people: people)
                    .fixedSize()
            }
            HStack(spacing: rem(MeetingPageMetrics.metadataGap)) {
                headerMetaItem(symbol: "calendar", text: MeetingHeaderText.dateAndTime(startTime: meeting.startTime))
                if meeting.status != .recording, meeting.source != .granolaImport,
                   let duration = MeetingHeaderText.duration(seconds: meeting.durationSeconds) {
                    metadataDivider
                    headerMetaItem(symbol: "clock", text: duration)
                }
                headerFolderChip(meeting)
                if let captureMode = captureModeText(meeting) {
                    Text(captureMode)
                        .font(TranscriberTheme.captionMedium())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .lineLimit(1)
                }
            }
            .lineLimit(1)
        }
        .padding(.horizontal, padding)
        .padding(.vertical, rem(MeetingPageMetrics.headerVerticalPadding))
        .frame(minHeight: rem(MeetingPageMetrics.headerHeight), alignment: .center)
        .transcriberWindowDragArea()
        .dashboardReachesTopEdge()
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .accessibilityHidden(true)
        }
    }

    private func headerMetaItem(symbol: String, text: String) -> some View {
        HStack(spacing: rem(MeetingPageMetrics.metadataItemGap)) {
            TranscriberStoredIcon(symbol: symbol, size: rem(MeetingPageMetrics.metadataIconSize))
            Text(text)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.metadataSize))
                .monospacedDigit()
        }
        .foregroundStyle(TranscriberTheme.textSecondary)
    }

    @ViewBuilder
    private func headerFolderChip(_ meeting: MeetingRecord) -> some View {
        let current = meeting.folderID.flatMap { id in appState.folders.first { $0.id == id } }
        TranscriberMenuTrigger(
            itemID: "meeting.folder-pill.\(meeting.id)",
            title: current == nil ? "Add to folder" : "Change folder",
            sections: folderPillSections(for: meeting),
            keepsSectionTitles: true,
            help: current == nil ? "Add to folder" : "Change folder",
            variant: .list
        ) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberIcon(current == nil ? .folderSimplePlus : .folderSimple,
                           size: rem(MeetingPageMetrics.metadataIconSize),
                           weight: current == nil ? .line : .state)
                Text(current?.name ?? "Add to folder")
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.folderChipFontSize, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, rem(MeetingPageMetrics.folderChipPaddingX))
            .frame(height: rem(MeetingPageMetrics.folderChipHeight))
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        }
        .fixedSize()
        .alert("New Folder", isPresented: $showNewFolderPrompt) {
            TextField("Folder name", text: $newFolderName)
            Button("Create") {
                let trimmed = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                controller.createFolderAndMoveMeeting(name: trimmed, meetingID: meeting.id)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Create a new folder and move this meeting into it.")
        }
    }

    private func headerPeople(for meeting: MeetingRecord) -> [MeetingParticipantDraft] {
        if let people = appState.browserPeople[meeting.id], !people.isEmpty { return people }
        if !peopleNames.isEmpty {
            return peopleNames.map { name in
                MeetingParticipantDraft(participantIdentifier: "name:\(name)", displayName: name)
            }
        }
        return []
    }

    private func personLinks(for meeting: MeetingRecord) -> [TranscriberPersonLink] {
        headerPeople(for: meeting).map { person in
            let show: (Bool) -> Void = { rename in
                appState.peopleDestination = (person, rename)
                appState.selectedTab = .people
            }
            return TranscriberPersonLink(person: person, card: {
                personCard(for: person)
            }, open: { show(false) }, filter: {
                if let onFilterPerson { onFilterPerson(person) } else { show(false) }
            }, rename: { show(true) })
        }
    }

    private func personCard(for person: MeetingParticipantDraft) -> TranscriberPersonCard {
        let rows = FolderBrowserLogic.filtered(appState.folderBrowserMeetings, people: appState.browserPeople,
                                               personID: person.personID)
        let last = rows.compactMap { MeetingBrowserLogic.parseDate($0.startTime) }.max()
        let counts = Dictionary(grouping: rows.compactMap(\.folderID), by: { $0 }).mapValues(\.count)
        let folders = counts.keys.sorted { (counts[$0] ?? 0, $0) > (counts[$1] ?? 0, $1) }.compactMap { key -> String? in
            guard let name = MeetingsListLogic.folderPath(key, folders: appState.folders) else { return nil }
            return "\(name) · \(counts[key] ?? 0)"
        }
        return TranscriberPersonCard(name: person.displayName, count: rows.count, last: last, folders: folders)
    }

    // MARK: - Citation banner and status

    @ViewBuilder
    private func citationBanner(_ meeting: MeetingRecord) -> some View {
        if let target = appState.meetingChatDocumentTarget, target.citation.meetingID == meeting.id {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing6) {
                Text("Referenced passage · \(target.citation.kind.label)")
                    .font(TranscriberTheme.font(.caption))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Text(SpeakerNameCitationText.excerpt(
                    for: target.citation,
                    currentTranscript: meeting.rawTranscript,
                    names: speakerNames?.meetingID == meeting.id ? (speakerNames?.names ?? [:]) : [:]
                ))
                .textSelection(.enabled)
                if target.locate(in: citationText(meeting, kind: target.citation.kind)) == nil {
                    Text("The exact passage has changed. This is the original excerpt from the answer.")
                        .font(TranscriberTheme.font(.caption))
                        .foregroundStyle(TranscriberTheme.warningText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(TranscriberTheme.spacing16)
            .background(TranscriberTheme.surfaceSelected)
        }
    }

    // MARK: - Body switch

    @ViewBuilder
    private func pageBody(_ meeting: MeetingRecord) -> some View {
        if meeting.status == .recording {
            recordingPage(meeting)
        } else if meeting.status == .processing {
            processingPage(meeting)
        } else if showsManualNotesEditor(for: meeting) {
            manualNotesPage(meeting)
        } else {
            finishedPage(meeting)
        }
    }

    // MARK: - Finished page

    private func finishedPage(_ meeting: MeetingRecord) -> some View {
        let factor = TranscriberTheme.zoom.factor
        let railVisible = MeetingPageLayout.contextRailVisible(width: pageContentWidth, status: meeting.status, factor: factor)
        let railWidth = railVisible ? MeetingPageMetrics.contextRailWidth * factor : 0
        let available = max(pageContentWidth - railWidth, 0)
        let column = MeetingPageLayout.contentColumnWidth(available: available, factor: factor)
        return HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                if let path = savedRecordingPath(for: meeting), !isInProgress {
                    MeetingPlayerCard(recordingPath: path, playback: playback)
                        .frame(width: column)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, rem(MeetingPageMetrics.playerCardTopMargin))
                        .padding(.bottom, rem(MeetingPageMetrics.playerCardBottomMargin))
                }
                documentTabsRow(meeting, columnWidth: column)
                documentBody(meeting, columnWidth: column)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            if railVisible {
                contextRailView(meeting)
                    .frame(width: rem(MeetingPageMetrics.contextRailWidth))
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func savedRecordingPath(for meeting: MeetingRecord) -> String? {
        guard !isInProgress,
              let path = meeting.savedRecordingPath?.trimmingCharacters(in: .whitespacesAndNewlines),
              !path.isEmpty,
              FileManager.default.fileExists(atPath: path) else { return nil }
        return path
    }

    @ViewBuilder
    private func contextRailView(_ meeting: MeetingRecord) -> some View {
        let model = contextRail
        let seek: (ContextRailModel.Chapter) -> Void = { chapter in
            seekToSourceTime(chapter.timeLabel, meeting: meeting)
        }
        let openRelated: (ContextRailModel.Related) -> Void = { related in
            Task { await controller.showRelatedMeeting(id: related.meetingID, from: meeting.id) }
        }
        let openFolder: (() -> Void)? = meeting.folderID.map { folderID in
            { controller.showMeetingsHome(folderID: folderID) }
        }
        if let previewTime = playerRenderPreview?.currentTime {
            TranscriberContextRail(
                model: model,
                activeChapterID: ContextRailModel.activeChapterID(in: model.chapters, at: previewTime),
                onSeekChapter: seek,
                onOpenRelated: openRelated,
                onOpenFolder: openFolder
            )
        } else if transcriptPlayback(for: meeting) != nil {
            ObservedContextRail(model: model, playback: playback, onSeekChapter: seek,
                                onOpenRelated: openRelated, onOpenFolder: openFolder)
        } else {
            TranscriberContextRail(
                model: model,
                activeChapterID: ContextRailModel.activeChapterID(in: model.chapters, at: playback.currentTime),
                onSeekChapter: seek,
                onOpenRelated: openRelated,
                onOpenFolder: openFolder
            )
        }
    }

    private func documentTabsRow(_ meeting: MeetingRecord, columnWidth: CGFloat) -> some View {
        let compact = pageIsNarrow || columnWidth <= NotesEditorMetrics.narrowContentWidth * TranscriberTheme.zoom.factor
        return HStack(alignment: .center, spacing: TranscriberTheme.spacing12) {
            TranscriberUnderlineTabs(
                options: [MeetingDocumentMode.notes, .transcript],
                selection: $documentMode,
                accessibilityLabel: "Notes or transcript",
                title: { $0 == .notes ? "Notes" : "Transcript" },
                shortcut: { $0 == .notes ? MeetingDetailShortcuts.notes : MeetingDetailShortcuts.transcript }
            )
            .disabled(isEditingTranscript)
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
            .accessibilityIdentifier("meeting.documentTabs")
            Spacer(minLength: rem(TranscriberTheme.spacing8))
            TranscriberPageActions(actions: pageActionItems(for: meeting, compact: compact))
                .fixedSize(horizontal: true, vertical: false)
        }
        .frame(width: columnWidth)
        .frame(height: rem(MeetingPageMetrics.tabRowHeight))
        .frame(maxWidth: .infinity, alignment: .center)
    }

    /// The always-visible actions beside the meeting tabs. They stay on screen in both tabs:
    /// the notes set covers the document, the transcript set adds the excerpt to notes.
    private func pageActionItems(for meeting: MeetingRecord, compact: Bool) -> [TranscriberPageAction] {
        switch documentMode {
        case .notes:
            let regenerateTitle = hasPendingTemplateChange(for: meeting)
                ? "Apply template"
                : (compact ? "Regenerate" : "Regenerate summary")
            return [
                TranscriberPageAction(id: "template", title: "Template", symbol: "rectangle.split.3x1",
                                 showsChevron: true, help: "Choose a meeting template") {
                    openPanelPage(.template, title: "Template", meeting: meeting)
                },
                TranscriberPageAction(id: "regenerate", title: regenerateTitle, symbol: "arrow.clockwise",
                                 isEnabled: !isSummarizing && !isRetranscribing, help: regenerateTitle) {
                    beginSummary(for: meeting)
                },
                TranscriberPageAction(id: "copy", title: "Copy", symbol: "doc.on.doc", help: "Copy notes") {
                    runPrimary(for: meeting)
                },
                TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up", help: "Export the meeting") {
                    openPanelPage(.export, title: "Export", meeting: meeting)
                },
                TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right",
                                 emphasis: .tinted, help: "Ask about this meeting") {
                    controller.showMeetingChatWindow()
                },
            ]
        case .transcript:
            return [
                TranscriberPageAction(id: "add-to-notes", title: "Add to notes", symbol: "plus",
                                 isEnabled: !meeting.rawTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                                 help: "Insert a transcript excerpt into the notes") {
                    addTranscriptExcerptToNotes(meeting: meeting)
                },
                TranscriberPageAction(id: "copy", title: "Copy", symbol: "doc.on.doc", help: "Copy transcript") {
                    runPrimary(for: meeting)
                },
                TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up", help: "Export the meeting") {
                    openPanelPage(.export, title: "Export", meeting: meeting)
                },
                TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right",
                                 emphasis: .tinted, help: "Ask about this meeting") {
                    controller.showMeetingChatWindow()
                },
            ]
        }
    }

    private func openPanelPage(_ id: MeetingDetailActionItem.ID, title: String, meeting: MeetingRecord) {
        guard let sections = actionPage(id, meeting: meeting) else { return }
        chrome?.closeChatPanel()
        panel.open()
        panel.openPage(title: title, sections: sections)
    }

    private func addTranscriptExcerptToNotes(meeting: MeetingRecord) {
        let turns = TranscriptTurns.turns(from: meeting.rawTranscript)
        guard let turn = turns.first(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else { return }
        let seconds = Int(TranscriptPlayback.relativeOffset(turn.timestamp ?? "") ?? 0)
        let label = turn.timestamp ?? NotesTimestampLink.format(seconds: seconds)
        let excerpt = turn.text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        let quote = MeetingActionBarPattern.transcriptQuoteBlock(excerpt: excerpt, timestamp: label, seconds: seconds)
        var notes = editableNotes.trimmingCharacters(in: .newlines)
        if !notes.isEmpty { notes += "\n\n" }
        notes += quote + "\n"
        notesDidChange(notes, for: meeting)
        documentMode = .notes
    }

    @ViewBuilder
    private func documentBody(_ meeting: MeetingRecord, columnWidth: CGFloat) -> some View {
        if isEditingTranscript {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                contentToolbar(for: meeting)
                TextEditor(text: $editableTranscript)
                    .font(TranscriberTheme.reading())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.vertical, TranscriberTheme.spacing16)
                    .background(TranscriberTheme.backgroundBase)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .onChange(of: editableTranscript) { _, _ in
                        debounceSaveTranscript(meetingID: meeting.id)
                    }
            }
            .padding(.horizontal, rem(MeetingPageMetrics.notesContentPadding))
            .frame(width: columnWidth, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else {
            documentReader(meeting, columnWidth: columnWidth)
        }
    }

    @ViewBuilder
    private func documentReader(_ meeting: MeetingRecord, columnWidth: CGFloat) -> some View {
        let sourceTarget = citationTarget(for: meeting)
        let shownNames = speakerNames?.meetingID == meeting.id ? speakerNames : nil
        if meeting.source == .granolaImport, !meeting.manualNotes.isEmpty, !meeting.usesImportedManualNotes {
            DisclosureGroup("Original manual notes from Granola") {
                MeetingNotesView(markdown: meeting.manualNotes)
                    .frame(height: rem(200))
            }
            .padding(.horizontal, rem(MeetingPageMetrics.notesColumnInset))
        }
        if meeting.source == .granolaImport, documentMode == .notes, meeting.formattedNotes.isEmpty {
            Text("No summary was included in this export.")
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
        if meeting.source == .granolaImport, documentMode == .transcript, meeting.rawTranscript.isEmpty {
            Text("No transcript was included in this export.")
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
        let displayMarkdown = Self.notesDisplayContent(
            for: meeting, citation: sourceTarget?.citation,
            speakerNames: shownNames?.names ?? [:], showsMyNotes: showsMyNotes
        )
        let storedMarkdown = Self.notesContent(for: meeting, citation: nil, showsMyNotes: showsMyNotes)
        let _ = notesPaneProbe?(displayMarkdown)
        let _ = transcriptNamesProbe?(meeting.id, shownNames?.meetingID)
        let notesCompact = pageIsNarrow || columnWidth <= NotesEditorMetrics.narrowContentWidth * TranscriberTheme.zoom.factor
        let people = headerPeople(for: meeting).map(\.displayName)
        let referenceDate = MeetingBrowserLogic.parseDate(meeting.startTime) ?? Date()
        let playhead = Int(playerRenderPreview?.currentTime ?? playback.currentTime)
        // NotesBlockEditor owns TranscriberNotesToolbar and the single TextKit 2 notes view, so this pane supplies autosave and seek callbacks.
        let notesPane = ZStack(alignment: .topLeading) {
            NotesBlockEditor(
                markdown: storedMarkdown,
                columnWidth: columnWidth,
                people: people,
                referenceDate: referenceDate,
                playheadSeconds: playhead,
                searchTerms: notesSearchTerms,
                savedStatus: notesSaveStatus,
                isCompact: notesCompact,
                renderState: notesEditorRender, config: appState.config,
                onMarkdownChange: { notes in notesDidChange(notes, for: meeting) },
                onSeek: { seconds in seekToNotesSource(seconds, meeting: meeting) },
                onAskBlock: { _ in controller.showMeetingChatWindow() },
                onRequestMeetingChat: { controller.showMeetingChatWindow() },
                onOpenChat: { controller.showMeetingChatWindow() }
            )
            .id("\(meeting.id)-\(showsMyNotes ? "my" : "ai")")
        }
        .padding(.top, rem(TranscriberTheme.spacing8))
        .frame(width: columnWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .opacity(documentMode == .notes ? 1 : 0)
        .allowsHitTesting(documentMode == .notes)
        .accessibilityHidden(documentMode != .notes)

        ZStack(alignment: .topLeading) {
            if documentMode == .notes || notesEditorRender != nil {
                notesPane
            }
            MeetingTranscriptView(
                transcript: meeting.rawTranscript,
                citationRange: sourceTarget.flatMap { $0.showsTranscript ? $0.locate(in: meeting.rawTranscript) : nil },
                speakerNames: shownNames,
                presetFindQuery: searchFindQuery,
                findFocusRequest: transcriptFindFocus,
                playback: transcriptPlayback(for: meeting),
                meetingStart: MeetingBrowserLogic.parseDate(meeting.startTime),
                seekRequest: transcriptSeekRequest,
                wrapsFindControls: pageIsNarrow
            )
            .opacity(documentMode == .transcript ? 1 : 0)
            .allowsHitTesting(documentMode == .transcript)
            .accessibilityHidden(documentMode != .transcript)
        }
        .frame(width: columnWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func seekToNotesSource(_ seconds: Int, meeting: MeetingRecord) {
        if let playback = transcriptPlayback(for: meeting) {
            if documentMode != .transcript { documentMode = .transcript }
            playback.seek(toTime: TimeInterval(seconds))
            transcriptSeekSerial += 1
            transcriptSeekRequest = TranscriptSeekRequest(serial: transcriptSeekSerial, seconds: TimeInterval(seconds))
        } else {
            seekToSourceTime(ContextRailModel.clockLabel(seconds: TimeInterval(seconds)), meeting: meeting)
        }
    }

    private func seekToSourceTime(_ time: String, meeting: MeetingRecord) {
        guard let seconds = ContextRailModel.clockSeconds(time) else { return }
        transcriptSeekSerial += 1
        transcriptSeekRequest = TranscriptSeekRequest(serial: transcriptSeekSerial, seconds: seconds)
        if documentMode != .transcript { documentMode = .transcript }
        if let playback = transcriptPlayback(for: meeting) {
            playback.seek(toTime: seconds)
        }
    }

    // MARK: - Recording page

    private func recordingPage(_ meeting: MeetingRecord) -> some View {
        let effective = RecordingLayoutMode.effective(recordingLayout, width: pageContentWidth,
                                                      factor: TranscriberTheme.zoom.factor)
        return VStack(spacing: 0) {
            recordingBar(meeting)
            HStack(alignment: .top, spacing: 0) {
                if effective == .notesOnly || effective == .sideBySide {
                    recordingNotesPane(meeting)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                if effective == .sideBySide {
                    Rectangle()
                        .fill(TranscriberTheme.listHairline)
                        .frame(width: TranscriberTheme.hairline)
                        .frame(maxHeight: .infinity)
                        .accessibilityHidden(true)
                }
                if effective == .transcriptOnly || effective == .sideBySide {
                    LiveRecordingTranscriptPane(appState: appState, transcriptPrefix: meeting.rawTranscript,
                                                speakerNames: speakerNames)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private func recordingBar(_ meeting: MeetingRecord) -> some View {
        let paused = appState.isMeetingRecordingPaused
        let captureMode = recordingCaptureModeLabel(for: meeting)
        let togglePause = { controller.toggleMeetingRecordingPause() }
        let stop = {
            flushTitleSave(meetingID: meeting.id)
            controller.requestStopMeetingRecording()
        }
        if let elapsed = recordingElapsedText {
            TranscriberRecordingBar(elapsed: elapsed, isPaused: paused, captureMode: captureMode,
                               isEnabled: true, onTogglePause: togglePause, onStop: stop)
        } else if let startedAt = controller.activeMeetingStartedAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                TranscriberRecordingBar(elapsed: Self.elapsedClock(from: startedAt, to: context.date),
                                   isPaused: paused, captureMode: captureMode,
                                   isEnabled: true, onTogglePause: togglePause, onStop: stop)
            }
        } else {
            TranscriberRecordingBar(elapsed: "00:00", isPaused: paused, captureMode: captureMode,
                               isEnabled: true, onTogglePause: togglePause, onStop: stop)
        }
    }

    private func recordingCaptureModeLabel(for meeting: MeetingRecord) -> String {
        guard let mode = liveCaptureMode(for: meeting)?.mode else { return "" }
        return mode == .call ? "Mic + system audio" : "Mic only"
    }

    private func recordingNotesPane(_ meeting: MeetingRecord) -> some View {
        let editable = canEditManualNotes(for: meeting)
        return VStack(alignment: .leading, spacing: 0) {
            TranscriberPaneHeader(
                title: "My notes",
                leading: {
                    TranscriberIcon(.fileText, size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                },
                accessory: { EmptyView() }
            )
            .padding(.horizontal, rem(MeetingPageMetrics.paneHeaderHorizontalPadding))
            .frame(height: rem(MeetingPageMetrics.paneHeaderHeight))
            .overlay(alignment: .bottom) { paneHairline }
            manualNotesBlockEditor(meeting, editable: editable)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .overlay(alignment: .bottomLeading) { manualNotesSavingLabel }
        }
        .background(TranscriberTheme.backgroundBase)
    }

    /// The always-editable block editor for the live and processing My notes pane.
    private func manualNotesBlockEditor(_ meeting: MeetingRecord, editable: Bool) -> some View {
        GeometryReader { proxy in
            let column = min(max(proxy.size.width - 2 * rem(MeetingPageMetrics.paneHeaderHorizontalPadding), 0),
                             rem(NotesEditorMetrics.toolbarWidth))
            NotesBlockEditor(
                markdown: editableManualNotes,
                columnWidth: column,
                people: headerPeople(for: meeting).map(\.displayName),
                referenceDate: MeetingBrowserLogic.parseDate(meeting.startTime) ?? Date(),
                playheadSeconds: recordingPlayheadSeconds(),
                searchTerms: [],
                savedStatus: manualNotesSaveStatus == .saved ? .saved : .saving,
                isCompact: column <= NotesEditorMetrics.narrowContentWidth * TranscriberTheme.zoom.factor, config: appState.config,
                onMarkdownChange: { notes in
                    guard editable else { return }
                    editableManualNotes = notes
                    saveManualNotes(meetingID: meeting.id, notes: notes)
                },
                onSeek: { _ in },
                onAskBlock: { _ in controller.showMeetingChatWindow() },
                onRequestMeetingChat: { controller.showMeetingChatWindow() }
            )
            .frame(width: column)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .accessibilityHint("Add a notes line with the current time (Command-Shift-M)")
    }

    private func recordingPlayheadSeconds() -> Int {
        guard let startedAt = controller.activeMeetingStartedAt else { return 0 }
        return max(Int(Date().timeIntervalSince(startedAt)), 0)
    }

    private func insertRecordingMark(meeting: MeetingRecord) {
        let prefix = MeetingMark.prefix(for: Date(), timeZone: .current)
        editableManualNotes = MeetingMark.insertion(prefix: prefix, textBeforeCursor: editableManualNotes)
        saveManualNotes(meetingID: meeting.id, notes: editableManualNotes)
    }

    private var paneHairline: some View {
        Rectangle()
            .fill(TranscriberTheme.listHairline)
            .frame(height: TranscriberTheme.hairline)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private var manualNotesSavingLabel: some View {
        if manualNotesSaveStatus == .saving {
            Text(manualNotesSaveStatus.label)
                .font(TranscriberTheme.font(.caption))
                .foregroundStyle(TranscriberTheme.textTertiary)
                .padding(TranscriberTheme.spacing8)
        }
    }

    // MARK: - Processing page

    private func processingRows(for meeting: MeetingRecord) -> [ProgressStatusRow] {
        let transcriptExists = !meeting.rawTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let pipelineState = MeetingProcessingBannerModel.summaryPipelineState(
            retranscriptionPhase: appState.meetingRetranscriptions[meeting.id]?.phase,
            stage: appState.meetingProcessingStageByMeeting[meeting.id]
        )
        let state = MeetingProcessingBannerModel.summaryState(
            transcriptExists: transcriptExists,
            pipelineState: pipelineState
        )
        return MeetingProcessingBannerModel.rows(
            audioSeconds: meeting.durationSeconds,
            transcriptExists: transcriptExists,
            summaryState: state
        )
    }

    private func processingPage(_ meeting: MeetingRecord) -> some View {
        let factor = TranscriberTheme.zoom.factor
        let padding = MeetingPageLayout.headerHorizontalPadding(width: pageContentWidth, factor: factor)
        let available = max(pageContentWidth - padding * 2, 0)
        let bannerWidth = MeetingPageLayout.processingBannerWidth(available: available, factor: factor)
        let notesWidth = MeetingPageLayout.processingNotesWidth(available: available, factor: factor)
        let rows = processingRows(for: meeting)
        return VStack(spacing: 0) {
            TranscriberNotice(
                style: .progress,
                presentation: .progressBanner,
                title: MeetingProcessingBannerModel.title,
                message: MeetingProcessingBannerModel.detail,
                detail: MeetingProcessingBannerModel.detail,
                statusRows: rows,
                actionTitle: ProgressStatusRow.backToMeetingsTitle,
                action: {
                    if let onBack { onBack() } else { controller.showMeetingsHome(folderID: appState.selectedFolderID) }
                },
                help: "Return to Meetings while processing continues"
            )
            .frame(width: bannerWidth)
            .padding(.top, rem(MeetingPageMetrics.processingBannerTopMargin))
            .frame(maxWidth: .infinity, alignment: .center)
            editableNotesPane(meeting, title: "My notes", maxWidth: notesWidth)
                .padding(.top, rem(MeetingPageMetrics.processingNotesTopMargin))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .padding(.horizontal, padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func manualNotesPage(_ meeting: MeetingRecord) -> some View {
        let factor = TranscriberTheme.zoom.factor
        let padding = MeetingPageLayout.headerHorizontalPadding(width: pageContentWidth, factor: factor)
        let available = max(pageContentWidth - padding * 2, 0)
        let width = MeetingPageLayout.processingNotesWidth(available: available, factor: factor)
        return VStack(spacing: 0) {
            editableNotesPane(meeting, title: "My notes", maxWidth: width)
                .padding(.top, rem(MeetingPageMetrics.processingNotesTopMargin))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .padding(.horizontal, padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func editableNotesPane(_ meeting: MeetingRecord, title: String, maxWidth: CGFloat) -> some View {
        let editable = canEditManualNotes(for: meeting)
        return VStack(alignment: .leading, spacing: 0) {
            TranscriberPaneHeader(
                title: title,
                leading: {
                    TranscriberIcon(.fileText, size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                },
                accessory: { EmptyView() }
            )
            .padding(.horizontal, rem(MeetingPageMetrics.paneHeaderHorizontalPadding))
            .frame(height: rem(MeetingPageMetrics.paneHeaderHeight))
            .overlay(alignment: .bottom) { paneHairline }
            manualNotesBlockEditor(meeting, editable: editable)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .overlay(alignment: .bottomLeading) { manualNotesSavingLabel }
        }
        .frame(width: maxWidth)
        .background(TranscriberTheme.backgroundBase)
    }

    // MARK: - Action bar

    @ViewBuilder
    private func pageActionBar(_ meeting: MeetingRecord) -> some View {
        let bar = barContent(for: meeting)
        if meeting.status == .completed {
            if documentMode == .transcript {
                TranscriberActionBar(
                    title: "Transcript",
                    toast: bar.toast,
                    toastActionLabel: bar.toastActionLabel,
                    onToastAction: { runToastAction() },
                    hintLabel: "Copy transcript",
                    hintShortcut: MeetingDetailShortcuts.copy,
                    onHint: { runPrimary(for: meeting) },
                    hintInk: TranscriberTheme.textPrimary,
                    onAsk: { controller.showMeetingChatWindow() },
                    onActions: { togglePanel() },
                    placement: .footer,
                    barHeight: NotesEditorMetrics.actionFooterHeight
                )
            } else {
                TranscriberActionBar(
                    title: "Notes",
                    detail: nil,
                    toast: bar.toast,
                    toastActionLabel: bar.toastActionLabel,
                    onToastAction: { runToastAction() },
                    hintLabel: "Copy notes",
                    hintShortcut: MeetingDetailShortcuts.copy,
                    onHint: { runPrimary(for: meeting) },
                    savedStatus: notesSaveStatus == .saved ? "Saved on this Mac" : "Saving",
                    savedStatusShowsCheck: notesSaveStatus == .saved,
                    hintInk: TranscriberTheme.textPrimary,
                    onAsk: { controller.showMeetingChatWindow() },
                    onActions: { togglePanel() },
                    placement: .footer,
                    barHeight: NotesEditorMetrics.actionFooterHeight
                )
            }
        } else {
            TranscriberActionBar(
                title: bar.title,
                detail: bar.detail,
                toast: bar.toast,
                toastActionLabel: bar.toastActionLabel,
                onToastAction: { runToastAction() },
                primaryLabel: bar.primaryLabel,
                onPrimary: { runPrimary(for: meeting) },
                onAsk: { controller.showMeetingChatWindow() },
                onActions: { togglePanel() },
                placement: .footer,
                barHeight: NotesEditorMetrics.actionFooterHeight
            )
        }
    }

    // MARK: - Context rail data

    private func loadContextRail(for meeting: MeetingRecord) async {
        let names = controller.speakerDisplayNames(meetingID: meeting.id)
        let prints: [SpeakerVoiceprint]
        do {
            prints = try controller.speakerIdentityStore.speakerVoiceprints(meetingID: meeting.id)
        } catch {
            Self.logger.error("speaker_voiceprints_failed meeting=\(meeting.id, privacy: .public) error=\(String(describing: error), privacy: .private)")
            prints = []
        }
        let shownNames = speakerNames?.meetingID == meeting.id ? speakerNames : nil
        let durations: [(name: String, seconds: TimeInterval)] = prints.map { print in
            let resolved = names[print.speakerLabel] ?? shownNames?.displayName(for: print.speakerLabel) ?? print.speakerLabel
            return (name: resolved, seconds: print.speechSeconds)
        }
        var model = ContextRailModel()
        model.people = ContextRailModel.people(from: durations)
        let notes = Self.notesDisplayContent(
            for: meeting, citation: nil,
            speakerNames: shownNames?.names ?? names, showsMyNotes: showsMyNotes
        )
        model.chapters = ContextRailModel.chapters(fromNotes: notes)
        if let folderID = meeting.folderID {
            model.folderTitle = appState.folders.first { $0.id == folderID }?.name
            let siblings = appState.folderBrowserMeetings
                .filter { $0.folderID == folderID && $0.id != meeting.id }
                .sorted { $0.startTime > $1.startTime }
            model.related = ContextRailModel.relatedRows(from: siblings.map {
                (meetingID: $0.id, title: $0.title, startTime: $0.startTime, durationSeconds: $0.durationSeconds)
            })
        } else {
            model.relatedFallback = true
            let related: [RelatedMeeting]
            do {
                related = try await controller.relatedMeetings(meetingID: meeting.id, limit: 2)
            } catch {
                Self.logger.error("related_meetings_failed meeting=\(meeting.id, privacy: .public) error=\(String(describing: error), privacy: .private)")
                related = []
            }
            model.related = ContextRailModel.relatedRows(from: related.map { entry in
                let row = appState.folderBrowserMeetings.first { $0.id == entry.meetingID }
                return (meetingID: entry.meetingID, title: entry.title, startTime: entry.startTime,
                        durationSeconds: row?.durationSeconds ?? 0)
            })
        }
        guard !Task.isCancelled, meeting.id == self.meeting?.id else { return }
        contextRail = model
    }

    private static func elapsedClock(from start: Date, to end: Date) -> String {
        let total = max(Int(end.timeIntervalSince(start)), 0)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// MARK: - 11c. MEETING PAGE PARTS

private struct HeaderPeopleControl: View {
    let links: [TranscriberPersonLink]
    let meetingID: Int64
    let people: [MeetingParticipantDraft]
    @Environment(\.meetingPersonCardRender) private var renderCard
    @State private var anchor = TranscriberMenuAnchorModel()
    @State private var presented = false

    private var countText: String {
        MeetingHeaderText.peopleCount(max(people.count, links.count))
    }

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            if !links.isEmpty {
                TranscriberAvatarStack(links: links, meetingID: meetingID)
            }
            if !people.isEmpty {
                Button { presentFirst() } label: {
                    HStack(spacing: TranscriberTheme.spacing4) {
                        Text(countText)
                            .font(TranscriberTheme.font(size: MeetingPageMetrics.headerCountSize))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                        TranscriberIcon(.caretDown, size: rem(MeetingPageMetrics.metadataIconSize))
                            .foregroundStyle(TranscriberTheme.textTertiary)
                    }
                    .frame(minHeight: TranscriberTheme.controlHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .background(TranscriberMenuAnchorReader(model: anchor, triggerItemID: "meeting-people-\(meetingID)",
                                                  onOpen: presentFirst))
                .help("People in this meeting")
                .accessibilityLabel("\(countText), opens the person card")
            }
        }
        .onChange(of: presented) { _, open in
            if !open { TranscriberMenuPanelHost.shared.close(notify: false) }
        }
        .task(id: "\(renderCard?.personIndex ?? -1)-\(renderCard?.meetingCount ?? -1)-\(links.count)-\(people.count)") {
            guard let renderCard, links.indices.contains(renderCard.personIndex) else { return }
            let chosen = links[renderCard.personIndex]
            let link: TranscriberPersonLink
            if let meetingCount = renderCard.meetingCount {
                let card = chosen.card()
                link = TranscriberPersonLink(person: chosen.person, card: {
                    TranscriberPersonCard(name: card.name, count: meetingCount, last: card.last, folders: card.folders)
                }, open: chosen.open, filter: chosen.filter, rename: chosen.rename)
            } else {
                link = chosen
            }
            for _ in 0..<20 {
                if let window = anchor.window {
                    present(link: link, in: window)
                    return
                }
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    private func presentFirst() {
        guard let link = links.first, let window = anchor.window else { return }
        present(link: link, in: window)
    }

    private func present(link: TranscriberPersonLink, in window: NSWindow) {
        presented = true
        let request = TranscriberMenuPanelRequest(title: link.person.displayName, sections: link.actions,
                                             variant: .list, width: MeetingPageMetrics.personCardWidth,
                                             header: AnyView(link.card()), onClose: { presented = false })
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: anchor.screenFrame), parent: window)
    }
}

private struct MeetingPlayerCard: View {
    let recordingPath: String
    @ObservedObject var playback: MeetingPlaybackModel
    @Environment(\.meetingPlayerRenderPreview) private var preview: MeetingPlayerRenderPreview?

    var body: some View {
        let isPlaying = preview?.isPlaying ?? playback.isPlaying
        let isEnabled = preview != nil || playback.isLoaded
        TranscriberCard(style: .inset, inset: 0) {
            HStack(spacing: TranscriberTheme.spacing12) {
                TranscriberPlayerControls(
                    isPlaying: isPlaying,
                    isEnabled: isEnabled,
                    onTogglePlayback: { playback.toggle() },
                    onSkipBack: { playback.skip(by: -15) },
                    onSkipForward: { playback.skip(by: 15) }
                )
                MeetingRecordingPlayerView(recordingPath: recordingPath, playback: playback,
                                           showsChrome: false, showsControls: false)
            }
            .padding(.horizontal, rem(MeetingPageMetrics.playerCardPadding))
            .frame(height: rem(MeetingPageMetrics.playerCardHeight))
        }
    }
}

private struct ObservedContextRail: View {
    let model: ContextRailModel
    @ObservedObject var playback: MeetingPlaybackModel
    let onSeekChapter: (ContextRailModel.Chapter) -> Void
    let onOpenRelated: (ContextRailModel.Related) -> Void
    let onOpenFolder: (() -> Void)?

    var body: some View {
        TranscriberContextRail(
            model: model,
            activeChapterID: ContextRailModel.activeChapterID(in: model.chapters, at: playback.currentTime),
            onSeekChapter: onSeekChapter,
            onOpenRelated: onOpenRelated,
            onOpenFolder: onOpenFolder
        )
    }
}

private struct LiveRecordingTranscriptPane: View {
    let appState: AppState
    let transcriptPrefix: String
    let speakerNames: MeetingSpeakerNamesModel?

    private var combinedTranscript: String {
        MeetingResumePolicy.combinedResumeTranscript(prior: transcriptPrefix, new: appState.liveMeetingTranscript)
    }

    var body: some View {
        let turns = TranscriptTurns.turns(from: combinedTranscript)
        let partialOthers = appState.liveMeetingPartialOthers.trimmingCharacters(in: .whitespacesAndNewlines)
        let partialYou = appState.liveMeetingPartialYou.trimmingCharacters(in: .whitespacesAndNewlines)
        VStack(alignment: .leading, spacing: 0) {
            TranscriberPaneHeader(
                title: "Live transcript",
                leading: {
                    TranscriberIcon(.waveform, size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                },
                accessory: {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        Circle()
                            .fill(TranscriberTheme.recording)
                            .frame(width: rem(MeetingPageMetrics.recordingDotSize),
                                   height: rem(MeetingPageMetrics.recordingDotSize))
                            .accessibilityHidden(true)
                        Text("Live")
                            .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .semibold))
                            .foregroundStyle(TranscriberTheme.destructiveText)
                        Rectangle()
                            .fill(TranscriberTheme.surfaceBorder)
                            .frame(width: TranscriberTheme.hairline, height: rem(MeetingPageMetrics.liveDividerHeight))
                            .accessibilityHidden(true)
                        Text("Following live")
                            .font(TranscriberTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
            )
            .padding(.horizontal, rem(MeetingPageMetrics.paneHeaderHorizontalPadding))
            .frame(height: rem(MeetingPageMetrics.paneHeaderHeight))
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(TranscriberTheme.listHairline)
                    .frame(height: TranscriberTheme.hairline)
                    .allowsHitTesting(false)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: rem(TranscriberTheme.spacing16)) {
                    ForEach(Array(turns.enumerated()), id: \.element.id) { _, turn in
                        TranscriberTranscriptTurn(
                            time: turn.timestamp,
                            speaker: resolvedSpeaker(turn.speaker),
                            text: turn.text,
                            avatarName: resolvedSpeaker(turn.speaker),
                            layout: .live
                        )
                    }
                    if !partialOthers.isEmpty {
                        TranscriberTranscriptTurn(time: nil, speaker: "Others", text: partialOthers,
                                             layout: .live, isPartial: true)
                    }
                    if !partialYou.isEmpty {
                        TranscriberTranscriptTurn(time: nil, speaker: "You", text: partialYou,
                                             layout: .live, isPartial: true)
                    }
                }
                .padding(.horizontal, rem(MeetingPageMetrics.paneHeaderHorizontalPadding))
                .padding(.vertical, rem(TranscriberTheme.spacing16))
            }
        }
        .background(TranscriberTheme.backgroundBase)
    }

    private func resolvedSpeaker(_ label: String?) -> String {
        guard let label else { return MeetingSpeakerChip.unknownSpeaker }
        if let name = speakerNames?.displayName(for: label), name != label { return name }
        return label
    }
}

// MARK: - 13. MARQUEE TITLE TEXT FIELD
struct MarqueeTitleTextField: View {
    @Binding var text: String
    // A point size for TranscriberTheme.font(size:), which applies the zoom itself.
    var titleSize: CGFloat = 30
    var titleWeight: Font.Weight = .bold
    var titleTracking: CGFloat = 0
    let onSubmit: () -> Void
    let onTextChange: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false
    @State private var contentWidth: CGFloat = 0
    @State private var containerWidth: CGFloat = 0
    @State private var marqueeOffset: CGFloat = 0
    @State private var marqueeRunID = UUID()
    @FocusState private var isTitleFocused: Bool

    private var titleFont: Font { TranscriberTheme.font(size: titleSize, weight: titleWeight) }

    var body: some View {
        // AppKit clips the custom font in the unfocused field cell, while its
        // focused editor renders correctly. Use SwiftUI text for presentation
        // and keep the native field mounted for focus, selection, and undo.
        TextField("Meeting Title", text: $text)
            .font(titleFont)
            .tracking(titleTracking)
            .foregroundStyle(isTitleFocused ? TranscriberTheme.textPrimary : Color.clear)
            .textFieldStyle(.plain)
            .lineLimit(1)
            .fixedSize(horizontal: false, vertical: true)
            .focused($isTitleFocused)
            .onSubmit(onSubmit)
            .onChange(of: text) { _, _ in
                onTextChange()
                restartMarqueeIfNeeded()
            }
            .onChange(of: isTitleFocused) { _, _ in
                restartMarqueeIfNeeded()
            }
            .padding(.vertical, TranscriberTheme.spacing4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .leading) {
                Text(text.isEmpty ? "Meeting Title" : text)
                    .font(titleFont)
                    .tracking(titleTracking)
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .fixedSize(horizontal: shouldShowMarquee, vertical: true)
                    .offset(x: marqueeOffset)
                    .opacity(isTitleFocused ? 0 : 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .clipped()
        .contentShape(Rectangle())
        .background(
            GeometryReader { proxy in
                Color.clear.preference(key: TitleContainerWidthPreferenceKey.self, value: proxy.size.width)
            }
        )
        .overlay(
            Text(text.isEmpty ? "Meeting Title" : text)
                .font(titleFont)
                .fontWeight(titleWeight)
                .tracking(titleTracking)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .hidden()
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: TitleContentWidthPreferenceKey.self, value: proxy.size.width)
                    }
                )
                .allowsHitTesting(false)
        )
        .onTapGesture {
            isTitleFocused = true
        }
        .onPreferenceChange(TitleContainerWidthPreferenceKey.self) { width in
            guard abs(containerWidth - width) > 0.5 else { return }
            containerWidth = width
            restartMarqueeIfNeeded()
        }
        .onPreferenceChange(TitleContentWidthPreferenceKey.self) { width in
            guard abs(contentWidth - width) > 0.5 else { return }
            contentWidth = width
            restartMarqueeIfNeeded()
        }
        .onHover { hovering in
            isHovering = hovering
            restartMarqueeIfNeeded()
        }
        .onChange(of: reduceMotion) { _, _ in
            restartMarqueeIfNeeded()
        }
    }

    private var overflowDistance: CGFloat {
        max(contentWidth - containerWidth, 0)
    }

    /// Reduce Motion keeps the truncated, editable title instead of scrolling it.
    private var shouldShowMarquee: Bool {
        !reduceMotion && containerWidth > 0 && isHovering && !isTitleFocused && overflowDistance > rem(24)
    }

    private func restartMarqueeIfNeeded() {
        guard shouldShowMarquee else {
            if marqueeOffset != 0 {
                let runID = UUID()
                marqueeRunID = runID
                withAnimation(TranscriberMotion.animation(.easeOut(duration: 0.18), reduceMotion: reduceMotion)) {
                    marqueeOffset = 0
                }
            }
            return
        }

        let runID = UUID()
        marqueeRunID = runID

        marqueeOffset = 0
        let distance = overflowDistance + rem(28)
        // 42 is a scroll speed in points per second, not a length; the 3 to 12 second clamp bounds it at any zoom.
        let duration = min(max(Double(distance) / 42.0, 3.0), 12.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            guard marqueeRunID == runID, shouldShowMarquee else { return }
            withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) {
                marqueeOffset = -distance
            }
        }
    }
}

// MARK: - 14. TITLE CONTAINER WIDTH PREFERENCE KEY
private struct TitleContainerWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

// MARK: - 15. TITLE CONTENT WIDTH PREFERENCE KEY
private struct TitleContentWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

// MARK: - 16. TRANSCRIPT CHAT MESSAGE
struct TranscriptChatMessage: Identifiable, Equatable {
    let id: Int
    let timestamp: String?
    let speaker: String?
    let text: String
    /// The ordinal of the stored line this message was read from, when one line can give
    /// several turns; nil when the message is the line itself.
    var sourceLine: Int? = nil

    var isUser: Bool {
        speaker?.localizedCaseInsensitiveCompare("You") == .orderedSame
    }

    static func messages(from transcript: String, startingAt firstID: Int = 0) -> [TranscriptChatMessage] {
        let normalized = transcript.replacingOccurrences(of: "\r\n", with: "\n")
        let rawLines = normalized
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)

        var messages: [TranscriptChatMessage] = []
        for rawLine in rawLines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            let parsed = parseLine(line, id: firstID + messages.count)
            messages.append(parsed)
        }

        return messages
    }

    private static func parseLine(_ line: String, id: Int) -> TranscriptChatMessage {
        if line.hasPrefix("["),
           let timestampEnd = line.firstIndex(of: "]") {
            let timestamp = String(line[line.index(after: line.startIndex)..<timestampEnd])
            let remainderStart = line.index(after: timestampEnd)
            let remainder = line[remainderStart...]
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let speakerText = splitSpeakerAndText(remainder)
            return TranscriptChatMessage(
                id: id,
                timestamp: timestamp.isEmpty ? nil : timestamp,
                speaker: speakerText.speaker,
                text: speakerText.text
            )
        }

        let speakerText = splitSpeakerAndText(line)
        return TranscriptChatMessage(
            id: id,
            timestamp: nil,
            speaker: speakerText.speaker,
            text: speakerText.text
        )
    }

    private static func splitSpeakerAndText(_ text: String) -> (speaker: String?, text: String) {
        guard let separator = text.firstIndex(of: ":") else {
            return (nil, text)
        }

        let candidate = text[..<separator].trimmingCharacters(in: .whitespacesAndNewlines)
        guard isLikelySpeakerLabel(candidate) else {
            return (nil, text)
        }

        let bodyStart = text.index(after: separator)
        let body = text[bodyStart...].trimmingCharacters(in: .whitespacesAndNewlines)
        return (candidate, body.isEmpty ? text : body)
    }

    static func isLikelySpeakerLabel(_ label: String) -> Bool {
        guard !label.isEmpty, label.count <= 32 else { return false }
        if label.localizedCaseInsensitiveCompare("You") == .orderedSame { return true }
        if label.localizedCaseInsensitiveCompare("Others") == .orderedSame { return true }
        if label.localizedCaseInsensitiveCompare("Multiple speakers") == .orderedSame { return true }
        if label.localizedCaseInsensitiveCompare("Unknown speaker") == .orderedSame { return true }
        if label.range(of: #"^Speaker\s+\d+$"#, options: [.regularExpression, .caseInsensitive]) != nil {
            return true
        }
        // In-room speakers from microphone diarization; unnumbered when not attributable.
        if label.range(of: #"^Local speaker(\s+\d+)?$"#, options: [.regularExpression, .caseInsensitive]) != nil {
            return true
        }
        return false
    }
}

extension TranscriptChatMessage {
    /// The first line of a transcript always opens a turn, and after that a turn
    /// opens only when the speaker changes, so a run of lines from one speaker
    /// carries a single header instead of repeating it line by line.
    static func startsSpeakerTurn(at index: Int, in messages: [TranscriptChatMessage]) -> Bool {
        guard index > 0, index < messages.count else { return index == 0 }
        return messages[index].speaker != messages[index - 1].speaker
    }
}

// MARK: - TRANSCRIPT FIND
/// The counting, filtering and stepping rules behind the find bar, kept free of
/// view state so they can be checked without a rendered transcript.
enum TranscriptFind {
    /// Where Command F should send the reader when a meeting may or may not be open.
    enum CommandFTarget: Equatable {
        case transcriptFind
        case globalSearch
    }

    /// Whether an open meeting has a find field that can answer Command F.
    static func offersFind(status: MeetingStatus, transcript: String) -> Bool {
        // A meeting being processed shows a waiting state where the find field would be.
        status != .recording && status != .processing && !transcript.isEmpty
    }

    static func commandFTarget(meetingOpen: Bool, shift: Bool) -> CommandFTarget {
        // Shift makes the shortcut mean the window-wide search no matter where the reader is.
        if shift { return .globalSearch }
        return meetingOpen ? .transcriptFind : .globalSearch
    }

    static func visibleMessages(_ messages: [TranscriptChatMessage], speaker: String?) -> [TranscriptChatMessage] {
        guard let speaker else { return messages }
        return messages.filter { $0.speaker == speaker }
    }

    /// Speakers are listed in the order they first talk, so the menu mirrors the transcript.
    static func speakers(in messages: [TranscriptChatMessage]) -> [String] {
        var seen = Set<String>()
        var ordered: [String] = []
        for message in messages {
            guard let speaker = message.speaker, seen.insert(speaker).inserted else { continue }
            ordered.append(speaker)
        }
        return ordered
    }

    static func matchIDs(in messages: [TranscriptChatMessage], query: String, speaker: String?) -> [Int] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return messages
            .filter { message in
                guard speaker == nil || message.speaker == speaker else { return false }
                return message.text.range(of: trimmed, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }
            .map(\.id)
    }

    /// One step through the matches in either direction, wrapping at both ends.
    /// A reader who has not stepped yet starts at the first match going forward and
    /// at the last one going backward, which is what the arrow beside the counter promises.
    static func step(from index: Int?, count: Int, forward: Bool) -> Int? {
        guard count > 0 else { return nil }
        guard let index else { return forward ? 0 : count - 1 }
        let next = forward ? index + 1 : index - 1
        if next < 0 { return count - 1 }
        if next >= count { return 0 }
        return next
    }

    static func counterLabel(index: Int?, count: Int) -> String {
        guard count > 0 else { return "No matches" }
        return "\((index ?? 0) + 1) of \(count)"
    }
}

// MARK: - 18. MEETING TRANSCRIPT VIEW

/// Places a transcript line inside the saved recording. A line stamped `mm:ss` is already a
/// meeting-relative offset. A line stamped with a clock time such as `HH:mm:ss` sits at the
/// distance between two clocks on the meeting's day.
enum TranscriptPlayback {
    /// Seconds into the recording for a transcript time, or nil when it cannot be placed.
    static func offset(
        lineTime: String,
        meetingStart: Date,
        recordingDuration: TimeInterval,
        calendar: Calendar
    ) -> TimeInterval? {
        guard let lineSecond = secondOfDay(lineTime) else { return nil }
        let start = calendar.dateComponents([.hour, .minute, .second], from: meetingStart)
        let startSecond = (start.hour ?? 0) * 3600 + (start.minute ?? 0) * 60 + (start.second ?? 0)
        var delta = TimeInterval(lineSecond - startSecond)
        // A line stamped earlier in the day belongs to the previous evening, which only a
        // meeting that ran across midnight can produce.
        if delta < 0 { delta += 86_400 }
        guard delta >= 0, delta <= recordingDuration else { return nil }
        return delta
    }

    /// Seconds for a meeting-relative `mm:ss` timestamp such as `08:24`, or nil when the text
    /// is not one. A clock time with hours keeps the clock arithmetic instead.
    static func relativeOffset(_ text: String) -> TimeInterval? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        var values: [Int] = []
        for part in parts {
            guard part.count <= 2, part.allSatisfy(\.isNumber), let value = Int(part) else { return nil }
            values.append(value)
        }
        guard values[1] < 60 else { return nil }
        return TimeInterval(values[0] * 60 + values[1])
    }

    /// The message id being spoken at a playback time: the last line whose offset is at or before it.
    static func activeLineID(at time: TimeInterval, lines: [(id: Int, offset: TimeInterval)]) -> Int? {
        lines.last { $0.offset <= time }?.id
    }

    /// Seconds since midnight for an `HH:mm:ss` clock time, or nil when the text is not one.
    private static func secondOfDay(_ text: String) -> Int? {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        var values: [Int] = []
        for part in parts {
            // Only bare digits are a clock field, which keeps a sign or a stray unit out.
            guard part.count <= 2, part.allSatisfy(\.isNumber), let value = Int(part) else { return nil }
            values.append(value)
        }
        guard values[0] < 24, values[1] < 60, values[2] < 60 else { return nil }
        return values[0] * 3600 + values[1] * 60 + values[2]
    }
}

private struct MeetingTranscriptView: View {
    let transcript: String
    var citationRange: NSRange? = nil
    var speakerNames: MeetingSpeakerNamesModel?
    // The words a search opened the meeting with, shown in the find bar so the reader
    // can step through the rest of the matches.
    var presetFindQuery: String?
    var findFocusRequest: Int = 0
    /// The recording's transport, shared with the player in the header above, and where the
    /// meeting started, which turns a clock line into a place in that recording.
    var playback: MeetingPlaybackModel? = nil
    var meetingStart: Date? = nil
    /// A source time a decision, chapter or note time link asked the transcript to reveal.
    var seekRequest: TranscriptSeekRequest? = nil
    /// The narrow page wraps the find controls onto a second row so nothing clips.
    var wrapsFindControls = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.meetingPlayerRenderPreview) private var playerPreview
    @Environment(\.meetingTranscriptRenderFind) private var renderFind
    @State private var messages: [TranscriptChatMessage]
    @State private var lineOffsets: [Int: TimeInterval] = [:]
    @State private var findQuery = ""
    @State private var findSpeaker: String?
    @State private var findIndex: Int?
    @State private var pendingRenderFindIndex: Int?
    @State private var following = TranscriptFollowingState()
    @State private var activeTurnID: Int?
    @State private var programmaticScrollUntil: Date = .distantPast
    @FocusState private var findFocused: Bool

    init(
        transcript: String,
        citationRange: NSRange? = nil,
        speakerNames: MeetingSpeakerNamesModel? = nil,
        presetFindQuery: String? = nil,
        findFocusRequest: Int = 0,
        playback: MeetingPlaybackModel? = nil,
        meetingStart: Date? = nil,
        seekRequest: TranscriptSeekRequest? = nil,
        wrapsFindControls: Bool = false
    ) {
        self.transcript = transcript
        self.citationRange = citationRange
        self.speakerNames = speakerNames
        self.presetFindQuery = presetFindQuery
        self.findFocusRequest = findFocusRequest
        self.playback = playback
        self.meetingStart = meetingStart
        self.seekRequest = seekRequest
        self.wrapsFindControls = wrapsFindControls
        let parsed = TranscriptTurns.cachedTurns(from: transcript)
        _messages = State(initialValue: parsed)
        _lineOffsets = State(initialValue: Self.lineOffsets(in: parsed, meetingStart: meetingStart))
    }

    var body: some View {
        ScrollViewReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                if !messages.isEmpty {
                    findBar(proxy: proxy)
                }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if messages.isEmpty {
                            Text("No transcript available")
                                .font(TranscriberTheme.body())
                                .foregroundStyle(TranscriberTheme.textTertiary)
                                .frame(maxWidth: TranscriberTheme.readingWidth, alignment: .leading)
                                .padding(TranscriberTheme.spacing24)
                        } else {
                            let shownMessages = TranscriptFind.visibleMessages(messages, speaker: findSpeaker)
                            let cited = citedMessageID
                            let active = effectiveActiveTurnID
                            ForEach(shownMessages) { message in
                                transcriptTurn(message, cited: cited, active: active)
                                    .id(message.id)
                            }
                        }
                    }
                    .padding(.vertical, rem(TranscriberTheme.spacing8))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(TranscriptScrollObserver { _ in
                    handleScrollOffset()
                })
                .overlay(alignment: .topLeading) {
                    if let playback, playerPreview == nil {
                        TranscriptPlaybackObserver(playback: playback, lines: playbackLines) { id, playing in
                            handleActiveTurn(id, playing: playing, proxy: proxy)
                        }
                        .frame(width: 0, height: 0)
                    }
                }
                .onAppear {
                    if let id = citedMessageID {
                        markProgrammaticScroll()
                        proxy.scrollTo(id, anchor: .center)
                    }
                    if let renderFind, findQuery.isEmpty {
                        pendingRenderFindIndex = renderFind.matchIndex
                        findQuery = renderFind.query
                    } else {
                        applyPresetFindQuery(proxy: proxy)
                    }
                }
                .onChange(of: citationRange) { _, _ in
                    if let id = citedMessageID {
                        markProgrammaticScroll()
                        proxy.scrollTo(id, anchor: .center)
                    }
                }
                .onChange(of: presetFindQuery) { _, _ in applyPresetFindQuery(proxy: proxy) }
                .onChange(of: transcript) { _, newTranscript in
                    let parsed = TranscriptTurns.cachedTurns(from: newTranscript)
                    messages = parsed
                    lineOffsets = Self.lineOffsets(in: parsed, meetingStart: meetingStart)
                }
                .onChange(of: meetingStart) { _, newStart in
                    lineOffsets = Self.lineOffsets(in: messages, meetingStart: newStart)
                }
                .onChange(of: seekRequest?.serial) { _, _ in
                    applySeekRequest(proxy: proxy)
                }
            }
            .onChange(of: findFocusRequest) { _, _ in findFocused = true }
            // A new query or a narrower speaker list renumbers the matches, so the old
            // position no longer names the same line. A render-only preset supplies the step
            // that belongs to its own query as the query lands.
            .onChange(of: findQuery) { _, _ in
                if let pending = pendingRenderFindIndex {
                    findIndex = pending
                    pendingRenderFindIndex = nil
                } else {
                    findIndex = nil
                }
            }
            .onChange(of: findSpeaker) { _, _ in findIndex = nil }
        }
    }

    // MARK: - Turns

    private var highlightTerms: [String] {
        TranscriberSearchHighlightLogic.terms(in: findQuery)
    }

    @ViewBuilder
    private func transcriptTurn(_ message: TranscriptChatMessage, cited: Int?, active: Int?) -> some View {
        let speakerTitle = MeetingSpeakerChip.title(label: message.speaker, model: speakerNames)
        let offset = lineOffsets[message.id]
        let timeAction: (() -> Void)? = {
            guard let playback, let offset else { return nil }
            if playerPreview == nil, playback.duration > 0, offset > playback.duration { return nil }
            return {
                markProgrammaticScroll()
                playback.seek(toTime: offset)
                if !playback.isPlaying { playback.toggle() }
            }
        }()
        let timeControl = message.timestamp.map { time in
            AnyView(
                TranscriberTimeLink(time: time, verb: .play, isActive: message.id == active,
                               showsGlyph: timeAction != nil, action: timeAction)
            )
        }
        let turn = TranscriberTranscriptTurn(
            time: message.timestamp,
            speaker: speakerTitle,
            text: message.text,
            avatarName: speakerTitle,
            layout: .gutter,
            highlightTerms: highlightTerms,
            isActive: message.id == active,
            isCited: message.id == cited,
            timeVerb: .play,
            timeAction: timeAction,
            timeLink: timeControl
        )
        let title = message.timestamp.map { "\(speakerTitle) \($0)" } ?? speakerTitle
        return turn.transcriberItemContextMenu(
            itemID: "transcript-bubble-\(message.id)",
            title: title,
            sections: [TranscriberActionSection(id: "bubble", title: title, actions: [
                TranscriberAction(id: "copy", title: "Copy", symbol: "doc.on.doc") {
                    let trimmed = message.text.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(trimmed, forType: .string)
                },
            ])]
        )
    }

    private var effectiveActiveTurnID: Int? {
        guard let preview = playerPreview else { return activeTurnID }
        guard preview.isPlaying else { return nil }
        return TranscriptPlayback.activeLineID(at: preview.currentTime, lines: playbackLines)
    }

    private var playbackLines: [(id: Int, offset: TimeInterval)] {
        messages.compactMap { message in lineOffsets[message.id].map { (id: message.id, offset: $0) } }
    }

    // MARK: - Find bar

    @ViewBuilder
    private func findBar(proxy: ScrollViewProxy) -> some View {
        if wrapsFindControls {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                HStack(spacing: TranscriberTheme.spacing8) {
                    findField(proxy: proxy)
                    findCounter
                    findStepButtons(proxy: proxy)
                }
                HStack(spacing: TranscriberTheme.spacing8) {
                    speakerFilter
                    Spacer(minLength: 0)
                    followingIndicator(proxy: proxy)
                }
            }
            .padding(.horizontal, rem(MeetingPageMetrics.transcriptRowPadding))
            .padding(.vertical, TranscriberTheme.spacing8)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: TranscriberTheme.spacing8) {
                findField(proxy: proxy)
                findCounter
                findStepButtons(proxy: proxy)
                speakerFilter
                Spacer(minLength: 0)
                followingIndicator(proxy: proxy)
            }
            .padding(.horizontal, rem(MeetingPageMetrics.transcriptRowPadding))
            .frame(minHeight: rem(MeetingPageMetrics.transcriptFindBarHeight))
        }
    }

    private func findField(proxy: ScrollViewProxy) -> some View {
        TranscriberSearchField(
            "Find in transcript",
            text: $findQuery,
            isFocused: $findFocused,
            accessibilityLabel: "Find in transcript",
            accessibilityIdentifier: "meeting.transcript.find",
            onSubmit: { step(forward: true, proxy: proxy) }
        )
        .padding(.horizontal, TranscriberTheme.spacing8)
        .frame(width: rem(MeetingPageMetrics.transcriptSearchFieldWidth),
               height: rem(MeetingPageMetrics.transcriptSearchFieldHeight))
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var findCounter: some View {
        if !findQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text(TranscriberMatchCount.findPosition(findIndex, count: matchIDs.count))
                .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
        }
    }

    private func findStepButtons(proxy: ScrollViewProxy) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            Button {
                step(forward: false, proxy: proxy)
            } label: {
                TranscriberIcon(.caretUp, size: TranscriberTheme.glyphMedium)
                    .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize),
                           height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .help("Previous match")
            .accessibilityLabel("Previous match")
            .disabled(matchIDs.isEmpty)

            Button {
                step(forward: true, proxy: proxy)
            } label: {
                TranscriberIcon(.caretDown, size: TranscriberTheme.glyphMedium)
                    .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize),
                           height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .help("Next match")
            .accessibilityLabel("Next match")
            .disabled(matchIDs.isEmpty)
        }
    }

    private var speakerFilter: some View {
        TranscriberMenuTrigger(
            itemID: "transcript.find.speaker",
            title: "Speaker",
            sections: [TranscriberActionSection(id: "find-speaker", actions:
                [TranscriberAction(id: "speaker-all", title: "All speakers", symbol: "person.2",
                              mark: findSpeaker == nil ? .on : .off) { findSpeaker = nil }]
                + TranscriptFind.speakers(in: messages).map { speaker in
                    TranscriberAction(id: "speaker-\(speaker)",
                                 title: speakerNames?.displayName(for: speaker) ?? speaker,
                                 symbol: "person", mark: findSpeaker == speaker ? .on : .off) {
                        findSpeaker = speaker
                    }
                }, kind: .radio)],
            keepsSectionTitles: true,
            variant: .list
        ) {
            HStack(spacing: TranscriberTheme.spacing4) {
                Text(findSpeaker.map { speakerNames?.displayName(for: $0) ?? $0 } ?? "All speakers")
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                    .foregroundStyle(TranscriberTheme.textSecondary)
                TranscriberIcon(.caretDown, size: rem(MeetingPageMetrics.metadataIconSize))
                    .foregroundStyle(TranscriberTheme.textTertiary)
            }
            .padding(.horizontal, TranscriberTheme.spacing8)
            .frame(height: TranscriberTheme.controlHeight)
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        }
        .fixedSize()
    }

    @ViewBuilder
    private func followingIndicator(proxy: ScrollViewProxy) -> some View {
        if playback != nil {
            if following.isSuspended {
                Button {
                    following.resume()
                    if let id = activeTurnID { scroll(to: id, proxy: proxy, force: true) }
                } label: {
                    HStack(spacing: TranscriberTheme.spacing4) {
                        TranscriberIcon(.waveform, size: TranscriberTheme.glyphSmall)
                        Text(TranscriptFollowingState.resumeLabel)
                            .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                    }
                    .foregroundStyle(TranscriberTheme.accentText)
                    .frame(minHeight: TranscriberTheme.controlHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.transcriber(.quiet))
                .help("Resume following the transcript")
                .accessibilityLabel(TranscriptFollowingState.resumeLabel)
            } else {
                HStack(spacing: TranscriberTheme.spacing4) {
                    TranscriberIcon(.waveform, size: TranscriberTheme.glyphSmall)
                    Text(TranscriptFollowingState.followingLabel)
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
                .accessibilityElement(children: .combine)
            }
        }
    }

    // MARK: - Matching, stepping and following

    private var matchIDs: [Int] {
        TranscriptFind.matchIDs(in: messages, query: findQuery, speaker: findSpeaker)
    }

    /// Offsets are read once per transcript, because parsing a clock time for every line on
    /// every render would run at the playback clock's own rate.
    private static func lineOffsets(in messages: [TranscriptChatMessage], meetingStart: Date?) -> [Int: TimeInterval] {
        var offsets: [Int: TimeInterval] = [:]
        offsets.reserveCapacity(messages.count)
        for message in messages {
            guard let timestamp = message.timestamp else { continue }
            if let relative = TranscriptPlayback.relativeOffset(timestamp) {
                offsets[message.id] = relative
                continue
            }
            guard let meetingStart,
                  let offset = TranscriptPlayback.offset(
                      lineTime: timestamp,
                      meetingStart: meetingStart,
                      recordingDuration: .infinity,
                      calendar: .current
                  ) else { continue }
            offsets[message.id] = offset
        }
        return offsets
    }

    private func step(forward: Bool, proxy: ScrollViewProxy) {
        let ids = matchIDs
        guard let next = TranscriptFind.step(from: findIndex, count: ids.count, forward: forward) else {
            findIndex = nil
            return
        }
        findIndex = next
        scroll(to: ids[next], proxy: proxy, force: true)
    }

    private func scroll(to id: Int, proxy: ScrollViewProxy, force: Bool = false) {
        guard force || following.isFollowing else { return }
        markProgrammaticScroll()
        if TranscriptFollowingState.scrollMode(reduceMotion: reduceMotion) == .animated {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(id, anchor: .center)
            }
        } else {
            proxy.scrollTo(id, anchor: .center)
        }
    }

    private func markProgrammaticScroll() {
        programmaticScrollUntil = Date().addingTimeInterval(0.35)
    }

    private func handleScrollOffset() {
        guard Date() >= programmaticScrollUntil else { return }
        guard playback?.isPlaying == true else { return }
        if following.isFollowing { following.manualScroll() }
    }

    private func handleActiveTurn(_ id: Int?, playing: Bool, proxy: ScrollViewProxy) {
        guard activeTurnID != id else { return }
        activeTurnID = id
        guard following.followsActiveTurn(isPlaying: playing), let id else { return }
        scroll(to: id, proxy: proxy)
    }

    /// A preset query lands on its first match instead of leaving the reader at the top,
    /// and a cleared preset takes its words out of the bar so the next meeting starts empty.
    private func applyPresetFindQuery(proxy: ScrollViewProxy) {
        guard let presetFindQuery else {
            findQuery = ""
            findIndex = nil
            return
        }
        findQuery = presetFindQuery
        step(forward: true, proxy: proxy)
    }

    private func applySeekRequest(proxy: ScrollViewProxy) {
        guard let request = seekRequest else { return }
        let lines = playbackLines
        let target = lines.last { $0.offset <= request.seconds }?.id ?? lines.first?.id
        if let target {
            scroll(to: target, proxy: proxy, force: true)
        }
    }

    /// A citation names a stored line, and the first turn read from that line carries it.
    private var citedMessageID: Int? {
        guard let range = citationRange,
              let line = MeetingChatDocumentTarget.transcriptMessageID(in: transcript, range: range)
        else { return nil }
        return TranscriptTurns.turnID(forLine: line, in: messages)
    }
}

// MARK: - 19. TRANSCRIPT PLAYBACK AND SCROLL OBSERVERS

/// Reports the active turn whenever the playback clock or play state changes, so the page's
/// scroll view keeps only the active row id and never rebuilds the list on every tick.
private struct TranscriptPlaybackObserver: View {
    @ObservedObject var playback: MeetingPlaybackModel
    let lines: [(id: Int, offset: TimeInterval)]
    let onChange: (Int?, Bool) -> Void

    var body: some View {
        Color.clear
            .onAppear { report() }
            .onChange(of: playback.currentTime) { _, _ in report() }
            .onChange(of: playback.isPlaying) { _, _ in report() }
    }

    private func report() {
        let active = playback.isPlaying ? TranscriptPlayback.activeLineID(at: playback.currentTime, lines: lines) : nil
        onChange(active, playback.isPlaying)
    }
}

/// Observes the actual clip view of the transcript scroll view, which reports manual scrolling
/// where a SwiftUI geometry preference does not.
private struct TranscriptScrollObserver: NSViewRepresentable {
    var onOffsetChanged: (CGFloat) -> Void

    func makeNSView(context: Context) -> ObserverView { ObserverView() }

    func updateNSView(_ view: ObserverView, context: Context) {
        view.onOffsetChanged = onOffsetChanged
        view.attach()
    }

    final class ObserverView: NSView {
        var onOffsetChanged: ((CGFloat) -> Void)?
        private weak var clip: NSClipView?
        private var observation: NSObjectProtocol?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            attach()
        }

        override func viewDidMoveToSuperview() {
            super.viewDidMoveToSuperview()
            attach()
        }

        func attach() {
            let next = window == nil ? nil : enclosingScrollView?.contentView
            guard next !== clip else { return }
            if let observation { NotificationCenter.default.removeObserver(observation) }
            observation = nil
            clip = next
            guard let next else { return }
            next.postsBoundsChangedNotifications = true
            observation = NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: next, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.report() }
            }
            report()
        }

        private func report() {
            DispatchQueue.main.async { [weak self] in
                guard let self, let clip = self.clip else { return }
                self.onOffsetChanged?(-clip.bounds.minY)
            }
        }

        deinit {
            if let observation { NotificationCenter.default.removeObserver(observation) }
        }
    }
}
