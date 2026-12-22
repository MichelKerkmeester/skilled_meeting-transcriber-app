// ───────────────────────────────────────────────────────────────
// MODULE: Activity List Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

// MARK: - 1. HELPERS
private enum ActivityFixture {
    static let utc = TimeZone(identifier: "UTC")!
    static let gb = Locale(identifier: "en_GB")
    static let morning = "2025-10-09T09:53:00Z"

    static func dictation(
        _ id: Int64 = 1,
        text: String = "Send the review notes",
        source: String = "dictation",
        app: String? = "Slack",
        trace: ComputerUseTraceRecord? = nil,
        at timestamp: String = morning
    ) -> TimelineEntry {
        .dictation(DictationRecord(id: id, timestamp: timestamp, durationSeconds: 4, rawText: text, appContext: "",
                                   wordCount: 4, source: source, targetAppName: app, computerUseTrace: trace))
    }

    static func meeting(_ id: Int64 = 7, status: MeetingStatus = .completed, minutes: Double = 25) -> TimelineEntry {
        .meeting(MeetingRecord(id: id, title: "Budget review", startTime: morning, durationSeconds: minutes * 60,
                               rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil, status: status))
    }

    static func cotypist(sentences: Int = 1) -> TimelineEntry {
        let acceptances = (0..<sentences).map { CotypistAcceptance(contextBefore: "See you ", text: "tomorrow \($0)") }
        return .cotypist(CotypistSessionRecord(id: 3, timestamp: morning, lastActivityAt: morning, targetAppName: "Mail",
                                               targetAppBundleID: "com.apple.mail", acceptances: acceptances,
                                               wordsAccepted: 2, suggestionsShown: 2, suggestionsAccepted: 1))
    }

    static let trace = ComputerUseTraceRecord(id: 1, dictationID: 1, finalStatus: "done", finalMessage: "", events: [],
                                              createdAt: morning)

    static func row(_ entry: TimelineEntry, showsKind: Bool = true) -> ActivityRow {
        ActivityListLogic.row(for: entry, showsKind: showsKind, locale: gb, timeZone: utc)
    }

    static func ids(_ entry: TimelineEntry, expanded: Bool = false) -> [ActivityActionItem.ID] {
        ActivityActionLogic.items(for: row(entry), entry: entry, isExpanded: expanded).map(\.id)
    }
}

// MARK: - 2. ROWS
@Suite("Activity rows")
struct ActivityRowTests {
    @Test("A dictation is one line: the kind glyph, the text as title, then its app and the time on the right")
    func dictationRow() {
        let row = ActivityFixture.row(ActivityFixture.dictation(text: "Send the\nreview   notes"))
        #expect(row.time == "9:53")
        #expect(row.title == "Send the review notes")
        #expect(row.accessories == [.tag("Slack", .neutral), .text("9:53")])
        #expect(row.icon == .symbol("mic"))
        #expect(row.primary == .copy("Copy"))
        #expect(row.text == "Send the\nreview   notes")
        #expect(row.hasDetails)
    }

    @Test("The Dictations list names only the kinds that are not plain dictations")
    func dictationsHidePlainKind() {
        let plain = ActivityFixture.row(ActivityFixture.dictation(), showsKind: false)
        #expect(plain.accessories == [.tag("Slack", .neutral)])
        #expect(plain.icon == nil)
        let voiceNote = ActivityFixture.row(ActivityFixture.dictation(source: "voice_note", app: nil), showsKind: false)
        #expect(voiceNote.accessories == [.tag("Voice note", .neutral)])
    }

    @Test("In the activity feed the glyph names a dictation's kind, so no kind tag joins the app tag")
    func feedGlyphNamesKind() {
        let voiceNote = ActivityFixture.row(ActivityFixture.dictation(source: "voice_note", app: nil))
        #expect(voiceNote.accessories == [.text("9:53")])
        // The plain waveform is a finished meeting's glyph, so a voice note never borrows it.
        #expect(voiceNote.icon == .symbol("recordingtape"))
        let rewrite = ActivityFixture.row(ActivityFixture.dictation(source: "quil"))
        #expect(rewrite.accessories == [.tag("Slack", .neutral), .text("9:53")])
        #expect(rewrite.icon == .symbol("quote.bubble"))
    }

    @Test("A computer-use run carries its final status and its own glyph; a meeting has no details")
    func runAccessories() {
        #expect(!ActivityFixture.row(ActivityFixture.meeting()).hasDetails)
        let run = ActivityFixture.row(ActivityFixture.dictation(source: "cua", trace: ActivityFixture.trace))
        #expect(run.hasDetails)
        #expect(run.accessories == [.text("Done"), .tag("Slack", .neutral), .text("9:53")])
        #expect(run.icon == .symbol("cursorarrow.click"))
    }

    @Test("A meeting opens on Return and carries its status glyph and tag, then its time and length")
    func meetingRow() {
        let row = ActivityFixture.row(ActivityFixture.meeting(status: .processing))
        #expect(row.primary == .open("Open meeting"))
        #expect(row.text == nil)
        #expect(row.accessories == [.tag("Processing", .warning), .text("9:53"), .text("25m")])
        #expect(row.icon == .symbol("hourglass"))
        let live = ActivityFixture.row(ActivityFixture.meeting(status: .recording, minutes: 0))
        #expect(live.accessories == [.tag("Recording", .destructive), .text("9:53")])
        #expect(live.icon == .symbol("record.circle"))
    }

    @Test("A meeting in the feed looks exactly like the same meeting on the meetings face, folder and count included")
    func feedMeetingMatchesMeetingsRow() {
        let folder = MeetingFolder(id: 4, name: "Client projects", createdAt: ActivityFixture.morning)
        let record = MeetingRecord(id: 7, title: "Budget review", startTime: ActivityFixture.morning, durationSeconds: 1_500,
                                   rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: 4, status: .completed)
        let row = ActivityListLogic.row(for: .meeting(record), matchCount: 3, folders: [folder],
                                        locale: ActivityFixture.gb, timeZone: ActivityFixture.utc)
        #expect(row.icon == MeetingsListLogic.icon(for: record))
        #expect(row.icon == .symbol("waveform"))
        #expect(row.accessories == MeetingsListLogic.accessories(for: record, folderName: "Client projects", matchCount: 3,
                                                                 locale: ActivityFixture.gb, timeZone: ActivityFixture.utc))
        #expect(row.accessories == [.folder("Client projects"), .text("3 matches"), .text("9:53"), .text("25m")])
    }

    @Test("A Cotypist run is titled by its last sentence and copies every sentence")
    func cotypistRow() {
        let one = ActivityFixture.row(ActivityFixture.cotypist())
        #expect(one.title == "See you tomorrow 0")
        #expect(one.accessories == [.text("Mail"), .text("9:53")])
        let three = ActivityFixture.row(ActivityFixture.cotypist(sentences: 3))
        #expect(three.title == "See you tomorrow 2")
        #expect(three.text == "See you tomorrow 0\nSee you tomorrow 1\nSee you tomorrow 2")
    }

    @Test("Rows group by day, newest day and newest entry first, and the selection falls back to the first row")
    func dayGroups() {
        let now = MeetingBrowserLogic.parseDate("2025-10-09T18:00:00Z")!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = ActivityFixture.utc
        let entries = [
            ActivityFixture.dictation(1, at: "2025-10-08T08:00:00Z"),
            ActivityFixture.dictation(2, at: "2025-10-09T08:00:00Z"),
            ActivityFixture.dictation(3, at: "2025-10-09T11:00:00Z"),
        ]
        let groups = ActivityListLogic.dayGroups(entries, now: now, calendar: calendar)
        #expect(groups.map(\.header) == ["Today", "Yesterday"])
        #expect(groups.first?.entries.map(\.id) == ["dictation:3", "dictation:2"])
        let order = groups.flatMap { $0.entries.map(\.id) }
        #expect(ActivityListLogic.effectiveSelection("dictation:2", order: order) == "dictation:2")
        #expect(ActivityListLogic.effectiveSelection("dictation:9", order: order) == "dictation:3")
        #expect(ActivityListLogic.effectiveSelection(nil, order: []) == nil)
    }
}

// MARK: - 3. ACTIONS
@Suite("Activity actions")
struct ActivityActionTests {
    @Test("A dictation copies on Return, pastes on Command-Return, shows itself on Command-Y and lists Delete last, in coral")
    func dictationActions() {
        let entry = ActivityFixture.dictation()
        let items = ActivityActionLogic.items(for: ActivityFixture.row(entry), entry: entry)
        #expect(items.map(\.id) == [.copy, .paste, .details, .delete])
        #expect(items[0].shortcut == .returnKey)
        #expect(items[1].title == "Paste to front app")
        #expect(items[1].shortcut == ActivityShortcuts.paste)
        #expect(items[2].title == "Show details" && items[2].shortcut == ActivityShortcuts.details)
        #expect(items[3].isDestructive && items[3].shortcut == ActivityShortcuts.delete)
        #expect(ActivityActionLogic.deleteConfirmation(for: entry).button == "Delete")
    }

    @Test("An empty dictation cannot be copied or pasted")
    func emptyTextIsDisabled() {
        let entry = ActivityFixture.dictation(text: "")
        let items = ActivityActionLogic.items(for: ActivityFixture.row(entry), entry: entry)
        #expect(items.filter { $0.id == .copy || $0.id == .paste }.allSatisfy { !$0.isEnabled })
    }

    @Test("A computer-use run adds its details on Command-Y and the trace copy; the title follows the expansion")
    func traceActions() {
        let entry = ActivityFixture.dictation(source: "cua", trace: ActivityFixture.trace)
        #expect(ActivityFixture.ids(entry) == [.copy, .paste, .details, .copyTrace, .delete])
        let shown = ActivityActionLogic.items(for: ActivityFixture.row(entry), entry: entry, isExpanded: true)
        #expect(shown.first { $0.id == .details }?.title == "Hide details")
        #expect(shown.first { $0.id == .details }?.shortcut == ActivityShortcuts.details)
    }

    @Test("A meeting only opens: it has no paste and is deleted from its own page")
    func meetingActions() {
        let items = ActivityActionLogic.items(for: ActivityFixture.row(ActivityFixture.meeting()), entry: ActivityFixture.meeting())
        #expect(items.map(\.id) == [.open])
        #expect(items[0].shortcut == .returnKey)
    }

    @Test("A Cotypist run is removed from the activity feed behind a confirmation")
    func cotypistRemoval() {
        let entry = ActivityFixture.cotypist(sentences: 2)
        #expect(ActivityFixture.ids(entry) == [.copy, .paste, .details, .delete])
        #expect(ActivityActionLogic.deleteConfirmation(for: entry).title == "Remove from activity")
    }
}

// MARK: - 4. KEYS
@Suite("Activity keys")
@MainActor
struct ActivityKeyTests {
    private func outcome(
        _ command: TranscriberListCommand,
        focus: TranscriberKeyRouting.Focus = .none,
        chat: Bool = false,
        query: Bool = false,
        rows: Bool = true
    ) -> ActivityKeyLogic.Outcome {
        ActivityKeyLogic.outcome(for: command, focus: focus, chatOpen: chat, hasQuery: query, hasRows: rows)
    }

    @Test("Up and down move the selection and Return runs the row's action, from the search field too")
    func listKeys() {
        #expect(outcome(.moveDown, focus: .singleLineField) == .moveDown)
        #expect(outcome(.moveUp) == .moveUp)
        #expect(outcome(.activate, focus: .singleLineField) == .runPrimary)
    }

    @Test("An empty list leaves the arrows and Return alone")
    func emptyListIgnoresKeys() {
        #expect(outcome(.moveDown, rows: false) == .ignore)
        #expect(outcome(.activate, rows: false) == .ignore)
    }

    @Test("Escape closes the composer first, then clears the search, then is left alone")
    func escapeOrder() {
        #expect(outcome(.escape, chat: true, query: true) == .closeChat)
        #expect(outcome(.escape, query: true) == .clearQuery)
        #expect(outcome(.escape) == .ignore)
    }

    @Test("Command-J reaches the composer from inside it; the other keys stay with the editor")
    func editorKeys() {
        #expect(outcome(.shortcut(ActivityShortcuts.ask), focus: .multiLineEditor) == .toggleChat)
        #expect(outcome(.shortcut(ActivityShortcuts.paste), focus: .multiLineEditor) == .ignore)
        #expect(outcome(.shortcut(ActivityShortcuts.actions)) == .toggleActions)
        #expect(outcome(.shortcut(ActivityShortcuts.paste), focus: .singleLineField) == .action(ActivityShortcuts.paste))
    }

    @Test("Command-Return reads as its own shortcut, never as Return")
    func commandReturnRoutes() {
        let press = TranscriberShortcut(keyCode: 36, characters: "\r", flags: [.command])
        #expect(press == ActivityShortcuts.paste)
        #expect(TranscriberKeyRouting.command(for: ActivityShortcuts.paste, focus: .singleLineField, menuOwnsShortcut: false)
                == .shortcut(ActivityShortcuts.paste))
        #expect(ActivityShortcuts.paste.label == "⌘↵")
        #expect(ActivityShortcuts.details.label == "⌘Y")
    }

    @Test("The list keys are free in the app menu, and the menu check sees Return keys")
    func keysAvoidTheMenuBar() {
        let menu = AppDelegate().standardMenus().mainMenu
        for shortcut in ActivityShortcuts.listShortcuts {
            #expect(!shortcut.isOwned(by: menu), "\(shortcut.label) belongs to a menu item")
        }
        #expect(Set(ActivityShortcuts.listShortcuts).count == ActivityShortcuts.listShortcuts.count)
        let probe = NSMenu()
        let send = NSMenuItem(title: "Send", action: nil, keyEquivalent: "\r")
        send.keyEquivalentModifierMask = .command
        probe.addItem(send)
        #expect(ActivityShortcuts.paste.isOwned(by: probe))
        #expect(!TranscriberShortcut.returnKey.isOwned(by: probe))
    }
}

// MARK: - 5. HEADER, NOTICE AND PASTE
@Suite("Activity header and notice")
struct ActivityHeaderTests {
    private let dictation = DictationStats(totalWords: 18_240, totalSessions: 312, averageWordsPerSession: 58.4,
                                           averageWPM: 142, currentStreakDays: 6, longestStreakDays: 19)
    private let meetings = MeetingStats(totalWords: 96_300, totalMeetings: 41, averageWPM: 151)

    @Test("The stat tiles become one line of figures, each opening its Insights section")
    func statsLine() {
        let stats = ActivityStatsLogic.stats(dictation: dictation, meetings: meetings, showsMeetings: true)
        #expect(stats.map(\.text) == ["6 day streak", "18.2k words dictated", "142 avg WPM", "41 meetings"])
        #expect(stats.map(\.value) == ["6", "18.2k", "142", "41"])
        #expect(stats.map(\.section) == [.streak, .words, .pace, .meetings])
        #expect(ActivityStatsLogic.stats(dictation: dictation, meetings: meetings, showsMeetings: false).count == 3)
    }

    @Test("One word and one meeting read in the singular")
    func singularStats() {
        let one = DictationStats(totalWords: 1, totalSessions: 1, averageWordsPerSession: 1, averageWPM: 0,
                                 currentStreakDays: 0, longestStreakDays: 0)
        let stats = ActivityStatsLogic.stats(dictation: one, meetings: MeetingStats(totalWords: 0, totalMeetings: 1, averageWPM: 0),
                                             showsMeetings: true)
        #expect(stats.map(\.text) == ["0 day streak", "1 word dictated", "0 avg WPM", "1 meeting"])
    }

    @Test("A failed iCloud sync leads on the list screens; then Dictations carries the formatting notice first, then the sync notice")
    func noticeOrder() {
        // A failed iCloud sync shows first on the two list screens, and nowhere else.
        #expect(ActivityNotice.current(tab: .meetings, formattingInvited: true, syncInvited: true) == nil)
        #expect(ActivityNotice.current(tab: .meetings, formattingInvited: false, syncInvited: false, iCloudFailed: true) == .iCloudFailed)
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: true, syncInvited: true, iCloudFailed: true) == .iCloudFailed)
        #expect(ActivityNotice.current(tab: .settings, formattingInvited: false, syncInvited: false, iCloudFailed: true) == nil)
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: true, syncInvited: true) == .formatting)
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: false, syncInvited: true) == .sync)
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: false, syncInvited: false) == nil)
        #expect(ActivityNotice.current(tab: .meetings, formattingInvited: true, syncInvited: true) == nil)
    }

    @Test("A dismissed or finished invitation stays closed, from the saved config")
    func dismissalPersists() throws {
        var config = AppConfig()
        config.onboardingUseCase = OnboardingUseCase.dictation.rawValue
        #expect(ActivityNotice.formattingInvited(config))
        config.dictationFormattingSetupDismissed = true
        config.showIOSCompanionPrompt = false
        let reloaded = try JSONDecoder().decode(AppConfig.self, from: JSONEncoder().encode(config))
        #expect(!ActivityNotice.formattingInvited(reloaded))
        #expect(!ActivityNotice.syncInvited(reloaded))
        var configured = AppConfig()
        configured.onboardingUseCase = OnboardingUseCase.dictation.rawValue
        configured.dictationAppFormattingRules = [DictationAppFormattingRule(bundleID: "com.apple.mail", appName: "Mail")]
        #expect(!ActivityNotice.formattingInvited(configured))
    }

    @Test("Paste waits for another app to be in front")
    func pasteTarget() {
        #expect(FrontAppPastePolicy.canPaste(into: "com.apple.mail", ownBundleID: "com.skilled.transcriber"))
        #expect(!FrontAppPastePolicy.canPaste(into: "com.skilled.transcriber", ownBundleID: "com.skilled.transcriber"))
        #expect(!FrontAppPastePolicy.canPaste(into: nil, ownBundleID: "com.skilled.transcriber"))
    }
}

// MARK: - 6. LIBRARY PAGE BEHAVIOR
extension ActivityRowTests {
    @Test("Every Dictations search occurrence uses the shared highlight and one fixed trailing count")
    func dictationMatchesHighlightEveryOccurrence() {
        let text = "The theme is the theatre"
        let terms = TranscriberSearchHighlightLogic.terms(in: "the")
        let entry = ActivityFixture.dictation(text: text)
        let row = ActivityListLogic.row(for: entry, showsKind: false, matchCount: 4, searchTerms: terms,
                                        locale: ActivityFixture.gb, timeZone: ActivityFixture.utc)
        #expect(row.searchTerms == terms)
        #expect(row.fixedMatchCount == 4)
        // The Dictations list draws the count in its fixed trailing column, never in the
        // accessories, so the app chip stays exactly where it is and no text matches the count.
        #expect(row.accessories == [.tag("Slack", .neutral)])
        #expect(!row.accessories.contains(.text("4 matches")))
        let feed = ActivityListLogic.row(for: entry, showsKind: true, matchCount: 4, searchTerms: terms,
                                         locale: ActivityFixture.gb, timeZone: ActivityFixture.utc)
        #expect(feed.fixedMatchCount == nil)
        #expect(feed.accessories.contains(.text("4 matches")))
        let count = TranscriberSearchHighlightLogic.occurrenceCount(in: text, terms: terms)
        #expect(count == 4)
        let attributed = TranscriberSearchHighlightLogic.attributed(text, terms: terms)
        let tintedRuns = attributed.runs.filter { $0.backgroundColor == TranscriberTheme.searchHighlight }
        #expect(tintedRuns.count == count)
    }

    @Test("A changing match count sits in one fixed column and never shifts the app chips")
    func dictationMatchCountsDoNotShiftAppChips() {
        let entry = ActivityFixture.dictation(text: "Send the review notes")
        let one = ActivityListLogic.row(for: entry, showsKind: false, matchCount: 1, searchTerms: ["the"],
                                        locale: ActivityFixture.gb, timeZone: ActivityFixture.utc)
        let many = ActivityListLogic.row(for: entry, showsKind: false, matchCount: 12, searchTerms: ["the"],
                                         locale: ActivityFixture.gb, timeZone: ActivityFixture.utc)
        #expect(one.accessories == many.accessories)
        #expect(one.accessories == [.tag("Slack", .neutral)])
        #expect(!one.accessories.contains(.text("1 match")))
        #expect(!many.accessories.contains(.text("12 matches")))
        #expect(one.fixedMatchCount == 1 && many.fixedMatchCount == 12)
        #expect(TranscriberMatchCount.label(1) == "1 match")
        #expect(TranscriberMatchCount.label(12) == "12 matches")
        #expect(ActivityListLogic.matchCountColumnWidth > 0)
    }
}

extension ActivityActionTests {
    @Test("The Dictations panel names the selected time and source and the paste destination")
    func dictationPanelNamesTimeSourceAndDestination() {
        let entry = ActivityFixture.dictation(text: "Send the launch notes", app: "Notes",
                                              at: "2025-10-09T16:42:00Z")
        let row = ActivityFixture.row(entry)
        let now = MeetingBrowserLogic.parseDate("2025-10-09T18:00:00Z")!
        let header = ActivityPanelLogic.selectionHeader(row: row, entry: entry, now: now,
                                                        locale: ActivityFixture.gb, timeZone: ActivityFixture.utc)
        #expect(header == "Today at 16:42 · Notes")
        let items = ActivityActionLogic.items(for: row, entry: entry, pasteDestination: "Mail")
        #expect(items.first { $0.id == .paste }?.title == "Paste into Mail")
        #expect(PasteDestinationLogic.actionTitle(destinationName: "Mail") == "Paste into Mail")
        #expect(PasteDestinationLogic.actionTitle(destinationName: nil) == "Paste to front app")
        #expect(PasteDestinationLogic.actionTitle(destinationName: "   ") == "Paste to front app")
    }

    @Test("Setup commands group one level down under Setup in the Dictations actions")
    @MainActor
    func dictationSetupGroupsCommands() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let database = DictationStore(databaseURL: root.appendingPathComponent("test.db"))
        try database.migrateIfNeeded()
        let store = makeTestConfigStore(supportDirectory: root)
        store.save(AppConfig())
        let controller = TranscriberController(runtime: .init(repoRoot: root, menuIcon: nil, appIcon: nil, bundlePath: nil),
                                          dictationStore: database, configStore: store)
        let view = DictationsView(appState: controller.appState, controller: controller)
        let actions = view.screenActions(selectedFilter: .all)
        #expect(actions.contains { $0.title == "App formatting…" } == false)
        #expect(actions.contains { $0.title == "Set up iCloud sync…" } == false)
        let setup = try #require(actions.first { $0.id == "setup" })
        #expect(setup.title == "Setup")
        #expect(setup.children?.count == 1)
        #expect(setup.children?.first?.actions.map(\.title) == ["App formatting…", "Set up iCloud sync…"])
        #expect(setup.children?.first?.actions.map(\.id) == ["formatting", "icloud-sync"])
    }

    @Test("The action panel centers its selected row so the last command is never a sliver")
    @MainActor
    func dictationPanelScrollsWholeRows() async throws {
        try await expectRenderedActionPanelCentersSelection()
    }
}

extension ActivityHeaderTests {
    @Test("The Dictations header names the period and the search count separates occurrences from dictations")
    func dictationsHeaderNamesThePeriod() {
        #expect(HistoryDateFilter.lastWeek.label == "Last week")
        #expect(HistoryDateFilter.all.label == "All time")
        #expect(ActivityListLogic.searchCountLabel(matches: 15, records: 13) == "15 matches in 13 dictations")
        #expect(ActivityListLogic.searchCountLabel(matches: 1, records: 1) == "1 match in 1 dictation")
        #expect(ActivityListLogic.searchCountLabel(matches: 0, records: 3) == nil)
        #expect(ActivityListLogic.barCountLabel(shown: 13, total: 32, searching: true) == "13 of 32 dictations")
        #expect(ActivityListLogic.barCountLabel(shown: 32, total: 32, searching: false) == "32 dictations")
    }

    @Test("A dismissed setup tip stays hidden for the session and leaves the notice slot quiet")
    func dismissedSetupTipStaysHiddenForSession() {
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: true, syncInvited: true,
                                       sessionSuppressed: true) == nil)
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: true, syncInvited: true) == .formatting)
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: false, syncInvited: true) == .sync)
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: false, syncInvited: false) == nil)
        #expect(ActivityNotice.current(tab: .dictations, formattingInvited: true, syncInvited: true,
                                       iCloudFailed: true, sessionSuppressed: true) == .iCloudFailed)
        #expect(ActivityNotice.current(tab: .meetings, formattingInvited: true, syncInvited: true,
                                       iCloudFailed: true) == .iCloudFailed)
        var config = AppConfig()
        #expect(ActivityNotice.formattingInvited(config))
        config.dictationFormattingSetupDismissed = true
        #expect(!ActivityNotice.formattingInvited(config))
    }
}
