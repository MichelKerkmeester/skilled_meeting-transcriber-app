// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Detail View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AIElementsSwift
import AppKit
import Combine
import SwiftUI
import MuesliCore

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

// MARK: - 4. RECORDING CONTENT MODE
private enum RecordingContentMode: Hashable {
    case notes
    case live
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

// MARK: - 9. LIVE TRANSCRIPT SECTION
// Wrapper views that isolate observation of liveMeetingTranscript.
// Without these, MeetingDetailView.body would observe the property and
// re-evaluate on every chunk (every ~5s), re-rendering the entire detail view.
// Each wrapper is the sole observer — MeetingDetailView passes appState by
// reference and never reads liveMeetingTranscript in its own body.
private struct LiveTranscriptSection: View {
    let appState: AppState
    let transcriptPrefix: String

    var body: some View {
        LiveTranscriptView(
            transcript: MeetingResumePolicy.combinedResumeTranscript(
                prior: transcriptPrefix,
                new: appState.liveMeetingTranscript
            ),
            partialYou: appState.liveMeetingPartialYou,
            partialOthers: appState.liveMeetingPartialOthers
        )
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
    let meeting: MeetingRecord?
    let controller: MuesliController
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
    var extraActions: [MuesliAction] = []
    /// A control the screen around the page draws at the leading edge of the header line.
    var headerLeading: AnyView? = nil
    /// Filters the Meetings browser to one of the header people and returns to the list.
    var onFilterPerson: ((MeetingParticipantDraft) -> Void)? = nil
    @Environment(\.usesCompactQuickNotes) private var usesCompactQuickNotes
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.meetingsListOpenPanelQuery) private var openPanelQuery
    @State private var panel = MuesliActionPanelState()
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
    @State private var showRecordingDetails = false
    @State private var speakerNameChanges = 0
    @State private var hasNotesSelection = false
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
    private var isInProgress: Bool { meeting?.status == .recording || meeting?.status == .processing }
    @State private var isSummarizing = false
    private var isRetranscribing: Bool {
        guard let id = meeting?.id else { return false }
        return appState.meetingRetranscriptions[id]?.isRunning == true
    }
    @State private var isEditingNotes = false
    @State private var isEditingTranscript = false
    @State private var editableTitle: String
    @State private var editableNotes: String
    @State private var editingNotesCitation: MeetingChatCitation?
    @State private var editingNotesSource: MeetingNotesSource?
    @State private var editableTranscript: String
    @State private var editableManualNotes: String
    @State private var loadedMeetingID: Int64?
    @State private var manualNotesSaveStatus: ManualNotesSaveStatus = .saved
    @State private var manualEditorCommand: MarkdownEditorCommand?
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
    @State private var recordingMode: RecordingContentMode = .notes
    @State private var recordingContentWidth: CGFloat = 0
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
    @State private var threadContext: MeetingThreadContext?
    @State private var speakerNames: MeetingSpeakerNamesModel?
    @State private var droppedSpeakerNames: MeetingDroppedSpeakerNamesModel?

    init(
        meeting: MeetingRecord?,
        controller: MuesliController,
        appState: AppState,
        onBack: (() -> Void)? = nil,
        backLabel: String = "Back to Meetings",
        chrome: MeetingsListChrome? = nil,
        extraActions: [MuesliAction] = [],
        headerLeading: AnyView? = nil,
        onFilterPerson: ((MeetingParticipantDraft) -> Void)? = nil
    ) {
        self.meeting = meeting
        self.controller = controller
        self.appState = appState
        self.onBack = onBack
        self.backLabel = backLabel
        self.chrome = chrome
        self.extraActions = extraActions
        self.headerLeading = headerLeading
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
                    .background(MuesliTheme.backgroundBase)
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
                    threadContext = controller.meetingThreadContext(for: meeting.id)
                    if let renderDocumentMode { documentMode = renderDocumentMode }
                }
                .onChange(of: meeting.id) { _, _ in
                    searchHighlight = nil
                    searchFindQuery = nil
                    syncLocalState(with: meeting)
                }
                .onChange(of: meeting.status) { _, _ in
                    syncLocalState(with: meeting)
                }
                .onChange(of: appState.meetingNotesFocusRequest) { _, _ in
                    recordingMode = .notes
                }
                .onChange(of: meeting.manualNotes) { _, _ in
                    syncManualNotesState(with: meeting)
                }
                .onChange(of: showsMyNotes) { _, _ in
                    guard !isEditingNotes else { return }
                    editableNotes = Self.notesContent(for: meeting, citation: citationTarget(for: meeting)?.citation, showsMyNotes: showsMyNotes)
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
                VStack(spacing: MuesliTheme.spacing12) {
                    Text("No meeting selected")
                        .font(MuesliTheme.title3())
                        .foregroundStyle(MuesliTheme.textSecondary)
                    Text("Choose a meeting from the Meetings browser to open it here.")
                        .font(MuesliTheme.callout())
                        .foregroundStyle(MuesliTheme.textTertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(MuesliTheme.backgroundBase)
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

    @ViewBuilder
    private func header(_ meeting: MeetingRecord) -> some View {
        if usesCompactQuickNotes {
            compactQuickNotesHeader(meeting)
            MeetingMediaView(meeting: meeting, controller: controller, appState: appState, showsStartControl: !isInProgress, playback: isInProgress ? nil : playback)
                .padding(.horizontal, rem(20))
        } else {
            slimHeader(meeting)
        }
    }

    private func compactQuickNotesHeader(_ meeting: MeetingRecord) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
                if let onBack {
                    Button(action: onBack) {
                        MuesliIcon(.caretLeft, size: MuesliTheme.glyphSmall)
                            .frame(width: rem(30), height: rem(30))
                    }
                    .buttonStyle(.muesli(.secondary, shape: .circle))
                    .help(backLabel)
                    .accessibilityLabel(backLabel)
                }

                VStack(alignment: .leading, spacing: rem(2)) {
                    MarqueeTitleTextField(
                        text: $editableTitle,
                        // A point size for MuesliTheme.font(size:), which applies the zoom itself.
                        titleSize: 24,
                        onSubmit: {
                            controller.updateMeetingTitle(id: meeting.id, title: editableTitle)
                        },
                        onTextChange: {
                            debounceSaveTitle(meetingID: meeting.id)
                        }
                    )

                    HStack(spacing: rem(6)) {
                        metadataItem(
                            systemImage: "calendar",
                            text: (meeting.source == .granolaImport ? "Created " : "") + MeetingBrowserLogic.formatStartTime(meeting.startTime)
                        )
                        if meeting.source != .granolaImport && !isInProgress {
                            metadataDivider
                            metadataItem(systemImage: "clock", text: formatDuration(meeting.durationSeconds))
                        }
                    }
                    .lineLimit(1)
                }
                .layoutPriority(1)

                if showsManualNotesEditor(for: meeting) {
                    compactRecordingControls(for: meeting)
                } else {
                    compactHeaderActions(for: meeting)
                }
            }

            if isInProgress {
                recordingContextRow(for: meeting)
                detailModePicker(for: meeting)
            } else {
                HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
                    folderPill(for: meeting)
                        .frame(maxWidth: rem(150))
                    if CompactMeetingFormattingPolicy.showsFormattingControls(
                        for: meeting.status,
                        isPreparing: isPreparingThisMeeting(meeting)
                    ) {
                        compactFormattingToolbar
                            .disabled(!canEditManualNotes(for: meeting))
                    } else {
                        MeetingParticipantsView(meetingID: meeting.id, controller: controller)
                            .frame(maxWidth: rem(150))
                    }
                    Spacer(minLength: 0)
                    detailModePicker(for: meeting)
                }
            }

            threadBreadcrumb

            activeMeetingAudioWarningBanner(for: meeting)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, rem(20))
        .padding(.vertical, rem(12))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("meeting.header.compact")
    }

    @ViewBuilder
    private func compactRecordingControls(for meeting: MeetingRecord) -> some View {
        recordingControlGroup(for: meeting)
    }

    private var compactFormattingToolbar: some View {
        HStack(spacing: rem(4)) {
            markdownToolbarButton(systemImage: "textformat.size", label: "Heading") {
                manualEditorCommand = MarkdownEditorCommand(kind: .heading)
            }
            markdownToolbarButton(systemImage: "bold", label: "Bold") {
                manualEditorCommand = MarkdownEditorCommand(kind: .bold)
            }
            markdownToolbarButton(systemImage: "list.bullet", label: "Bullet") {
                manualEditorCommand = MarkdownEditorCommand(kind: .bullet)
            }
            markdownToolbarButton(systemImage: "checklist", label: "Checkbox") {
                manualEditorCommand = MarkdownEditorCommand(kind: .checkbox)
            }
        }
        .padding(rem(2))
        .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .fixedSize()
    }

    private func metadataItem(systemImage: String, text: String) -> some View {
        HStack(spacing: rem(6)) {
            MuesliStoredIcon(symbol: systemImage, size: MuesliTheme.glyphSmall)
            Text(text)
                .font(MuesliTheme.callout())
                .monospacedDigit()
        }
        .foregroundStyle(MuesliTheme.textSecondary)
    }

    private var metadataDivider: some View {
        Text("·")
            .font(MuesliTheme.callout())
            .foregroundStyle(MuesliTheme.textTertiary)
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

    /// Derived rather than stored, because a zoom step moves the threshold without changing this
    /// container's width, and a stored answer would hold the old layout until the window resized.
    private var recordingSideBySide: Bool {
        Self.usesRecordingSideBySide(contentWidth: recordingContentWidth, zoomFactor: rem(1))
    }

    @ViewBuilder
    private func detailModePicker(for meeting: MeetingRecord) -> some View {
        if meeting.status == .recording, showsManualNotesEditor(for: meeting) {
            // Side by side already shows both panes, so there is nothing to switch between.
            if !recordingSideBySide {
                recordingModePicker
            }
        } else if !showsManualNotesEditor(for: meeting) || MeetingDocumentTabsPolicy.showsTabs(status: meeting.status) {
            documentModePicker
        }
    }

    // Both recording layouts draw the same notes view, so the pane keeps its state and behavior
    // whichever way it is laid out.
    @ViewBuilder
    private func recordingNotes(
        for meeting: MeetingRecord,
        persistedNotes: String,
        hasPersistedNotes: Bool,
        isEditable: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            if hasPersistedNotes {
                // A document above the live notes, set off by a hairline rather than a box, its
                // text on the page's 28 point inset.
                MeetingNotesView(markdown: persistedNotes, alignsToPageEdge: !usesCompactQuickNotes)
                    .padding(.horizontal, usesCompactQuickNotes ? 0 : rem(28))
                    .frame(maxWidth: usesCompactQuickNotes ? MuesliTheme.pageMaxWidth : .infinity,
                           maxHeight: .infinity, alignment: .topLeading)
                    .background(MuesliTheme.backgroundBase)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(MuesliTheme.listHairline).frame(height: 1).allowsHitTesting(false)
                    }
            }

            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                MarkdownRichTextEditor(
                    text: $editableManualNotes,
                    command: $manualEditorCommand,
                    shouldFocus: isEditable,
                    isEditable: isEditable,
                    onTextChange: { notes in
                        guard isEditable else { return }
                        saveManualNotes(meetingID: meeting.id, notes: notes)
                    },
                    onSelectionChange: { hasNotesSelection = $0 },
                    horizontalInset: usesCompactQuickNotes ? MarkdownRichTextEditor.defaultHorizontalInset
                        : MarkdownRichTextEditor.horizontalInset(forTextAt: 28)
                )
                .background(MuesliTheme.backgroundBase)
                .frame(maxHeight: hasPersistedNotes ? rem(260) : .infinity)
                .manualNotesEditorChrome(compact: !usesCompactQuickNotes)
                .overlay(alignment: .bottomLeading) {
                    if manualNotesSaveStatus == .saving {
                        Text(manualNotesSaveStatus.label)
                            .font(MuesliTheme.font(.caption)).foregroundStyle(MuesliTheme.textTertiary)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if isEditable {
                        Group {
                            if hasNotesSelection {
                                compactFormattingToolbar
                            } else {
                                MuesliMenuTrigger(itemID: "meeting.notes.format", title: "Format notes",
                                                  sections: [MuesliActionSection(id: "format-notes", actions: [
                                                      MuesliAction(id: "format-heading", title: "Heading", symbol: "textformat") {
                                                          manualEditorCommand = MarkdownEditorCommand(kind: .heading)
                                                      },
                                                      MuesliAction(id: "format-bold", title: "Bold", symbol: "bold",
                                                                   shortcut: MuesliShortcut("b", [.command])) {
                                                          manualEditorCommand = MarkdownEditorCommand(kind: .bold)
                                                      },
                                                      MuesliAction(id: "format-bullet", title: "Bullet", symbol: "list.bullet") {
                                                          manualEditorCommand = MarkdownEditorCommand(kind: .bullet)
                                                      },
                                                      MuesliAction(id: "format-checkbox", title: "Checkbox", symbol: "checkmark.square") {
                                                          manualEditorCommand = MarkdownEditorCommand(kind: .checkbox)
                                                      },
                                                  ])],
                                                  keepsSectionTitles: true, help: "Format notes", variant: .list) {
                                    MuesliTheme.menuLabelSymbol("textformat")
                                }
                                .fixedSize()
                                .accessibilityLabel("Format notes")
                            }
                        }
                        .padding(rem(6))
                        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: rem(8)))
                        .padding(rem(6))
                    }
                }
            }
            .frame(maxWidth: usesCompactQuickNotes ? MuesliTheme.pageMaxWidth : .infinity,
                   maxHeight: hasPersistedNotes ? nil : .infinity, alignment: .topLeading)
        }
    }

    /// The notes editor of a meeting that is not finished: its formatting toolbar and the editor,
    /// editable only while the meeting can still take notes.
    @ViewBuilder
    private func manualNotesPane(for meeting: MeetingRecord) -> some View {
        let isManualNotesEditable = canEditManualNotes(for: meeting)
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            if !usesCompactQuickNotes {
                manualNotesToolbar(for: meeting)
                    .disabled(!isManualNotesEditable)
            }

            MarkdownRichTextEditor(
                text: $editableManualNotes,
                command: $manualEditorCommand,
                shouldFocus: false,
                isEditable: isManualNotesEditable,
                onTextChange: { notes in
                    guard isManualNotesEditable else { return }
                    saveManualNotes(meetingID: meeting.id, notes: notes)
                }
            )
            .frame(maxWidth: MuesliTheme.pageMaxWidth, maxHeight: .infinity, alignment: .topLeading)
            .background(MuesliTheme.backgroundBase)
            .manualNotesEditorChrome(compact: usesCompactQuickNotes)
        }
    }

    /// A meeting being processed keeps the Notes and Transcript tabs of a finished one, on the
    /// same 28 point inset: Notes holds the editor and Transcript a waiting state until the
    /// transcript is saved. The selected tab survives the switch, so it fills in place.
    @ViewBuilder
    private func processingDocument(for meeting: MeetingRecord) -> some View {
        let pane = TranscriptPaneState.resolve(status: meeting.status, retranscription: appState.meetingRetranscriptions[meeting.id])
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            documentTabs(meeting)
            ZStack(alignment: .topLeading) {
                manualNotesPane(for: meeting)
                    .padding(.top, usesCompactQuickNotes ? 0 : rem(10))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .opacity(documentMode == .notes ? 1 : 0)
                    .allowsHitTesting(documentMode == .notes)
                    .accessibilityHidden(documentMode != .notes)
                if case .pending(let title, let detail, let fraction) = pane {
                    TranscriptPendingView(title: title, detail: detail, fraction: fraction)
                        .opacity(documentMode == .transcript ? 1 : 0)
                        .allowsHitTesting(documentMode == .transcript)
                        .accessibilityHidden(documentMode != .transcript)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(.horizontal, usesCompactQuickNotes ? rem(24) : rem(28))
        .padding(.top, usesCompactQuickNotes ? 0 : rem(2))
        .padding(.bottom, rem(24))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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

    private var documentModePicker: some View {
        // Tinted and compact: a view option inside the dense meeting context toolbar.
        MuesliSegmentedControl(
            options: [MeetingDocumentMode.notes, .transcript],
            selection: $documentMode,
            accessibilityLabel: "",
            selectedKind: .tinted,
            size: .compact,
            title: { $0 == .notes ? "Notes" : "Transcript" }
        )
        .disabled(isEditingNotes || isEditingTranscript)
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
            notesSearchTerms = MuesliSearchHighlightLogic.terms(in: target.query)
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

    private var recordingModePicker: some View {
        HStack {
            MuesliSegmentedControl(
                options: [RecordingContentMode.notes, .live],
                selection: $recordingMode,
                accessibilityLabel: "",
                selectedKind: .tinted,
                size: .compact,
                title: { $0 == .notes ? "Notes" : "Live" }
            )
            Spacer()
        }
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

    /// The narrow header's only menu control: the Actions button that opens the Command-K
    /// panel, as the wide header's keys do. Editing keeps its Done button beside it.
    @ViewBuilder
    private func compactHeaderActions(for meeting: MeetingRecord) -> some View {
        HStack(spacing: MuesliTheme.spacing8) {
            if isSummarizing {
                ProgressView()
                    .controlSize(MuesliTheme.controlSize(.small))
                    .help("Summarizing meeting")
            }
            if isEditingNotes || isEditingTranscript {
                editButton(for: meeting)
            } else {
                Button(action: togglePanel) {
                    HStack(spacing: rem(6)) {
                        Text("Actions")
                            .font(MuesliTheme.font(size: 12, weight: .semibold))
                        MuesliShortcutHint(shortcut: MeetingsBottomEdge.actionsShortcut)
                    }
                    .padding(.horizontal, MuesliTheme.spacing12)
                    .frame(minHeight: rem(28))
                }
                .buttonStyle(.muesli(.secondary))
                .help("Actions (\(MeetingsBottomEdge.actionsShortcut.label))")
                .accessibilityLabel("Actions, \(MeetingsBottomEdge.actionsShortcut.label)")
                .accessibilityIdentifier("meeting.actions.button")
            }
        }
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
            isEditingNotes || isEditingTranscript ? "checkmark.circle" : "pencil",
            label: editButtonLabel
        ) {
            toggleEditing(for: meeting)
        }
        .disabled(isRetranscribing && !isEditingNotes && !isEditingTranscript)
    }

    private func toggleEditing(for meeting: MeetingRecord) {
        if isEditingNotes {
            notesSaveTask?.cancel()
            notesSaveTask = nil
            Self.saveNotes(for: meeting, notes: editableNotes, citation: editingNotesCitation, source: editingNotesSource, controller: controller)
            isEditingNotes = false
            editingNotesCitation = nil
            editingNotesSource = nil
        } else if isEditingTranscript {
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
        } else {
            documentMode = .notes
            editingNotesCitation = citationTarget(for: meeting)?.citation
            editingNotesSource = Self.notesSource(for: meeting, citation: editingNotesCitation, showsMyNotes: showsMyNotes)
            editableNotes = Self.notesContent(for: meeting, citation: editingNotesCitation, showsMyNotes: showsMyNotes)
            isEditingNotes = true
        }
    }

    @ViewBuilder
    private func retranscribeAction(for meeting: MeetingRecord, accessibilityIdentifier: String) -> some View {
        if meeting.savedRecordingPath?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false,
           meeting.status != .recording, meeting.status != .noteOnly {
            let models = BackendOption.downloadedMeetingTranscription.sorted {
                $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending
            }
            let sections: [MuesliActionSection] = models.isEmpty
                ? [MuesliActionSection(id: "retranscribe-none", actions: [
                    MuesliAction(id: "retranscribe-download", title: "Download a meeting model in Settings",
                                 symbol: "arrow.down.circle", isEnabled: false),
                ])]
                : [MuesliActionSection(id: "retranscribe-models", actions: models.map { model in
                    MuesliAction(id: "retranscribe-\(model.model)", title: model.label, symbol: "waveform") {
                        pendingRetranscriptionBackend = model
                    }
                })]
            MuesliMenuTrigger(itemID: "meeting.retranscribe." + accessibilityIdentifier,
                              title: "Re-transcribe", sections: sections, keepsSectionTitles: true,
                              help: "Re-transcribe this meeting", variant: .list) {
                Label { Text("Re-transcribe") } icon: { MuesliIcon(.waveform, size: MuesliTheme.glyphMedium) }
            }
            .disabled(!controller.canRetranscribeMeeting(meeting) || isSummarizing || isEditingNotes || isEditingTranscript)
            .accessibilityIdentifier(accessibilityIdentifier)
        }
    }

    @ViewBuilder
    private func recordingRecoveryHeaderAction(for meeting: MeetingRecord) -> some View {
        retranscribeAction(for: meeting, accessibilityIdentifier: "meeting.retranscription.header.models")
            .featureTourTarget(.meetingRetranscription)
    }

    @ViewBuilder
    private func retranscriptionStatus(for meeting: MeetingRecord) -> some View {
        if appState.meetingRetranscriptions[meeting.id] != nil {
            VStack(alignment: .leading, spacing: rem(8)) {
                HStack {
                    if let job = appState.meetingRetranscriptions[meeting.id] {
                        if job.isRunning { ProgressView().controlSize(MuesliTheme.controlSize(.small)) }
                        Text(job.message).font(MuesliTheme.font(.callout))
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
                        Text(job.preview).font(MuesliTheme.font(.callout)).lineLimit(3).foregroundStyle(MuesliTheme.textSecondary)
                    }
                }
                if let warning = appState.meetingRetranscriptions[meeting.id]?.warning {
                    Label { Text(warning) } icon: { MuesliIcon(.warning, size: MuesliTheme.glyphMedium) }
                        .font(MuesliTheme.font(.callout))
                        .foregroundStyle(MuesliTheme.destructiveText)
                        .accessibilityIdentifier("meeting.retranscription.diarizationWarning")
                }
            }
            .padding(.horizontal, usesCompactQuickNotes ? rem(24) : rem(40))
            .padding(.bottom, rem(12))
            .accessibilityIdentifier("meeting.retranscription.status")
        }
    }

    static func showsRecordingRecoveryAction(for meeting: MeetingRecord) -> Bool {
        meeting.status == .failed && meeting.savedRecordingPath?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    static func repairSummary(for result: MeetingTranscriptRepairResult) -> String {
        "Repair transcript: kept \(result.keptMicLines) of \(result.totalMicLines) mic lines, dropped \(result.droppedLines) lines"
    }

    private func recordingStatus(for meeting: MeetingRecord) -> some View {
        HStack(spacing: rem(6)) {
            Circle()
                .fill(appState.isMeetingRecordingPaused ? MuesliTheme.transcribing : MuesliTheme.recording)
                .frame(width: rem(7), height: rem(7))
            if appState.isMeetingRecordingPaused {
                Text("Paused")
            } else if let startedAt = controller.activeMeetingStartedAt {
                Text(startedAt, style: .timer).monospacedDigit()
            } else {
                Text("Recording")
            }
        }
        .font(MuesliTheme.font(size: 12))
        .foregroundStyle(MuesliTheme.textSecondary)
        .accessibilityLabel(appState.isMeetingRecordingPaused ? "Recording paused" : "Recording")
    }

    private func recordingContextRow(for meeting: MeetingRecord) -> some View {
        HStack(spacing: rem(16)) {
            recordingTemplatePicker(for: meeting)
            Button { showRecordingDetails.toggle() } label: {
                HStack(spacing: rem(6)) {
                    Text("Details")
                    MuesliIcon(.caretDown, size: MuesliTheme.glyphSmall)
                }
                .foregroundStyle(MuesliTheme.textSecondary)
                .padding(.horizontal, rem(6))
                .frame(minHeight: rem(28))
                .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
            .popover(isPresented: $showRecordingDetails) {
                VStack(alignment: .leading, spacing: rem(16)) {
                    folderPill(for: meeting)
                    MeetingParticipantsView(meetingID: meeting.id, controller: controller)
                    if meeting.status == .recording, controller.visualMemory.recordingMeetingID != meeting.id {
                        Divider()
                        Button {
                            showRecordingDetails = false
                            controller.startMeetingScreenRecording()
                        } label: {
                            Label { Text("Record Screen…") } icon: { MuesliIcon(.record, size: MuesliTheme.glyphMedium) }
                        }
                        .disabled(controller.visualMemory.isPreparing || controller.visualMemory.isFinalizing
                                  || appState.isMeetingRecordingPaused || isPreparingThisMeeting(meeting))
                    }
                }
                .padding(rem(20))
                .frame(width: rem(280))
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func recordingTemplatePicker(for meeting: MeetingRecord) -> some View {
        if meeting.status == .recording || meeting.status == .processing {
            let template = controller.meetingTemplateSnapshot(for: meeting)
            MuesliMenuTrigger(itemID: "meeting.recording.template", title: "Template: \(template.name)",
                              sections: recordingTemplateSections(for: meeting, appliedTemplate: template),
                              keepsSectionTitles: true, variant: .list) {
                Text("Template: \(template.name)")
                    .font(MuesliTheme.font(size: 13))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .fixedSize(horizontal: false, vertical: true)
            .disabled(meeting.status != .recording || isPreparingThisMeeting(meeting))
            .accessibilityIdentifier("meeting.recording.template")
        }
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

    /// The recording template pull-down: Auto, the built-in templates, the custom templates
    /// the person made, then Manage templates… apart.
    private func recordingTemplateSections(for meeting: MeetingRecord,
                                           appliedTemplate: MeetingTemplateSnapshot) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = [
            MuesliActionSection(id: "template-auto", actions: [
                MuesliAction(id: "template-\(MeetingTemplates.autoID)", title: MeetingTemplates.auto.title,
                             symbol: MeetingTemplates.auto.icon,
                             mark: pendingTemplateID == MeetingTemplates.autoID ? .on : .off) {
                    selectTemplate(MeetingTemplates.autoID, for: meeting)
                },
            ], kind: .radio),
            MuesliActionSection(id: "template-builtin", title: "Built-in templates",
                                actions: controller.builtInMeetingTemplates().map { template in
                MuesliAction(id: "template-\(template.id)", title: template.title, symbol: template.icon,
                             mark: pendingTemplateID == template.id ? .on : .off) {
                    selectTemplate(template.id, for: meeting)
                }
            }, kind: .radio),
        ]
        let custom = controller.customMeetingTemplates()
        if !custom.isEmpty {
            sections.append(MuesliActionSection(id: "template-custom", title: "Your templates", actions: custom.map { template in
                let resolved = MeetingTemplates.customDefinition(from: template)
                return MuesliAction(id: "template-\(template.id)", title: template.name, symbol: resolved.icon,
                                    mark: pendingTemplateID == template.id ? .on : .off) {
                    selectTemplate(template.id, for: meeting)
                }
            }, kind: .radio))
        }
        sections.append(MuesliActionSection(id: "template-manage", actions: [
            MuesliAction(id: "template-manage-row", title: "Manage templates…", symbol: "slider.horizontal.3") {
                controller.showMeetingTemplatesManager()
            },
        ]))
        return sections
    }

    /// The one row above the document that stays: the AI notes and My notes switch when the
    /// meeting has both, and Done while an edit is open. Copy, the template and Regenerate live
    /// in the bar and the action panel.
    @ViewBuilder
    private func contentToolbar(for meeting: MeetingRecord) -> some View {
        let offersSource = documentMode == .notes && Self.offersMyNotesSwitch(for: meeting)
        let isEditing = isEditingNotes || isEditingTranscript
        if offersSource || isEditing {
            HStack(spacing: MuesliTheme.spacing8) {
                if offersSource {
                    MuesliSegmentedControl(
                        options: [false, true],
                        selection: $showsMyNotes,
                        accessibilityLabel: "Notes shown",
                        selectedKind: .tinted,
                        size: .compact,
                        title: { $0 ? "My notes" : "AI notes" }
                    )
                    .disabled(isEditingNotes)
                    .accessibilityIdentifier("meeting.notes.sourceSwitch")
                }
                Spacer()
                if isEditing {
                    HStack(spacing: rem(6)) {
                        editButton(for: meeting)
                        MuesliShortcutHint(shortcut: MeetingDetailShortcuts.edit)
                    }
                }
            }
            .frame(maxWidth: MuesliTheme.pageMaxWidth, alignment: .leading)
        }
    }

    @ViewBuilder
    private func manualNotesToolbar(for meeting: MeetingRecord) -> some View {
        HStack(spacing: MuesliTheme.spacing8) {
            if canEditManualNotes(for: meeting) {
                Text(manualNotesSaveStatus.label)
                    .font(MuesliTheme.font(size: 12, weight: .medium))
                    .foregroundStyle(MuesliTheme.textTertiary)
            }

            Spacer()

            markdownToolbarButton(systemImage: "textformat.size", label: "Heading") {
                manualEditorCommand = MarkdownEditorCommand(kind: .heading)
            }
            markdownToolbarButton(systemImage: "bold", label: "Bold") {
                manualEditorCommand = MarkdownEditorCommand(kind: .bold)
            }
            markdownToolbarButton(systemImage: "list.bullet", label: "Bullet") {
                manualEditorCommand = MarkdownEditorCommand(kind: .bullet)
            }
            markdownToolbarButton(systemImage: "checklist", label: "Checkbox") {
                manualEditorCommand = MarkdownEditorCommand(kind: .checkbox)
            }
        }
        .frame(maxWidth: MuesliTheme.pageMaxWidth, alignment: .leading)
    }

    @ViewBuilder
    private func statusChip(for meeting: MeetingRecord) -> some View {
        let isPreparing = isPreparingThisMeeting(meeting)
        let isPaused = meeting.status == .recording && appState.isMeetingRecordingPaused
        let label = isPreparing ? "Preparing" : isPaused ? "Paused" : meeting.status.displayLabel
        let color = isPreparing || isPaused ? MuesliTheme.transcribing : meeting.status.displayColor
        HStack(spacing: rem(6)) {
            Circle()
                .fill(color)
                .frame(width: rem(7), height: rem(7))
            Text(label)
                .font(MuesliTheme.font(size: 11, weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
        }
        .padding(.horizontal, MuesliTheme.spacing8)
        .padding(.vertical, rem(6))
        .background(MuesliTheme.surfacePrimary)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func recordingControlGroup(for meeting: MeetingRecord) -> some View {
        if meeting.status == .recording {
            if isPreparingThisMeeting(meeting) {
                meetingPreparationControlGroup(for: meeting)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: MuesliTheme.spacing8) {
                        recordingStatus(for: meeting)
                        markMomentButton(for: meeting)
                        pauseResumeRecordingButton
                        stopRecordingButton
                        discardRecordingButton
                    }

                    VStack(alignment: .trailing, spacing: MuesliTheme.spacing8) {
                        recordingStatus(for: meeting)
                        HStack(spacing: MuesliTheme.spacing8) {
                            markMomentButton(for: meeting)
                            pauseResumeRecordingButton
                            stopRecordingButton
                            discardRecordingButton
                        }
                    }
                }
            }
        } else if controller.canDeleteMeeting(meeting), meeting.status == .noteOnly || meeting.status == .failed {
            HStack(spacing: MuesliTheme.spacing8) {
                statusChip(for: meeting)
                deleteButton
            }
        } else {
            statusChip(for: meeting)
        }
    }

    @ViewBuilder
    private func meetingPreparationControlGroup(for meeting: MeetingRecord) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: MuesliTheme.spacing8) {
                statusChip(for: meeting)
                meetingPreparationStatus
                cancelMeetingPreparationButton
            }
            .recordingControlsBackground()

            VStack(alignment: .trailing, spacing: MuesliTheme.spacing8) {
                statusChip(for: meeting)
                HStack(spacing: MuesliTheme.spacing8) {
                    meetingPreparationStatus
                    cancelMeetingPreparationButton
                }
                .recordingControlsBackground()
            }
        }
    }

    @ViewBuilder
    private func markdownToolbarButton(systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            MuesliStoredIcon(symbol: systemImage, size: MuesliTheme.glyphMedium)
                .frame(width: rem(28), height: rem(28))
        }
        .buttonStyle(.muesli(.quiet))
        .help(label)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private func iconButton(_ systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: rem(4)) {
                MuesliStoredIcon(symbol: systemImage, size: MuesliTheme.glyphSmall)
                Text(label)
                    .font(MuesliTheme.font(size: 12, weight: .medium))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(minHeight: rem(28))
        }
        .buttonStyle(.muesli(.secondary))
    }

    private var deleteButton: some View {
        iconButton("trash", label: "Delete") {
            showDeleteConfirmation = true
        }
    }

    private var meetingPreparationStatus: some View {
        HStack(spacing: rem(6)) {
            ProgressView()
                .controlSize(MuesliTheme.controlSize(.small))
                .frame(width: rem(14), height: rem(14))
                .accessibilityLabel("Preparing transcription")
            Text(appState.meetingStartStatus ?? "Meeting transcription will start shortly.")
                .font(MuesliTheme.font(size: 12, weight: .semibold))
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, MuesliTheme.spacing12)
        .padding(.vertical, rem(6))
        .background(MuesliTheme.surfacePrimary)
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        .overlay(
            RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
        )
    }

    private var cancelMeetingPreparationButton: some View {
        iconButton("xmark", label: "Cancel") {
            controller.cancelMeetingPreparation()
        }
        .help("Cancel meeting preparation")
    }

    /// Marks the current moment in the notes with the clock time. Shown only while
    /// the notes editor accepts typing so the caret always has somewhere to land.
    @ViewBuilder
    private func markMomentButton(for meeting: MeetingRecord) -> some View {
        if canEditManualNotes(for: meeting) {
            Button {
                manualEditorCommand = MarkdownEditorCommand(kind: .mark)
                recordingMode = .notes
            } label: {
                Label { Text("Mark") } icon: { MuesliIcon(.bookmarkSimple, size: MuesliTheme.glyphMedium) }
                    .font(MuesliTheme.font(size: 12, weight: .semibold))
                    .padding(.horizontal, MuesliTheme.spacing12)
                    .frame(minHeight: rem(28))
            }
            .buttonStyle(.muesli(.secondary))
            .keyboardShortcut("m", modifiers: [.command, .shift])
            .accessibilityIdentifier("meeting.recording.mark")
            .help("Add a notes line with the current time (Command-Shift-M)")
        }
    }

    private var pauseResumeRecordingButton: some View {
        let isPaused = appState.isMeetingRecordingPaused
        return RecordingPauseButton(isPaused: isPaused) {
            controller.toggleMeetingRecordingPause()
        }
        .disabled(!appState.isMeetingRecording)
        .help(isPaused ? "Resume recording" : "Pause recording")
    }

    private var stopRecordingButton: some View {
        Button {
            if let meeting {
                flushTitleSave(meetingID: meeting.id)
            }
            controller.requestStopMeetingRecording()
        } label: {
            RecordingControlLabel(title: "Stop", systemImage: "stop.fill")
        }
        .buttonStyle(.muesli(.recording))
        .disabled(!appState.isMeetingRecording)
        .help("Stop recording")
    }

    private var discardRecordingButton: some View {
        Button { controller.discardMeetingWithConfirmation() } label: {
            MuesliIcon(.x, size: MuesliTheme.glyphMedium)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(32), height: rem(32))
                .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .help(MeetingDiscardCopy.help)
        .accessibilityLabel(MeetingDiscardCopy.accessibilityLabel)
        .disabled(!appState.isMeetingRecording)
    }

    /// Breadcrumb strip shown when this meeting is part of a follow-up thread:
    /// a link to the direct predecessor, total thread size, and direct follow-ups
    /// in chronological order. Root meetings show no predecessor link.
    @ViewBuilder
    private var threadBreadcrumb: some View {
        if let threadContext {
            VStack(alignment: .leading, spacing: rem(4)) {
                if let predecessor = threadContext.predecessor {
                    threadLink(
                        icon: "arrow.turn.left.up",
                        text: "Follow-up to: \(predecessor.title) \u{00B7} \(MeetingBrowserLogic.formatStartTime(predecessor.startTime))",
                        targetID: predecessor.id
                    )
                }
                Text("Thread \u{00B7} \(threadContext.count) meetings")
                    .font(MuesliTheme.font(size: 11, weight: .medium))
                    .foregroundStyle(MuesliTheme.textTertiary)
                switch threadContext.successors.count {
                case 0:
                    EmptyView()
                case 1:
                    if let successor = threadContext.successors.first {
                        threadLink(
                            icon: "arrow.turn.left.down",
                            text: "Followed by: \(successor.title) \u{00B7} \(MeetingBrowserLogic.formatStartTime(successor.startTime))",
                            targetID: successor.id
                        )
                    }
                default:
                    VStack(alignment: .leading, spacing: rem(4)) {
                        Text("Follow-ups (\(threadContext.successors.count))")
                            .font(MuesliTheme.font(size: 11, weight: .medium))
                            .foregroundStyle(MuesliTheme.textTertiary)
                        ForEach(threadContext.successors) { successor in
                            threadLink(
                                icon: "arrow.turn.left.down",
                                text: "\(successor.title) \u{00B7} \(MeetingBrowserLogic.formatStartTime(successor.startTime))",
                                targetID: successor.id
                            )
                        }
                    }
                }
            }
        }
    }

    private func threadLink(icon: String, text: String, targetID: Int64) -> some View {
        Button {
            controller.showMeetingDocument(id: targetID)
        } label: {
            // Stacked links sit 3pt apart, so only close the icon/text gap rather than grow them.
            HStack(spacing: rem(4)) {
                MuesliStoredIcon(symbol: icon, size: MuesliTheme.glyphSmall)
                Text(text)
                    .font(MuesliTheme.font(size: 11, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(MuesliTheme.accentText)
            .frame(minHeight: rem(28))
            .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .help("Open this meeting")
    }

    @ViewBuilder
    private func folderPill(for meeting: MeetingRecord) -> some View {
        let currentFolder = meeting.folderID.flatMap { fid in
            appState.folders.first(where: { $0.id == fid })
        }
        let hasFolder = currentFolder != nil
        MuesliMenuTrigger(itemID: "meeting.folder-pill.\(meeting.id)",
                          title: hasFolder ? "Change folder" : "Add to folder",
                          sections: folderPillSections(for: meeting), keepsSectionTitles: true,
                          help: hasFolder ? "Change folder" : "Add to folder", variant: .list,
                          kind: hasFolder ? .tinted : .secondary) {
            HStack(spacing: rem(6)) {
                MuesliIcon((hasFolder) ? .folderSimple : .folderSimplePlus, size: MuesliTheme.glyphSmall, weight: (hasFolder) ? .state : .line)
                Text(currentFolder?.name ?? "Add to folder")
                    .font(MuesliTheme.font(size: 11, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(height: MeetingHeaderLayout.contextControlHeight)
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

    private func folderPillSections(for meeting: MeetingRecord) -> [MuesliActionSection] {
        MuesliFolderSections.sections(idPrefix: "meeting-pill", folders: appState.folders,
                                      selected: meeting.folderID, onPick: { folderID, _ in
            controller.moveMeeting(id: meeting.id, toFolder: folderID)
        }, onNewFolder: {
            newFolderName = ""
            showNewFolderPrompt = true
        })
    }

    private var transcriptCTA: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            if hasApiKey {
                MuesliIcon(.sparkle, size: MuesliTheme.glyphMedium)
                    .foregroundStyle(MuesliTheme.accentText)
                Text("Use \(primarySummaryActionLabel) to turn this raw transcript into AI meeting notes and a cleaned-up title.")
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
            } else {
                MuesliIcon(.key, size: MuesliTheme.glyphMedium, weight: .state)
                    .foregroundStyle(MuesliTheme.accentText)
                Text("Configure \(appState.selectedMeetingSummaryBackend.label) in Settings to generate meeting notes")
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                Spacer()
                MuesliTextButton("Open Settings", font: MuesliTheme.font(size: 12, weight: .medium), color: MuesliTheme.accentText) {
                    controller.openSettings(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"), source: "Meeting")
                }
            }
        }
        .padding(MuesliTheme.spacing12)
        .background(MuesliTheme.accentSubtle)
        .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
    }

    @ViewBuilder
    private func activeMeetingAudioWarningBanner(for meeting: MeetingRecord) -> some View {
        if meeting.status == .recording,
           let warning = appState.activeMeetingAudioWarning,
           warning.meetingID == meeting.id {
            HStack(alignment: .top, spacing: MuesliTheme.spacing8) {
                MuesliIcon(.warning, size: MuesliTheme.glyphMedium, weight: .state)
                    .foregroundStyle(MuesliTheme.warningText)
                Text(warning.message)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textPrimary)
                Spacer(minLength: MuesliTheme.spacing8)
            }
            .padding(MuesliTheme.spacing12)
            .background(MuesliTheme.transcribing.opacity(MuesliTheme.opacitySubtle))
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay(
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.transcribing.opacity(MuesliTheme.opacityMedium), lineWidth: 1)
            )
        }
    }

    private var hasApiKey: Bool {
        controller.canUseSummaryProvider(appState.selectedMeetingSummaryBackend)
    }

    private var primarySummaryActionLabel: String {
        guard let meeting else { return "Re-summarize" }
        return primarySummaryActionLabel(for: meeting)
    }

    private var copyButtonLabel: String {
        "Copy"
    }

    private var editButtonLabel: String {
        if isEditingNotes || isEditingTranscript {
            return "Done"
        }
        return documentMode == .transcript ? "Edit Transcript" : "Edit Notes"
    }

    private func primarySummaryActionLabel(for meeting: MeetingRecord) -> String {
        hasPendingTemplateChange(for: meeting) ? "Apply Template" : "Re-summarize"
    }

    private func activeCopyText(for meeting: MeetingRecord) -> String {
        switch documentMode {
        case .notes:
            return Self.copyContent(for: meeting, content: .notes,
                                    editedText: isEditingNotes ? editableNotes : nil,
                                    citation: isEditingNotes ? editingNotesCitation : citationTarget(for: meeting)?.citation,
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

    private func isRawTranscript(_ meeting: MeetingRecord) -> Bool {
        meeting.source != .granolaImport && meeting.notesState != .structuredNotes
    }

    private func hasPendingTemplateChange(for meeting: MeetingRecord) -> Bool {
        resolvedPendingTemplateDefinition(for: meeting).id != controller.meetingTemplateSnapshot(for: meeting).id
    }

    private func labelForSelection(on meeting: MeetingRecord, appliedTemplate: MeetingTemplateSnapshot) -> String {
        if pendingTemplateID == appliedTemplate.id {
            return appliedTemplate.name
        }
        return resolvedPendingTemplateDefinition(for: meeting).title
    }

    private func iconName(forSelectionOn meeting: MeetingRecord, appliedTemplate: MeetingTemplateSnapshot) -> String {
        if pendingTemplateID == appliedTemplate.id {
            return iconName(for: appliedTemplate)
        }
        return resolvedPendingTemplateDefinition(for: meeting).icon
    }

    private func iconName(for snapshot: MeetingTemplateSnapshot) -> String {
        switch snapshot.kind {
        case .auto:
            return MeetingTemplates.auto.icon
        case .builtin, .custom:
            return MeetingTemplates.resolveDefinition(
                id: snapshot.id,
                customTemplates: appState.config.customMeetingTemplates
            ).icon
        }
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
        controller: MuesliController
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

    private func debounceSaveNotes(for meeting: MeetingRecord) {
        notesSaveTask?.cancel()
        let notes = editableNotes
        let citation = editingNotesCitation
        let source = editingNotesSource
        let c = controller
        let item = DispatchWorkItem { Self.saveNotes(for: meeting, notes: notes, citation: citation, source: source, controller: c) }
        notesSaveTask = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: item)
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
        threadContext = meeting.flatMap { controller.meetingThreadContext(for: $0.id) }
        editableTitle = meeting?.title ?? ""
        if meetingChanged || !isEditingNotes {
            editableNotes = meeting.map { Self.notesContent(for: $0, citation: citationTarget(for: $0)?.citation, showsMyNotes: showsMyNotes) } ?? ""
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
            hasNotesSelection = false
            showsMyNotes = false
            showRecordingDetails = false
            notesSearchTerms = []
            transcriptSeekRequest = nil
            recordingLayout = .sideBySide
            documentMode = meeting.map(Self.defaultDocumentMode(for:)) ?? .notes
            isEditingNotes = false
            editingNotesCitation = nil
            editingNotesSource = nil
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

    private func formatDuration(_ seconds: Double) -> String {
        let rounded = Int(seconds.rounded())
        if rounded >= 3600 {
            return "\(rounded / 3600)h \((rounded % 3600) / 60)m"
        }
        if rounded >= 60 {
            let m = rounded / 60
            let s = rounded % 60
            return s == 0 ? "\(m)m" : "\(m)m \(s)s"
        }
        return "\(rounded)s"
    }
}

// MARK: - 11. SLIM HEADER AND KEYBOARD CHROME
extension MeetingDetailView {
    /// The page header: a crumb back to where the meeting was opened from, the title (still
    /// editable in place), a gray meta line, and on the right the Stop control of a live
    /// recording. The document tabs sit over the document; every other action sits in the
    /// action panel.
    func slimHeader(_ meeting: MeetingRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // One 48 point line, as Raycast's detail header: crumb, title, state, meta.
            HStack(alignment: .center, spacing: rem(10)) {
                if let headerLeading {
                    headerLeading
                }
                if let onBack {
                    backCrumb(onBack)
                        .fixedSize()
                }
                MarqueeTitleTextField(
                    text: $editableTitle,
                    // A point size for MuesliTheme.font(size:), which applies the zoom itself.
                    titleSize: MeetingDetailHeaderLogic.titleSize,
                    onSubmit: { controller.updateMeetingTitle(id: meeting.id, title: editableTitle) },
                    onTextChange: { debounceSaveTitle(meetingID: meeting.id) }
                )
                .frame(maxWidth: MeetingDetailHeaderLogic.titleWidth(editableTitle, pointSize: rem(MeetingDetailHeaderLogic.titleSize)))
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(2)
                headerStatus(meeting)
                    .fixedSize()
                metaRow(meeting)
                    .layoutPriority(-1)
                // The spacer gives way before the meta line truncates, so a header beside the
                // meetings column keeps its date, length and people.
                Spacer(minLength: rem(12))
                    .layoutPriority(-3)
                headerControls(meeting)
                    .layoutPriority(-2)
            }
            .padding(.horizontal, rem(16))
            .frame(minHeight: rem(MeetingDetailHeaderLogic.headerHeight))
            // The line asks to sit at the window's top edge, under the see-through titlebar.
            .muesliWindowDragArea()
            .dashboardReachesTopEdge()

            VStack(alignment: .leading, spacing: rem(10)) {
                threadBreadcrumb

                MeetingMediaView(meeting: meeting, controller: controller, appState: appState, showsStartControl: !isInProgress, playback: isInProgress ? nil : playback)

                activeMeetingAudioWarningBanner(for: meeting)

                if !showsManualNotesEditor(for: meeting), isRawTranscript(meeting), documentMode == .notes {
                    transcriptCTA
                }
            }
            .padding(.horizontal, rem(16))
            // Only a header with something under its line takes the extra room, so a plain
            // meeting's header stays one 48 point line.
            .padding(.bottom, headerHasExtras(meeting) ? rem(10) : 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("meeting.header.standard")
    }

    private func headerHasExtras(_ meeting: MeetingRecord) -> Bool {
        threadContext != nil
            || isInProgress
            || MeetingsListLogic.hasSavedRecording(meeting)
            || (!showsManualNotesEditor(for: meeting) && isRawTranscript(meeting) && documentMode == .notes)
    }

    private func backCrumb(_ onBack: @escaping () -> Void) -> some View {
        HStack(spacing: rem(6)) {
            Button(action: onBack) {
                HStack(spacing: rem(4)) {
                    Text(MeetingDetailHeaderLogic.crumb(forBackLabel: backLabel))
                        .font(MuesliTheme.font(size: 13))
                    Text("›")
                        .font(MuesliTheme.font(size: 13))
                }
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(minHeight: rem(20))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // Escape still goes back; the crumb's tooltip names the key the header no longer draws.
            .help("\(backLabel) (esc)")
            .accessibilityLabel(backLabel)
            .accessibilityHint("Escape")
        }
    }

    /// The live and working states keep their indicators: coral for a recording with its clock,
    /// amber while it is paused, prepared or processed.
    @ViewBuilder
    private func headerStatus(_ meeting: MeetingRecord) -> some View {
        switch meeting.status {
        case .recording:
            if isPreparingThisMeeting(meeting) {
                MuesliBadge(text: "Preparing", tone: .warning)
            } else {
                HStack(spacing: rem(6)) {
                    recordingStatus(for: meeting)
                    // The live mode rides on the state pill, which never truncates, so a narrow
                    // header still says how the meeting listens.
                    if let mode = liveCaptureMode(for: meeting)?.mode {
                        Text("· \(mode.label)")
                            .font(MuesliTheme.font(size: 12))
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .accessibilityLabel("Capture mode \(mode.label)")
                    }
                }
                    .padding(.horizontal, rem(6))
                    .padding(.vertical, rem(2))
                    .background((appState.isMeetingRecordingPaused ? MuesliTheme.transcribing : MuesliTheme.recording)
                        .opacity(MuesliTheme.opacitySubtle), in: RoundedRectangle(cornerRadius: rem(6)))
            }
        case .processing:
            EmptyView()
        case .failed:
            MuesliBadge(text: "Failed", tone: .destructive)
        case .completed, .noteOnly:
            EmptyView()
        }
    }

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

    private func metaRow(_ meeting: MeetingRecord) -> some View {
        let captureMode = captureModeText(meeting)
        func line(_ peopleShown: Int, withPeople: Bool = true) -> some View {
            Text(MeetingDetailHeaderLogic.metaLine(
                startTime: meeting.startTime,
                durationSeconds: meeting.durationSeconds,
                showsDuration: !isInProgress,
                isGranolaImport: meeting.source == .granolaImport,
                people: withPeople ? peopleNames : [],
                peopleShown: peopleShown,
                captureMode: captureMode
            ))
            .font(MuesliTheme.font(size: 13))
            .monospacedDigit()
            .foregroundStyle(MuesliTheme.textTertiary)
            .lineLimit(1)
            .truncationMode(.tail)
        }
        return HStack(spacing: rem(8)) {
            // Two names, then one name and a count, then the date and length alone, and only
            // then a cut line.
            ViewThatFits(in: .horizontal) {
                line(2).fixedSize()
                line(1).fixedSize()
                line(1, withPeople: false).fixedSize()
                line(1, withPeople: false)
            }
            .help(MeetingCaptureModeControl.segmentsHelp(meeting.captureModeSegments) ?? "")
            .overlay(alignment: .bottomLeading) {
                // The people control stays mounted, out of sight, so "Edit people…" opens its
                // own popover under the meta line and the people it adds come back here.
                MeetingParticipantsView(meetingID: meeting.id, controller: controller, openRequest: peopleOpenRequest)
                    .frame(width: 1, height: 1)
                    .opacity(0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            if let folderID = meeting.folderID, let path = MeetingsListLogic.folderPath(folderID, folders: appState.folders) {
                MuesliBadge(text: path, tone: .neutral, neutralInk: MuesliTheme.textSecondary)
                    .lineLimit(1)
                    .accessibilityLabel("Folder \(path)")
            }
            if let label = SyncOriginDisplay.badgeLabel(forMeetingSource: meeting.source) {
                SyncOriginBadge(label: label, help: SyncOriginDisplay.help(forMeetingSource: meeting.source))
            }
        }
    }

    /// At most one control beside the header: Stop on a live meeting so it never hides behind a
    /// key, and Re-transcribe on a failed meeting whose recording was saved, which is the only
    /// way back from that state. Notes and Transcript are tabs over the document instead.
    @ViewBuilder
    private func headerControls(_ meeting: MeetingRecord) -> some View {
        if meeting.status == .recording {
            HStack(spacing: MuesliTheme.spacing8) {
                if let live = liveCaptureMode(for: meeting), let mode = live.mode {
                    // The compact selector keeps the confirmed mode and names a refusal in
                    // its tooltip and in the shared banner, without a second amber glyph.
                    MeetingCaptureModeSwitch(mode: mode, size: .compact, notice: live.notice) {
                        controller.setActiveMeetingCaptureMode($0)
                    }
                    .disabled(live.isSwitching || !appState.isMeetingRecording || isPreparingThisMeeting(meeting))
                    .accessibilityIdentifier("meeting.recording.captureMode")
                }
                if showsManualNotesEditor(for: meeting), !recordingSideBySide {
                    MuesliSegmentedControl(
                        options: [RecordingContentMode.notes, .live],
                        selection: $recordingMode,
                        accessibilityLabel: "",
                        selectedKind: .tinted,
                        size: .compact,
                        title: { $0 == .notes ? "Notes" : "Live" }
                    )
                    .fixedSize()
                }
                if isPreparingThisMeeting(meeting) {
                    cancelMeetingPreparationButton
                } else {
                    stopRecordingButton
                }
            }
            .fixedSize()
        } else if showsManualNotesEditor(for: meeting), Self.showsRecordingRecoveryAction(for: meeting) {
            recordingRecoveryHeaderAction(for: meeting)
                .fixedSize()
        }
    }

    /// Notes and Transcript as tabs directly over the document, below the player: each tab
    /// carries its key cap, the selected one a Mist rule. Edit mode keeps them, dimmed, so the
    /// page does not jump when an edit starts or ends.
    @ViewBuilder
    func documentTabs(_ meeting: MeetingRecord) -> some View {
        if !usesCompactQuickNotes {
            MuesliUnderlineTabs(
                options: [MeetingDocumentMode.notes, .transcript],
                selection: $documentMode,
                accessibilityLabel: "Notes or transcript",
                title: { $0 == .notes ? "Notes" : "Transcript" },
                shortcut: { $0 == .notes ? MeetingDetailShortcuts.notes : MeetingDetailShortcuts.transcript }
            )
            .disabled(isEditingNotes || isEditingTranscript)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("meeting.documentTabs")
        }
    }

    /// The page's keyboard, its action panel and the bar it publishes to the dashboard.
    func pageKeyboard<Content: View>(_ content: Content, meeting: MeetingRecord) -> some View {
        content
            .overlay(alignment: .bottomTrailing) {
                if panel.isOpen {
                    actionPanelOverlay(for: meeting)
                }
            }
            .muesliKeyMonitor(isActive: chrome != nil || onBack != nil,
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
        let memory = controller.visualMemory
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
            isEditing: isEditingNotes || isEditingTranscript,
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

    private func actionSections(for meeting: MeetingRecord) -> [MuesliActionSection] {
        let extra = extraActions.isEmpty ? [] : [MuesliActionSection(id: "view", title: "View", actions: extraActions)]
        return pageActionSections(for: meeting) + extra
            + DashboardSidebarCommand.panelSections(dashboardSidebar)
    }

    private func pageActionSections(for meeting: MeetingRecord) -> [MuesliActionSection] {
        MeetingDetailActionLogic.groups(chromeState(for: meeting)).map { group in
            MuesliActionSection(id: group.id, title: group.id == "document" ? meeting.title : group.title, actions: group.items.map { item in
                MuesliAction(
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
            manualEditorCommand = MarkdownEditorCommand(kind: .mark)
            recordingMode = .notes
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
    private func actionPage(_ id: MeetingDetailActionItem.ID, meeting: MeetingRecord) -> [MuesliActionSection]? {
        switch id {
        case .export: return exportPage(meeting)
        case .regenerateWith: return regeneratePage(meeting)
        case .template: return templatePage(meeting)
        case .retranscribe: return retranscribePage(meeting)
        case .move: return folderPage(meeting)
        default: return nil
        }
    }

    private func exportPage(_ meeting: MeetingRecord) -> [MuesliActionSection] {
        let current: MeetingExportContent = documentMode == .transcript ? .transcript : .notes
        let choices = MeetingExporter.exportChoices(currentContent: current)
        let currentRows = choices.filter { $0.content == current }.map { choice in
            MuesliAction(id: "export-\(choice.content.rawValue)-\(choice.format.rawValue)", title: choice.title,
                         symbol: choice.format == .pdf ? "doc.richtext" : "doc.text") {
                MeetingExporter.export(meeting: meeting, content: choice.content, format: choice.format,
                    notesOverride: Self.notesExportOverride(for: meeting, citation: citationTarget(for: meeting)?.citation, showsMyNotes: showsMyNotes),
                    speakerNames: controller.speakerDisplayNames(meetingID: meeting.id))
            }
        }
        let fullRows = choices.filter { $0.content == .fullMeeting }.map { choice in
            MuesliAction(id: "export-full-\(choice.format.rawValue)", title: choice.title,
                         symbol: choice.format == .pdf ? "doc.richtext" : "doc.text") {
                MeetingExporter.export(meeting: meeting, content: .fullMeeting, format: choice.format,
                    speakerNames: controller.speakerDisplayNames(meetingID: meeting.id))
            }
        }
        return [
            MuesliActionSection(id: "export-current", title: current == .transcript ? "Transcript" : "Notes", actions: currentRows),
            MuesliActionSection(id: "export-full", title: "Full meeting", actions: fullRows),
        ]
    }

    private func regeneratePage(_ meeting: MeetingRecord) -> [MuesliActionSection] {
        let configured = appState.selectedMeetingSummaryBackend
        var first: [MuesliAction] = []
        if controller.canUseSummaryProvider(configured) {
            first.append(MuesliAction(id: "summary-settings", title: "Use Settings (\(configured.label))", symbol: "sparkles") {
                beginSummary(for: meeting)
            })
        } else {
            first.append(MuesliAction(id: "summary-configure", title: "Configure \(configured.label) in Settings…", symbol: "gearshape") {
                controller.openSettings(.pane(.meetings), anchor: SettingsSearchIndex.anchor("Meeting summaries"), source: "Meeting")
            })
        }
        let providers = MeetingSummaryBackendOption.all.filter { controller.canUseSummaryProvider($0) }.map { provider in
            var models = provider.summaryModels(config: appState.config).map { model in
                MuesliAction(id: "summary-\(provider.backend)-\(model.id)", title: model.label, symbol: "cpu") {
                    beginSummary(for: meeting, summaryConfig: provider.summaryConfiguration(from: appState.config, model: model.id))
                }
            }
            return MuesliAction(id: "summary-provider-\(provider.backend)", title: provider.label, symbol: "server.rack",
                                isEnabled: !models.isEmpty,
                                children: [MuesliActionSection(id: "summary-models-\(provider.backend)", actions: models)])
        }
        var sections = [MuesliActionSection(id: "summary-default", actions: first)]
        if !providers.isEmpty {
            sections.append(MuesliActionSection(id: "summary-providers", title: "Providers", actions: providers))
        }
        return sections
    }

    private func templatePage(_ meeting: MeetingRecord) -> [MuesliActionSection] {
        func option(_ id: String, _ title: String, _ icon: String) -> MuesliAction {
            MuesliAction(id: "template-\(id)", title: title, symbol: icon, isChosen: pendingTemplateID == id) {
                selectTemplate(id, for: meeting)
                // A finished meeting keeps its notes until the choice is applied with Regenerate.
                guard meeting.status == .completed, id != controller.meetingTemplateSnapshot(for: meeting).id else { return }
                showToast("\(title) chosen. Apply it with \(MeetingDetailShortcuts.regenerate.label)")
            }
        }
        var sections = [MuesliActionSection(id: "template-auto", actions: [
            option(MeetingTemplates.autoID, MeetingTemplates.auto.title, MeetingTemplates.auto.icon),
        ])]
        sections.append(MuesliActionSection(id: "template-builtin", title: "Built-in templates",
                                            actions: controller.builtInMeetingTemplates().map { option($0.id, $0.title, $0.icon) }))
        let custom = controller.customMeetingTemplates()
        if !custom.isEmpty {
            sections.append(MuesliActionSection(id: "template-custom", title: "Custom templates", actions: custom.map { template in
                option(template.id, template.name, MeetingTemplates.customDefinition(from: template).icon)
            }))
        }
        sections.append(MuesliActionSection(id: "template-manage", actions: [
            MuesliAction(id: "template-manage", title: "Manage templates…", symbol: "slider.horizontal.3") {
                controller.showMeetingTemplatesManager()
            },
        ]))
        return sections
    }

    private func retranscribePage(_ meeting: MeetingRecord) -> [MuesliActionSection] {
        let models = BackendOption.downloadedMeetingTranscription
        guard !models.isEmpty else {
            return [MuesliActionSection(id: "retranscribe-none", actions: [
                MuesliAction(id: "retranscribe-download", title: "Download a meeting model in Settings", symbol: "arrow.down.circle",
                             isEnabled: false),
            ])]
        }
        return [MuesliActionSection(id: "retranscribe-models", actions: models.map { model in
            MuesliAction(id: "retranscribe-\(model.model)", title: model.label, symbol: "waveform") {
                pendingRetranscriptionBackend = model
            }
        })]
    }

    private func folderPage(_ meeting: MeetingRecord) -> [MuesliActionSection] {
        var folders = [
            MuesliAction(id: "folder-none", title: "Unfiled", symbol: "tray", isChosen: meeting.folderID == nil) {
                controller.moveMeeting(id: meeting.id, toFolder: nil)
                showToast("Moved to Unfiled")
            },
        ]
        for folder in appState.folders {
            let path = MeetingsListLogic.folderPath(folder.id, folders: appState.folders) ?? folder.name
            folders.append(MuesliAction(id: "folder-\(folder.id)", title: path,
                                        symbol: "folder", isChosen: meeting.folderID == folder.id) {
                controller.moveMeeting(id: meeting.id, toFolder: folder.id)
                showToast("Moved to \(folder.name)")
            })
        }
        return [
            MuesliActionSection(id: "folders", actions: folders),
            MuesliActionSection(id: "folder-create", actions: [
                MuesliAction(id: "folder-new", title: "New folder…", symbol: "folder.badge.plus") {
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
            MuesliActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: { run($0) }
            )
            .padding(.trailing, rem(8))
            .padding(.bottom, rem(6))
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

    private func run(_ action: MuesliAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    /// Return copies what the page shows, with a toast in the bar to say so.
    func runPrimary(for meeting: MeetingRecord) {
        let primary = MeetingDetailPrimaryAction.resolve(chromeState(for: meeting))
        controller.copyToClipboard(activeCopyText(for: meeting))
        showToast(primary.copiedToast)
    }

    private func handlePageKey(_ command: MuesliListCommand, focus: MuesliKeyRouting.Focus, meeting: MeetingRecord) -> Bool {
        if MuesliContextMenuCoordinator.isAnyOpen { return false }
        let root = actionSections(for: meeting)
        if panel.isOpen {
            switch command {
            case .moveUp, .moveDown:
                panel.move(by: command == .moveUp ? -1 : 1, root: root)
            case .activate:
                let current = panel.selectedID(root: root)
                if let action = MuesliActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
                    run(action)
                }
            case .escape:
                panel.back()
            case .itemMenu:
                return false
            case .shortcut(let shortcut):
                if shortcut == MeetingsBottomEdge.actionsShortcut { panel.close(); return true }
                if shortcut == MeetingsBottomEdge.askShortcut { panel.close(); controller.showMeetingChatWindow(); return true }
                guard let action = MuesliActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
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
            return MuesliSecondaryClickRegistry.shared.trigger(itemID: "meeting-page-\(meeting.id)")
        case .runPrimary:
            runPrimary(for: meeting)
        case .action(let shortcut):
            guard let action = MuesliActionPanelLogic.action(for: shortcut, in: root) else { return false }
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
        let found = (try? await controller.meetingParticipants(meetingID: meetingID)) ?? []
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
                .muesliItemContextMenu(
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
        return MuesliPathBar(crumbs: crumbs, meta: "", history: history,
                             onBack: { onBack?() }, onForward: {},
                             menuSections: { _ in [] }) {
            pathBarControls(meeting)
        }
    }

    private func pathBarControls(_ meeting: MeetingRecord) -> some View {
        HStack(spacing: MuesliTheme.spacing4) {
            if meeting.status == .recording {
                MuesliSegmentedControl(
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
                MuesliIcon(.dotsThree, size: MuesliTheme.glyphMedium)
                    .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize), height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
            .help("Actions (\(MeetingsBottomEdge.actionsShortcut.label))")
            .accessibilityLabel("Actions")
            .accessibilityIdentifier("meeting.actions.button")
        }
    }

    // MARK: - Header

    private func pageHeader(_ meeting: MeetingRecord) -> some View {
        let padding = MeetingPageLayout.headerHorizontalPadding(width: pageContentWidth, factor: MuesliTheme.zoom.factor)
        let people = headerPeople(for: meeting)
        return VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
            HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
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
                        .font(MuesliTheme.captionMedium())
                        .foregroundStyle(MuesliTheme.textTertiary)
                        .lineLimit(1)
                }
            }
            .lineLimit(1)
        }
        .padding(.horizontal, padding)
        .padding(.vertical, rem(MeetingPageMetrics.headerVerticalPadding))
        .frame(minHeight: rem(MeetingPageMetrics.headerHeight), alignment: .center)
        .muesliWindowDragArea()
        .dashboardReachesTopEdge()
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .accessibilityHidden(true)
        }
    }

    private func headerMetaItem(symbol: String, text: String) -> some View {
        HStack(spacing: rem(MeetingPageMetrics.metadataItemGap)) {
            MuesliStoredIcon(symbol: symbol, size: rem(MeetingPageMetrics.metadataIconSize))
            Text(text)
                .font(MuesliTheme.font(size: MeetingPageMetrics.metadataSize))
                .monospacedDigit()
        }
        .foregroundStyle(MuesliTheme.textSecondary)
    }

    @ViewBuilder
    private func headerFolderChip(_ meeting: MeetingRecord) -> some View {
        let current = meeting.folderID.flatMap { id in appState.folders.first { $0.id == id } }
        MuesliMenuTrigger(
            itemID: "meeting.folder-pill.\(meeting.id)",
            title: current == nil ? "Add to folder" : "Change folder",
            sections: folderPillSections(for: meeting),
            keepsSectionTitles: true,
            help: current == nil ? "Add to folder" : "Change folder",
            variant: .list
        ) {
            HStack(spacing: MuesliTheme.spacing4) {
                MuesliIcon(current == nil ? .folderSimplePlus : .folderSimple,
                           size: rem(MeetingPageMetrics.metadataIconSize),
                           weight: current == nil ? .line : .state)
                Text(current?.name ?? "Add to folder")
                    .font(MuesliTheme.font(size: MeetingPageMetrics.folderChipFontSize, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .foregroundStyle(MuesliTheme.textSecondary)
            .padding(.horizontal, rem(MeetingPageMetrics.folderChipPaddingX))
            .frame(height: rem(MeetingPageMetrics.folderChipHeight))
            .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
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

    private func personLinks(for meeting: MeetingRecord) -> [MuesliPersonLink] {
        headerPeople(for: meeting).map { person in
            let show: (Bool) -> Void = { rename in
                appState.peopleDestination = (person, rename)
                appState.selectedTab = .people
            }
            return MuesliPersonLink(person: person, card: {
                personCard(for: person)
            }, open: { show(false) }, filter: {
                if let onFilterPerson { onFilterPerson(person) } else { show(false) }
            }, rename: { show(true) })
        }
    }

    private func personCard(for person: MeetingParticipantDraft) -> MuesliPersonCard {
        let rows = FolderBrowserLogic.filtered(appState.folderBrowserMeetings, people: appState.browserPeople,
                                               personID: person.personID)
        let last = rows.compactMap { MeetingBrowserLogic.parseDate($0.startTime) }.max()
        let counts = Dictionary(grouping: rows.compactMap(\.folderID), by: { $0 }).mapValues(\.count)
        let folders = counts.keys.sorted { (counts[$0] ?? 0, $0) > (counts[$1] ?? 0, $1) }.compactMap { key -> String? in
            guard let name = MeetingsListLogic.folderPath(key, folders: appState.folders) else { return nil }
            return "\(name) · \(counts[key] ?? 0)"
        }
        return MuesliPersonCard(name: person.displayName, count: rows.count, last: last, folders: folders)
    }

    // MARK: - Citation banner and status

    @ViewBuilder
    private func citationBanner(_ meeting: MeetingRecord) -> some View {
        if let target = appState.meetingChatDocumentTarget, target.citation.meetingID == meeting.id {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing6) {
                Text("Referenced passage · \(target.citation.kind.label)")
                    .font(MuesliTheme.font(.caption))
                    .foregroundStyle(MuesliTheme.textSecondary)
                Text(SpeakerNameCitationText.excerpt(
                    for: target.citation,
                    currentTranscript: meeting.rawTranscript,
                    names: speakerNames?.meetingID == meeting.id ? (speakerNames?.names ?? [:]) : [:]
                ))
                .textSelection(.enabled)
                if target.locate(in: citationText(meeting, kind: target.citation.kind)) == nil {
                    Text("The exact passage has changed. This is the original excerpt from the answer.")
                        .font(MuesliTheme.font(.caption))
                        .foregroundStyle(MuesliTheme.warningText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MuesliTheme.spacing16)
            .background(MuesliTheme.surfaceSelected)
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
        let factor = MuesliTheme.zoom.factor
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
            MuesliContextRail(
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
            MuesliContextRail(
                model: model,
                activeChapterID: ContextRailModel.activeChapterID(in: model.chapters, at: playback.currentTime),
                onSeekChapter: seek,
                onOpenRelated: openRelated,
                onOpenFolder: openFolder
            )
        }
    }

    private func documentTabsRow(_ meeting: MeetingRecord, columnWidth: CGFloat) -> some View {
        HStack(alignment: .center, spacing: MuesliTheme.spacing12) {
            MuesliUnderlineTabs(
                options: [MeetingDocumentMode.notes, .transcript],
                selection: $documentMode,
                accessibilityLabel: "Notes or transcript",
                title: { $0 == .notes ? "Notes" : "Transcript" },
                shortcut: { $0 == .notes ? MeetingDetailShortcuts.notes : MeetingDetailShortcuts.transcript }
            )
            .disabled(isEditingNotes || isEditingTranscript)
            .accessibilityIdentifier("meeting.documentTabs")
            Spacer(minLength: 0)
            Button { toggleEditing(for: meeting) } label: {
                HStack(spacing: MuesliTheme.spacing6) {
                    MuesliIcon(isEditingNotes || isEditingTranscript ? .checkCircle : .pencilSimple,
                               size: MuesliTheme.glyphSmall,
                               weight: isEditingNotes || isEditingTranscript ? .state : .line)
                    Text(editActionLabel(for: meeting))
                        .font(MuesliTheme.font(size: MeetingPageMetrics.tabActionSize))
                }
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(minHeight: MuesliTheme.controlHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
            .disabled(isRetranscribing && !isEditingNotes && !isEditingTranscript)
            .help(editActionLabel(for: meeting))
            .accessibilityLabel(editActionLabel(for: meeting))
        }
        .frame(width: columnWidth)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func editActionLabel(for meeting: MeetingRecord) -> String {
        if isEditingNotes || isEditingTranscript { return "Done editing" }
        return documentMode == .transcript ? "Edit transcript" : "Edit notes"
    }

    @ViewBuilder
    private func documentBody(_ meeting: MeetingRecord, columnWidth: CGFloat) -> some View {
        if isEditingNotes {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                contentToolbar(for: meeting)
                TextEditor(text: $editableNotes)
                    .font(MuesliTheme.font(size: MeetingPageMetrics.editorFontSize, design: .monospaced))
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.vertical, MuesliTheme.spacing16)
                    .padding(.horizontal, -rem(MarkdownRichTextEditor.lineFragmentPadding))
                    .background(MuesliTheme.backgroundBase)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .onChange(of: editableNotes) { _, _ in
                        debounceSaveNotes(for: meeting)
                    }
            }
            .padding(.horizontal, rem(MeetingPageMetrics.notesContentPadding))
            .frame(width: columnWidth, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else if isEditingTranscript {
            VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                contentToolbar(for: meeting)
                TextEditor(text: $editableTranscript)
                    .font(MuesliTheme.reading())
                    .foregroundStyle(MuesliTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.vertical, MuesliTheme.spacing16)
                    .padding(.horizontal, -rem(MarkdownRichTextEditor.lineFragmentPadding))
                    .background(MuesliTheme.backgroundBase)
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
        }
        if meeting.source == .granolaImport, documentMode == .notes, meeting.formattedNotes.isEmpty {
            Text("No summary was included in this export.")
                .foregroundStyle(MuesliTheme.textSecondary)
        }
        if meeting.source == .granolaImport, documentMode == .transcript, meeting.rawTranscript.isEmpty {
            Text("No transcript was included in this export.")
                .foregroundStyle(MuesliTheme.textSecondary)
        }
        let notesMarkdown = Self.notesDisplayContent(
            for: meeting, citation: sourceTarget?.citation,
            speakerNames: shownNames?.names ?? [:], showsMyNotes: showsMyNotes
        )
        let citationRange = sourceTarget.flatMap {
            $0.showsTranscript || $0.citation.kind == .title
                ? nil : $0.locate(in: citationText(meeting, kind: $0.citation.kind))
        }
        let _ = notesPaneProbe?(notesMarkdown)
        let togglesCheckbox = !isEditingNotes && sourceTarget == nil
            && (meeting.status == .completed || meeting.status == .noteOnly)
        let toggleCheckbox: ((Int) -> Void)? = togglesCheckbox ? { index in
            let source = Self.notesSource(for: meeting, citation: nil, showsMyNotes: showsMyNotes)
            let stored = Self.notesContent(for: meeting, citation: nil, showsMyNotes: showsMyNotes)
            guard let updated = MeetingNotesCheckbox.toggled(stored, line: index) else { return }
            Self.saveNotes(for: meeting, notes: updated, source: source, controller: controller)
        } : nil
        let _ = transcriptNamesProbe?(meeting.id, shownNames?.meetingID)
        ZStack(alignment: .topLeading) {
            MeetingNotesView(
                markdown: notesMarkdown,
                citationRange: citationRange,
                searchTerms: notesSearchTerms,
                searchScrollRange: searchHighlight,
                onToggleCheckbox: toggleCheckbox,
                onSeekTime: { time in seekToSourceTime(time, meeting: meeting) },
                alignsToPageEdge: true,
                verticalInset: MeetingPageMetrics.notesTopInset
            )
            .padding(.horizontal, rem(pageIsNarrow ? 0 : MeetingPageMetrics.notesColumnInset))
            .opacity(documentMode == .notes ? 1 : 0)
            .allowsHitTesting(documentMode == .notes)
            .accessibilityHidden(documentMode != .notes)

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
                                                      factor: MuesliTheme.zoom.factor)
        return VStack(spacing: 0) {
            recordingBar(meeting)
            HStack(alignment: .top, spacing: 0) {
                if effective == .notesOnly || effective == .sideBySide {
                    recordingNotesPane(meeting)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                if effective == .sideBySide {
                    Rectangle()
                        .fill(MuesliTheme.listHairline)
                        .frame(width: MuesliTheme.hairline)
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
            MuesliRecordingBar(elapsed: elapsed, isPaused: paused, captureMode: captureMode,
                               isEnabled: true, onTogglePause: togglePause, onStop: stop)
        } else if let startedAt = controller.activeMeetingStartedAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                MuesliRecordingBar(elapsed: Self.elapsedClock(from: startedAt, to: context.date),
                                   isPaused: paused, captureMode: captureMode,
                                   isEnabled: true, onTogglePause: togglePause, onStop: stop)
            }
        } else {
            MuesliRecordingBar(elapsed: "00:00", isPaused: paused, captureMode: captureMode,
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
            MuesliPaneHeader(
                title: "My notes",
                leading: {
                    MuesliIcon(.fileText, size: MuesliTheme.glyphMedium)
                        .foregroundStyle(MuesliTheme.textSecondary)
                },
                accessory: { notesFormattingAccessory(editable: editable) }
            )
            .padding(.horizontal, rem(MeetingPageMetrics.paneHeaderHorizontalPadding))
            .frame(height: rem(MeetingPageMetrics.paneHeaderHeight))
            .overlay(alignment: .bottom) { paneHairline }
            MarkdownRichTextEditor(
                text: $editableManualNotes,
                command: $manualEditorCommand,
                shouldFocus: false,
                isEditable: editable,
                onTextChange: { notes in
                    guard editable else { return }
                    saveManualNotes(meetingID: meeting.id, notes: notes)
                },
                onSelectionChange: { hasNotesSelection = $0 },
                horizontalInset: MarkdownRichTextEditor.horizontalInset(forTextAt: 32),
                usesPageType: true
            )
            .background(MuesliTheme.backgroundBase)
            .accessibilityHint("Add a notes line with the current time (Command-Shift-M)")
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .overlay(alignment: .bottomLeading) { manualNotesSavingLabel }
        }
        .background(MuesliTheme.backgroundBase)
    }

    private func notesFormattingAccessory(editable: Bool) -> some View {
        HStack(spacing: rem(MuesliTheme.spacing4)) {
            noteFormatButton(icon: .textAa, label: "Heading") {
                manualEditorCommand = MarkdownEditorCommand(kind: .heading)
            }
            noteFormatButton(icon: .textB, label: "Bold") {
                manualEditorCommand = MarkdownEditorCommand(kind: .bold)
            }
            noteFormatButton(icon: .listBullets, label: "Bullet list") {
                manualEditorCommand = MarkdownEditorCommand(kind: .bullet)
            }
            noteFormatButton(icon: .listChecks, label: "Checklist") {
                manualEditorCommand = MarkdownEditorCommand(kind: .checkbox)
            }
        }
        .disabled(!editable)
    }

    private func noteFormatButton(icon: AIIconName, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            MuesliIcon(icon, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize), height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                .contentShape(Rectangle())
        }
        .buttonStyle(.muesli(.quiet))
        .help(label)
        .accessibilityLabel(label)
    }

    private var paneHairline: some View {
        Rectangle()
            .fill(MuesliTheme.listHairline)
            .frame(height: MuesliTheme.hairline)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private var manualNotesSavingLabel: some View {
        if manualNotesSaveStatus == .saving {
            Text(manualNotesSaveStatus.label)
                .font(MuesliTheme.font(.caption))
                .foregroundStyle(MuesliTheme.textTertiary)
                .padding(MuesliTheme.spacing8)
        }
    }

    // MARK: - Processing page

    private func processingRows(for meeting: MeetingRecord) -> [ProgressStatusRow] {
        let transcriptExists = !meeting.rawTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let notesExist = !meeting.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let state = MeetingProcessingBannerModel.summaryState(
            transcriptExists: transcriptExists, isSummarizing: isSummarizing, notesExist: notesExist
        )
        return MeetingProcessingBannerModel.rows(
            audioSeconds: meeting.durationSeconds,
            progress: appState.meetingProcessingProgress[meeting.id],
            transcriptExists: transcriptExists,
            summaryState: state
        )
    }

    private func processingPage(_ meeting: MeetingRecord) -> some View {
        let factor = MuesliTheme.zoom.factor
        let padding = MeetingPageLayout.headerHorizontalPadding(width: pageContentWidth, factor: factor)
        let available = max(pageContentWidth - padding * 2, 0)
        let bannerWidth = MeetingPageLayout.processingBannerWidth(available: available, factor: factor)
        let notesWidth = MeetingPageLayout.processingNotesWidth(available: available, factor: factor)
        let rows = processingRows(for: meeting)
        return VStack(spacing: 0) {
            MuesliNotice(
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
        let factor = MuesliTheme.zoom.factor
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
            MuesliPaneHeader(
                title: title,
                leading: {
                    MuesliIcon(.fileText, size: MuesliTheme.glyphMedium)
                        .foregroundStyle(MuesliTheme.textSecondary)
                },
                accessory: { notesFormattingAccessory(editable: editable) }
            )
            .padding(.horizontal, rem(MeetingPageMetrics.paneHeaderHorizontalPadding))
            .frame(height: rem(MeetingPageMetrics.paneHeaderHeight))
            .overlay(alignment: .bottom) { paneHairline }
            MarkdownRichTextEditor(
                text: $editableManualNotes,
                command: $manualEditorCommand,
                shouldFocus: false,
                isEditable: editable,
                onTextChange: { notes in
                    guard editable else { return }
                    saveManualNotes(meetingID: meeting.id, notes: notes)
                },
                onSelectionChange: { hasNotesSelection = $0 },
                horizontalInset: MarkdownRichTextEditor.horizontalInset(forTextAt: 32),
                usesPageType: true
            )
            .background(MuesliTheme.backgroundBase)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .overlay(alignment: .bottomLeading) { manualNotesSavingLabel }
        }
        .frame(width: maxWidth)
        .background(MuesliTheme.backgroundBase)
    }

    // MARK: - Action bar

    private func pageActionBar(_ meeting: MeetingRecord) -> some View {
        let bar = barContent(for: meeting)
        return MuesliActionBar(
            title: bar.title,
            detail: bar.detail,
            toast: bar.toast,
            toastActionLabel: bar.toastActionLabel,
            onToastAction: { runToastAction() },
            primaryLabel: bar.primaryLabel,
            onPrimary: { runPrimary(for: meeting) },
            onAsk: { controller.showMeetingChatWindow() },
            onActions: { togglePanel() },
            barHeight: rem(MeetingPageMetrics.actionBarHeight)
        )
    }

    // MARK: - Context rail data

    private func loadContextRail(for meeting: MeetingRecord) async {
        let names = controller.speakerDisplayNames(meetingID: meeting.id)
        let prints = (try? controller.speakerIdentityStore.speakerVoiceprints(meetingID: meeting.id)) ?? []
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
            let related = (try? await controller.relatedMeetings(meetingID: meeting.id, limit: 2)) ?? []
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
    let links: [MuesliPersonLink]
    let meetingID: Int64
    let people: [MeetingParticipantDraft]
    @Environment(\.meetingPersonCardRender) private var renderCard
    @State private var anchor = MuesliMenuAnchorModel()
    @State private var presented = false

    private var countText: String {
        MeetingHeaderText.peopleCount(max(people.count, links.count))
    }

    var body: some View {
        HStack(spacing: MuesliTheme.spacing6) {
            if !links.isEmpty {
                MuesliAvatarStack(links: links, meetingID: meetingID)
            }
            if !people.isEmpty {
                Button { presentFirst() } label: {
                    HStack(spacing: MuesliTheme.spacing4) {
                        Text(countText)
                            .font(MuesliTheme.font(size: MeetingPageMetrics.headerCountSize))
                            .foregroundStyle(MuesliTheme.textSecondary)
                        MuesliIcon(.caretDown, size: rem(MeetingPageMetrics.metadataIconSize))
                            .foregroundStyle(MuesliTheme.textTertiary)
                    }
                    .frame(minHeight: MuesliTheme.controlHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.muesli(.quiet))
                .background(MuesliMenuAnchorReader(model: anchor, triggerItemID: "meeting-people-\(meetingID)",
                                                  onOpen: presentFirst))
                .help("People in this meeting")
                .accessibilityLabel("\(countText), opens the person card")
            }
        }
        .onChange(of: presented) { _, open in
            if !open { MuesliMenuPanelHost.shared.close(notify: false) }
        }
        .task(id: "\(renderCard?.personIndex ?? -1)-\(renderCard?.meetingCount ?? -1)-\(links.count)-\(people.count)") {
            guard let renderCard, links.indices.contains(renderCard.personIndex) else { return }
            let chosen = links[renderCard.personIndex]
            let link: MuesliPersonLink
            if let meetingCount = renderCard.meetingCount {
                let card = chosen.card()
                link = MuesliPersonLink(person: chosen.person, card: {
                    MuesliPersonCard(name: card.name, count: meetingCount, last: card.last, folders: card.folders)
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

    private func present(link: MuesliPersonLink, in window: NSWindow) {
        presented = true
        let request = MuesliMenuPanelRequest(title: link.person.displayName, sections: link.actions,
                                             variant: .list, width: MeetingPageMetrics.personCardWidth,
                                             header: AnyView(link.card()), onClose: { presented = false })
        MuesliMenuPanelHost.shared.present(request, anchor: .list(trigger: anchor.screenFrame), parent: window)
    }
}

private struct MeetingPlayerCard: View {
    let recordingPath: String
    @ObservedObject var playback: MeetingPlaybackModel
    @Environment(\.meetingPlayerRenderPreview) private var preview: MeetingPlayerRenderPreview?

    var body: some View {
        let isPlaying = preview?.isPlaying ?? playback.isPlaying
        let isEnabled = preview != nil || playback.isLoaded
        MuesliCard(style: .inset, inset: 0) {
            HStack(spacing: MuesliTheme.spacing12) {
                MuesliPlayerControls(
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
        MuesliContextRail(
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
            MuesliPaneHeader(
                title: "Live transcript",
                leading: {
                    MuesliIcon(.waveform, size: MuesliTheme.glyphMedium)
                        .foregroundStyle(MuesliTheme.textSecondary)
                },
                accessory: {
                    HStack(spacing: MuesliTheme.spacing8) {
                        Circle()
                            .fill(MuesliTheme.recording)
                            .frame(width: rem(MeetingPageMetrics.recordingDotSize),
                                   height: rem(MeetingPageMetrics.recordingDotSize))
                            .accessibilityHidden(true)
                        Text("Live")
                            .font(MuesliTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .semibold))
                            .foregroundStyle(MuesliTheme.destructiveText)
                        Rectangle()
                            .fill(MuesliTheme.surfaceBorder)
                            .frame(width: 1, height: rem(MeetingPageMetrics.liveDividerHeight))
                            .accessibilityHidden(true)
                        Text("Following live")
                            .font(MuesliTheme.font(size: MeetingPageMetrics.railLabelSize, weight: .medium))
                            .foregroundStyle(MuesliTheme.textSecondary)
                    }
                }
            )
            .padding(.horizontal, rem(MeetingPageMetrics.paneHeaderHorizontalPadding))
            .frame(height: rem(MeetingPageMetrics.paneHeaderHeight))
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(MuesliTheme.listHairline)
                    .frame(height: MuesliTheme.hairline)
                    .allowsHitTesting(false)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: rem(MuesliTheme.spacing16)) {
                    ForEach(Array(turns.enumerated()), id: \.element.id) { _, turn in
                        MuesliTranscriptTurn(
                            time: turn.timestamp,
                            speaker: resolvedSpeaker(turn.speaker),
                            text: turn.text,
                            avatarName: resolvedSpeaker(turn.speaker),
                            layout: .live
                        )
                    }
                    if !partialOthers.isEmpty {
                        MuesliTranscriptTurn(time: nil, speaker: "Others", text: partialOthers,
                                             layout: .live, isPartial: true)
                    }
                    if !partialYou.isEmpty {
                        MuesliTranscriptTurn(time: nil, speaker: "You", text: partialYou,
                                             layout: .live, isPartial: true)
                    }
                }
                .padding(.horizontal, rem(MeetingPageMetrics.paneHeaderHorizontalPadding))
                .padding(.vertical, rem(MuesliTheme.spacing16))
            }
        }
        .background(MuesliTheme.backgroundBase)
    }

    private func resolvedSpeaker(_ label: String?) -> String {
        guard let label else { return MeetingSpeakerChip.unknownSpeaker }
        if let name = speakerNames?.displayName(for: label), name != label { return name }
        return label
    }
}

// MARK: - 12. VIEW EXTENSION
private extension View {
    func recordingControlsBackground() -> some View {
        padding(rem(4))
            .background(MuesliTheme.backgroundRaised)
            .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
            .overlay(
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
            )
    }

    @ViewBuilder
    func manualNotesEditorChrome(compact: Bool) -> some View {
        if compact {
            self
        } else {
            clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                .overlay(
                    RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                        .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                )
        }
    }
}

// MARK: - 13. MARQUEE TITLE TEXT FIELD
struct MarqueeTitleTextField: View {
    @Binding var text: String
    // A point size for MuesliTheme.font(size:), which applies the zoom itself.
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

    private var titleFont: Font { MuesliTheme.font(size: titleSize, weight: titleWeight) }

    var body: some View {
        // AppKit clips the custom font in the unfocused field cell, while its
        // focused editor renders correctly. Use SwiftUI text for presentation
        // and keep the native field mounted for focus, selection, and undo.
        TextField("Meeting Title", text: $text)
            .font(titleFont)
            .tracking(titleTracking)
            .foregroundStyle(isTitleFocused ? MuesliTheme.textPrimary : Color.clear)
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
            .padding(.vertical, rem(4))
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .leading) {
                Text(text.isEmpty ? "Meeting Title" : text)
                    .font(titleFont)
                    .tracking(titleTracking)
                    .foregroundStyle(MuesliTheme.textPrimary)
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
                withAnimation(MuesliMotion.animation(.easeOut(duration: 0.18), reduceMotion: reduceMotion)) {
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
                                .font(MuesliTheme.body())
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .frame(maxWidth: MuesliTheme.readingWidth, alignment: .leading)
                                .padding(MuesliTheme.spacing24)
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
                    .padding(.vertical, rem(MuesliTheme.spacing8))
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
        MuesliSearchHighlightLogic.terms(in: findQuery)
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
                MuesliTimeLink(time: time, verb: .play, isActive: message.id == active,
                               showsGlyph: timeAction != nil, action: timeAction)
            )
        }
        let turn = MuesliTranscriptTurn(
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
        return turn.muesliItemContextMenu(
            itemID: "transcript-bubble-\(message.id)",
            title: title,
            sections: [MuesliActionSection(id: "bubble", title: title, actions: [
                MuesliAction(id: "copy", title: "Copy", symbol: "doc.on.doc") {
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
            VStack(alignment: .leading, spacing: MuesliTheme.spacing8) {
                HStack(spacing: MuesliTheme.spacing8) {
                    findField(proxy: proxy)
                    findCounter
                    findStepButtons(proxy: proxy)
                }
                HStack(spacing: MuesliTheme.spacing8) {
                    speakerFilter
                    Spacer(minLength: 0)
                    followingIndicator(proxy: proxy)
                }
            }
            .padding(.horizontal, rem(MeetingPageMetrics.transcriptRowPadding))
            .padding(.vertical, MuesliTheme.spacing8)
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: MuesliTheme.spacing8) {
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
        MuesliSearchField(
            "Find in transcript",
            text: $findQuery,
            isFocused: $findFocused,
            accessibilityLabel: "Find in transcript",
            accessibilityIdentifier: "meeting.transcript.find",
            onSubmit: { step(forward: true, proxy: proxy) }
        )
        .padding(.horizontal, MuesliTheme.spacing8)
        .frame(width: rem(MeetingPageMetrics.transcriptSearchFieldWidth),
               height: rem(MeetingPageMetrics.transcriptSearchFieldHeight))
        .background(MuesliTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: MuesliTheme.cornerMedium)
                .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var findCounter: some View {
        if !findQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text(MuesliMatchCount.findPosition(findIndex, count: matchIDs.count))
                .font(MuesliTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .fixedSize()
        }
    }

    private func findStepButtons(proxy: ScrollViewProxy) -> some View {
        HStack(spacing: MuesliTheme.spacing4) {
            Button {
                step(forward: false, proxy: proxy)
            } label: {
                MuesliIcon(.caretUp, size: MuesliTheme.glyphMedium)
                    .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize),
                           height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
            .help("Previous match")
            .accessibilityLabel("Previous match")
            .disabled(matchIDs.isEmpty)

            Button {
                step(forward: true, proxy: proxy)
            } label: {
                MuesliIcon(.caretDown, size: MuesliTheme.glyphMedium)
                    .frame(width: rem(MeetingPageMetrics.transcriptFindButtonSize),
                           height: rem(MeetingPageMetrics.transcriptFindButtonSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.muesli(.quiet))
            .help("Next match")
            .accessibilityLabel("Next match")
            .disabled(matchIDs.isEmpty)
        }
    }

    private var speakerFilter: some View {
        MuesliMenuTrigger(
            itemID: "transcript.find.speaker",
            title: "Speaker",
            sections: [MuesliActionSection(id: "find-speaker", actions:
                [MuesliAction(id: "speaker-all", title: "All speakers", symbol: "person.2",
                              mark: findSpeaker == nil ? .on : .off) { findSpeaker = nil }]
                + TranscriptFind.speakers(in: messages).map { speaker in
                    MuesliAction(id: "speaker-\(speaker)",
                                 title: speakerNames?.displayName(for: speaker) ?? speaker,
                                 symbol: "person", mark: findSpeaker == speaker ? .on : .off) {
                        findSpeaker = speaker
                    }
                }, kind: .radio)],
            keepsSectionTitles: true,
            variant: .list
        ) {
            HStack(spacing: MuesliTheme.spacing4) {
                Text(findSpeaker.map { speakerNames?.displayName(for: $0) ?? $0 } ?? "All speakers")
                    .font(MuesliTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textSecondary)
                MuesliIcon(.caretDown, size: rem(MeetingPageMetrics.metadataIconSize))
                    .foregroundStyle(MuesliTheme.textTertiary)
            }
            .padding(.horizontal, MuesliTheme.spacing8)
            .frame(height: MuesliTheme.controlHeight)
            .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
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
                    HStack(spacing: MuesliTheme.spacing4) {
                        MuesliIcon(.waveform, size: MuesliTheme.glyphSmall)
                        Text(TranscriptFollowingState.resumeLabel)
                            .font(MuesliTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                    }
                    .foregroundStyle(MuesliTheme.accentText)
                    .frame(minHeight: MuesliTheme.controlHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.muesli(.quiet))
                .help("Resume following the transcript")
                .accessibilityLabel(TranscriptFollowingState.resumeLabel)
            } else {
                HStack(spacing: MuesliTheme.spacing4) {
                    MuesliIcon(.waveform, size: MuesliTheme.glyphSmall)
                    Text(TranscriptFollowingState.followingLabel)
                        .font(MuesliTheme.font(size: MeetingPageMetrics.transcriptFindCounterSize, weight: .medium))
                }
                .foregroundStyle(MuesliTheme.textSecondary)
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

    private var currentMatchID: Int? {
        guard let findIndex, matchIDs.indices.contains(findIndex) else { return nil }
        return matchIDs[findIndex]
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
