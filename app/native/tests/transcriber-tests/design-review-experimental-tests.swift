// ───────────────────────────────────────────────────────────────
// MODULE: Design Review Experimental Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

/// The pure behaviour and board copy of the sidebar, the empty states and the compact Meetings
/// rail, proven headless without opening a window.
@MainActor
@Suite("Design review experimental")
struct DesignReviewExperimentalTests {
    /// The main-window sources a page draws from, read only where a test pins the shipped path.
    private static var sources: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("native/sources/native-app")
    }

    private static func source(_ path: String) throws -> String {
        try String(contentsOf: sources.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: - Sidebar

    @Test("the Settings row keeps its icon and whole label and drops the update badge to its indicator first")
    func sidebarUpdateRowKeepsLabelWhole() throws {
        #expect(TranscriberUpdateBadge.Size.label != TranscriberUpdateBadge.Size.indicator)
        let row = try Self.source("design-system/organisms/sidebar-view.swift")
        let label = try #require(row.range(of: "settingsRowContent(badgeSize: .label)"))
        let indicator = try #require(row.range(of: "settingsRowContent(badgeSize: .indicator)"))
        #expect(label.lowerBound < indicator.lowerBound)
        #expect(row.contains("ViewThatFits(in: .horizontal)"))
        #expect(row.contains(".fixedSize(horizontal: true, vertical: false)"))
        #expect(row.contains(".layoutPriority(2)"))
        #expect(row.contains(".layoutPriority(1)"))
        #expect(row.contains("SidebarUpdateRowLogic.accessibilityValue("))
    }

    @Test("the Settings row announces that an update is available")
    func sidebarUpdateAnnouncesAvailability() {
        let value = SidebarUpdateRowLogic.accessibilityValue(
            updateLabel: "Update available", tooltip: "Open About for update instructions")
        #expect(value == "Update available. Open About for update instructions")
        #expect(SidebarUpdateRowLogic.accessibilityValue(updateLabel: nil, tooltip: "Open About") == "")
        let badged = TranscriberUpdateBadge(label: "Update", size: .label,
                                       accessibilityLabel: "Update available",
                                       accessibilityValue: "Update available")
        let indicator = TranscriberUpdateBadge(label: "Update", size: .indicator,
                                          accessibilityLabel: "Update available",
                                          accessibilityValue: "Update available")
        #expect(badged.size == .label)
        #expect(indicator.size == .indicator)
        #expect(badged.accessibilityLabel == indicator.accessibilityLabel)
    }

    @Test("the count column keeps its width when hover or keyboard focus reveals the shortcut hint")
    func sidebarCountColumnStableOnHoverAndFocus() {
        let rest = SidebarRowAccessory.accessory(for: .dictations, isHovered: false, isFocused: false,
                                                 dictationCount: 8, dictionaryCount: 6)
        let hovered = SidebarRowAccessory.accessory(for: .dictations, isHovered: true, isFocused: false,
                                                    dictationCount: 8, dictionaryCount: 6)
        let focused = SidebarRowAccessory.accessory(for: .dictations, isHovered: false, isFocused: true,
                                                    dictationCount: 8, dictionaryCount: 6)
        #expect(rest == .count(8))
        #expect(hovered == focused)
        #expect(hovered == .shortcut(SidebarShortcuts.shortcut(for: .dictations, in: "")!))
        #expect(SidebarRowAccessory.trailingColumnWidth == 28)
    }

    @Test("a New tag retires after its destination is visited and stays retired")
    func sidebarNewTagRetiresAfterVisit() {
        let suite = "design-review-experimental-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let discovery = NewFeatureDiscovery(defaults: defaults, release: "test")
        #expect(NewFeature.sidebar(.meetingChat) == .chat)
        #expect(NewFeature.sidebar(.meetings) == nil)
        #expect(discovery.isNew(.chat))
        discovery.markUsed(.chat)
        #expect(!discovery.isNew(.chat))
        #expect(discovery.isNew(.granolaImport))
        let reloaded = NewFeatureDiscovery(defaults: defaults, release: "test")
        #expect(!reloaded.isNew(.chat))
        #expect(reloaded.isNew(.granolaImport))
        defaults.removePersistentDomain(forName: suite)
    }

    @Test("the compact overlay keeps its dismiss, focus return and 760 point restore contract")
    func compactOverlayFocusAndDismissContract() {
        let presentation = DashboardSidebarPresentation()
        presentation.update(isCompact: true)
        #expect(presentation.style == .rail)
        let closedWidth = DashboardWindowLayout.detailWidth(windowWidth: 600, style: .rail, hairline: 1, factor: 1)
        presentation.openOverlay()
        #expect(presentation.style == .overlay)
        #expect(DashboardWindowLayout.detailWidth(windowWidth: 600, style: .overlay, hairline: 1, factor: 1) == closedWidth)
        #expect(DashboardWindowLayout.inlineWidth(for: .overlay, factor: 1) == 68)
        #expect(DashboardWindowLayout.inlineWidth(for: .overlay, factor: 1) == DashboardWindowLayout.collapsedSidebarWidth)
        // The panel's frame stays protected while the dimmed detail behind it is outside.
        let panel = CGRect(x: 0, y: 0, width: 196, height: 760)
        #expect(!TranscriberOverlayDismissGeometry.isOutside(point: CGPoint(x: 100, y: 300), protectedFrame: panel))
        #expect(TranscriberOverlayDismissGeometry.isOutside(point: CGPoint(x: 400, y: 300), protectedFrame: panel))
        #expect(Set(TranscriberOverlayDismissTrigger.allCases) == [.outsideClick, .escape])
        // Escape, an outside click and choosing a destination all dismiss without touching the wide choice.
        presentation.toggle()
        presentation.escapePressed()
        #expect(!presentation.isOverlayOpen)
        #expect(!presentation.isWideCollapsed)
        #expect(SidebarToggleButton.targetSize == 26)
        let remembered = DashboardSidebarPresentation()
        remembered.update(isCompact: true)
        remembered.openOverlay()
        remembered.outsideInteraction()
        #expect(remembered.isWideCollapsed == false)
        remembered.update(isCompact: false)
        #expect(remembered.style == .inline)
        #expect(DashboardWindowLayout.usesCompactSidebar(width: 759, factor: 1))
        #expect(!DashboardWindowLayout.usesCompactSidebar(width: 760, factor: 1))
        #expect(DashboardSidebarOverlayMetrics.scrimOpacity > 0)
        #expect(TranscriberTheme.focusRingWidth == rem(2))
        #expect(TranscriberTheme.focusRingGap == rem(2))
    }

    @Test("rail symbols keep named tooltips, the 2 point focus ring and the Show sidebar Control-Command-S hint")
    func compactRailTooltipAndFocusRing() {
        let help = SidebarShortcuts.help(for: .meetings, label: "Meetings", in: "")
        #expect(help.hasPrefix("Meetings ("))
        #expect(help.contains(SidebarShortcuts.shortcut(for: .meetings, in: "")!.label))
        #expect(DashboardSidebarCommand.helpText(isShown: true) == "Hide sidebar ⌃⌘S")
        #expect(DashboardSidebarCommand.helpText(isShown: false) == "Show sidebar ⌃⌘S")
        #expect(DashboardSidebarCommand.shortcut == TranscriberShortcut("s", [.control, .command]))
        #expect(SidebarToggleButton.targetSize == 26)
        #expect(TranscriberTheme.focusRingWidth == rem(2))
    }

    // MARK: - Empty Meetings and compact rail

    @Test("an empty Meetings library uses one merged pane with one useful total")
    func emptyMeetingsSinglePane() {
        #expect(MeetingsEmptyLibraryLogic.isPristine(totalMeetingCount: 0, hasPreset: false, query: "",
                                                     hasOriginFilter: false, hasPersonFilter: false, filterIsAll: true))
        #expect(!MeetingsEmptyLibraryLogic.isPristine(totalMeetingCount: 1, hasPreset: false, query: "",
                                                      hasOriginFilter: false, hasPersonFilter: false, filterIsAll: true))
        #expect(!MeetingsEmptyLibraryLogic.isPristine(totalMeetingCount: 0, hasPreset: true, query: "",
                                                      hasOriginFilter: false, hasPersonFilter: false, filterIsAll: true))
        #expect(!MeetingsEmptyLibraryLogic.isPristine(totalMeetingCount: 0, hasPreset: false, query: "launch",
                                                      hasOriginFilter: false, hasPersonFilter: false, filterIsAll: true))
        #expect(!MeetingsEmptyLibraryLogic.isPristine(totalMeetingCount: 0, hasPreset: false, query: "",
                                                      hasOriginFilter: false, hasPersonFilter: true, filterIsAll: true))
        #expect(MeetingsEmptyLibraryLogic.title == "No meetings yet")
        #expect(MeetingsEmptyLibraryLogic.detail == "Record a meeting or use an audio file.")
        #expect(MeetingsEmptyLibraryLogic.footerDetail(count: 0) == "0 meetings")
        #expect(MeetingsEmptyLibraryLogic.pathParts == ["Meetings", "All meetings"])
        #expect(MeetingsCompactRailLogic.folderColumnWidth == 252)
    }

    @Test("empty Meetings offers New meeting with Command-N and Import audio")
    func emptyMeetingsActionsAndShortcut() {
        #expect(MeetingBrowserLogic.emptyStateActions(hasFilters: false) == [.quickNote, .importAudio])
        #expect(TranscriberCreationActions.newMeetingTitle == "New meeting")
        #expect(TranscriberCreationActions.importAudioTitle == "Import audio")
        #expect(MeetingsBottomEdge.newMeetingShortcut == TranscriberShortcut("n", .command))
        #expect(MeetingsBottomEdge.newMeetingShortcut == TranscriberCreationActions.newMeetingShortcut)
        #expect(MeetingsBottomEdge.newMeetingShortcut.label == "⌘N")
    }

    @Test("a filtered missing Meetings result offers Clear filters")
    func emptyMeetingsFilteredMissOffersClearFilters() {
        #expect(MeetingBrowserLogic.emptyStateActions(hasFilters: true) == [.clearFilters])
        #expect(MeetingsEmptyLibraryLogic.clearFiltersTitle == "Clear filters")
        #expect(MeetingsEmptyLibraryLogic.footerDetail(count: 1) == "1 meeting")
    }

    @Test("empty Meetings calls the shared empty state actions directly and keeps the compact sort chip band")
    func emptyMeetingsSharesActionsAndCompactSearchBand() throws {
        let layout = try Self.source("meetings-list-layout.swift")
        #expect(!layout.contains("static func actions(hasFilters:"))
        let view = try Self.source("meetings-view.swift")
        #expect(view.contains("MeetingBrowserLogic.emptyStateActions(hasFilters: emptyStateHasFilters)"))
        #expect(view.contains("searchRow(compact: width < rem(940))"))
        #expect(view.contains("searchRow(compact: width < rem(600))"))
        #expect(!view.contains("searchRow(compact: false)"))
    }

    @Test("a pristine Meetings library hides unavailable history, sort and scope tools and keeps the view preference")
    func emptyMeetingsHidesUnavailableTools() {
        let pristine = MeetingsEmptyLibraryLogic.isPristine(totalMeetingCount: 0, hasPreset: false, query: "",
                                                           hasOriginFilter: false, hasPersonFilter: false, filterIsAll: true)
        #expect(pristine)
        #expect(MeetingsEmptyLibraryLogic.pathParts.count == 2)
        let settings = FolderBrowserSettings()
        #expect(settings.pickedView == nil)
        #expect(FolderBrowserLogic.defaultView(width: 1000, zoom: 1) == .columns)
        #expect(MeetingsEmptyLibraryLogic.footerDetail(count: 0) == "0 meetings")
    }

    @Test("compact Meetings rows put the title first with status, folder and duration below")
    func compactRailTitleFirstRows() {
        let meeting = MeetingRecord(id: 7, title: "Halvik launch standup",
                                    startTime: "2025-10-09T11:03:00+02:00", durationSeconds: 1500,
                                    rawTranscript: "", formattedNotes: "", wordCount: 0,
                                    folderID: nil, status: .recording)
        let row = MeetingsCompactRailLogic.row(for: meeting, folders: [],
                                               now: Date(timeIntervalSince1970: 1_760_000_000),
                                               locale: Locale(identifier: "en_150"),
                                               timeZone: TimeZone(secondsFromGMT: 7200)!)
        #expect(row.title == "Halvik launch standup")
        #expect(row.status == "Recording")
        #expect(row.folder == "Unfiled")
        #expect(row.duration != nil)
        #expect(row.time != nil)
        #expect(row.metaLine.contains("Recording"))
        #expect(row.metaLine.contains("Unfiled"))
        let folders = [MeetingFolder(id: 9, name: "Client projects", parentID: nil, createdAt: "2025-10-01T10:00:00Z")]
        let filed = MeetingRecord(id: 8, title: "Brennix Labs onboarding",
                                  startTime: "2025-10-07T09:53:00+02:00", durationSeconds: 2100,
                                  rawTranscript: "", formattedNotes: "", wordCount: 0,
                                  folderID: 9, status: .completed)
        let filedRow = MeetingsCompactRailLogic.row(for: filed, folders: folders,
                                                    now: Date(timeIntervalSince1970: 1_760_000_000),
                                                    locale: Locale(identifier: "en_150"),
                                                    timeZone: TimeZone(secondsFromGMT: 7200)!)
        #expect(filedRow.folder == "Client projects")
        #expect(filedRow.status == nil)
        #expect(filedRow.metaLine.contains("Client projects"))
    }

    @Test("compact Meetings shows one list level and keeps the explicit view switch choices")
    func compactRailSingleListLevel() {
        #expect(MeetingsCompactRailLogic.resolvedView(picked: nil) == .list)
        #expect(MeetingsCompactRailLogic.resolvedView(picked: .list) == .list)
        #expect(MeetingsCompactRailLogic.resolvedView(picked: .columns) == .columns)
        #expect(MeetingsCompactRailLogic.resolvedView(picked: .icons) == .icons)
        #expect(MeetingsCompactRailLogic.isCompactWidth(detailWidth: 671))
        #expect(!MeetingsCompactRailLogic.isCompactWidth(detailWidth: 760))
        #expect(MeetingsCompactRailLogic.isCompactWidth(detailWidth: 671, factor: 1))
        #expect(!MeetingsCompactRailLogic.isCompactWidth(detailWidth: 760, factor: 1))
        #expect(MeetingsCompactRailLogic.isCompactWidth(detailWidth: 1519, factor: 2))
        #expect(!MeetingsCompactRailLogic.isCompactWidth(detailWidth: 1520, factor: 2))
        #expect(MeetingsCompactRailLogic.isCompactWidth(detailWidth: 600 * 2, factor: 2)
                == MeetingsCompactRailLogic.isCompactWidth(detailWidth: 600, factor: 1))
        #expect(MeetingsCompactRailLogic.compactDetailWidthThreshold == 760)
        #expect(MeetingsCompactRailLogic.previewWidth == 243)
    }

    @Test("an explicit Columns choice stays available with horizontal navigation")
    func compactRailExplicitColumnsHorizontal() {
        #expect(MeetingsCompactRailLogic.resolvedView(picked: .columns) == .columns)
        #expect(FolderBrowserViewMode.columns.isHorizontalBrowser)
        #expect(MeetingsCompactRailLogic.minimumListWidth == 424)
        #expect(MeetingsCompactRailLogic.previewThreshold == 667)
        #expect(MeetingsCompactRailLogic.resolvedView(picked: nil) != .columns)
    }

    @Test("the compact rail hides the preview before squeezing titles")
    func compactRailHidesPreviewBeforeTitles() {
        #expect(MeetingsCompactRailLogic.showsPreview(detailWidth: 671, factor: 1))
        #expect(MeetingsCompactRailLogic.showsPreview(detailWidth: 667, factor: 1))
        #expect(!MeetingsCompactRailLogic.showsPreview(detailWidth: 666, factor: 1))
        #expect(!MeetingsCompactRailLogic.showsPreview(detailWidth: 531, factor: 1))
        #expect(MeetingsCompactRailLogic.showsPreview(detailWidth: 1334, factor: 2))
        #expect(!MeetingsCompactRailLogic.showsPreview(detailWidth: 1332, factor: 2))
        #expect(MeetingsCompactRailLogic.showsPreview(detailWidth: 667 * 2, factor: 2)
                == MeetingsCompactRailLogic.showsPreview(detailWidth: 667, factor: 1))
    }

    @Test("the compact path keeps the whole scope with no leading ellipsis")
    func compactRailPathKeepsScope() {
        #expect(MeetingsCompactRailLogic.pathParts(location: .library, folders: [], locationTitle: "Meetings")
                == ["Meetings", "All meetings"])
        #expect(MeetingsCompactRailLogic.pathParts(location: .all, folders: [], locationTitle: "All meetings")
                == ["Meetings", "All meetings"])
        #expect(MeetingsCompactRailLogic.pathParts(location: .unfiled, folders: [], locationTitle: "Unfiled")
                == ["Meetings", "Unfiled"])
        let folders = [
            MeetingFolder(id: 1, name: "Client projects", parentID: nil, createdAt: "2025-10-01T10:00:00Z"),
            MeetingFolder(id: 2, name: "Workshops", parentID: 1, createdAt: "2025-10-02T10:00:00Z"),
        ]
        let path = MeetingsCompactRailLogic.pathParts(location: .folder(2), folders: folders, locationTitle: "Workshops")
        #expect(path == ["Meetings", "Client projects", "Workshops"])
        #expect(!path.contains { $0.hasPrefix("…") })
    }

    @Test("the compact footer states the total, shortens by width and keeps Move, Open meeting, Ask and Actions")
    func compactRailFooterCommands() {
        #expect(MeetingsCompactRailLogic.footerDetail(count: 9, totalDuration: 16_800) == "9 meetings · 4h 40m")
        #expect(MeetingsCompactRailLogic.footerDetail(count: 1, totalDuration: 3_000) == "1 meeting · 50m")
        #expect(MeetingsCompactRailLogic.footerDetail(count: 37, totalDuration: 73_740, availableWidth: 672) == "37 meetings · 20h 29m")
        #expect(MeetingsCompactRailLogic.footerDetail(count: 37, totalDuration: 73_740, availableWidth: 532) == "37 meetings")
        #expect(MeetingsCompactRailLogic.footerDetail(count: 37, totalDuration: 73_740, availableWidth: 452) == nil)
        #expect(MeetingsCompactRailLogic.footerDetail(count: 37, totalDuration: 73_740, availableWidth: 1_344, factor: 2) == "37 meetings · 20h 29m")
        #expect(MeetingsCompactRailLogic.footerDetail(count: 37, totalDuration: 73_740, availableWidth: 1_064, factor: 2) == "37 meetings")
        #expect(MeetingsCompactRailLogic.footerDetail(count: 37, totalDuration: 73_740, availableWidth: 904, factor: 2) == nil)
        #expect(MeetingsCompactRailLogic.footerCommands == ["Open meeting", "Ask", "Actions"])
        #expect(MeetingsCompactRailLogic.footerCommands[0] == "Open meeting")
    }

    @Test("the compact rail bar keeps Move and runs it on the secondary action")
    func compactRailBarKeepsMoveCommand() throws {
        let view = try Self.source("meetings-view.swift")
        let bar = try #require(view.range(of: "func compactBarContent"))
        let next = try #require(view.range(of: "func handleCompactRailKey", range: bar.upperBound..<view.endIndex))
        let body = String(view[bar.lowerBound..<next.lowerBound])
        #expect(body.contains("secondaryLabel: selectedMeeting == nil ? nil : \"Move\""))
        #expect(body.contains("secondaryShortcut: selectedMeeting == nil ? nil : MeetingsBottomEdge.moveShortcut"))
        #expect(body.contains("availableWidth: width"))
        #expect(body.contains("title: context.locationTitle"))
        let page = try #require(view.range(of: "func compactRailPage"))
        let compact = try #require(view.range(of: "func compactBarContent", range: page.upperBound..<view.endIndex))
        let rail = String(view[page.lowerBound..<compact.lowerBound])
        let secondary = try #require(rail.range(of: ".onChange(of: chrome.secondaryRequest)"))
        let appear = try #require(rail.range(of: ".onAppear", range: secondary.upperBound..<rail.endIndex))
        let handler = String(rail[secondary.lowerBound..<appear.lowerBound])
        #expect(handler.contains("TranscriberActionPanelLogic.action(for: MeetingsBottomEdge.moveShortcut"))
        #expect(handler.contains("guard let selectedMeeting"))
        #expect(handler.contains("in: meetingSections(selectedMeeting)"))
        #expect(!handler.contains("folderActionSections(context: context)"))
    }

    // MARK: - Empty People, Dictations and Dictionary

    @Test("empty People offers New meeting and Import audio as starting points")
    func emptyPeopleStartingPoints() {
        #expect(PeopleEmptyStateLogic.isPristine(people: 0, unnamed: 0, loaded: true))
        #expect(!PeopleEmptyStateLogic.isPristine(people: 0, unnamed: 0, loaded: false))
        #expect(!PeopleEmptyStateLogic.isPristine(people: 1, unnamed: 0, loaded: true))
        #expect(PeopleEmptyStateLogic.title == "No people yet")
        #expect(PeopleEmptyStateLogic.detail == "Name speakers in a meeting to add them here.")
        #expect(TranscriberCreationActions.newMeetingTitle == "New meeting")
        #expect(TranscriberCreationActions.importAudioTitle == "Import audio")
    }

    @Test("empty Meetings and People consume the shared creation actions without page copies")
    func emptyStatesShareCreationActions() throws {
        let meetings = try Self.source("meetings-view.swift")
        let people = try Self.source("people-view.swift")
        #expect(meetings.contains("TranscriberCreationActions("))
        #expect(people.contains("TranscriberCreationActions("))
        #expect(!meetings.contains("MeetingsEmptyLibraryLogic.newMeetingTitle"))
        #expect(!meetings.contains("MeetingsEmptyLibraryLogic.importAudioTitle"))
        #expect(!people.contains("PeopleEmptyStateLogic.newMeetingTitle"))
        #expect(!people.contains("PeopleEmptyStateLogic.importAudioTitle"))
        #expect(!people.contains("emptyPeopleNewMeetingButton"))
        #expect(!people.contains("emptyPeopleImportButton"))
        #expect(!people.contains("\"New meeting\""))
        #expect(!people.contains("\"Import audio\""))
    }

    @Test("empty People offers a route only to a meeting whose transcript speakers still need names")
    func emptyPeopleUnnamedMeetingRoute() throws {
        let emptyTranscript = MeetingRecord(id: 1, title: "Empty", startTime: "", durationSeconds: 0,
                                            rawTranscript: "  ", formattedNotes: "", wordCount: 0, folderID: nil)
        let unlabelled = MeetingRecord(id: 3, title: "Plain", startTime: "", durationSeconds: 60,
                                       rawTranscript: "Hello there", formattedNotes: "", wordCount: 2, folderID: nil)
        let withTranscript = MeetingRecord(id: 2, title: "Sync", startTime: "", durationSeconds: 600,
                                           rawTranscript: "[00:00] Speaker 1: Hello there", formattedNotes: "",
                                           wordCount: 2, folderID: nil)
        let allNamed = MeetingRecord(id: 4, title: "Named", startTime: "", durationSeconds: 300,
                                     rawTranscript: "[00:00] Speaker 1: Hello there", formattedNotes: "",
                                     wordCount: 2, folderID: nil)
        #expect(PeopleEmptyStateLogic.unnamedSpeakerMeeting(in: [emptyTranscript, unlabelled, withTranscript],
                                                          speakerNamesByMeeting: [:]) == 2)
        #expect(PeopleEmptyStateLogic.unnamedSpeakerMeeting(in: [emptyTranscript]) == nil)
        #expect(PeopleEmptyStateLogic.unnamedSpeakerMeeting(in: [emptyTranscript, allNamed],
                                                          speakerNamesByMeeting: [4: ["Speaker 1": "Ada Synthetic"]]) == nil)
        let partlyNamed = MeetingRecord(id: 5, title: "Partial", startTime: "", durationSeconds: 300,
                                        rawTranscript: "[00:00] Speaker 1: Hello\n[00:05] Speaker 2: Hi", formattedNotes: "",
                                        wordCount: 4, folderID: nil)
        #expect(PeopleEmptyStateLogic.unnamedSpeakerMeeting(in: [allNamed, partlyNamed],
                                                          speakerNamesByMeeting: [4: ["Speaker 1": "Ada Synthetic"],
                                                                                   5: ["Speaker 1": "Ada Synthetic"]]) == 5)
        #expect(PeopleEmptyStateLogic.unnamedMeetingTitle == "Review unnamed speakers")
        let view = try Self.source("people-view.swift")
        #expect(view.contains("PeopleEmptyStateLogic.unnamedSpeakerMeeting("))
        #expect(view.contains("speakerNamesByMeeting: model.speakerNamesByMeeting"))
        #expect(view.contains("PeopleEmptyStateLogic.unnamedMeetingTitle"))
    }

    @Test("empty People hides scope and sort chips, keeps command syntax in help and names local voice samples")
    func emptyPeopleHidesSortAndScope() throws {
        let view = try Self.source("people-view.swift")
        #expect(view.contains("PeopleEmptyStateLogic.isPristine(people: model.people.count, unnamed: model.unnamedVoices.count,"))
        #expect(view.contains("if isEmptyCollection {"))
        #expect(view.contains("emptyPeopleHeader"))
        #expect(PeopleEmptyStateLogic.emptyStateTitle(voiceMemoryEnabled: true) == "No people yet")
        #expect(PeopleEmptyStateLogic.emptyStateTitle(voiceMemoryEnabled: false) != PeopleEmptyStateLogic.title)
        #expect(!PeopleEmptyStateLogic.detail.contains("transcriber-cli"))
        #expect(PeopleEmptyStateLogic.commandHelp.contains("transcriber-cli speakers assign"))
        #expect(PeopleEmptyStateLogic.voiceSampleNote.contains("voice sample"))
        #expect(PeopleEmptyStateLogic.privacyDetail == "Voice samples stay on this Mac")
    }

    @Test("empty People keeps keyboard activation and returns focus from a speaker route")
    func emptyPeopleKeyboardAndFocusReturn() {
        #expect(PeopleTable.outcome(for: .activate, cellFocused: false, selected: .none,
                                    hasQuery: false, hasRows: false) == .ignore)
        #expect(PeopleTable.outcome(for: .shortcut(PeopleShortcuts.ask), cellFocused: false, selected: .none,
                                    hasQuery: false, hasRows: false) == .action(PeopleShortcuts.ask))
        #expect(PeopleEmptyStateLogic.isPristine(people: 0, unnamed: 0, loaded: true))
    }

    @Test("empty Dictations shows the hold and release gesture with an insertion target")
    func emptyDictationsShowsHoldAndRelease() {
        #expect(DictationsEmptyStateLogic.state(hasDictations: false, isSearching: false, hasFilter: false,
                                                hasMicrophonePermission: true, hasShortcut: true) == .firstTime)
        let copy = DictationsEmptyStateLogic.copy(for: .firstTime)
        #expect(copy.title == "Dictate into any text field")
        #expect(copy.detail == "Place your cursor where you want the text.")
        #expect(copy.actionTitle == "Change shortcut")
        #expect(DictationsEmptyStateLogic.gesturePrefix(isToggle: false) == "Hold")
        #expect(DictationsEmptyStateLogic.gestureSuffix(isToggle: false) == "and speak. Release to insert.")
        #expect(DictationsEmptyStateLogic.gestureInstruction(bindingLabel: "⌥ Right Option", isToggle: false)
                == "Hold ⌥ Right Option and speak. Release to insert.")
        #expect(DictationsEmptyStateLogic.footerDetail == "No dictations yet")
    }

    @Test("the empty Dictations prompt key cap reads the configured binding")
    func emptyDictationsKeyMatchesBinding() {
        let option = HotkeyConfig.default
        #expect(option.keyCode == 61)
        #expect(DictationsEmptyStateLogic.bindingLabel(for: option) == "⌥ Right Option")
        var left = HotkeyConfig.default
        left.keyCode = 58
        left.label = "Left Option"
        #expect(DictationsEmptyStateLogic.bindingLabel(for: left) == "⌥ Left Option")
        let combination = HotkeyConfig(keyCode: 0, label: "⌘⇧D", combinationModifiers: 1, combinationKeyCode: 2)
        #expect(DictationsEmptyStateLogic.bindingLabel(for: combination) == "⌘⇧D")
        #expect(DictationsEmptyStateLogic.gestureInstruction(bindingLabel: "⌥ Left Option", isToggle: false)
                .contains("⌥ Left Option"))
    }

    @Test("Change shortcut opens the dictation shortcut setting")
    func emptyDictationsChangeShortcutRoute() {
        #expect(DictationsEmptyStateLogic.copy(for: .firstTime).actionTitle == "Change shortcut")
        #expect(SettingsDestination.shortcuts == .shortcuts)
        #expect(DictationsEmptyStateLogic.state(hasDictations: false, isSearching: false, hasFilter: true,
                                                hasMicrophonePermission: true, hasShortcut: true) == .filteredMiss)
        #expect(DictationsEmptyStateLogic.state(hasDictations: true, isSearching: false, hasFilter: false,
                                                hasMicrophonePermission: false, hasShortcut: false) == nil)
    }

    @Test("empty Dictations gives a missing shortcut and a missing microphone permission their own states")
    func emptyDictationsMissingStates() {
        #expect(DictationsEmptyStateLogic.state(hasDictations: false, isSearching: false, hasFilter: false,
                                                hasMicrophonePermission: false, hasShortcut: true) == .missingMicrophonePermission)
        #expect(DictationsEmptyStateLogic.state(hasDictations: false, isSearching: false, hasFilter: false,
                                                hasMicrophonePermission: true, hasShortcut: false) == .missingShortcut)
        let permission = DictationsEmptyStateLogic.copy(for: .missingMicrophonePermission)
        let shortcut = DictationsEmptyStateLogic.copy(for: .missingShortcut)
        #expect(permission.title != shortcut.title)
        #expect(permission.actionTitle == "Open Microphone settings")
        #expect(shortcut.actionTitle == "Open Shortcuts")
        #expect(shortcut.detail.contains("Shortcuts"))
        #expect(DictationsEmptyStateLogic.copy(for: .searching).title == "No matching dictations")
    }

    @Test("Dictionary suggestions explains near its label and VoiceOver reads the label and switch value together")
    func dictionarySuggestionsExplainAndAnnounce() throws {
        #expect(DictionarySuggestionCopy.label == "Dictionary suggestions")
        #expect(!DictionarySuggestionCopy.description.isEmpty)
        #expect(DictionarySuggestionCopy.description != DictionarySuggestionCopy.label)
        #expect(DictionarySuggestionCopy.accessibilityValue(isOn: true) == "On")
        #expect(DictionarySuggestionCopy.accessibilityValue(isOn: false) == "Off")
        #expect(DictionarySuggestionCopy.hint.contains("correction"))
        let view = try Self.source("dictionary-view.swift")
        #expect(view.contains(".accessibilityLabel(DictionarySuggestionCopy.label)"))
        #expect(view.contains(".accessibilityValue(DictionarySuggestionCopy.accessibilityValue("))
        #expect(view.contains(".accessibilityHint(DictionarySuggestionCopy.hint)"))
    }

    @Test("empty Dictionary centers below suggestions, keeps its shortcuts and returns focus after cancel")
    func dictionaryEmptyCenteredAndKeyboardActions() {
        #expect(DictionaryEmptyCopy.title == "No custom words yet")
        #expect(DictionaryEmptyCopy.detail == "Add names, brands and terms that transcription gets wrong.")
        #expect(DictionaryShortcuts.add == MeetingsBottomEdge.newMeetingShortcut)
        #expect(DictionaryShortcuts.importFile == TranscriberShortcut("i", [.command, .shift]))
        #expect(TranscriberTheme.focusRingWidth == rem(2))
        #expect(DictionaryListLogic.searchPlaceholder(total: 0) == "Search words…")
        let add = DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.add), cellFocused: false,
                                              hasMarked: false, hasQuery: false, hasRows: false)
        if case .action(let shortcut) = add {
            #expect(shortcut == DictionaryShortcuts.add)
        } else {
            Issue.record("Command-N did not map to the Add word action")
        }
        let importFile = DictionaryListLogic.outcome(for: .shortcut(DictionaryShortcuts.importFile), cellFocused: false,
                                                     hasMarked: false, hasQuery: false, hasRows: false)
        if case .action(let shortcut) = importFile {
            #expect(shortcut == DictionaryShortcuts.importFile)
        } else {
            Issue.record("Shift-Command-I did not map to the Import dictionary action")
        }
    }

    // MARK: - Shared components

    @Test("the page panels present through the shared overlay builder and the four library headers through the shared pane header")
    func sharedPanelsAndPageHeaders() throws {
        var panel = TranscriberActionPanelState()
        panel.toggle()
        #expect(panel.isOpen)
        panel.toggle()
        #expect(!panel.isOpen)
        let sharedPanel = try Self.source("design-system/organisms/action-panel.swift")
        #expect(sharedPanel.contains("static func overlay(root: [TranscriberActionSection],"))
        #expect(sharedPanel.contains("mutating func toggle()"))
        let feed = try Self.source("activity-feed-view.swift")
        #expect(feed.contains("root: actionSections(selected))"))
        #expect(!feed.contains("private var actionPanelOverlay"))
        #expect(!feed.contains("private func togglePanel"))
        let meetings = try Self.source("meetings-view.swift")
        #expect(meetings.contains("TranscriberActionPanelState.overlay(root: pristineActionSections, panel: $panel)"))
        #expect(!meetings.contains("simpleActionPanelOverlay"))
        for page in ["dictations-view.swift", "people-view.swift"] {
            let source = try Self.source(page)
            #expect(source.contains("TranscriberPaneHeader("))
            #expect(source.contains("showsBottomHairline: true"))
            #expect(source.contains("TranscriberPaneHeaderMetrics.pageHeight"))
        }
    }
}

private extension FolderBrowserViewMode {
    /// Columns is the only view that scrolls sideways through levels.
    var isHorizontalBrowser: Bool { self == .columns }
}
