// ───────────────────────────────────────────────────────────────
// MODULE: App State
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import Observation
import MuesliCore

// MARK: - 2. DASHBOARD TAB
enum DashboardTab: String, CaseIterable {
    case timeTurner
    case dictations
    case vidshots
    case insights
    case meetings
    case templates
    case meetingChat
    case people
    case dictionary
    case models
    case shortcuts
    case settings
    case about

    /// Reads a destination from a stored or typed name. The Timeline page folded into Meetings,
    /// so a name saved or scripted for it opens Meetings.
    static func restored(_ raw: String) -> DashboardTab? {
        raw == "timeline" ? .meetings : DashboardTab(rawValue: raw)
    }
}

// MARK: - 3. MODEL FILE OPERATION
enum ModelFileOperation: Equatable, Sendable {
    case deleting, updating
}

// MARK: - 4. Insights Section
enum InsightsSection: String, CaseIterable, Sendable {
    case streak
    case words
    case pace
    case meetings
}

// MARK: - 5. SETTINGS PANE
enum SettingsPane: String, CaseIterable, Identifiable {
    case general
    case dictation
    case meetings
    case appearance
    case experimental

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "General"
        case .dictation: return "Dictations"
        case .meetings: return "Meetings"
        case .appearance: return "Appearance"
        case .experimental: return "Experimental"
        }
    }
}

// MARK: - 6. MODELS CATEGORY
enum ModelsCategory: String, CaseIterable, Identifiable {
    case dictation
    case streaming
    case postProcessing
    case quill
    case cotypist

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dictation: return "Dictation"
        case .streaming: return "Live meetings"
        case .postProcessing: return "Cleanup"
        case .quill: return "Quill"
        case .cotypist: return "Cotypist"
        }
    }
}

// MARK: - 7. MODELS CATEGORY EXTENSION
extension ModelsCategory {
    /// Categories shown in Models: Cotypist only in builds that bundle it.
    @MainActor static var visible: [ModelsCategory] {
        allCases.filter { $0 != .cotypist || CotypistSetup.isAvailable }
    }
}

// MARK: - 8. MEETINGS NAVIGATION STATE
enum MeetingsNavigationState: Equatable {
    case browser
    case document(Int64)
}

// MARK: - 9. HISTORY DATE FILTER
enum HistoryDateFilter: String, CaseIterable, Hashable {
    case all
    case last2Days
    case lastWeek
    case last2Weeks
    case lastMonth
    case last3Months

    var label: String {
        switch self {
        case .all: return "All time"
        case .last2Days: return "Last 2 days"
        case .lastWeek: return "Last week"
        case .last2Weeks: return "Last 2 weeks"
        case .lastMonth: return "Last month"
        case .last3Months: return "Last 3 months"
        }
    }

    func fromDate(relativeTo now: Date = Date(), calendar: Calendar = .current) -> Date? {
        switch self {
        case .all:
            return nil
        case .last2Days:
            return calendar.date(byAdding: .day, value: -2, to: now)
        case .lastWeek:
            return calendar.date(byAdding: .day, value: -7, to: now)
        case .last2Weeks:
            return calendar.date(byAdding: .day, value: -14, to: now)
        case .lastMonth:
            return calendar.date(byAdding: .month, value: -1, to: now)
        case .last3Months:
            return calendar.date(byAdding: .month, value: -3, to: now)
        }
    }
}

// MARK: - 10. SPARKLE UPDATE STATUS
enum SparkleUpdateStatus: Equatable {
    case idle
    case checking
    case busy(message: String)
    case available(version: String)
    case downloaded(version: String)
    case installing(version: String)
    case upToDate
    case disabled(message: String)
    case failed(message: String)
}

// MARK: - 11. ICLOUD BRIDGE STATE
enum ICloudBridgeState: Equatable {
    case notConfigured
    case checkingICloud
    case syncing
    case active
    case needsICloud
    case needsReconnection
    case needsAccountReplacement
    case error
}

// MARK: - 12. ICLOUD BRIDGE COMPANION DISCOVERY STATE
enum ICloudBridgeCompanionDiscoveryState: Equatable {
    case idle
    case waiting
    case timedOut
}

// MARK: - 13. ACTIVE MEETING AUDIO WARNING
struct ActiveMeetingAudioWarning: Equatable {
    let meetingID: Int64
    let message: String
}

// MARK: - 14. APP STATE
@MainActor
@Observable
final class AppState {
    var privateMode = ContentPrivacy.shared.isEnabled
    // Dashboard data
    // Also changes when a mutation affects a row outside the first visible page.
    var timelineHistoryRevision: UInt64 = 0
    var timelineRows: [TimelineEntry] = [] {
        didSet { timelineHistoryRevision &+= 1 }
    }
    var dictationRows: [DictationRecord] = []
    var failedDictations: [FailedDictation] = []
    var recoveringDictationID: UUID?
    var meetingRows: [MeetingRecord] = []
    var totalMeetingCount: Int = 0
    var meetingCountsByFolder: [Int64: Int] = [:]
    var directMeetingCountsByFolder: [Int64: Int] = [:]
    var selectedMeetingID: Int64?
    var selectedMeetingRecord: MeetingRecord?
    var folders: [MeetingFolder] = []
    // A nil value means "All Meetings"
    var selectedFolderID: Int64?
    /// The folder browser's place in Folder mode, with its back and forward history. Unfiled is a
    /// place without a folder id, so the browser keeps it here beside the sidebar's selection.
    var folderBrowserHistory = FolderBrowserHistory()
    /// Every live meeting as the folder browser reads it, loaded once per sync.
    var folderBrowserMeetings: [FolderMeetingRow] = []
    /// Each meeting's people by meeting id, with their person ids, for the avatar stacks, the
    /// person cards and the person filter. One read of the People identity union per sync.
    var browserPeople: [Int64: [MeetingParticipantDraft]] = [:]
    /// A person the browser sent to the People page, and whether to start their rename there.
    /// People reads and clears it when it opens.
    var peopleDestination: (person: MeetingParticipantDraft, rename: Bool)?
    /// Participant display names by meeting id, for the folder summaries' people.
    var meetingPeopleByMeeting: [Int64: [String]] = [:]
    var meetingsNavigationState: MeetingsNavigationState = .browser

    /// Where the folder browser currently is.
    var folderBrowserLocation: MeetingsFolderLocation { folderBrowserHistory.location }
    var meetingNotesFocusRequest = 0
    var dictationStats: DictationStats = DictationStats(
        totalWords: 0, totalSessions: 0, averageWordsPerSession: 0,
        averageWPM: 0, currentStreakDays: 0, longestStreakDays: 0
    )
    var filteredDictationStats: DictationStats = DictationStats(
        totalWords: 0, totalSessions: 0, averageWordsPerSession: 0,
        averageWPM: 0, currentStreakDays: 0, longestStreakDays: 0
    )
    var meetingStats: MeetingStats = MeetingStats(totalWords: 0, totalMeetings: 0, averageWPM: 0)

    // Config-driven state
    var selectedBackend: BackendOption = .whisper
    var dictationProvider: DictationProvider = .local
    var selectedMeetingTranscriptionBackend: BackendOption = .whisper
    var selectedMeetingSummaryBackend: MeetingSummaryBackendOption = .chatGPT
    var selectedPostProcessorBackend: TranscriptCleanupBackendOption = .local
    var activePostProcessor: PostProcessorOption = PostProcessorOption.defaultOption
    let modelLibrary = ModelLibraryState()
    var settingsModelAvailability = SettingsModelAvailability()
    // Successful scans also reconcile newly mounted Models views when facts are unchanged.
    var settingsModelAvailabilityRevision = 0
    var config: AppConfig = AppConfig()
    var launchAtLoginRegistrationState: LaunchAtLoginRegistrationState = .disabled
    var interactionPermissionSnapshot: InteractionPermissionSnapshot?

    // Live status
    var isMeetingRecording: Bool = false
    var isMeetingRecordingPaused: Bool = false
    var isMeetingStarting: Bool = false
    /// Meetings whose confirmed Stop is still processing and has not saved notes yet, so a
    /// discard can still stop it. A meeting leaves the set once its notes are saved.
    var discardableStopMeetingIDs: Set<Int64> = []
    /// Capture mode picked on an upcoming event, keyed by event id.
    var eventCaptureModes: [String: MeetingCaptureMode] = [:]
    /// The mode the live meeting records in, nil when nothing records.
    var activeMeetingCaptureMode: MeetingCaptureMode?
    /// The meeting that capture mode belongs to, so a page shows the control only on that meeting.
    var activeMeetingCaptureID: Int64?
    /// A live switch in flight or just refused; the mode itself stays the engine's.
    var meetingCaptureModeSwitch = MeetingCaptureModeSwitchState()
    var meetingStartStatus: String?
    var liveMeetingTranscript: String = ""
    var meetingRetranscriptions: [Int64: MeetingRetranscriptionProgress] = [:]
    /// The stage of a confirmed Stop's processing run per meeting while it is in flight, so the
    /// processing page reads the real summary stage. A meeting with no entry is not in a stop.
    var meetingProcessingStageByMeeting: [Int64: MeetingProcessingStage] = [:]
    var modelFileMutationCount = 0
    /// Model IDs with a delete or update in flight. Their cards stay inert until it settles;
    /// this outlives the Models view so returning to it cannot start a conflicting action.
    var pendingModelFileOperations: [String: ModelFileOperation] = [:]
    /// The last visible failure per model ID, cleared when a new operation starts.
    var modelFileOperationErrors: [String: String] = [:]
    var activeAudioImportCount = 0
    var liveMeetingTranscriptOwnerID: Int64? = nil
    /// Provisional streaming tails for the live transcript view, one per
    /// source; owner-gated by `liveMeetingTranscriptOwnerID` like the transcript.
    var liveMeetingPartialYou: String = ""
    var liveMeetingPartialOthers: String = ""
    var activeMeetingAudioWarning: ActiveMeetingAudioWarning?
    var dictationState: DictationState = .idle
    var isVoiceNoteRecording: Bool = false
    var isChatGPTAuthenticated: Bool = false
    var upcomingCalendarEvents: [UnifiedCalendarEvent] = []
    var hiddenCalendarEventIDs: Set<String> = []
    /// The meeting the full-window overlay shows right now, nil when none is due.
    var meetingNowOverlay: MeetingNowCandidate?
    /// Keep the complete cache for attendee reconciliation and hidden-event pruning.
    /// Calendar presentation and passive detection share this filtered view.
    var visibleUpcomingCalendarEvents: [UnifiedCalendarEvent] {
        upcomingCalendarEvents.filter {
            !$0.isAllDay && !hiddenCalendarEventIDs.contains($0.id)
                && (!config.calendarMeetingLinksOnly || $0.meetingURL != nil)
        }
    }
    var dictionaryFileOperation: DictionaryFileOperation?
    var dictionaryFileMessage: String?
    var settingsAppleSpeechLanguages: [AppleSpeechLanguageOption] = [.system]
    var availableEventKitCalendars: [AvailableCalendar] = []
    var sparkleUpdateStatus: SparkleUpdateStatus = .idle
    var sparkleLastCheckedAt: Date?
    var iCloudSyncStatus: String?
    var isICloudSyncInProgress: Bool = false
    var isICloudBridgeActivationPending: Bool = false
    var iCloudBridgeCompanionDiscoveryState: ICloudBridgeCompanionDiscoveryState = .idle
    var iCloudBridgeState: ICloudBridgeState = .notConfigured
    var iCloudBridgeMessage: String?
    var iCloudBridgeRemoteDeviceName: String?
    var iCloudBridgeRemoteDevicePlatform: String?
    var iCloudBridgeCompanionDeviceName: String? {
        guard isICloudBridgeCompanionPlatform else { return nil }
        return iCloudBridgeRemoteDeviceName
    }
    var isICloudBridgeCompanionPlatform: Bool {
        guard let platform = iCloudBridgeRemoteDevicePlatform else { return false }
        switch platform.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "ios", "ipados":
            return true
        default:
            return false
        }
    }
    /// Synced history also covers upgrades from versions without a device record.
    var hasMobileOriginHistory = false
    var showsDeviceOriginFilter: Bool {
        iCloudBridgeCompanionDeviceName != nil || hasMobileOriginHistory
    }
    func clearUnavailableDeviceOriginFilters() {
        guard !showsDeviceOriginFilter else { return }
        if timelineOriginFilter != .all { timelineOriginFilter = .all }
        if dictationOriginFilter != .all { dictationOriginFilter = .all }
        if meetingOriginFilter != .all { meetingOriginFilter = .all }
    }
    var iCloudLastSyncSummary: String?
    var iCloudLastSyncedAt: Date?
    var contributionMilestonePrompt: ContributionMilestonePrompt?
    var pendingDiagnosticIncident: DiagnosticIncident?
    var modelPreparationTitle: String?
    var modelPreparationDetail: String?
    var modelPreparationProgress: Double?
    var isModelPreparingAfterDownload: Bool = false
    var modelPreparationIsComplete: Bool = false

    // Dictation pagination & filtering
    var dictationPageSize: Int = 50
    var dictationFromDate: String? = nil
    var dictationToDate: String? = nil
    var dictationOriginFilter: RecordOriginFilter = .all
    var dictationApplicationFilter: DictationTargetApplication?
    var dictationTargetApplications: [DictationTargetApplication] = []
    /// Dictation apps plus apps with Cotypist sessions.
    var timelineTargetApplications: [DictationTargetApplication] = []
    var hasMoreDictations: Bool = true
    var meetingOriginFilter: RecordOriginFilter = .all

    // Activity feed pagination, filtering, and session navigation state
    var timelinePageSize: Int = 50
    var timelineFromDate: String? = nil
    var timelineToDate: String? = nil
    var timelineOriginFilter: RecordOriginFilter = .all
    var timelineApplicationFilter: DictationTargetApplication?
    var timelineDateFilter: HistoryDateFilter = .all
    var hasMoreTimelineEntries: Bool = true
    var timelineScrollAnchor: String?

    // Search
    var globalSearchPresented = false
    /// Set once a Dictations setup tip is dismissed for the session, so no second setup tip
    /// takes the same slot, such as the iPhone sync invitation replacing the formatting one.
    var dictationsSetupTipsDismissed = false
    var searchQuery: String = ""
    var searchResultDictations: [DictationRecord] = []
    var searchResultMeetings: [MeetingRecord] = []
    var focusSearchField: Bool = false
    /// Bumped when Command F should focus the open meeting's transcript find field.
    var transcriptFindRequest = 0
    var isSearchActive: Bool { !searchQuery.isEmpty }

    // Navigation
    var timeTurnerDay = Date() {
        didSet {
            if timeTurnerDay != oldValue { timeTurnerSelectedRecap = nil }
        }
    }
    var timeTurnerSelectedRecap: TimeTurnerRecapSelection?
    enum TimeTurnerSection { case history, recap, todos }
    var timeTurnerSection: TimeTurnerSection = .history
    var timeTurnerShowsRecap: Bool {
        get { timeTurnerSection == .recap }
        set { timeTurnerSection = newValue ? .recap : .history }
    }
    var timeTurnerFocusedTodo: String?
    func openTimeTurnerTodo(_ id: String) {
        timeTurnerFocusedTodo = id
        timeTurnerSection = .todos
        selectedTab = .timeTurner
        timeTurnerNavigationID = UUID()
    }
    var timeTurnerSelectedCapture: VisualMemoryItem?
    // Explicit source navigation must reset the explorer's local scrub position,
    // even when it is already mounted or the same result is opened again.
    var timeTurnerNavigationID = UUID()

    func openTimeTurnerCapture(_ capture: VisualMemoryItem) {
        timeTurnerDay = capture.capturedAt
        timeTurnerSelectedCapture = capture
        timeTurnerSelectedRecap = nil
        timeTurnerShowsRecap = false
        timeTurnerNavigationID = UUID()
        selectedTab = .timeTurner
    }

    func openTimeTurnerRecap(_ recap: SavedTimeTurnerRecap, calendar: Calendar = .current) {
        let selection = TimeTurnerRecapSelection(recap)
        timeTurnerDay = selection.browsingDay(in: calendar)
        timeTurnerSelectedRecap = selection
        timeTurnerShowsRecap = true
        timeTurnerNavigationID = UUID()
        selectedTab = .timeTurner
    }

    var selectedTab: DashboardTab = .meetings
    // The face of the separate chat window the operator left, so reopening the window finds it again.
    var chatPageMode: ChatPageMode = .chat
    var selectedVidshotID: String?
    var vidshotDetailReturnsToMeetings = false
    var meetingSourceReturnsToTimeTurner = false
    var meetingChatDocumentTarget: MeetingChatDocumentTarget?
    /// Set when global search opens a meeting, so the meeting shows the match.
    var meetingSearchTarget: MeetingSearchTarget?
    var insightsReturnTab: DashboardTab = .meetings
    /// What the Meetings page lists: its meetings, or the activity feed of one kind or every kind.
    var meetingsActivity: MeetingsActivityScope = .meetings
    var insightsInitialSection: InsightsSection = .words
    var selectedSettingsPane: SettingsPane = .general
    var requestsPermissionsSettings = false
    var requestsTimeTurnerSetup = false
    var requestsTimeTurnerPermissionSetup = false
    var selectedModelsCategory: ModelsCategory = .dictation
    /// A settings heading a search result opened; the Settings page scrolls to it, then clears it.
    var settingsSearchAnchor: String?
    /// The section history of the Settings page, whose location is the section it shows. The
    /// page saves the section to `SettingsWindowStore`, so reopening lands on the last one.
    var settingsSectionHistory = SettingsSectionHistory()
    /// The Settings page section. Every move goes through the section history so the page's
    /// back and forward stacks stay in step with its section navigation and deep links.
    var selectedSettingsTab: SettingsTab {
        get { settingsSectionHistory.location }
        set {
            settingsSectionHistory.go(to: newValue)
            if let pane = newValue.pane { selectedSettingsPane = pane }
        }
    }
    /// The surface that opened the Settings page, such as Chat, read as a crumb, and nil for the
    /// menu, the key and the sidebar row.
    var settingsOpenedFrom: String?
    /// Counts Command-F presses that land while the Settings page is open. The page's search
    /// field takes focus on each change, so Find searches Settings.
    var settingsSearchFocusRequest = 0
    /// Brings the Settings page forward. The controller installs it. Without one, as in a test,
    /// opening a destination only selects it.
    @ObservationIgnored var settingsPagePresenter: (@MainActor () -> Void)?

    /// Steps the Settings page back one section in its history.
    @discardableResult
    func settingsPageBack() -> Bool {
        guard let previous = settingsSectionHistory.goBack() else { return false }
        if let pane = previous.pane { selectedSettingsPane = pane }
        return true
    }

    /// Steps the Settings page forward one section in its history.
    @discardableResult
    func settingsPageForward() -> Bool {
        guard let next = settingsSectionHistory.goForward() else { return false }
        if let pane = next.pane { selectedSettingsPane = pane }
        return true
    }
    var credentialStorageError: String?
    var pendingFeatureTourInvitation: FeatureTour?
    var activeFeatureTour: FeatureTour?
    var featureTourStepIndex: Int = 0

    // Computed
    var selectedMeeting: MeetingRecord? {
        guard let id = selectedMeetingID else { return nil }
        if let row = meetingRows.first(where: { $0.id == id }) {
            return row
        }
        guard selectedMeetingRecord?.id == id else { return nil }
        return selectedMeetingRecord
    }
}
