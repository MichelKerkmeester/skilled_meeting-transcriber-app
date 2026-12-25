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

extension PerformanceCounters.Name {
    /// The display path resolved a transcript's speaker labels for notes that stood in for one.
    static let notesTranscriptResolve = PerformanceCounters.Name(rawValue: "notesTranscriptResolve")
}

// MARK: - 2. MEETING DOCUMENT MODE
enum MeetingDocumentMode: Hashable, CaseIterable {
    case notes
    case transcript
}

/// The tabs and actions over a finished meeting's document. The row takes one form for both tabs,
/// so switching never moves the document and the tabs keep their keyboard focus: one line, one line
/// without the tab key caps, one line without the action glyphs, or the actions under the tabs. No
/// form shortens a word.
struct MeetingDocumentTabsRow: View {
    @Binding var selection: MeetingDocumentMode
    let columnWidth: CGFloat
    var isTabsDisabled = false
    /// A page with very little height closes the gaps beside the tabs before its row takes a
    /// second line.
    var isTight = false
    /// The actions of a tab. Every tab's set is asked for, because the widest one picks the form.
    let actions: (MeetingDocumentMode) -> [TranscriberPageAction]

    var body: some View {
        MeetingDocumentTabsForms(selection: $selection, isTabsDisabled: isTabsDisabled, isTight: isTight,
                                 actions: actions)
            // A short page offers the row less height than two lines of actions need.
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: columnWidth, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

/// The forms of the row over the document. They know no width, so a new one only lays them out
/// again and describes none of them.
private struct MeetingDocumentTabsForms: View {
    @Binding var selection: MeetingDocumentMode
    let isTabsDisabled: Bool
    let isTight: Bool
    let actions: (MeetingDocumentMode) -> [TranscriberPageAction]

    var body: some View {
        let _ = PerformanceCounters.count(.meetingTabsRuns)
        let allActions = Dictionary(uniqueKeysWithValues: MeetingDocumentMode.allCases.map { ($0, actions($0)) })
        let wordsOnly = allActions.mapValues { list in
            list.map { action in
                var plain = action
                plain.symbol = nil
                return plain
            }
        }
        return ViewThatFits(in: .horizontal) {
            oneLine(showsKeyCaps: true, allActions: allActions)
            oneLine(showsKeyCaps: false, allActions: allActions)
            oneLine(showsKeyCaps: false, allActions: wordsOnly)
            // The shared block keeps the rule under the tab line and gives wrapped actions the line below it.
            TranscriberUnderlineTabsBlock(
                options: MeetingDocumentMode.allCases, selection: $selection,
                accessibilityLabel: "Notes or transcript",
                title: { $0 == .notes ? "Notes" : "Transcript" },
                shortcut: { $0 == .notes ? MeetingDetailShortcuts.notes : MeetingDetailShortcuts.transcript },
                isTabsDisabled: isTabsDisabled
            ) { isUnderTabs in
                actionSlot(alignment: isUnderTabs ? .leading : .trailing, allActions: allActions)
            }
        }
    }

    private func oneLine(showsKeyCaps: Bool, allActions: [MeetingDocumentMode: [TranscriberPageAction]]) -> some View {
        let gap = isTight ? TranscriberTheme.spacing8 : TranscriberTheme.spacing12
        return HStack(alignment: .center, spacing: gap) {
            tabs(showsKeyCaps: showsKeyCaps)
            Spacer(minLength: isTight ? 0 : TranscriberTheme.spacing8)
            actionSlot(alignment: .trailing, allActions: allActions)
        }
        .frame(height: rem(MeetingPageMetrics.tabRowHeight))
        .background(alignment: .bottom) { rule }
    }

    /// Behind the tabs, so the selected tab's underline stays on top of the rule.
    private var rule: some View {
        Rectangle()
            .fill(TranscriberTheme.listHairline)
            .frame(height: TranscriberTheme.hairline)
            .accessibilityHidden(true)
    }

    private func tabs(showsKeyCaps: Bool) -> some View {
        TranscriberUnderlineTabs(
            options: MeetingDocumentMode.allCases,
            selection: $selection,
            accessibilityLabel: "Notes or transcript",
            title: { $0 == .notes ? "Notes" : "Transcript" },
            shortcut: { $0 == .notes ? MeetingDetailShortcuts.notes : MeetingDetailShortcuts.transcript },
            showsKeyCaps: showsKeyCaps
        )
        .disabled(isTabsDisabled)
        .fixedSize(horizontal: true, vertical: false)
        .layoutPriority(1)
    }

    /// The selected tab's actions, as wide as the widest set of any tab.
    private func actionSlot(alignment: Alignment,
                            allActions: [MeetingDocumentMode: [TranscriberPageAction]]) -> some View {
        ZStack(alignment: alignment) {
            ForEach(MeetingDocumentMode.allCases.filter { $0 != selection }, id: \.self) { mode in
                actionRow(allActions[mode] ?? []).hidden()
            }
            actionRow(allActions[selection] ?? [])
        }
    }

    /// One line of actions, or two in a column that cannot hold them, so none leaves the window.
    private func actionRow(_ all: [TranscriberPageAction]) -> some View {
        let firstLine = (all.count + 1) / 2
        return ViewThatFits(in: .horizontal) {
            TranscriberPageActions(actions: all, wordInset: 0)
                .fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 0) {
                TranscriberPageActions(actions: Array(all.prefix(firstLine)),
                                       rowHeight: MeetingPageMetrics.tabRowHeight, wordInset: 0)
                TranscriberPageActions(actions: Array(all.dropFirst(firstLine)),
                                       rowHeight: MeetingPageMetrics.tabRowHeight, wordInset: 0)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
    }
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

/// Keeps the notes that a new summary is about to replace, so they can be put back.
struct MeetingRegenerateUndo: Equatable {
    private struct Copy: Equatable {
        let notes: String
        /// Whether a summary wrote these notes and nobody edited them.
        let isUntouched: Bool
    }

    /// The copies of each meeting, the one that comes back next at the end.
    private var copies: [Int64: [Copy]] = [:]
    /// What the last summary wrote for each meeting.
    private var generated: [Int64: String] = [:]

    /// Remembers what a summary wrote, to tell it from notes a person edited.
    mutating func noteGenerated(meetingID: Int64, notes: String) { generated[meetingID] = notes }

    func isUntouched(meetingID: Int64, notes: String) -> Bool { generated[meetingID] == notes }

    /// Keeps the notes a new summary is about to replace, for each meeting apart. Every edited version
    /// stays. A summary nobody touched is kept only while there is no edited one, or two summaries in a
    /// row would push the edited notes out. Blank notes are not kept: there is nothing to restore.
    mutating func capture(meetingID: Int64, notes: String) {
        guard Self.holdsText(notes) else { return }
        let copy = Copy(notes: notes, isUntouched: isUntouched(meetingID: meetingID, notes: notes))
        let edited = copies[meetingID, default: []].filter { !$0.isUntouched && $0.notes != notes }
        if copy.isUntouched {
            copies[meetingID] = edited.isEmpty ? [copy] : edited
        } else {
            copies[meetingID] = edited + [copy]
        }
    }

    /// The notes to restore for this meeting, or nil when there is nothing to restore here.
    func restorableNotes(for meetingID: Int64, currentNotes: String) -> String? {
        copies[meetingID]?.last { $0.notes != currentNotes }?.notes
    }

    /// Takes the notes that come back and puts the current ones at the far end, so the same action
    /// walks through all copies and returns to where it began.
    mutating func restore(meetingID: Int64, currentNotes: String) -> String? {
        guard let previous = restorableNotes(for: meetingID, currentNotes: currentNotes) else { return nil }
        var others = copies[meetingID, default: []].filter { $0.notes != previous && $0.notes != currentNotes }
        if Self.holdsText(currentNotes) {
            others.insert(Copy(notes: currentNotes, isUntouched: isUntouched(meetingID: meetingID, notes: currentNotes)), at: 0)
        }
        copies[meetingID] = others
        return previous
    }

    mutating func clear(meetingID: Int64) {
        copies[meetingID] = nil
        generated[meetingID] = nil
    }

    mutating func clear() {
        copies = [:]
        generated = [:]
    }

    private static func holdsText(_ notes: String) -> Bool {
        !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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
    /// on: the phrase is usually a fragment the notes were rewritten from. `myNotes` are
    /// the person's own notes beside a summary, searched last because they are not in view.
    static func locate(query: String, notes: String, transcript: String, myNotes: String = "") -> MeetingSearchLocation {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .none }
        if let range = matchRange(of: trimmed, in: notes) { return .notes(range) }
        if matchRange(of: trimmed, in: transcript) != nil { return .transcript(trimmed) }
        if let range = matchRange(of: trimmed, in: myNotes) { return .myNotes(range) }
        for word in searchableWords(in: trimmed) {
            if let range = matchRange(of: word, in: notes) { return .notes(range) }
            if matchRange(of: word, in: transcript) != nil { return .transcript(word) }
            if let range = matchRange(of: word, in: myNotes) { return .myNotes(range) }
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
    case myNotes(NSRange)
    case transcript(String)
    case none
}

// MARK: - 10. MEETING DETAIL VIEW
private struct SplitRecordingPreview: Identifiable {
    let id = UUID()
    let plan: MeetingSplitPlan
}

/// One typed change of a note, bound to the meeting and the note it was typed in.
struct MeetingNotesEdit: Equatable {
    let meetingID: Int64
    let text: String
    let source: MeetingNotesSource
    /// The AI notes this change began from. They are the only ones it may write over.
    var replacing: String? = nil

    /// The controller keeps typed notes itself until they are stored, so those always count as saved.
    @MainActor @discardableResult
    func save(with controller: TranscriberController) -> MeetingEditSave {
        switch source {
        case .manual:
            controller.updateMeetingManualNotes(id: meetingID, notes: text)
            return .saved
        case .summary:
            return controller.updateMeetingNotes(id: meetingID, notes: text, replacing: replacing)
        }
    }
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
    /// Keeps the meeting page shells' run counts apart from other pages and other hosts.
    let counterScope: String
    /// Filters the Meetings browser to one of the header people and returns to the list.
    var onFilterPerson: ((MeetingParticipantDraft) -> Void)? = nil
    /// Opens a place of the path in the browser around the page, which drops its old selection.
    var onOpenPlace: ((MeetingsFolderLocation) -> Void)? = nil
    @Environment(\.usesCompactQuickNotes) private var usesCompactQuickNotes
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @Environment(\.meetingsListOpenPanelQuery) private var openPanelQuery
    @Environment(\.meetingsListOpenPanelPage) private var openPanelPageID
    @State private var panel = TranscriberActionPanelState()
    @State private var pathFocused = false
    /// The recording bar's frame in the window, read while a recording holds Stop in sight.
    @State private var recordingBarFrame: CGRect?
    @State private var toast: String?
    @State private var toastActionLabel: String?
    @State private var toastAction: (() -> Void)?
    @State private var toastGeneration = 0
    @State private var splitPreview: SplitRecordingPreview?
    @State private var isSplitting = false
    @State private var renameText = ""
    @State private var showRename = false
    @State private var showsPeopleSheet = false
    @State private var panelNewFolder = false
    @State private var panelNewFolderName = ""
    @State private var peopleNames: [String] = []
    @State private var speakerNameChanges = 0
    @State private var showsMyNotes = false
    /// Whether the own notes of an import, which stand above its summary, are unfolded.
    @State private var showsImportedNotes = false
    /// Whether the notes editor stays for this visit, also when its notes are empty. Add notes opens it,
    /// and an edit keeps it, so a deletion by mistake can be undone and the next key has a place to go.
    @State private var addingNotes = false
    /// Whether the summary was edited on this page. One that was emptied then shows as empty, and the
    /// transcript that stands in for a missing summary does not take its place in the editor.
    @State private var summaryEdited = false
    /// The My notes editor on screen, which takes Mark this moment as an edit of its own.
    @State private var manualNotesEditor = NotesEditorHandle()
    /// The AI notes editor on screen, so Undo and Redo in the page bar reach it as well.
    @State private var summaryEditor = NotesEditorHandle()
    /// The notes editor Undo and Redo work on, nil while the page shows none.
    @State private var historySession: NotesBlockEditorSession?
    @State private var notesHistory: NotesHistoryState?
    /// The page width in points, read from the page container for the wide and narrow rules. The
    /// finished page follows the width through small followers and does not read this value, so
    /// only the other pages keep it exact.
    @State private var pageContentWidth: CGFloat = 0
    /// The width class the page's own value depends on. It moves only when a breakpoint is crossed.
    @State private var pageWidthClass: MeetingPageWidthClass
    /// The page height in points, so a short window gives a live meeting's rows less room.
    @State private var pageContentHeight: CGFloat = 0
    /// The height under the action bar, and where a finished page's document starts in it.
    @State private var pageViewportHeight: CGFloat = 0
    @State private var documentTop: CGFloat = 0
    @State private var transcriptEditorTextHeight: CGFloat = 0
    /// The live notes and transcript layout chosen in the recording path bar.
    @State private var recordingLayout: RecordingLayoutMode = .sideBySide
    /// The pane picked on a narrow page. It leaves the wide choice above as it was.
    @State private var narrowPane: RecordingLayoutMode?
    /// The words a notes search landed on, drawn through the shared highlight on the notes text.
    @State private var notesSearchTerms: [String] = []
    /// The source time a decision, chapter or note time link asked the transcript to reveal.
    @State private var transcriptSeekRequest: TranscriptSeekRequest?
    @State private var transcriptSeekSerial = 0
    /// The playing turn or the current match, which Add to notes above the transcript quotes.
    @State private var quoteTurn: TranscriptQuoteTurn?
    /// The meeting whose transcript was opened. A page that only shows its notes never builds the
    /// transcript, and an opened one stays built, so its place is kept.
    @State private var transcriptBuiltFor: Int64?
    /// The People, Chapters and In folder sections of the finished meeting rail.
    @State private var contextRail = ContextRailModel()
    /// The meeting the rail was read for. Until it is the shown one, the rail keeps its room empty.
    @State private var contextRailMeetingID: Int64?
    /// The follow-up thread of the shown meeting.
    @State private var meetingLinks = MeetingLinks()
    /// True once the people of the shown meeting were read, so Add people never flashes first.
    @State private var peopleLoaded = false
    @Environment(\.meetingPlayerRenderPreview) private var playerRenderPreview
    @Environment(\.meetingRecordingElapsedText) private var recordingElapsedText
    @Environment(\.meetingPageRenderDocumentMode) private var renderDocumentMode
    @Environment(\.meetingPageRenderShowsMyNotes) private var renderShowsMyNotes
    @Environment(\.meetingPageRenderShowsScreenVideo) private var renderShowsScreenVideo
    @Environment(\.meetingRecordingRenderPane) private var renderRecordingPane
    @Environment(\.meetingNotesEditorRender) private var notesEditorRender
    @Environment(\.meetingManualNotesEditorRender) private var manualNotesEditorRender
    private var isInProgress: Bool { meeting?.status == .recording || meeting?.status == .processing }
    @State private var isSummarizing = false
    private var isRetranscribing: Bool {
        guard let id = meeting?.id else { return false }
        return appState.meetingRetranscriptions[id]?.isRunning == true
    }
    private var isEditingTranscript: Bool { transcriptEdit != nil }
    @State private var editableTitle: String
    @State private var editableNotes: String
    @State private var editableTranscript: String
    @State private var editableManualNotes: String
    @State private var loadedMeetingID: Int64?
    @State private var manualNotesSaveStatus: ManualNotesSaveStatus = .saved
    @State private var notesSaveStatus: NotesSavedStatus = .saved
    /// The edit that waits for its save, with the note it belongs to.
    @State private var pendingNotesEdit: MeetingNotesEdit?
    @State private var notesSaveReadbackTask: DispatchWorkItem?
    @State private var pendingTemplateID: String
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
    /// The recordings of the open meeting, one for each session, and the one the player shows.
    @State private var recordingParts: (meetingID: Int64, parts: [MeetingRecordingPart])?
    @State private var chosenRecordingPart: String?
    /// The meeting whose screen recording was opened with Show video.
    @State private var openScreenVideoMeetingID: Int64?
    /// The recording the player could not read, so its times stop offering to play.
    @State private var unreadableRecordingPath: String?
    @State private var titleSaveTask: DispatchWorkItem?
    @State private var notesSaveTask: DispatchWorkItem?
    @State private var transcriptSaveTask: DispatchWorkItem?
    @State private var manualNotesSaveStatusTask: DispatchWorkItem?
    @State private var summaryErrorMessage: String?
    @State private var retranscriptionErrorMessage: String?
    @State private var untranscribedRecording: String?
    /// True once the store says that the recording holds only a part of the transcript.
    @State private var recordingHoldsOnlyAPart = false
    @State private var pendingRetranscriptionModel: MeetingFinalModel?
    @State private var retranscriptionWarning: String?
    @State private var showDeleteConfirmation = false
    @State private var transcriptResummaryPromptMeetingID: Int64?
    /// The open transcript edit, with the stored text it may replace.
    @State private var transcriptEdit: TranscriptEdit?
    @State private var transcriptEditHadStructuredNotes = false
    @State private var showFolderPopover = false
    @State private var showNewFolderPrompt = false
    /// A picker choice waiting for the name of the new person it creates.
    @State private var pendingSpeakerPick: TranscriptSpeakerPick?
    @State private var newSpeakerName = ""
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
        onFilterPerson: ((MeetingParticipantDraft) -> Void)? = nil,
        onOpenPlace: ((MeetingsFolderLocation) -> Void)? = nil,
        initialPageSize: CGSize = .zero,
        counterScope: String = ""
    ) {
        self.meeting = meeting
        self.controller = controller
        self.appState = appState
        self.onBack = onBack
        self.backLabel = backLabel
        self.chrome = chrome
        self.extraActions = extraActions
        self.counterScope = counterScope
        self.onFilterPerson = onFilterPerson
        self.onOpenPlace = onOpenPlace
        _pageContentWidth = State(initialValue: initialPageSize.width)
        _pageWidthClass = State(initialValue: MeetingPageWidthClass(width: initialPageSize.width,
                                                                   factor: TranscriberTheme.zoom.factor))
        _pageContentHeight = State(initialValue: initialPageSize.height)
        let sourceTarget = appState.meetingChatDocumentTarget
        let initialTemplateID = meeting.map { controller.meetingTemplateSnapshot(for: $0).id } ?? controller.defaultMeetingTemplate().id
        _editableTitle = State(initialValue: meeting.map { controller.typedMeetingTitle(for: $0) } ?? "")
        // A chat source of the typed notes opens those notes, so the passage it names is in view.
        let opensOwnNotes = meeting.map { Self.opensOwnNotes(for: $0, source: sourceTarget?.citation) } ?? false
        let opensMyNotes = opensOwnNotes && meeting?.source == .meeting
        _showsMyNotes = State(initialValue: opensMyNotes)
        _showsImportedNotes = State(initialValue: opensOwnNotes && meeting?.source == .granolaImport)
        _editableNotes = State(initialValue: meeting.map { Self.notesContent(for: $0, showsMyNotes: opensMyNotes) } ?? "")
        _editableTranscript = State(initialValue: meeting?.rawTranscript ?? "")
        _editableManualNotes = State(initialValue: meeting.map { controller.typedManualNotes(for: $0) } ?? "")
        _loadedMeetingID = State(initialValue: meeting?.id)
        _pendingTemplateID = State(initialValue: initialTemplateID)
        if let sourceTarget, let meeting, sourceTarget.citation.meetingID == meeting.id {
            _documentMode = State(initialValue: sourceTarget.showsTranscript ? .transcript : .notes)
        } else {
            _documentMode = State(initialValue: meeting.map(Self.defaultDocumentMode(for:)) ?? .notes)
        }
    }

    var body: some View {
        let _ = PerformanceCounters.count(.meetingPageRuns, scope: counterScope)
        meetingDocument
            // Command F reaches a running recording as well, but only a finished meeting
            // has a transcript to search, so the others keep their current document.
            .onChange(of: appState.transcriptFindRequest) { _, _ in focusTranscriptFind() }
            .onChange(of: meeting?.rawTranscript) { _, _ in
                if let meeting { leaveOutdatedTranscriptEdit(meetingID: meeting.id) }
            }
            // The text of an open editor is out of date then, and the window offers what was typed in it.
            .onChange(of: appState.supersededMeetingEdits) { _, _ in
                guard transcriptEdit?.isSuperseded == true, let meeting else { return }
                endTranscriptEditing()
                syncLocalState(with: controller.storedMeeting(id: meeting.id) ?? meeting)
            }
            .onChange(of: appState.meetingChatDocumentTarget?.citation) { _, _ in
                if let meeting { applyChatSource(for: meeting) }
            }
            // The recording on this page draws its refused mode in its bar or under it, so the page
            // bar keeps its name. A refusal of a recording elsewhere is named there.
            .onChange(of: appState.meetingCaptureModeSwitch.notice, initial: true) { _, notice in
                if let notice, meeting.flatMap({ refusedMode(for: $0) }) == nil { showToast(notice) }
            }
    }

    private var meetingDocument: some View {
        Group {
            if let meeting {
                pageAlerts(pageKeyboard(
                    VStack(alignment: .leading, spacing: 0) {
                        meetingPageContent(meeting)
                    }
                    // A part that cannot shrink any further overflows alone and never widens the page.
                    .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
                    .modifier(MeetingPageWidthPublisher(
                        initialWidth: pageContentWidth,
                        status: meeting.status,
                        onWidth: { width in
                            if meeting.status != .completed, abs(pageContentWidth - width) > 0.5 {
                                pageContentWidth = width
                            }
                        },
                        onHeight: { height in
                            if abs(pageContentHeight - height) > 0.5 { pageContentHeight = height }
                        },
                        onWidthClass: { widthClass in
                            if pageWidthClass != widthClass { pageWidthClass = widthClass }
                        }
                    )),
                    meeting: meeting), meeting: meeting)
                .task(id: "\(meeting.id)-\(speakerNameChanges)-\(appState.folders.count)-\(meeting.formattedNotes.count)-\(showsMyNotes)") {
                    await loadContextRail(for: meeting)
                }
                .onAppear {
                    if let renderDocumentMode { documentMode = renderDocumentMode }
                    if renderShowsMyNotes { showsMyNotes = true }
                    if renderShowsScreenVideo { openScreenVideoMeetingID = meeting.id }
                    if let renderRecordingPane { narrowPane = renderRecordingPane }
                    retryRefusedNotes(for: meeting)
                }
                .onChange(of: meeting.id) { _, _ in
                    leaveNotesSave()
                    searchHighlight = nil
                    searchFindQuery = nil
                    syncLocalState(with: meeting)
                }
                .onChange(of: meeting.status) { _, status in
                    if status == .completed { keepWritingInMyNotes(meeting) }
                    // What Undo would put back belongs to the meeting as it was before this recording.
                    if status == .recording || status == .processing {
                        if toastActionLabel == "Undo" { withdrawToast() }
                        closeEditors(for: meeting)
                    }
                    syncLocalState(with: meeting)
                }
                .onChange(of: meeting.manualNotes) { _, _ in
                    syncManualNotesState(with: meeting)
                }
                .onChange(of: appState.meetingRetranscriptions[meeting.id]?.phase) { _, phase in
                    if phase == .completed { showFinishedPass(meetingID: meeting.id) }
                }
                .onChange(of: showsMyNotes) { _, _ in
                    flushPendingNotesSave()
                    editableNotes = shownNotes(for: controller.meeting(id: meeting.id) ?? meeting)
                    notesSaveStatus = .saved
                }
                .onChange(of: documentMode) { previous, current in
                    if previous == .notes, current != .notes {
                        flushPendingNotesSave()
                        // An empty My notes has nothing to come back to, so Notes opens the summary.
                        if showsMyNotes, !editableNotes.contains(where: { !$0.isWhitespace }) {
                            showsMyNotes = false
                            addingNotes = false
                        }
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    flushPendingNotesSave()
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                    flushPendingNotesSave()
                }
                .onDisappear {
                    leaveNotesSave()
                    controller.meetingModels.transcriptEditorClosed(meetingID: meeting.id)
                }
                .task(id: "\(meeting.id)-\(meeting.status.rawValue)-\(meeting.savedRecordingPath ?? "")-\(meeting.rawTranscript.utf8.count)-\(appState.sessionRecordingsRevision)") {
                    untranscribedRecording = controller.untranscribedRecording(of: meeting)
                    recordingHoldsOnlyAPart = !controller.recordingHoldsTranscript(of: meeting)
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
            get: { pendingRetranscriptionModel != nil },
            set: { if !$0 { pendingRetranscriptionModel = nil } }
        ), titleVisibility: .visible) {
            Button("Re-transcribe") {
                if let model = pendingRetranscriptionModel, let meeting { startRetranscription(of: meeting, model: model) }
                pendingRetranscriptionModel = nil
            }
            Button("Cancel", role: .cancel) { pendingRetranscriptionModel = nil }
        } message: {
            Text((retranscriptionWarning.map { $0 + " " } ?? "")
                + (pendingRetranscriptionModel.map { MeetingModelCopy.rerunIntro($0) + " " } ?? "") + "Replaces the transcript and regenerates notes from the saved audio. Written notes are retained. In a resumed meeting only the text of the session in this recording is replaced, or added when it has none yet. Audio that was not saved cannot be recovered. Processing continues while you navigate elsewhere, but not after quitting \(AppIdentity.displayName).")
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
        .alert(MeetingDeleteCopy.title, isPresented: $showDeleteConfirmation, presenting: meeting) { meeting in
            Button(MeetingDeleteCopy.button, role: .destructive) { controller.deleteMeeting(id: meeting.id) }
            Button("Cancel", role: .cancel) {}
        } message: { meeting in
            Text(MeetingDeleteCopy.message(meetingTitle: meeting.title))
        }
    }

    private var metadataDivider: some View {
        Rectangle()
            .fill(TranscriberTheme.surfaceBorder)
            .frame(width: TranscriberTheme.hairline, height: rem(MeetingPageMetrics.metadataRuleHeight))
            .accessibilityHidden(true)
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
            notes: Self.notesDisplayContent(for: meeting, speakerNames: shownNames?.names ?? [:]),
            transcript: meeting.rawTranscript,
            myNotes: Self.ownNotesBesideSummary(of: meeting)
        )
        switch location {
        case .myNotes(let range):
            searchHighlight = range
            notesSearchTerms = TranscriberSearchHighlightLogic.terms(in: target.query)
            searchFindQuery = nil
            showOwnNotes(of: meeting)
            documentMode = .notes
        case .notes(let range):
            showsMyNotes = false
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

    /// A chat source clicked while its meeting is already open moves the page to it, as opening the page does.
    private func applyChatSource(for meeting: MeetingRecord) {
        guard let target = citationTarget(for: meeting) else { return }
        showsMyNotes = false
        if Self.opensOwnNotes(for: meeting, source: target.citation) { showOwnNotes(of: meeting) }
        documentMode = target.showsTranscript ? .transcript : .notes
    }

    /// Brings the person's own notes into view: behind the switch, or in the section of an import.
    private func showOwnNotes(of meeting: MeetingRecord) {
        showsMyNotes = meeting.source == .meeting
        showsImportedNotes = meeting.source == .granolaImport
    }

    /// A finished meeting opens on its AI notes. Someone who is still writing in My notes at that moment stays
    /// there, or the rest of the sentence would go nowhere. The switch above the notes leads to the AI notes.
    private func keepWritingInMyNotes(_ meeting: MeetingRecord) {
        guard manualNotesEditor.isWriting, meeting.source == .meeting else { return manualNotesEditor.forgetKeyboard() }
        showsMyNotes = true
        addingNotes = true
        documentMode = .notes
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

    /// Whether another meeting records while this page still says recording, after a status that
    /// could not be written. The page then offers nothing that would steer the other meeting.
    private func recordsAnotherMeeting(_ meeting: MeetingRecord) -> Bool {
        MeetingsRecordingOwnership.recordsAnother(than: meeting.id, recordingID: appState.recordingMeetingID)
    }

    private func isPreparingThisMeeting(_ meeting: MeetingRecord) -> Bool {
        meeting.status == .recording
            && appState.isMeetingStarting
            && !appState.isMeetingRecording
    }

    private func beginSummary(for meeting: MeetingRecord, summaryConfig: AppConfig? = nil) {
        guard !isSummarizing else { return }
        isSummarizing = true
        let completion: (Result<Void, Error>) -> Void = { [meeting] result in
            isSummarizing = false
            switch result {
            case .success:
                refreshLocalState(meetingID: meeting.id)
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
    private func editButton(for meeting: MeetingRecord, isEditingTranscript: Bool, isSplitting: Bool) -> some View {
        iconButton(
            isEditingTranscript ? "checkmark.circle" : "pencil",
            label: isEditingTranscript ? "Done" : "Edit transcript"
        ) {
            toggleEditing(for: meeting)
        }
        .disabled((isRetranscribing || isSplitting) && !isEditingTranscript)
    }

    private func toggleEditing(for meeting: MeetingRecord) {
        if let edit = transcriptEdit {
            transcriptSaveTask?.cancel()
            transcriptSaveTask = nil
            controller.setWaitingTranscriptSave(id: meeting.id, nil)
            edit.typed = editableTranscript
            let shouldPromptForResummary = Self.shouldPromptForTranscriptResummary(
                hadStructuredNotes: transcriptEditHadStructuredNotes,
                originalTranscript: edit.original,
                editedTranscript: editableTranscript
            )
            let outcome = controller.saveTranscriptEdit(edit)
            guard outcome != .refused else {
                showToast("The transcript could not be saved now. Your edit stays open.")
                return
            }
            endTranscriptEditing()
            refreshLocalState(meetingID: meeting.id)
            if outcome == .saved, shouldPromptForResummary {
                transcriptResummaryPromptMeetingID = meeting.id
            }
        } else if documentMode == .transcript, !isRetranscribing, !isSplitting {
            // An Undo offered before would change the transcript under an open editor.
            if toastActionLabel == "Undo" { withdrawToast() }
            // The stored text, because an edit of an older row could not be saved.
            let edit = controller.beginTranscriptEdit(of: meeting)
            editableTranscript = edit.typed
            transcriptEdit = edit
            transcriptEditHadStructuredNotes = (controller.storedMeeting(id: meeting.id) ?? meeting).notesState == .structuredNotes
            controller.meetingModels.editedTranscriptID = meeting.id
        }
    }

    private func endTranscriptEditing() {
        transcriptSaveTask?.cancel()
        transcriptSaveTask = nil
        if let edit = transcriptEdit { controller.meetingModels.transcriptEditorClosed(meetingID: edit.meetingID) }
        transcriptEdit = nil
        transcriptEditHadStructuredNotes = false
    }

    /// Closes what was opened on the finished meeting once it records or processes again. An editor or a
    /// split plan left open would come back after the stop and put the older text over the newer one.
    private func closeEditors(for meeting: MeetingRecord) {
        let reason = Self.closedEditorReason(for: meeting.status)
        if let edit = transcriptEdit, edit.meetingID == meeting.id {
            edit.typed = editableTranscript
            endTranscriptEditing()
            controller.closeTranscriptEdit(edit)
            showToast("Transcript editor closed because \(reason)")
        }
        if splitPreview != nil {
            splitPreview = nil
            showToast("Split closed because \(reason)")
        }
        transcriptResummaryPromptMeetingID = nil
    }

    static func closedEditorReason(for status: MeetingStatus) -> String {
        status == .recording ? "this meeting records again" : "this meeting is being processed"
    }

    /// Compares the open editor with a transcript that something else wrote, as an undone split, a new
    /// transcription or a sync does. An untouched editor takes the new text. A correction holds the whole
    /// text from before, so it is not saved over the change. The edit ends and the window offers its text.
    private func leaveOutdatedTranscriptEdit(meetingID: Int64) {
        // Read from the store, because a loaded row can be older than the text it stands for.
        guard loadedMeetingID == meetingID, let edit = transcriptEdit, edit.meetingID == meetingID,
              let current = controller.storedMeeting(id: meetingID), current.rawTranscript != edit.stored else { return }
        edit.typed = editableTranscript
        if edit.follow(current.rawTranscript) {
            transcriptEditHadStructuredNotes = current.notesState == .structuredNotes
            editableTranscript = current.rawTranscript
            return
        }
        guard current.status != .recording, current.status != .processing else { return }
        controller.setWaitingTranscriptSave(id: meetingID, nil)
        guard controller.saveTranscriptEdit(edit) == .superseded else { return }
        endTranscriptEditing()
        editableTranscript = current.rawTranscript
    }

    /// A second pass over the recording: its progress while it runs, and how it ended.
    @ViewBuilder
    private func retranscriptionStatus(for meeting: MeetingRecord) -> some View {
        if let job = appState.meetingRetranscriptions[meeting.id] {
            let notice = MeetingRetranscriptionNotice(job)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                if job.isRunning {
                    TranscriberNotice(style: .progress, presentation: .progressBanner, title: notice.title,
                                      message: notice.message, statusRows: notice.rows, actionTitle: "Cancel",
                                      action: { controller.cancelMeetingRetranscription(id: meeting.id) },
                                      help: "Stop the new transcription and keep the present transcript")
                    if !job.preview.isEmpty {
                        Text(job.preview)
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .lineLimit(3)
                    }
                } else {
                    // A second try would write over the text that is being corrected, so it waits for Done.
                    let canRetry = notice.style == .failure && !isEditingTranscript
                        && appState.meetingModels.retryModelIDs[meeting.id] != nil
                    let dismiss = { controller.dismissFinalPass(meetingID: meeting.id) }
                    if canRetry {
                        TranscriberNotice(style: notice.style, title: notice.title, message: notice.message,
                                          actionTitle: "Try again",
                                          action: { controller.retryFinalPass(meetingID: meeting.id) },
                                          secondaryActionTitle: "Dismiss", secondaryAction: dismiss)
                    } else {
                        TranscriberNotice(style: notice.style, title: notice.title, message: notice.message,
                                          actionTitle: "Dismiss", action: dismiss)
                    }
                }
                if let warning = job.warning {
                    TranscriberNotice(style: .warning, message: warning)
                        .accessibilityIdentifier("meeting.retranscription.diarizationWarning")
                }
            }
            .padding(.vertical, TranscriberTheme.spacing12)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("meeting.retranscription.status")
        }
    }

    /// A failed meeting whose sound was saved offers its one way back, with the recording to hear
    /// under it. A new attempt or a refused start says more, so the words step aside for either.
    @ViewBuilder
    private func recordingRecovery(for meeting: MeetingRecord, columnWidth: CGFloat) -> some View {
        if Self.showsRecordingRecoveryAction(for: meeting), let path = savedRecordingPath(for: meeting) {
            VStack(spacing: 0) {
                if appState.meetingRetranscriptions[meeting.id] == nil,
                   appState.meetingStartFailure?.meetingID != meeting.id {
                    TranscriberNotice(style: .failure, title: "Transcription failed",
                                      message: "The recording is saved. Transcribe it again to get the transcript and notes.",
                                      actionTitle: "Re-transcribe",
                                      actionIsEnabled: controller.canRetranscribeMeeting(meeting),
                                      action: { openPanelPage(.retranscribe, title: "Re-transcribe", meeting: meeting) },
                                      help: "Choose a model for the saved recording")
                        .padding(.top, playerTopMargin)
                        .accessibilityIdentifier("meeting.recording.recovery")
                }
                MeetingPlayerCard(recordingPath: path, playback: playback, isShort: pageIsShort)
                    .padding(.top, playerTopMargin)
                    .padding(.bottom, playerBottomMargin)
            }
            .frame(width: columnWidth)
        }
    }

    private func startRetranscription(of meeting: MeetingRecord, model: MeetingFinalModel? = nil, recordingURL: URL? = nil) {
        controller.retranscribe(
            meeting: controller.meeting(id: meeting.id) ?? meeting, model: model, recordingURL: recordingURL
        ) { result in
            if case .failure(let error) = result, appState.meetingRetranscriptions[meeting.id] == nil {
                retranscriptionErrorMessage = error.localizedDescription
            }
        }
    }

    /// Tells that a resumed part was recorded and is not in the transcript, which nothing else on the
    /// page shows. The button adds its text as a session of its own.
    @ViewBuilder
    private func untranscribedPartNotice(for meeting: MeetingRecord) -> some View {
        if let path = untranscribedRecording, meeting.status == .completed,
           appState.meetingRetranscriptions[meeting.id]?.isRunning != true {
            TranscriberNotice(
                style: .warning,
                title: "A resumed part has no text yet",
                message: "Its audio was kept.",
                actionTitle: "Transcribe this part",
                actionIsEnabled: controller.canRetranscribeMeeting(meeting) && !isEditingTranscript,
                action: { startRetranscription(of: meeting, recordingURL: URL(fileURLWithPath: path)) }
            )
            .padding(.vertical, TranscriberTheme.spacing12)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("meeting.untranscribedPart")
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

    /// The row above the transcript while it is edited, with Done.
    private func editToolbar(for meeting: MeetingRecord, isEditingTranscript: Bool, isSplitting: Bool) -> some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            Spacer(minLength: 0)
            editButton(for: meeting, isEditingTranscript: isEditingTranscript, isSplitting: isSplitting)
            TranscriberShortcutHint(shortcut: MeetingDetailShortcuts.edit)
        }
        .frame(maxWidth: TranscriberTheme.pageMaxWidth)
    }

    /// The row above the notes: the choice between the summary and the person's own notes, and the
    /// chapters of a summary while no right column lists them.
    @ViewBuilder
    private func notesHeaderRow(for meeting: MeetingRecord, chapters: [ContextRailModel.Chapter],
                                showsMyNotes: Bool, summaryEdited: Bool,
                                recordingSelection: MeetingRecordingSelection,
                                unreadableRecordingPath: String?) -> some View {
        if Self.showsNotesSwitch(for: meeting, showsMyNotes: showsMyNotes, summaryEdited: summaryEdited) || !chapters.isEmpty {
            HStack(spacing: TranscriberTheme.spacing12) {
                notesSourceSwitch(for: meeting, sharesRow: !chapters.isEmpty,
                                  showsMyNotes: showsMyNotes, summaryEdited: summaryEdited)
                if !chapters.isEmpty {
                    chaptersChip(chapters, meeting: meeting,
                                 showsMyNotes: showsMyNotes, recordingSelection: recordingSelection,
                                 unreadableRecordingPath: unreadableRecordingPath)
                }
            }
        }
    }

    private func chaptersChip(_ chapters: [ContextRailModel.Chapter], meeting: MeetingRecord,
                              showsMyNotes: Bool, recordingSelection: MeetingRecordingSelection,
                              unreadableRecordingPath: String?) -> some View {
        let title = "Chapters · \(chapters.count)"
        let plays = recordingCanPlay(meeting, showsMyNotes: showsMyNotes,
                                     selection: recordingSelection,
                                     unreadableRecordingPath: unreadableRecordingPath)
        let actions = chapters.map { chapter in
            TranscriberAction(id: "chapter-\(chapter.id)",
                              title: "\(chapter.timeLabel)  \(chapter.title)",
                              symbol: plays ? "play.fill" : "text.alignleft") {
                seekToSourceTime(chapter.timeLabel, meeting: meeting)
            }
        }
        return TranscriberMenuTrigger(itemID: "meeting.chapters.\(meeting.id)", title: title,
                                      sections: [TranscriberActionSection(id: "chapters", actions: actions)],
                                      help: plays ? "Play from a chapter" : "Go to a chapter", variant: .list) {
            TranscriberScopeChipLabel(title: title)
                .monospacedDigit()
                .transcriberScopeChip()
        }
        .fixedSize()
        .accessibilityIdentifier("meeting.notes.chapters")
    }

    /// Segments stand 30 high alone in their row and 28 beside another control.
    @ViewBuilder
    private func notesSourceSwitch(for meeting: MeetingRecord, sharesRow: Bool,
                                   showsMyNotes: Bool, summaryEdited: Bool) -> some View {
        if Self.showsNotesSwitch(for: meeting, showsMyNotes: showsMyNotes, summaryEdited: summaryEdited) {
            TranscriberSegmentedControl(
                options: [false, true],
                selection: $showsMyNotes,
                accessibilityLabel: "Notes shown",
                selectedKind: .tinted,
                size: sharesRow ? .control(.regular) : .regular,
                title: { $0 ? "My notes" : "AI notes" }
            )
            .fixedSize()
            .accessibilityIdentifier("meeting.notes.sourceSwitch")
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
            .frame(minHeight: TranscriberTheme.controlHeight)
        }
        .buttonStyle(.transcriber(.secondary))
    }

    private func folderPillSections(for meeting: MeetingRecord) -> [TranscriberActionSection] {
        TranscriberFolderSections.sections(idPrefix: "meeting-pill", folders: appState.folders,
                                      selected: meeting.folderID, omittingCurrent: true, onPick: { folderID, _ in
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

    /// The unsaved text Copy has to take in place of the stored one, or nil when both agree.
    private func activeCopyEdit(for meeting: MeetingRecord) -> String? {
        if showsManualNotesEditor(for: meeting) { return editableManualNotes }
        switch documentMode {
        case .notes:
            return Self.copiesShownNotes(isSaving: notesSaveStatus == .saving, summaryEdited: summaryEdited,
                                         hasRefusedEdit: controller.refusedNotesEdit(id: meeting.id) != nil)
                ? notesInEditor(for: meeting) : nil
        case .transcript:
            return isEditingTranscript ? editableTranscript : nil
        }
    }

    /// Whether Copy takes the notes as the page shows them and not as they are stored. An edit the store
    /// refused stays on the page, also after the label went back to Saved.
    static func copiesShownNotes(isSaving: Bool, summaryEdited: Bool, hasRefusedEdit: Bool) -> Bool {
        isSaving || summaryEdited || hasRefusedEdit
    }

    /// True while a recording shows its transcript and no notes, which the bar's title, Copy and the
    /// panel follow.
    private func showsOnlyLiveTranscript(_ meeting: MeetingRecord) -> Bool {
        meeting.status == .recording && shownRecordingLayout == .transcriptOnly
    }

    private func activeCopyText(for meeting: MeetingRecord) -> String {
        if showsOnlyLiveTranscript(meeting) {
            return LiveTranscriptCopyContent.text(
                transcript: MeetingResumePolicy.combinedResumeTranscript(prior: meeting.rawTranscript, new: appState.liveMeetingTranscript),
                partialYou: appState.liveMeetingPartialYou, partialOthers: appState.liveMeetingPartialOthers)
        }
        if meeting.status == .recording || meeting.status == .processing { return editableManualNotes }
        return Self.copyContent(for: meeting, content: showsManualNotesEditor(for: meeting) ? .notes : documentMode,
                                editedText: activeCopyEdit(for: meeting),
                                speakerNames: controller.speakerDisplayNames(meetingID: meeting.id),
                                showsMyNotes: showsMyNotes)
    }

    /// Whether Copy has any words to take, which the bar, the panel row and the key all ask.
    /// A live transcript answers at the press: asked here, every spoken word would draw the page again.
    private func canCopy(_ meeting: MeetingRecord) -> Bool {
        if showsOnlyLiveTranscript(meeting) { return true }
        return Self.hasCopyContent(for: meeting, content: showsManualNotesEditor(for: meeting) ? .notes : documentMode,
                                   editedText: activeCopyEdit(for: meeting), showsMyNotes: showsMyNotes)
    }

    /// True when the text Copy takes has a word in it. The metadata header and a title standing in
    /// for missing notes are not words of the meeting.
    static func hasCopyContent(
        for meeting: MeetingRecord,
        content: MeetingDocumentMode,
        editedText: String? = nil,
        citation: MeetingChatCitation? = nil,
        showsMyNotes: Bool = false
    ) -> Bool {
        let text: String
        if let editedText {
            text = editedText == "# \(meeting.title)" ? "" : editedText
        } else if content == .transcript {
            text = meeting.rawTranscript
        } else if usesManualNotes(for: meeting, citation: citation, showsMyNotes: showsMyNotes) {
            text = meeting.manualNotes
        } else if meeting.source == .granolaImport || meeting.notesState == .structuredNotes {
            text = meeting.formattedNotes
        } else {
            text = meeting.rawTranscript
        }
        return text.contains { !$0.isWhitespace }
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
        hasPendingTemplateChange(for: meeting, pendingTemplateID: pendingTemplateID)
    }

    private func hasPendingTemplateChange(for meeting: MeetingRecord, pendingTemplateID: String) -> Bool {
        resolvedPendingTemplateDefinition(for: meeting, pendingTemplateID: pendingTemplateID).id
            != controller.meetingTemplateSnapshot(for: meeting).id
    }

    static func notesContent(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation? = nil,
        showsMyNotes: Bool = false
    ) -> String {
        notesContent(for: meeting, citation: citation, transcript: meeting.rawTranscript, showsMyNotes: showsMyNotes)
    }

    /// What the notes editor of a finished meeting holds. It keeps the notes it was opened for until the
    /// person switches, so notes that were emptied stay empty and never turn into the other notes.
    static func editorNotes(for meeting: MeetingRecord, showsMyNotes: Bool, summaryEdited: Bool) -> String {
        if keepsSummary(for: meeting, showsMyNotes: showsMyNotes, summaryEdited: summaryEdited) { return meeting.formattedNotes }
        return notesContent(for: meeting, showsMyNotes: showsMyNotes)
    }

    /// Where an edit in that editor is saved. It is always the notes the editor shows.
    static func editorSource(for meeting: MeetingRecord, showsMyNotes: Bool, summaryEdited: Bool) -> MeetingNotesSource {
        keepsSummary(for: meeting, showsMyNotes: showsMyNotes, summaryEdited: summaryEdited)
            ? .summary : notesSource(for: meeting, showsMyNotes: showsMyNotes)
    }

    /// An import whose summary was emptied counts as one without a summary everywhere else, and its own
    /// notes would take the place of the summary under the caret.
    private static func keepsSummary(for meeting: MeetingRecord, showsMyNotes: Bool, summaryEdited: Bool) -> Bool {
        summaryEdited && !showsMyNotes && meeting.status != .noteOnly
    }

    private func shownNotes(for meeting: MeetingRecord) -> String {
        shownNotes(for: meeting, showsMyNotes: showsMyNotes, summaryEdited: summaryEdited)
    }

    private func shownNotes(for meeting: MeetingRecord, showsMyNotes: Bool, summaryEdited: Bool) -> String {
        // An edit the store has not taken yet is newer than any record.
        if let refused = controller.refusedNotesEdit(id: meeting.id),
           Self.editorSource(for: meeting, showsMyNotes: showsMyNotes, summaryEdited: summaryEdited) == .summary {
            return refused.notes
        }
        // My notes typed a moment ago can still wait for their write, or have a write behind them that failed.
        let current = meeting.replacingManualNotes(controller.typedManualNotes(for: meeting))
        return Self.editorNotes(for: current, showsMyNotes: showsMyNotes, summaryEdited: summaryEdited)
    }

    /// The notes the editor holds now. An edit whose save waits or failed is newer than the stored notes,
    /// and otherwise the stored notes are, because a summary or a sync can have changed them.
    private func notesInEditor(for meeting: MeetingRecord) -> String {
        notesSaveStatus == .saving ? editableNotes : shownNotes(for: meeting)
    }

    /// The Notes pane and Copy show applied names in the raw transcript fallback. The editor keeps the stored text,
    /// so a saved edit never writes a name into storage.
    static func notesDisplayContent(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation? = nil,
        speakerNames: [String: String],
        showsMyNotes: Bool = false
    ) -> String {
        if usesManualNotes(for: meeting, citation: citation, showsMyNotes: showsMyNotes) {
            return meeting.manualNotes
        }
        if meeting.source == .granolaImport { return meeting.formattedNotes }
        if meeting.notesState != .structuredNotes {
            PerformanceCounters.count(.notesTranscriptResolve, scope: "meeting-\(meeting.id)")
            let transcript = speakerNames.isEmpty
                ? meeting.rawTranscript
                : SpeakerNameLayer.resolve(transcript: meeting.rawTranscript, names: speakerNames)
            return "# \(meeting.title)\n\n## Raw Transcript\n\n\(transcript)"
        }
        return meeting.formattedNotes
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

    /// `replacing` is the text an edit of the AI notes began from.
    @discardableResult
    static func saveNotes(
        for meeting: MeetingRecord,
        notes: String,
        citation: MeetingChatCitation? = nil,
        source: MeetingNotesSource? = nil,
        replacing earlier: String? = nil,
        controller: TranscriberController
    ) -> MeetingEditSave {
        MeetingNotesEdit(meetingID: meeting.id, text: notes, source: source ?? notesSource(for: meeting, citation: citation),
                         replacing: earlier).save(with: controller)
    }

    /// Capture this on entering the editor; autosave can change the fallback predicate.
    static func notesSource(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation? = nil,
        showsMyNotes: Bool = false
    ) -> MeetingNotesSource {
        usesManualNotes(for: meeting, citation: citation, showsMyNotes: showsMyNotes) ? .manual : .summary
    }

    /// Whether the switch between the AI notes and My notes stands above the notes. A finished meeting
    /// opens on its summary, or on the transcript when it has none, so notes the person typed are in
    /// reach through the switch alone. It also stays when the notes in view were just emptied.
    static func showsNotesSwitch(for meeting: MeetingRecord, showsMyNotes: Bool, summaryEdited: Bool) -> Bool {
        guard meeting.status == .completed, meeting.source == .meeting else { return false }
        if !meeting.manualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return true }
        return showsMyNotes && (summaryEdited || !meeting.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    /// The note a quoted line goes to: the open one, or the person's own when the summary is still
    /// only the transcript in its place, which a save would otherwise store as a summary.
    static func quoteSource(for meeting: MeetingRecord, showsMyNotes: Bool) -> MeetingNotesSource {
        let shown = notesSource(for: meeting, showsMyNotes: showsMyNotes)
        guard shown == .summary, meeting.source != .granolaImport, meeting.notesState != .structuredNotes else { return shown }
        return .manual
    }

    /// The person's own notes of a page that opens on its summary, empty when they are in view already.
    static func ownNotesBesideSummary(of meeting: MeetingRecord) -> String {
        guard meeting.status == .completed, meeting.source == .meeting || meeting.source == .granolaImport,
              !usesManualNotes(for: meeting, citation: nil) else { return "" }
        return meeting.manualNotes
    }

    /// Whether a page that a chat source opened starts on the person's own notes, because the source stands in them.
    static func opensOwnNotes(for meeting: MeetingRecord, source: MeetingChatCitation?) -> Bool {
        source?.meetingID == meeting.id && source?.kind == .manualNotes && !ownNotesBesideSummary(of: meeting).isEmpty
    }

    /// My notes stay the source once they are chosen, also while they are empty.
    private static func usesManualNotes(
        for meeting: MeetingRecord,
        citation: MeetingChatCitation?,
        showsMyNotes: Bool = false
    ) -> Bool {
        if showsMyNotes, meeting.status == .completed, meeting.source == .meeting { return true }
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
    /// local store reads the same text back. The edit keeps the note it was typed in, because the
    /// switch between AI notes and My notes can change what the page shows before the save runs.
    private func notesDidChange(_ markdown: String, for meeting: MeetingRecord, inMyNotes: Bool) {
        // The editor keeps this call from the moment it appeared. An import can have got its first summary
        // since then, and that is what the editor shows now. A new status draws another page, so until
        // that happens the editor still holds the notes it was opened with.
        let present = controller.meeting(id: meeting.id)
        let current = present.flatMap { $0.status == meeting.status ? $0 : nil } ?? meeting
        let keepsEmptied = summaryEdited && meeting.id == loadedMeetingID
        let source = Self.editorSource(for: current, showsMyNotes: inMyNotes, summaryEdited: keepsEmptied)
        if let pending = pendingNotesEdit, pending.meetingID != meeting.id || pending.source != source {
            flushPendingNotesSave()
        }
        if meeting.id == loadedMeetingID, inMyNotes == showsMyNotes {
            editableNotes = markdown
            addingNotes = true
        }
        pendingNotesEdit = MeetingNotesEdit(meetingID: meeting.id, text: markdown, source: source,
                                            replacing: summaryBase(of: current, source: source))
        notesSaveStatus = .saving
        notesSaveTask?.cancel()
        let item = DispatchWorkItem { commitNotesSave() }
        notesSaveTask = item
        controller.setWaitingNotesSave(id: meeting.id) { flushPendingNotesSave() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: item)
    }

    /// The stored AI notes a change began from. A change that goes on, or one the store refused before,
    /// keeps its first base, because none of its text is stored yet.
    private func summaryBase(of meeting: MeetingRecord, source: MeetingNotesSource) -> String? {
        guard source == .summary else { return nil }
        if let pending = pendingNotesEdit, pending.meetingID == meeting.id, pending.source == source { return pending.replacing }
        return controller.refusedNotesEdit(id: meeting.id)?.replacing ?? meeting.formattedNotes
    }

    /// Writes the waiting edit to the meeting and the note it was typed in, whatever is shown now.
    private func commitNotesSave() {
        guard let edit = pendingNotesEdit else { return }
        pendingNotesEdit = nil
        controller.setWaitingNotesSave(id: edit.meetingID, nil)
        let outcome = edit.save(with: controller)
        guard outcome != .refused else {
            // The edit waits until the store takes it, and the label stays on Saving until then.
            pendingNotesEdit = edit
            controller.setWaitingNotesSave(id: edit.meetingID) { flushPendingNotesSave() }
            return
        }
        guard outcome == .saved else {
            // Newer notes stay, and the window offers what was typed here.
            if loadedMeetingID == edit.meetingID, let current = controller.meeting(id: edit.meetingID) {
                editableNotes = shownNotes(for: current)
                notesSaveStatus = .saved
            }
            return
        }
        // Only a write that went through may stand in for what the editor was opened with.
        if edit.source == .summary, loadedMeetingID == edit.meetingID,
           controller.meeting(id: edit.meetingID)?.formattedNotes == edit.text { summaryEdited = true }
        scheduleNotesReadback(meetingID: edit.meetingID, notes: edit.text, source: edit.source)
    }

    /// Writes the waiting edit before the page shows something else. The controller keeps notes the store
    /// refused, because this page cannot save them any more.
    private func leaveNotesSave() {
        flushPendingNotesSave()
        guard let edit = pendingNotesEdit else { return }
        controller.setWaitingNotesSave(id: edit.meetingID, nil)
        pendingNotesEdit = nil
    }

    /// Tries notes again that an earlier page could not store, and says so while they still wait.
    private func retryRefusedNotes(for meeting: MeetingRecord) {
        guard pendingNotesEdit == nil, controller.refusedNotesEdit(id: meeting.id) != nil else { return }
        controller.flushWaitingNotesSave(id: meeting.id)
        if controller.refusedNotesEdit(id: meeting.id) != nil { notesSaveStatus = .saving }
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

    private func flushPendingNotesSave() {
        notesSaveTask?.cancel()
        notesSaveTask = nil
        commitNotesSave()
    }

    private func debounceSaveTranscript(meetingID: Int64) {
        transcriptSaveTask?.cancel()
        transcriptSaveTask = nil
        controller.setWaitingTranscriptSave(id: meetingID, nil)
        guard let edit = transcriptEdit, edit.meetingID == meetingID else { return }
        edit.typed = editableTranscript
        // The text a finished pass put into the editor, or a correction that was taken back.
        guard edit.needsSave else { return }
        let c = controller
        let item = DispatchWorkItem { c.flushWaitingTranscriptSave(id: meetingID) }
        c.setWaitingTranscriptSave(id: meetingID) { c.saveTranscriptEdit(edit) }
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
        controller.flushWaitingNotesSave(id: meetingID)
        guard let updatedMeeting = controller.meeting(id: meetingID) else { return }
        isSummarizing = true
        controller.resummarize(meeting: updatedMeeting) { [meetingID] result in
            isSummarizing = false
            switch result {
            case .success:
                refreshLocalState(meetingID: meetingID)
            case .failure(let error):
                summaryErrorMessage = error.localizedDescription
            }
        }
    }

    /// Takes a change the page asked for itself. The person can have opened another meeting by then,
    /// whose notes must stay the ones this page edits and saves.
    private func refreshLocalState(meetingID: Int64) {
        guard loadedMeetingID == meetingID, let updated = controller.meeting(id: meetingID) else { return }
        syncLocalState(with: updated)
    }

    private func resolvedPendingTemplateDefinition(for meeting: MeetingRecord) -> MeetingTemplateDefinition {
        resolvedPendingTemplateDefinition(for: meeting, pendingTemplateID: pendingTemplateID)
    }

    private func resolvedPendingTemplateDefinition(for meeting: MeetingRecord,
                                                   pendingTemplateID: String) -> MeetingTemplateDefinition {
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
        editableTitle = meeting.map { controller.typedMeetingTitle(for: $0) } ?? ""
        if meetingChanged {
            leaveNotesSave()
            // Each visit opens on the summary, or on the notes a chat source stands in, so the text
            // below is read for that side.
            showsMyNotes = false
            showsImportedNotes = false
            if let meeting, Self.opensOwnNotes(for: meeting, source: appState.meetingChatDocumentTarget?.citation) { showOwnNotes(of: meeting) }
            summaryEdited = false
        }
        if pendingNotesEdit == nil {
            editableNotes = meeting.map { shownNotes(for: $0) } ?? ""
            notesSaveStatus = .saved
        }
        if meetingChanged || !isEditingTranscript {
            editableTranscript = meeting?.rawTranscript ?? ""
        }
        if meetingChanged {
            editableManualNotes = meeting.map { controller.typedManualNotes(for: $0) } ?? ""
            manualNotesSaveStatus = .saved
            transcriptResummaryPromptMeetingID = nil
            transcriptEdit = nil
            transcriptSaveTask = nil
            if let previousMeetingID { controller.meetingModels.transcriptEditorClosed(meetingID: previousMeetingID) }
            transcriptEditHadStructuredNotes = false
        } else {
            syncManualNotesState(with: meeting)
        }
        pendingTemplateID = meeting.map { controller.meetingTemplateSnapshot(for: $0).id } ?? controller.defaultMeetingTemplate().id
        if meetingChanged {
            addingNotes = false
            manualNotesEditor.forgetNewMark()
            notesSearchTerms = []
            transcriptSeekRequest = nil
            transcriptFindFocus = 0
            quoteTurn = nil
            recordingLayout = .sideBySide
            peopleNames = []
            peopleLoaded = false
            meetingLinks = MeetingLinks()
            openScreenVideoMeetingID = nil
            documentMode = meeting.map(Self.defaultDocumentMode(for:)) ?? .notes
            showFolderPopover = false
            showNewFolderPrompt = false
            newFolderName = ""
        }
    }

    /// An automatic pass writes a new transcript and new notes while the page stays open and its
    /// status stays completed, so the drafts take the new text here. What the person is typing
    /// stays theirs.
    private func showFinishedPass(meetingID: Int64) {
        guard loadedMeetingID == meetingID, let current = controller.meeting(id: meetingID) else { return }
        if pendingNotesEdit == nil { editableNotes = shownNotes(for: current) }
        if isEditingTranscript {
            guard transcriptEdit?.follow(current.rawTranscript) == true else { return }
            transcriptEditHadStructuredNotes = current.notesState == .structuredNotes
        }
        editableTranscript = current.rawTranscript
    }

    private func syncManualNotesState(with meeting: MeetingRecord?) {
        let persistedManualNotes = meeting.map { controller.typedManualNotes(for: $0) } ?? ""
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

    /// The page's keyboard, its action panel's requests and the bar it publishes to the dashboard.
    func pageKeyboard<Content: View>(_ content: Content, meeting: MeetingRecord) -> some View {
        content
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
                    if let openPanelPageID { openPanelPage(openPanelPageID, title: "Re-transcribe", meeting: meeting) }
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
        let neighbours = neighbours(of: meeting)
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
            hasRestorableNotes: appState.regenerateUndo.restorableNotes(for: meeting.id, currentNotes: meeting.formattedNotes) != nil,
            hasPendingTemplate: hasPendingTemplateChange(for: meeting),
            isCapturing: appState.isMeetingRecording && !recordsAnotherMeeting(meeting),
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
            holdsSeveralSessions: recordingHoldsOnlyAPart,
            isEditing: isEditingTranscript,
            canDiscardProcessing: meeting.status == .processing && appState.discardableStopMeetingIDs.contains(meeting.id),
            canCopy: canCopy(meeting),
            showsOnlyLiveTranscript: showsOnlyLiveTranscript(meeting),
            canUndoNotes: notesHistory?.canUndo,
            canRedoNotes: notesHistory?.canRedo ?? false,
            hasPreviousMeeting: neighbours.previous != nil,
            hasNextMeeting: neighbours.next != nil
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
                    subtitle: item.subtitle,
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
            markMoment(meeting)
        case .recordScreen: controller.startMeetingScreenRecording()
        case .discardRecording: controller.discardMeetingWithConfirmation()
        case .discardProcessing: controller.discardProcessingMeetingWithConfirmation(id: meeting.id)
        case .playPause: playback.toggle()
        case .regenerate: beginSummary(for: meeting)
        case .applyRestore:
            flushPendingNotesSave()
            let current = controller.meeting(id: meeting.id)?.formattedNotes ?? meeting.formattedNotes
            if let previous = appState.regenerateUndo.restore(meetingID: meeting.id, currentNotes: current) {
                controller.updateMeetingNotes(id: meeting.id, notes: previous, replacing: current)
                refreshLocalState(meetingID: meeting.id)
                showToast("Put back the earlier AI notes")
            }
        case .edit: toggleEditing(for: meeting)
        case .undoNotes: historySession?.controller.undo()
        case .redoNotes: historySession?.controller.redo()
        case .rename:
            renameText = editableTitle
            showRename = true
        case .people: showsPeopleSheet = true
        case .showRecording:
            if let path = shownRecordingPath(for: meeting) ?? meeting.savedRecordingPath { controller.revealMeetingRecordingInFinder(path: path) }
        case .repairTranscript:
            controller.repairMeetingTranscript(meeting: meeting)
        case .splitRecording:
            beginSplitRecording(meeting: meeting)
        case .delete: showDeleteConfirmation = true
        case .previousMeeting: stepMeeting(from: meeting, by: -1)
        case .nextMeeting: stepMeeting(from: meeting, by: 1)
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
        MeetingExporter.exportSections(currentContent: documentMode == .transcript ? .transcript : .notes) { choice in
            // The file holds the last word typed, not the last one saved.
            flushPendingNotesSave()
            let saved = controller.meeting(id: meeting.id) ?? meeting
            let notes = Self.notesExportOverride(for: saved, showsMyNotes: showsMyNotes)
            MeetingExporter.export(meeting: saved, content: choice.content, format: choice.format,
                                   notesOverride: choice.content == .fullMeeting ? nil : notes,
                                   speakerNames: controller.speakerDisplayNames(meetingID: saved.id))
        }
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
                var action = TranscriberAction(id: "summary-\(provider.backend)-\(model.id)", title: model.label, symbol: "cpu") {
                    beginSummary(for: meeting, summaryConfig: provider.summaryConfiguration(from: appState.config, model: model.id))
                }
                action.subtitle = ModelMaker.of(summaryModel: model.id, provider: provider)
                return action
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
        controller.retranscribeModelMenu(for: meeting).finalSections(prefix: "retranscribe", isRerun: true) {
            retranscriptionWarning = controller.retranscriptionWarning(for: meeting)
            pendingRetranscriptionModel = $0
        }
    }

    private func folderPage(_ meeting: MeetingRecord) -> [TranscriberActionSection] {
        TranscriberFolderSections.sections(idPrefix: "detail", folders: appState.folders,
                                            selected: meeting.folderID, omittingCurrent: true) { folderID, _ in
            controller.moveMeeting(id: meeting.id, toFolder: folderID)
        } onNewFolder: {
            panelNewFolderName = ""
            panelNewFolder = true
        }
    }

    // MARK: - NEIGHBOURS

    /// The rows above and below the meeting, read once for both. The list order a page was opened
    /// from names both when it still holds the meeting, so the whole library is sorted only for a
    /// page opened from search, Chat or a link.
    private func neighbours(of meeting: MeetingRecord) -> (previous: Int64?, next: Int64?) {
        guard meeting.status != .recording else { return (nil, nil) }
        let listed = chrome?.meetingOrder ?? []
        let order: [Int64]
        if listed.contains(meeting.id) {
            let known = Set(appState.folderBrowserMeetings.map(\.id))
            order = listed.filter { $0 == meeting.id || known.contains($0) }
        } else {
            order = appState.folderBrowserMeetings
                .sorted { ($0.startTime, $0.id) > ($1.startTime, $1.id) }
                .map(\.id)
        }
        return (MeetingPageOrder.neighbour(of: meeting.id, in: order, step: -1),
                MeetingPageOrder.neighbour(of: meeting.id, in: order, step: 1))
    }

    private func neighbour(of meeting: MeetingRecord, step: Int) -> Int64? {
        let found = neighbours(of: meeting)
        return step < 0 ? found.previous : found.next
    }

    /// Opens the row above or below as a normal visit, so Back returns here. Text that is still
    /// waiting for its save is written before the page changes.
    private func stepMeeting(from meeting: MeetingRecord, by step: Int) {
        guard let id = neighbour(of: meeting, step: step) else { return }
        flushPendingNotesSave()
        controller.showMeetingDocument(id: id)
    }

    @ViewBuilder
    private func neighbourButtons(_ meeting: MeetingRecord, isEditingTranscript: Bool) -> some View {
        let neighbours = neighbours(of: meeting)
        let previous = neighbours.previous
        let next = neighbours.next
        if previous != nil || next != nil {
            neighbourButton(.caretUp, "Previous meeting", MeetingDetailShortcuts.previousMeeting,
                            isEnabled: previous != nil && !isEditingTranscript) { stepMeeting(from: meeting, by: -1) }
            neighbourButton(.caretDown, "Next meeting", MeetingDetailShortcuts.nextMeeting,
                            isEnabled: next != nil && !isEditingTranscript) { stepMeeting(from: meeting, by: 1) }
        }
    }

    private func neighbourButton(_ icon: TranscriberPhosphorName, _ title: String, _ shortcut: TranscriberShortcut,
                                 isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            TranscriberIcon(icon, size: TranscriberTheme.glyphMedium)
        }
        .buttonStyle(.transcriberIcon(disabledPlate: false))
        .disabled(!isEnabled)
        .help("\(title) (\(shortcut.label))")
        .accessibilityLabel(title)
    }

    // MARK: - PANEL AND KEYS

    private func actionPanelOverlay(for meeting: MeetingRecord) -> some View {
        let root = actionSections(for: meeting)
        let search = panel.pages.last?.sections.first?.pageSearch
        return ZStack(alignment: TranscriberActionBarPlacement.header.panelAlignment) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { panel.close() }
                .accessibilityHidden(true)
            TranscriberActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                pagePlaceholder: search?.placeholder ?? "Search…",
                pageQueryLabel: search?.label,
                emptyMessage: search?.emptyMessage ?? TranscriberActionPanelEmpty.defaultMessage,
                listedSections: panel.currentSections(root: root),
                onRun: { run($0) }
            )
            .transcriberActionPanelInset()
        }
        .environment(\.transcriberActionPanelKeptClear, meeting.status == .recording ? recordingBarFrame : nil)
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

    /// Copies what the page shows, with a toast in the bar to say so. A page without words leaves
    /// the pasteboard as it was.
    func runPrimary(for meeting: MeetingRecord) {
        guard canCopy(meeting) else { return }
        let primary = MeetingDetailPrimaryAction.resolve(chromeState(for: meeting))
        let text = activeCopyText(for: meeting)
        guard text.contains(where: { !$0.isWhitespace }) else {
            showToast("Nothing to copy yet")
            return
        }
        controller.copyToClipboard(text)
        showToast(primary.copiedToast)
    }

    private func handlePageKey(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus, meeting: MeetingRecord) -> Bool {
        if TranscriberContextMenuCoordinator.isAnyOpen { return false }
        if pathFocused, !panel.isOpen, FolderBrowserLogic.pathKeeps(command) { return false }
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
        withdrawToast()
        action?()
    }

    private func withdrawToast() {
        toastAction = nil
        toastActionLabel = nil
        toast = nil
        toastGeneration &+= 1
    }

    /// Dry runs the split off the main actor and shows the confirmation sheet with its plan.
    private func beginSplitRecording(meeting: MeetingRecord) {
        guard !isSplitting, !isEditingTranscript else { return }
        let meetingID = meeting.id
        isSplitting = true
        Task { @MainActor in
            let preview = await controller.previewMeetingSplit(id: meetingID)
            isSplitting = false
            switch preview {
            case .plan(let plan): splitPreview = SplitRecordingPreview(plan: plan)
            case .undoEarlierSplit: await undoSplitRecording(meetingID: meetingID)
            case nil: break
            }
        }
    }

    private func applySplitRecording(meetingID: Int64, cuts: [TimeInterval]) async -> Bool {
        guard !isSplitting else { return false }
        isSplitting = true
        let result = await controller.applyMeetingSplit(id: meetingID, cuts: cuts)
        isSplitting = false
        guard let result else { return false }
        refreshLocalState(meetingID: meetingID)
        splitPreview = nil
        guard result.changed else {
            // The same split was saved elsewhere meanwhile. An Undo here would remove work this click did not make.
            showToast(result.summaryMessage)
            return true
        }
        showToast(result.summaryMessage, actionLabel: "Undo", duration: 8) {
            Task { @MainActor in await undoSplitRecording(meetingID: meetingID) }
        }
        return true
    }

    private func undoSplitRecording(meetingID: Int64) async {
        guard !isSplitting else { return }
        isSplitting = true
        let undone = await controller.undoMeetingSplit(id: meetingID)
        isSplitting = false
        guard undone else { return }
        refreshLocalState(meetingID: meetingID)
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
        peopleLoaded = true
    }
}

// MARK: - 11b. APPROVED MEETING PAGE

extension MeetingDetailView {
    private var pageIsNarrow: Bool {
        pageWidthClass.isNarrow
    }

    private var pageIsShort: Bool {
        pageContentHeight > 0
            && MeetingPageLayout.isShort(height: pageContentHeight, factor: TranscriberTheme.zoom.factor)
    }

    /// So little height, as at 200 percent, that a finished page tightens past its short form.
    private var pageIsTight: Bool {
        pageContentHeight > 0
            && MeetingPageLayout.isTight(height: pageContentHeight, factor: TranscriberTheme.zoom.factor)
    }

    /// The width the parts under the path row lay out in.
    private var pageBlockWidth: CGFloat {
        MeetingPageLayout.blockWidth(page: pageContentWidth, factor: TranscriberTheme.zoom.factor)
    }

    private static let pageSpace = "meeting.page.content"

    /// A finished page too low for its document scrolls as a whole, and every part of the document
    /// then takes its whole height. The views stay the same ones on both sides of that point.
    private var pageScrollsAsWhole: Bool {
        guard let meeting else { return false }
        return scrollsAsWhole(for: meeting, viewport: pageViewportHeight, documentTop: documentTop,
                              factor: TranscriberTheme.zoom.factor)
    }

    private func scrollsAsWhole(for meeting: MeetingRecord, viewport: CGFloat, documentTop: CGFloat,
                                factor: CGFloat) -> Bool {
        guard !showsManualNotesEditor(for: meeting) else { return false }
        return MeetingPageLayout.pageScrolls(viewport: viewport, documentTop: documentTop, factor: factor)
    }

    private var playerTopMargin: CGFloat {
        if pageIsTight { return rem(MeetingPageMetrics.playerCardTightTopMargin) }
        return rem(pageIsShort ? MeetingPageMetrics.playerCardShortTopMargin : MeetingPageMetrics.playerCardTopMargin)
    }

    private var playerBottomMargin: CGFloat {
        if pageIsTight { return rem(MeetingPageMetrics.playerCardTightBottomMargin) }
        return rem(pageIsShort ? MeetingPageMetrics.playerCardShortBottomMargin : MeetingPageMetrics.playerCardBottomMargin)
    }

    /// From the progress card, the player or the title to a notes pane of its own.
    private var notesPaneTopMargin: CGFloat {
        rem(pageIsShort ? MeetingPageMetrics.notesShortTopGap : MeetingPageMetrics.processingNotesTopMargin)
    }

    /// The unzoomed room above the first line of notes.
    private var notesTopGap: CGFloat {
        if pageIsTight && meeting?.status == .completed { return MeetingPageMetrics.notesTightTopGap }
        return pageIsShort ? MeetingPageMetrics.notesShortTopGap : NotesEditorMetrics.documentTopGap
    }

    @ViewBuilder
    func meetingPageContent(_ meeting: MeetingRecord) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            pageActionBar(meeting)
                .transcriberWindowDragArea()
                .dashboardReachesTopEdge()
            MeetingScrollFrame(content: pageScrollContent(meeting),
                               scrollsAsWhole: pageScrollsAsWhole,
                               coordinateSpace: Self.pageSpace) { height in
                if abs(pageViewportHeight - height) > 0.5 { pageViewportHeight = height }
            }
            // From the bar's lower edge over the path row, so the panel drops from the Actions
            // button that opens it, as it does on every other page.
            .overlay(alignment: TranscriberActionBarPlacement.header.panelAlignment) {
                if panel.isOpen { actionPanelOverlay(for: meeting) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            if let historySession {
                NotesHistoryReader(session: historySession) { notesHistory = $0 }
                    .id(ObjectIdentifier(historySession))
            }
        }
        .alert("New person", isPresented: Binding(get: { pendingSpeakerPick != nil },
                                                  set: { if !$0 { pendingSpeakerPick = nil } })) {
            TextField("Name", text: $newSpeakerName)
            Button("Add") {
                let name = newSpeakerName.trimmingCharacters(in: .whitespacesAndNewlines)
                if let pick = pendingSpeakerPick, !name.isEmpty {
                    applySpeakerPick(pick, meeting: meeting, newName: name)
                }
                pendingSpeakerPick = nil
            }
            Button("Cancel", role: .cancel) { pendingSpeakerPick = nil }
        } message: {
            Text(pendingSpeakerPick?.newPersonMessage ?? "")
        }
    }

    /// The block under the path row, shared by the shells, the notices and the page body. The path
    /// bar sits above the block, on the same pinned page column.
    private func pageScrollContent(_ meeting: MeetingRecord) -> some View {
        let railIsKnownEmpty = loadedContextRail(for: meeting)?.isEmpty == true
        return VStack(alignment: .leading, spacing: 0) {
            pagePathBar(meeting)
            // One block, so the header, the bar, the notices and the panes or the document with
            // its right column share their edges.
            VStack(alignment: .leading, spacing: 0) {
                pageHeader(meeting, railIsKnownEmpty: railIsKnownEmpty)
                    .transcriberItemContextMenu(
                        itemID: "meeting-page-\(meeting.id)",
                        title: meeting.title,
                        lazySections: { pageActionSections(for: meeting) }
                    )
                // Beside the right column these notices stand in the finished page's
                // leading column over the player, so the column starts at the header
                // rule instead of under them.
                if contextRailRoom(for: meeting) == 0 {
                    MeetingNoticeColumn(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty) {
                        retranscriptionStatus(for: meeting)
                    }
                    MeetingNoticeColumn(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty) {
                        untranscribedPartNotice(for: meeting)
                    }
                }
                MeetingNoticeColumn(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty) {
                    citationBanner(meeting)
                }
                if let failure = appState.meetingStartFailure, failure.meetingID == meeting.id {
                    // The notice brings the side margin of the Meetings page, which the column replaces here.
                    MeetingNoticeColumn(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty) {
                        MeetingStartFailureNotice(failure: failure, controller: controller)
                            .padding(.horizontal, -TranscriberTheme.spacing16)
                    }
                }
                pageBody(meeting)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .transcriberPinnedPageColumn(maxWidth: TranscriberPageGrid.wideColumn, gutter: 0)
            // This page scrolls with a bar that floats, so the room the column leaves for a bar
            // that is always visible goes back to the page.
            .padding(.trailing, -TranscriberScrollBarRoom.shared.width)
        }
    }

    // MARK: - Path bar

    private func pagePathBar(_ meeting: MeetingRecord) -> some View {
        MeetingPartShell(part: .meetingPathBarRuns,
                         inputs: MeetingPathBarInputs(announcements: appState.libraryAnnouncements, meeting: meeting,
                                                      isEditingTranscript: isEditingTranscript,
                                                      recordingLayout: recordingLayout,
                                                      narrowPane: narrowPane),
                         counterScope: counterScope) { inputs in
            pathBarContent(inputs)
        }
        .equatable()
    }

    private func pathBarContent(_ inputs: MeetingPathBarInputs) -> some View {
        let meeting = inputs.meeting
        let crumbs = FolderBrowserLogic.documentCrumbs(meetingID: meeting.id, title: meeting.title,
                                                       folderID: meeting.folderID, folders: appState.folders)
        return TranscriberPathBar(crumbs: crumbs, meta: "", visits: appState.pageVisits, canGoBack: appState.canStepBack,
                             onFocusChange: { pathFocused = $0 },
                             onOpen: { place in
                                 if let onOpenPlace { onOpenPlace(place) } else { controller.openFolderBrowser(place) }
                             },
                             onBack: { controller.stepPage(forward: false) },
                             onForward: { controller.stepPage(forward: true) },
                             menuSections: { _ in [] }) {
            pathBarControls(inputs)
        }
    }

    @ViewBuilder
    private func pathBarControls(_ inputs: MeetingPathBarInputs) -> some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            if inputs.meeting.status == .recording {
                MeetingPathBarRecordingControls(meeting: inputs.meeting,
                                                recordingLayout: $recordingLayout,
                                                narrowPane: $narrowPane)
            } else {
                neighbourButtons(inputs.meeting, isEditingTranscript: inputs.isEditingTranscript)
            }
        }
    }

    // MARK: - Header

    private func pageHeader(_ meeting: MeetingRecord, railIsKnownEmpty: Bool) -> some View {
        let short = pageIsShort
        let tight = pageIsTight && meeting.status == .completed
        return MeetingHeaderColumn(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty) {
            MeetingPartShell(part: .meetingHeaderRuns,
                             inputs: headerInputs(for: meeting),
                             counterScope: counterScope) { inputs in
                headerContent(inputs)
            }
            .equatable()
        }
        // The title field keeps its own room above and below the glyphs, so the padding gives it back.
        .padding(.top, rem(MeetingPageMetrics.headerTopPadding - MeetingPageMetrics.titleVerticalPadding))
        .padding(.bottom, rem(tight ? MeetingPageMetrics.headerTightBottomPadding
                              : short ? MeetingPageMetrics.headerTopPadding : MeetingPageMetrics.headerBottomPadding))
        .frame(minHeight: short ? nil : rem(MeetingPageMetrics.headerHeight), alignment: .top)
        .transcriberWindowDragArea()
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .accessibilityHidden(true)
        }
    }

    private func headerInputs(for meeting: MeetingRecord) -> MeetingHeaderInputs {
        MeetingHeaderInputs(
            announcements: appState.libraryAnnouncements,
            meeting: meeting,
            editableTitle: editableTitle,
            meetingLinks: meetingLinks,
            contextRail: contextRail,
            contextRailMeetingID: contextRailMeetingID,
            peopleNames: peopleNames,
            peopleLoaded: peopleLoaded,
            showsPeopleSheet: showsPeopleSheet,
            showNewFolderPrompt: showNewFolderPrompt,
            newFolderName: newFolderName,
            openScreenVideoMeetingID: openScreenVideoMeetingID,
            pageContentHeight: pageContentHeight,
            recordingSelection: MeetingRecordingSelection(recordingParts: recordingParts,
                                                          chosenPart: chosenRecordingPart),
            showsMyNotes: showsMyNotes,
            hasPageWidth: pageWidthClass.hasPageWidth,
            isNarrow: pageWidthClass.isNarrow,
            headerLineWraps: pageWidthClass.headerLineWraps,
            savedRecordingPath: savedRecordingPath(for: meeting)
        )
    }

    private func headerContent(_ inputs: MeetingHeaderInputs) -> some View {
        let factor = TranscriberTheme.zoom.factor
        let meeting = inputs.meeting
        let loadedRail = inputs.contextRailMeetingID == meeting.id ? inputs.contextRail : nil
        let railShown = meeting.status == .completed && inputs.hasPageWidth && !inputs.isNarrow
            && !(loadedRail?.isEmpty == true)
        let relatedOnLine = railShown ? nil : loadedRail
        let short = inputs.pageContentHeight > 0
            && MeetingPageLayout.isShort(height: inputs.pageContentHeight, factor: factor)
        let tight = inputs.pageContentHeight > 0
            && MeetingPageLayout.isTight(height: inputs.pageContentHeight, factor: factor)
            && meeting.status == .completed
        let wraps = inputs.headerLineWraps
        let people = headerPeople(for: meeting, peopleNames: inputs.peopleNames)
        let relatedInMeta = MeetingPageLayout.relatedJoinsDateLine(
            isTight: tight, isLow: short && wraps && meeting.status == .completed,
            hasThread: !inputs.meetingLinks.isEmpty(isLive: false, relatedCount: 0),
            relatedCount: relatedOnLine?.relatedCount ?? 0)
        let showsLinks = !relatedInMeta && !inputs.meetingLinks.isEmpty(isLive: meeting.status == .recording,
                                                                       relatedCount: relatedOnLine?.relatedCount ?? 0)
        let videoInHead = screenRecordingJoinsHead(for: meeting, pageContentHeight: inputs.pageContentHeight,
                                                   showsMyNotes: inputs.showsMyNotes,
                                                   selection: inputs.recordingSelection,
                                                   openScreenVideoMeetingID: inputs.openScreenVideoMeetingID)
        return VStack(alignment: .leading, spacing: 0) {
            MeetingHeaderBlock(gap: TranscriberTheme.spacing12, collapsesPeople: inputs.isNarrow,
                               peopleOnDateLine: wraps,
                               dateLineSeparator: 2 * rem(MeetingPageMetrics.metadataGap) + TranscriberTheme.hairline) {
                MarqueeTitleTextField(
                    text: $editableTitle,
                    titleSize: MeetingPageMetrics.titleSize,
                    titleWeight: .medium,
                    titleTracking: MeetingPageMetrics.titleTracking,
                    verticalPadding: MeetingPageMetrics.titleVerticalPadding,
                    onSubmit: { controller.updateMeetingTitle(id: meeting.id, title: editableTitle) },
                    onTextChange: { debounceSaveTitle(meetingID: meeting.id) }
                )
                .frame(maxWidth: .infinity, alignment: .leading)
                headerMetaLine(meeting, related: relatedInMeta ? relatedOnLine : nil, wraps: wraps)
                // Always one view, because the block places its parts by their order.
                ZStack { headerPeopleControl(meeting, people: people, inputs: inputs) }
                // Measures the whole title, which the people make room for before it is cut.
                Text(inputs.editableTitle.isEmpty ? "Meeting Title" : inputs.editableTitle)
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.titleSize, weight: .medium))
                    .tracking(MeetingPageMetrics.titleTracking)
                    .lineLimit(1)
                    .fixedSize()
                    .hidden()
                    .accessibilityHidden(true)
                // Measures the date and the length, which the people stand beside in a narrow head.
                HStack(spacing: rem(MeetingPageMetrics.metadataGap)) { headerMetaTimes(meeting) }
                    .fixedSize()
                    .hidden()
                    .accessibilityHidden(true)
            }
            if showsLinks || videoInHead {
                headerLinksRow(meeting, links: inputs.meetingLinks, related: relatedOnLine,
                               showsLinks: showsLinks, showsVideo: videoInHead)
                    .padding(.top, TranscriberTheme.spacing4)
            }
        }
    }

    /// The linked meetings, with the screen recording of a short page beside them, or under them where
    /// the head is too narrow for both.
    @ViewBuilder
    private func headerLinksRow(_ meeting: MeetingRecord, links: MeetingLinks, related: ContextRailModel?,
                                showsLinks: Bool, showsVideo: Bool) -> some View {
        if showsLinks && showsVideo {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: TranscriberTheme.spacing12) {
                    headerLinksLine(meeting, links: links, related: related)
                    headerVideoLine(meeting)
                }
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
                    headerLinksLine(meeting, links: links, related: related)
                    headerVideoLine(meeting)
                }
            }
        } else if showsLinks {
            headerLinksLine(meeting, links: links, related: related)
        } else {
            headerVideoLine(meeting)
        }
    }

    private func headerLinksLine(_ meeting: MeetingRecord, links: MeetingLinks, related: ContextRailModel?) -> some View {
        MeetingLinksLine(links: links, related: related,
                         isLive: meeting.status == .recording,
                         onOpen: { controller.showMeetingDocument(id: $0) },
                         onOpenRelated: { id in
                             Task { await controller.showRelatedMeeting(id: id, from: meeting.id) }
                         })
    }

    private func headerVideoLine(_ meeting: MeetingRecord) -> some View {
        MeetingScreenVideoLine(clips: screenClips(of: meeting)) { openScreenVideoMeetingID = meeting.id }
    }

    private func screenClips(of meeting: MeetingRecord) -> [MeetingVideoClip] {
        MeetingScreenMedia.clips(of: meeting.id, in: controller.meetingScreenRecording.items)
    }

    /// Whether the page under the head draws an audio player card: the one of a finished page, or the
    /// recovery card of a failed meeting over its notes.
    private func drawsPlayerCard(for meeting: MeetingRecord, showsMyNotes: Bool,
                                 selection: MeetingRecordingSelection) -> Bool {
        guard meeting.status != .recording, meeting.status != .processing else { return false }
        if showsManualNotesEditor(for: meeting) {
            return Self.showsRecordingRecoveryAction(for: meeting) && savedRecordingPath(for: meeting) != nil
        }
        return shownRecordingPath(for: meeting, selection: selection) != nil
            || recordingIsMissing(meeting, showsMyNotes: showsMyNotes, selection: selection)
    }

    private func screenRecordingJoinsHead(for meeting: MeetingRecord, pageContentHeight: CGFloat,
                                          showsMyNotes: Bool, selection: MeetingRecordingSelection,
                                          openScreenVideoMeetingID: Int64?) -> Bool {
        // The player card question reads the disk and the notes, so a meeting without a screen recording
        // never asks it.
        guard !screenClips(of: meeting).isEmpty else { return false }
        let isShort = pageContentHeight > 0
            && MeetingPageLayout.isShort(height: pageContentHeight, factor: TranscriberTheme.zoom.factor)
        return MeetingPageLayout.screenRecordingJoinsHead(
            isShort: isShort,
            hasPlayerCard: drawsPlayerCard(for: meeting, showsMyNotes: showsMyNotes, selection: selection),
            hasScreenRecording: true,
            isOpen: openScreenVideoMeetingID == meeting.id)
    }

    private func drawsPlayerCard(for meeting: MeetingRecord) -> Bool {
        guard !isInProgress else { return false }
        if showsManualNotesEditor(for: meeting) {
            return Self.showsRecordingRecoveryAction(for: meeting) && savedRecordingPath(for: meeting) != nil
        }
        return shownRecordingPath(for: meeting) != nil || recordingIsMissing(meeting)
    }

    private func screenRecordingJoinsHead(_ meeting: MeetingRecord) -> Bool {
        guard !screenClips(of: meeting).isEmpty else { return false }
        return MeetingPageLayout.screenRecordingJoinsHead(
            isShort: pageIsShort, hasPlayerCard: drawsPlayerCard(for: meeting), hasScreenRecording: true,
            isOpen: openScreenVideoMeetingID == meeting.id)
    }

    /// The date, the length, the folder and the model on one line, or the folder and the model on a
    /// second line when the one line does not fit the room offered, so nothing is cut while a line is
    /// free. The date and the length are never cut: only on the second line does a long model name
    /// give way, then the name of the folder. A narrow window always takes the two lines.
    @ViewBuilder
    private func headerMetaLine(_ meeting: MeetingRecord, related: ContextRailModel?, wraps: Bool) -> some View {
        if wraps {
            headerMetaTwoLines(meeting, related: related)
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: rem(MeetingPageMetrics.metadataGap)) {
                    headerMetaTimes(meeting)
                    metadataDivider
                    headerMetaPlace(meeting, related: related)
                }
                .lineLimit(1)
                headerMetaTwoLines(meeting, related: related)
            }
        }
    }

    private func headerMetaTwoLines(_ meeting: MeetingRecord, related: ContextRailModel?) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            HStack(spacing: rem(MeetingPageMetrics.metadataGap)) { headerMetaTimes(meeting) }
            HStack(spacing: rem(MeetingPageMetrics.metadataGap)) { headerMetaPlace(meeting, related: related) }
        }
        .lineLimit(1)
    }

    @ViewBuilder
    private func headerMetaTimes(_ meeting: MeetingRecord) -> some View {
        headerMetaItem(symbol: "calendar", text: MeetingHeaderText.dateAndTime(startTime: meeting.startTime))
            .fixedSize()
        if meeting.status != .recording, meeting.source != .granolaImport,
           let duration = MeetingHeaderText.duration(seconds: meeting.durationSeconds) {
            metadataDivider
            headerMetaItem(symbol: "clock", text: duration)
                .fixedSize()
        }
    }

    @ViewBuilder
    private func headerMetaPlace(_ meeting: MeetingRecord, related: ContextRailModel?) -> some View {
        headerFolderChip(meeting)
        if meeting.status == .recording, let models = activeModelControl(for: meeting) {
            // Here at every width, where a finished meeting names its model, so it never changes place.
            models.layoutPriority(-1)
        }
        if meeting.status != .recording, let madeBy = MeetingFinalModel.madeByText(storedIDs: meeting.transcriptionModel) {
            headerMetaItem(symbol: "waveform", text: madeBy)
                .help("Transcribed with \(madeBy)")
                .layoutPriority(-1)
        }
        if let captureMode = captureModeText(meeting) {
            Text(captureMode)
                .font(TranscriberTheme.font(size: MeetingPageMetrics.metadataSize))
                .foregroundStyle(TranscriberTheme.textSecondary)
                .help(captureMode)
                .layoutPriority(-2)
        }
        if let related {
            MeetingLinksLine(links: MeetingLinks(), related: related,
                             onOpen: { controller.showMeetingDocument(id: $0) },
                             onOpenRelated: { id in
                                 Task { await controller.showRelatedMeeting(id: id, from: meeting.id) }
                             })
                .fixedSize()
        }
    }

    /// The faces and the count, or Add people while nobody was added.
    private func headerPeopleControl(_ meeting: MeetingRecord, people: [MeetingParticipantDraft],
                                     inputs: MeetingHeaderInputs) -> some View {
        Group {
            if !people.isEmpty {
                HeaderPeopleControl(links: personLinks(for: meeting, peopleNames: inputs.peopleNames),
                                    meetingID: meeting.id, people: people,
                                    onEditPeople: { showsPeopleSheet = true })
            } else if inputs.peopleLoaded {
                Button { showsPeopleSheet = true } label: { TranscriberButtonLabel(MeetingPeopleSheet.addTitle) }
                    .buttonStyle(.transcriber(.quiet))
                    // The word ends on the page margin and the plate hangs one side padding outside it.
                    .padding(.trailing, -rem(TranscriberControlSize.regular.sidePadding))
                    .help("\(MeetingPeopleSheet.addTitle) (\(MeetingDetailShortcuts.people.label))")
                    .fixedSize()
            }
        }
        .featureTourTarget(.meetingPeople)
        .sheet(isPresented: $showsPeopleSheet) {
            MeetingPeopleSheet(meetingID: meeting.id, controller: controller)
        }
        // The list asks for the people of the meeting it just opened.
        .onChange(of: chrome?.peopleRequest, initial: true) { _, request in
            guard request == meeting.id else { return }
            chrome?.peopleRequest = nil
            showsPeopleSheet = true
        }
    }

    /// The room the right column takes now, or keeps while its content is still being read. The
    /// finished page follows its exact width through followers, so the width class decides whether
    /// a rail stands. A standing rail reports the widest page's room, which is all the notice
    /// placement reads from it.
    private func contextRailRoom(for meeting: MeetingRecord) -> CGFloat {
        let railIsKnownEmpty = loadedContextRail(for: meeting)?.isEmpty == true
        guard meeting.status == .completed, pageWidthClass.hasPageWidth, !pageWidthClass.isNarrow,
              !railIsKnownEmpty else { return 0 }
        let factor = TranscriberTheme.zoom.factor
        return MeetingPageLayout.contextRailWidth(width: TranscriberPageGrid.wideColumn * factor,
                                                  status: meeting.status, isKnownEmpty: false, factor: factor)
    }

    private func loadedContextRail(for meeting: MeetingRecord) -> ContextRailModel? {
        contextRailMeetingID == meeting.id ? contextRail : nil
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
            placeholder: "Search folders…",
            emptyMessage: "No matching folders",
            help: current.map { "Change folder, now \($0.name)" } ?? "Add to folder"
        ) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberIcon(current == nil ? .folderSimplePlus : .folderSimple,
                           size: rem(MeetingPageMetrics.metadataIconSize))
                Text(current?.name ?? "Add to folder")
                    .font(TranscriberTheme.font(size: MeetingPageMetrics.folderChipFontSize, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, rem(MeetingPageMetrics.folderChipPaddingX))
            .frame(height: rem(MeetingPageMetrics.folderChipHeight))
            // The bare face draws hover, open and the keyboard ring. The fill stands behind it,
            // so the hover overlay stays visible over the chip's own surface.
            .transcriberTriggerChrome(.bare)
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        }
        // Its width stays free, so a long folder name shortens and pushes nothing off the line.
        .fixedSize(horizontal: false, vertical: true)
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
        headerPeople(for: meeting, peopleNames: peopleNames)
    }

    private func headerPeople(for meeting: MeetingRecord, peopleNames: [String]) -> [MeetingParticipantDraft] {
        if let people = appState.browserPeople[meeting.id], !people.isEmpty { return people }
        if !peopleNames.isEmpty {
            return peopleNames.map { name in
                MeetingParticipantDraft(participantIdentifier: "name:\(name)", displayName: name)
            }
        }
        return []
    }

    private func personLinks(for meeting: MeetingRecord) -> [TranscriberPersonLink] {
        personLinks(for: meeting, peopleNames: peopleNames)
    }

    private func personLinks(for meeting: MeetingRecord, peopleNames: [String]) -> [TranscriberPersonLink] {
        headerPeople(for: meeting, peopleNames: peopleNames).map { person in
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
            .background(TranscriberTheme.surfaceSelected, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
            .padding(.top, TranscriberTheme.spacing12)
        }
    }

    // MARK: - Body switch

    @ViewBuilder
    private func pageBody(_ meeting: MeetingRecord) -> some View {
        let _ = manualNotesEditor.prepare(for: meeting.id, status: meeting.status)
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

    /// A finished page whose times point into a recording that is not there.
    private func recordingIsMissing(_ meeting: MeetingRecord) -> Bool {
        recordingIsMissing(meeting, showsMyNotes: showsMyNotes,
                           selection: MeetingRecordingSelection(recordingParts: recordingParts,
                                                                chosenPart: chosenRecordingPart))
    }

    private func recordingIsMissing(_ meeting: MeetingRecord, showsMyNotes: Bool,
                                    selection: MeetingRecordingSelection) -> Bool {
        let inProgress = meeting.status == .recording || meeting.status == .processing
        return meeting.status == .completed && !inProgress
            && shownRecordingPath(for: meeting, selection: selection) == nil
            && MeetingSourceTimes.drawn(in: showsMyNotes ? meeting.manualNotes : meeting.formattedNotes)
    }

    /// The one answer the decision, chapter and action item times follow: a recording that is gone
    /// or that the player could not read plays nothing.
    private func recordingCanPlay(_ meeting: MeetingRecord) -> Bool {
        recordingCanPlay(meeting, showsMyNotes: showsMyNotes,
                         selection: MeetingRecordingSelection(recordingParts: recordingParts,
                                                              chosenPart: chosenRecordingPart),
                         unreadableRecordingPath: unreadableRecordingPath)
    }

    private func recordingCanPlay(_ meeting: MeetingRecord, showsMyNotes: Bool,
                                  selection: MeetingRecordingSelection,
                                  unreadableRecordingPath: String?) -> Bool {
        guard !recordingIsMissing(meeting, showsMyNotes: showsMyNotes, selection: selection) else { return false }
        return unreadableRecordingPath == nil
            || unreadableRecordingPath != shownRecordingPath(for: meeting, selection: selection)
    }

    private func finishedPage(_ meeting: MeetingRecord) -> some View {
        let railIsKnownEmpty = loadedContextRail(for: meeting)?.isEmpty == true
        let showsRail = meeting.status == .completed && pageWidthClass.hasPageWidth && !pageWidthClass.isNarrow
            && !railIsKnownEmpty
        return HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                MeetingRailNotices(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty) {
                    retranscriptionStatus(for: meeting)
                } second: {
                    untranscribedPartNotice(for: meeting)
                }
                pageMedia(meeting, railIsKnownEmpty: railIsKnownEmpty)
                VStack(spacing: 0) {
                    pageDocument(meeting, railIsKnownEmpty: railIsKnownEmpty)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
                .frame(minHeight: pageScrollsAsWhole ? rem(MeetingPageMetrics.documentFloorHeight) : nil,
                       alignment: .top)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.pageSpace)).minY } action: { top in
                    if abs(documentTop - top) > 0.5 { documentTop = top }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .modifier(MeetingFinishedPageColumn(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty))
            // The menus of the notes reach over the right column, which would else draw on them
            // and take their clicks.
            .zIndex(1)
            if showsRail {
                Group {
                    if let model = loadedContextRail(for: meeting) {
                        contextRailView(meeting, model: model)
                    } else {
                        Color.clear
                    }
                }
                .modifier(MeetingFinishedRailFrame(status: meeting.status, railIsKnownEmpty: railIsKnownEmpty))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .task(id: "\(meeting.id)|\(meeting.status.rawValue)|\(meeting.savedRecordingPath ?? "")|\(appState.sessionRecordingsRevision)") {
            if chosenRecordingPart != nil, recordingParts?.meetingID != meeting.id { chosenRecordingPart = nil }
            // One recording needs no choice, so the usual meeting page draws only once.
            let parts = controller.recordingParts(of: meeting)
            if parts.count > 1 { recordingParts = (meetingID: meeting.id, parts: parts) } else if recordingParts != nil { recordingParts = nil }
        }
    }

    // MARK: - Media shell

    private func pageMedia(_ meeting: MeetingRecord, railIsKnownEmpty: Bool) -> some View {
        MeetingPartShell(part: .meetingMediaRuns,
                         inputs: mediaInputs(for: meeting, railIsKnownEmpty: railIsKnownEmpty),
                         counterScope: counterScope) { inputs in
            mediaContent(inputs)
        }
        .equatable()
    }

    private func mediaInputs(for meeting: MeetingRecord, railIsKnownEmpty: Bool) -> MeetingMediaInputs {
        MeetingMediaInputs(
            announcements: appState.libraryAnnouncements,
            meeting: meeting,
            playback: playback,
            recordingSelection: MeetingRecordingSelection(recordingParts: recordingParts,
                                                          chosenPart: chosenRecordingPart),
            unreadableRecordingPath: unreadableRecordingPath,
            pageContentHeight: pageContentHeight,
            documentMode: documentMode,
            isEditingTranscript: isEditingTranscript,
            showsMyNotes: showsMyNotes,
            quoteTurn: quoteTurn,
            isSummarizing: isSummarizing,
            isSplitting: isSplitting,
            pendingTemplateID: pendingTemplateID,
            openScreenVideoMeetingID: openScreenVideoMeetingID,
            railIsKnownEmpty: railIsKnownEmpty,
            savedRecordingPath: savedRecordingPath(for: meeting)
        )
    }

    private func mediaContent(_ inputs: MeetingMediaInputs) -> some View {
        let meeting = inputs.meeting
        let factor = TranscriberTheme.zoom.factor
        let short = inputs.pageContentHeight > 0
            && MeetingPageLayout.isShort(height: inputs.pageContentHeight, factor: factor)
        let tight = inputs.pageContentHeight > 0
            && MeetingPageLayout.isTight(height: inputs.pageContentHeight, factor: factor)
        let topMargin = (tight ? MeetingPageMetrics.playerCardTightTopMargin
                               : short ? MeetingPageMetrics.playerCardShortTopMargin
                               : MeetingPageMetrics.playerCardTopMargin) * factor
        let bottomMargin = (tight ? MeetingPageMetrics.playerCardTightBottomMargin
                                  : short ? MeetingPageMetrics.playerCardShortBottomMargin
                                  : MeetingPageMetrics.playerCardBottomMargin) * factor
        let path = shownRecordingPath(for: meeting, selection: inputs.recordingSelection)
        let isMissing = recordingIsMissing(meeting, showsMyNotes: inputs.showsMyNotes,
                                           selection: inputs.recordingSelection)
        let inProgress = meeting.status == .recording || meeting.status == .processing
        return VStack(alignment: .leading, spacing: 0) {
            if !inProgress, path != nil || isMissing {
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                    recordingPartPicker(meeting, shownPath: path ?? "", selection: inputs.recordingSelection)
                    MeetingPlayerCard(recordingPath: path ?? "", playback: inputs.playback, isShort: short,
                                      isTight: tight, isMissing: isMissing,
                                      onRead: { readPath, isReadable in
                                          if !isReadable {
                                              unreadableRecordingPath = readPath
                                          } else if unreadableRecordingPath == readPath {
                                              unreadableRecordingPath = nil
                                          }
                                      })
                }
                .modifier(MeetingMediaColumnFrame(status: meeting.status, railIsKnownEmpty: inputs.railIsKnownEmpty))
                .padding(.top, topMargin)
                .padding(.bottom, bottomMargin)
            }
            screenVideoContent(inputs, topMargin: topMargin, bottomMargin: bottomMargin)
            MeetingTabsRowColumn(
                selection: $documentMode,
                isTabsDisabled: inputs.isEditingTranscript,
                isTight: tight,
                status: meeting.status,
                railIsKnownEmpty: inputs.railIsKnownEmpty,
                actions: { mode in pageActionItems(for: meeting, mode: mode, inputs: inputs) }
            )
        }
    }

    @ViewBuilder
    private func screenVideoContent(_ inputs: MeetingMediaInputs, topMargin: CGFloat, bottomMargin: CGFloat) -> some View {
        let meeting = inputs.meeting
        let clips = screenClips(of: meeting)
        if !clips.isEmpty,
           !screenRecordingJoinsHead(for: meeting, pageContentHeight: inputs.pageContentHeight,
                                     showsMyNotes: inputs.showsMyNotes, selection: inputs.recordingSelection,
                                     openScreenVideoMeetingID: inputs.openScreenVideoMeetingID) {
            MeetingScreenVideoCard(clips: clips, mediaURL: { controller.meetingScreenRecording.mediaURL($0) },
                                   playback: inputs.playback, startsOpen: inputs.openScreenVideoMeetingID == meeting.id,
                                   onOpen: { openScreenVideoMeetingID = meeting.id },
                                   onClose: { openScreenVideoMeetingID = nil })
                .id(meeting.id)
                .modifier(MeetingMediaColumnFrame(status: meeting.status, railIsKnownEmpty: inputs.railIsKnownEmpty))
                .padding(.top, savedRecordingPath(for: meeting) == nil
                         && !recordingIsMissing(meeting, showsMyNotes: inputs.showsMyNotes,
                                                selection: inputs.recordingSelection)
                         ? topMargin : 0)
                .padding(.bottom, bottomMargin)
        }
    }

    /// Beside the right column the retranscription notices stand in the finished page's leading
    /// column over the player. Their column width and centring follow the page width here, outside
    /// the shells, so a width step never describes the media shell again.
    private struct MeetingRailNotices<First: View, Second: View>: View {
        @Environment(\.meetingPageWidth) private var pageWidth
        let status: MeetingStatus
        let railIsKnownEmpty: Bool
        let first: () -> First
        let second: () -> Second

        init(status: MeetingStatus, railIsKnownEmpty: Bool,
             @ViewBuilder first: @escaping () -> First, @ViewBuilder second: @escaping () -> Second) {
            self.status = status
            self.railIsKnownEmpty = railIsKnownEmpty
            self.first = first
            self.second = second
        }

        var body: some View {
            let widths = MeetingPageWidths(pageWidth: pageWidth, status: status,
                                           railIsKnownEmpty: railIsKnownEmpty,
                                           factor: TranscriberTheme.zoom.factor)
            let railWidth = widths.railWidth
            let column = widths.finishedColumn
            if railWidth > 0 {
                first()
                    .frame(width: column)
                    .frame(maxWidth: .infinity, alignment: .center)
                second()
                    .frame(width: column)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    private func sessionParts(of meeting: MeetingRecord) -> [MeetingRecordingPart] {
        sessionParts(of: meeting, selection: MeetingRecordingSelection(recordingParts: recordingParts,
                                                                       chosenPart: chosenRecordingPart))
    }

    private func sessionParts(of meeting: MeetingRecord, selection: MeetingRecordingSelection) -> [MeetingRecordingPart] {
        selection.meetingID == meeting.id ? selection.parts : []
    }

    /// The recording the player shows: the part the person chose, or the one the meeting names.
    private func shownRecordingPath(for meeting: MeetingRecord) -> String? {
        shownRecordingPath(for: meeting, selection: MeetingRecordingSelection(recordingParts: recordingParts,
                                                                              chosenPart: chosenRecordingPart))
    }

    private func shownRecordingPath(for meeting: MeetingRecord, selection: MeetingRecordingSelection) -> String? {
        let chosen = sessionParts(of: meeting, selection: selection)
            .first { $0.path == selection.chosenPart }?.path
        let inProgress = meeting.status == .recording || meeting.status == .processing
        return inProgress ? nil : chosen ?? savedRecordingPath(for: meeting)
    }

    /// Lets a person reach the audio of each session. A meeting with one recording shows nothing here.
    @ViewBuilder
    private func recordingPartPicker(_ meeting: MeetingRecord, shownPath: String,
                                     selection: MeetingRecordingSelection) -> some View {
        let parts = sessionParts(of: meeting, selection: selection)
        if parts.count > 1 {
            TranscriberPopUpButton(
                itemID: "meeting.recording.part",
                label: "Recording part",
                choices: parts.enumerated().map { index, part in
                    TranscriberAction(
                        id: part.id,
                        title: "Part \(index + 1) · \(part.savedAt.formatted(date: .abbreviated, time: .shortened))",
                        symbol: "waveform"
                    )
                },
                selectedIndex: parts.firstIndex { $0.path == shownPath },
                width: MeetingPageMetrics.recordingPartWidth
            ) { index in
                guard parts.indices.contains(index) else { return }
                chosenRecordingPart = parts[index].path
            }
        }
    }

    /// The screen recording under the audio player, or alone for a meeting without sound.
    @ViewBuilder
    private func screenVideo(for meeting: MeetingRecord, columnWidth: CGFloat) -> some View {
        let clips = screenClips(of: meeting)
        if !clips.isEmpty, !screenRecordingJoinsHead(meeting) {
            MeetingScreenVideoCard(clips: clips, mediaURL: { controller.meetingScreenRecording.mediaURL($0) },
                                   playback: playback, startsOpen: openScreenVideoMeetingID == meeting.id,
                                   onOpen: { openScreenVideoMeetingID = meeting.id },
                                   onClose: { openScreenVideoMeetingID = nil })
                .id(meeting.id)
                .frame(width: columnWidth)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, savedRecordingPath(for: meeting) == nil && !recordingIsMissing(meeting) ? playerTopMargin : 0)
                .padding(.bottom, playerBottomMargin)
        }
    }

    private func savedRecordingPath(for meeting: MeetingRecord) -> String? {
        guard !isInProgress,
              let path = meeting.savedRecordingPath?.trimmingCharacters(in: .whitespacesAndNewlines),
              !path.isEmpty,
              FileManager.default.fileExists(atPath: path) else { return nil }
        return path
    }

    @ViewBuilder
    private func contextRailView(_ meeting: MeetingRecord, model: ContextRailModel) -> some View {
        let links = personLinks(for: meeting)
        let personLink: (ContextRailModel.Person) -> TranscriberPersonLink? = { person in
            links.first { $0.person.displayName == person.name }
        }
        let pickSpeaker: (ContextRailModel.Person) -> [TranscriberActionSection] = { person in
            railSpeakerSections(person, meeting: meeting)
        }
        let seek: (ContextRailModel.Chapter) -> Void = { chapter in
            seekToSourceTime(chapter.timeLabel, meeting: meeting)
        }
        let openRelated: (ContextRailModel.Related) -> Void = { related in
            Task { await controller.showRelatedMeeting(id: related.meetingID, from: meeting.id) }
        }
        let openFolder: (() -> Void)? = meeting.folderID.map { folderID in
            {
                // An activity feed lies over the list, so the folder would not show.
                appState.meetingsActivity = .meetings
                controller.showMeetingsHome(folderID: folderID)
            }
        }
        if !recordingCanPlay(meeting) {
            // Nothing plays, so a chapter only leads to its place in the transcript.
            TranscriberContextRail(
                model: model,
                playsChapters: false,
                onSeekChapter: seek,
                onOpenRelated: openRelated,
                onOpenFolder: openFolder,
                personLink: personLink,
                speakerSections: pickSpeaker
            )
        } else if let previewTime = playerRenderPreview?.currentTime {
            TranscriberContextRail(
                model: model,
                activeChapterID: ContextRailModel.activeChapterID(in: model.chapters, at: previewTime),
                onSeekChapter: seek,
                onOpenRelated: openRelated,
                onOpenFolder: openFolder,
                personLink: personLink,
                speakerSections: pickSpeaker
            )
        } else if transcriptPlayback(for: meeting) != nil {
            ObservedContextRail(model: model, playback: playback, onSeekChapter: seek,
                                onOpenRelated: openRelated, onOpenFolder: openFolder,
                                personLink: personLink, speakerSections: pickSpeaker)
        } else {
            TranscriberContextRail(
                model: model,
                activeChapterID: ContextRailModel.activeChapterID(in: model.chapters, at: playback.currentTime),
                onSeekChapter: seek,
                onOpenRelated: openRelated,
                onOpenFolder: openFolder,
                personLink: personLink,
                speakerSections: pickSpeaker
            )
        }
    }

    /// The always-visible actions beside the meeting tabs. `MeetingTabAction` owns which ones each
    /// tab shows.
    private func pageActionItems(for meeting: MeetingRecord, mode: MeetingDocumentMode,
                                 inputs: MeetingMediaInputs) -> [TranscriberPageAction] {
        let hasTemplateChange = hasPendingTemplateChange(for: meeting, pendingTemplateID: inputs.pendingTemplateID)
        let offersAddNotes = Self.offersAddNotes(for: meeting, showsMyNotes: inputs.showsMyNotes)
        return MeetingTabAction.actions(for: mode, offersAddNotes: offersAddNotes).map { action in
            let title = action.title(hasTemplateChange: hasTemplateChange)
            var isEnabled = true
            var help = title
            switch action {
            case .template: help = "Choose a meeting template"
            case .regenerate:
                // The same gate as the row in the Actions panel, so the two never disagree.
                let isBusy = inputs.isSummarizing || isRetranscribing || inputs.isSplitting || inputs.isEditingTranscript
                isEnabled = !isBusy && hasApiKey
                if !isBusy && !hasApiKey {
                    help = "Set up \(appState.selectedMeetingSummaryBackend.label) in Settings to regenerate the summary"
                }
            case .addNotes: break
            case .addToNotes:
                isEnabled = inputs.quoteTurn != nil
                help = inputs.quoteTurn == nil ? "Play or find a line first" : "Add this line to the notes"
            case .export: help = "Export the meeting"
            }
            return TranscriberPageAction(id: action.rawValue, title: title, symbol: action.symbol,
                                         showsChevron: action == .template, isEnabled: isEnabled, help: help) {
                runTabAction(action, meeting: meeting)
            }
        }
    }

    private func runTabAction(_ action: MeetingTabAction, meeting: MeetingRecord) {
        switch action {
        case .template: openPanelPage(.template, title: "Template", meeting: meeting)
        case .regenerate: beginSummary(for: meeting)
        case .addNotes: startOwnNotes()
        case .addToNotes:
            if let quoteTurn { addToNotes(quoteTurn, meeting: meeting) }
        case .export: openPanelPage(.export, title: "Export", meeting: meeting)
        }
    }

    /// A finished meeting with a summary and no notes of the person's own offers them beside the tabs.
    private static func offersAddNotes(for meeting: MeetingRecord, showsMyNotes: Bool) -> Bool {
        func isBlank(_ text: String) -> Bool { !text.contains { !$0.isWhitespace } }
        return meeting.source == .meeting && !showsMyNotes && isBlank(meeting.manualNotes) && !isBlank(meeting.formattedNotes)
    }

    private func startOwnNotes() {
        flushPendingNotesSave()
        showsMyNotes = true
        editableNotes = ""
        addingNotes = true
    }

    /// Undo and Redo follow the notes editor on screen. It hands itself over while it appears, so the
    /// page asks for it after that pass.
    private func followNotesEditor() {
        DispatchQueue.main.async {
            let session = manualNotesEditor.session ?? summaryEditor.session
            guard historySession !== session else { return }
            historySession = session
            if session == nil { notesHistory = nil }
        }
    }

    private func openPanelPage(_ id: MeetingDetailActionItem.ID, title: String, meeting: MeetingRecord) {
        guard let sections = actionPage(id, meeting: meeting) else { return }
        chrome?.closeChatPanel()
        panel.open()
        panel.openPage(title: title, sections: sections)
    }

    /// Quotes one turn at the end of the notes and stays on the transcript. The open note takes it,
    /// and a meeting without a summary keeps it in the person's own notes.
    private func addToNotes(_ turn: TranscriptQuoteTurn, meeting: MeetingRecord) {
        // The quote goes below the stored text, so the last keys are stored first.
        flushPendingNotesSave()
        let current = controller.meeting(id: meeting.id) ?? meeting
        let source = Self.quoteSource(for: current, showsMyNotes: showsMyNotes)
        // An edit the store has not taken yet is newer than the stored notes, and the quote goes below it.
        let refused = source == .summary ? controller.refusedNotesEdit(id: meeting.id) : nil
        let written = source == .manual ? controller.typedManualNotes(for: current) : refused?.notes ?? current.formattedNotes
        let notes = MeetingTranscriptExcerpt.appending(turn, to: written)
        pendingNotesEdit = MeetingNotesEdit(meetingID: meeting.id, text: notes, source: source,
                                            replacing: source == .summary ? refused?.replacing ?? current.formattedNotes : nil)
        flushPendingNotesSave()
        if source == Self.editorSource(for: current, showsMyNotes: showsMyNotes, summaryEdited: summaryEdited) {
            editableNotes = notes
        } else {
            showsMyNotes = true
        }
        showToast("Added to notes", actionLabel: "Show") { documentMode = .notes }
    }

    // MARK: - Document shell

    private func pageDocument(_ meeting: MeetingRecord, railIsKnownEmpty: Bool) -> some View {
        MeetingPartShell(part: .meetingDocumentRuns,
                         inputs: documentInputs(for: meeting, railIsKnownEmpty: railIsKnownEmpty),
                         counterScope: counterScope) { inputs in
            MeetingDocumentColumn(status: inputs.meeting.status,
                                  railIsKnownEmpty: inputs.railIsKnownEmpty) { widths in
                documentContent(inputs, widths: widths)
            }
        }
        .equatable()
    }

    private func documentInputs(for meeting: MeetingRecord, railIsKnownEmpty: Bool) -> MeetingDocumentInputs {
        MeetingDocumentInputs(
            announcements: appState.libraryAnnouncements,
            meeting: meeting,
            documentMode: documentMode,
            showsMyNotes: showsMyNotes,
            summaryEdited: summaryEdited,
            addingNotes: addingNotes,
            showsImportedNotes: showsImportedNotes,
            notesSearchTerms: notesSearchTerms,
            notesSaveStatus: notesSaveStatus,
            editableNotes: editableNotes,
            editableTranscript: editableTranscript,
            transcriptEditorTextHeight: transcriptEditorTextHeight,
            pageContentHeight: pageContentHeight,
            pageViewportHeight: pageViewportHeight,
            documentTop: documentTop,
            speakerNames: speakerNames,
            droppedSpeakerNames: droppedSpeakerNames,
            transcriptBuiltFor: transcriptBuiltFor,
            transcriptSeekRequest: transcriptSeekRequest,
            searchFindQuery: searchFindQuery,
            transcriptFindFocus: transcriptFindFocus,
            transcriptEdit: transcriptEdit,
            isSplitting: isSplitting,
            manualNotesEditor: manualNotesEditor,
            summaryEditor: summaryEditor,
            contextRail: contextRail,
            contextRailMeetingID: contextRailMeetingID,
            recordingSelection: MeetingRecordingSelection(recordingParts: recordingParts,
                                                          chosenPart: chosenRecordingPart),
            unreadableRecordingPath: unreadableRecordingPath,
            playback: playback,
            playerRenderPreview: playerRenderPreview,
            notesEditorRender: notesEditorRender,
            peopleNames: peopleNames,
            railIsKnownEmpty: railIsKnownEmpty,
            savedRecordingPath: savedRecordingPath(for: meeting),
            shownNotes: shownNotes(for: meeting)
        )
    }

    @ViewBuilder
    private func documentContent(_ inputs: MeetingDocumentInputs,
                                 widths: MeetingDocumentColumnWidths) -> some View {
        let meeting = inputs.meeting
        let factor = TranscriberTheme.zoom.factor
        let scrollsAsWhole = scrollsAsWhole(for: meeting, viewport: inputs.pageViewportHeight,
                                            documentTop: inputs.documentTop, factor: factor)
        let short = inputs.pageContentHeight > 0
            && MeetingPageLayout.isShort(height: inputs.pageContentHeight, factor: factor)
        let tight = inputs.pageContentHeight > 0
            && MeetingPageLayout.isTight(height: inputs.pageContentHeight, factor: factor)
        let isEditingTranscript = inputs.transcriptEdit != nil
        if isEditingTranscript {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                editToolbar(for: meeting, isEditingTranscript: true, isSplitting: inputs.isSplitting)
                TextEditor(text: $editableTranscript)
                    .font(TranscriberTheme.reading())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.vertical, TranscriberTheme.spacing16)
                    .background(TranscriberTheme.backgroundBase)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .frame(minHeight: scrollsAsWhole ? inputs.transcriptEditorTextHeight : nil)
                    .background(alignment: .top) {
                        if scrollsAsWhole { transcriptEditorMeasure(text: inputs.editableTranscript) }
                    }
                    .onChange(of: editableTranscript) { _, _ in
                        debounceSaveTranscript(meetingID: meeting.id)
                    }
            }
            .frame(width: widths.columnWidth, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else {
            documentReader(inputs, widths: widths, scrollsAsWhole: scrollsAsWhole,
                           pageIsShort: short, isTight: tight)
        }
    }

    /// The editor names no height of its own, so on a page that scrolls the same words are
    /// measured behind it.
    private func transcriptEditorMeasure(text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.reading())
            .padding(.horizontal, TranscriberTheme.spacing4)
            .padding(.vertical, TranscriberTheme.spacing24)
            .fixedSize(horizontal: false, vertical: true)
            .hidden()
            .accessibilityHidden(true)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { transcriptEditorTextHeight = $0 }
    }

    @ViewBuilder
    private func documentReader(_ inputs: MeetingDocumentInputs, widths: MeetingDocumentColumnWidths,
                                scrollsAsWhole: Bool, pageIsShort: Bool, isTight: Bool) -> some View {
        let meeting = inputs.meeting
        let pageIsNarrow = widths.isNarrow
        let sourceTarget = citationTarget(for: meeting)
        let shownNames = inputs.speakerNames?.meetingID == meeting.id ? inputs.speakerNames : nil
        let editorSource = Self.editorSource(for: meeting, showsMyNotes: inputs.showsMyNotes,
                                             summaryEdited: inputs.summaryEdited)
        if meeting.source == .granolaImport, !meeting.manualNotes.isEmpty, editorSource == .summary {
            DisclosureGroup("Original manual notes from Granola", isExpanded: $showsImportedNotes) {
                MeetingNotesView(markdown: meeting.manualNotes)
                    .frame(height: scrollsAsWhole ? nil : rem(MeetingPageMetrics.importedNotesHeight))
            }
            .disclosureGroupStyle(TranscriberDisclosureStyle())
            .frame(width: widths.columnWidth, alignment: .leading)
        }
        if meeting.source == .granolaImport, inputs.documentMode == .notes,
           meeting.formattedNotes.isEmpty, !inputs.summaryEdited {
            Text("No summary was included in this export.")
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: widths.columnWidth, alignment: .leading)
        }
        if meeting.source == .granolaImport, inputs.documentMode == .transcript, meeting.rawTranscript.isEmpty {
            Text("No transcript was included in this export.")
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: widths.columnWidth, alignment: .leading)
        }
        let displayMarkdown = Self.notesDisplayContent(
            for: meeting, citation: sourceTarget?.citation,
            speakerNames: shownNames?.names ?? [:], showsMyNotes: inputs.showsMyNotes
        )
        // The editor hands its last words over while the switch already points at the other note,
        // so it carries the side it was built for.
        let inMyNotes = inputs.showsMyNotes
        let storedMarkdown = inputs.shownNotes
        // The chapter lines of a summary are not prose: the right column lists them, or one menu
        // above the notes while the page has no column. Notes a person typed show every line.
        let hidesChapters = editorSource == .summary
        let loadedRail = inputs.contextRailMeetingID == meeting.id ? inputs.contextRail : nil
        let menuChapters = hidesChapters && widths.railHidden ? loadedRail?.chapters ?? [] : []
        let _ = notesPaneProbe?(displayMarkdown)
        let _ = transcriptNamesProbe?(meeting.id, shownNames?.meetingID)
        let notesCompact = widths.isCompact
        let people = headerPeople(for: meeting, peopleNames: inputs.peopleNames).map(\.displayName)
        let referenceDate = MeetingBrowserLogic.parseDate(meeting.startTime) ?? Date()
        // NotesBlockEditor owns TranscriberNotesToolbar and the single TextKit 2 notes view, so this pane supplies autosave and seek callbacks.
        let emptySummary = meeting.formattedNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let emptyManual = meeting.manualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasSwitch = Self.showsNotesSwitch(for: meeting, showsMyNotes: inputs.showsMyNotes,
                                              summaryEdited: inputs.summaryEdited)
        let hasHeaderRow = hasSwitch || !menuChapters.isEmpty
        // A chapters or switch row costs the first heading its height. On a narrow page the row stands
        // clear of the tab rule and the heading follows it directly, so it keeps its place.
        let headerRowSpacing: CGFloat = hasHeaderRow && pageIsNarrow ? 0 : TranscriberTheme.spacing8
        let headerRowTop: CGFloat = !hasHeaderRow && pageIsShort ? 0 : TranscriberTheme.spacing8
        let notesTopGap: CGFloat = isTight && meeting.status == .completed
            ? MeetingPageMetrics.notesTightTopGap
            : (pageIsShort ? MeetingPageMetrics.notesShortTopGap : NotesEditorMetrics.documentTopGap)
        let notesPane = VStack(alignment: .leading, spacing: headerRowSpacing) {
            notesHeaderRow(for: meeting, chapters: menuChapters, showsMyNotes: inputs.showsMyNotes,
                           summaryEdited: inputs.summaryEdited, recordingSelection: inputs.recordingSelection,
                           unreadableRecordingPath: inputs.unreadableRecordingPath)
            if emptySummary && emptyManual && !inputs.addingNotes && inputs.notesEditorRender == nil {
                let add: () -> Void = {
                    showsMyNotes = meeting.source == .meeting
                    editableNotes = ""
                    addingNotes = true
                }
                // The placed block brings a scroll view of its own, so a page that scrolls takes
                // the block as it is.
                if scrollsAsWhole {
                    emptyNotesState(add: add)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, TranscriberTheme.spacing16)
                } else {
                    emptyNotes(add: add)
                }
            } else {
            NotesBlockEditor(
                markdown: storedMarkdown,
                columnWidth: widths.columnWidth,
                hidesChapterLines: hidesChapters,
                handle: inputs.showsMyNotes ? inputs.manualNotesEditor : inputs.summaryEditor,
                people: people,
                referenceDate: referenceDate,
                playheadSeconds: { [preview = inputs.playerRenderPreview, playback = inputs.playback] in
                    Int(preview?.currentTime ?? playback.currentTime)
                },
                searchTerms: inputs.notesSearchTerms,
                savedStatus: inputs.notesSaveStatus, topGap: notesTopGap,
                leadingRoom: widths.handleRoom,
                isCompact: notesCompact,
                playsTimes: recordingCanPlay(meeting, showsMyNotes: inputs.showsMyNotes,
                                             selection: inputs.recordingSelection,
                                             unreadableRecordingPath: inputs.unreadableRecordingPath),
                renderState: inputs.notesEditorRender, scrollsWithPage: scrollsAsWhole, config: appState.config,
                onMarkdownChange: { notes in notesDidChange(notes, for: meeting, inMyNotes: inMyNotes) },
                onSeek: { seconds in seekToNotesSource(seconds, meeting: controller.meeting(id: meeting.id) ?? meeting) },
                onAskBlock: { quote in askAbout(quote, meeting: meeting) },
                onRequestMeetingChat: { controller.showMeetingChatWindow() },
                onOpenChat: { controller.showMeetingChatWindow() },
                onMessage: { message in showToast(message) }
            )
            .id("\(meeting.id)-\(inputs.showsMyNotes ? "my" : "ai")")
            .onAppear { followNotesEditor() }
            .onDisappear { followNotesEditor() }
            }
        }
        // On a short page the first line follows the tabs directly, unless a row stands between.
        .padding(.top, headerRowTop)
        .frame(width: widths.columnWidth, alignment: .leading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .opacity(inputs.documentMode == .notes ? 1 : 0)
        .allowsHitTesting(inputs.documentMode == .notes)
        .accessibilityHidden(inputs.documentMode != .notes)
        // The pane out of sight adds no length to a page that scrolls.
        .frame(height: scrollsAsWhole && inputs.documentMode != .notes ? 0 : nil, alignment: .top)

        ZStack(alignment: .topLeading) {
            if inputs.documentMode == .notes || inputs.notesEditorRender != nil {
                notesPane
            }
            if inputs.documentMode == .transcript || inputs.transcriptBuiltFor == meeting.id {
                transcriptPane(inputs, names: shownNames, scrollsAsWhole: scrollsAsWhole)
                    .onAppear { transcriptBuiltFor = meeting.id }
                    .opacity(inputs.documentMode == .transcript ? 1 : 0)
                    .allowsHitTesting(inputs.documentMode == .transcript)
                    .accessibilityHidden(inputs.documentMode != .transcript)
                    .frame(height: scrollsAsWhole && inputs.documentMode != .transcript ? 0 : nil, alignment: .top)
            }
        }
        .frame(width: widths.columnWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    /// Opens the meeting's chat with the words the person asked about above the question.
    private func askAbout(_ quote: NotesAskQuote, meeting: MeetingRecord) {
        controller.showMeetingChatWindow(quote: MeetingChatQuote(meetingID: meeting.id, text: quote.text, time: quote.time))
    }

    private func transcriptPane(_ inputs: MeetingDocumentInputs, names: MeetingSpeakerNamesModel?,
                                scrollsAsWhole: Bool) -> some View {
        PerformanceCounters.count(.transcriptBuild)
        let meeting = inputs.meeting
        let sourceTarget = citationTarget(for: meeting)
        return VStack(alignment: .leading, spacing: 0) {
            transcriptNames(names, meeting: meeting, inputs: inputs, scrollsAsWhole: scrollsAsWhole)
            MeetingTranscriptView(
                transcript: meeting.rawTranscript,
                citationRange: sourceTarget.flatMap { $0.showsTranscript ? $0.locate(in: meeting.rawTranscript) : nil },
                speakerNames: names,
                presetFindQuery: inputs.searchFindQuery,
                findFocusRequest: inputs.transcriptFindFocus,
                playback: transcriptPlayback(for: meeting),
                meetingStart: MeetingBrowserLogic.parseDate(meeting.startTime),
                pauses: meeting.pauses,
                recordedLength: meeting.durationSeconds,
                isImported: meeting.source == .audioImport,
                scrollsWithPage: scrollsAsWhole,
                seekRequest: inputs.transcriptSeekRequest,
                speakerSections: { message in speakerSections(for: message, meeting: meeting, allowsLine: true) },
                onQuoteTurn: { quoteTurn = $0 },
                onAddToNotes: { addToNotes($0, meeting: meeting) }
            )
        }
    }

    /// The names that still need an answer, above the lines they belong to: first the ones a new
    /// transcription lost, then the suggested ones. They scroll on their own past a third of the page.
    @ViewBuilder
    private func transcriptNames(_ names: MeetingSpeakerNamesModel?, meeting: MeetingRecord,
                                 inputs: MeetingDocumentInputs, scrollsAsWhole: Bool) -> some View {
        if let names {
            let dropped = inputs.droppedSpeakerNames?.meetingID == meeting.id ? inputs.droppedSpeakerNames : nil
            let hasDropped = dropped.map { !$0.entries.isEmpty || $0.errorMessage != nil } ?? false
            if hasDropped || !names.suggestions.isEmpty || names.errorMessage != nil {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let dropped { MeetingDroppedSpeakerNamesList(model: dropped, speakerNames: names) }
                        MeetingSpeakerSuggestionChips(model: names)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                // On a page that scrolls they stand whole, so no second list takes the wheel.
                .frame(maxHeight: scrollsAsWhole ? nil
                    : max(inputs.pageContentHeight / 3, rem(MeetingPageMetrics.namesMinimumHeight)))
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func seekToNotesSource(_ seconds: Int, meeting: MeetingRecord) {
        // A time link holds the place in the recording already, never a time on the clock.
        seek(toPlace: TimeInterval(seconds), meeting: meeting)
    }

    private func seekToSourceTime(_ time: String, meeting: MeetingRecord) {
        guard let seconds = ContextRailModel.clockSeconds(time).map({ TranscriptPlayback.place(ofSourceTime: $0, in: meeting) }) else { return }
        seek(toPlace: seconds, meeting: meeting)
    }

    private func seek(toPlace seconds: TimeInterval, meeting: MeetingRecord) {
        if documentMode != .transcript { documentMode = .transcript }
        transcriptSeekSerial += 1
        transcriptSeekRequest = TranscriptSeekRequest(serial: transcriptSeekSerial, seconds: seconds)
        if let playback = transcriptPlayback(for: meeting) {
            playback.seek(toTime: seconds)
        }
    }

    // MARK: - Transcript speaker picker

    /// The people picker of one transcript row. A live row names whole speakers only, because the
    /// live text is still being written and a one-line split would rewrite it underneath.
    private func speakerSections(for message: TranscriptChatMessage, meeting: MeetingRecord,
                                 allowsLine: Bool) -> [TranscriberActionSection] {
        guard let label = message.speaker, let model = speakerNames, model.meetingID == meeting.id else { return [] }
        return TranscriptSpeakerPicker.sections(
            label: label,
            sourceLine: allowsLine ? (message.sourceLine ?? message.id) : nil,
            people: model.people,
            currentPersonID: model.assignedPersonID(for: label),
            perform: { pick in
                if case .newPerson = pick.target {
                    newSpeakerName = ""
                    pendingSpeakerPick = pick
                } else {
                    applySpeakerPick(pick, meeting: meeting)
                }
            }
        )
    }

    /// The picker of an unnamed voice in the rail, which names every line of that speaker.
    private func railSpeakerSections(_ person: ContextRailModel.Person, meeting: MeetingRecord) -> [TranscriberActionSection] {
        speakerSections(for: TranscriptChatMessage(id: 0, timestamp: nil, speaker: person.label ?? person.name, text: ""),
                        meeting: meeting, allowsLine: false)
    }

    /// Applies a picker choice, then offers Undo. A whole-speaker pick goes through the speaker
    /// names model, so the filter, avatars, copies and People all read the new name. The toast says
    /// what the store answered, so a name that was not saved never reads as saved.
    private func applySpeakerPick(_ pick: TranscriptSpeakerPick, meeting: MeetingRecord, newName: String? = nil) {
        guard let model = speakerNames, model.meetingID == meeting.id else { return }
        // The stored text, which can be newer than the one this row was drawn from.
        let storedTranscript: () -> String? = {
            controller.flushWaitingTranscriptSave(id: meeting.id)
            return controller.storedMeeting(id: meeting.id)?.rawTranscript
        }
        let writer = TranscriptSpeakerPickWriter(model: model, transcript: storedTranscript() ?? meeting.rawTranscript,
                                                 storedTranscript: storedTranscript) { transcript in
            // The writer made this text from the stored one a moment ago, and only that one gives way.
            controller.updateMeetingTranscript(id: meeting.id, transcript: transcript,
                                               replacing: controller.storedMeeting(id: meeting.id)?.rawTranscript)
        }
        Task { @MainActor in
            do throws(TranscriptSpeakerPickWriter.Failure) {
                let saved = try await writer.save(pick, newName: newName)
                showToast(saved.message, actionLabel: "Undo", duration: 8) {
                    Task { @MainActor in
                        if await !writer.undo(saved) {
                            showToast(TranscriptSpeakerPickWriter.undoFailure(status: controller.meeting(id: meeting.id)?.status))
                        }
                    }
                }
            } catch {
                showToast(error.message)
            }
        }
    }

    // MARK: - Recording page

    private var shownRecordingLayout: RecordingLayoutMode {
        let factor = TranscriberTheme.zoom.factor
        if MeetingPageLayout.recordingFallsBackToSinglePane(width: pageContentWidth, factor: factor),
           let narrowPane {
            return narrowPane
        }
        return RecordingLayoutMode.effective(recordingLayout, width: pageContentWidth, factor: factor)
    }

    private func recordingPage(_ meeting: MeetingRecord) -> some View {
        let effective = shownRecordingLayout
        return VStack(spacing: 0) {
            if isPreparingThisMeeting(meeting) {
                TranscriberStartingBar(message: appState.meetingStartStatus ?? MeetingStartCopy.startingMessage,
                                       isShort: pageIsShort) {
                    controller.cancelMeetingPreparation()
                }
            } else {
                // The bar comes first and the notices take their own room below it, so neither can
                // cover Stop. The person's own side is the more urgent one and stands on top.
                // Centred, so a window too narrow for the bar cuts its side room first and the
                // rest of the page keeps the window's width.
                recordingBar(meeting)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { recordingBarFrame = $0 }
                    .frame(minWidth: 0, maxWidth: .infinity)
                captureRefusal(for: meeting, isShort: pageIsShort)
                ActiveMeetingModelStrip(meetingID: meeting.id, controller: controller, appState: appState,
                                        showsControl: false)
                MeetingAudioWarningNotice(appState: appState, meetingID: meeting.id, isShort: pageIsShort)
                if appState.activeMeetingCaptureID == meeting.id {
                    MeetingSystemAudioNotice(status: appState.meetingCaptureStatus,
                                             isPaused: appState.isMeetingRecordingPaused, controller: controller,
                                             microphoneIsHeard: appState.activeMeetingAudioWarning?.meetingID != meeting.id,
                                             isShort: pageIsShort)
                }
                MeetingScreenRecordingRow(meetingID: meeting.id, controller: controller, appState: appState)
            }
            HStack(alignment: .top, spacing: 0) {
                if effective == .notesOnly || effective == .sideBySide {
                    recordingNotesPane(meeting)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        // The menus of the notes reach over the transcript beside them.
                        .zIndex(1)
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
                                                meetingStart: MeetingBrowserLogic.parseDate(meeting.startTime),
                                                pauses: meeting.pauses,
                                                isPaused: appState.isMeetingRecordingPaused,
                                                isOnlyPane: effective == .transcriptOnly,
                                                isNarrow: pageIsNarrow,
                                                leadingInset: effective == .transcriptOnly
                                                    ? MeetingPageLayout.recordingTextInset(
                                                        width: pageBlockWidth, factor: TranscriberTheme.zoom.factor)
                                                    : nil,
                                                speakerNames: speakerNames,
                                                speakerSections: { message in
                                                    speakerSections(for: message, meeting: meeting, allowsLine: false)
                                                })
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // The bar and the notices under it stand on the title's margin.
        .environment(\.transcriberPageWidth, pageBlockWidth)
    }

    @ViewBuilder
    private func recordingBar(_ meeting: MeetingRecord) -> some View {
        if recordsAnotherMeeting(meeting) {
            // Pause, Stop and Mark would reach the other meeting, and the clock is that meeting's too.
            TranscriberRecordingBar(elapsed: "00:00", isEnabled: false, isShort: pageIsShort, onTogglePause: {}, onStop: {})
        } else if let elapsed = recordingElapsedText {
            recordingBar(meeting, elapsed: elapsed)
        } else if let recorded = appState.meetingRecordedTime {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                recordingBar(meeting, elapsed: recorded.clock(at: context.date))
            }
        } else {
            recordingBar(meeting, elapsed: "00:00")
        }
    }

    private func recordingBar(_ meeting: MeetingRecord, elapsed: String) -> some View {
        let capture = liveCaptureMode(for: meeting)
        let refused = isRoomyRecordingBar ? refusedMode(for: meeting) : nil
        return TranscriberRecordingBar(
            elapsed: elapsed, isPaused: appState.isMeetingRecordingPaused,
            captureMode: capture?.mode.map { MeetingCaptureModeControl.segmentTitle(for: $0) } ?? "",
            captureSymbol: capture?.mode.map { MeetingCaptureModeControl.symbol(for: $0) } ?? "mic",
            captureSections: capture.map { captureModeSections($0) } ?? [],
            refusal: refused.map { mode in
                TranscriberRecordingBar.Refusal(mode: MeetingCaptureModeControl.segmentTitle(for: mode),
                                                onRetry: { controller.retryActiveMeetingCaptureMode() })
            },
            meter: appState.meetingLevel,
            isShort: pageIsShort,
            onMark: { markMoment(meeting) },
            onTogglePause: { controller.toggleMeetingRecordingPause() },
            onStop: {
                flushTitleSave(meetingID: meeting.id)
                controller.requestStopMeetingRecording()
            }
        )
    }

    private var isRoomyRecordingBar: Bool {
        pageWidthClass.isRoomyRecordingBar
    }

    /// The mode the running meeting could not take, while the refusal still stands.
    private func refusedMode(for meeting: MeetingRecord) -> MeetingCaptureMode? {
        guard let capture = liveCaptureMode(for: meeting), capture.canRetry else { return nil }
        return capture.retryMode
    }

    /// The two modes, each with what it records.
    private func captureModeSections(_ capture: MeetingCaptureModePresentation) -> [TranscriberActionSection] {
        [TranscriberActionSection(id: "capture-mode", title: TranscriberRecordingBarLogic.captureModeTitle,
                                  actions: MeetingCaptureModeControl.order.map { mode in
            TranscriberAction(id: "capture-mode-\(mode.rawValue)", title: MeetingCaptureModeControl.segmentTitle(for: mode),
                              symbol: MeetingCaptureModeControl.symbol(for: mode),
                              isEnabled: !capture.isSwitching,
                              subtitle: MeetingCaptureModeControl.sourceExplanation(for: mode),
                              mark: capture.mode == mode ? .on : .off) {
                if capture.mode != mode { controller.setActiveMeetingCaptureMode(mode) }
            }
        }, kind: .radio)]
    }

    /// The models of the running meeting, for the date line under the title.
    private func activeModelControl(for meeting: MeetingRecord) -> AnyView? {
        guard appState.meetingModels.active?.meetingID == meeting.id, let menu = controller.activeMeetingModelMenu else { return nil }
        return AnyView(MeetingModelControl(itemID: "meeting.models.live", final: menu.final, live: menu.live,
                                           sections: menu.sections, size: .fitting))
    }

    /// Under the bar on a page where the bar has no room for the words of a refused mode. On a
    /// short page it keeps the room for the panes under it, as the notices beside it do.
    @ViewBuilder
    private func captureRefusal(for meeting: MeetingRecord, isShort: Bool) -> some View {
        if !isRoomyRecordingBar, let mode = refusedMode(for: meeting) {
            TranscriberNotice(style: .warning,
                              message: TranscriberRecordingBarLogic.refusalText(MeetingCaptureModeControl.segmentTitle(for: mode)),
                              actionTitle: TranscriberRecordingBarLogic.retryTitle,
                              action: { controller.retryActiveMeetingCaptureMode() })
                .transcriberPageGutter()
                .padding(.top, isShort ? TranscriberTheme.spacing4 : TranscriberTheme.spacing8)
                .padding(.bottom, isShort ? 0 : TranscriberTheme.spacing8)
        }
    }

    /// Adds the time to the notes. Where only the transcript is in view the page says so.
    private func markMoment(_ meeting: MeetingRecord) {
        insertRecordingMark(meeting: meeting)
        if shownRecordingLayout == .transcriptOnly { showToast("Marked in your notes") }
    }

    private func recordingNotesPane(_ meeting: MeetingRecord) -> some View {
        let editable = canEditManualNotes(for: meeting)
        return VStack(alignment: .leading, spacing: 0) {
            // The switch in the path row names the one pane of a narrow page.
            if !pageIsNarrow {
                notesPaneHeader("My notes", inset: MeetingPageMetrics.paneHeaderHorizontalPadding)
            }
            manualNotesBlockEditor(meeting, editable: editable, fillsPane: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .overlay(alignment: .bottomLeading) { manualNotesSavingLabel }
        }
        .background(TranscriberTheme.backgroundBase)
    }

    /// The one header line of a notes pane, across the whole pane like the live transcript's.
    private func notesPaneHeader(_ title: String, inset: CGFloat) -> some View {
        TranscriberPaneHeader(
            title: title,
            fixedHeight: pageIsNarrow ? MeetingPageMetrics.paneHeaderNarrowHeight : MeetingPageMetrics.paneHeaderHeight,
            horizontalInset: inset,
            showsBottomHairline: true,
            leading: {
                TranscriberIcon(.fileText, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.textSecondary)
            },
            accessory: { EmptyView() }
        )
    }

    /// The empty notes block: no editor frame and no toolbar until the person asks to write. It
    /// stands where every empty part of a page does, at every size.
    private func emptyNotes(add: @escaping () -> Void) -> some View {
        emptyNotesState(add: add)
            .transcriberEmptyPlacement()
    }

    private static let emptyNotesTitle = "No notes for this meeting"
    private static let emptyNotesDetail = "Add your own notes and they are saved with this meeting."

    private func emptyNotesState(add: @escaping () -> Void) -> some View {
        TranscriberEmptyState(symbol: "doc.text", title: Self.emptyNotesTitle, detail: Self.emptyNotesDetail) {
            addNotesButton(add)
        }
    }

    private func addNotesButton(_ add: @escaping () -> Void) -> some View {
        Button(action: add) {
            HStack(spacing: TranscriberTheme.spacing4) {
                TranscriberIcon(.plus, size: TranscriberTheme.glyphSmall)
                Text("Add notes")
                    .font(TranscriberTheme.callout())
                    .lineLimit(1)
            }
            .padding(.horizontal, TranscriberTheme.spacing12)
        }
        .buttonStyle(.transcriber(.secondary, size: .regular))
        .accessibilityIdentifier("meeting.notes.add")
    }

    /// The always-editable block editor for the live and processing My notes pane, or the block
    /// that starts the notes while there are none.
    @ViewBuilder
    private func manualNotesBlockEditor(_ meeting: MeetingRecord, editable: Bool, fillsPane: Bool,
                                        leadingMargin: CGFloat? = nil) -> some View {
        if manualNotesAreEmpty {
            emptyNotes { addingNotes = true }
                .disabled(!editable)
                .padding(.horizontal, fillsPane ? 0 : MeetingPageLayout.recordingTextInset(
                    width: pageBlockWidth, factor: TranscriberTheme.zoom.factor))
        } else {
            manualEditor(meeting, editable: editable, fillsPane: fillsPane, leadingMargin: leadingMargin)
        }
    }

    /// In the pane of a recording the text starts under the page title. A pane that already is the
    /// text column is filled, and the block handle hangs in the margin beside it.
    private func manualEditor(_ meeting: MeetingRecord, editable: Bool, fillsPane: Bool,
                              leadingMargin: CGFloat?) -> some View {
        GeometryReader { proxy in
            let factor = TranscriberTheme.zoom.factor
            let inset = fillsPane ? 0 : MeetingPageLayout.recordingTextInset(width: pageBlockWidth, factor: factor)
            let column = MeetingPageLayout.paneNotesColumnWidth(pane: proxy.size.width, inset: inset, factor: factor)
            // A pane that is the text column itself is centred unless its caller says where it
            // stands, so half of what is left stands beside it.
            let handleMargin = leadingMargin ?? max((pageBlockWidth - proxy.size.width) / 2, 0)
            NotesBlockEditor(
                markdown: editableManualNotes,
                columnWidth: column,
                hidesChapterLines: false,
                handle: manualNotesEditor,
                people: headerPeople(for: meeting).map(\.displayName),
                referenceDate: MeetingBrowserLogic.parseDate(meeting.startTime) ?? Date(),
                playheadSeconds: { recordingPlayheadSeconds() },
                searchTerms: [],
                savedStatus: manualNotesSaveStatus == .saved ? .saved : .saving,
                topGap: notesTopGap,
                leadingRoom: MeetingPageLayout.handleRoom(inset: fillsPane ? handleMargin : inset, factor: factor),
                isCompact: column <= NotesEditorMetrics.narrowContentWidth * factor,
                renderState: manualNotesEditorRender, config: appState.config,
                onMarkdownChange: { notes in
                    guard editable else { return }
                    editableManualNotes = notes
                    addingNotes = true
                    saveManualNotes(meetingID: meeting.id, notes: notes)
                },
                onSeek: { _ in },
                onAskBlock: { quote in askAbout(quote, meeting: meeting) },
                onRequestMeetingChat: { controller.showMeetingChatWindow() },
                onMessage: { message in showToast(message) }
            )
            .frame(width: column)
            .onAppear { followNotesEditor() }
            .onDisappear { followNotesEditor() }
            .padding(.leading, inset)
        }
        .accessibilityHint("Add a notes line with the current time (Command-Shift-M)")
    }

    private func recordingPlayheadSeconds() -> Int {
        // Without the pauses, so a time in the notes is the place in the recording.
        appState.meetingRecordedTime.map { Int($0.seconds(at: Date())) } ?? 0
    }

    private func insertRecordingMark(meeting: MeetingRecord) {
        let prefix = MeetingMark.prefix(for: Date(), timeZone: .current)
        guard let notes = manualNotesEditor.addMark(prefix, to: editableManualNotes) else { return }
        editableManualNotes = notes
        saveManualNotes(meetingID: meeting.id, notes: notes)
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
        let padding = MeetingPageLayout.headerHorizontalPadding(width: pageBlockWidth, factor: factor)
        let available = max(pageBlockWidth - padding * 2, 0)
        let bannerWidth = MeetingPageLayout.processingBannerWidth(available: available, factor: factor)
        let notesWidth = MeetingPageLayout.documentColumnWidth(available: pageBlockWidth, factor: factor)
        let rows = processingRows(for: meeting)
        let banner = TranscriberNotice(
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
        return Group {
            if manualNotesAreEmpty {
                // A window too low for the empty block under the card takes its quiet inline form,
                // and only one too low for that scrolls the whole page. So the sentence is never
                // cut and the button never lies past the edge without a sign.
                ViewThatFits(in: .vertical) {
                    VStack(spacing: 0) {
                        banner
                        ZStack {
                            // The placed block takes any height, so this copy measures it with the
                            // room the placement keeps under its button. A page too low for that
                            // room then takes the inline form instead of a squeezed block.
                            startNotesBlock(meeting)
                                .padding(.vertical, rem(TranscriberEmptyPlacementLogic.tightMargin))
                                .hidden().accessibilityHidden(true)
                            startNotesBlock(meeting).transcriberEmptyPlacement()
                        }
                        .frame(width: notesWidth)
                        .padding(.top, notesPaneTopMargin)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    }
                    VStack(spacing: TranscriberTheme.spacing16) {
                        banner
                        inlineStartNotesBlock(meeting)
                            .frame(width: bannerWidth)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, TranscriberTheme.spacing16)
                    .frame(maxHeight: .infinity, alignment: .top)
                    ScrollView {
                        VStack(spacing: TranscriberTheme.spacing16) {
                            banner
                            startNotesBlock(meeting)
                                .frame(width: notesWidth)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, TranscriberTheme.spacing16)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            } else {
                VStack(spacing: 0) {
                    banner
                    // Written text shares the card's left line, which the title follows too. The
                    // handle hangs in the margin that line leaves, not in half of what the narrower
                    // pane leaves.
                    framedNotesPane(meeting, title: "My notes", maxWidth: notesWidth,
                                    leadingMargin: documentInset(for: meeting))
                        .frame(width: bannerWidth, alignment: .leading)
                        .padding(.top, notesPaneTopMargin)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    /// The empty block of the person's own notes, before it takes a place on a page.
    private func startNotesBlock(_ meeting: MeetingRecord) -> some View {
        emptyNotesState { addingNotes = true }
            .disabled(!canEditManualNotes(for: meeting))
    }

    /// The same words and button on fewer lines. The inline empty state draws no detail line, so
    /// the sentence stands under it.
    private func inlineStartNotesBlock(_ meeting: MeetingRecord) -> some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            TranscriberEmptyState(symbol: "doc.text", title: Self.emptyNotesTitle,
                                  showsGlyph: false, layout: .inline) {
                addNotesButton { addingNotes = true }
            }
            Text(Self.emptyNotesDetail)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .disabled(!canEditManualNotes(for: meeting))
    }

    private func manualNotesPage(_ meeting: MeetingRecord) -> some View {
        let factor = TranscriberTheme.zoom.factor
        let width = MeetingPageLayout.documentColumnWidth(available: pageBlockWidth, factor: factor)
        return VStack(spacing: 0) {
            recordingRecovery(for: meeting, columnWidth: width)
            if meeting.status == .failed { screenVideo(for: meeting, columnWidth: width) }
            editableNotesPane(meeting, title: "My notes", maxWidth: width)
                .padding(.top, notesPaneTopMargin)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder
    private func editableNotesPane(_ meeting: MeetingRecord, title: String, maxWidth: CGFloat) -> some View {
        if manualNotesAreEmpty {
            // Empty notes draw no pane header, frame or toolbar, only the row that offers to start them.
            manualNotesBlockEditor(meeting, editable: canEditManualNotes(for: meeting), fillsPane: true)
                .frame(width: maxWidth, alignment: .leading)
        } else {
            framedNotesPane(meeting, title: title, maxWidth: maxWidth)
        }
    }

    private var manualNotesAreEmpty: Bool {
        editableManualNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !addingNotes
    }

    /// `leadingMargin` is the room left of a pane that does not stand centred on the page.
    private func framedNotesPane(_ meeting: MeetingRecord, title: String, maxWidth: CGFloat,
                                 leadingMargin: CGFloat? = nil) -> some View {
        let editable = canEditManualNotes(for: meeting)
        return VStack(alignment: .leading, spacing: 0) {
            notesPaneHeader(title, inset: 0)
            manualNotesBlockEditor(meeting, editable: editable, fillsPane: true, leadingMargin: leadingMargin)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .overlay(alignment: .bottomLeading) { manualNotesSavingLabel }
        }
        .frame(width: maxWidth)
        .background(TranscriberTheme.backgroundBase)
    }

    // MARK: - Action bar

    /// The first row of the page in every state, with one key for Copy. It names the page by its
    /// glyph and title, as the bar of every page does, and the saved status follows the name.
    private func pageActionBar(_ meeting: MeetingRecord) -> some View {
        let bar = barContent(for: meeting)
        let hasTabs = MeetingDocumentTabsPolicy.showsTabs(status: meeting.status)
        let saved = notesSaveStatus == .saved
        // A tight bar gives up the resting status before the name. A save that waits still says so.
        let showsStatus = hasTabs && documentMode == .notes
            && (!saved || pageWidthClass.showsSavedStatus)
        return TranscriberActionBar(
            title: bar.title,
            detail: bar.detail,
            titleSymbol: .waveform,
            toast: bar.toast,
            toastActionLabel: bar.toastActionLabel,
            onToastAction: { runToastAction() },
            savedStatus: showsStatus ? (saved ? "Saved on this Mac" : "Saving") : nil,
            savedStatusShowsCheck: saved,
            history: notesHistory.map { steps in
                TranscriberActionBarHistory(canUndo: steps.canUndo, canRedo: steps.canRedo,
                                            onUndo: { historySession?.controller.undo() },
                                            onRedo: { historySession?.controller.redo() })
            },
            primaryLabel: bar.primaryLabel,
            onPrimary: { runPrimary(for: meeting) },
            primaryEnabled: canCopy(meeting),
            primaryShortcut: MeetingDetailShortcuts.copy,
            onAsk: { controller.showMeetingChatWindow() },
            onActions: { togglePanel() },
            placement: .header,
            barHeight: TranscriberActionBar.height
        )
    }

    // MARK: - Context rail data

    private func loadContextRail(for meeting: MeetingRecord) async {
        meetingLinks = controller.meetingThreadContext(for: meeting.id).map(MeetingLinks.init) ?? MeetingLinks()
        let names = controller.speakerDisplayNames(meetingID: meeting.id)
        let prints: [SpeakerVoiceprint]
        do {
            prints = try controller.speakerIdentityStore.speakerVoiceprints(meetingID: meeting.id)
        } catch {
            Self.logger.error("speaker_voiceprints_failed meeting=\(meeting.id, privacy: .public) error=\(String(describing: error), privacy: .private)")
            prints = []
        }
        let shownNames = speakerNames?.meetingID == meeting.id ? speakerNames : nil
        var labelsByName: [String: String] = [:]
        let durations: [(name: String, seconds: TimeInterval)] = prints.map { print in
            let resolved = names[print.speakerLabel] ?? shownNames?.displayName(for: print.speakerLabel) ?? print.speakerLabel
            if labelsByName[resolved] == nil { labelsByName[resolved] = print.speakerLabel }
            return (name: resolved, seconds: print.speechSeconds)
        }
        var model = ContextRailModel()
        model.people = ContextRailModel.people(from: durations).map { person in
            var labelled = person
            labelled.label = labelsByName[person.name]
            return labelled
        }
        if !model.hasTalkTime {
            let labels = TranscriptFind.speakers(in: TranscriptTurns.cachedTurns(from: meeting.rawTranscript))
            model.people = ContextRailModel.people(fromSpeakers: labels, names: shownNames?.names ?? names)
        }
        let notes = Self.notesDisplayContent(
            for: meeting, citation: nil,
            speakerNames: shownNames?.names ?? names, showsMyNotes: showsMyNotes
        )
        model.chapters = ContextRailModel.chapters(fromNotes: notes).map { chapter in
            var chapter = chapter
            chapter.place = TranscriptPlayback.place(ofSourceTime: chapter.seconds, in: meeting)
            return chapter
        }
        let folder: [ContextRailModel.Sibling]
        if let folderID = meeting.folderID {
            model.folderTitle = appState.folders.first { $0.id == folderID }?.name
            folder = appState.folderBrowserMeetings
                .filter { $0.folderID == folderID && $0.id != meeting.id }
                .sorted { $0.startTime > $1.startTime }
                .map { (meetingID: $0.id, title: $0.title, startTime: $0.startTime, durationSeconds: $0.durationSeconds) }
        } else {
            folder = []
        }
        let sharing: [RelatedMeeting]
        do {
            sharing = try await controller.relatedMeetings(meetingID: meeting.id, limit: MeetingPageMetrics.relatedReadLimit)
        } catch {
            Self.logger.error("related_meetings_failed meeting=\(meeting.id, privacy: .public) error=\(String(describing: error), privacy: .private)")
            sharing = []
        }
        let lengths = Dictionary(appState.folderBrowserMeetings.map { ($0.id, $0.durationSeconds) }, uniquingKeysWith: { first, _ in first })
        let related = ContextRailModel.relatedRows(
            shared: sharing.map { entry in
                (meetingID: entry.meetingID, title: entry.title, startTime: entry.startTime,
                 durationSeconds: lengths[entry.meetingID] ?? 0)
            },
            folder: folder, openMeetingID: meeting.id
        )
        model.shared = related.shared
        model.related = related.folder
        guard !Task.isCancelled, meeting.id == self.meeting?.id else { return }
        contextRail = model
        contextRailMeetingID = meeting.id
    }

    /// Where the text column of this page starts, which the title and every notice share.
    private func documentInset(for meeting: MeetingRecord) -> CGFloat {
        MeetingPageLayout.titleLeadingInset(status: meeting.status, width: pageBlockWidth,
                                            railWidth: contextRailRoom(for: meeting), factor: TranscriberTheme.zoom.factor)
    }
}

// MARK: - 11c. MEETING PAGE PARTS

/// Places a notice on the meeting's text column, which starts where the title does.
private struct DocumentColumn: ViewModifier {
    let leading: CGFloat
    let width: CGFloat

    func body(content: Content) -> some View {
        content
            .frame(width: width, alignment: .leading)
            .padding(.leading, leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The title over the date line with the people at the right end, centred on both lines. A date line
/// too long for the room beside the people takes its second line there, and only one whose two lines
/// still do not fit takes the whole width, with the people on the title. The people give up their
/// faces before the title is cut. A head so narrow that its date line wraps stands the people at the
/// end of the date and the length, which is the middle of its lines, and the title takes the whole
/// width. One set of views in every form, so the title keeps the keyboard while the page changes.
private struct MeetingHeaderBlock: Layout {
    let gap: CGFloat
    /// Only a narrow page folds the people for the sake of the title.
    let collapsesPeople: Bool
    /// True where the date line wraps, so the date and the length leave room at their end.
    let peopleOnDateLine: Bool
    /// What stands between the times and the folder while they share one line: the rule and its gaps.
    let dateLineSeparator: CGFloat

    struct Plan {
        var title = CGSize.zero
        var meta = CGSize.zero
        var people = CGSize.zero
        var titleWidth: CGFloat = 0
        var metaWidth: CGFloat = 0
        var peopleMiddle: CGFloat = 0
        var peopleProposal = ProposedViewSize.unspecified
    }

    struct Cache {
        var width: CGFloat?
        var plan: Plan?
    }

    func makeCache(subviews: Subviews) -> Cache { Cache() }

    func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = Cache()
    }

    private func measure(width: CGFloat, _ subviews: Subviews) -> Plan? {
        guard subviews.count == 5 else { return nil }
        if peopleOnDateLine, let plan = dateLinePlan(width: width, subviews) { return plan }
        var plan = Plan()
        if collapsesPeople {
            let wholeTitle = subviews[3].sizeThatFits(.unspecified).width
            plan.peopleProposal = ProposedViewSize(width: max(width - wholeTitle - gap, 0), height: nil)
        }
        plan.people = subviews[2].sizeThatFits(plan.peopleProposal)
        let metaWidth = twoLineWidth(subviews)
        let besideMeta = width - metaWidth - gap
        if collapsesPeople, plan.people.width > besideMeta + 0.5, besideMeta > 0 {
            // Folded people beside both lines read better than whole ones pushed up to the title.
            let folded = subviews[2].sizeThatFits(ProposedViewSize(width: besideMeta, height: nil))
            if folded.width <= besideMeta + 0.5 {
                plan.peopleProposal = ProposedViewSize(width: besideMeta, height: nil)
                plan.people = folded
            }
        }
        plan.titleWidth = max(width - plan.people.width - (plan.people.width > 0 ? gap : 0), 0)
        plan.title = subviews[0].sizeThatFits(ProposedViewSize(width: plan.titleWidth, height: nil))
        let sharesRow = metaWidth <= plan.titleWidth + 0.5
        plan.metaWidth = sharesRow ? plan.titleWidth : width
        plan.meta = subviews[1].sizeThatFits(ProposedViewSize(width: plan.metaWidth, height: nil))
        plan.peopleMiddle = (sharesRow ? plan.title.height + plan.meta.height : plan.title.height) / 2
        return plan
    }

    /// The width of the date line's two line form with nothing shortened. Asked for no width, a line
    /// that may wrap answers with its one line form, so the two lines are taken apart from it.
    private func twoLineWidth(_ subviews: Subviews) -> CGFloat {
        let whole = subviews[1].sizeThatFits(.unspecified).width
        guard !peopleOnDateLine else { return whole }
        let times = subviews[4].sizeThatFits(.unspecified).width
        return max(times, whole - times - dateLineSeparator)
    }

    /// Nil when even the folded people find no room beside the date and the length, as at twice the
    /// zoom in the smallest window. They then stay on the title line.
    private func dateLinePlan(width: CGFloat, _ subviews: Subviews) -> Plan? {
        let times = subviews[4].sizeThatFits(.unspecified)
        let room = max(width - times.width - gap, 0)
        var plan = Plan()
        plan.peopleProposal = ProposedViewSize(width: room, height: nil)
        plan.people = subviews[2].sizeThatFits(plan.peopleProposal)
        guard plan.people.width <= room else { return nil }
        plan.titleWidth = width
        plan.metaWidth = width
        plan.title = subviews[0].sizeThatFits(ProposedViewSize(width: width, height: nil))
        plan.meta = subviews[1].sizeThatFits(ProposedViewSize(width: width, height: nil))
        plan.peopleMiddle = plan.title.height + times.height / 2
        return plan
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        guard width.isFinite, let plan = measure(width: width, subviews) else { return .zero }
        cache.width = width
        cache.plan = plan
        return CGSize(width: width, height: max(plan.title.height + plan.meta.height, plan.people.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let plan: Plan
        if let cached = cache.plan, let cachedWidth = cache.width, abs(cachedWidth - bounds.width) <= 0.5 {
            plan = cached
        } else if let measured = measure(width: bounds.width, subviews) {
            plan = measured
        } else {
            return
        }
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(width: plan.titleWidth, height: nil))
        subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.minY + plan.title.height), anchor: .topLeading,
                          proposal: ProposedViewSize(width: plan.metaWidth, height: nil))
        subviews[2].place(at: CGPoint(x: bounds.maxX, y: bounds.minY + plan.peopleMiddle), anchor: .trailing,
                          proposal: plan.peopleProposal)
        // Hidden, they are only measured.
        subviews[3].place(at: bounds.origin, anchor: .topLeading, proposal: .zero)
        subviews[4].place(at: bounds.origin, anchor: .topLeading, proposal: .zero)
    }
}

/// What the notes on screen can take back and bring again.
private struct NotesHistoryState: Equatable {
    var canUndo: Bool
    var canRedo: Bool
}

/// Reads the steps of one editor. It is a view of its own, so a typed letter does not draw the page again.
private struct NotesHistoryReader: View {
    @ObservedObject var session: NotesBlockEditorSession
    let report: (NotesHistoryState) -> Void

    var body: some View {
        Color.clear
            .onChange(of: NotesHistoryState(canUndo: session.undoAvailable, canRedo: session.redoAvailable),
                      initial: true) { _, steps in report(steps) }
            .accessibilityHidden(true)
    }
}

private struct HeaderPeopleControl: View {
    let links: [TranscriberPersonLink]
    let meetingID: Int64
    let people: [MeetingParticipantDraft]
    let onEditPeople: () -> Void
    @Environment(\.meetingPersonCardRender) private var renderCard
    @Environment(\.meetingPageRenderRingsPeople) private var ringsCount
    @State private var anchor = TranscriberMenuAnchorModel()
    @State private var presented = false

    private var countText: String {
        MeetingHeaderText.peopleCount(max(people.count, links.count))
    }

    /// The faces and the count. In less room one face stands for them with the rest as a plus, and
    /// with no room for a face the count stands alone, whose list still names everyone.
    var body: some View {
        ViewThatFits(in: .horizontal) {
            line {
                TranscriberAvatarStack(links: links, meetingID: meetingID,
                                       faces: TranscriberBrowserMetrics.avatarLimit)
            }
            // Never a plus on its own, which would read as a second count with nobody behind it.
            line {
                TranscriberAvatarStack(links: links, meetingID: meetingID, faces: 1)
            }
            countButton
        }
        .background(TranscriberMenuAnchorReader(model: anchor, triggerItemID: "meeting-people-\(meetingID)",
                                                onOpen: presentPeople))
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

    private func line<Faces: View>(@ViewBuilder faces: () -> Faces) -> some View {
        HStack(spacing: TranscriberTheme.spacing6 + TranscriberTheme.spacing8) {
            if !links.isEmpty { faces() }
            countButton
        }
        .fixedSize()
    }

    @ViewBuilder
    private var countButton: some View {
        if !people.isEmpty {
            Button { presentPeople() } label: {
                HStack(spacing: TranscriberTheme.spacing4) {
                    Text(countText)
                        .font(TranscriberTheme.font(size: MeetingPageMetrics.headerCountSize))
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    TranscriberIcon(.caretDown, size: rem(MeetingPageMetrics.metadataIconSize))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                }
                // The room inside the plate, given back outside it, so the words end on the page
                // margin and the plate and its ring hang clear of the word.
                .padding(.horizontal, TranscriberTheme.spacing8)
                .frame(minHeight: TranscriberTheme.controlHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.transcriber(.quiet))
            .padding(.horizontal, -TranscriberTheme.spacing8)
            .transcriberPictureState(ringsCount ? .focused : nil)
            .help("People in this meeting")
            .accessibilityLabel("\(countText), opens the list")
            .fixedSize()
        }
    }

    /// One row per person, whose page holds the same card and commands as the face, and the editor last.
    private var peopleSections: [TranscriberActionSection] {
        [
            TranscriberActionSection(id: "people", title: countText, actions: links.map { link in
                TranscriberAction(id: "person-\(link.person.participantIdentifier)", title: link.person.displayName,
                                  symbol: "person.crop.circle", avatarName: link.person.displayName) {
                    // The panel closes before the card takes its place on the same anchor.
                    DispatchQueue.main.async {
                        guard let window = anchor.window else { return }
                        present(link: link, in: window)
                    }
                }
            }),
            TranscriberActionSection(id: "people-edit", actions: [
                TranscriberAction(id: "people-edit", title: MeetingPeopleSheet.editTitle, symbol: "person.2",
                                  shortcut: MeetingDetailShortcuts.people, perform: onEditPeople),
            ]),
        ]
    }

    private func presentPeople() {
        guard let window = anchor.window else { return }
        presented = true
        let request = TranscriberMenuPanelRequest(title: countText, sections: peopleSections, variant: .list,
                                                  width: MeetingPageMetrics.personCardWidth,
                                                  onClose: { presented = false })
        TranscriberMenuPanelHost.shared.present(request, anchor: .list(trigger: anchor.screenFrame), parent: window)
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
    let playback: MeetingPlaybackModel
    /// The lower card of a short page.
    var isShort = false
    /// The lowest card, of a page with very little height.
    var isTight = false
    var isMissing = false
    /// Told after each read of a file whether it can be played.
    var onRead: (String, Bool) -> Void = { _, _ in }

    private var height: CGFloat {
        if isTight { return MeetingPageMetrics.playerCardTightHeight }
        return isShort ? MeetingPageMetrics.playerCardShortHeight : MeetingPageMetrics.playerCardHeight
    }

    var body: some View {
        TranscriberCard(style: .inset, inset: 0) {
            MeetingRecordingPlayerView(recordingPath: recordingPath, playback: playback, showsChrome: false,
                                       keepsOneRow: true, isMissing: isMissing,
                                       waveHeight: isTight ? MeetingPageMetrics.playerTightWaveHeight
                                                           : MeetingPageMetrics.playerWaveHeight,
                                       onRead: onRead)
                .padding(.horizontal, rem(MeetingPageMetrics.playerCardPadding))
                .frame(minHeight: rem(height))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct ObservedContextRail: View {
    let model: ContextRailModel
    @ObservedObject var playback: MeetingPlaybackModel
    let onSeekChapter: (ContextRailModel.Chapter) -> Void
    let onOpenRelated: (ContextRailModel.Related) -> Void
    let onOpenFolder: (() -> Void)?
    let personLink: (ContextRailModel.Person) -> TranscriberPersonLink?
    let speakerSections: (ContextRailModel.Person) -> [TranscriberActionSection]

    var body: some View {
        TranscriberContextRail(
            model: model,
            activeChapterID: ContextRailModel.activeChapterID(in: model.chapters, at: playback.currentTime),
            onSeekChapter: onSeekChapter,
            onOpenRelated: onOpenRelated,
            onOpenFolder: onOpenFolder,
            personLink: personLink,
            speakerSections: speakerSections
        )
    }
}

// MARK: - 13. MARQUEE TITLE TEXT FIELD
struct MarqueeTitleTextField: View {
    @Binding var text: String
    // A point size for TranscriberTheme.font(size:), which applies the zoom itself.
    var titleSize: CGFloat = 30
    var titleWeight: Font.Weight = .bold
    var titleTracking: CGFloat = 0
    /// Unzoomed room above and below the line, so the clipped field never cuts a descender.
    var verticalPadding: CGFloat = 4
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
            .padding(.vertical, rem(verticalPadding))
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
        !reduceMotion && containerWidth > 0 && isHovering && !isTitleFocused
            && overflowDistance > rem(MeetingPageMetrics.marqueeThreshold)
    }

    private func restartMarqueeIfNeeded() {
        guard shouldShowMarquee else {
            if marqueeOffset != 0 {
                let runID = UUID()
                marqueeRunID = runID
                withAnimation(TranscriberMotion.animation(TranscriberMotion.reveal, reduceMotion: reduceMotion)) {
                    marqueeOffset = 0
                }
            }
            return
        }

        let runID = UUID()
        marqueeRunID = runID

        marqueeOffset = 0
        let distance = overflowDistance + rem(MeetingPageMetrics.marqueeRunOut)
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
