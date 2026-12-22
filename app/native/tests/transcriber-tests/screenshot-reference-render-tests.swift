// ───────────────────────────────────────────────────────────────
// MODULE: Screenshot Reference Render Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Draws the screenshot reference: every page, panel and shared component of the app from
// invented fixture data, in Dark, one PNG per state. It is never part of
// the normal gate: the suite is disabled unless TRANSCRIBER_SCREENSHOT_RENDER=1.
//
// Environment:
//   TRANSCRIBER_SCREENSHOT_RENDER=1  enables the suite
//   TRANSCRIBER_SCREENSHOT_ROOT      REQUIRED: the output folder. Screens go to screens/<theme>/ and
//                               components to components/<theme>/, with manifest.tsv beside them.
//   TRANSCRIBER_SCREENSHOT_THEMES    comma separated themes; dark is the only one (default dark)
//   TRANSCRIBER_SCREENSHOT_ONLY      optional comma separated shot names, to redraw a few
//   CFFIXED_USER_HOME           REQUIRED: a synthetic home folder. Several pages scan folders
//                               under the home directory, so without it a page would read the
//                               operator's real library. The suite refuses the real home.
import AppKit
import AVFoundation
import Foundation
import SQLite3
@testable import TranscriberCore
import SwiftUI
import Testing
@testable import TranscriberApp

// MARK: - 1. SUITE
private let screenshotRenderEnabled = ProcessInfo.processInfo.environment["TRANSCRIBER_SCREENSHOT_RENDER"] == "1"

@MainActor
@Suite("Screenshot reference renders", .serialized, .enabled(if: screenshotRenderEnabled, "Set TRANSCRIBER_SCREENSHOT_RENDER=1 to draw the reference"))
struct ScreenshotReferenceRenderTests {
    enum Theme: String, CaseIterable {
        case dark
    }

    /// One picture: a name, what state it shows, how big it is and how to build it.
    struct Shot {
        let name: String
        let state: String
        /// nil draws the view at its own fitting size, at `fitWidth` wide.
        var size: NSSize?
        var fitWidth: CGFloat = 560
        var zoom: TranscriberZoomStep = .percent100
        var prepare: (Fixture) -> Void = { _ in }
        let view: (Fixture) -> AnyView
        /// Runs once the hosted view has laid out in its window, for state that needs the real
        /// window, such as a right click on a registered item region.
        var afterLayout: ((Fixture, NSWindow) -> Void)? = nil
    }

    private var environment: [String: String] { ProcessInfo.processInfo.environment }

    private var themes: [Theme] {
        (environment["TRANSCRIBER_SCREENSHOT_THEMES"] ?? "dark")
            .split(separator: ",")
            .compactMap { Theme(rawValue: $0.trimmingCharacters(in: .whitespaces)) }
    }

    private var only: Set<String>? {
        guard let raw = environment["TRANSCRIBER_SCREENSHOT_ONLY"], !raw.isEmpty else { return nil }
        return Set(raw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
    }

    @Test("draw every screen and every component in every theme")
    func renderReference() async throws {
        let rootPath = try #require(environment["TRANSCRIBER_SCREENSHOT_ROOT"], "Set TRANSCRIBER_SCREENSHOT_ROOT to the output folder")
        let root = URL(fileURLWithPath: rootPath, isDirectory: true)
        // The account's home comes from the user database, not the environment, so this holds
        // even when HOME is overridden.
        let realHome = String(cString: getpwuid(getuid()).pointee.pw_dir)
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL.path
        try #require(
            home != realHome && !home.hasPrefix(realHome + "/"),
            "Set CFFIXED_USER_HOME to a synthetic folder; the home is still \(home)"
        )
        let themes = themes
        try #require(!themes.isEmpty, "TRANSCRIBER_SCREENSHOT_THEMES names no theme")
        // One region for every run, so no picture carries the drawing Mac's region format, such
        // as its locale name in a language menu or its decimal comma in a file size. English for
        // Europe gives the mockups' day-month dates, 24 hour times and a decimal point.
        UserDefaults.standard.setVolatileDomain(["AppleLocale": "en_150", "AppleLanguages": ["en"]],
                                                forName: UserDefaults.argumentDomain)
        try #require(Locale.current.identifier == "en_150", "The render locale is \(Locale.current.identifier), not en_150")
        let fixture = try Fixture.make()
        let empty = try Fixture.make(empty: true)
        defer {
            TranscriberTheme.zoom.set(TranscriberZoomStep(rawValue: 100)!)
        }
        TranscriberTheme.zoom.set(TranscriberZoomStep(rawValue: 100)!)

        var manifest: [String] = ["kind\tname\ttheme\tfile\twidth\theight\tstable\tstate"]
        let groups: [(kind: String, shots: [Shot])] = [
            ("screens", ScreenCatalog.shots(empty: empty)),
            ("components", ComponentCatalog.shots()),
        ]
        for group in groups {
            for theme in themes {
                let folder = root.appendingPathComponent(group.kind, isDirectory: true)
                    .appendingPathComponent(theme.rawValue, isDirectory: true)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                for shot in group.shots where only?.contains(shot.name) ?? true {
                    let target = shot.name.hasSuffix("-empty") || shot.name.contains("-empty-") ? empty : fixture
                    fixture.reset()
                    empty.reset()
                    TranscriberTheme.zoom.set(shot.zoom)
                    shot.prepare(target)
                    let hook = shot.afterLayout.map { hook in { (window: NSWindow) in hook(target, window) } }
                    let result = await Capture.stable(shot.view(target), size: shot.size, fitWidth: shot.fitWidth,
                                                      afterLayout: hook)
                    TranscriberTheme.zoom.set(.percent100)
                    guard let picture = result.picture else {
                        Issue.record("\(shot.name) drew nothing in \(theme.rawValue)")
                        continue
                    }
                    let url = folder.appendingPathComponent("\(shot.name).png")
                    try #require(picture.representation(using: .png, properties: [:])).write(to: url)
                    manifest.append([
                        group.kind, shot.name, theme.rawValue,
                        "\(group.kind)/\(theme.rawValue)/\(shot.name).png",
                        "\(picture.pixelsWide)", "\(picture.pixelsHigh)",
                        result.stable ? "stable" : "moving", shot.state,
                    ].joined(separator: "\t"))
                }
            }
        }
        let manifestURL = root.appendingPathComponent("manifest.tsv")
        try (manifest.joined(separator: "\n") + "\n").write(to: manifestURL, atomically: true, encoding: .utf8)
        print("SCREENSHOT-RENDER wrote \(manifest.count - 1) pictures to \(root.path)")
    }
}

// MARK: - 2. FIXTURE
/// A controller over a temporary store and config, seeded with invented meetings, a folder,
/// dictations, people with stored voices and dictionary words. Nothing here reads or writes the
/// operator's library.
@MainActor
final class Fixture {
    let controller: TranscriberController
    let store: DictationStore
    let support: URL
    var openMeetingID: Int64 = 0
    /// Chats a shot saved, deleted again by `reset` so no later picture, such as global search,
    /// finds them.
    private var savedChats: [UUID] = []
    /// The app's chat coordinator while a shot draws a stalled answer, put back by `reset`.
    private var replacedChat: MeetingChatCoordinator?
    private var answering: Task<Void, Never>?
    /// A search the Chat list starts with, for the filtered picture.
    var chatSearch: String?
    /// A search the Meetings or Dictations list starts with.
    var listSearch: String?
    /// A search the global search panel opens with over the window.
    var panelSearch: String?
    var transcriptMeetingID: Int64 = 0
    var recordingMeetingID: Int64 = 0
    var playerMeetingID: Int64 = 0
    var processingMeetingID: Int64 = 0
    var recordingPath: String = ""
    /// Render-only pins for the approved meeting page boards. The running app never sets them.
    var meetingPlayerPreview: MeetingPlayerRenderPreview?
    var meetingRecordingElapsedText: String?
    var meetingPageRenderDocumentMode: MeetingDocumentMode?
    var meetingTranscriptRenderFind: MeetingTranscriptRenderFind?
    var meetingPersonCardRender: MeetingPersonCardRender?
    var meetingNotesEditorRender: NotesEditorRenderState?
    private var boardMeetingIDs: [Int64] = []
    private var boardFolderIDs: [Int64] = []
    /// The moment the Meetings list treats as now, so the invented meetings fall on the drawn day.
    var todayNow: Date?
    /// Whether the finished group draws open for one picture; nil leaves the local state in charge.
    var finishedExpanded: Bool?
    /// The list stop one picture highlights without a click; nil leaves the list selection in charge.
    var renderSelection: MeetingsListItemID?
    /// Invented meetings added on a fixture day for a picture, deleted again by reset.
    private var seededTodayMeetingIDs: [Int64] = []
    var openPanel: MeetingsListOpenPanel = .none
    /// Whether the chat panel draws opened on its conversation, for the expanded panel picture.
    var chatPanelExpanded = false
    /// Text typed into that panel as it opens, for a picture of a filtered panel.
    var openPanelQuery: String?
    /// A seeded meeting marked failed for one picture, put back by reset.
    var failedMeetingID: Int64?
    /// The People row the screen opens on, for a picture of one person's actions.
    var peopleSelection: String?
    /// The People name the screen opens mid-edit, and the person whose meetings fold out.
    var peopleEdit: PeopleInitialEdit?
    var peopleExpanded: String?
    /// A search, selection or recording row the Shortcuts page draws itself in.
    var shortcutsPreview: ShortcutsRenderPreview?
    /// Set while the open meeting sits in the folder for the folder shot, so reset files it back.
    var movedOpenMeeting = false
    /// The nested folder and the meeting moved into it for the folder grouping pictures, put
    /// back by reset.
    var groupingChildFolderID: Int64?
    var groupingMovedMeetingID: Int64?
    var groupingMovedMeetingParentID: Int64?
    /// A third folder level under the nested folder, for the long path header picture.
    var groupingGrandchildFolderID: Int64?
    /// The folder sections the Meetings list draws folded, for the collapsed section picture.
    var collapsedSections: Set<String>?
    /// What the folder browser renders pin: view, sort, icon size, selection and folds.
    var browserRender: MeetingsFolderBrowserRenderState?
    /// Folders and meetings seeded for the folder browser pictures, removed again by reset.
    private var browserSeededFolderIDs: [Int64] = []
    private var browserSeededMeetingIDs: [Int64] = []
    /// The model the Models page selects as it appears.
    var modelsSelection: ModelsListEntry.Kind?
    /// A chip menu the Models page draws open, for the row picture.
    /// Set while a Models shot draws the invented model library, so reset puts the scan back.
    var seededModels = false
    /// Set while the open meeting carries the full markdown notes, so reset puts its own notes back.
    var showsFullMarkdown = false
    /// The state the Templates page opens in for the Templates page pictures.
    var templatesRenderState: TemplatesPageRenderState?
    /// Set while a Templates picture carries the invented custom templates, so reset clears them.
    var seededTemplates = false
    /// The notes and transcripts replaced for the global search result fixtures, restored by reset.
    private var betaSearchOriginals: [(id: Int64, notes: String, transcript: String)] = []
    /// The synthetic database and explicit choice for the speaker picker fixture.
    var speakerPickerDatabaseURL: URL?
    var speakerPickerSelectedPersonID: String?
    /// The review fixture's seeded recording meeting and the cleared recording path, put back by reset.
    private var reviewSeededMeetingID: Int64?
    /// The extra meetings and the hand-set email the People show-more picture adds, removed by reset.
    private var peopleSeededMeetingIDs: [Int64] = []
    private var peopleManualEmailID: String?
    private var reviewClearedRecordingID: Int64?
    /// The sidebar model a picture draws from. Reset replaces it so no compact state leaks.
    var sidebarPresentation = DashboardSidebarPresentation()

    var appState: AppState { controller.appState }

    /// Invented calendar reader shared with the preview sample library.
    static var calendarReader: CalendarReader { SampleLibrary.calendarReader }

    /// The open meeting with the full markdown notes, as the pane is given it.
    var fullMarkdownMeeting: MeetingRecord? {
        guard let meeting = meeting(openMeetingID) else { return nil }
        return MeetingRecord(id: meeting.id, title: meeting.title, startTime: meeting.startTime,
                             durationSeconds: meeting.durationSeconds, rawTranscript: meeting.rawTranscript,
                             formattedNotes: SampleLibrary.fullMarkdownNotes, wordCount: meeting.wordCount, folderID: nil,
                             status: .completed, selectedTemplateName: "Product sync")
    }

    /// Opens the open meeting's page with the full markdown notes in place of its own.
    func openFullMarkdown() {
        try? store.updateMeetingNotes(id: openMeetingID, formattedNotes: SampleLibrary.fullMarkdownNotes)
        showsFullMarkdown = true
        open(meeting: openMeetingID)
    }

    /// The open meeting with the long notes, as the pane is given it.
    var longNotesMeeting: MeetingRecord? {
        guard let meeting = meeting(openMeetingID) else { return nil }
        return MeetingRecord(id: meeting.id, title: meeting.title, startTime: meeting.startTime,
                             durationSeconds: meeting.durationSeconds, rawTranscript: meeting.rawTranscript,
                             formattedNotes: SampleLibrary.longNotes, wordCount: meeting.wordCount, folderID: nil,
                             status: .completed, selectedTemplateName: "Product sync")
    }

    private init(library: SampleLibrary) {
        self.controller = library.controller
        self.store = library.store
        self.support = library.support
        self.openMeetingID = library.openMeetingID
        self.transcriptMeetingID = library.transcriptMeetingID
        self.playerMeetingID = library.playerMeetingID
        self.recordingMeetingID = library.recordingMeetingID
        self.processingMeetingID = library.processingMeetingID
        self.recordingPath = library.recordingPath
    }

    static func make(empty: Bool = false) throws -> Fixture {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-screenshot-render-\(UUID().uuidString)", isDirectory: true)
        let library = try SampleLibrary.make(
            support: support,
            vault: TestCredentialVault.forDirectory(support),
            empty: empty
        )
        return Fixture(library: library)
    }

    /// Which registered item a reference picture right-clicks: the nth from the top, or the lowest.
    enum ItemPick {
        case index(Int)
        case lowest
    }

    /// Right-clicks a real item region once the window has laid out, the way the window's own
    /// monitor does: the menu carries the surface's own builder output and anchors to the row's
    /// registered frame. `pushing` then opens one of its second-level pages.
    func openItemContextMenu(in window: NSWindow, where matches: (String) -> Bool, pick: ItemPick = .index(0),
                             pushing pageActionID: String? = nil) {
        TranscriberContextMenuCoordinator.closeAll()
        let bounds = CGRect(origin: .zero, size: window.contentView?.bounds.size ?? .zero)
        let regions = TranscriberSecondaryClickRegistry.shared.registrations
            .filter { $0.windowID == ObjectIdentifier(window) && matches($0.itemID) }
            .compactMap { region in region.currentFrame().map { (region, $0.intersection(bounds)) } }
            // At the minimum window size a row runs past the right edge, so a row counts when its
            // visible part is on screen, and the click lands inside that visible part.
            .filter { !$0.1.isNull && $0.1.width > 0 && $0.1.height > 0 }
            .sorted { ($0.1.minY, $0.1.minX) < ($1.1.minY, $1.1.minX) }
        let chosen: (TranscriberSecondaryClickRegistry.Registration, CGRect)?
        switch pick {
        case .index(let index): chosen = regions.indices.contains(index) ? regions[index] : nil
        case .lowest: chosen = regions.last
        }
        guard let (region, frame) = chosen else {
            // A pull-down trigger opens the same Menu panel from the trigger registry.
            if TranscriberMenuTriggerRegistry.shared.open(matching: matches, in: window) { return }
            Issue.record("no registered item region to right-click; \(regions.count) matched")
            return
        }
        region.onPress(frame, CGPoint(x: frame.minX + min(40, frame.width / 4), y: frame.midY))
        let coordinator = TranscriberContextMenuCoordinator.coordinator(for: window)
        guard let request = coordinator.request else {
            Issue.record("the right click on \(region.itemID) opened no menu")
            return
        }
        if let pageActionID {
            guard let action = request.sections.flatMap(\.actions).first(where: { $0.id == pageActionID }) else {
                Issue.record("\(region.itemID) has no \(pageActionID) action")
                return
            }
            _ = coordinator.run(action)
        }
    }

    /// Back to a calm dashboard between shots, so no state leaks from one picture to the next.
    func reset() {
        let state = appState
        TranscriberContextMenuCoordinator.closeAll()
        TranscriberMenuPanelHost.shared.close(notify: false)
        state.searchQuery = ""
        state.globalSearchPresented = false
        state.meetingNowOverlay = nil
        state.selectedTab = .meetings
        state.chatPageMode = .chat
        state.selectedSettingsPane = .general
        state.selectedSettingsTab = .general
        state.selectedModelsCategory = .dictation
        if showsFullMarkdown {
            try? store.updateMeetingNotes(id: openMeetingID, formattedNotes: SampleLibrary.notes)
            showsFullMarkdown = false
        }
        // The skills pictures' templates and hidden list would otherwise show on every later page.
        if addedChatSkills {
            _ = controller.updateConfig {
                $0.customMeetingTemplates = []
                $0.chatHiddenSkillIDs = []
            }
            addedChatSkills = false
        }
        if movedOpenMeeting {
            controller.moveMeeting(id: openMeetingID, toFolder: nil)
            movedOpenMeeting = false
        }
        if let grandchild = groupingGrandchildFolderID {
            try? store.deleteFolder(id: grandchild)
            groupingGrandchildFolderID = nil
        }
        if let child = groupingChildFolderID {
            if let moved = groupingMovedMeetingID, let parent = groupingMovedMeetingParentID {
                try? store.moveMeeting(id: moved, toFolder: parent)
            }
            try? store.deleteFolder(id: child)
            groupingChildFolderID = nil
            groupingMovedMeetingID = nil
            groupingMovedMeetingParentID = nil
            controller.syncAppState()
        }
        if !browserSeededMeetingIDs.isEmpty {
            for id in browserSeededMeetingIDs { try? store.deleteMeeting(id: id) }
            browserSeededMeetingIDs = []
        }
        for id in browserSeededFolderIDs.reversed() { try? store.deleteFolder(id: id) }
        browserSeededFolderIDs = []
        if browserRender != nil || state.folderBrowserLocation != .all {
            state.folderBrowserHistory = FolderBrowserHistory()
        }
        browserRender = nil
        state.selectedFolderID = nil
        state.selectedMeetingID = nil
        state.selectedMeetingRecord = nil
        state.meetingsNavigationState = .browser
        state.meetingChatDocumentTarget = nil
        if let original = replacedChat {
            controller.meetingChatCoordinator.stop()
            answering?.cancel(); answering = nil
            controller.meetingChatCoordinator = original
            replacedChat = nil
            // The stalled answer's chat was created by the coordinator, not by `saveChat`.
            savedChats += (try? MeetingChatStore(databaseURL: store.resolvedDatabaseURL).sessions().map(\.id)) ?? []
        }
        chatSearch = nil
        listSearch = nil
        panelSearch = nil
        if !savedChats.isEmpty {
            controller.meetingChatCoordinator.showIndex()
            let chats = MeetingChatStore(databaseURL: store.resolvedDatabaseURL)
            for id in Set(savedChats) { try? chats.deleteSession(id: id) }
            controller.meetingChatCoordinator.reload()
            savedChats = []
        }
        state.meetingSearchTarget = nil
        state.meetingsActivity = .meetings
        controller.insightsRenderSnapshot = nil
        state.insightsReturnTab = .meetings
        state.insightsInitialSection = .words
        state.privateMode = false
        state.pendingFeatureTourInvitation = nil
        state.activeFeatureTour = nil
        if !seededTodayMeetingIDs.isEmpty {
            for id in seededTodayMeetingIDs { try? store.deleteMeeting(id: id) }
            seededTodayMeetingIDs = []
        }
        controller.syncAppState()
        state.upcomingCalendarEvents = []
        state.isMeetingRecording = false
        state.isMeetingRecordingPaused = false
        state.discardableStopMeetingIDs = []
        state.liveMeetingTranscript = ""
        state.liveMeetingTranscriptOwnerID = nil
        state.liveMeetingPartialYou = ""
        state.liveMeetingPartialOthers = ""
        todayNow = nil
        finishedExpanded = nil
        collapsedSections = nil
        renderSelection = nil
        openPanel = .none
        chatPanelExpanded = false
        openPanelQuery = nil
        if let failedMeetingID {
            try? store.updateMeetingStatus(id: failedMeetingID, status: .completed)
            self.failedMeetingID = nil
            controller.syncAppState()
        }
        peopleSelection = nil
        peopleEdit = nil
        peopleExpanded = nil
        modelsSelection = nil
        if seededModels {
            seededModels = false
            let library = state.modelLibrary
            controller.settingsAvailabilityScan = { SettingsModelAvailability.scan(claudeCodePath: $0) }
            library.downloadingModels = []
            library.downloadProgress = [:]
            library.isDownloadingLiveCaptionModel = false
            library.liveCaptionDownloadProgress = 0
            library.latestCleanupReleases = CleanupModelCatalog.bundledLatest
            library.reconcile(SettingsModelAvailability())
            state.settingsModelAvailability = SettingsModelAvailability()
            controller.refreshSettingsModelAvailability(force: true)
        }
        shortcutsPreview = nil
        state.sparkleUpdateStatus = .idle
        templatesRenderState = nil
        if !betaSearchOriginals.isEmpty {
            for original in betaSearchOriginals {
                try? store.updateMeetingNotes(id: original.id, formattedNotes: original.notes)
                try? store.updateMeetingTranscript(id: original.id, rawTranscript: original.transcript)
            }
            betaSearchOriginals = []
        }
        for id in peopleSeededMeetingIDs { try? store.deleteMeeting(id: id) }
        peopleSeededMeetingIDs = []
        if let id = peopleManualEmailID {
            try? store.setManualEmail(personID: id, to: nil)
            peopleManualEmailID = nil
        }
        if let id = reviewSeededMeetingID {
            try? store.deleteMeeting(id: id)
            reviewSeededMeetingID = nil
        }
        if let id = reviewClearedRecordingID {
            try? store.updateMeetingSavedRecordingPath(id: id, path: recordingPath)
            reviewClearedRecordingID = nil
        }
        sidebarPresentation = DashboardSidebarPresentation()
        if seededTemplates {
            seededTemplates = false
            _ = controller.updateConfig {
                $0.customMeetingTemplates = []
                $0.defaultMeetingTemplateID = MeetingTemplates.autoID
            }
        }
        meetingPlayerPreview = nil
        meetingRecordingElapsedText = nil
        meetingPageRenderDocumentMode = nil
        meetingTranscriptRenderFind = nil
        meetingPersonCardRender = nil
        meetingNotesEditorRender = nil
        state.meetingProcessingStageByMeeting = [:]
        state.meetingRetranscriptions = [:]
        for id in boardMeetingIDs { try? store.deleteMeeting(id: id) }
        boardMeetingIDs = []
        for id in boardFolderIDs.reversed() { try? store.deleteFolder(id: id) }
        boardFolderIDs = []
        controller.syncAppState()
    }

    /// Gives eight invented meetings exact match counts, a distinguishing sentence after the hit
    /// and dates descending from 9 Oct to 2 Oct, so the count column and order stay deterministic.
    func seedBetaSearchNotes() {
        let fixtures: [(title: String, notes: String)] = [
            ("Zorvane quarterly planning", "The team plans to ship the beta on Friday, 10 Oct. The beta budget is approved and the beta launch stays on track."),
            ("Vantor budget review", "Later the group will agree on the beta budget today."),
            ("Quillet design review", "This afternoon we will send beta invites to five partners. The beta list is ready and the beta page is live."),
            ("Brennix Labs onboarding", "Next week we will enable the beta for new hires. The beta guides are ready and the beta rollout starts Monday."),
            ("Telodo roadmap sync", "After the review we will move the beta to November."),
            ("Fen-Karu launch retro", "For now we will keep the beta open another week. The beta feedback is useful and the beta group meets again."),
            ("Silparth hiring loop", "From Monday we will staff the beta support rotation. The beta rota is ready and the beta team starts soon."),
            ("Orvel partner check-in", "Once legal signs we will join the beta after legal review. The beta contract is signed and the beta access is open."),
        ]
        guard let meetings = try? store.recentMeetings(limit: 50) else { return }
        for (title, notes) in fixtures {
            guard let meeting = meetings.first(where: { $0.title == title }) else { continue }
            betaSearchOriginals.append((meeting.id, meeting.formattedNotes, meeting.rawTranscript))
            try? store.updateMeetingNotes(id: meeting.id, formattedNotes: notes)
            try? store.updateMeetingTranscript(id: meeting.id, rawTranscript: "Synthetic fixture transcript.")
        }
    }

    /// Builds the speaker picker fixture database: three people, two of them sharing a display
    /// name, each attached to a different meeting so their row carries a meeting cue.
    func seedSpeakerPickerBoard() {
        let url = support.appendingPathComponent("speaker-picker-board.db")
        try? FileManager.default.removeItem(at: url)
        let store = DictationStore(databaseURL: url)
        try? store.migrateIfNeeded()
        var db: OpaquePointer?
        if sqlite3_open(url.path, &db) == SQLITE_OK {
            let sql = """
                INSERT INTO meeting_people(id, display_name) VALUES
                    ('person:picker-avery-1', 'Avery Quinn'),
                    ('person:picker-avery-2', 'Avery Quinn'),
                    ('person:picker-sam', 'Sam Ortega')
                """
            sqlite3_exec(db, sql, nil, nil, nil)
            sqlite3_close(db)
        }
        let rows: [(title: String, daysBefore: Double, identifier: String, name: String, personID: String)] = [
            ("Quillet design review", 1, "contact:picker-avery-1", "Avery Quinn", "person:picker-avery-1"),
            ("Telodo roadmap", 3, "contact:picker-avery-2", "Avery Quinn", "person:picker-avery-2"),
            ("Brennix onboarding", 2, "contact:picker-sam", "Sam Ortega", "person:picker-sam"),
        ]
        for row in rows {
            let start = SampleLibrary.base.addingTimeInterval(-row.daysBefore * 86_400 - 3_600)
            guard let id = try? store.insertMeeting(
                title: row.title, calendarEventID: nil, startTime: start,
                endTime: start.addingTimeInterval(1_920), rawTranscript: "synthetic",
                formattedNotes: "", micAudioPath: nil, systemAudioPath: nil
            ) else { continue }
            try? store.attachMeetingParticipant(
                meetingID: id,
                participant: MeetingParticipantDraft(
                    participantIdentifier: row.identifier, displayName: row.name,
                    emailAddress: nil, personID: row.personID
                )
            )
        }
        speakerPickerDatabaseURL = url
        speakerPickerSelectedPersonID = "person:picker-avery-1"
    }

    /// Gives the review fixture its one eligible recording: Quillet design review on 8 Oct 2026
    /// for 32 minutes, while the library's own recording meeting sits aside for the shot.
    func seedReviewBoardCandidate() {
        try? store.updateMeetingSavedRecordingPath(id: playerMeetingID, path: nil)
        reviewClearedRecordingID = playerMeetingID
        let start = Date(timeIntervalSince1970: 1_791_453_600)
        reviewSeededMeetingID = try? store.insertMeeting(
            title: "Quillet design review", calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(1_920), rawTranscript: SampleLibrary.transcript,
            formattedNotes: SampleLibrary.notes, micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: recordingPath
        )
    }

    /// Gives the first fixture person enough invented meetings to fold out the show-more action,
    /// and a hand-set email so its Source chip reads Manual. Reset removes both.
    func seedPeopleShowMore() -> (first: String?, second: String?) {
        let first = (try? store.searchMeetingPeople(query: SampleLibrary.people[0]).first?.personID).flatMap { $0 }
        let second = (try? store.searchMeetingPeople(query: SampleLibrary.people[1]).first?.personID).flatMap { $0 }
        guard let first else { return (nil, second) }
        let start = SampleLibrary.base.addingTimeInterval(-86_400 * 40)
        for index in 0..<8 {
            let begin = start.addingTimeInterval(Double(index) * 86_400)
            guard let id = try? store.insertMeeting(
                title: "Fixture weekly sync \(index + 1)", calendarEventID: nil, startTime: begin,
                endTime: begin.addingTimeInterval(1_800), rawTranscript: "", formattedNotes: "",
                micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil
            ) else { continue }
            peopleSeededMeetingIDs.append(id)
            try? store.attachMeetingParticipant(meetingID: id, participant: MeetingParticipantDraft(
                participantIdentifier: "manual:fixture-show-more", displayName: SampleLibrary.people[0], personID: first))
        }
        try? store.setManualEmail(personID: first, to: "avery.quinn@example.com")
        peopleManualEmailID = first
        controller.syncAppState()
        return (first, second)
    }

    /// Adds the two invented custom templates to the fixture config, one prompt-only and one
    /// structured, and makes the structured template the default.
    func seedTemplates() {
        seededTemplates = true
        _ = controller.updateConfig {
            $0.customMeetingTemplates = [SampleLibrary.promptOnlyTemplate, SampleLibrary.structuredTemplate]
            $0.defaultMeetingTemplateID = SampleLibrary.structuredTemplateID
        }
    }

    /// An invented model library, read through the controller's availability scan as the app
    /// reads its own: Parakeet Unified and Whisper Small, Gemma 4 E2B and the live caption model
    /// on disk, and the first published cleanup model one build behind the newest. No network
    /// check runs, so the update stays.
    func seedModelLibrary() {
        seededModels = true
        let library = appState.modelLibrary
        var snapshot = SettingsModelAvailability()
        // Apple Speech needs no download; the scan lists it wherever macOS offers it.
        snapshot.backendIDs = Set((BackendOption.systemManaged + [.parakeetUnified, .whisperSmall]).map { $0.backend + ":" + $0.model })
        snapshot.gemmaIDs = [Gemma4LiteRTModel.e2b.rawValue]
        snapshot.liveCaptionIDs = [MeetingLiveCaptionBackend.parakeetRealtimeEOU.rawValue]
        if let pair = CleanupModelCatalog.bundledLatest.sorted(by: { $0.key < $1.key }).first {
            let (id, latest) = (pair.key, pair.value)
            let installed = CleanupModelRelease(slot: latest.slot, version: "previous", sequence: latest.sequence - 1,
                                                runtime: latest.runtime, latest.repo, latest.revision,
                                                latest.files.map { ($0.path, $0.size, $0.sha256) })
            snapshot.postProcessorIDs = [id]
            snapshot.postProcessorReleases = [id: installed]
            library.latestCleanupReleases[id] = latest
        }
        library.cleanupCatalogCheckedAt = Date()
        controller.settingsAvailabilityScan = { _ in snapshot }
        appState.settingsModelAvailability = snapshot
        library.reconcile(snapshot)
    }

    /// The Models page on one category, with the invented library and a model selected.
    func showModels(_ category: ModelsCategory, selecting kind: ModelsListEntry.Kind? = nil) {
        seedModelLibrary()
        appState.selectedModelsCategory = category
        modelsSelection = kind
        show(.models)
    }

    /// The id of the cleanup model the invented library holds one build behind.
    static var updatableCleanupID: String {
        CleanupModelCatalog.bundledLatest.keys.sorted().first ?? ""
    }

    /// Opens one tab of the main window. Settings, Models, Shortcuts and About are sections of
    /// the Settings page, so those open that page on its section.
    func show(_ tab: DashboardTab) {
        switch tab {
        case .settings:
            appState.selectedSettingsTab = SettingsTab(appState.selectedSettingsPane)
            appState.selectedTab = .settings
        case .models:
            appState.selectedSettingsTab = .models
            appState.selectedTab = .settings
        case .shortcuts:
            appState.selectedSettingsTab = .shortcuts
            appState.selectedTab = .settings
        case .about:
            appState.selectedSettingsTab = .about
            appState.selectedTab = .settings
        default: appState.selectedTab = tab
        }
        controller.syncAppState()
    }

    /// Opens the Insights page on a fixed snapshot, so a render does not depend on the fixture
    /// store's figures.
    func showInsights(_ snapshot: InsightsSnapshot) {
        controller.insightsRenderSnapshot = snapshot
        appState.insightsInitialSection = .words
        appState.insightsReturnTab = .meetings
        show(.insights)
    }

    /// Saves one answered question about the first meeting as a chat and returns its id.
    @discardableResult
    private func saveChat(question: String, answer: String, title: String? = nil) throws -> UUID {
        let chats = MeetingChatStore(databaseURL: store.resolvedDatabaseURL)
        let session = try chats.createSession(scope: .init(selection: .meetings([openMeetingID])), title: title ?? question)
        let turn = try chats.beginTurn(sessionID: session.id, question: question, scope: session.scope,
                                       provider: "openai", model: "gpt-5.5")
        _ = try chats.finishTurn(turnID: turn.id, answer: answer, citations: [], dependencies: [])
        try chats.updateSession(id: session.id, title: title ?? question, scope: nil)
        savedChats.append(session.id)
        return session.id
    }

    /// Opens a saved one-question conversation about the first meeting on the Chat page.
    /// Invented keys for two hosted providers, so the model picker lists more than one group.
    /// The fixture's config is temporary and no request is ever sent.
    func connectChatProviders() {
        _ = controller.updateConfig {
            $0.meetingSummaryBackend = MeetingSummaryBackendOption.anthropic.backend
            $0.anthropicAPIKey = "fixture-anthropic-key"
            $0.openAIAPIKey = "fixture-openai-key"
        }
    }

    /// Set while the skills pictures' templates are in the config, so `reset` takes them out.
    private var addedChatSkills = false

    /// Two invented custom templates for the skills pictures, one written by hand and one imported,
    /// and the Hiring template hidden from the menu, so every group and badge shows.
    func addChatSkills() {
        addedChatSkills = true
        _ = controller.updateConfig {
            $0.customMeetingTemplates = SampleLibrary.chatSkillTemplates
            $0.chatHiddenSkillIDs = SampleLibrary.chatHiddenSkillIDs
        }
    }

    func openChatConversation() {
        do {
            let id = try saveChat(question: "What's still open after the planning meeting?",
                                  answer: """
                Two decisions are still open.

                - **Budget split.** The team agreed on the quarter's goals. Next week they'll decide how much to spend on hiring and tooling.
                - **Launch date.** The team will pick a date once the store approves the screenshots.
                """,
                                  title: "Quarterly planning follow-ups")
            controller.meetingChatCoordinator.selectChat(id: id)
            controller.meetingChatCoordinator.reload()
        } catch {
            Issue.record(error)
        }
    }

    /// Invented tilde-relative terminal folders for the Terminal pictures, as the approved board
    /// shows them. Nothing reads or prepares these folders in a render.
    func useTerminalFolderExamples() {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        _ = controller.updateConfig {
            $0.agentTerminalFolder = home + "/Documents/Zorvane/Planning"
            $0.agentTerminalSkillFolder = home + "/Documents/Skilled Transcriber/Skills"
        }
    }

    /// Saves one answered chat per question, each `daysApart` days older than the one before, and
    /// leaves the Chat page on its list. The list's now is the fixture's fixed day, so the
    /// pictures read the same on every run.
    func saveChats<Questions: Sequence<String>>(_ questions: Questions, daysApart: Double) {
        let now = SampleLibrary.base
        todayNow = now
        do {
            for (index, question) in questions.enumerated() {
                let id = try saveChat(question: question, answer: "An invented answer for the picture.")
                try backdate(id, to: now.addingTimeInterval(-Double(index) * daysApart * 86_400 - Double(index) * 600))
            }
            controller.meetingChatCoordinator.reload()
        } catch {
            Issue.record(error)
        }
    }

    /// Moves a saved chat's last change back in time, so the list groups it under an earlier day.
    private func backdate(_ id: UUID, to date: Date) throws {
        guard var session = try MeetingChatStore(databaseURL: store.resolvedDatabaseURL).sessions().first(where: { $0.id == id }) else { return }
        session.updatedAt = date
        try store.withChatDatabase { db in
            try MeetingChatSQL.execute("UPDATE meeting_chat_sessions SET body=?,updated_at=? WHERE id=?",
                                       [.text(try MeetingChatSQL.encode(session)), .real(date.timeIntervalSince1970), .text(id.uuidString)], db: db)
        }
    }

    /// Asks a question in a chat about the first meeting through a coordinator whose model never
    /// answers, so the page draws the streaming state.
    func startAnswering() {
        let original = controller.meetingChatCoordinator
        let chat = MeetingChatCoordinator(databaseURL: store.resolvedDatabaseURL, generator: StalledChatGenerator())
        controller.meetingChatCoordinator = chat
        replacedChat = original
        chat.startDraft(scope: .init(selection: .meetings([openMeetingID])))
        answering = Task { await chat.send(question: "Draft the follow-up email for the planning meeting", config: AppConfig()) }
    }

    /// Opens one meeting's page.
    func open(meeting id: Int64) {
        // The fixture day, so the meetings column beside the page groups by Today and Yesterday.
        todayNow = SampleLibrary.base.addingTimeInterval(1_800)
        appState.selectedTab = .meetings
        appState.selectedMeetingID = id
        appState.meetingsNavigationState = .document(id)
        controller.syncAppState()
    }

    /// The Settings page as it draws its content, with the same render states as the dashboard.
    var settingsWindow: AnyView {
        AnyView(
            SettingsPageView(appState: appState, controller: controller)
                .environment(\.modelsListInitialSelection, modelsSelection)
                .environment(\.shortcutsRenderPreview, shortcutsPreview)
                .environment(\.transcriberPresetSearch, listSearch)
        )
    }

    /// The dashboard as the main window draws it.
    var dashboard: AnyView {
        AnyView(
            DashboardRootView(appState: appState, controller: controller, sidebarPresentation: sidebarPresentation)
                .environment(\.meetingsTodayNow, todayNow)
                .environment(\.meetingNowFrozenNow, todayNow)
                .environment(\.meetingsTodayFinishedExpanded, finishedExpanded)
                .environment(\.meetingsListRenderSelection, renderSelection)
                .environment(\.meetingsListCollapsedSections, collapsedSections)
                .environment(\.meetingsFolderBrowserRender, browserRender)
                .environment(\.meetingsListOpenPanel, openPanel)
                .environment(\.chatPanelRenderExpanded, chatPanelExpanded)
                .environment(\.meetingsListOpenPanelQuery, openPanelQuery)
                .environment(\.peopleInitialSelection, peopleSelection)
                .environment(\.peopleInitialEdit, peopleEdit)
                .environment(\.peopleInitialExpanded, peopleExpanded)
                .environment(\.chatIndexPresetSearch, chatSearch)
                .environment(\.modelsListInitialSelection, modelsSelection)
                .environment(\.shortcutsRenderPreview, shortcutsPreview)
                .environment(\.templatesPageRenderState, templatesRenderState)
                .environment(\.transcriberPresetSearch, listSearch)
                .environment(\.globalSearchPresetSearch, panelSearch)
                .environment(\.meetingPlayerRenderPreview, meetingPlayerPreview)
                .environment(\.meetingRecordingElapsedText, meetingRecordingElapsedText)
                .environment(\.meetingPageRenderDocumentMode, meetingPageRenderDocumentMode)
                .environment(\.meetingTranscriptRenderFind, meetingTranscriptRenderFind)
                .environment(\.meetingPersonCardRender, meetingPersonCardRender)
                .environment(\.meetingNotesEditorRender, meetingNotesEditorRender)
        )
    }

    /// The fixture day as the Meetings list sees it: half an hour after the base moment, with
    /// the morning's two meetings done and the launch standup recording.
    func showToday() {
        todayNow = SampleLibrary.base.addingTimeInterval(1_800)
        show(.meetings)
    }

    /// The Meeting Now overlay states from invented fixtures: before its start, after its start
    /// and an event without a link, each with a frozen moment so the countdown reads the same.
    func showMeetingNowOverlay(started: Bool, noLink: Bool = false) {
        let now = SampleLibrary.base
        todayNow = now
        show(.meetings)
        let start = started ? now.addingTimeInterval(-120) : now.addingTimeInterval(42)
        let attendees = SampleLibrary.people.compactMap { name in
            CalendarAttendee(identifier: "fixture-\(name)", displayName: name, emailAddress: nil)
        }
        let event = UnifiedCalendarEvent(
            id: "fixture-meeting-now",
            title: SampleLibrary.meetingTitles[1],
            startDate: start,
            endDate: start.addingTimeInterval(1_800),
            isAllDay: false,
            source: .eventKit,
            meetingURL: noLink ? nil : URL(string: "https://meet.google.com/abc-defg-hij"),
            attendees: attendees
        )
        guard let candidate = MeetingNowLogic.candidate(
            events: [event],
            now: now,
            leadTime: MeetingNowLeadTime.oneMinute.seconds
        ) else {
            Issue.record("fixture meeting is not due")
            return
        }
        appState.meetingNowOverlay = candidate
    }

    /// Calendar events later on the drawn day, counted from the fixture's now.
    func seedTodayEvents() {
        let now = todayNow ?? SampleLibrary.base
        let titles = ["Quillet weekly sync", "Brennix Labs intro call", "Telodo planning review"]
        appState.upcomingCalendarEvents = titles.enumerated().map { index, title in
            let start = now.addingTimeInterval(Double(index) * 4_500 + 2_700)
            return UnifiedCalendarEvent(
                id: "fixture-today-\(index)",
                title: title,
                startDate: start,
                endDate: start.addingTimeInterval(1_800),
                isAllDay: false,
                source: .eventKit,
                meetingURL: URL(string: "https://meet.example.com/abc-defg-\(index)")
            )
        }
    }

    /// Adds one invented meeting on the shown day with its status, and tracks it so reset
    /// deletes it again before the next picture.
    @discardableResult
    func seedTodayMeeting(_ title: String, start: Date, minutes: Double = 25, status: MeetingStatus = .completed) -> Int64 {
        guard let id = try? store.insertMeeting(
            title: title,
            calendarEventID: nil,
            startTime: start,
            endTime: start.addingTimeInterval(minutes * 60),
            rawTranscript: "",
            formattedNotes: status == .noteOnly ? "" : SampleLibrary.notes,
            micAudioPath: nil,
            systemAudioPath: nil,
            savedRecordingPath: nil,
            folderID: nil
        ) else { return 0 }
        if status != .completed {
            try? store.updateMeetingStatus(id: id, status: status)
        }
        seededTodayMeetingIDs.append(id)
        controller.syncAppState()
        return id
    }

    /// A day two days after the fixture day with only the invented finished meetings given, so
    /// no seeded meeting or recording carries over, and one event the next morning for the next
    /// line.
    func showFinishedDay(_ meetings: [(title: String, minutesAgo: Double, minutes: Double, status: MeetingStatus)]) {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: SampleLibrary.base.addingTimeInterval(2 * 86_400))
        let now = day.addingTimeInterval(15 * 3_600)
        todayNow = now
        show(.meetings)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(86_400)
        let tomorrow = nextDay.addingTimeInterval(9.5 * 3_600)
        appState.upcomingCalendarEvents = [
            UnifiedCalendarEvent(
                id: "fixture-tomorrow",
                title: "Quillet weekly sync",
                startDate: tomorrow,
                endDate: tomorrow.addingTimeInterval(1_800),
                isAllDay: false,
                source: .eventKit,
                meetingURL: URL(string: "https://meet.example.com/abc-defg-hij")
            ),
        ]
        for entry in meetings {
            seedTodayMeeting(entry.title, start: now.addingTimeInterval(-entry.minutesAgo * 60),
                             minutes: entry.minutes, status: entry.status)
        }
    }

    /// A day with nothing on it, three days after the fixture meetings, and one event the next morning.
    func showQuietDay() {
        let now = SampleLibrary.base.addingTimeInterval(3 * 86_400)
        todayNow = now
        show(.meetings)
        let tomorrow = Calendar.current.startOfDay(for: now).addingTimeInterval(86_400 + 9.5 * 3_600)
        appState.upcomingCalendarEvents = [
            UnifiedCalendarEvent(
                id: "fixture-tomorrow",
                title: "Quillet weekly sync",
                startDate: tomorrow,
                endDate: tomorrow.addingTimeInterval(1_800),
                isAllDay: false,
                source: .eventKit,
                meetingURL: URL(string: "https://meet.example.com/abc-defg-hij")
            ),
        ]
    }

    /// The Meetings list scoped to the fixture folder, which holds one of today's meetings.
    func showFolder() {
        guard let folderID = appState.folders.first?.id else { return }
        controller.moveMeeting(id: openMeetingID, toFolder: folderID)
        movedOpenMeeting = true
        controller.showMeetingsHome(folderID: folderID)
    }

    /// Seeds the invented folders and meetings the folder browser pictures draw, on the fixture
    /// day: recent meetings across the last eight weeks in every folder, an empty folder and a
    /// subfolder, with invented participants. Removed again by reset.
    func seedFolderBrowser() {
        let now = SampleLibrary.base.addingTimeInterval(1_800)
        let top = ["Product launch", "Design reviews", "Hiring", "Archive"]
        for name in top where !appState.folders.contains(where: { $0.name == name && $0.parentID == nil }) {
            if let id = try? store.createFolder(name: name) { browserSeededFolderIDs.append(id) }
        }
        controller.syncAppState()
        let clientID = appState.folders.first { $0.name == SampleLibrary.clientFolderName }?.id
        var workshopID: Int64? = appState.folders.first { $0.name == "Workshops" }?.id
        if workshopID == nil, let clientID, let id = try? store.createFolder(name: "Workshops", parentID: clientID) {
            browserSeededFolderIDs.append(id)
            workshopID = id
        }
        let folder = { (name: String) -> Int64? in self.appState.folders.first { $0.name == name }?.id }
        let people = SampleLibrary.folderBrowserPeople
        func seed(_ title: String, minutesAgo: Double, minutes: Double, folderID: Int64?, with peopleCount: Int) {
            let start = now.addingTimeInterval(-minutesAgo * 60)
            guard let id = try? store.insertMeeting(
                title: title, calendarEventID: nil, startTime: start,
                endTime: start.addingTimeInterval(minutes * 60), rawTranscript: "",
                formattedNotes: "## Summary\nDiscussed the launch checklist and next steps.\n\n## Action items\n- [ ] Send the notes.",
                micAudioPath: nil, systemAudioPath: nil, folderID: folderID) else { return }
            browserSeededMeetingIDs.append(id)
            for index in 0..<peopleCount {
                try? store.attachMeetingParticipant(meetingID: id, participant: MeetingParticipantDraft(
                    participantIdentifier: "fixture-browser-\(index)", displayName: people[index % people.count]))
            }
        }
        let day = 1_440.0
        for offset in [0, 1, 3, 8, 11, 19, 32, 45] {
            seed("Example review", minutesAgo: day * Double(offset) + 35, minutes: 32, folderID: workshopID, with: 4)
        }
        let launch = [
            ("Launch readiness review", 60.0, 55.0, 5), ("Pricing follow-up", day * 2, 40.0, 4),
            ("Roadmap review", day * 4, 25.0, 5), ("Partner launch sync", day * 8, 48.0, 3),
            ("Messaging workshop", day * 14, 30.0, 4), ("Beta feedback round", day * 21, 20.0, 3),
            ("Launch checklist", day * 29, 35.0, 4), ("Positioning review", day * 43, 45.0, 2),
        ]
        for (title, ago, minutes, count) in launch {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: folder("Product launch"), with: count)
        }
        let reviews = [
            ("Settings design crit", day, 35.0, 3), ("Onboarding review", day * 4, 20.0, 4),
            ("Notes layout review", day * 11, 50.0, 5), ("Search review", day * 20, 25.0, 3),
            ("Player review", day * 32, 40.0, 2),
        ]
        for (title, ago, minutes, count) in reviews {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: folder("Design reviews"), with: count)
        }
        let hiring = [("Hiring sync", day * 6, 30.0, 3), ("Portfolio review", day * 18, 45.0, 4), ("Interview debrief", day * 39, 20.0, 3)]
        for (title, ago, minutes, count) in hiring {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: folder("Hiring"), with: count)
        }
        let client = [("Client kickoff follow-up", day * 3, 35.0, 4), ("Client pricing call", day * 12, 25.0, 3)]
        for (title, ago, minutes, count) in client {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: clientID, with: count)
        }
        let workshops = [("Workshop planning", day * 2, 40.0, 4), ("Workshop retro", day * 16, 30.0, 3)]
        for (title, ago, minutes, count) in workshops {
            seed(title, minutesAgo: ago, minutes: minutes, folderID: workshopID, with: count)
        }
        controller.syncAppState()
    }

    /// Folder mode for the folder browser pictures: the seeded tree, the chosen view, and
    /// optionally a browsed folder, selection, expanded folders and search.
    func showFolderBrowser(_ mode: FolderBrowserViewMode? = nil, folder: String? = nil,
                           selection: FolderBrowserItem? = nil, expanded: Set<Int64>? = nil,
                           query: String? = nil) {
        todayNow = SampleLibrary.base.addingTimeInterval(1_800)
        seedFolderBrowser()
        browserRender = MeetingsFolderBrowserRenderState(view: mode, selection: selection, expanded: expanded, query: query)
        if let folder {
            if folder == "Unfiled" {
                controller.openFolderBrowser(.unfiled)
            } else if let id = appState.folders.first(where: { $0.name == folder })?.id {
                controller.openFolderBrowser(.folder(id))
            }
        } else {
            controller.openFolderBrowser(.library)
        }
        show(.meetings)
    }

    /// The id of a meeting the folder browser seed added, by title.
    func browserMeetingID(_ title: String) -> Int64? {
        appState.folderBrowserMeetings.first { $0.title == title }?.id
    }

    /// The id of a folder by name.
    func folderID(_ name: String) -> Int64? {
        appState.folders.first { $0.name == name }?.id
    }

    /// The Meetings list grouped by folder: a nested folder under the fixture folder holds one of
    /// its meetings, so the grouped list shows a full path header above Unfiled. `deepPath` moves
    /// that meeting one level further down, so its header runs three folders long.
    func showGroupedByFolder(deepPath: Bool = false) {
        controller.syncAppState()
        if groupingChildFolderID == nil, let parent = appState.folders.first,
           let child = try? store.createFolder(name: "Workshops", parentID: parent.id),
           let meeting = appState.meetingRows.first(where: { $0.folderID == parent.id }) {
            groupingChildFolderID = child
            groupingMovedMeetingID = meeting.id
            groupingMovedMeetingParentID = parent.id
            try? store.moveMeeting(id: meeting.id, toFolder: child)
            controller.syncAppState()
        }
        if deepPath, groupingGrandchildFolderID == nil, let child = groupingChildFolderID,
           let moved = groupingMovedMeetingID,
           let grandchild = try? store.createFolder(name: "Quarterly partner workshops", parentID: child) {
            groupingGrandchildFolderID = grandchild
            try? store.moveMeeting(id: moved, toFolder: grandchild)
            controller.syncAppState()
        }
        showToday()
    }

    /// A meeting in progress, with a live transcript from both sides of the call.
    func startRecording() {
        open(meeting: recordingMeetingID)
        appState.isMeetingRecording = true
        appState.liveMeetingTranscriptOwnerID = recordingMeetingID
        appState.liveMeetingTranscript = SampleLibrary.liveTranscript
        appState.liveMeetingPartialOthers = "And the release note goes out"
        // Every live meeting records in a mode; the call is what a linked event starts in.
        liveCaptureMode(.call)
    }

    /// Publishes a live capture mode for the recording meeting, as the controller does once its
    /// session runs; `refused` stages a switch the engine turned down.
    func liveCaptureMode(_ mode: MeetingCaptureMode, refused: MeetingCaptureMode? = nil) {
        appState.activeMeetingCaptureMode = mode
        appState.activeMeetingCaptureID = recordingMeetingID
        var state = MeetingCaptureModeSwitchState()
        if let refused, state.request(refused, active: mode) { state.finish(applied: false) }
        appState.meetingCaptureModeSwitch = state
    }

    /// Opens the fifth seeded meeting, which no other shot opens, with a stored ledger of one
    /// switch from the call to the room.
    func openStoredCaptureModeMeeting() {
        guard let id = appState.meetingRows.first(where: { $0.title == SampleLibrary.meetingTitles[4] })?.id else { return }
        let segments = [MeetingCaptureModeSegment(mode: .call, start: 0, end: 720),
                        MeetingCaptureModeSegment(mode: .inPerson, start: 720, end: 2_700)]
        try? store.updateMeetingCaptureTrace(id: id, captureMode: .call,
                                             captureModeSegments: MeetingCaptureModeTrace.jsonString(segments))
        controller.syncAppState()
        open(meeting: id)
    }

    /// The floating live transcript at its own size, with a live mode and the transcript lines.
    static func floatingPanel(mode: MeetingCaptureMode, notice: String? = nil) -> some View {
        let model = FloatingMeetingTranscriptModel()
        model.isPresented = true
        model.captureMode = MeetingCaptureModePresentation(mode: mode, notice: notice)
        model.update(transcript: SampleLibrary.liveTranscript, partialYou: "", partialOthers: "And the release note goes out")
        return FloatingMeetingTranscriptPanelView(model: model, usesNotchBackground: false, onHoverChanged: { _ in },
                                                  onOpenNotes: {}, onDismiss: {}, onTogglePause: {},
                                                  onSetCaptureMode: { _ in })
    }

    /// Marks the second seeded meeting failed, so the column beside the open meeting shows a
    /// failed row next to the live and processing ones.
    func failSecondMeeting() {
        guard let id = appState.meetingRows.first(where: { $0.title == SampleLibrary.meetingTitles[1] })?.id else { return }
        try? store.updateMeetingStatus(id: id, status: .failed)
        failedMeetingID = id
        controller.syncAppState()
    }

    // MARK: - APPROVED MEETING PAGE FIXTURES

    static let boardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Summary
    Six design partners will try the Quillet beta on Friday, 10 October. We'll compare two weeks of export tests before opening the beta to more teams.

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    """

    static let decisionsAndTasksNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    """

    static let blockBoardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)

    ## Open questions
    Which partner can send a project to the review?
    """

    static let groupedBoardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Attach a sample export @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Test both exporters with the workshop file @owner(jordan-vale) @due(2025-10-10) [08:56](#t=536)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    - [ ] Send beta invitations @owner(riley-park) @due(2025-10-10) [26:52](#t=1612)
    """

    static let slashBoardNotes = """
    00:00 Partner feedback
    03:45 Friday rollout
    08:24 Export fallback
    14:10 Dictionary import
    20:36 Feedback window
    26:52 Owners and next steps

    ## Summary

    /

    ## Decisions
    1. Limit Friday's release to the six partner teams. [03:45](#t=225)
    2. Keep the old exporter available during migration. [08:24](#t=504)
    3. Review partner feedback on 24 October. [20:36](#t=1236)

    ## Action items
    - [ ] Draft the release note @owner(avery-quinn) @due(2025-10-09) [08:41](#t=521)
    - [ ] Check dictionary import on a clean Mac @owner(jordan-vale) @due(2025-10-10) [09:12](#t=552)
    - [ ] Schedule the feedback review @owner(sam-ortega) @due(2025-10-24) [20:51](#t=1251)
    - [x] Confirm the six partner teams @owner(riley-park) @due(2025-10-08) [03:45](#t=225)
    """

    static let boardTranscript = """
    [07:38] Avery Quinn: What happens if someone needs to get a file out halfway through the migration?
    [07:51] Riley Park: Two of the teams still use the old format every day. They need a way back if the new one drops a column.
    [08:09] Sam Ortega: Could we leave both exporter options in the File menu for now?
    [08:24] Jordan Vale: Let's keep the old exporter available until the migration is done. We can make the new one the default on Friday.
    [08:41] Avery Quinn: Okay. I'll put both exporter paths in the release note, with a sample file so they can compare the results.
    [08:56] Riley Park: Can we use the workshop file? It's the one with the custom dictionary and all the accented names.
    [09:12] Jordan Vale: Yes, I have a clean Mac here. I'll try the exporter on that first.
    """

    static let boardRecordingNotes = """
    ## Friday rollout
    Start with the six design partners Riley confirmed. Keep the public release date open.

    08:24 Export fallback
    Keep both options in the File menu until migration is done. Make the new exporter the default.

    ## Before we send invites
    - [ ] Avery to add a sample file to the release note
    - [ ] Jordan to test import on a clean Mac

    20:36 Partner feedback
    Ask for one real project from each team
    """

    static let boardProcessingNotes = """
    ## Friday rollout
    Start with the six design partners Riley confirmed. Keep the public release date open.

    08:24 Export fallback
    Keep both options in the File menu until migration is done. Make the new exporter the default.

    ## Before we send invites
    - [ ] Avery to add a sample file to the release note
    - [ ] Jordan to test import on a clean Mac
    - [ ] Sam to book the 24 October review

    20:36 Partner feedback
    Collect one real project from each team and compare both exports on 24 October.
    """

    static let boardLiveTranscript = """
    [19:42] Sam Ortega: If we only ask whether it worked, everyone is going to say yes. What do we actually want to see?
    [19:56] Avery Quinn: I would like to know if they can use it for the work they do every Friday, without fixing the file by hand.
    [20:12] Jordan Vale: Right. A blank sample will pass every time. We need the odd cases, like that workshop file.
    [20:36] Riley Park: How about two weeks with the beta? We could sit down on the twenty-fourth and look at the results.
    [20:51] Sam Ortega: That gives each team two full Fridays. I can put a review on the calendar.
    """

    static let boardPartialLine = "Let's ask each team for one real project and then we can compare"

    static let boardPeople: [(name: String, seconds: Double)] = [
        ("Avery Quinn", 642), ("Jordan Vale", 500), ("Riley Park", 378), ("Sam Ortega", 256),
    ]

    private func boardDate(hour: Int, minute: Int = 0, day: Int = 9, month: Int = 10, year: Int = 2025) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? Date(timeIntervalSince1970: 1_759_993_800)
    }

    private func createBoardFolder(_ name: String, parentID: Int64? = nil) throws -> Int64 {
        if let existing = appState.folders.first(where: { $0.name == name && $0.parentID == parentID }) {
            return existing.id
        }
        let id = try store.createFolder(name: name, parentID: parentID)
        boardFolderIDs.append(id)
        controller.syncAppState()
        return id
    }

    private func attachBoardPeople(to meetingID: Int64, names: [String] = Fixture.boardPeople.map(\.name)) throws {
        for (index, name) in names.enumerated() {
            let identifier = "contact:board-" + name.lowercased().replacingOccurrences(of: " ", with: "-")
            func exactMatch() throws -> MeetingParticipantDraft? {
                try store.searchMeetingPeople(query: name).first {
                    $0.displayName.localizedCaseInsensitiveCompare(name) == .orderedSame
                }
            }
            let existing = try exactMatch()
            let participant = MeetingParticipantDraft(participantIdentifier: identifier, displayName: name,
                                                       personID: existing?.personID)
            try store.attachMeetingParticipant(meetingID: meetingID, participant: participant)
            let resolvedPersonID: String?
            if let existingPersonID = existing?.personID {
                resolvedPersonID = existingPersonID
            } else {
                resolvedPersonID = try exactMatch()?.personID
            }
            guard let personID = resolvedPersonID else { continue }
            let label = "Speaker \(index + 1)"
            let seconds = Self.boardPeople.first { $0.name == name }?.seconds ?? 120
            _ = try store.insertSpeakerVoiceprints([
                SpeakerVoiceprint(
                    meetingID: meetingID, route: .system, speakerLabel: label, speakerKey: "system:\(index + 1)",
                    embedding: [Float](repeating: 0.2 + Float(index) * 0.05, count: SpeakerVoiceprintModel.dimension),
                    modelKey: SpeakerVoiceprintModel.currentKey, speechSeconds: seconds,
                    sampleStart: 1, sampleEnd: 9
                )
            ])
            try store.confirmSpeaker(meetingID: meetingID, route: .system, label: label, personID: personID)
        }
    }

    private func insertBoardMeeting(title: String, notes: String, transcript: String, day: Int, hour: Int,
                                    minutes: Double, folderID: Int64?) throws -> Int64 {
        let start = boardDate(hour: hour, day: day)
        let id = try store.insertMeeting(
            title: title, calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(minutes * 60),
            rawTranscript: transcript, formattedNotes: notes,
            micAudioPath: nil, systemAudioPath: nil, savedRecordingPath: nil, folderID: folderID
        )
        boardMeetingIDs.append(id)
        try attachBoardPeople(to: id)
        return id
    }

    /// The folders and sibling meetings shared by every approved board picture, so the sidebar
    /// count, folder chip and In folder rows carry the same invented library.
    private func seedBoardLibrary() throws -> Int64 {
        let product = try createBoardFolder("Product launch")
        let design = try createBoardFolder("Design reviews")
        let hiring = try createBoardFolder("Hiring")
        let archive = try createBoardFolder("Archive")
        let clientID: Int64
        if let existing = appState.folders.first(where: { $0.name == SampleLibrary.clientFolderName })?.id {
            clientID = existing
        } else {
            clientID = try createBoardFolder(SampleLibrary.clientFolderName)
        }
        let workshops = try createBoardFolder("Workshops", parentID: clientID)

        _ = try insertBoardMeeting(title: "Quillet partner check-in", notes: "", transcript: "",
                                   day: 7, hour: 10, minutes: 24, folderID: product)
        _ = try insertBoardMeeting(title: "Beta readiness review", notes: "", transcript: "",
                                   day: 3, hour: 10, minutes: 41, folderID: product)
        for index in 0..<9 {
            _ = try insertBoardMeeting(title: "Launch check-in \(index + 1)", notes: "", transcript: "",
                                       day: 1 + index % 2, hour: 9, minutes: 25, folderID: product)
        }
        for index in 0..<8 {
            _ = try insertBoardMeeting(title: "Design review \(index + 1)", notes: "", transcript: "",
                                       day: 1 + index, hour: 11, minutes: 25, folderID: design)
        }
        for index in 0..<6 {
            _ = try insertBoardMeeting(title: "Workshop \(index + 1)", notes: "", transcript: "",
                                       day: 2 + index, hour: 14, minutes: 25, folderID: workshops)
        }
        _ = try insertBoardMeeting(title: "Hiring sync", notes: "", transcript: "",
                                   day: 4, hour: 15, minutes: 25, folderID: hiring)
        _ = try insertBoardMeeting(title: "Archive review", notes: "", transcript: "",
                                   day: 5, hour: 16, minutes: 25, folderID: archive)
        return product
    }

    /// Seeds the approved Quillet board folder, meeting, people, transcript, notes, chapters and
    /// sibling rows, then opens the meeting.
    @discardableResult
    func prepareBoardNotesMeeting(open shouldOpen: Bool = true, notes: String? = nil) throws -> Int64 {
        let product = try seedBoardLibrary()

        let start = boardDate(hour: 10, minute: 23, day: 9)
        let meetingID = try store.insertMeeting(
            title: "Quillet beta review", calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(1_920),
            rawTranscript: Self.boardTranscript, formattedNotes: notes ?? Self.boardNotes,
            micAudioPath: nil, systemAudioPath: nil,
            savedRecordingPath: recordingPath, folderID: product
        )
        boardMeetingIDs.append(meetingID)
        try attachBoardPeople(to: meetingID)
        controller.syncAppState()
        if shouldOpen { self.open(meeting: meetingID) }
        return meetingID
    }

    /// Seeds and opens the approved live recording board meeting.
    func prepareBoardRecordingMeeting() throws {
        let product = try seedBoardLibrary()
        let start = boardDate(hour: 10, minute: 23, day: 9)
        let meetingID = try store.insertMeeting(
            title: "Quillet beta review", calendarEventID: nil, startTime: start, endTime: start,
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, folderID: product
        )
        boardMeetingIDs.append(meetingID)
        try store.updateMeetingStatus(id: meetingID, status: .recording)
        try store.updateMeetingManualNotes(id: meetingID, manualNotes: Self.boardRecordingNotes)
        try attachBoardPeople(to: meetingID)
        controller.syncAppState()
        open(meeting: meetingID)
        appState.isMeetingRecording = true
        appState.isMeetingRecordingPaused = false
        appState.liveMeetingTranscriptOwnerID = meetingID
        appState.liveMeetingTranscript = Self.boardLiveTranscript
        appState.liveMeetingPartialYou = ""
        appState.liveMeetingPartialOthers = Self.boardPartialLine
        appState.activeMeetingCaptureMode = .call
        appState.activeMeetingCaptureID = meetingID
        appState.meetingCaptureModeSwitch = MeetingCaptureModeSwitchState()
        meetingRecordingElapsedText = "21:09"
    }

    /// Seeds and opens the approved processing board meeting.
    func prepareBoardProcessingMeeting() throws {
        let product = try seedBoardLibrary()
        let start = boardDate(hour: 10, minute: 23, day: 9)
        let meetingID = try store.insertMeeting(
            title: "Quillet beta review", calendarEventID: nil, startTime: start,
            endTime: start.addingTimeInterval(1_920),
            rawTranscript: "", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil, folderID: product
        )
        boardMeetingIDs.append(meetingID)
        try store.updateMeetingStatus(id: meetingID, status: .processing)
        try store.updateMeetingManualNotes(id: meetingID, manualNotes: Self.boardProcessingNotes)
        try attachBoardPeople(to: meetingID)
        controller.syncAppState()
        open(meeting: meetingID)
    }

    func meeting(_ id: Int64) -> MeetingRecord? {
        appState.meetingRows.first { $0.id == id } ?? (try? store.meeting(id: id))
    }
}

// MARK: - 3. CAPTURE
@MainActor
enum Capture {
    /// Draws until two whole renders in a row give the same picture, at most five renders. A view
    /// that keeps moving, such as a live waveform, returns its last render marked as moving.
    static func stable(
        _ content: AnyView,
        size: NSSize?,
        fitWidth: CGFloat,
        afterLayout: ((NSWindow) -> Void)? = nil
    ) async -> (picture: NSBitmapImageRep?, stable: Bool) {
        var last: NSBitmapImageRep?
        for _ in 0..<5 {
            guard let next = await render(content, size: size, fitWidth: fitWidth, afterLayout: afterLayout) else { continue }
            if let last, pixels(last) == pixels(next) { return (next, true) }
            last = next
        }
        return (last, false)
    }

    /// Hosts the view in a borderless window with the dark appearance and returns a capture
    /// once four captures in a row draw the same pixels, or the last one after about four seconds.
    private static func render(
        _ content: AnyView,
        size: NSSize?,
        fitWidth: CGFloat,
        afterLayout: ((NSWindow) -> Void)? = nil
    ) async -> NSBitmapImageRep? {
        _ = NSApplication.shared
        let appearance = NSAppearance(named: .darkAqua)
        let frameSize: NSSize
        if let size {
            frameSize = size
        } else if fitWidth == 0 {
            // A sheet or panel sets its own width, so measure it at its ideal size.
            let probe = NSHostingView(rootView: content.fixedSize())
            probe.appearance = appearance
            let fitting = probe.fittingSize
            frameSize = NSSize(width: max(1, ceil(fitting.width)), height: max(1, ceil(fitting.height)))
        } else {
            // Measure the view at the gallery width first, then host it at that size.
            let probe = NSHostingView(rootView: content.frame(width: fitWidth).fixedSize(horizontal: false, vertical: true))
            probe.appearance = appearance
            let fitting = probe.fittingSize
            frameSize = NSSize(width: fitWidth, height: max(1, ceil(fitting.height)))
        }
        // A fixed frame keeps the hosting view from resizing the window to the view's own size.
        let host = NSHostingView(rootView: content.frame(width: frameSize.width, height: frameSize.height, alignment: .topLeading))
        host.frame = NSRect(origin: .zero, size: frameSize)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = host
        // Keep the offscreen host against the screen's bottom-right so a floating panel clamps
        // inside its bounds and the composite shows the whole menu.
        if let visible = NSScreen.main?.visibleFrame {
            window.setFrameOrigin(NSPoint(x: max(visible.minX, visible.maxX - frameSize.width),
                                          y: visible.minY))
        }
        defer { window.contentView = nil }
        for _ in 0..<15 {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(20))
        }
        if let afterLayout {
            afterLayout(window)
            for _ in 0..<15 {
                host.layoutSubtreeIfNeeded()
                await Task.yield()
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
        var previous = capture(host)
        var repeats = 0
        for _ in 0..<20 {
            try? await Task.sleep(for: .milliseconds(200))
            let next = capture(host)
            if let next, let previous, pixels(next) == pixels(previous) {
                repeats += 1
                if repeats >= 4 { return next }
            } else {
                repeats = 0
            }
            previous = next
        }
        return previous
    }

    private static func capture(_ host: NSView) -> NSBitmapImageRep? {
        host.layoutSubtreeIfNeeded()
        guard let base = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: base)
        guard let window = host.window,
              let panelWindow = TranscriberMenuPanelHost.shared.window,
              let panelContent = panelWindow.contentView,
              let panelBitmap = bitmap(of: panelContent),
              panelWindow.frame.width > 0, panelWindow.frame.height > 0 else { return base }
        let hostSize = host.bounds.size
        guard hostSize.width > 0, hostSize.height > 0 else { return base }
        let hostRect = host.convert(host.bounds, to: nil)
        let panelOrigin = window.convertPoint(fromScreen: panelWindow.frame.origin)
        let panelSize = panelWindow.frame.size
        let dx = panelOrigin.x - hostRect.minX
        let dyTop = hostRect.maxY - (panelOrigin.y + panelSize.height)
        guard let combined = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: base.pixelsWide, pixelsHigh: base.pixelsHigh,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return base }
        let scaleX = CGFloat(base.pixelsWide) / hostSize.width
        let scaleY = CGFloat(base.pixelsHigh) / hostSize.height
        combined.size = NSSize(width: base.pixelsWide, height: base.pixelsHigh)
        base.size = hostSize
        panelBitmap.size = panelSize
        let back = NSImage(size: hostSize)
        back.addRepresentation(base)
        let front = NSImage(size: panelSize)
        front.addRepresentation(panelBitmap)
        NSGraphicsContext.saveGraphicsState()
        if let context = NSGraphicsContext(bitmapImageRep: combined) {
            NSGraphicsContext.current = context
            back.draw(in: NSRect(x: 0, y: 0, width: base.pixelsWide, height: base.pixelsHigh))
            let destination = NSRect(x: dx * scaleX,
                                     y: (hostSize.height - dyTop - panelSize.height) * scaleY,
                                     width: panelSize.width * scaleX, height: panelSize.height * scaleY)
            front.draw(in: destination, from: .zero, operation: .sourceOver, fraction: 1)
        }
        NSGraphicsContext.restoreGraphicsState()
        return combined
    }

    private static func bitmap(of view: NSView) -> NSBitmapImageRep? {
        view.layoutSubtreeIfNeeded()
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return nil }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap
    }

    /// The raw pixel bytes, so two captures compare without PNG encoding.
    private static func pixels(_ bitmap: NSBitmapImageRep) -> Data? {
        guard let data = bitmap.bitmapData else { return nil }
        return Data(bytes: data, count: bitmap.bytesPerRow * bitmap.pixelsHigh)
    }
}

extension ScreenshotReferenceRenderTests.Shot {
    /// The same picture with a step that runs once the view has laid out in its window.
    func opening(_ hook: @escaping (Fixture, NSWindow) -> Void) -> Self {
        var shot = self
        shot.afterLayout = hook
        return shot
    }
}

// MARK: - 4. SCREENS
@MainActor
enum ScreenCatalog {
    static let window = NSSize(width: 1225, height: 800)
    static let narrow = NSSize(width: 860, height: 760)

    private static func page(_ name: String, _ state: String, size: NSSize = window, zoom: TranscriberZoomStep = .percent100, prepare: @escaping (Fixture) -> Void) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, size: size, zoom: zoom, prepare: prepare, view: { $0.dashboard })
    }

    /// The Settings page's content at its former 940 by 640 point size, or a size grown by a zoom step.
    static let settingsWindow = NSSize(width: 940, height: 640)

    private static func settings(_ name: String, _ state: String, size: NSSize = settingsWindow, zoom: TranscriberZoomStep = .percent100, prepare: @escaping (Fixture) -> Void) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, size: size, zoom: zoom, prepare: prepare, view: { $0.settingsWindow })
    }

    /// A Meetings list row's registry id, not the open meeting page's.
    private static func isMeetingRow(_ itemID: String) -> Bool {
        itemID.hasPrefix("compact-row-") || (itemID.hasPrefix("meeting-") && !itemID.hasPrefix("meeting-page-"))
    }

    private static func sheet(_ name: String, _ state: String, width: CGFloat, size: NSSize? = nil, prepare: @escaping (Fixture) -> Void = { _ in }, _ view: @escaping (Fixture) -> AnyView) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, size: size, fitWidth: width, prepare: prepare, view: { fixture in
            // A fixed size taller than the sheet fills below it with the page, never the host's white.
            guard size != nil else { return AnyView(view(fixture).background(TranscriberTheme.backgroundBase)) }
            return AnyView(view(fixture)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(TranscriberTheme.backgroundBase))
        })
    }

    /// The full height of a long page at the main window width, so the whole page is one picture.
    /// The chat composer stays pinned to the bottom edge, as in the window.
    static let fullHeights: [String: CGFloat] = [
        "settings-general": 830, "settings-dictation": 980, "settings-meetings": 2640,
        "settings-appearance": 800, "settings-experimental": 1000,
        "insights": 1220,
        "shortcuts": 3000, "about": 3960,
    ]

    private static func full(_ key: String) -> NSSize? {
        fullHeights[key].map { NSSize(width: settingsKeys.contains(key) ? settingsWindow.width : window.width, height: $0) }
    }

    /// The long pages that live in the Settings window, drawn whole at its width.
    static let settingsKeys: Set<String> = [
        "settings-general", "settings-dictation", "settings-meetings", "settings-appearance", "settings-experimental",
        "shortcuts", "about",
    ]

    private static func processingTranscriptView() -> AnyView {
        let options: [MeetingDocumentMode] = [.notes, .transcript]
        let selection: Binding<MeetingDocumentMode> = .constant(.transcript)
        let tabs = TranscriberUnderlineTabs(
            options: options,
            selection: selection,
            accessibilityLabel: "Notes or transcript",
            title: { (mode: MeetingDocumentMode) -> String in mode == .notes ? "Notes" : "Transcript" },
            shortcut: { (mode: MeetingDocumentMode) -> TranscriberShortcut? in
                mode == .notes ? MeetingDetailShortcuts.notes : MeetingDetailShortcuts.transcript
            }
        )
        return AnyView(
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                tabs
                TranscriptPendingView(title: TranscriptPaneState.pendingTitle,
                                      detail: TranscriptPaneState.processingDetail, fraction: nil)
                    .frame(height: 300)
            }
            .padding(28)
            .background(TranscriberTheme.backgroundBase)
        )
    }

    static func shots(empty: Fixture) -> [ScreenshotReferenceRenderTests.Shot] {
        var shots: [ScreenshotReferenceRenderTests.Shot] = [
            page("01-meetings-list", "Meetings opening on its default Columns view at All meetings: column 1 with All meetings, Unfiled and the folders, the Up next row, day-grouped meeting rows with a folder chip, an avatar stack, the time and the length, the one-row header with the full path, the meta figure and the view switch, and the preview pane") { $0.showToday() },
            page("01b-meetings-action-panel", "Meetings list with the action panel open for the selected meeting") { fixture in
                fixture.showToday()
                fixture.openPanel = .actions
            },
            page("01c-meetings-chat-panel", "Meetings list with the floating Ask panel open over the action bar") { fixture in
                fixture.showToday()
                fixture.openPanel = .chat
            },
            page("01c-meetings-chat-panel-200", "Meetings at 200 percent zoom: the compact rail resolves to one title-first list level while the preview hides, with the floating Ask panel open over the action bar", zoom: .percent200) { fixture in
                fixture.showToday()
                fixture.openPanel = .chat
            },
            page("01c-meetings-chat-panel-min", "Meetings list with the floating Ask panel at the 520 point minimum window width",
                 size: NSSize(width: 520, height: 760)) { fixture in
                fixture.showToday()
                fixture.openPanel = .chat
            },
            page("01c-meetings-chat-panel-expanded", "Meetings list with the floating Ask panel opened on a saved conversation: the 44 point header with its title and model, the gray question pill, the plain answer and the composer, inside one frame") { fixture in
                fixture.showToday()
                fixture.openChatConversation()
                fixture.chatPanelExpanded = true
                fixture.openPanel = .chat
            },
            page("01f-meetings-search-counts", "Meetings searched for \"launch\": the shared search bar with its total, and each meeting's match count in title, notes and transcript") { fixture in
                fixture.showToday()
                fixture.listSearch = "launch"
            },
            page("01d-meetings-narrow", "Meetings in a narrow window: the content cannot hold two 220 point columns, so the browser resolves to List at All meetings and the preview pane is hidden", size: narrow) { $0.showToday() },
            page("01s-sidebar-compact-rail-600", "Meetings list at a 600 point compact width: the sidebar is the 68 point icon rail and the compact rail keeps one title-first list level while the preview hides before titles squeeze",
                 size: NSSize(width: 600, height: 760)) { fixture in
                fixture.showToday()
                fixture.sidebarPresentation.update(isCompact: true)
            },
            page("01t-sidebar-compact-overlay-600", "Meetings list at a 600 point compact width with the sidebar opened as the overlay: the full 196 point sidebar on a raised surface with a shadow, a scrim over the detail and the detail width unchanged",
                 size: NSSize(width: 600, height: 760)) { fixture in
                fixture.showToday()
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.sidebarPresentation.openOverlay()
            },
            page("01z-meetings-compact-rail-740", "Meetings at 740 by 900 matching the Rail board: the 68 point rail, the Meetings then All meetings path header with the view switch, the search row with Last meeting sort and All meetings scope chips, one title-first list level beside the 243 point preview and the action bar heading the page with the total, Open meeting, Ask and Actions",
                 size: NSSize(width: 740, height: 900)) { $0.showToday() },
            page("01h-meetings-grouped-by-folder", "Meetings root in Icons view: All meetings and Unfiled pinned above the Folders section of timeline tiles, the icon-size slider in the one-row header beside the view switch, and the library summary in the preview pane") { fixture in
                fixture.showFolderBrowser(.icons)
                fixture.seedTodayEvents()
            },
            page("01l-meetings-grouped-collapsed", "Meetings root in List view: the sortable header over Name, Latest, Last meeting, Meetings, Recorded and People, All meetings and Unfiled first, Client projects folded open to show Workshops, and the folder summary in the preview pane") { fixture in
                fixture.showFolderBrowser(.list)
                if let client = fixture.folderID(SampleLibrary.clientFolderName), let workshops = fixture.folderID("Workshops") {
                    fixture.browserRender?.selection = .folder(workshops)
                    fixture.browserRender?.expanded = [client]
                }
            },
            page("01m-meetings-folder-filter-grouped", "Icons view inside Client projects: the Workshops tile in the Folders section, then the folder's own meetings as week-grouped list rows rather than thumbnails, and the path Meetings, Client projects in the header") { fixture in
                fixture.showFolderBrowser(.icons, folder: "Client projects")
            },
            page("01i-meetings-unfiled", "Unfiled in List view with a search for \"Quillet\": the one matching meeting row and the Unfiled summary in the preview pane") { fixture in
                fixture.showFolderBrowser(.list, folder: "Unfiled", query: "Quillet")
            },
            page("01j-meetings-grouped-narrow", "Icons view at the root in a narrow window: the preview pane hidden, the timeline tiles across the narrower grid and the header slider kept", size: narrow) { fixture in
                fixture.showFolderBrowser(.icons)
            },
            page("01n-folder-browser-inside", "Icons view inside Client projects with Brennix Labs onboarding selected: its list row on the selection plate, the meeting notes and person chips in the preview pane, and the header path ending in the meeting") { fixture in
                fixture.showFolderBrowser(.icons, folder: "Client projects")
                if let id = fixture.browserMeetingID("Brennix Labs onboarding") {
                    fixture.browserRender?.selection = .meeting(id)
                }
            },
            page("01o-folder-browser-columns", "Columns view inside Client projects with Brennix Labs onboarding selected: column 1, the Client projects column with Workshops and its week-grouped meetings, and the meeting notes in the preview pane") { fixture in
                fixture.showFolderBrowser(.columns, folder: "Client projects")
                if let id = fixture.browserMeetingID("Brennix Labs onboarding") {
                    fixture.browserRender?.selection = .meeting(id)
                }
            },
            page("01p-folder-browser-action-panel", "Meetings browser with the action panel open: the View rows Icons, List and Columns, the Sort by rows, the Order rows, Icon size and Use as defaults, with no Group by rows") { fixture in
                fixture.showFolderBrowser(.icons)
                fixture.openPanel = .actions
            },
            page("01q-folder-browser-path-menu", "The Meetings part of the header path bar opened as the app's own Menu panel anchored under the bar: All meetings, Unfiled and the top-level folders") { fixture in
                fixture.showFolderBrowser(.icons)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == "folder-path-root" })
            },
            page("01r-folder-browser-sort-menu", "Folder browser with the toolbar sort chip opened as the app's own Menu panel anchored under it: the five sort keys under Sort by with the current key checked and the two directions under Order") { fixture in
                fixture.showFolderBrowser(.icons)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0 == "folder-sort-chip" })
            },
            page("01u-browser-all", "Merged browser at 1440 by 900 matching the All meetings artboard: column 1, the Up next row with Join, day groups with folder chips and avatar stacks, and the preview pane", size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser()
                fixture.controller.openFolderBrowser(.all)
                fixture.seedTodayEvents()
            },
            page("01y-browser-columns-root", "Columns view at the Meetings root: column 1 alone with All meetings selected, the Folders header with its add button, and the library summary in the preview pane") { fixture in
                fixture.showFolderBrowser(.columns)
            },
            page("01v-browser-nested", "Merged browser at 1440 by 900 inside Client projects, Workshops: three columns, the parent column in compact rows, the Workshops meetings grouped This week, Last week and by month, and person chips in the preview pane", size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(folder: "Workshops")
            },
            page("01w-browser-rail", "Compact rail inside Client projects, Workshops at 740 by 900: the 68 point sidebar rail, the workshops path header and view switch, one title-first list level and the 243 point preview pane", size: NSSize(width: 740, height: 900)) { fixture in
                fixture.showFolderBrowser(folder: "Workshops")
            },
            page("01x-browser-person", "Person card open from a row's avatar inside Workshops: the initials avatar, name, meetings together, last meeting, shared folders, and Open in People, Meetings with the person and Rename speaker in the Menu panel", size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(folder: "Workshops")
            }.opening { fixture, window in
                let id = fixture.browserMeetingID("Example review") ?? -1
                fixture.openItemContextMenu(in: window, where: { $0 == "avatar-\(id)-1" })
            },
            sheet("01e-meetings-pane-long-notes", "Meetings list detail pane: the Copy summary button beside the title, long notes drawn as markdown and scrolling under the pinned facts, a long people list folded to two names and a count",
                  width: 330, size: NSSize(width: 330, height: 760)) { fixture in
                AnyView(MeetingsDetailPane(meeting: fixture.longNotesMeeting, event: nil, folders: [],
                                           controller: fixture.controller, presetPeople: SampleLibrary.manyPeople,
                                           onCopySummary: { _ in true }))
            },
            sheet("01g-meetings-pane-markdown", "Meetings list detail pane: notes with every markdown block, headings of all six levels, rules, nested lists, checkboxes, a table and code",
                  width: 330) { fixture in
                AnyView(MeetingsDetailPane(meeting: fixture.fullMarkdownMeeting, event: nil, folders: [],
                                           controller: fixture.controller, presetPeople: SampleLibrary.people,
                                           onCopySummary: { _ in true }))
            },
            page("02-meetings-today", "All meetings with a recording, a processing meeting and three events coming up: the Up next row with its Join key and the live meeting as a Recording row") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.appState.isMeetingRecording = true
            },
            page("02d-meetings-today-capture-mode", "All meetings with the capture mode set per event: the Up next row and the live meeting row") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.appState.isMeetingRecording = true
                fixture.liveCaptureMode(.call)
                fixture.appState.eventCaptureModes = ["fixture-today-1": .inPerson]
            },
            page("56-meeting-now-before-start", "Meeting now overlay before the start: an opaque field so only the meeting shows, title, time with the Google Meet platform, countdown, people, the Capture block with the named switch and its source explanation, then one row with the split action, Snooze 1 min and Dismiss with Escape", size: NSSize(width: 1120, height: 790)) { fixture in
                fixture.showMeetingNowOverlay(started: false)
            },
            page("56b-meeting-now-started", "Meeting now overlay after the start: the countdown reads Started 2 min ago with the same actions", size: NSSize(width: 1120, height: 790)) { fixture in
                fixture.showMeetingNowOverlay(started: true)
            },
            page("56c-meeting-now-no-link", "Meeting now overlay for an event without a link: the primary action reads Transcribe only, there is no dropdown and no platform", size: NSSize(width: 1120, height: 790)) { fixture in
                fixture.showMeetingNowOverlay(started: false, noLink: true)
            },
            page("56d-meeting-now-narrow", "Meeting now overlay at the 520 point minimum width: the Capture block with the named switch and its source explanation above the action group of Join & transcribe, Snooze 1 min and Dismiss, and the card inside the window", size: NSSize(width: DashboardWindowLayout.minimumContentWidth, height: DashboardWindowLayout.minimumContentHeight)) { fixture in
                fixture.showMeetingNowOverlay(started: false)
            },
            page("02j-meetings-today-live-actions", "Meetings with the live meeting selected and the action panel filtered by \"stop\": Stop recording in Recording and Stop and discard in the Delete group") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.appState.isMeetingRecording = true
                fixture.liveCaptureMode(.call)
                if let live = fixture.appState.meetingRows.first(where: { $0.status == .recording }) {
                    fixture.renderSelection = .today(.meeting(live.id))
                }
                fixture.openPanel = .actions
                fixture.openPanelQuery = "stop"
            },
            page("02b-meetings-today-quiet-day", "All meetings on a day with nothing recorded yet: the Up next row names the next event above the earlier days") { $0.showQuietDay() },
            page("02c-meetings-today-folder", "A folder holding a meeting from today: its meetings grouped This week and by month, without calendar events") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.showFolder()
            },
            page("02e-meetings-today-finished", "All meetings with two finished meetings today among the recording and processing rows") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.seedTodayMeeting("Marrow intake review", start: SampleLibrary.base.addingTimeInterval(-5_400),
                                         minutes: 20, status: .noteOnly)
                fixture.appState.isMeetingRecording = true
            },
            page("02f-meetings-today-finished-expanded", "All meetings with a finished meeting from today selected: its row on the selection plate in the Today group and its notes in the preview pane") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.seedTodayMeeting("Marrow intake review", start: SampleLibrary.base.addingTimeInterval(-5_400),
                                         minutes: 20, status: .noteOnly)
                fixture.appState.isMeetingRecording = true
                fixture.finishedExpanded = true
                if let id = fixture.appState.meetingRows.first(where: { $0.title == SampleLibrary.meetingTitles[0] })?.id {
                    fixture.renderSelection = .today(.meeting(id))
                }
            },
            page("02g-meetings-today-finished-only", "All meetings on a day with two finished meetings and no event coming up: no Up next row, the Today group first") { fixture in
                fixture.showFinishedDay([
                    (title: "Marrow intake review", minutesAgo: 120, minutes: 25, status: .completed),
                    (title: "Solstice pricing workshop", minutesAgo: 60, minutes: 20, status: .noteOnly),
                ])
            },
            page("02h-meetings-today-finished-many", "All meetings on a long day: seven finished meetings in the Today group above the earlier days") { fixture in
                fixture.showFinishedDay([
                    (title: "Kestrel onboarding prep", minutesAgo: 360, minutes: 25, status: .completed),
                    (title: "Orbital budget review", minutesAgo: 300, minutes: 25, status: .completed),
                    (title: "Tessellate roadmap sync", minutesAgo: 240, minutes: 20, status: .noteOnly),
                    (title: "Halcyon launch retro", minutesAgo: 180, minutes: 25, status: .completed),
                    (title: "Vesper hiring loop", minutesAgo: 120, minutes: 20, status: .noteOnly),
                    (title: "Wrenfield design critique", minutesAgo: 60, minutes: 25, status: .completed),
                    (title: "Marrow partner review", minutesAgo: 15, minutes: 20, status: .noteOnly),
                ])
                fixture.finishedExpanded = true
            },
            page("02i-meetings-today-finished-narrow", "All meetings in a narrow window on a day with two finished meetings: List resolved, rows keeping their trailing time and length while long titles truncate", size: narrow) { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.seedTodayMeeting("Marrow quarterly planning and partner intake review across the product, design, research, sales and support teams",
                                         start: SampleLibrary.base.addingTimeInterval(-5_400), minutes: 20, status: .noteOnly)
                fixture.appState.isMeetingRecording = true
                fixture.finishedExpanded = true
            },
            // The fixture day, so the empty Today band names the same date on every run.
            page("03-meetings-empty", "Meetings with an empty library: the folder column with All meetings, Unfiled and Folders beside one merged empty pane reading No meetings yet with New meeting Command-N and Import audio, and the action bar heading the page with 0 meetings, Ask and Actions") { $0.showToday() },
            page("04-meeting-notes", "A finished meeting open on its notes: the meetings column, the slim header, the Notes and Transcript tabs over the document and the action bar") { $0.open(meeting: $0.openMeetingID) },
            page("04b-meeting-action-panel", "A finished meeting with the action panel open on every former header action") { fixture in
                fixture.open(meeting: fixture.openMeetingID)
                fixture.openPanel = .actions
            },
            page("04c-meeting-chat-panel", "A finished meeting with the floating Ask panel open over the action bar") { fixture in
                fixture.open(meeting: fixture.openMeetingID)
                fixture.openPanel = .chat
            },
            page("04d-meeting-narrow-no-column", "A finished meeting in a narrow window: one pane fills the width and the context rail hides", size: narrow) {
                $0.open(meeting: $0.openMeetingID)
            },
            page("04m-meeting-notes-1440", "Approved Notes board at 1440 by 900: path bar, 104 point header with the open person card, inset player card, Notes and Transcript tabs, reading notes with decisions and action items, context rail and action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(
                    duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks
                )
                fixture.meetingPersonCardRender = MeetingPersonCardRender(personIndex: 1, meetingCount: 28)
            },
            page("04n-meeting-narrow-740", "Approved Narrow board at 740 by 900: 68 point icon rail, 24 point header padding, 624 point player card, one Notes pane, hidden context rail and action bar",
                 size: NSSize(width: 740, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(
                    duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks
                )
            },
            page("04p-notes-editor-1440", "Approved notes Editor board at 1440 by 900: always-editable notes with caret in Summary, persistent 40 point notes toolbar, decisions with time links, action items with owner, due and timestamp chips, page actions beside tabs and the Notes footer with Saved on this Mac",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                let caret = (Fixture.boardNotes.components(separatedBy: "## Summary\n")[1].components(separatedBy: "\n")[0] as NSString).range(of: "before").location
                fixture.meetingNotesEditorRender = NotesEditorRenderState(caretBlockIndex: 1,
                                                                          caretRange: NSRange(location: max(0, caret - 1), length: 0),
                                                                          savedStatusLabel: "Saved on this Mac")
            },
            page("04q-notes-drag-1440", "Approved notes Drag board at 1440 by 900: grouped action items by owner, hover handles on the dragged row, floating 660 point tilted preview, 2 point drop line with its dot and the Assign to Jordan Vale label",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.groupedBoardNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState(grouped: true, selectedBlockIndex: 2, hoveredBlockIndex: 2)
                render.dragBlockIndex = 2
                render.dragTargetBlockIndex = 4
                render.dragAssignName = "Jordan Vale"
                fixture.meetingNotesEditorRender = render
            },
            page("04r-notes-block-menu-1440", "Approved notes Block board at 1440 by 900: decision block on its selected plate, the 268 point block action TranscriberActionPanel with Search actions, the 224 point Turn into second panel with More types and the toolbar showing Numbered",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.blockBoardNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState(selectedBlockIndex: 1)
                render.activeBlockMenuIndex = 1
                render.turnIntoOpen = true
                render.toolbarBlockType = .numberedList
                fixture.meetingNotesEditorRender = render
            },
            page("04s-notes-slash-1440", "Approved notes Slash board at 1440 by 900: slash trigger in an empty line under Summary, the 486 point two-column Search blocks TranscriberActionPanel with Meeting, Text, Lists and Other blocks groups and the toolbar showing Text",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.slashBoardNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState()
                render.slashIndex = 1
                render.toolbarBlockType = .text
                fixture.meetingNotesEditorRender = render
            },
            page("04t-notes-select-1440", "Approved notes Select board at 1440 by 900: selected text on the dictionary import task with the neutral selection plate and the 460 point selection bubble with block type, marks, Ask and the four skills",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.decisionsAndTasksNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState(selectedBlockIndex: 6)
                render.selectionBubbleIndex = 6
                render.selectionBubbleRange = NSRange(location: 6, length: 17)
                render.toolbarBlockType = .todo
                fixture.meetingNotesEditorRender = render
            },
            page("04u-notes-review-1440", "Approved notes Review board at 1440 by 900: the 696 point Ask suggestion card under the selected task with Improve writing, Ask · On this Mac, proposed text, quiet Discard and primary Accept",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.decisionsAndTasksNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                var render = NotesEditorRenderState()
                render.toolbarBlockType = .todo
                render.suggestionTitle = "Improve writing"
                render.suggestionProvider = "Ask · On this Mac"
                render.suggestionText = "Import the workshop dictionary on a clean Mac and verify accented names."
                render.suggestionBlockIndex = 6
                fixture.meetingNotesEditorRender = render
            },
            page("04v-notes-tasks-1440", "Approved notes Tasks board at 1440 by 900: action items grouped by owner with counts, checkboxes, owner, due and timestamp chips, add item rows and the block handle on the edited task",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting(notes: Fixture.groupedBoardNotes)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                fixture.meetingNotesEditorRender = NotesEditorRenderState(grouped: true, selectedBlockIndex: 2, hoveredBlockIndex: 2, toolbarBlockType: .todo)
            },
            page("04w-notes-narrow-740", "Approved notes Narrow board at 740 by 900: 68 point rail, 624 point content and toolbar with More formatting overflow, shortened Regenerate page action, right-aligned decision time links and the fitting Notes footer",
                 size: NSSize(width: 740, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(duration: 1_920, currentTime: 507, rate: 1, isPlaying: false, peaks: SampleLibrary.waveformPeaks)
                let caret = (Fixture.boardNotes.components(separatedBy: "## Summary\n")[1].components(separatedBy: "\n")[0] as NSString).range(of: "before").location
                fixture.meetingNotesEditorRender = NotesEditorRenderState(caretBlockIndex: 1,
                                                                          caretRange: NSRange(location: max(0, caret - 1), length: 0),
                                                                          savedStatusLabel: "Saved on this Mac")
            },
            sheet("04x-notes-actions-840", "Approved notes Actions board at 840 by 540: the 792 point Transcript and All meetings cards with 48 point headers, page actions, find and search rows, 42 point rows and 38 point footers",
                  width: 840, size: NSSize(width: 840, height: 540)) { _ in
                AnyView(ActionsBoardPreview())
            },
            page("05m-meeting-transcript-1440", "Approved Transcript board at 1440 by 900: the find bar with the exporter query and 2 of 4 count, speaker gutter turns with the active 08:24 row and shared search highlight, context rail and action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                _ = try? fixture.prepareBoardNotesMeeting()
                fixture.meetingPageRenderDocumentMode = .transcript
                fixture.meetingTranscriptRenderFind = MeetingTranscriptRenderFind(query: "exporter", matchIndex: 1)
                fixture.meetingPlayerPreview = MeetingPlayerRenderPreview(
                    duration: 1_920, currentTime: 507, rate: 1, isPlaying: true, peaks: SampleLibrary.waveformPeaks
                )
            },
            page("07m-meeting-recording-1440", "Approved Recording board at 1440 by 900: path bar layout chooser, 104 point header, 68 point recording bar with 21:09, two panes My notes and Live transcript with Live and Following live, and Live notes action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                try? fixture.prepareBoardRecordingMeeting()
            },
            page("10m-meeting-processing-1440", "Processing board at 1440 by 900: 960 point Processing on this Mac progress banner with Recording saved, indeterminate Transcribing and Summary Waiting for transcript rows, 760 point editable My notes and My notes action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                try? fixture.prepareBoardProcessingMeeting()
            },
            page("04h-meeting-action-panel-view", "A meeting's action panel filtered by \"meeting\": the View rows that show, hide and search the meetings column and step through meetings") { fixture in
                fixture.open(meeting: fixture.openMeetingID)
                fixture.openPanel = .actions
                fixture.openPanelQuery = "meeting"
            },
            page("04g-meeting-narrow-search", "A meeting in a narrow window with its action panel filtered by \"search\": Search meetings opens the app's search where the column has no room", size: narrow) { fixture in
                fixture.open(meeting: fixture.openMeetingID)
                fixture.openPanel = .actions
                fixture.openPanelQuery = "search"
            },
            sheet("04i-meeting-notes-reading-markdown", "Notes with every markdown block in the reading type, as quick notes and imported manual notes draw them off the page edge",
                  width: 640) { _ in
                AnyView(MeetingNotesView(markdown: SampleLibrary.fullMarkdownNotes).background(TranscriberTheme.backgroundBase))
            },
            page("04j-meeting-markdown", "A finished meeting whose notes use every markdown block: headings of all six levels, rules, nested lists, checkboxes, a table and code",
                 size: NSSize(width: window.width, height: 1500)) { $0.openFullMarkdown() },
            page("05-meeting-transcript", "A finished meeting with no notes, open on its transcript") { $0.open(meeting: $0.transcriptMeetingID) },
            page("06-meeting-player", "A finished meeting with a saved recording and its player") { $0.open(meeting: $0.playerMeetingID) },
            sheet("06b-meeting-player-scrub", "The player waveform part way through, with the pointer scrubbing ahead and its time", width: 640) { _ in
                AnyView(
                    RecordingWaveformView(peaks: SampleLibrary.waveformPeaks, progress: 0.4, duration: 1_800, presetHover: 0.62, onSeek: { _ in })
                        .frame(height: 44)
                        .padding(.horizontal, 12)
                        .padding(.top, 22)
                        .padding(.bottom, 6)
                        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                        .padding(20)
                )
            },
            page("07-meeting-recording-side-by-side", "A meeting recording live, notes and live transcript side by side") { $0.startRecording() },
            page("08-meeting-recording-narrow", "A meeting recording live in a narrow window, one pane with the Notes and Live switch", size: narrow) { $0.startRecording() },
            page("07b-meeting-recording-capture-mode", "A meeting recording In person: the capture mode control beside Stop and the mode on the recording tag") { fixture in
                fixture.startRecording()
                fixture.liveCaptureMode(.inPerson)
            },
            page("07c-meeting-recording-capture-refused", "A switch to Live meeting the engine refused: the control reads back In person and the header names the refusal") { fixture in
                fixture.startRecording()
                fixture.liveCaptureMode(.inPerson, refused: .call)
            },
            page("04k-meeting-capture-mode-stored", "A finished meeting that switched once: the header line names Live meeting, then In person") { fixture in
                fixture.openStoredCaptureModeMeeting()
            },
            page("09-meeting-recording-paused", "A meeting recording, paused") { fixture in
                fixture.startRecording()
                fixture.appState.isMeetingRecordingPaused = true
            },
            page("10-meeting-processing", "A meeting that stopped recording and is being processed, with the Notes and Transcript tabs over its notes") { $0.open(meeting: $0.processingMeetingID) },
            page("07d-meeting-recording-action-panel", "A live meeting's action panel filtered by \"stop\": Stop recording with Command-period in Recording, and Stop and discard with Option-Command-period in its own Delete group, apart from Stop") { fixture in
                fixture.startRecording()
                fixture.openPanel = .actions
                fixture.openPanelQuery = "stop"
            },
            page("10c-meeting-processing-discard", "A meeting still processing after a plain Stop: filtering actions by stop shows Discard and stop processing in the slot Stop and discard held") { fixture in
                fixture.open(meeting: fixture.processingMeetingID)
                fixture.appState.discardableStopMeetingIDs = [fixture.processingMeetingID]
                fixture.openPanelQuery = "stop"
                fixture.openPanel = .actions
            },
            sheet("10b-meeting-processing-transcript", "The Transcript tab of a meeting being processed: the tabs and the waiting state, with no placeholder lines", width: 760) { _ in
                processingTranscriptView()
            },
            page("11-search-results", "Global search opened from Meetings over the preserved draft: the shared panel with grouped results, editable query and the action footer hints") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
                fixture.panelSearch = "Quillet"
                fixture.appState.globalSearchPresented = true
            },
            page("46g-panel-global-search-overlay", "Global search floating over the dimmed Meetings list with \"beta\" typed, as it shows after its fade in") { fixture in
                fixture.seedBetaSearchNotes()
                fixture.showToday()
                fixture.panelSearch = "beta"
                fixture.appState.globalSearchPresented = true
            },
            page("12-people", "People as a Finder list: the scope and sort chips, the sortable header, the unnamed voice pinned in its amber group above the people, a Contacts name with its lock beside a calendar name with its email, and the action bar with Play on Space and Rename on Return") { $0.show(.people) },
            page("12c-people-editing", "People with a name being edited in place and the first person's meetings folded out under the row: the field well with the caret, the bar offering Save on Return") { fixture in
                fixture.show(.people)
                let first = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[0]).first?.personID).flatMap { $0 }
                let second = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[1]).first?.personID).flatMap { $0 }
                fixture.peopleExpanded = first
                fixture.peopleSelection = second.map(PeopleListLogic.personItemID)
                // The edit opens on the stored name, so closing the shot renames nobody.
                fixture.peopleEdit = second.map { PeopleInitialEdit(personID: $0, original: SampleLibrary.people[1], text: SampleLibrary.people[1]) }
            },
            page("12d-people-200", "People at 200 percent zoom: Source, Email and Last met give way in that order, and Name, Meetings and Voice stay", zoom: .percent200) { $0.show(.people) },
            page("12e-people-min", "People at the 520 point minimum window: Source, Email, Last met and Meetings give way, and the name that edits and the voice that plays stay",
                 size: NSSize(width: 520, height: 760)) { $0.show(.people) },
            page("12f-people-voices", "People on the approved Voices board size: the compact rail, the Needs a name amber group with the Play a sample hint, two-line unnamed rows with speaker label and calendar meeting title, named rows and the action bar heading the page with the unnamed split",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.show(.people)
            },
            page("12b-people-action-panel", "People with the action panel open for the selected person: Rename with its subtitle, play, show meetings, Merge with its disabled reason, meetings, samples and forget") { fixture in
                fixture.show(.people)
                fixture.peopleSelection = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[0]).first?.personID)
                    .flatMap { $0 }.map(PeopleListLogic.personItemID)
                fixture.openPanel = .actions
            },
            page("13-people-empty", "People page with nobody yet: the People header, the shared borderless empty state with New meeting Command-N and Import audio, and the action bar heading the page with the local voice sample note, Ask and Actions") { $0.show(.people) },
            page("14-meetings-activity", "Meetings on All activity: the scope chip, the figures with Privacy and the date menu in one gray line, one-line rows of every kind by day and the action bar") { fixture in
                fixture.show(.meetings)
                fixture.appState.meetingsActivity = .all
            },
            page("14b-meetings-activity-action-panel", "Meetings on All activity with the action panel open: the selected activity's actions, then Ask about activity, Show activity, Date range, Open insights and iCloud sync") { fixture in
                fixture.show(.meetings)
                fixture.appState.meetingsActivity = .all
                fixture.openPanel = .actions
            },
            page("14c-meetings-privacy-on", "Meetings with Privacy on: the switch lit in the gray line and the note under it") { fixture in
                // The fixture day, so the Today band agrees with the live standup in the list.
                fixture.showToday()
                fixture.appState.privateMode = true
            },
            page("15-dictations", "Dictations: eight one-line dictations under the search field, Return to copy") { $0.show(.dictations) },
            page("15d-dictations-search-counts", "Dictations searched for \"the\": the shared search bar with its total, and each dictation's match count") { fixture in
                fixture.show(.dictations)
                fixture.listSearch = "the"
            },
            page("15e-dictations-matches", "Dictations on the approved Matches board size: the search bar with the period filter chip beside All apps, the period-led stats strip, highlighted occurrences with a fixed trailing match count column, app badges, the action panel with its Today at time source header and Paste into destination, and the 13 of 32 dictations footer",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.show(.dictations)
                fixture.listSearch = "the"
                fixture.openPanel = .actions
            },
            page("15b-dictations-action-panel", "Dictations with the action panel open: copy, paste to the front app, details and delete") { fixture in
                fixture.show(.dictations)
                fixture.openPanel = .actions
            },
            page("15c-dictations-sync-notice", "Dictations once the formatting setup tip is dismissed for the session: the setup slot stays quiet and Set up stays reachable under Setup in Actions") { fixture in
                // Later shots on this fixture show no Dictations page, so the skip may stay.
                _ = fixture.controller.updateConfig { $0.dictationFormattingSetupDismissed = true }
                fixture.appState.dictationsSetupTipsDismissed = true
                fixture.show(.dictations)
            },
            page("16-dictations-empty", "Dictations at 740 by 900 with none yet: the 68 point rail, the Dictations header, the Dictate into any text field state with the hold and release gesture row reading the configured prompt key cap, Change shortcut, and the action bar heading the page with No dictations yet, Ask and Actions", size: NSSize(width: 740, height: 900)) { $0.show(.dictations) },
            page("17-dictionary", "Dictionary as an editable table: the search bar with its filter and sort chips, the suggestions switch, the sortable column header, the new word row and one row per word with every field shown, and the action bar") { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            },
            page("17b-dictionary-editing", "Dictionary with one cell being edited in place: the Write as cell of a word in its field well, the bar naming the word and the column, Save on Return") { fixture in
                // The edit opens on the stored text, so closing the shot saves nothing into the
                // fixture the later Dictionary shots draw.
                DictionaryBrowserState.shared.openState = .editing(
                    DictionaryCell(row: SampleLibrary.fixedID(3), column: .replacement), text: nil)
                fixture.show(.dictionary)
            },
            page("17c-dictionary-action-panel", "Dictionary with the action panel open for the selected word: edit, threshold, tags, duplicate, select and delete") { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
                fixture.openPanel = .actions
            },
            page("17d-dictionary-bulk", "Dictionary with three words marked and the bulk bar: threshold, tag and delete for all of them") { fixture in
                DictionaryBrowserState.shared.openState = .marked([SampleLibrary.fixedID(2), SampleLibrary.fixedID(3), SampleLibrary.fixedID(5)])
                fixture.show(.dictionary)
            },
            page("17e-dictionary-search", "Dictionary searched for \"en\": the shared search bar with its clear button, and the match tinted in each word and replacement cell") { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
                fixture.listSearch = "en"
            },
            page("17f-dictionary-200", "Dictionary at 200 percent zoom: Added gives way first, the sort chip shows only its column and arrow, and the editable cells stay", zoom: .percent200) { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            },
            page("17g-dictionary-min", "Dictionary at the 520 point minimum window: Added and Tags give way and Heard as, Write as and Match stay, while the shared action bar runs past the right edge as it does on every list page at this width",
                 size: NSSize(width: 520, height: 760)) { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            },
            page("17h-dictionary-tags", "Dictionary searched for en at 200 percent zoom: the compact rail with the selected Dictionary target whole, the 3 tags count button on the fenkaru row and its keyboard-accessible Tags for Fen-Karu panel listing the full tag names with check marks and Add tag",
                 zoom: .percent200) { fixture in
                DictionaryBrowserState.shared.query = DictionaryQuery()
                DictionaryBrowserState.shared.query.search = "en"
                DictionaryBrowserState.shared.openState = .tagsPanel(SampleLibrary.fixedID(5))
                fixture.show(.dictionary)
            },
            page("18-dictionary-empty", "Dictionary with no words: the suggestions row with its short description and switch, and the empty state centered below it with Add word Command-N and Import dictionary Shift-Command-I") { fixture in
                DictionaryBrowserState.shared.query = DictionaryQuery()
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            },
            sheet("19-chat-window", "The separate chat window: one frame, the 44 point header over the history sidebar and the composer", width: 720, size: NSSize(width: 720, height: 202)) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19b-chat-window-conversation", "The separate chat window in a saved conversation: gray question pill, plain answer and the sidebar", width: 720, size: NSSize(width: 720, height: 472),
                  prepare: { fixture in fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19c-chat-window-sidebar", "The separate chat window at 720 by 313 as a fresh draft with three saved chats in its sidebar: search row, day headings, two-line rows and the empty pane invitation", width: 720, size: NSSize(width: 720, height: 313),
                  prepare: { fixture in fixture.saveChats(SampleLibrary.chatQuestions.prefix(3), daysApart: 1) }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19d-chat-window-answering", "The separate chat window while an answer streams: the square Stop in place of Send", width: 720, size: NSSize(width: 720, height: 298),
                  prepare: { fixture in fixture.startAnswering() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19e-chat-model-picker", "The chat window with the model picker open under the header's model chip: models grouped by provider with capability badges, the check on this chat's model and the key line",
                  width: 720, size: NSSize(width: 720, height: 620),
                  prepare: { fixture in fixture.connectChatProviders(); fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("chat.modelChip.") })
            },
            sheet("19f-chat-settings-docked", "A wide chat window with the chat settings panel docked at its trailing edge: model, thinking, creativity, instructions, meeting context and tools",
                  width: 1040, size: NSSize(width: 1040, height: 760),
                  prepare: { fixture in fixture.connectChatProviders(); fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {})
                    .environment(\.chatSettingsRenderOpen, true)
                    .environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19g-chat-settings-overlay", "The chat window at its default width with the chat settings panel over the conversation",
                  width: 720, size: NSSize(width: 720, height: 760),
                  prepare: { fixture in fixture.connectChatProviders(); fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {})
                    .environment(\.chatSettingsRenderOpen, true)
                    .environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19i-chat-skills-menu", "The chat window with the skills menu open under the header's sparkle: the first-run tip, skills grouped as From your history, Meeting templates and Yours with a description line each, and the preview of the highlighted skill",
                  width: 720, size: NSSize(width: 720, height: 760),
                  prepare: { fixture in fixture.addChatSkills() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("chat.skills.") })
            },
            sheet("19j-chat-skills-slash", "The chat window with /sum typed in the composer: the same groups filtered on title and description, the hidden Hiring template found by the search and marked Hidden",
                  width: 720, size: NSSize(width: 720, height: 620),
                  prepare: { fixture in fixture.addChatSkills(); fixture.openChatConversation() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {})
                    .environment(\.chatRenderComposerDraft, "/sum")
                    .environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19k-chat-skills-manager", "The Manage skills sheet: the In menu column, grouped reorderable rows with Hiring hidden and selected, the hidden explanation box, taller scrollable instructions and Duplicate to edit… with the editing rule",
                  width: 760, size: NSSize(width: 760, height: 600),
                  prepare: { fixture in fixture.addChatSkills() }) { fixture in
                AnyView(ChatSkillsManagerView(appState: fixture.controller.appState, controller: fixture.controller, onClose: {},
                                              initialSelection: "template-hiring"))
            },
            sheet("19l-chat-window-terminal", "The chat window in Terminal mode: the provider-led permanent notice, folder card, separate Link your entire meeting library card row, Start shell caption and the agent folder setup",
                  width: 720, size: NSSize(width: 720, height: 760),
                  prepare: { fixture in fixture.useTerminalFolderExamples() }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(mode: .terminal), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            sheet("19m-chat-window-terminal-private", "The chat window in Terminal mode with private mode on: the disabled message naming private mode first, under the same permanent notice",
                  width: 720, size: NSSize(width: 720, height: 760)) { fixture in
                fixture.appState.privateMode = true
                return AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(mode: .terminal), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            },
            // Drawn at its fitting height, so a fixture that grows can never be cut off.
            sheet("19h-chat-answer-markdown", "A chat answer that uses every markdown block, drawn by the shared block parser", width: 640) { _ in
                AnyView(MeetingChatAnswerView(answer: SampleLibrary.fullMarkdownNotes, citations: []).padding(20)
                    .chatTheme(TranscriberTheme.metrics.chatElements))
            },
            page("21-insights", "Insights page") { $0.show(.insights) },
            page("21b-insights-board-wide", "Insights at the approved Wide board 1440 by 1200: the Meetings then Insights breadcrumb header with the period control, refresh and Save image, the Overview date range and four period totals, Daily activity with the Dictated switch, busiest day footer and active days, Dictation streaks with the numbered calendar, the paired app and meeting type meter rows, the separate word chips, the All time row, the collapsed Curiosities row and the privacy action bar",
                 size: NSSize(width: 1440, height: 1200)) { $0.showInsights(InsightsBoardFixture.wide) },
            page("21c-insights-board-first-view", "Insights at the approved FirstView board 1440 by 900: the first viewport without scrolling under the same Wide figures",
                 size: NSSize(width: 1440, height: 900)) { $0.showInsights(InsightsBoardFixture.wide) },
            page("21d-insights-board-first-dictation", "Insights at the approved FirstDictation board 1440 by 900: the first dictation notice naming Notes and today, the single white bar with the First dictation today footer, one day current and all-time best streaks, the one-line app row, the empty meeting type card and the deferred words, All time and Curiosities sections",
                 size: NSSize(width: 1440, height: 900)) { $0.showInsights(InsightsBoardFixture.firstDictation) },
            page("21e-insights-board-narrow", "Insights at the approved Narrow board 740 by 900: the 68 point rail, the period control beside Overview, four compact totals in one row, the stacked Daily activity and Dictation streaks cards with the compact numbered calendar, and the breakdowns still side by side",
                 size: NSSize(width: 740, height: 900)) { $0.showInsights(InsightsBoardFixture.wide) },
            settings("22-shortcuts", "Shortcuts: search on top, every shortcut in one table grouped by area, the global ones with key-cap recorders and switches, the rest fixed") { $0.show(.shortcuts) },
            settings("22b-shortcuts-recording", "Shortcuts with the dictation shortcut recording, Control and Option held") { fixture in
                fixture.shortcutsPreview = ShortcutsRenderPreview(selection: "global-dictation", recording: .dictation, held: [.control, .option])
                fixture.show(.shortcuts)
            },
            settings("22d-shortcuts-search", "Shortcuts filtered by a search for \"meeting\": the filtered count, the matching rows with their availability column and no-results Clear search state") { fixture in
                fixture.shortcutsPreview = ShortcutsRenderPreview(query: "meeting")
                fixture.show(.shortcuts)
            },
            settings("23-about", "Settings page, About section") { $0.show(.about) },
            page("23e-sidebar-settings-update", "Sidebar with an app update waiting: Chat and Terminal under App, then the Settings row on one line with the compact text-only Update badge beside it") { fixture in
                fixture.appState.sparkleUpdateStatus = .available(version: "9.9.9")
                fixture.showToday()
            },
            settings("23f-settings-window-about-update", "Settings page opened from the sidebar Update badge: the About section open with its dot in the section navigation, the pane header and the single version block naming Version 9.9.9 available and Open updater") { fixture in
                fixture.appState.sparkleUpdateStatus = .available(version: "9.9.9")
                fixture.show(.about)
            },
            page("23g-settings-page", "Settings as a regular main window page: the sidebar Settings row selected, the in-page section navigation on General, the search field at the right and the General form in the content area") { fixture in
                fixture.appState.selectedSettingsPane = .general
                fixture.show(.settings)
            },
            // The notices sheet opens at its minimum size, as the About buttons present it.
            sheet("23b-about-notices", "All notices sheet from View notices: the app license and the upstream MIT license at the top, then the third-party notices", width: 620,
                  size: NSSize(width: 620, height: 520)) { _ in
                AnyView(AboutNoticesView())
            },
            sheet("23c-about-notices-license-open", "All notices sheet with the Apache 2.0 license text first, scrolled to the Inter entry with its full license text open and the current section named in the pinned header", width: 620,
                  size: NSSize(width: 620, height: 520)) { _ in
                AnyView(AboutNoticesView(focus: .acknowledgement("inter"), expandedNotices: ["fonts/OFL.txt"]))
            },
            sheet("23d-about-notices-model-terms", "All notices sheet from View terms, opened at the model terms", width: 620,
                  size: NSSize(width: 620, height: 520)) { _ in
                AnyView(AboutNoticesView(focus: .modelTerms))
            },
        ]
        let panes: [(SettingsPane, String)] = [
            (.general, "General"), (.dictation, "Dictations"), (.meetings, "Meetings"),
            (.appearance, "Appearance"), (.experimental, "Experimental"),
        ]
        for (index, entry) in panes.enumerated() {
            let number = String(format: "%02d", 26 + index)
            shots.append(settings("\(number)-settings-\(entry.0.rawValue)", "Settings page, \(entry.1) section") { fixture in
                fixture.appState.selectedSettingsPane = entry.0
                fixture.show(.settings)
            })
        }
        // The Provider pop-up lists fixed choices. The Microphone pop-up would list the input
        // devices of the Mac that draws the picture, which must not appear in a published render.
        shots.append(settings("27b-settings-dictation-provider-menu", "Settings page, Dictations section, with the Provider pop-up button opened as the app's own Menu panel: the chosen row over the trigger with its title lined up, the mark column on the chosen row, and the pop-ups of the column sharing one width") { fixture in
            fixture.appState.selectedSettingsPane = .dictation
            fixture.show(.settings)
        }.opening { fixture, window in
            fixture.openItemContextMenu(in: window, where: { $0 == "setting-dictation_provider" })
        })
        shots.append(settings("26d-settings-search-floating", "Settings page searched for \"floating\": the hit count on the Appearance tab, the other tabs dimmed, the matching rows under their heading with the word tinted") { fixture in
            fixture.appState.selectedSettingsPane = .general
            fixture.listSearch = "floating"
            fixture.show(.settings)
        })
        shots.append(settings("26f-settings-search-shortcuts", "Settings page searched for \"quill\": the named header with the total and Return and Clear hints, source group headings with tab paths and counts, the first hit with its Review access recovery and readable model value, then the shortcut results with scope, availability and key caps") { fixture in
            fixture.appState.selectedSettingsPane = .general
            fixture.listSearch = "quill"
            fixture.show(.settings)
        })
        shots.append(settings("26e-settings-window-zoom", "Settings page at 125 percent zoom, its section navigation and content grown with the main window's zoom",
                              size: NSSize(width: settingsWindow.width * 1.25, height: settingsWindow.height * 1.25),
                              zoom: .percent125) { fixture in
            fixture.appState.selectedSettingsPane = .general
            fixture.show(.settings)
        })
        let categories: [(ModelsCategory, String)] = [
            (.dictation, "Dictation"), (.streaming, "Live meetings"), (.postProcessing, "Cleanup"),
            (.quill, "Quill"), (.cotypist, "Cotypist"),
        ]
        for (index, entry) in categories.enumerated() {
            let number = String(format: "%02d", 31 + index)
            shots.append(settings("\(number)-models-\(entry.0.rawValue.lowercased())",
                              "Models: every model in one list by category, the first \(entry.1) model in the pane") { fixture in
                fixture.showModels(entry.0, selecting: entry.0 == .dictation ? .family(.parakeet) : nil)
            })
        }
        shots += [
            settings("31b-models-downloading", "Models with the live caption model downloading: the percent in its row, the bar in the pane, \"Downloading 1 model\" and Pause on the action bar") { fixture in
                fixture.showModels(.streaming, selecting: .liveCaption)
                fixture.appState.modelLibrary.isLiveCaptionModelDownloaded = false
                fixture.appState.modelLibrary.isDownloadingLiveCaptionModel = true
                fixture.appState.modelLibrary.liveCaptionDownloadProgress = 0.42
            },
            settings("31c-models-update", "Models with a cleanup model one build behind: Update in blue, the notice in the pane, Update on Return") { fixture in
                fixture.showModels(.postProcessing, selecting: .postProcessor(Fixture.updatableCleanupID))
            },
            settings("31e-models-action-panel", "Models with the action panel open for the selected model") { fixture in
                fixture.showModels(.dictation, selecting: .family(.whisper))
                fixture.openPanel = .actions
            },
            settings("31g-models-status-column", "Models list with the fixed status column before the glyph: status, logo and name on one line in every section, each name whole, setting values as borderless chips and the size at the right") { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanCore))
            },
            settings("31h-models-language-chip-menu", "Models row with the Language chip opened as the app's own Menu panel anchored under it: one radio list of the languages with the current value checked in the mark column") { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanCore))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("models.chip.") && $0.contains("bodhanCore") && $0.hasSuffix(".language") })
            },
            settings("31i-models-precision-download-pane", "Models detail pane for Bodhan Flex: Language, Precision and Output each on their own line in one label column, the Language picker showing its value") { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanFlex))
            },
            settings("31k-models-chip-disabled", "Models row for Bodhan Core while its variant downloads: the percent in the status column and the Precision chip disabled in tertiary ink") { fixture in
                fixture.showModels(.dictation, selecting: .family(.bodhanCore))
                // Every Core variant, so the row's variant reads as downloading whichever one the
                // page selected.
                for variant in BackendOption.bodhanFamily where BodhanModel(rawValue: variant.model)?.isCore == true {
                    fixture.appState.modelLibrary.downloadingModels.insert(variant.model)
                    fixture.appState.modelLibrary.downloadProgress[variant.model] = 0.3
                }
            },
        ]
        shots += [
            page("context-menu-meetings", "Meetings list with the third row's anchored item menu open below it, showing only the meeting actions") { fixture in
                fixture.showToday()
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: isMeetingRow, pick: .index(2))
            },
            page("context-menu-today", "The browser's Up next row with its anchored item menu open below it: the join, capture mode and calendar actions for the next event") { fixture in
                fixture.showToday()
                fixture.seedTodayEvents()
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("next-") })
            },
            page("context-menu-people", "People list with a person row's anchored item menu on its merge page") { fixture in
                fixture.show(.people)
                fixture.peopleSelection = (try? fixture.store.searchMeetingPeople(query: SampleLibrary.people[0]).first?.personID)
                    .flatMap { $0 }.map(PeopleListLogic.personItemID)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("person:") }, pushing: "merge")
            },
            page("context-menu-dictionary", "Dictionary with a word row's anchored item menu on its threshold page") { fixture in
                DictionaryBrowserState.shared.openState = .none
                fixture.show(.dictionary)
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { UUID(uuidString: $0) != nil }, pushing: "threshold")
            },
            sheet("context-menu-chat", "The chat window with a saved chat's anchored item menu open below its history row", width: 720,
                  size: NSSize(width: 720, height: 600),
                  prepare: { fixture in fixture.saveChats(SampleLibrary.chatQuestions.prefix(3), daysApart: 1) }) { fixture in
                AnyView(ChatWindowContent(controller: fixture.controller, model: ChatWindowModel(), onClose: {}, onToggle: {}).environment(\.meetingsTodayNow, fixture.todayNow))
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: { $0.hasPrefix("chat:") })
            },
            page("context-menu-flipped", "The lowest meeting row at the 520 point minimum window size, its anchored item menu flipped above it",
                 size: NSSize(width: DashboardWindowLayout.minimumContentWidth, height: DashboardWindowLayout.minimumContentHeight)) { fixture in
                fixture.showToday()
            }.opening { fixture, window in
                fixture.openItemContextMenu(in: window, where: isMeetingRow, pick: .lowest)
            },
        ]
        // Full-height pictures of the long pages, drawn from the same states as above.
        for shot in Array(shots) {
            let key = String(shot.name.dropFirst(3))
            guard let size = full(key) else { continue }
            shots.append(.init(name: shot.name + "-full", state: shot.state + ", the whole page", size: size, prepare: shot.prepare, view: shot.view))
        }
        let onboardingSize = NSSize(width: 800, height: 560)
        let onboardingSnapshot = ModelDownloadProgress(
            modelID: BackendOption.parakeetUnified.model,
            phase: .downloading,
            currentFile: nil,
            completedBytes: 350_000_000,
            totalBytes: 565_000_000,
            currentFileCompletedBytes: 0,
            currentFileTotalBytes: nil,
            bytesPerSecond: 15_000_000,
            estimatedSecondsRemaining: 18,
            retryCount: 0,
            completedFileCount: 0,
            totalFileCount: 0,
            message: nil
        )
        var welcomeFixture = OnboardingRenderFixture()
        welcomeFixture.userName = "Avery"
        welcomeFixture.useCase = .dictationAndMeetings
        var modelFixture = OnboardingRenderFixture()
        modelFixture.userName = "Avery"
        modelFixture.useCase = .dictationAndMeetings
        modelFixture.backend = .parakeetUnified
        modelFixture.modelDownloadSnapshot = onboardingSnapshot
        modelFixture.modelReady = false
        var shortcutFixture = OnboardingRenderFixture()
        shortcutFixture.userName = "Avery"
        shortcutFixture.useCase = .dictationAndMeetings
        shortcutFixture.hotkey = .default
        shortcutFixture.pressedShortcutKeyCode = 61
        var accessFixture = OnboardingRenderFixture()
        accessFixture.userName = "Avery"
        accessFixture.useCase = .dictationAndMeetings
        accessFixture.permissionRowsOverride = [
            OnboardingSetupState.permissionRow(kind: .microphone, granted: true),
            OnboardingSetupState.permissionRow(kind: .accessibility, granted: true),
            OnboardingSetupState.permissionRow(kind: .screenRecording, granted: false),
        ]
        accessFixture.permissionContinueEnabled = true
        accessFixture.meetingStartChoice = .askMe
        var tryFixture = OnboardingRenderFixture()
        tryFixture.userName = "Avery"
        tryFixture.useCase = .dictationAndMeetings
        tryFixture.hotkey = .default
        tryFixture.practicePhase = .listening
        tryFixture.practiceElapsedSeconds = 4
        tryFixture.practiceTranscript = "Let’s move the Halvik design review to Friday"
        tryFixture.microphoneDeviceName = "MacBook Pro Microphone"
        tryFixture.waveformLevels = OnboardingSetupState.fixtureWaveformLevels()
        var doneFixture = OnboardingRenderFixture()
        doneFixture.userName = "Avery"
        doneFixture.useCase = .dictationAndMeetings
        doneFixture.backend = .parakeetUnified
        doneFixture.hotkey = .default
        doneFixture.modelReady = true
        let onboardingBoards: [(name: String, step: Int, state: String, fixture: OnboardingRenderFixture)] = [
            ("36-onboarding-welcome", 0, "Onboarding Welcome at 800 by 560: the Setup rail with the coral diamond mark and 1 of 7, the Welcome heading and full-width name field with Avery, and the four use-case cards with Dictation and Meetings selected", welcomeFixture),
            ("37-onboarding-model", 1, "Onboarding Speech model at 800 by 560: the two compare cards with Parakeet Unified selected and Parakeet v3 beside it, and the real download block at 62 percent, 350 of 565 MB and about 18 seconds left", modelFixture),
            ("38-onboarding-shortcut", 2, "Onboarding Shortcut at 800 by 560: the recording panel with the enlarged keyboard preview, Right Option pressed and named, Release to set this key and the Supported keys chips", shortcutFixture),
            ("39-onboarding-access", 3, "Onboarding Permissions and Meetings at 800 by 560 with 4–5 of 7: the permission rows Microphone and Accessibility Allowed and Screen Recording Off with Allow access, and the Meeting setup card with Ask me selected", accessFixture),
            ("39b-onboarding-try", 5, "Onboarding Try it at 800 by 560: the practice card listening with 00:04, the MacBook Pro Microphone, the live coral waveform, the provisional Halvik sentence, the held Right Option cap and the discard notice", tryFixture),
            ("39c-onboarding-done", 6, "Onboarding Finish at 800 by 560: You’re ready, Avery, the Quick reference card with the four workflow shortcut rows and caps, Parakeet Unified is ready on this Mac and the Open Meetings footer", doneFixture),
        ]
        for board in onboardingBoards {
            shots.append(.init(
                name: board.name,
                state: board.state,
                size: onboardingSize,
                view: { fixture in
                    AnyView(OnboardingView(
                        controller: fixture.controller,
                        appState: fixture.appState,
                        initialStep: board.step,
                        initialUserName: board.fixture.userName,
                        initialUseCase: board.fixture.useCase,
                        fixture: board.fixture
                    ))
                }
            ))
        }
        shots += [
            sheet("40-sheet-meeting-templates", "Meeting templates sheet, no custom template yet", width: 0) { fixture in
                AnyView(MeetingTemplatesManagerView(appState: fixture.appState, controller: fixture.controller, onClose: {}))
            },
            sheet("41-sheet-cleanup-prompts", "Cleanup presets sheet, the built-in preset", width: 0) { fixture in
                AnyView(TranscriptCleanupPromptsManagerView(appState: fixture.appState, controller: fixture.controller, onClose: {}))
            },
            sheet("42-sheet-new-contact", "New contact sheet, empty", width: 0) { _ in
                AnyView(NewMeetingContactView(onCreated: { _ in }))
            },
            // The list loads after the first layout, so the sheet gets the height it settles at.
            sheet("43-sheet-speaker-assignment", "Name a speaker sheet, two namesakes told apart by meeting cue and an explicit choice", width: 300,
                  size: NSSize(width: 300, height: 300), prepare: { $0.seedSpeakerPickerBoard() }) { fixture in
                AnyView(MeetingSpeakerAssignmentView(
                    label: "Speaker 3",
                    currentPersonID: nil,
                    databaseURL: fixture.speakerPickerDatabaseURL ?? fixture.support.appendingPathComponent("transcriber.db"),
                    onChoose: { _ in },
                    onCancel: {},
                    initialExplicitPersonID: fixture.speakerPickerSelectedPersonID
                ))
            },
            sheet("44-sheet-granola-import", "Granola import sheet with the three scalable export steps and the footer actions", width: 0) { fixture in
                AnyView(GranolaImportView(controller: fixture.controller))
            },
            sheet("45-sheet-iphone-pairing", "iPhone pairing sheet with an invented code, waiting for the device and copied feedback", width: 0) { _ in
                AnyView(IPhoneBridgeQRCodeSheet(
                    deepLinkURL: URL(string: "transcriber://pair?code=FIXTURE")!,
                    isWaitingForDevice: true,
                    initialCopied: true
                ))
            },
            // The panel is a fixed 780 by 580 sheet at 100 percent, so its shots are drawn at that size.
            sheet("46-panel-global-search", "Global search panel, nothing typed: All history before the first search", width: 620) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState)
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("46b-panel-global-search-results", "Global search panel, one-line results for a typed word with shared title and excerpt highlights", width: 620) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "review")
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            // The panel opens its action panel on appear, after a fitted picture would be measured,
            // so this shot takes the height the panel grows to: the search line, the panel and the bar.
            sheet("46c-panel-global-search-actions", "Global search panel, results with the bounded action panel open on the selected meeting and Search filters", width: 620,
                  size: NSSize(width: 620, height: 283)) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "review")
                    .environment(\.meetingsListOpenPanel, .actions)
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("46d-panel-global-search-counts", "Global search panel: eight beta results with match counts, centred excerpts and the All kinds · By date trigger", width: 620,
                  prepare: { $0.seedBetaSearchNotes() }) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "beta")
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("46e-panel-global-search-sort-matches", "Global search panel sorted by matches from the scope chip: All kinds · By matches and the most matches first", width: 620,
                  prepare: { $0.seedBetaSearchNotes() }) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "beta",
                                          initialSort: .matches)
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("46f-panel-global-search-no-matches", "Global search panel, a word nothing holds: a shorter term is suggested", width: 620) { fixture in
                AnyView(GlobalSearchPanel(controller: fixture.controller, appState: fixture.appState, initialText: "zeppelin")
                    .environment(\.meetingsTodayNow, SampleLibrary.base))
            },
            sheet("47-sheet-speaker-backfill", "Review older meetings sheet, one meeting to review named by title, date and duration", width: 0,
                  size: NSSize(width: 748, height: 156), prepare: { $0.seedReviewBoardCandidate() }) { fixture in
                AnyView(SpeakerBackfillReviewView(controller: fixture.controller))
            },
        ]
        shots += [
            page("57-templates-structured", "Templates page with two invented custom templates above the starters, the structured one selected in the guided editor: icon button, status line, Use for new meetings switch, Instructions, Output layout with the placeholder chips") { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
                fixture.show(.templates)
            },
            page("57b-templates-validation-error", "Templates page editing the structured template with an unknown placeholder: the output layout validation error blocks saving and disables Save") { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton += "\n## Follow-up owner\n{{owner}}\n"
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, draft: draft)
                fixture.show(.templates)
            },
            // Drawn tall so the output skeleton, prompt and preview panel with its expanded instruction tail fit in one picture.
            page("57c-templates-preview", "Templates page with the structured template selected and its preview open on Fixture Customer Call with What is sent to the model expanded",
                 size: NSSize(width: window.width, height: 1800)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton = draft.skeleton.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
                fixture.templatesRenderState = TemplatesPageRenderState(
                    selection: SampleLibrary.structuredTemplateID,
                    draft: draft,
                    previewFixtureID: "fixture-customer-call",
                    detailMode: .preview,
                    showInstructionTail: true
                )
                fixture.show(.templates)
            },
            page("57d-templates-empty", "Templates page with no custom templates: the empty Custom state above the starters, with Auto preselected and its fallback and read-only callouts in the detail pane") { fixture in
                fixture.show(.templates)
            },
            page("57e-templates-narrow", "Templates page in a narrow window: one column, the selected structured template detail with its Back control under the action bar", size: narrow) { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
                fixture.show(.templates)
            },
            page("57f-templates-starter", "Templates page with the first built-in starter selected: the read-only detail with the starter callout, Duplicate to edit and Set as default, and its instructions and output layout under the editor's block headers, in the editor's text area and type") { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: MeetingTemplates.builtIns[0].id)
                fixture.show(.templates)
            },
            // Drawn tall so the heading helper and the section outline of the preview fit in one picture.
            page("57g-templates-instructions-only", "Templates page editing the instruction-only template whose instructions hold level-two and level-three headings: the empty Output layout, the heading helper callout with its section count and the preview listing the sections",
                 size: NSSize(width: window.width, height: 1300)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.promptOnlyTemplate)
                draft.prompt = SampleLibrary.headedTemplatePrompt
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.promptOnlyTemplateID, draft: draft)
                fixture.show(.templates)
            },
            page("57h-templates-repair", "Templates on the approved Repair board size: the selected template carrying its Default for new meetings metadata line, the Edit and Preview header switch with Unsaved changes and disabled Save, Cancel with its Escape hint in the action bar, the error notice naming Unknown placeholder {{owner}} with Remove line, the line-numbered editor marking line 12 and the 1 layout error footer with Go to error",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton = "# {{title}}\n{{date}} · {{attendees}}\n\n## Summary\n{{summary}}\n\n## Decisions\n{{decisions}}\n\n## Action items\n{{action_items}}\n{{owner}}"
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID, draft: draft)
                fixture.show(.templates)
            },
            page("57i-templates-preview", "Templates on the approved Preview board size: Preview active in the header switch, the Default badge by the title, the Sample meeting switch, the no-model notice, the reading-type sample notes card with title, date, avatar stack and names, Summary, numbered Decisions and Action items with check boxes and owners, and the collapsed What is sent to the model disclosure",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                var draft = MeetingTemplatesPageLogic.Draft(template: SampleLibrary.structuredTemplate)
                draft.skeleton = draft.skeleton.trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID,
                                                                        draft: draft,
                                                                        previewFixtureID: "fixture-planning-session",
                                                                        detailMode: .preview)
                fixture.show(.templates)
            },
        ]
        shots += [
            page("01z-meetings-browser-all", "Approved All meetings browser board at 1440 by 900: the sidebar, path bar, search row, figures line with Privacy, the 268 point places column, the 632 point meeting column with title-first rows, the 344 point preview and the action bar",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.controller.openFolderBrowser(.all)
                fixture.seedTodayEvents()
                fixture.appState.isMeetingRecording = true
                fixture.browserRender?.selection = .meeting(fixture.recordingMeetingID)
            },
            page("01z1-meetings-browser-nested", "Approved Nested browser board at 1440 by 900: the 220 point ancestor columns, the 460 point active level in Workshops, the path through Client projects and Workshops and the preview with people chips and Notes",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns, folder: "Workshops")
                fixture.appState.isMeetingRecording = true
            },
            page("01z2-meetings-browser-rail", "Approved narrow library board at 740 by 900: the 68 point icon rail, one 672 point meeting list with no places column or preview, List selected and the shortened path and action bar",
                 size: NSSize(width: 740, height: 900)) { fixture in
                fixture.sidebarPresentation.update(isCompact: true)
                fixture.showFolderBrowser()
                fixture.controller.openFolderBrowser(.all)
            },
            page("01z3-meetings-today-actions", "Approved Today and Actions board at 1440 by 900: the Up next card with the time range, capture mode trigger and Join explanation, the places column, the selected recording preview and the 330 point action panel with grouped sections",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.controller.openFolderBrowser(.all)
                fixture.seedTodayEvents()
                fixture.appState.isMeetingRecording = true
                fixture.browserRender?.selection = .meeting(fixture.recordingMeetingID)
                fixture.openPanel = .actions
            },
            page("01z4-meetings-search-matches", "Approved meeting search board at 1440 by 900: the search bar holding a query with the match total, the Unfiled path, title and subtitle highlights with per-item counts and the preview highlighting the title and Agenda",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns, folder: "Unfiled", query: "Quillet")
            },
            page("01z5-meetings-global-search", "Approved global search board at 1440 by 900: the global search panel over the preserved mounted browser draft, grouped Meetings and Dictations rows with highlighted titles, excerpts and dates, and the footer with results, Open meeting, Actions and Close",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.showFolderBrowser(.columns)
                fixture.controller.openFolderBrowser(.all)
                fixture.seedTodayEvents()
                fixture.appState.isMeetingRecording = true
                fixture.browserRender?.selection = .meeting(fixture.recordingMeetingID)
                fixture.panelSearch = "Quillet"
                fixture.appState.globalSearchPresented = true
            },
        ]
        shots += [
            page("12g-people-1440", "People at 1440 by 900 under the header action bar: Meetings right-aligned in a fixed column, the first person folded out with each meeting date under Last met in the same type, the indent guide, the Show 4 more button, a hand-set email reading Manual and the next person's email being edited with its inline format error",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                let people = fixture.seedPeopleShowMore()
                fixture.show(.people)
                fixture.peopleExpanded = people.first
                fixture.peopleSelection = people.second.map(PeopleListLogic.personItemID)
                // The edit opens on the stored address, so closing the shot changes nobody's email.
                fixture.peopleEdit = people.second.map {
                    PeopleInitialEdit(personID: $0, original: "", text: "jordan.vale@example",
                                      column: .email, error: MeetingPersonEmail.formatMessage)
                }
            },
            page("57j-templates-1440", "Templates page at 1440 by 900: the action bar as the page header with its rule, the list column at a quarter of the page and the structured template's editor centred at the shared editor width with even gutters beside the rule",
                 size: NSSize(width: 1440, height: 900)) { fixture in
                fixture.seedTemplates()
                fixture.templatesRenderState = TemplatesPageRenderState(selection: SampleLibrary.structuredTemplateID)
                fixture.show(.templates)
            },
        ]
        shots += NotchCatalog.shots()
        shots += NoticeCatalog.shots()
        return shots
    }
}

// MARK: - 5. NOTCH AND FLOATING SURFACES
@MainActor
enum NotchCatalog {
    private static func surface(_ name: String, _ state: String, width: CGFloat = 420, _ view: @escaping () -> AnyView) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, fitWidth: width, view: { _ in
            AnyView(
                view()
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(Color(nsColor: .windowBackgroundColor))
                    .environment(\.transcriberZoomExempt, true)
            )
        })
    }

    static func shots() -> [ScreenshotReferenceRenderTests.Shot] {
        [
            surface("48-notch-quill-listening", "Notch instruction preview from Settings, Quill listening: the Preview state trigger in the action panel beside Mode, the sample-only caption, the stage top anchor and Selected text", width: 732) {
                AnyView(NotchInstructionPreview(accent: TranscriberTheme.accent))
            },
            surface("49-notch-live-instruction", "Notch, a spoken instruction in progress: the textSecondary spinner, the latest operation summary and the pinned Cancel") {
                AnyView(NotchLiveInstructionView(
                    instruction: "Rewrite this paragraph in a friendlier tone",
                    status: "Working",
                    appName: "Notes",
                    appIcon: nil,
                    accent: TranscriberTheme.accent,
                    toolResults: [
                        NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Replaced the paragraph", compactSummary: "Replaced paragraph", status: "executed"))
                    ].compactMap { $0 },
                    onCollapse: {},
                    onCancel: {}
                ))
            },
            surface("50-notch-live-instruction-review", "Notch review state at the 420 by 184 surface with the 388 by 152 panel: Notes header with quiet collapse chevron, the request, the amber Review needed lead line and Dismiss and Review in app grouped on one baseline", width: 420) {
                AnyView(NotchLiveInstructionView(
                    instruction: "Rewrite this paragraph in a friendlier tone",
                    status: "Review needed",
                    appName: "Notes",
                    appIcon: nil,
                    accent: TranscriberTheme.accent,
                    requiresReview: true,
                    outcome: .success,
                    onReview: {},
                    onCollapse: {},
                    onCancel: {}
                )
                .frame(width: NotchInstructionLogic.reviewPanelWidth, height: NotchInstructionLogic.reviewPanelHeight))
            },
            surface("51-recording-indicator-styles", "Recording indicator style picker at 560 by 638: the Recording indicator title, shared Style, At rest and Recording headers and three full-width radio rows with dark preview fields and Classic selected", width: 560) {
                AnyView(RecordingIndicatorStylePicker(selection: .classic, onSelect: { _ in })
                    .frame(width: 528, height: 606, alignment: .topLeading))
            },
            .init(name: "52-quill-answer",
                  state: "Quill answer panel at 460 by 242: the question, the two-line content-fitted answer, Copy with inline Copied feedback on the left and the labelled New conversation control apart from the bordered Follow up capsule",
                  size: NSSize(width: 460, height: 242),
                  view: { _ in
                let answer = "The beta ships on Friday to the design partners, and the old export path stays until the migration finishes."
                let question = "What did we decide about the beta?"
                let natural = QuillAssistantLayout.contentHeight(answer: answer, question: question, width: 460)
                let panelHeight = QuillAssistantLayout.height(contentHeight: natural)
                return AnyView(
                    ZStack(alignment: .top) {
                        TranscriberTheme.backgroundDeep
                        QuillAssistantView(
                            answer: answer,
                            question: question,
                            contentHeight: max(1, panelHeight - QuillAssistantLayout.chromeHeight),
                            onFollowUp: {},
                            onDismiss: {}
                        )
                        .frame(width: 460)
                    }
                    .frame(width: 460, height: 242)
                    .environment(\.transcriberZoomExempt, true)
                )
            }),
        ]
    }
}

// MARK: - 5b. CALL-END NOTICES
/// The call-end notices are AppKit panels; their content views come from the same builder
/// the controller shows, hosted in a fixed frame so the picture shows the real card.
@MainActor
enum NoticeCatalog {
    private static let singleSize = NSSize(width: 460, height: 140)
    private static let pairSize = NSSize(width: 880, height: 140)

    private static func countdownPreview(remaining: Int) -> MeetingNotificationCardPreview {
        let state = MeetingCountdownNoticeState(totalSeconds: 10, remainingSeconds: remaining)
        let model = TranscriberCallNoticeLogic.countdownModel(remainingSeconds: remaining, totalSeconds: 10, showsClose: false)
        return MeetingNotificationCardPreview(
            title: state.title,
            subtitle: state.subtitle,
            primaryActionLabel: state.primaryActionLabel,
            secondaryActionLabel: state.secondaryActionLabel,
            platform: .slack,
            titleColorHex: state.isFinal ? TranscriberTheme.warningTextHex : TranscriberTheme.textPrimaryHex,
            progressColorHex: state.isFinal ? TranscriberTheme.warningTextHex : TranscriberTheme.infoHex,
            progressFraction: MeetingNotificationController.countdownProgressFraction(remaining: remaining, total: 10),
            showsCloseButton: false,
            notice: model
        )
    }

    private static func undoPreview() -> MeetingNotificationCardPreview {
        let stopAt = Date(timeIntervalSince1970: 1_800_000_000)
        let notice = MeetingPostStopUndoNotice(stopAt: stopAt, shownAt: stopAt)
        let model = TranscriberCallNoticeLogic.undoModel(remainingSeconds: notice.remainingSeconds(at: stopAt))
        return MeetingNotificationCardPreview(
            title: notice.title,
            subtitle: notice.subtitle,
            primaryActionLabel: notice.actionLabel,
            secondaryActionLabel: nil,
            platform: .slack,
            notice: model
        )
    }

    private static let signalLostPreview: MeetingNotificationCardPreview = {
        let model = TranscriberCallNoticeLogic.advisoryModel()
        return MeetingNotificationCardPreview(
            title: model.title,
            subtitle: model.message,
            primaryActionLabel: model.primaryActionLabel ?? "",
            secondaryActionLabel: nil,
            platform: .slack,
            notice: model
        )
    }()

    private static func naturalSize(_ preview: MeetingNotificationCardPreview) -> NSSize {
        MeetingNotificationController.previewCard(preview).frame.size
    }

    private static func hosted(_ preview: MeetingNotificationCardPreview) -> some View {
        let size = naturalSize(preview)
        return AppKitNoticeHost(preview: preview)
            .frame(width: size.width, height: size.height)
    }

    private static func shot(
        _ name: String,
        _ state: String,
        size: NSSize,
        _ content: @escaping () -> AnyView
    ) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, size: size, view: { _ in
            AnyView(
                ZStack {
                    TranscriberTheme.backgroundBase
                    content()
                }
                .frame(width: size.width, height: size.height)
                .environment(\.transcriberZoomExempt, true)
            )
        })
    }

    static func shots() -> [ScreenshotReferenceRenderTests.Shot] {
        let counting = countdownPreview(remaining: 10)
        let final = countdownPreview(remaining: 1)
        let undo = undoPreview()
        return [
            shot(
                "58-notice-call-end-countdown",
                "Call-end countdown notice while counting: 10 seconds left, Keep recording and Stop now, no close button",
                size: singleSize
            ) {
                AnyView(hosted(counting))
            },
            shot(
                "58b-notice-call-end-countdown-final",
                "Call-end countdown notice in its final seconds: 1 second left, the title and progress bar in warning amber, no close button",
                size: singleSize
            ) {
                AnyView(hosted(final))
            },
            shot(
                "58c-notice-call-end-undo",
                "Post-stop Undo notice: Meeting stopped with Undo, the call source icon and its close button",
                size: singleSize
            ) {
                AnyView(hosted(undo))
            },
            shot(
                "58d-notice-call-end-signal-lost",
                "Both call notices side by side at 880 by 140: the countdown with its timed strip, Keep recording and Stop now and no close control, and the advisory Meeting signal lost notice with Recording continues even if this notice closes., Stop recording on its own row and the close control",
                size: pairSize
            ) {
                AnyView(
                    HStack(alignment: .top, spacing: 16) {
                        hosted(counting)
                        hosted(signalLostPreview)
                    }
                )
            },
        ]
    }
}

private struct AppKitNoticeHost: NSViewRepresentable {
    let preview: MeetingNotificationCardPreview

    func makeNSView(context: Context) -> NSView {
        MeetingNotificationController.previewCard(preview)
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

// MARK: - 6. COMPONENTS
/// The search bar needs a focus binding, so the gallery hosts it in a small stateful view.
private struct GallerySearchBar: View {
    @FocusState private var focused: Bool
    @State private var text = "launch"

    var body: some View {
        TranscriberSearchBar("Search meetings…", text: $text, isFocused: $focused,
                        count: "3 matches", accessibilityIdentifier: "gallery.search") {
            TranscriberScopeChipLabel(title: "All meetings").transcriberScopeChip()
        }
    }
}

@MainActor
private struct GalleryKeyedSegments: View {
    @State private var selection = "Notes"
    var body: some View {
        TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: $selection,
                               accessibilityLabel: "Pane", style: .keyed, title: { $0 },
                               shortcut: { $0 == "Notes" ? TranscriberShortcut(key: .character("1"), .command) : TranscriberShortcut("2", .command) })
    }
}

@MainActor
private struct GalleryUnderlineTabs: View {
    @State private var selection = "Notes"
    var body: some View {
        TranscriberUnderlineTabs(options: ["Notes", "Transcript", "Actions"], selection: $selection,
                            accessibilityLabel: "Meeting tabs", title: { $0 },
                            shortcut: { $0 == "Notes" ? TranscriberShortcut("1", .command) : nil })
    }
}

@MainActor
private struct GalleryToolbarTabs: View {
    @State private var selection = "general"
    var body: some View {
        TranscriberToolbarTabs(tabs: [
            TranscriberToolbarTab(id: "general", title: "General", symbol: "gear"),
            TranscriberToolbarTab(id: "meetings", title: "Meetings", symbol: "waveform", badge: .count(3)),
            TranscriberToolbarTab(id: "dictation", title: "Dictation", symbol: "microphone", badge: .dot(accessibilityLabel: "Update available")),
        ], selection: $selection, accessibilityLabel: "Settings tabs")
    }
}

@MainActor
private struct GallerySteppedSlider: View {
    @State private var selection: String? = "medium"
    @State private var creativity: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TranscriberSteppedSlider(label: "Effort", steps: [
                .init(value: "low", title: "Low"),
                .init(value: "medium", title: "Medium"),
                .init(value: "high", title: "High"),
            ], selection: $selection)
            TranscriberSteppedSlider(label: "Creativity", steps: [
                .init(value: "low", title: "Low"),
                .init(value: "medium", title: "Medium"),
                .init(value: "high", title: "High"),
            ], selection: $creativity, unsetTitle: "Provider default")
        }
    }
}

@MainActor
private struct GalleryPopUpButton: View {
    var body: some View {
        HStack(spacing: 12) {
            TranscriberPopUpButton(itemID: "gallery-popup", label: "Language",
                              choices: [TranscriberAction(id: "en", title: "English", symbol: ""), TranscriberAction(id: "nl", title: "Dutch", symbol: "")],
                              selectedIndex: 0, width: 140, onSelect: { _ in })
            TranscriberPopUpButton(itemID: "gallery-popup-disabled", label: "Disabled",
                              choices: [TranscriberAction(id: "a", title: "Unavailable", symbol: "")], selectedIndex: 0, width: 140,
                              isEnabled: false, onSelect: { _ in })
        }
    }
}

private struct GalleryTile: Identifiable {
    let id: String
    let title: String
}

@MainActor
private struct GalleryTileGrid: View {
    @State private var selection: String? = "b"
    private let items = [GalleryTile(id: "a", title: "Dailies"), GalleryTile(id: "b", title: "Clients"), GalleryTile(id: "c", title: "Team")]
    var body: some View {
        TranscriberTileGrid(items: items, selection: $selection, columns: 3, itemWidth: 120,
                       accessibilityLabel: { $0.title },
                       media: { item, _ in
                           RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                               .fill(TranscriberTheme.listIron)
                               .frame(height: rem(70))
                       },
                       label: { item, _ in Text(item.title).font(TranscriberTheme.callout()) },
                       meta: { _, _ in Text("2 meetings").font(TranscriberTheme.metadata()) },
                       onOpen: { _ in })
    }
}

@MainActor
private struct GalleryDateField: View {
    @State private var date = Date(timeIntervalSince1970: 1_760_000_000)
    var body: some View {
        TranscriberDateField(itemID: "gallery-date", label: "Start date", selection: $date, width: 150,
                        locale: Locale(identifier: "en_150"), now: { Date(timeIntervalSince1970: 1_760_000_000) })
    }
}

@MainActor
private struct GalleryCalendarPanel: View {
    @State private var model = TranscriberDatePickerModel(selection: Date(timeIntervalSince1970: 1_760_000_000),
                                                     locale: Locale(identifier: "en_150"),
                                                     now: { Date(timeIntervalSince1970: 1_760_000_000) })
    var body: some View {
        TranscriberCalendarPanelView(model: model)
            .padding(TranscriberTheme.spacing12)
            .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
    }
}

@MainActor
private struct GallerySidebarOverlay: View {
    var body: some View {
        DashboardSidebarOverlay(isOpen: true, titlebarHeight: 0, protectedWidth: 0, onDismiss: { _ in }) {
            Text("Sidebar overlay").font(TranscriberTheme.body()).foregroundStyle(TranscriberTheme.textPrimary)
                .padding()
        }
        .frame(width: 320, height: 260)
        .background(TranscriberTheme.backgroundBase)
    }
}

@MainActor
enum ComponentCatalog {
    private static let forcedStates: [TranscriberForcedInteractionState] = [.rest, .hover, .pressed, .focused, .disabled, .selected]

    private static func stateName(_ state: TranscriberForcedInteractionState) -> String {
        switch state {
        case .rest: return "rest"
        case .hover: return "hover"
        case .pressed: return "pressed"
        case .focused: return "focused"
        case .disabled: return "disabled"
        case .selected: return "selected"
        }
    }

    private static func forcedRow<Content: View>(_ label: String,
                                                  @ViewBuilder _ content: @escaping () -> Content) -> AnyView {
        AnyView(HStack(spacing: 10) {
            ForEach(forcedStates, id: \.self) { state in
                VStack(alignment: .leading, spacing: 4) {
                    Text(stateName(state))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(TranscriberTheme.textTertiary)
                    content()
                        .environment(\.transcriberForcedInteractionState, state)
                }
            }
        })
    }
    /// One labeled state of a component, the label in a narrow column on the left.
    private struct StateRow<Content: View>: View {
        let label: String
        @ViewBuilder let content: Content

        var body: some View {
            HStack(alignment: .center, spacing: 16) {
                Text(label)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(TranscriberTheme.textTertiary)
                    .frame(width: 150, alignment: .leading)
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private static func gallery(_ name: String, _ state: String, width: CGFloat = 640, _ rows: @escaping (Fixture) -> AnyView) -> ScreenshotReferenceRenderTests.Shot {
        .init(name: name, state: state, fitWidth: width, view: { fixture in
            AnyView(
                rows(fixture)
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(TranscriberTheme.backgroundBase)
            )
        })
    }

    private static func row(_ label: String, @ViewBuilder _ content: () -> some View) -> some View {
        StateRow(label: label, content: content)
    }

    /// One labeled footer sample, drawn full width under its label.
    private static func footerSample<Footer: View>(_ label: String, @ViewBuilder _ footer: () -> Footer) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
            footer()
        }
    }

    /// The Today band at band width with one live card and one upcoming card, including the
    /// capture mode control beside the action row, so a render page shows the row states with a
    /// forced control state the screenshot harness cannot hover.
    private static let todayActionBandWidth: CGFloat = 754

    private static func todayActionBand(forced: TranscriberForcedInteractionState?, isRecordingActive: Bool = true) -> AnyView {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 30))!
        let liveStart = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 15))!
        let upcomingStart = calendar.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 11))!
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let live = MeetingRecord(id: 1, title: "Fixture standup", startTime: formatter.string(from: liveStart),
                                 durationSeconds: 1_800, rawTranscript: "", formattedNotes: "", wordCount: 0,
                                 folderID: nil, calendarEventID: nil, status: .recording)
        let upcoming = UnifiedCalendarEvent(id: "fixture-event", title: "Fixture review", startDate: upcomingStart,
                                            endDate: upcomingStart.addingTimeInterval(1_800), isAllDay: false,
                                            source: .eventKit,
                                            meetingURL: URL(string: "https://meet.example.com/fixture"))
        let overview = TodayOverviewLogic.overview(meetings: [live], upcoming: [upcoming], now: now, calendar: calendar)
        let band = TodayOverviewBand(
            overview: overview,
            now: now,
            selection: nil,
            isRecordingActive: isRecordingActive,
            columns: TodayOverviewBand.columns(forWidth: todayActionBandWidth),
            rowAction: { (card: TodayCard) -> TodayCardRowAction? in
                TodayCardActionLogic.resolve(kind: card.kind, hasMeetingURL: card.event?.meetingURL != nil,
                                             joinDefault: .joinAndRecord, isRecordingBusy: true)
            },
            captureMode: { card in
                switch card.kind {
                case .live: return TodayCardCaptureMode(mode: .inPerson)
                case .upcoming: return TodayCardCaptureMode(mode: .call)
                case .recorded: return nil
                }
            },
            onSetCaptureMode: { _, _ in },
            onSelect: { _ in },
            onActivate: { _ in },
            onRunRowAction: { _, _ in },
            onToggleFinished: {}
        )
        guard let forced else { return AnyView(band) }
        return AnyView(band.environment(\.transcriberForcedInteractionState, forced))
    }

    /// A snapshot of the real stop warning alert built by the controller, captured through
    /// AppKit's own alert view so the render page shows the shipped copy and button order.
    private static func stopWarningPreview(meetingTitle: String = "Fixture standup") -> AnyView {
        alertPreview(TranscriberController.stopRecordingAlert(for: StopRecordingWarning(meetingTitle: meetingTitle)))
    }

    /// A snapshot of a real alert, captured through AppKit's own alert view.
    private static func alertPreview(_ alert: NSAlert) -> AnyView {
        let window = alert.window
        window.appearance = NSAppearance(named: .darkAqua)
        alert.layout()
        window.layoutIfNeeded()
        guard let content = window.contentView else { return AnyView(EmptyView()) }
        content.appearance = NSAppearance(named: .darkAqua)
        content.layoutSubtreeIfNeeded()
        guard let bitmap = content.bitmapImageRepForCachingDisplay(in: content.bounds) else {
            return AnyView(EmptyView())
        }
        content.cacheDisplay(in: content.bounds, to: bitmap)
        bitmap.size = content.bounds.size
        let image = NSImage(size: content.bounds.size)
        image.addRepresentation(bitmap)
        return AnyView(Image(nsImage: image).interpolation(.high))
    }

    static func shots() -> [ScreenshotReferenceRenderTests.Shot] {
        let kinds: [(TranscriberButtonStyle.Kind, String)] = [
            (.primary, "primary"), (.secondary, "secondary"), (.raised, "raised"), (.tinted, "tinted"),
            (.recording, "recording"), (.destructive, "destructive"),
            (.destructiveTinted, "destructiveTinted"), (.quiet, "quiet"),
        ]
        return [
            gallery("buttons", "Every button kind at rest and disabled, the size ladder, and the rest, hover, pressed, focused, disabled and selected states on primary and secondary buttons") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    ForEach(kinds, id: \.1) { kind in
                        row(kind.1) {
                            HStack(spacing: 12) {
                                Button {} label: { Text("Save changes").padding(.horizontal, 12).frame(minHeight: 28) }
                                    .buttonStyle(.transcriber(kind.0))
                                Button {} label: { Text("Disabled").padding(.horizontal, 12).frame(minHeight: 28) }
                                    .buttonStyle(.transcriber(kind.0))
                                    .disabled(true)
                                Button {} label: { Image(systemName: "plus").frame(width: 28, height: 28) }
                                    .buttonStyle(.transcriber(kind.0, shape: .circle))
                            }
                        }
                    }
                    row("sizes") {
                        HStack(spacing: 8) {
                            Button {} label: { Text("Compact").padding(.horizontal, 8) }.buttonStyle(.transcriber(.primary, size: .compact))
                            Button {} label: { Text("Regular").padding(.horizontal, 12) }.buttonStyle(.transcriber(.primary, size: .regular))
                            Button {} label: { Text("Large").padding(.horizontal, 16) }.buttonStyle(.transcriber(.primary, size: .large))
                        }
                    }
                    row("states, primary") { forcedRow("primary") {
                        Button {} label: { Text("Primary").padding(.horizontal, 12).frame(minHeight: 28) }.buttonStyle(.transcriber(.primary))
                    } }
                    row("states, secondary") { forcedRow("secondary") {
                        Button {} label: { Text("Secondary").padding(.horizontal, 12).frame(minHeight: 28) }.buttonStyle(.transcriber(.secondary))
                    } }
                })
            },
            gallery("button-shapes", "Button shapes: rounded, capsule, circle") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("rounded") { Button {} label: { Text("Rounded").padding(.horizontal, 12).frame(minHeight: 28) }.buttonStyle(.transcriber(.secondary)) }
                    row("capsule") { Button {} label: { Text("Capsule").padding(.horizontal, 12).frame(minHeight: 28) }.buttonStyle(.transcriber(.secondary, shape: .capsule)) }
                    row("circle") { Button {} label: { Image(systemName: "mic.fill").frame(width: 32, height: 32) }.buttonStyle(.transcriber(.primary, shape: .circle)) }
                    row("row, flat") { Button {} label: { Text("Full-width row").frame(maxWidth: .infinity, alignment: .leading).padding(8) }.buttonStyle(.transcriber(.quiet, compresses: false)) }
                })
            },
            gallery("text-button", "Text-only action: caption, body and disabled, plus rest, hover, pressed, focused, disabled and selected states") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("caption") { TranscriberTextButton("Check again") {} }
                    row("body") { TranscriberTextButton("Manage key", font: TranscriberTheme.body(), color: TranscriberTheme.accentText) {} }
                    row("disabled") { TranscriberTextButton("Sign out") {}.disabled(true) }
                    row("states") { forcedRow("text") { TranscriberTextButton("Check again") {} } }
                })
            },
            gallery("field", "Text field: placeholder, value, focused, invalid, with a symbol, trailing aligned and the 36 point onboarding setup field") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("placeholder") { TextField("", text: .constant("")).textFieldStyle(.plain).transcriberField("Search meetings", value: "", isFocused: false) }
                    row("value") { TextField("", text: .constant("Quillet")).textFieldStyle(.plain).transcriberField("Word", value: "Quillet", isFocused: false) }
                    row("focused") { TextField("", text: .constant("Quillet")).textFieldStyle(.plain).transcriberField("Word", value: "Quillet", isFocused: true) }
                    row("invalid") { TextField("", text: .constant("0.3x")).textFieldStyle(.plain).transcriberField("Threshold", value: "0.3x", isFocused: false, isInvalid: true) }
                    row("leading symbol") { TextField("", text: .constant("")).textFieldStyle(.plain).transcriberField("Search", value: "", isFocused: false, leadingSymbol: "magnifyingglass") }
                    row("trailing aligned") { TextField("", text: .constant("250")).textFieldStyle(.plain).transcriberField(nil, value: "250", isFocused: false, trailingAligned: true, accessibilityLabel: "Delay").frame(width: 80) }
                    row("setup field") { TextField("", text: .constant("Avery")).textFieldStyle(.plain).transcriberField("Enter your name", value: "Avery", isFocused: false, leadingSymbol: "person", font: TranscriberTheme.bodyMedium(), accessibilityLabel: "Your name", leadingSymbolSize: TranscriberFieldStyle.SetupMetrics.leadingSymbolSize, leadingSymbolInk: TranscriberTheme.textSecondary, contentSpacing: TranscriberFieldStyle.SetupMetrics.contentSpacing, minHeight: TranscriberFieldStyle.SetupMetrics.fieldHeight, horizontalPadding: TranscriberFieldStyle.SetupMetrics.horizontalPadding).frame(width: 340) }
                })
            },
            gallery("switch", "Switches: on, off, disabled on and off, small, compact on and off, and rest, hover, pressed, focused, disabled and selected states") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("on") { Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch) }
                    row("off") { Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberSwitch) }
                    row("disabled on") { Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch).disabled(true) }
                    row("disabled off") { Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberSwitch).disabled(true) }
                    row("small") { Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch).controlSize(.small) }
                    row("compact on") { Toggle("Compact", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberCompactSwitch) }
                    row("compact off") { Toggle("Compact", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberCompactSwitch) }
                    row("states") { forcedRow("switch") { Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch) } }
                })
            },
            gallery("segmented-switch", "Segmented control: regular, compact, setup, with symbols, tinted, disabled, keyed") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("regular") { TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: .constant("Notes"), accessibilityLabel: "View", title: { $0 }) }
                    row("compact") { TranscriberSegmentedControl(options: ["Day", "Week", "Month"], selection: .constant("Week"), accessibilityLabel: "Range", size: .compact, title: { $0 }) }
                    row("setup") { TranscriberSegmentedControl(options: [OnboardingMeetingStartChoice.askMe, .manual], selection: .constant(.askMe), accessibilityLabel: "When a call starts", size: .setup, title: { $0.label }) }
                    row("symbols") { TranscriberSegmentedControl(options: ["chat", "terminal"], selection: .constant("chat"), accessibilityLabel: "Face", title: { $0.capitalized }, symbol: { $0 == "chat" ? "bubble.left" : "terminal" }) }
                    row("tinted selection") { TranscriberSegmentedControl(options: ["Notes", "Live"], selection: .constant("Live"), accessibilityLabel: "Pane", selectedKind: .tinted, title: { $0 }) }
                    row("provider default unset") { TranscriberSegmentedControl(options: ["Provider default", "Custom"], selection: .constant("Provider default"), accessibilityLabel: "Creativity", title: { $0 }, unset: { $0 == "Provider default" }) }
                    row("disabled") { TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: .constant("Notes"), accessibilityLabel: "View", title: { $0 }).disabled(true) }
                    row("keyed") { TranscriberSegmentedControl(options: ["Notes", "Transcript"], selection: .constant("Notes"), accessibilityLabel: "Document", style: .keyed, title: { $0 }) }
                })
            },
            gallery("badge", "Badges in every tone, with a symbol and monospaced") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("neutral") { TranscriberBadge(text: "Imported") }
                    row("accent") { TranscriberBadge(text: "Default", tone: .accent) }
                    row("success") { TranscriberBadge(text: "Downloaded", tone: .success) }
                    row("warning") { TranscriberBadge(text: "Needs review", tone: .warning) }
                    row("destructive") { TranscriberBadge(text: "Failed", tone: .destructive) }
                    row("symbol") { TranscriberBadge(text: "iPhone", tone: .neutral, symbol: "iphone") }
                    row("monospaced") { TranscriberBadge(text: "MBP-14", monospaced: true) }
                })
            },
            gallery("update-badge", "Update badge capsule: available and ready, static and routed to About", width: 360) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("available") { TranscriberUpdateBadge(state: .available) }
                    row("ready") { TranscriberUpdateBadge(state: .ready) }
                    row("routed") { TranscriberUpdateBadge(state: .available, action: {}) }
                    row("routed ready") { TranscriberUpdateBadge(state: .ready, action: {}) }
                })
            },
            gallery("phosphor-icons", "Phosphor glyphs at the four glyph sizes and three weights, with composed badges") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("sizes") {
                        HStack(spacing: 16) {
                            TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphSmall)
                            TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphMedium)
                            TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge)
                            TranscriberIcon(.waveform, size: TranscriberTheme.glyphDisplay, weight: .display)
                        }
                        .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    row("weights") {
                        HStack(spacing: 16) {
                            TranscriberIcon(.check, size: TranscriberTheme.glyphLarge)
                            TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphLarge, weight: .state)
                            TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphDisplay, weight: .display)
                        }
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    }
                    row("badges") {
                        HStack(spacing: 16) {
                            TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge, badge: .plus)
                            TranscriberIcon(.waveform, size: TranscriberTheme.glyphLarge, badge: .warning)
                            TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphLarge, badge: .gear)
                            TranscriberIcon(.clock, size: TranscriberTheme.glyphLarge, badge: .questionMark)
                            TranscriberIcon(.scan, size: TranscriberTheme.glyphLarge, badge: .text)
                        }
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    }
                })
            },
            gallery("chip", "Filter chips on and off") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("on") { Button {} label: { Text("Clients").padding(.horizontal, 10).frame(minHeight: 26) }.buttonStyle(.transcriber(.tinted, shape: .capsule)).transcriberSelectionOutline(true, radius: 13) }
                    row("off") { Button {} label: { Text("Team").padding(.horizontal, 10).frame(minHeight: 26) }.buttonStyle(.transcriber(.quiet, shape: .capsule)) }
                    row("row of chips") {
                        HStack(spacing: 6) {
                            ForEach(["All", "Clients", "Product", "Team"], id: \.self) { tag in
                                Button {} label: { Text(tag).padding(.horizontal, 10).frame(minHeight: 26) }
                                    .buttonStyle(.transcriber(tag == "Clients" ? .tinted : .quiet, shape: .capsule))
                            }
                        }
                    }
                })
            },
            gallery("new-feature-badges", "New-feature and sync-origin badges") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("new feature") { NewFeatureBadge(feature: .liveDictation) }
                    row("sync origin") { SyncOriginBadge(label: "iPhone") }
                })
            },
            gallery("card", "Card chrome: raised and inset, a tight inset and a people card") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("raised") {
                        TranscriberCard(style: .raised) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Weekly recap").font(TranscriberTheme.headline()).foregroundStyle(TranscriberTheme.textPrimary)
                                Text("Four meetings and twelve dictations this week.").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    row("inset, tight") {
                        TranscriberCard(style: .inset, inset: TranscriberTheme.spacing8) {
                            Text("Storage used: 1.2 GB").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    row("people card") {
                        PeopleCard {
                            HStack(spacing: 10) {
                                PeopleMonogram(name: SampleLibrary.people[0])
                                Text(SampleLibrary.people[0]).font(TranscriberTheme.body()).foregroundStyle(TranscriberTheme.textPrimary)
                            }
                        }
                    }
                })
            },
            gallery("empty-state", "Empty state with and without an action", width: 560) { _ in
                AnyView(VStack(spacing: 24) {
                    TranscriberEmptyState(symbol: "waveform", title: "No meetings yet", detail: "Start a recording from the menu bar or join a call.") {
                        Button {} label: { Text("Start recording").padding(.horizontal, 12).frame(minHeight: 28) }.buttonStyle(.transcriber(.primary))
                    }
                    TranscriberEmptyState(symbol: "book.closed", title: "No words in the dictionary", detail: "Add names and terms the transcriber should spell your way.") { EmptyView() }
                })
            },
            gallery("creation-actions", "Creation actions: a primary New meeting carrying its Command-N key cap beside the secondary Import audio, and the pair with New meeting disabled", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: 16) {
                    row("rest") {
                        TranscriberCreationActions(onNewMeeting: {}, onImportAudio: {})
                    }
                    row("new meeting disabled") {
                        TranscriberCreationActions(isNewMeetingDisabled: true, onNewMeeting: {}, onImportAudio: {})
                    }
                })
            },
            gallery("page-header", "Page title and page header with a subtitle and actions", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 20) {
                    PageTitle("Dictations")
                    PageHeader("People", subtitle: "Voices Skilled Transcriber recognizes in your meetings") {
                        Button {} label: { Text("Add person").padding(.horizontal, 12).frame(minHeight: 28) }.buttonStyle(.transcriber(.secondary))
                    }
                })
            },
            gallery("settings-rows", "Settings heading, rows with a switch and a menu, and notes in three tones", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 12) {
                    SettingsSectionHeading(title: "Recording")
                    SettingsRow(label: "Save recordings", description: "Keep the audio of each meeting next to its notes.") {
                        Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch)
                    }
                    SettingsRow(label: "Summary language", description: nil) {
                        Picker("", selection: .constant("English")) { Text("English").tag("English") }.labelsHidden()
                    }
                    SettingsRow(label: "Live dictation", description: "Type as you speak.", newFeature: .liveDictation) {
                        Toggle("", isOn: .constant(false)).labelsHidden().toggleStyle(.transcriberSwitch)
                    }
                    SettingsNote("Recordings stay on this Mac.")
                    SettingsNote("The microphone is in use by another app.", tone: .warning)
                    SettingsNote("The model could not be loaded.", tone: .error)
                })
            },
            gallery("meeting-row", "Meeting rows, unselected, selected and with a saved recording, plus rest, hover, pressed, focused, disabled and selected states", width: 760) { fixture in
                let saved = fixture.meeting(fixture.playerMeetingID)
                let rows = Array(fixture.appState.meetingRows.prefix(2)) + (saved.map { [$0] } ?? [])
                return AnyView(VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, record in
                        row(["unselected", "selected", "saved recording"][min(index, 2)]) {
                            TranscriberListRow(
                                icon: MeetingsListLogic.icon(for: record),
                                title: record.title,
                                accessories: MeetingsListLogic.accessories(for: record, folderName: index == 1 ? SampleLibrary.clientFolderName : nil),
                                isSelected: index == 1,
                                onSelect: {},
                                onActivate: {}
                            )
                        }
                    }
                    if let first = rows.first {
                        row("states") { forcedRow("row") {
                            TranscriberListRow(icon: MeetingsListLogic.icon(for: first), title: first.title,
                                          accessories: MeetingsListLogic.accessories(for: first, folderName: nil), isSelected: false,
                                          onSelect: {}, onActivate: {})
                        } }
                    }
                })
            },
            gallery("action-bar", "The action bar as a page header, with its rule and as a raised footer, with and without a toast, with a notice, the detail glyph, the editing Escape hint and dropped secondary action, the key caps, the 71 point setup footer and rest, hover, pressed, focused, disabled and selected states", width: 900) { fixture in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("setup") {
                        TranscriberActionBar(title: "Access", style: .setup, setupLeadingLabel: "Back", onSetupLeading: {}, setupQuietLabel: "Set up later", onSetupQuiet: {}, setupPrimaryLabel: "Continue", onSetupPrimary: {}).frame(width: 604)
                    }
                    row("setup disabled") {
                        TranscriberActionBar(title: "Welcome", style: .setup, setupPrimaryLabel: "Continue", setupPrimaryEnabled: false, onSetupPrimary: {}).frame(width: 604)
                    }
                    row("count") {
                        TranscriberActionBar(title: "Meetings", detail: "8 meetings", primaryLabel: "Open meeting", onAsk: {}, onActions: {}).frame(width: 700)
                    }
                    row("detail glyph") {
                        TranscriberActionBar(title: "Insights", detail: "All stats stay on this Mac.", detailSymbol: .lockSimple,
                                        secondaryLabel: "Copy summary", secondaryShortcut: TranscriberShortcut("c", .command), onSecondary: {},
                                        onAsk: {}, onActions: {}).frame(width: 700)
                    }
                    row("editing") {
                        TranscriberActionBar(title: "Dictionary", detail: "Editing fenkaru · Write as", secondaryLabel: "Add word",
                                        onSecondary: {}, primaryLabel: "Save", onPrimary: {}, primaryEscapeHint: true,
                                        dropsSecondaryWhenTight: true, onActions: {}).frame(width: 700)
                    }
                    row("toast") {
                        TranscriberActionBar(title: "Meetings", toast: "Moved to \(SampleLibrary.clientFolderName)", primaryLabel: "Join & transcribe", onAsk: {}, onActions: {}).frame(width: 700)
                    }
                    row("notice") {
                        TranscriberActionBar(title: "Dictations",
                                        notice: AnyView(ActivityNotice.formatting.noticeView(appState: fixture.appState,
                                                                                             controller: fixture.controller)),
                                        primaryLabel: "Copy", onAsk: {}, onActions: {}).frame(width: 700)
                    }
                    row("key caps") {
                        HStack(spacing: 12) {
                            ForEach(MeetingsBottomEdge.listShortcuts + [MeetingsBottomEdge.stopShortcut, .returnKey, ActivityShortcuts.paste, ActivityShortcuts.details], id: \.self) {
                                TranscriberShortcutHint(shortcut: $0)
                            }
                        }
                    }
                    row("header with rule") {
                        TranscriberActionBar(title: "Templates", detail: "2 custom, 6 starters", primaryLabel: "Edit template",
                                        onActions: {}, placement: .headerWithRule).frame(width: 700)
                    }
                    row("footer") {
                        TranscriberActionBar(title: "Search", detail: "12 results", primaryLabel: "Open", onActions: {}, placement: .footer).frame(width: 700)
                    }
                    row("states") { forcedRow("bar") {
                        TranscriberActionBar(title: "Meetings", detail: "8 meetings", primaryLabel: "Open meeting", onAsk: {}, onActions: {})
                    } }
                })
            },
            gallery("action-panel", "The action panel: sections, icons, shortcuts and a destructive action", width: 400) { _ in
                AnyView(TranscriberActionPanel(
                    sections: [
                        TranscriberActionSection(id: "meeting", title: "Meeting", actions: [
                            TranscriberAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square", shortcut: .returnKey),
                            TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil", shortcut: MeetingsBottomEdge.renameShortcut),
                            TranscriberAction(id: "move", title: "Move to folder…", symbol: "folder", shortcut: MeetingsBottomEdge.moveShortcut),
                            TranscriberAction(id: "delete", title: "Delete meeting…", symbol: "trash", shortcut: MeetingsBottomEdge.deleteShortcut, role: .destructive),
                        ]),
                        TranscriberActionSection(id: "screen", title: "Meetings", actions: [
                            TranscriberAction(id: "new", title: "New meeting", symbol: "person.wave.2", shortcut: MeetingsBottomEdge.newMeetingShortcut),
                            TranscriberAction(id: "import", title: "Import audio file…", symbol: "square.and.arrow.down", isEnabled: false),
                        ]),
                    ],
                    selectedID: "open",
                    query: .constant(""),
                    onRun: { _ in }
                ))
            },
            gallery("dictation-row", "Dictation rows of one line, unselected, selected and with an app", width: 760) { fixture in
                let entries = Array(fixture.appState.dictationRows.prefix(3)).map(TimelineEntry.dictation)
                return AnyView(VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                        row(["unselected", "selected", "third"][min(index, 2)]) {
                            ActivityRowView(
                                row: ActivityListLogic.row(for: entry, showsKind: false),
                                entry: entry,
                                isSelected: index == 1,
                                isExpanded: false,
                                controller: fixture.controller,
                                onSelect: {},
                                onActivate: {}
                            )
                        }
                    }
                })
            },
            gallery("sidebar", "Sidebar with Meetings selected and its folder open", width: 300) { fixture in
                fixture.show(.meetings)
                return AnyView(SidebarView(appState: fixture.appState, controller: fixture.controller).frame(height: 720))
            },
            gallery("player", "Recording player with a synthetic recording", width: 760) { fixture in
                AnyView(MeetingRecordingPlayerView(recordingPath: fixture.recordingPath))
            },
            gallery("transcript-bubbles", "Finished transcript turns in the speaker gutter: time link, fixed speaker column, message text, the active playing row, a cited row, a shared search highlight match and a line with no time", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberTranscriptTurn(time: "07:38", speaker: "Avery Quinn",
                                         text: "What happens if someone needs to get a file out halfway through the migration?")
                    TranscriberTranscriptTurn(time: "08:24", speaker: "Jordan Vale",
                                         text: "Let's keep the old exporter available until the migration is done.",
                                         highlightTerms: ["exporter"], isActive: true)
                    TranscriberTranscriptTurn(time: "08:41", speaker: "Avery Quinn",
                                         text: "Okay. I'll put both paths in the release note.", isCited: true)
                    TranscriberTranscriptTurn(time: nil, speaker: "Unknown speaker",
                                         text: "A line with no time keeps plain time.")
                })
            },
            gallery("live-transcript-bubbles", "Live transcript lines: final and in progress", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: 8) {
                    LiveTranscriptBubble(speaker: "You", timestamp: "00:04", lines: ["Let us start with the launch checklist."], isUser: true, isPartial: false)
                    LiveTranscriptBubble(speaker: "Others", timestamp: "00:11", lines: ["The store page copy is final."], isUser: false, isPartial: false)
                    LiveTranscriptBubble(speaker: "Others", timestamp: nil, lines: ["And the release note goes out"], isUser: false, isPartial: true)
                })
            },
            gallery("recording-controls", "Pause and resume, stop", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("recording") { RecordingPauseButton(isPaused: false) {} }
                    row("paused") { RecordingPauseButton(isPaused: true) {} }
                    row("stop") { Button {} label: { RecordingControlLabel(title: "Stop", systemImage: "stop.fill") }.buttonStyle(.transcriber(.recording)) }
                })
            },
            gallery("capture-mode-control", "Capture mode control: Live meeting and In person, mini on a Today card and compact in a header, disabled during a switch, and the floating live transcript header with it", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("mini, live meeting") { MeetingCaptureModeSwitch(mode: .call, size: .mini) { _ in } }
                    row("mini, in person") { MeetingCaptureModeSwitch(mode: .inPerson, size: .mini) { _ in } }
                    row("compact, live meeting") { MeetingCaptureModeSwitch(mode: .call) { _ in } }
                    row("compact, in person") { MeetingCaptureModeSwitch(mode: .inPerson) { _ in } }
                    row("switching") { MeetingCaptureModeSwitch(mode: .inPerson) { _ in }.disabled(true) }
                    row("floating, live") { Fixture.floatingPanel(mode: .call) }
                    row("floating, refused") { Fixture.floatingPanel(mode: .inPerson, notice: "Couldn't switch to Live meeting") }
                })
            },
            gallery("preparation-banner", "Meeting preparation notice", width: 760) { _ in
                AnyView(TranscriberNotice(style: .progress, presentation: .banner,
                                     title: "Preparing transcription",
                                     message: "Loading the transcription model",
                                     actionTitle: "Cancel", action: {}, dismissHelp: "Cancel meeting preparation"))
            },
            gallery("people-parts", "Monograms, action label, the Voice cell playing, at rest and without a sample, the source badges and error lines", width: 640) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("monograms") {
                        HStack(spacing: 8) {
                            ForEach(SampleLibrary.people, id: \.self) { PeopleMonogram(name: $0) }
                            PeopleMonogram(name: SampleLibrary.people[0], size: PeopleMonogram.headerSize)
                        }
                    }
                    row("action label") { Button {} label: { PeopleActionLabel("Name voice") }.buttonStyle(.transcriber(.secondary)) }
                    row("voice cell") {
                        HStack(spacing: 16) {
                            PeopleVoiceCell(samples: 3, isPlaying: false, label: SampleLibrary.people[0]) {}
                            PeopleVoiceCell(samples: 1, isPlaying: true, label: SampleLibrary.people[1]) {}
                            PeopleVoiceCell(samples: 0, isPlaying: false, label: SampleLibrary.people[2]) {}
                        }
                    }
                    row("source badges") {
                        HStack { ForEach(MeetingPersonSource.allCases, id: \.self) { TranscriberBadge(text: PeopleTable.sourceLabel($0), neutralInk: TranscriberTheme.textSecondary) } }
                    }
                    row("error line") { PeopleErrorLine(message: "The voice could not be saved.") }
                    row("error notice") { TranscriberNotice(style: .failure, message: "People could not be loaded.") }
                })
            },
            gallery("dictionary-parts", "Dictionary selection toggle, tags cell with its overflow count and plus, and the filter empty state", width: 640) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("selection on") { DictionarySelectionToggle(isOn: true, label: "Select Quillet") {} }
                    row("selection off") { DictionarySelectionToggle(isOn: false, label: "Select Telodo") {} }
                    row("tags") { DictionaryTagsCell(tags: ["Product", "Clients", "Team", "Models"], showsAdd: true, onOpen: {}).frame(width: 260) }
                    row("no tags") { DictionaryTagsCell(tags: [], showsAdd: true, onOpen: {}).frame(width: 260) }
                    row("filter empty") { DictionaryFilterEmptyState(onClear: {}) }
                })
            },
            gallery("inline-table-parts", "Editable table parts: the sortable header with its active column arrow, the three cell states, the sort chip, the value meter, the pinned and plain group lines, the disclosure triangle, a folded-out child row with its indent guide and the show-more child row", width: 640) { _ in
                let columns: [TranscriberTableColumn<DictionarySortKey>] = DictionaryTable.columns
                let layout = TranscriberInlineTableLayout.layout(columns, tableWidth: 600)
                return AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("header, A to Z") {
                        TranscriberTableHeader(layout: layout, activeKey: .word, ascending: true) { _ in }.frame(width: 600)
                    }
                    row("header, High to low") {
                        TranscriberTableHeader(layout: layout, activeKey: .threshold, ascending: false) { _ in }.frame(width: 600)
                    }
                    row("cell at rest") { Text("Brennix Labs").font(TranscriberTheme.font(size: 13)).transcriberInlineCell(.rest).frame(width: 180, alignment: .leading) }
                    row("cell, row hovered") { Text("Brennix Labs").font(TranscriberTheme.font(size: 13)).transcriberInlineCell(.hover).frame(width: 180, alignment: .leading) }
                    row("cell, focused") { Text("Brennix Labs").font(TranscriberTheme.font(size: 13)).transcriberInlineCell(.focus).frame(width: 180, alignment: .leading) }
                    row("sort chip") {
                        TranscriberTableSortChip(columns: columns, activeKey: .word, ascending: true) { _, _ in }
                    }
                    row("meter, 85 percent") { TranscriberInlineMeter(progress: DictionaryTable.meterProgress(0.85)) }
                    row("pinned group") { TranscriberTableGroupHeader(title: "Needs a name", count: 2, needsAction: true, note: "Name voices in meetings").frame(width: 420) }
                    row("group") { TranscriberTableGroupHeader(title: "Voices", count: 6).frame(width: 420) }
                    row("disclosure, folded and open") {
                        HStack { TranscriberTableDisclosure(isExpanded: false, label: "meetings") {}; TranscriberTableDisclosure(isExpanded: true, label: "meetings") {} }
                    }
                    row("child row") { TranscriberTableChildRow(title: SampleLibrary.meetingTitles[1], detail: "11 Dec", indent: 24, guideOffset: 8) {}.frame(width: 420) }
                    row("show more") { TranscriberTableChildRow(title: "Show 20 more", indent: 24, guideOffset: 8, style: .showMore) {}.frame(width: 420) }
                })
            },
            gallery("form-parts", "Guided form parts: the section header with its tag, caption and help line, the info and suggestion callouts with actions, the two insert tag groups, the popover title, the Menu panel trigger and the text area at rest, focused and invalid", width: 720) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("section header") {
                        TranscriberFormSectionHeader("Instructions", caption: "What the model should write and how",
                                                help: "Sent with every summary. Write the sections you want.").frame(width: 460)
                    }
                    row("section header, tag") {
                        TranscriberFormSectionHeader("Output layout", tag: "Optional", help: "The exact headings and order of the notes.").frame(width: 460)
                    }
                    row("callout, info") {
                        TranscriberCallout(TranscriberCallout.lead("Starters are read-only.", "Duplicate one to change it.")).frame(width: 460)
                    }
                    row("callout, suggestion") {
                        TranscriberCallout(Text("Your instructions contain 3 headings."), tone: .suggestion) {
                            HStack(spacing: 8) {
                                Button {} label: { Text("Create layout").font(TranscriberTheme.font(size: 12, weight: .medium)).padding(.horizontal, 10).frame(minHeight: 28) }
                                    .buttonStyle(.transcriber(.secondary))
                                Button {} label: { Text("Keep instructions only").font(TranscriberTheme.font(size: 12)).padding(.horizontal, 10).frame(minHeight: 28) }
                                    .buttonStyle(.transcriber(.quiet))
                            }
                        }
                        .frame(width: 460)
                    }
                    row("tag group, app") {
                        TranscriberTagGroup(title: "Filled by the app", tags: MeetingTemplatePlaceholder.appFilled.map {
                            TranscriberTagGroup.Tag(id: $0.rawValue, label: $0.token)
                        }) { _ in }
                    }
                    row("tag group, model") {
                        TranscriberTagGroup(title: "Written by the model", tags: MeetingTemplatePlaceholder.modelFilled.map {
                            TranscriberTagGroup.Tag(id: $0.rawValue, label: $0.token, symbol: "sparkle")
                        }) { _ in }
                    }
                    row("popover title") { TranscriberPopoverTitle(title: "Icon", detail: "Checklist").frame(width: 260) }
                    row("menu button") {
                        TranscriberMenuButton(itemID: "gallery-menu-button", title: "Start from a starter", sections: [])
                    }
                    row("text area") {
                        Text("## Summary\n{{summary}}").font(TranscriberTheme.font(size: 12, design: .monospaced))
                            .frame(width: 440, alignment: .leading).padding(12).transcriberTextArea()
                    }
                    row("text area, focused") {
                        Text("## Summary\n{{summary}}").font(TranscriberTheme.font(size: 12, design: .monospaced))
                            .frame(width: 440, alignment: .leading).padding(12).transcriberTextArea(isFocused: true)
                    }
                    row("text area, invalid") {
                        Text("## Owner\n{{owner}}").font(TranscriberTheme.font(size: 12, design: .monospaced))
                            .frame(width: 440, alignment: .leading).padding(12).transcriberTextArea(isInvalid: true)
                    }
                })
            },
            gallery("small-parts", "Sidebar toggle, waveform mark and app icon", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("sidebar expanded") { SidebarToggleButton(isCollapsed: false) {} }
                    row("sidebar collapsed") { SidebarToggleButton(isCollapsed: true) {} }
                    row("waveform mark") { MWaveformIcon().frame(width: 24, height: 16).foregroundStyle(TranscriberTheme.textPrimary) }
                    row("app icon") { TargetApplicationIconView(appName: "Notes", bundleIdentifier: "com.example.notes") }
                })
            },
            gallery("folder-tile", "Folder tile specimens: the timeline tile at small, medium and large in rest, hover and selected states, an empty folder with its dashed plate and Empty word, and Unfiled with its dashed edge", width: 760) { _ in
                let end = Date(timeIntervalSince1970: 1_797_000_000)
                let window = DateInterval(start: end.addingTimeInterval(-56 * 86_400), end: end)
                func summary(_ name: String, id: Int64?, count: Int, empty: Bool = false) -> FolderSummary {
                    let offsets: [Double] = [2, 5, 7, 10, 14, 18, 21, 25, 29, 34, 39, 43, 47, 50, 54]
                    let minutes: [Double] = [20, 45, 30, 55, 25, 40, 20, 35, 50, 30, 45, 25, 55, 20, 40]
                    let spans = empty ? [] : offsets.enumerated().map { index, days in
                        FolderMeetingSpan(start: end.addingTimeInterval(-days * 86_400), duration: minutes[index % minutes.count] * 60)
                    }
                    let newest = empty ? nil : FolderLatestMeeting(id: 1, title: "Roadmap review", date: end.addingTimeInterval(-2 * 86_400), duration: 55 * 60)
                    return FolderSummary(id: id, name: name, directCount: count, count: count, subfolderCount: 0,
                                         newestDate: newest?.date, totalDuration: Double(count) * 1_800,
                                         people: empty ? [] : Array(SampleLibrary.people.prefix(2)), newestMeetings: newest.map { [$0] } ?? [],
                                         recentMeetings: spans, timelineWindow: window)
                }
                let launch = summary("Launch planning", id: 1, count: 38)
                let archive = summary("Archive", id: 2, count: 0, empty: true)
                let unfiled = summary("Unfiled", id: nil, count: 10)
                return AnyView(VStack(alignment: .leading, spacing: 12) {
                    row("small, rest, hover, selected") {
                        HStack(spacing: 12) {
                            FolderTile(summary: launch, width: 48, state: .rest)
                            FolderTile(summary: launch, width: 48, state: .hover)
                            FolderTile(summary: launch, width: 48, state: .selected)
                        }
                    }
                    row("medium, rest, hover, selected") {
                        HStack(spacing: 12) {
                            FolderTile(summary: launch, width: 96, state: .rest)
                            FolderTile(summary: launch, width: 96, state: .hover)
                            FolderTile(summary: launch, width: 96, state: .selected)
                            FolderTile(summary: archive, width: 96, state: .rest)
                            FolderTile(summary: unfiled, width: 96, state: .rest)
                        }
                    }
                    row("large, rest, selected") {
                        HStack(spacing: 12) {
                            FolderTile(summary: launch, width: 144, state: .rest)
                            FolderTile(summary: launch, width: 144, state: .selected)
                        }
                    }
                    row("label and info") {
                        VStack(spacing: 6) {
                            FolderTileLabel(text: "Launch planning", state: .rest)
                            FolderTileLabel(text: "Launch planning", state: .selected)
                            FolderTileMeta(text: "38 meetings")
                            FolderTileMeta(text: "Empty")
                        }
                    }
                })
            },
            gallery("folder-browser-parts", "Folder browser parts: the sort chip for a descending date and an ascending name, the icon-size slider at its three steps and the one-row header path bar with back, forward, the meta figure and the icon-size slider", width: 900) { _ in
                let root = FolderBrowserCrumb(kind: .root, title: "Meetings", symbol: "person.wave.2", isLocation: true, hasMenu: true)
                let clients = FolderBrowserCrumb(kind: .folder(4), title: "Clients", symbol: "folder", isLocation: true, hasMenu: true)
                let halvik = FolderBrowserCrumb(kind: .folder(5), title: "Halvik", symbol: "folder", isLocation: false, hasMenu: false)
                return AnyView(VStack(alignment: .leading, spacing: 12) {
                    row("sort chip, descending") { TranscriberSortChip(itemID: "gallery-sort-chip", title: "Last meeting", ascending: false, sections: []) }
                    row("sort chip, ascending") { TranscriberSortChip(itemID: "gallery-sort-chip-asc", title: "Name", ascending: true, sections: []) }
                    row("slider, medium") { TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.medium), label: "Icon size", valueLabel: { $0.label }) }
                    row("header path bar with slider") {
                        TranscriberPathBar(crumbs: [root, clients, halvik], meta: "5 meetings · 2h 10m",
                                      history: FolderBrowserHistory(location: .folder(4), back: [.all], forward: []),
                                      onBack: {}, onForward: {}, menuSections: { _ in [] }) {
                            TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.medium), label: "Icon size",
                                         valueLabel: { $0.label }, trackWidth: FolderIconSize.medium.width)
                        }.frame(width: 680)
                    }
                })
            },
            gallery("today-card-action-rows-rest", "Today card action rows at rest at band width: live Stop row and upcoming Join only row with the capture mode control, and the disabled Stop row", width: 960) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("live and upcoming") { todayActionBand(forced: .rest) }
                    row("stop disabled") { todayActionBand(forced: .rest, isRecordingActive: false) }
                })
            },
            gallery("today-card-action-rows-hover", "Today card action rows forced to hover: 6 percent fill on the live Stop row and the upcoming Join only row", width: 960) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("hover") { todayActionBand(forced: .hover) }
                })
            },
            gallery("today-card-action-rows-pressed", "Today card action rows forced to pressed: 11 percent fill and 2 percent compression on the live Stop row and the upcoming Join only row", width: 960) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("pressed") { todayActionBand(forced: .pressed) }
                })
            },
            gallery("today-card-stop-warning", "Stop recording warning sheet: the meeting name and consequence, Cancel as the default button, Stop recording as the destructive action with Command-Delete and a plain Discard instead button", width: 520) { _ in
                AnyView(stopWarningPreview())
            },
            gallery("meeting-discard-sheet", "Stop and discard sheet: the meeting name, nothing is processed, the keep notes box off, Cancel as the default button, Stop and process instead, and Stop and discard last with Command-Delete", width: 520) { _ in
                AnyView(alertPreview(TranscriberController.discardAlert(for: MeetingDiscardSheet(
                    kind: .live, meetingTitle: "Fixture standup", hasWrittenNotes: true)).alert))
            },
            gallery("meeting-discard-sheet-processing", "Discard while processing sheet: processing stops before notes are saved, Cancel as the default button and Discard and stop processing with Command-Delete", width: 520) { _ in
                AnyView(alertPreview(TranscriberController.discardAlert(for: MeetingDiscardSheet(
                    kind: .processing, meetingTitle: "Fixture standup")).alert))
            },
            gallery("icon-button", "Icon buttons: every size and tone, quiet enabled and disabled, plus rest, hover, pressed, focused, disabled and selected") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    ForEach([TranscriberIconButtonStyle.Size.compact, .regular, .large], id: \.self) { size in
                        row("size \(size)") {
                            HStack(spacing: 8) {
                                Button {} label: { TranscriberIcon(.plus, size: size.glyph) }.buttonStyle(.transcriberIcon(size: size))
                                Button {} label: { TranscriberIcon(.pencilSimple, size: size.glyph) }.buttonStyle(.transcriberIcon(size: size, tone: .raised))
                                Button {} label: { TranscriberIcon(.gearSix, size: size.glyph) }.buttonStyle(.transcriberIcon(size: size, tone: .secondary))
                                Button {} label: { TranscriberIcon(.play, size: size.glyph, weight: .state) }.buttonStyle(.transcriberIcon(size: size, tone: .primary, shape: .circle))
                                Button {} label: { TranscriberIcon(.x, size: size.glyph) }.buttonStyle(.transcriberIcon(size: size)).disabled(true)
                            }
                        }
                    }
                    row("states") { forcedRow("icon") { Button {} label: { TranscriberIcon(.plus, size: TranscriberTheme.glyphMedium) }.buttonStyle(.transcriberIcon()) } }
                })
            },
            gallery("icon-label", "Icon labels at the three control sizes") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    ForEach([TranscriberIconButtonStyle.Size.compact, .regular, .large], id: \.self) { size in
                        row("size \(size)") {
                            Label { Text("Summarize") } icon: { TranscriberIcon(.sparkle, size: size.glyph) }
                                .labelStyle(.transcriberIconLabel(size: size))
                        }
                    }
                })
            },
            gallery("avatar", "Avatars at row and header sizes") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("row") { HStack(spacing: 8) { ForEach(["Avery Quinn", "Jordan Vale", "Sam Ortega"], id: \.self) { TranscriberAvatar(name: $0) } } }
                    row("header") { TranscriberAvatar(name: "Avery Quinn", size: 32, fontSize: 12) }
                })
            },
            gallery("sheet-footer", "Sheet footers: the 60 point bar with leading status and trailing actions, the 50 point picker bar at a 16 point inset and the 50 point review bar at a 20 point inset", width: 640) { _ in
                AnyView(VStack(alignment: .leading, spacing: 14) {
                    footerSample("60 point, status and actions") {
                        TranscriberSheetFooter(height: 60) {
                            TranscriberIcon(.lockSimple, size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(TranscriberTheme.textSecondary)
                            Text("Imported meetings stay on this Mac")
                                .font(TranscriberTheme.caption())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                            Spacer(minLength: TranscriberTheme.spacing8)
                            Button {} label: {
                                Text("Cancel")
                                    .font(TranscriberTheme.headline())
                                    .padding(.horizontal, TranscriberTheme.spacing12)
                                    .frame(minHeight: 28)
                            }
                            .buttonStyle(.transcriber(.secondary))
                            Button {} label: {
                                Text("Choose ZIP or CSV…")
                                    .font(TranscriberTheme.headline())
                                    .padding(.horizontal, TranscriberTheme.spacing12)
                                    .frame(minHeight: 28)
                            }
                            .buttonStyle(.transcriber(.primary))
                        }
                    }
                    footerSample("50 point, picker inset and actions") {
                        TranscriberSheetFooter(height: 50, horizontalPadding: TranscriberTheme.spacing16) {
                            Spacer(minLength: 0)
                            Button {} label: {
                                Text("Cancel")
                                    .font(TranscriberTheme.headline())
                                    .padding(.horizontal, TranscriberTheme.spacing12)
                                    .frame(minHeight: 28)
                            }
                            .buttonStyle(.transcriber(.secondary))
                            Button {} label: {
                                Text("Assign")
                                    .font(TranscriberTheme.headline())
                                    .padding(.horizontal, TranscriberTheme.spacing12)
                                    .frame(minHeight: 28)
                            }
                            .buttonStyle(.transcriber(.primary))
                        }
                    }
                    footerSample("50 point, review inset and action") {
                        TranscriberSheetFooter(height: 50, horizontalPadding: TranscriberTheme.spacing20) {
                            Spacer(minLength: 0)
                            Button {} label: {
                                Text("Cancel")
                                    .font(TranscriberTheme.headline())
                                    .padding(.horizontal, TranscriberTheme.spacing12)
                                    .frame(minHeight: 28)
                            }
                            .buttonStyle(.transcriber(.secondary))
                        }
                    }
                })
            },
            gallery("divider", "Dividers: surface and list tone, horizontal and vertical", width: 420) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("surface horizontal") { TranscriberDivider().frame(width: 240) }
                    row("list horizontal") { TranscriberDivider(tone: .list).frame(width: 240) }
                    row("vertical") { HStack(spacing: 12) { Text("One"); TranscriberDivider(orientation: .vertical).frame(height: 18); Text("Two") } }
                })
            },
            gallery("key-cap", "Key caps: inline, chip, preview resting and preview pressed with the board widths and the glyph and name slots, the raised prompt size around a configured binding, plus shortcut hints") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("key cap") { TranscriberKeyCap(glyph: "\u{2318}\u{21E7}M") }
                    row("chip") { HStack(spacing: 8) { TranscriberKeyCap(glyph: "fn", style: .chip); TranscriberKeyCap(glyph: "\u{2303} Control", style: .chip); TranscriberKeyCap(glyph: "\u{2325} Right Option", style: .chip) } }
                    row("preview") { HStack(spacing: 6) { TranscriberKeyCap(glyph: "\u{2318}", name: "command", width: 76, style: .preview); TranscriberKeyCap(glyph: "", name: nil, width: 188, style: .preview); TranscriberKeyCap(glyph: "\u{2318}", name: "command", width: 76, style: .preview); TranscriberKeyCap(glyph: "\u{2325}", name: "option", width: 64, style: .preview, isPressed: true); TranscriberKeyCap(glyph: "\u{2303}", name: "control", width: 60, style: .preview) } }
                    row("shortcut hint") { TranscriberShortcutHint(shortcut: TranscriberShortcut("k", .command)) }
                    row("prompt") { TranscriberKeyCap(glyph: "\u{2325} Right Option", size: .prompt) }
                })
            },
            gallery("shortcut-hint", "Shortcut hints for the Return, Escape and Command-K keys, the chip style and the spaced onboarding glyphs") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("inline") { HStack(spacing: 12) {
                        TranscriberShortcutHint(shortcut: .returnKey)
                        TranscriberShortcutHint(shortcut: .escape)
                        TranscriberShortcutHint(shortcut: TranscriberShortcut("k", .command))
                    } }
                    row("chip, spaced") { HStack(spacing: 8) {
                        TranscriberShortcutHint(shortcut: MeetingsBottomEdge.todayShortcut, style: .chip, spaced: true)
                        TranscriberShortcutHint(shortcut: MeetingsBottomEdge.askShortcut, style: .chip, spaced: true)
                        TranscriberShortcutHint(shortcut: MeetingsBottomEdge.actionsShortcut, style: .chip, spaced: true)
                    } }
                })
            },
            gallery("editor", "Multiline editor chrome: rest, focused and invalid") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("rest") { TextEditor(text: .constant("Draft notes")).frame(height: 44).transcriberEditor(isFocused: false) }
                    row("focused") { TextEditor(text: .constant("Draft notes")).frame(height: 44).transcriberEditor(isFocused: true) }
                    row("invalid") { TextEditor(text: .constant("")).frame(height: 44).transcriberEditor(isFocused: false, isInvalid: true) }
                })
            },
            gallery("pane-header", "Pane header with a leading glyph, title, subtitle and accessory badge, the breadcrumb header form with back and forward history, the Meetings to Insights crumbs and a trailing accessory, the 24 over 14 setup heading, and the full-width page header with its hairline, leading icon and trailing chip", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 16) {
                    TranscriberPaneHeader(
                        title: "Parakeet",
                        subtitle: "Downloaded · 660 MB",
                        leading: { TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge).foregroundStyle(TranscriberTheme.textSecondary) },
                        accessory: { TranscriberBadge(text: "Recommended", tone: .neutral, neutralInk: TranscriberTheme.textSecondary) }
                    )
                    TranscriberPaneHeader(title: "Unavailable model", subtitle: "Not available to download",
                                     titleInk: TranscriberTheme.textTertiary)
                    TranscriberPaneHeader(
                        crumbs: [TranscriberPaneCrumb(title: "Meetings", symbol: .users),
                                 TranscriberPaneCrumb(title: "Insights", symbol: .chartBar, isCurrentPage: true)],
                        canGoBack: true, canGoForward: false, onBack: {}, onForward: {},
                        accessory: {
                            TranscriberSegmentedControl(options: ["30 days", "90 days"], selection: .constant("30 days"),
                                                   accessibilityLabel: "Time range", selectedKind: .tinted, title: { $0 })
                        })
                    TranscriberPaneHeader(title: "Set up access on your Mac", subtitle: "You can change these permissions later in System Settings.",
                                     subtitleInk: TranscriberTheme.textSecondary, style: .setup)
                    TranscriberPaneHeader(
                        title: "Dictations",
                        fixedHeight: TranscriberPaneHeaderMetrics.pageHeight,
                        horizontalInset: TranscriberPaneHeaderMetrics.pageInset,
                        showsBottomHairline: true,
                        trailing: AnyView(
                            TranscriberBadge(text: "Experimental", tone: .neutral,
                                        neutralInk: TranscriberTheme.textSecondary)
                        ),
                        leading: {
                            TranscriberStoredIcon(symbol: "waveform", size: TranscriberTheme.glyphLarge)
                                .foregroundStyle(TranscriberTheme.textPrimary)
                        },
                        accessory: { EmptyView() }
                    )
                })
            },
            gallery("notice", "Notice panel, progress banner, blocker, banner and bar styles with honest processing status rows", width: 640) { _ in
                AnyView(VStack(alignment: .leading, spacing: 12) {
                    TranscriberNotice(style: .info, message: "Update available: an improved version of this model.")
                    TranscriberNotice(style: .success, message: "The dictionary was saved.")
                    TranscriberNotice(style: .failure, message: "People could not be loaded.")
                    TranscriberNotice(style: .progress, title: "Preparing transcription", message: "Loading the transcription model", actionTitle: "Cancel", action: {}, dismissHelp: "Cancel meeting preparation")
                    TranscriberNotice(
                        style: .progress,
                        presentation: .progressBanner,
                        title: ProgressStatusRow.processingTitle,
                        message: ProgressStatusRow.processingDetail,
                        detail: ProgressStatusRow.processingDetail,
                        statusRows: [
                            ProgressStatusRow.recordingSaved(audioSeconds: 1_920),
                            ProgressStatusRow.transcription(processedSeconds: 252, totalSeconds: 1_920),
                            ProgressStatusRow.summary(transcriptExists: false, state: .queued),
                        ],
                        actionTitle: ProgressStatusRow.backToMeetingsTitle,
                        action: {}
                    )
                    TranscriberNotice(style: .info, presentation: .blocker, title: "Feature is off", message: "Turn it on in Settings under Experimental.", actionTitle: "Open settings", action: {})
                    TranscriberNotice(style: .warning, presentation: .blocker, title: "Microphone is busy", message: "Finish the other recording first.", actionTitle: "Try again", action: {})
                    TranscriberNotice(style: .info, presentation: .bar, title: "Tip:", message: "format words per app", actionTitle: "Set up", action: {}, dismissHelp: "Skip app formatting", onDismiss: {})
                    TranscriberNotice(style: .info, presentation: .toast, message: "Moved to Client projects", actionTitle: "Undo", action: {})
                })
            },
            gallery("menu-label", "Menu labels: chip and inline at both sizes, with and without a chevron") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("chip") { Text("All meetings").transcriberMenuLabel(variant: .chip) }
                    row("inline") { Text("Sort by").transcriberMenuLabel() }
                    row("compact") { Text("View").transcriberMenuLabel(variant: .chip, size: .compact) }
                    row("no chevron") { Text("English").transcriberMenuLabel(showsChevron: false) }
                })
            },
            gallery("search-bar", "Search bar with count and a scope chip", width: 760) { _ in
                AnyView(GallerySearchBar())
            },
            gallery("search-field", "Search field empty, filled and with a clear button", width: 520) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("empty") { TextField("", text: .constant("")).textFieldStyle(.plain).transcriberField("Search meetings", value: "", isFocused: false, leadingSymbol: "magnifyingglass", chrome: .bare) }
                    row("filled") { TextField("", text: .constant("launch")).textFieldStyle(.plain).transcriberField("Search meetings", value: "launch", isFocused: false, leadingSymbol: "magnifyingglass", chrome: .bare) }
                })
            },
            gallery("scope-chip", "Scope chip label and chrome") { _ in
                AnyView(HStack(spacing: 12) {
                    TranscriberScopeChipLabel(title: "All meetings").transcriberScopeChip()
                    TranscriberScopeChipLabel(title: "This folder").transcriberPanelChip()
                })
            },
            gallery("section-header", "List section header plain, with count and collapsed", width: 420) { _ in
                AnyView(VStack(alignment: .leading, spacing: 8) {
                    TranscriberListSectionHeader(title: "Today")
                    TranscriberListSectionHeader(title: "Finished", count: 3)
                    TranscriberListSectionHeader(title: "Client projects", count: 2, isCollapsed: true, onToggle: {})
                })
            },
            gallery("setting-control", "Setting control rendered from one definition", width: 520) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    SettingsRow(label: "Launch at login", description: "Open the app when you sign in.") {
                        Toggle("", isOn: .constant(true)).labelsHidden().toggleStyle(.transcriberSwitch)
                    }
                    SettingsRow(label: "Summary language", description: nil) {
                        TranscriberScopeChipLabel(title: "English").transcriberScopeChip()
                    }
                })
            },
            gallery("player-controls", "Player controls: playing and paused, enabled and disabled", width: 420) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("playing") { TranscriberPlayerControls(isPlaying: true, isEnabled: true, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {}) }
                    row("paused") { TranscriberPlayerControls(isPlaying: false, isEnabled: true, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {}) }
                    row("disabled") { TranscriberPlayerControls(isPlaying: false, isEnabled: false, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {}) }
                    row("states") { forcedRow("play") {
                        TranscriberPlayerControls(isPlaying: false, isEnabled: true, onTogglePlayback: {}, onSkipBack: {}, onSkipForward: {})
                    } }
                })
            },
            gallery("floating-glass-button", "Floating glass button: rest, hover, pressed, focused, disabled and selected states") { _ in
                AnyView(forcedRow("glass") {
                    Button {} label: { Text("Sidebar").padding(.horizontal, 12).frame(minHeight: 28) }
                        .buttonStyle(TranscriberFloatingGlassButtonStyle())
                })
            },
            gallery("keyed-segments", "Keyed segments with number key caps") { _ in AnyView(GalleryKeyedSegments()) },
            gallery("underline-tabs", "Underline tabs with a selected tab and shortcut cap") { _ in AnyView(GalleryUnderlineTabs()) },
            gallery("toolbar-tabs", "Toolbar tabs with a count badge, a dot badge and selection") { _ in AnyView(GalleryToolbarTabs()) },
            gallery("stepped-slider", "Stepped slider at its middle step and in its unset Provider default state") { _ in AnyView(GallerySteppedSlider()) },
            gallery("pop-up-button", "Pop-up button closed at its current value and disabled") { _ in AnyView(GalleryPopUpButton()) },
            gallery("tile-grid", "Tile grid with media, label and meta slots") { _ in AnyView(GalleryTileGrid()) },
            gallery("date-field", "Date field with its calendar button") { _ in AnyView(GalleryDateField()) },
            gallery("calendar", "Calendar panel with month header, weekday row and day grid") { _ in AnyView(GalleryCalendarPanel()) },
            gallery("sidebar-overlay", "Sidebar overlay open over a scrim") { _ in AnyView(GallerySidebarOverlay()) },
            gallery("search-highlight", "The shared search highlight: textPrimary at medium weight on the searchHighlight background for a plain query, explicit ranges and attributed content") { _ in
                let plain = "Ship the Quillet beta; quillet!"
                var linked = AttributedString("Read the beta notes before Friday")
                linked[linked.range(of: "beta")!].link = URL(string: "https://example.invalid/beta")
                return AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("plain query") { TranscriberSearchHighlight("Ship the Quillet beta; quillet!", terms: ["quillet", "beta"], font: TranscriberTheme.callout()) }
                    row("explicit range") { TranscriberSearchHighlight(plain, explicitRanges: [plain.range(of: "Quillet")!], font: TranscriberTheme.callout()) }
                    row("attributed content") { TranscriberSearchHighlight(attributed: linked, terms: ["beta", "notes"]) }
                    row("no match") { TranscriberSearchHighlight("Ship the Quillet beta", terms: ["zebra"], font: TranscriberTheme.callout()) }
                })
            },
            gallery("line-numbered-editor", "Line-numbered editor with a gutter of line numbers, a monospaced text area and an error line band marked in the destructive ink", width: 640) { _ in
                AnyView(GalleryLineNumberedEditor())
            },
            gallery("sample-notes-preview", "Reading-type sample notes card with title, date, avatar stack and attendee names, Summary, numbered Decisions and checkbox Action items with owners") { _ in
                AnyView(
                    TranscriberSampleNotesPreview(content: MeetingTemplatesPageLogic.sampleNotesContent(
                        fixture: MeetingTemplateSkeleton.fixturePlanningSession))
                        .frame(width: 620)
                )
            },
            gallery("stats-line", "The shared stats line family: the figures with an Insights link, the Privacy switch and the persistent Privacy note while on") { fixture in
                fixture.appState.privateMode = true
                return AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("figures") { TranscriberStatsLine(
                        stats: ActivityStatsLogic.stats(dictation: DictationStats(totalWords: 93, totalSessions: 8,
                                                                                   averageWordsPerSession: 12, averageWPM: 73,
                                                                                   currentStreakDays: 0, longestStreakDays: 0),
                                                        meetings: MeetingStats(totalWords: 1_200, totalMeetings: 37, averageWPM: 120),
                                                        showsMeetings: true),
                        onSelect: { _ in }) }
                    row("privacy on") { VStack(alignment: .leading, spacing: 6) {
                        TranscriberPrivacyControl(appState: fixture.appState, controller: fixture.controller)
                        TranscriberPrivacyNote()
                    } }
                })
            },
            gallery("selection-plate", "The hover and selected plates behind a keyboard list row") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("rest") { ZStack(alignment: .leading) { TranscriberSelectionPlate(isSelected: false); Text("Rest").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary).padding(.horizontal, 10) }.frame(width: 240, height: 32) }
                    row("hover") { ZStack(alignment: .leading) { TranscriberSelectionPlate(isSelected: false, isHovering: true); Text("Hover").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary).padding(.horizontal, 10) }.frame(width: 240, height: 32) }
                    row("selected") { ZStack(alignment: .leading) { TranscriberSelectionPlate(isSelected: true); Text("Selected").font(TranscriberTheme.callout()).foregroundStyle(TranscriberTheme.textPrimary).padding(.horizontal, 10) }.frame(width: 240, height: 32) }
                })
            },
            gallery("list-row", "List rows with title, subtitle, excerpt and highlight slots, a subtitle below the title, a secondary meta line under the title with the chat history semibold title, selected and plain, the setup rows with status, action, hint and chip cap accessories and a trailing view, and the meter, stat and percent accessories in a ranked breakdown row", width: 900) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("plain") { TranscriberListRow(icon: .symbol("waveform"), title: "Quillet roadmap", subtitle: "Ship the Quillet beta", isSelected: false, onSelect: {}, onActivate: {}).frame(width: 520) }
                    row("highlighted") { TranscriberListRow(icon: .symbol("waveform"), title: "Quillet roadmap", subtitle: "Ship the Quillet beta", excerpt: "The Quillet beta is ready", titleHighlights: ["quillet"], subtitleHighlights: ["beta"], excerptHighlights: ["quillet", "beta"], isSelected: true, onSelect: {}, onActivate: {}).frame(width: 520) }
                    row("meta line") { TranscriberListRow(icon: nil, title: "Quarterly planning follow-ups", metaLine: "2 messages · 09:34", metaLineHighlights: ["2"], titleHighlights: ["plan"], titleWeight: .semibold, isSelected: true, onSelect: {}, onActivate: {}).frame(width: 268) }
                    row("subtitle below title") { TranscriberListRow(icon: .symbol("doc.text"), title: "Fixture Structured Review", subtitle: "Default for new meetings", subtitleBelowTitle: true, isSelected: true, onSelect: {}, onActivate: {}).frame(width: 520) }
                    row("setup, allowed") { TranscriberListRow(icon: .symbol("mic.fill"), title: "Microphone", subtitle: "Hear your voice for dictation and meetings.", accessories: [.status("Allowed", symbol: "checkmark", tone: .success)], isSelected: false, layout: .setup, onSelect: {}, onActivate: {}).frame(width: 540) }
                    row("setup, action") { TranscriberListRow(icon: .symbol("rectangle.dashed.badge.record"), title: "Screen Recording", subtitle: "Capture other speakers’ audio in calls.", accessories: [.status("Off", symbol: nil, tone: .neutral), .action("Allow access")], isSelected: false, layout: .setup, onAccessoryAction: {}, onSelect: {}, onActivate: {}).frame(width: 540) }
                    row("setup, trailing") { TranscriberListRow(icon: .symbol("keyboard"), title: "Dictate into any app", subtitle: "Hold to speak, then release to paste.", isSelected: false, layout: .setup, trailing: AnyView(HStack(spacing: 8) { Text("Hold").font(TranscriberTheme.font(size: 12, weight: .medium)).foregroundStyle(TranscriberTheme.textSecondary); TranscriberKeyCap(glyph: "\u{2325} Right Option", style: .chip) }), onSelect: {}, onActivate: {}).frame(width: 540) }
                    row("meter") { TranscriberListRow(icon: .symbol("note.text"), title: "Notes", titleColumnWidth: 136, accessories: [.meter(74.0 / 184.0, label: "Notes meter, 40%"), .stat("74"), .percent("40%")], isSelected: false, onSelect: {}, onActivate: {}).frame(width: 520) }
                    row("folded") { TranscriberListRow(icon: .symbol("square.grid.2x2"), title: "Other apps", titleColumnWidth: 136, accessories: [.meter(11.0 / 184.0, label: "Other apps meter, 6%"), .stat("11"), .percent("6%")], isSelected: false, onSelect: {}, onActivate: {}).frame(width: 520) }

                })
            },
            gallery("model-picker-header", "Pinned current model header above the model picker results with its label and model name", width: 460) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    TranscriberModelPickerHeader(label: "Current model", name: "Claude Opus 5.5").frame(width: 420)
                    TranscriberModelPickerHeader(label: "Current model", name: "A longer model name that stays on one line").frame(width: 420)
                })
            },
            gallery("setup-steps", "The Setup rail: the coral diamond waveform mark, Transcriber wordmark, Setup count 4–5 of 7, completed, current and shared-current rows and the On this Mac privacy block", width: 260) { _ in
                AnyView(TranscriberSetupSteps(model: TranscriberSetupStepsModel(activeSteps: TranscriberSetupStep.allCases, currentStep: .permissions)).frame(height: 560))
            },
            gallery("avatar-stack", "Overlapping person avatars with the overflow count") { _ in
                let links = SampleLibrary.people.prefix(4).map { name in
                    TranscriberPersonLink(person: MeetingParticipantDraft(participantIdentifier: name, displayName: name),
                                     card: { TranscriberPersonCard(name: name, count: 3, last: nil, folders: []) },
                                     open: {}, filter: {}, rename: {})
                }
                return AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("three") { TranscriberAvatarStack(links: Array(links.prefix(3)), meetingID: 1) }
                    row("overflow") { TranscriberAvatarStack(links: Array(links), meetingID: 1) }
                    row("reading") { TranscriberDecorativeAvatarStack(names: Array(SampleLibrary.people.prefix(4))) }
                })
            },
            gallery("icon", "Phosphor icons at the four glyph sizes and the three weights") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("sizes") { HStack(spacing: 16) {
                        TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphSmall)
                        TranscriberIcon(.folderSimple, size: TranscriberTheme.glyphMedium)
                        TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge)
                        TranscriberIcon(.waveform, size: TranscriberTheme.glyphDisplay, weight: .display)
                    }.foregroundStyle(TranscriberTheme.textSecondary) }
                    row("weights") { HStack(spacing: 16) {
                        TranscriberIcon(.check, size: TranscriberTheme.glyphLarge)
                        TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphLarge, weight: .state)
                        TranscriberIcon(.warning, size: TranscriberTheme.glyphLarge, weight: .state)
                    }.foregroundStyle(TranscriberTheme.textPrimary) }
                })
            },
            gallery("stored-icon", "Stored-name icons mapped through the shared Phosphor translation, with a labelled glyph") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("symbols") { HStack(spacing: 16) {
                        TranscriberStoredIcon(symbol: "mic", size: TranscriberTheme.glyphLarge)
                        TranscriberStoredIcon(symbol: "magnifyingglass", size: TranscriberTheme.glyphLarge)
                        TranscriberStoredIcon(symbol: "folder", size: TranscriberTheme.glyphLarge)
                        TranscriberStoredIcon(symbol: "trash", size: TranscriberTheme.glyphLarge)
                    }.foregroundStyle(TranscriberTheme.textSecondary) }
                    row("labelled") { TranscriberStoredIcon(symbol: "mic", size: TranscriberTheme.glyphLarge, label: "Microphone").foregroundStyle(TranscriberTheme.textPrimary) }
                })
            },
            gallery("context-menu", "The context menu served by the shared panel: grouped actions with a destructive delete", width: 400) { _ in
                AnyView(TranscriberActionPanel(sections: [
                    TranscriberActionSection(id: "item", title: "Meeting", actions: [
                        TranscriberAction(id: "open", title: "Open meeting", symbol: "arrow.up.right.square", shortcut: .returnKey),
                        TranscriberAction(id: "rename", title: "Rename…", symbol: "pencil"),
                        TranscriberAction(id: "delete", title: "Delete meeting…", symbol: "trash", role: .destructive),
                    ]),
                ], selectedID: "open", query: .constant(""), onRun: { _ in }))
            },
            gallery("overlay-dismiss-layer", "The shared dismiss layer behind an overlay panel, closed by an outside click or Escape") { _ in
                AnyView(ZStack {
                    TranscriberOverlayDismissLayer(isActive: false, protectedFrame: { size in
                        CGRect(x: 0, y: 0, width: min(220, size.width), height: size.height)
                    }, onDismiss: { _ in })
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Overlay panel").font(TranscriberTheme.headline()).foregroundStyle(TranscriberTheme.textPrimary)
                        Text("Escape or a click outside dismisses the overlay and returns focus to its opener.").font(TranscriberTheme.caption()).foregroundStyle(TranscriberTheme.textSecondary)
                    }.padding(TranscriberTheme.spacing12).frame(width: 220, alignment: .leading).background(TranscriberTheme.backgroundRaised)
                }.frame(width: 320, height: 140).background(TranscriberTheme.backgroundBase))
            },
            gallery("slider", "Slider steps at its three icon sizes") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("small") { TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.small), label: "Icon size", valueLabel: { $0.label }) }
                    row("medium") { TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.medium), label: "Icon size", valueLabel: { $0.label }) }
                    row("large") { TranscriberSlider(values: FolderIconSize.allCases, selection: .constant(.large), label: "Icon size", valueLabel: { $0.label }) }
                })
            },
            gallery("sort-chip", "Sort chips for a descending date and an ascending name") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("descending") { TranscriberSortChip(itemID: "gallery-sort-chip", title: "Last meeting", ascending: false, sections: []) }
                    row("ascending") { TranscriberSortChip(itemID: "gallery-sort-chip-asc", title: "Name", ascending: true, sections: []) }
                })
            },
            gallery("columns-browser", "The column browser with folder columns and a selected row") { _ in
                let root = FolderBrowserColumn(id: "root", title: "Meetings", entries: FolderBrowserEntries(allCount: 4))
                let clients = FolderBrowserColumn(id: "folder-4", title: "Clients", entries: FolderBrowserEntries(allCount: nil))
                return AnyView(TranscriberBrowserColumns(columns: [root, clients], width: 520) { column, _ in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(column.title).font(TranscriberTheme.metadata()).foregroundStyle(TranscriberTheme.textTertiary).padding(.horizontal, 10).padding(.vertical, 6)
                        FolderBrowserColumnRow(symbol: "folder", title: column.id == "root" ? "Clients" : "Halvik", trailing: "12", showsChevron: true, isSelected: column.id == "folder-4", onSelect: {}, onOpen: {})
                    }
                }.frame(width: 520, height: 180))
            },
            gallery("path-bar", "Path bar with back, forward, crumbs, meta count and open folder menu") { _ in
                let root = FolderBrowserCrumb(kind: .root, title: "Meetings", symbol: "person.wave.2", isLocation: true, hasMenu: true)
                let clients = FolderBrowserCrumb(kind: .folder(4), title: "Clients", symbol: "folder", isLocation: true, hasMenu: true)
                let halvik = FolderBrowserCrumb(kind: .folder(5), title: "Halvik", symbol: "folder", isLocation: false, hasMenu: false)
                return AnyView(TranscriberPathBar(crumbs: [root, clients, halvik], meta: "5 meetings · 2h 10m",
                                             history: FolderBrowserHistory(location: .folder(4), back: [.all], forward: []),
                                             onBack: {}, onForward: {}, menuSections: { _ in [] }) { EmptyView() }.frame(width: 680))
            },
            gallery("form-section-header", "Form section headers with a caption, an optional tag and a help line") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("plain") { TranscriberFormSectionHeader("Instructions", caption: "What the model should write and how", help: "Sent with every summary. Write the sections you want.").frame(width: 460) }
                    row("tag") { TranscriberFormSectionHeader("Output layout", tag: "Optional", help: "The exact headings and order of the notes.").frame(width: 460) }
                })
            },
            gallery("callout", "Info and suggestion callouts with optional trailing actions") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("info") { TranscriberCallout(TranscriberCallout.lead("Starters are read-only.", "Duplicate one to change it.")).frame(width: 460) }
                    row("suggestion") { TranscriberCallout(Text("Your instructions contain 3 headings."), tone: .suggestion) {
                        Button {} label: { Text("Create layout").font(TranscriberTheme.font(size: 12, weight: .medium)).padding(.horizontal, 10).frame(minHeight: 28) }.buttonStyle(.transcriber(.secondary))
                    }.frame(width: 460) }
                })
            },
            gallery("tag-group", "Insert tag groups for the app and model template tokens, and the count trigger for three or more tags") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("app") { TranscriberTagGroup(title: "Filled by the app", tags: MeetingTemplatePlaceholder.appFilled.map { TranscriberTagGroup.Tag(id: $0.rawValue, label: $0.token) }) { _ in } }
                    row("model") { TranscriberTagGroup(title: "Written by the model", tags: MeetingTemplatePlaceholder.modelFilled.map { TranscriberTagGroup.Tag(id: $0.rawValue, label: $0.token, symbol: "sparkle") }) { _ in } }
                    row("count trigger") { TranscriberTagGroup(tags: ["Clients", "Product", "Team"].map { TranscriberTagGroup.Tag(id: $0, label: $0) }, onOpen: {}).frame(width: 260) }
                })
            },
            gallery("popover-title", "Popover titles with and without a detail line") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("title") { TranscriberPopoverTitle(title: "Icon", detail: "Checklist").frame(width: 260, alignment: .leading) }
                    row("plain") { TranscriberPopoverTitle(title: "Meeting").frame(width: 260, alignment: .leading) }
                })
            },
            gallery("pull-down-button", "Pull-down menu buttons with their chip label") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("pull-down") { TranscriberMenuButton(itemID: "gallery-pull-down", title: "Start from a starter", sections: []) }
                    row("quiet") { TranscriberMenuButton(itemID: "gallery-pull-down-quiet", title: "Sort by", sections: [], kind: .quiet) }
                })
            },
            gallery("menu-trigger", "Menu triggers with chip and inline labels") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("chip") { TranscriberMenuTrigger(itemID: "gallery-menu-trigger", title: "All meetings", sections: []) { Text("All meetings").transcriberMenuLabel(variant: .chip) } }
                    row("inline") { TranscriberMenuTrigger(itemID: "gallery-menu-trigger-inline", title: "Sort by", sections: []) { Text("Sort by").transcriberMenuLabel() } }
                })
            },
            gallery("panel-button", "Panel buttons that open the shared menu panel") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("chip") { TranscriberPanelButton(title: "All meetings", sections: []) { Text("All meetings").transcriberMenuLabel(variant: .chip) } }
                    row("bar action") { TranscriberPanelButton(title: "Actions", sections: [], kind: .secondary) { Text("Actions").padding(.horizontal, 10).frame(minHeight: 26) } }
                })
            },
            gallery("time-link", "Time link pills: play, active play, seek, plain time and an hours span", width: 560) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("play") { TranscriberTimeLink(time: "08:24", verb: .play, action: {}) }
                    row("active") { TranscriberTimeLink(time: "08:24", verb: .play, isActive: true, action: {}) }
                    row("seek") { TranscriberTimeLink(time: "03:45", verb: .seek, action: {}) }
                    row("plain") { TranscriberTimeLink(time: "09:12") }
                    row("hours") { TranscriberTimeLink(time: "1:02:05", verb: .play, action: {}) }
                })
            },
            gallery("decision-row", "Decision rows: numbered decisions with source time links, a shared search highlight match and a row without a time", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberDecisionRow(index: "01", text: "Limit Friday's release to the six partner teams.", time: "03:45", onSeek: {})
                    TranscriberDecisionRow(index: "02", text: "Keep the old exporter available during migration.", time: "08:24", highlightTerms: ["exporter"], onSeek: {})
                    TranscriberDecisionRow(index: "03", text: "Review partner feedback on 24 October.", time: "20:36", onSeek: {})
                    TranscriberDecisionRow(index: "04", text: "A decision with no source time.")
                })
            },
            gallery("action-item-row", "Action item rows: open, completed and highlighted rows with fixed owner chips and due columns, and a row with no metadata", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberActionItemRow(text: "Draft the release note", isDone: false, owner: "Avery Quinn", due: "Today", onToggle: {})
                    TranscriberActionItemRow(text: "Check dictionary import on a clean Mac", isDone: false, owner: "Jordan Vale", due: "Fri 10 Oct", onToggle: {})
                    TranscriberActionItemRow(text: "Schedule the feedback review", isDone: false, owner: "Sam Ortega", due: "Fri 24 Oct", highlightTerms: ["feedback"], onToggle: {})
                    TranscriberActionItemRow(text: "Confirm the six partner teams", isDone: true, owner: "Riley Park", due: "Done", onToggle: {})
                    TranscriberActionItemRow(text: "Plain task with no owner or due")
                })
            },
            gallery("transcript-turn", "Transcript turns: saved speaker gutter rows, the active playing row, a cited row, a shared search highlight match and live turns with a partial ending", width: 760) { _ in
                AnyView(VStack(alignment: .leading, spacing: 0) {
                    TranscriberTranscriptTurn(time: "07:38", speaker: "Avery Quinn",
                                         text: "What happens if someone needs to get a file out halfway through the migration?")
                    TranscriberTranscriptTurn(time: "08:24", speaker: "Jordan Vale",
                                         text: "Let's keep the old exporter available until the migration is done.",
                                         highlightTerms: ["exporter"], isActive: true)
                    TranscriberTranscriptTurn(time: "08:41", speaker: "Avery Quinn",
                                         text: "Okay. I'll put both paths in the release note.", isCited: true)
                    TranscriberTranscriptTurn(time: nil, speaker: "Unknown speaker",
                                         text: "A line with no time keeps plain time.")
                    TranscriberTranscriptTurn(time: "20:12", speaker: "Jordan Vale",
                                         text: "We need the odd cases, like that workshop file.", layout: .live)
                    TranscriberTranscriptTurn(time: "21:04", speaker: "Avery Quinn",
                                         text: "Let's ask each team for one real project", layout: .live, isPartial: true)
                })
            },
            gallery("recording-bar", "Recording bar: recording and paused states with the elapsed timer, capture mode label, waveform, Pause and Stop controls", width: 820) { _ in
                AnyView(VStack(alignment: .leading, spacing: 12) {
                    TranscriberRecordingBar(elapsed: "21:09", isPaused: false, captureMode: "Mic + system audio", onTogglePause: {}, onStop: {})
                    TranscriberRecordingBar(elapsed: "21:09", isPaused: true, captureMode: "Mic only", onTogglePause: {}, onStop: {})
                }.background(TranscriberTheme.backgroundBase))
            },
            gallery("context-rail", "Context rail: People talk time, Chapters with the active Export fallback row and In Product launch related meetings", width: 420) { _ in
                let people = ContextRailModel.people(from: [("Avery Quinn", 642), ("Jordan Vale", 500), ("Riley Park", 378), ("Sam Ortega", 256)] as [(name: String, seconds: Double)])
                let chapters = [
                    ContextRailModel.Chapter(title: "Partner feedback", seconds: 0),
                    ContextRailModel.Chapter(title: "Friday rollout", seconds: 225),
                    ContextRailModel.Chapter(title: "Export fallback", seconds: 504),
                    ContextRailModel.Chapter(title: "Dictionary import", seconds: 850),
                    ContextRailModel.Chapter(title: "Feedback window", seconds: 1_236),
                    ContextRailModel.Chapter(title: "Owners and next steps", seconds: 1_612),
                ]
                let related = ContextRailModel.relatedRows(from: [
                    (meetingID: 1, title: "Quillet partner check-in", startTime: "2025-10-07T10:00:00Z", durationSeconds: 1_440),
                    (meetingID: 2, title: "Beta readiness review", startTime: "2025-10-03T10:00:00Z", durationSeconds: 2_460),
                ] as [(meetingID: Int64, title: String, startTime: String, durationSeconds: Double)])
                let model = ContextRailModel(folderTitle: "Product launch", people: people, chapters: chapters, related: related)
                return AnyView(TranscriberContextRail(model: model, activeChapterID: chapters[2].id,
                                                 onSeekChapter: { _ in }, onOpenRelated: { _ in }, onOpenFolder: {})
                    .frame(width: 344, height: 640)
                    .background(TranscriberTheme.backgroundBase))
            },
            gallery("stat-strip", "Stat strip: four period cells regular and compact, and the inline All time row", width: 760) { _ in
                let items = InsightsPageLogic.periodItems(InsightsBoardFixture.wide)
                return AnyView(VStack(alignment: .leading, spacing: 12) {
                    row("cells") { TranscriberStatStrip(items: items, size: .regular, layout: .cells, accessibilityLabel: "Period totals") }
                    row("compact") { TranscriberStatStrip(items: items, size: .compact, layout: .cells, accessibilityLabel: "Period totals") }
                    row("inline") { TranscriberStatStrip(items: InsightsPageLogic.lifetimeItems(InsightsBoardFixture.wide), layout: .inline,
                                                     title: "All time", titleSymbol: .clock, accessibilityLabel: "All time totals") }
                })
            },
            gallery("bar-chart", "Bar chart: Daily activity with thirty daily bars, the dashed grid and axis labels, the peak bar in white, the busiest bar crosshair, dot, date pill and tooltip, and the footer line", width: 760) { _ in
                let snapshot = InsightsBoardFixture.wide
                let points = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .thirtyDays, metric: .words)
                let footer = InsightsPageLogic.busiestFooter(points: points, firstDictation: nil, now: snapshot.generatedAt, unitName: InsightsMetric.words.unitName)
                return AnyView(VStack(alignment: .leading, spacing: 12) {
                    TranscriberBarChart(points: points, accessibilityLabel: "Daily words dictated chart", unitName: "words", restingIndex: 19)
                    HStack(spacing: 8) {
                        TranscriberIcon(.chartBar, size: TranscriberTheme.glyphSmall).foregroundStyle(TranscriberTheme.textSecondary)
                        Text(footer.label).font(TranscriberTheme.captionMedium()).foregroundStyle(TranscriberTheme.textSecondary)
                        Text(footer.value).font(TranscriberTheme.font(size: 12, weight: .semibold)).foregroundStyle(TranscriberTheme.textPrimary)
                        Spacer()
                        Text(InsightsPageLogic.activeDaysCaption(active: snapshot.activeDaysInRange, total: snapshot.dailyActivity.count))
                            .font(TranscriberTheme.captionMedium()).foregroundStyle(TranscriberTheme.textSecondary)
                    }
                })
            },
            gallery("calendar-heatmap", "Calendar heatmap: regular and compact numbered calendars on the five-step sequential scale with today outlined, the in-surface tooltip, the Fewer words to More legend and a paged long range", width: 620) { _ in
                let snapshot = InsightsBoardFixture.wide
                let calendar = InsightsBoardFixture.calendar
                let days = InsightsPageLogic.heatmapDays(snapshot)
                let peak = days[19].date
                return AnyView(VStack(alignment: .leading, spacing: 16) {
                    row("regular") { TranscriberCalendarHeatmap(days: days, now: snapshot.generatedAt, calendar: calendar, size: .regular, showsLegend: true, restingDate: peak) }
                    row("compact") { TranscriberCalendarHeatmap(days: days, now: snapshot.generatedAt, calendar: calendar, size: .compact, showsLegend: true) }
                })
            },
            gallery("list-screen", "List screen shell: search bar, content and empty action bar", width: 760) { _ in
                AnyView(
                    TranscriberListScreen(search: {
                        GallerySearchBar()
                    }, content: {
                        VStack(alignment: .leading, spacing: 0) {
                            TranscriberListSectionHeader(title: "Today")
                            TranscriberListRow(icon: .symbol("waveform"), title: "Fixture standup", accessories: [.tag("Recorded", .neutral)], isSelected: true, onSelect: {}, onActivate: {})
                        }
                    })
                    .frame(height: 180)
                )
            },
            gallery("notes-toolbar", "Notes toolbar: the full 760 point toolbar and the compact 624 point toolbar with More formatting", width: 820) { _ in
                AnyView(VStack(alignment: .leading, spacing: 12) {
                    TranscriberNotesToolbar(model: NotesToolbarModel(), onCommand: { _ in }).frame(width: 760)
                    TranscriberNotesToolbar(model: NotesToolbarModel(activeMarks: [.bold], isCompact: true), onCommand: { _ in }).frame(width: 624)
                })
            },
            gallery("selection-bubble", "Selection bubble: block type, active mark, Ask and the four writing skills", width: 520) { _ in
                AnyView(TranscriberSelectionBubble(model: SelectionBubbleModel(blockType: .todo, activeMarks: [.bold], isVisible: true),
                                              onBlockType: {}, onMark: { _ in }, onAsk: {}, onSkill: { _ in }))
            },
            gallery("block-handle", "Block handle: rest, active grip and insert controls", width: 320) { _ in
                AnyView(HStack(spacing: 24) {
                    TranscriberBlockHandle(blockName: "Summary", isVisible: true, isActive: false, onInsert: {}, onActions: {})
                    TranscriberBlockHandle(blockName: "Draft release note", isVisible: true, isActive: true, onInsert: {}, onActions: {})
                }.background(TranscriberTheme.backgroundBase))
            },
            gallery("page-actions", "Page actions: a titled list header and the meeting tab actions with the tinted Ask button", width: 840) { _ in
                AnyView(VStack(alignment: .leading, spacing: 12) {
                    TranscriberPageActions(title: "All meetings", actions: [
                        TranscriberPageAction(id: "new-folder", title: "New folder", symbol: "folder.badge.plus"),
                        TranscriberPageAction(id: "move", title: "Move", symbol: "folder"),
                        TranscriberPageAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc"),
                        TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up"),
                        TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right", emphasis: .tinted),
                    ]).frame(width: 792)
                    TranscriberPageActions(actions: [
                        TranscriberPageAction(id: "template", title: "Template", symbol: "rectangle.split.3x1", showsChevron: true),
                        TranscriberPageAction(id: "regenerate", title: "Regenerate summary", symbol: "arrow.clockwise"),
                        TranscriberPageAction(id: "copy", title: "Copy", symbol: "doc.on.doc"),
                        TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up"),
                        TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right", emphasis: .tinted),
                    ]).frame(width: 760)
                })
            },
            gallery("call-notice", "Call notice specimens: the countdown at 10 seconds and in its amber final second, the advisory signal-lost notice with its close control, and the post-stop Undo notice with its remaining time", width: 720) { _ in
                AnyView(VStack(alignment: .leading, spacing: 16) {
                    row("countdown 10 s") { TranscriberCallNotice(model: TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 10, totalSeconds: 10, showsClose: false)) }
                    row("countdown final") { TranscriberCallNotice(model: TranscriberCallNoticeLogic.countdownModel(remainingSeconds: 1, totalSeconds: 10, showsClose: false)) }
                    row("advisory") { TranscriberCallNotice(model: TranscriberCallNoticeLogic.advisoryModel()) }
                    row("undo") { TranscriberCallNotice(model: TranscriberCallNoticeLogic.undoModel(remainingSeconds: 14)) }
                })
            },
            gallery("capture-mode-switch", "Capture mode switch: the compact icon style at regular and mini size, the named style with Live meeting and In person, and the no-link variant with In person alone", width: 640) { _ in
                AnyView(VStack(alignment: .leading, spacing: 14) {
                    row("icon compact") { MeetingCaptureModeSwitch(mode: .call, style: .icon, onSelect: { _ in }) }
                    row("icon mini") { MeetingCaptureModeSwitch(mode: .inPerson, size: .mini, style: .icon, onSelect: { _ in }) }
                    row("named") { MeetingCaptureModeSwitch(mode: .call, style: .named, onSelect: { _ in }) }
                    row("named in person") { MeetingCaptureModeSwitch(mode: .inPerson, style: .named, onSelect: { _ in }) }
                    row("no link") { MeetingCaptureModeSwitch(mode: .inPerson, style: .named, modes: [.inPerson], onSelect: { _ in }) }
                })
            },
            gallery("meeting-now-overlay", "Meeting now overlay at the 472 point card inside the 520 by 600 narrow surface: the single status line, the 24 point title, Google Meet, the attendee stack and names, the Capture block with the named switch and its source explanation above Join & transcribe, Snooze 1 min and Dismiss", width: 520) { _ in
                let now = Date(timeIntervalSince1970: 1_800_000_000)
                let attendees = ["Avery Quinn", "Jordan Vale", "Sam Ortega"].compactMap {
                    CalendarAttendee(identifier: "gallery-\($0)", displayName: $0, emailAddress: nil)
                }
                let event = UnifiedCalendarEvent(
                    id: "gallery-meeting-now", title: "Quillet design review",
                    startDate: now.addingTimeInterval(42), endDate: now.addingTimeInterval(1_842),
                    isAllDay: false, source: .eventKit,
                    meetingURL: URL(string: "https://meet.google.com/abc-defg-hij"),
                    attendees: attendees
                )
                let candidate = MeetingNowCandidate(
                    event: event, phase: .before, occurrenceKey: "gallery",
                    peopleLine: "Avery Quinn, Jordan Vale, Sam Ortega",
                    timeLabel: "Starts in 42 sec", otherMeetingCount: 0
                )
                return AnyView(
                    MeetingNowOverlay(
                        candidate: candidate, defaultAction: .joinAndRecord, captureMode: .call,
                        onAction: { _ in }, onSelectCaptureMode: { _ in }, onDismiss: {}, onSnooze: {}
                    )
                    .environment(\.meetingNowFrozenNow, now)
                    .frame(width: 520, height: 600)
                )
            },
            gallery("notch-instruction", "Notch instruction panels: the working state with the textSecondary spinner, latest operation summary and pinned Cancel, and the review state at 388 by 152 leading with Review needed and Review in app as the sole primary action", width: 460) { _ in
                AnyView(VStack(alignment: .leading, spacing: 16) {
                    row("working") {
                        NotchLiveInstructionView(
                            instruction: "Rewrite this paragraph in a friendlier tone",
                            status: "Working", appName: "Notes", appIcon: nil, accent: TranscriberTheme.accent,
                            toolResults: [NotchToolResult(ComputerUseTraceEvent(kind: "tool_result", title: "Tool result", body: "Replaced the paragraph", compactSummary: "Replaced paragraph", status: "executed"))].compactMap { $0 },
                            onCollapse: {}, onCancel: {}
                        )
                        .frame(width: 388, height: 140)
                    }
                    row("review") {
                        NotchLiveInstructionView(
                            instruction: "Rewrite this paragraph in a friendlier tone",
                            status: "Review needed", appName: "Notes", appIcon: nil, accent: TranscriberTheme.accent,
                            requiresReview: true, outcome: .success, onReview: {}, onCollapse: {}, onCancel: {}
                        )
                        .frame(width: NotchInstructionLogic.reviewPanelWidth, height: NotchInstructionLogic.reviewPanelHeight)
                    }
                })
            },
            gallery("quill-answer-panel", "Quill answer panel: the question, a two-line content-fitted answer, Copy with inline Copied feedback, the labelled New conversation control and the bordered Follow up capsule", width: 500) { _ in
                let answer = "The beta ships on Friday to the design partners, and the old export path stays until the migration finishes."
                let question = "What did we decide about the beta?"
                let natural = QuillAssistantLayout.contentHeight(answer: answer, question: question, width: 460)
                let panelHeight = QuillAssistantLayout.height(contentHeight: natural)
                return AnyView(
                    QuillAssistantView(answer: answer, question: question,
                                      contentHeight: max(1, panelHeight - QuillAssistantLayout.chromeHeight),
                                      onFollowUp: {}, onDismiss: {})
                        .frame(width: 460)
                )
            },
            gallery("recording-indicator-style-picker", "Recording indicator style picker: the Recording indicator title, the shared Style, At rest and Recording headers and three full-width radio rows with dark preview fields and Classic selected", width: 592) { _ in
                AnyView(RecordingIndicatorStylePicker(selection: .classic, onSelect: { _ in }))
            },
            gallery("model-uses", "Model use list for one shared download: an active feature and two downloaded features, and a not downloaded use", width: 520) { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("shared uses") {
                        TranscriberModelUseList(uses: [
                            .init(id: "quill", title: "Quill", symbol: "pencil.line", state: .active),
                            .init(id: "dictation", title: "Dictation", symbol: "mic", state: .downloaded),
                            .init(id: "cleanup", title: "Cleanup", symbol: "sparkles", state: .downloaded),
                        ])
                    }
                    row("not downloaded") {
                        TranscriberModelUseList(uses: [
                            .init(id: "dictation", title: "Dictation", symbol: "mic", state: .notDownloaded),
                        ])
                    }
                })
            },
            gallery("phosphor-icon", "Phosphor icon atom: the Bold, Fill and Regular weights, the four sizes, composed badges and badged glyphs") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("weights") {
                        HStack(spacing: 20) {
                            TranscriberPhosphorIcon(.bell, size: 28, weight: .bold)
                            TranscriberPhosphorIcon(.bell, size: 28, weight: .fill)
                            TranscriberPhosphorIcon(.bell, size: 28, weight: .regular)
                        }
                    }
                    row("sizes") {
                        HStack(spacing: 14) {
                            TranscriberPhosphorIcon(.bell, size: 14)
                            TranscriberPhosphorIcon(.bell, size: 16)
                            TranscriberPhosphorIcon(.bell, size: 20)
                            TranscriberPhosphorIcon(.bell, size: 32)
                        }
                    }
                    row("badges") {
                        HStack(spacing: 16) {
                            TranscriberPhosphorIcon(.bell, size: 28, badge: .plus)
                            TranscriberPhosphorIcon(.bell, size: 28, badge: .warning)
                            TranscriberPhosphorIcon(.bell, size: 28, badge: .check)
                            TranscriberPhosphorIcon(.bell, size: 28, badge: .gear)
                        }
                    }
                })
            },
            gallery("shimmer", "Shimmer atom: a readable status label carrying its highlight sweep") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("status") { TranscriberShimmer("Saving question") }
                    row("long status") { TranscriberShimmer("Transcribing the microphone and system audio") }
                })
            },
            gallery("disclosure", "Disclosure molecule: a collapsed disclosure and an expanded one with its content, both with a leading glyph") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("collapsed") {
                        TranscriberDisclosure(title: "Sources", icon: .bookOpen) { Text("Hidden until expanded") }
                    }
                    row("expanded") {
                        TranscriberDisclosure(title: "Sources", icon: .bookOpen, initiallyExpanded: true) {
                            Text("Meeting notes, 12 March, passage 3")
                        }
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("activity-row", "Activity row molecule: pending, running, completed and failed states, with and without a detail line") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("pending") { TranscriberActivityRow(title: "Indexing notes", state: .pending) }
                    row("running") { TranscriberActivityRow(title: "Summarizing", detail: "Meeting notes, 4,212 words", state: .running) }
                    row("completed") { TranscriberActivityRow(title: "Summarizing", detail: "Meeting notes, 4,212 words", state: .completed) }
                    row("failed") { TranscriberActivityRow(title: "Summarizing", detail: "The model download stopped", state: .failed) }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("reasoning", "Reasoning molecule: a streaming summary with its shimmer label, a completed summary with elapsed time, and an expanded summary") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("streaming") { TranscriberReasoning(summary: "Comparing the transcript with the notes", state: .streaming) }
                    row("completed") { TranscriberReasoning(summary: "Comparing the transcript with the notes", state: .completed, elapsedSeconds: 94) }
                    row("expanded") {
                        TranscriberReasoning(summary: "The answer draws on the approved notes and cites passage 3.", state: .completed, elapsedSeconds: 94, initiallyExpanded: true)
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("source-passage", "Source passage molecule: a numbered passage with metadata, a preview and its open action, short and wrapping previews") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("passage") {
                        TranscriberSourcePassage(number: 3, metadata: "Meeting notes, 12 March, 14:02", preview: "The launch review settled the onboarding copy.") {}
                    }
                    row("wrapping preview") {
                        TranscriberSourcePassage(number: 12, metadata: "Granola import, 9 March", preview: "A longer preview that wraps to three lines inside the passage row and then truncates at the line limit the component sets.") {}
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("message", "Message molecule: the user bubble on its raised surface and the flat assistant content") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("user") {
                        TranscriberMessage(role: .user) { Text("Summarize the launch review") }
                    }
                    row("assistant") {
                        TranscriberMessage(role: .assistant) { Text("The launch review settled the onboarding copy and the empty state wording.") }
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("attachment", "Attachment molecule: a removable context chip with a file glyph and a notes glyph") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("file") { TranscriberAttachment(title: "launch-review.md", icon: .fileText) {} }
                    row("notes") { TranscriberAttachment(title: "Meeting notes", icon: .bookOpen) {} }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("attachment-preview", "Attachment preview molecule: the glyph fallback tile, and the compact row with the preview turned off") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("glyph fallback") {
                        TranscriberAttachmentPreview(title: "launch-review.pdf", detail: "PDF, 2.4 MB", icon: .fileText, onRemove: {})
                    }
                    row("no preview") {
                        TranscriberAttachmentPreview(title: "launch-review.pdf", detail: "PDF, 2.4 MB", showsPreview: false, onRemove: {})
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("tool", "Tool molecule: a running tool card, a completed card expanded with input and output, and a failed card with its error") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("running") { TranscriberTool(title: "Search meetings", state: .running) }
                    row("completed") {
                        TranscriberTool(title: "Search meetings", state: .completed, input: "query: launch review", output: "3 passages", initiallyExpanded: true)
                    }
                    row("failed") {
                        TranscriberTool(title: "Search meetings", state: .failed, error: "The index is still building", initiallyExpanded: true)
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
            gallery("markdown-box", "Markdown box organism: a code block on the raised surface, and wide content that scrolls sideways under the edge fade") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("code") {
                        TranscriberMarkdownBox(surface: TranscriberTheme.backgroundRaised, edge: TranscriberTheme.surfaceBorder, edgeWidth: 0.5, cornerRadius: 8, fadeWidth: 24, fillsWidth: true) {
                            Text(verbatim: "let answer = parse(markdown)\nrender(answer)").font(.system(size: 12, design: .monospaced)).padding(12)
                        }
                    }
                    row("wide content") {
                        TranscriberMarkdownBox(surface: TranscriberTheme.backgroundRaised, edge: TranscriberTheme.surfaceBorder, edgeWidth: 0.5, cornerRadius: 8, fadeWidth: 24, fillsWidth: false) {
                            Text(verbatim: "A wide cell that overflows the pane and scrolls sideways under the fade").padding(12)
                        }.frame(width: 280)
                    }
                })
            },
            gallery("markdown-response", "Markdown response organism: a rendered answer with a heading, a paragraph, a task list, a quote, a rule, a code block and a table") { _ in
                AnyView(VStack(alignment: .leading, spacing: 10) {
                    row("answer") {
                        TranscriberMarkdownResponse(SampleLibrary.fullMarkdownNotes)
                    }
                }.chatTheme(TranscriberTheme.metrics.chatElements))
            },
        ]
    }
}

/// The Actions board composition: the Transcript and All meetings cards drawn from the shared
/// page action row, action bar, avatars, time links and segmented control.
private struct ActionsBoardPreview: View {
    var body: some View {
        VStack(spacing: 16) {
            transcriptCard
            meetingsCard
        }
        .padding(24)
        .frame(width: 840, height: 540, alignment: .top)
        .background(TranscriberTheme.backgroundBase)
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 12)
    }

    private var transcriptCard: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Transcript").font(TranscriberTheme.font(size: 15, weight: .semibold)).foregroundStyle(TranscriberTheme.textPrimary)
                Spacer()
                TranscriberPageActions(actions: [
                    TranscriberPageAction(id: "add-to-notes", title: "Add to notes", symbol: "plus"),
                    TranscriberPageAction(id: "copy", title: "Copy", symbol: "doc.on.doc"),
                    TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up"),
                    TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right", emphasis: .tinted),
                ])
            }
            .padding(.leading, 12).frame(height: 48)
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1)
            HStack(spacing: 8) {
                TranscriberIcon(.magnifyingGlass, size: 14).foregroundStyle(TranscriberTheme.textTertiary)
                Text("Find in transcript").font(TranscriberTheme.font(size: 13)).foregroundStyle(TranscriberTheme.textSecondary)
                Spacer()
                HStack(spacing: 4) {
                    Text("All speakers").font(TranscriberTheme.font(size: 12, weight: .medium))
                    TranscriberIcon(.caretDown, size: 10)
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
                .padding(.horizontal, 10).frame(height: 28)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: 6))
                HStack(spacing: 4) {
                    TranscriberIcon(.waveform, size: 12)
                    Text("Follow playback").font(TranscriberTheme.font(size: 12, weight: .medium))
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
                .padding(.leading, 16)
            }
            .padding(.horizontal, 12).frame(height: 44)
            VStack(spacing: 6) {
                transcriptRow(time: "08:24", initials: "JV", name: "Jordan Vale",
                             text: "Let’s keep the old exporter available until the migration is done.", selected: true)
                transcriptRow(time: "08:41", initials: "AQ", name: "Avery Quinn",
                             text: "Okay. I’ll put both paths in the release note, with a sample file.", selected: false)
            }
            .padding(.horizontal, 12).padding(.vertical, 4)
            Spacer(minLength: 0)
            TranscriberActionBar(title: "Transcript", hintLabel: "Copy transcript", hintShortcut: MeetingDetailShortcuts.copy,
                            onHint: {}, hintInk: TranscriberTheme.textPrimary, onAsk: {}, onActions: {}, barHeight: 38)
        }
        .frame(width: 792, height: 240)
        .background(TranscriberTheme.backgroundRaised, in: cardShape)
        .overlay { cardShape.strokeBorder(TranscriberTheme.listBorder, lineWidth: 1) }
        .clipShape(cardShape)
    }

    private func transcriptRow(time: String, initials: String, name: String, text: String, selected: Bool) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 4) {
                TranscriberIcon(.play, size: 10, weight: .state)
                Text(time).font(TranscriberTheme.font(size: 12, weight: .medium)).monospacedDigit()
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, 6).frame(height: 22)
            .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: 6))
            TranscriberAvatar(name: name, size: 24, fontSize: 9)
            Text(name).font(TranscriberTheme.font(size: 12, weight: .medium)).foregroundStyle(TranscriberTheme.textPrimary)
                .frame(width: 92, alignment: .leading)
            Text(text).font(TranscriberTheme.font(size: 14)).foregroundStyle(TranscriberTheme.textPrimary).lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10).frame(height: 42)
        .background(selected ? TranscriberTheme.surfaceSelected : Color.clear, in: RoundedRectangle(cornerRadius: 6))
    }

    private var meetingsCard: some View {
        VStack(spacing: 0) {
            HStack {
                Text("All meetings").font(TranscriberTheme.font(size: 15, weight: .semibold)).foregroundStyle(TranscriberTheme.textPrimary)
                Spacer()
                TranscriberPageActions(actions: [
                    TranscriberPageAction(id: "new-folder", title: "New folder", symbol: "folder.badge.plus"),
                    TranscriberPageAction(id: "move", title: "Move", symbol: "folder"),
                    TranscriberPageAction(id: "copy", title: "Copy notes", symbol: "doc.on.doc"),
                    TranscriberPageAction(id: "export", title: "Export", symbol: "square.and.arrow.up"),
                    TranscriberPageAction(id: "ask", title: "Ask", symbol: "bubble.left.and.bubble.right", emphasis: .tinted),
                ])
            }
            .padding(.leading, 12).frame(height: 48)
            Rectangle().fill(TranscriberTheme.listHairline).frame(height: 1)
            HStack(spacing: 8) {
                TranscriberIcon(.magnifyingGlass, size: 14).foregroundStyle(TranscriberTheme.textTertiary)
                Text("Search meetings and folders…").font(TranscriberTheme.font(size: 13)).foregroundStyle(TranscriberTheme.textSecondary)
                Spacer()
                HStack(spacing: 4) {
                    Text("Last meeting").font(TranscriberTheme.font(size: 12, weight: .medium))
                    TranscriberIcon(.caretDown, size: 10)
                }
                .foregroundStyle(TranscriberTheme.textSecondary)
                .padding(.horizontal, 10).frame(height: 28)
                .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: 6))
                TranscriberSegmentedControl(options: ["Grid", "List", "Panel"], selection: .constant("List"),
                                       accessibilityLabel: "View", selectedKind: .tinted, size: .compact,
                                       title: { _ in "" },
                                       symbol: { $0 == "Grid" ? "square.grid.2x2" : ($0 == "List" ? "list.bullet" : "sidebar.right") },
                                       accessibilityTitle: { $0 })
                    .fixedSize()
            }
            .padding(.horizontal, 12).frame(height: 44)
            VStack(spacing: 0) {
                meetingRow(title: "Quillet beta review", folder: "Product launch", time: "10:23", duration: "32m", selected: true)
                meetingRow(title: "Launch readiness check", folder: "Product launch", time: "09:30", duration: "24m", selected: false)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            Spacer(minLength: 0)
            TranscriberActionBar(title: "All meetings", primaryLabel: "Open meeting", onPrimary: {}, onAsk: {}, onActions: {}, barHeight: 38)
        }
        .frame(width: 792, height: 224)
        .background(TranscriberTheme.backgroundRaised, in: cardShape)
        .overlay { cardShape.strokeBorder(TranscriberTheme.listBorder, lineWidth: 1) }
        .clipShape(cardShape)
    }

    private func meetingRow(title: String, folder: String, time: String, duration: String, selected: Bool) -> some View {
        HStack(spacing: 10) {
            TranscriberIcon(.waveform, size: 14).foregroundStyle(TranscriberTheme.textSecondary)
            Text(title).font(TranscriberTheme.font(size: 14)).foregroundStyle(TranscriberTheme.textPrimary)
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                TranscriberIcon(.folderSimple, size: 12).foregroundStyle(TranscriberTheme.textSecondary)
                Text(folder).font(TranscriberTheme.font(size: 12)).foregroundStyle(TranscriberTheme.textSecondary)
            }
            .frame(width: 118, alignment: .leading)
            HStack(spacing: -4) {
                TranscriberAvatar(name: "Avery Quinn", size: 20, fontSize: 8)
                TranscriberAvatar(name: "Jordan Vale", size: 20, fontSize: 8)
                TranscriberAvatar(name: "Riley Park", size: 20, fontSize: 8)
                Text("+1").font(TranscriberTheme.font(size: 9, weight: .medium)).foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: 20, height: 20).background(TranscriberTheme.listIron, in: Circle())
            }
            .frame(width: 86, alignment: .leading)
            Text(time).font(TranscriberTheme.font(size: 12)).monospacedDigit().foregroundStyle(TranscriberTheme.textSecondary)
            Text(duration).font(TranscriberTheme.font(size: 12)).monospacedDigit().foregroundStyle(TranscriberTheme.textTertiary)
                .frame(width: 30, alignment: .trailing)
        }
        .padding(.horizontal, 10).frame(height: 42)
        .background(selected ? TranscriberTheme.surfaceSelected : Color.clear, in: RoundedRectangle(cornerRadius: 6))
    }
}

/// The fixed aggregate snapshots the Insights renders draw.
enum InsightsBoardFixture {
    static var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = .current
        return value
    }

    private static var now: Date {
        let parts = DateComponents(year: 2026, month: 12, day: 19, hour: 12)
        return calendar.date(from: parts) ?? Date(timeIntervalSince1970: 1_798_761_600)
    }

    private static let barValues = [435, 180, 0, 620, 930, 710, 380, 565, 0, 0, 805, 1040, 480, 630, 395, 145, 0, 745, 925, 1320, 840, 500, 0, 0, 650, 1030, 720, 950, 485, 275]

    private static func activity(_ values: [Int]) -> [InsightsDailyActivity] {
        let start = calendar.startOfDay(for: calendar.date(from: DateComponents(year: 2026, month: 11, day: 20)) ?? now)
        return values.enumerated().map { index, value in
            let date = calendar.date(byAdding: .day, value: index, to: start) ?? start
            return InsightsDailyActivity(date: date, words: value, meetings: 0, meetingWords: 0)
        }
    }

    static let wide: InsightsSnapshot = {
        let selected = InsightsTotals(dictationWords: 15755, dictationSessions: 184, meetingWords: 48360,
                                      meetings: 24, averageWPM: 138, meetingDurationSeconds: 45600)
        let lifetime = InsightsTotals(dictationWords: 58412, dictationSessions: 642, meetingWords: 174620,
                                      meetings: 86, averageWPM: 131, meetingDurationSeconds: 200000)
        return InsightsSnapshot(
            range: .thirtyDays, generatedAt: now, lifetime: lifetime, selected: selected,
            dailyActivity: activity(barValues), currentStreakDays: 6, longestStreakDays: 12, activeDaysInRange: 24,
            dictationWords: [
                InsightsWordFrequency(word: "review", count: 42), InsightsWordFrequency(word: "launch", count: 36),
                InsightsWordFrequency(word: "Quillet", count: 28), InsightsWordFrequency(word: "brief", count: 24),
                InsightsWordFrequency(word: "notes", count: 21),
            ],
            meetingWords: [
                InsightsWordFrequency(word: "design", count: 96), InsightsWordFrequency(word: "release", count: 83),
                InsightsWordFrequency(word: "testing", count: 67), InsightsWordFrequency(word: "Halvik", count: 48),
                InsightsWordFrequency(word: "roadmap", count: 39),
            ],
            appUsage: [
                InsightsUsage(id: "bundle:com.apple.Notes", name: "Notes", sessions: 74, words: 10738),
                InsightsUsage(id: "bundle:com.apple.mail", name: "Mail", sessions: 46, words: 5000),
                InsightsUsage(id: "bundle:com.tinyspeck.slackmacgap", name: "Slack", sessions: 32, words: 3100),
                InsightsUsage(id: "bundle:com.apple.Safari", name: "Safari", sessions: 21, words: 2100),
                InsightsUsage(id: "bundle:com.apple.iCal", name: "Calendar", sessions: 7, words: 700),
                InsightsUsage(id: "bundle:com.apple.MobileSMS", name: "Messages", sessions: 4, words: 400),
            ],
            meetingTypeUsage: [
                InsightsUsage(id: "type:standup", name: "Standup", sessions: 9, words: 5000),
                InsightsUsage(id: "type:design review", name: "Design review", sessions: 6, words: 4000),
                InsightsUsage(id: "type:one-on-one", name: "One-on-one", sessions: 4, words: 2500),
                InsightsUsage(id: "type:planning", name: "Planning", sessions: 3, words: 1800),
                InsightsUsage(id: "type:workshop", name: "Workshop", sessions: 2, words: 1100),
            ]
        )
    }()

    static let firstDictation: InsightsSnapshot = {
        var values = [Int](repeating: 0, count: 30)
        values[29] = 24
        let totals = InsightsTotals(dictationWords: 24, dictationSessions: 1, meetingWords: 0,
                                    meetings: 0, averageWPM: 96, meetingDurationSeconds: 0)
        let first = InsightsFirstDictation(destinationName: "Notes", day: calendar.startOfDay(for: now), words: 24)
        return InsightsSnapshot(
            range: .thirtyDays, generatedAt: now, lifetime: totals, selected: totals,
            dailyActivity: activity(values), currentStreakDays: 1, longestStreakDays: 1, activeDaysInRange: 1,
            dictationWords: [InsightsWordFrequency(word: "today", count: 1)], meetingWords: [],
            appUsage: [InsightsUsage(id: "bundle:com.apple.Notes", name: "Notes", sessions: 1, words: 24)],
            meetingTypeUsage: [], firstDictation: first
        )
    }()
}

/// The line-numbered editor gallery host, which holds the editing binding for the specimen.
private struct GalleryLineNumberedEditor: View {
    @State private var text = "# {{title}}\n\n## Summary\n{{summary}}\n\n## Follow-up owner\n{{owner}}"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TranscriberLineNumberedEditor(text: $text, highlightedLine: 7, minHeight: rem(170),
                                     placeholder: "Empty layout", accessibilityLabel: "Output layout")
                .frame(width: 620)
        }
    }
}

/// A model that never answers, so a chat stays in its streaming state for a picture.
private actor StalledChatGenerator: MeetingTextGenerating {
    func generate(_ request: MeetingTextGenerationRequest) async throws -> String {
        try await Task.sleep(for: .seconds(3_600))
        throw CancellationError()
    }
}
