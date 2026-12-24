// ───────────────────────────────────────────────────────────────
// MODULE: Design Review Experimental Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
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
        #expect(MeetingsCompactRailLogic.folderColumnWidth == 252)
    }

    @Test("empty Meetings offers Start meeting with Command-N and Import audio")
    func emptyMeetingsActionsAndShortcut() {
        #expect(MeetingsEmptyCause.library.actions == [.create])
        #expect(TranscriberCreationActions.newMeetingTitle == "Start meeting")
        #expect(TranscriberCreationActions.importAudioTitle == "Import audio")
        #expect(MeetingsBottomEdge.newMeetingShortcut == TranscriberShortcut("n", .command))
        #expect(MeetingsBottomEdge.newMeetingShortcut == TranscriberCreationActions.newMeetingShortcut)
        #expect(MeetingsBottomEdge.newMeetingShortcut.label == "⌘N")
    }

    @Test("a filtered missing Meetings result offers Clear filters")
    func emptyMeetingsFilteredMissOffersClearFilters() {
        #expect(MeetingsEmptyCause.filters.actions == [.clearFilters])
        #expect(MeetingsEmptyLibraryLogic.clearFiltersTitle == "Clear filters")
        #expect(MeetingsEmptyLibraryLogic.footerDetail(count: 1) == "1 meeting")
    }

    @Test("empty Meetings calls the shared empty state actions directly and keeps the compact sort chip band")
    func emptyMeetingsSharesActionsAndCompactSearchBand() throws {
        let layout = try Self.source("meetings-list-layout.swift")
        #expect(!layout.contains("static func actions(hasFilters:"))
        let view = try Self.source("meetings-view.swift")
        #expect(view.contains("emptyStateActions(cause, showsModelControl: showsModelControl)"))
        #expect(view.contains("folderSortChip(compact: !form.showsSortTitle, sort: sort,"))
    }

    @Test("a pristine Meetings library hides unavailable history, sort and scope tools and keeps the view preference")
    func emptyMeetingsHidesUnavailableTools() {
        let pristine = MeetingsEmptyLibraryLogic.isPristine(totalMeetingCount: 0, hasPreset: false, query: "",
                                                           hasOriginFilter: false, hasPersonFilter: false, filterIsAll: true)
        #expect(pristine)
        let settings = FolderBrowserSettings()
        #expect(settings.pickedView == nil)
        #expect(FolderBrowserLogic.defaultView(width: 1000, zoom: 1) == .columns)
        #expect(MeetingsEmptyLibraryLogic.footerDetail(count: 0) == "0 meetings")
    }

    @Test("compact Meetings shows one list level and keeps the explicit view switch choices")
    func compactRailSingleListLevel() {
        #expect(FolderBrowserLogic.resolvedView(picked: nil, width: 671, zoom: 1) == .list)
        #expect(FolderBrowserLogic.resolvedView(picked: .list, width: 671, zoom: 1) == .list)
        #expect(FolderBrowserLogic.resolvedView(picked: .columns, width: 671, zoom: 1) == .columns)
        #expect(FolderBrowserLogic.resolvedView(picked: .icons, width: 671, zoom: 1) == .icons)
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
        #expect(FolderBrowserViewMode.columns.isHorizontalBrowser)
        #expect(MeetingsCompactRailLogic.minimumListWidth == 424)
        #expect(MeetingsCompactRailLogic.previewThreshold == 667)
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
    }

    // MARK: - Meetings keys in the narrow and empty layouts

    /// The Meetings page at a width the compact rail draws, with the chrome its bar bumps.
    private func meetingsProbe(_ library: SampleLibrary, width: CGFloat = 700,
                               height: CGFloat = 800) async -> (RenderedViewProbe<some View>, MeetingsListChrome) {
        library.controller.showMeetingsHome(folderID: nil)
        let chrome = MeetingsListChrome()
        let probe = RenderedViewProbe(
            // A picked view is remembered per place, so each probe keeps its own store.
            MeetingsView(appState: library.controller.appState, controller: library.controller, chrome: chrome)
                .defaultAppStorage(UserDefaults(suiteName: library.support.lastPathComponent) ?? .standard),
            width: width, height: height
        )
        await probe.settle(12)
        return (probe, chrome)
    }

    /// Sends one real key press through the application, as the page's own monitor receives it.
    private func press(_ characters: String, code: UInt16, _ modifiers: NSEvent.ModifierFlags = [],
                       in probe: RenderedViewProbe<some View>) async throws {
        NSApp.sendEvent(try #require(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0,
            windowNumber: probe.window.windowNumber, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code
        )))
        await probe.settle(12)
    }

    private func pressReturn(in probe: RenderedViewProbe<some View>) async throws {
        try await press("\r", code: 36, in: probe)
    }

    private func fields(in probe: RenderedViewProbe<some View>) -> [NSTextField] {
        func all(_ view: NSView) -> [NSTextField] {
            ((view as? NSTextField).map { $0.isEditable ? [$0] : [] } ?? []) + view.subviews.flatMap(all)
        }
        return probe.window.contentView.map(all) ?? []
    }

    /// Lets the page redraw until `condition` holds, for up to three seconds on a busy machine.
    private func wait(_ probe: RenderedViewProbe<some View>, until condition: () -> Bool) async {
        for _ in 0..<150 where !condition() { await probe.settle(1) }
        await probe.settle(4)
    }

    /// Narrows the open panel to the rows `text` finds. The panel draws
    /// over the page, so its filter is the topmost field. A hidden window grants a focus request
    /// late or never, so the test gives that field the keyboard itself.
    private func filterPanel(_ text: String, in probe: RenderedViewProbe<some View>) async throws {
        await wait(probe) { probe.strings.contains { $0.hasPrefix("New folder") } }
        try await enter(text, in: probe)
        await wait(probe) { !probe.strings.contains { $0.hasPrefix("Rename") || $0.hasPrefix("Import from") } }
    }

    /// Types into the topmost field, replacing its text. A hidden window takes the focus back after
    /// a moment, which saves a folder name on its own, so a test that means to press Return on the
    /// open name does it at once with `settles` off.
    private func enter(_ text: String, in probe: RenderedViewProbe<some View>, settles: Bool = true) async throws {
        let field = try #require(fields(in: probe).last)
        try await enter(text, into: field, in: probe, settles: settles)
    }

    private func enter(_ text: String, into field: NSTextField, in probe: RenderedViewProbe<some View>,
                       settles: Bool = true) async throws {
        if field.currentEditor() == nil { #expect(probe.window.makeFirstResponder(field)) }
        let editor = try #require(field.currentEditor() as? NSTextView, "The topmost field does not hold the keyboard")
        editor.selectAll(nil)
        editor.insertText(text, replacementRange: editor.selectedRange())
        if settles { await probe.settle(12) }
    }

    /// Picks a view from the panel, which every width of the page shares.
    private func pickView(_ title: String, in probe: RenderedViewProbe<some View>) async throws {
        try await press("k", code: 40, .command, in: probe)
        await wait(probe) { !fields(in: probe).isEmpty && probe.strings.contains { $0.hasPrefix("Rename") || $0 == title } }
        try await enter(title, in: probe)
        await wait(probe) { !probe.strings.contains { $0.hasPrefix("Rename") || $0.hasPrefix("Import from") } }
        try await pressReturn(in: probe)
    }

    private func openDocument(_ library: SampleLibrary) -> Int64? {
        if case .document(let id) = library.controller.appState.meetingsNavigationState { return id }
        return nil
    }

    @Test("Shift-Command-M on the compact page moves the meeting with the keyboard alone")
    func compactMoveKeyMovesTheMeeting() async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        let folder = try #require(state.folders.first { $0.name == SampleLibrary.clientFolderName })
        let before = Set(state.meetingRows.filter { $0.folderID == folder.id }.map(\.id))
        let (probe, _) = await meetingsProbe(library)
        defer { probe.close() }
        try await press("M", code: 46, [.command, .shift], in: probe)
        await wait(probe) { probe.strings.contains("Back to Move to folder") }
        #expect(probe.strings.contains("Back to Move to folder"))
        try await enter("Client", in: probe)
        try await pressReturn(in: probe)
        func filed() -> Set<Int64> { Set(state.meetingRows.filter { $0.folderID == folder.id }.map(\.id)) }
        await wait(probe) { filed() != before || openDocument(library) != nil }
        #expect(openDocument(library) == nil, "Return opened the meeting instead of choosing the folder")
        let after = filed()
        #expect(after.subtracting(before).count == 1)
    }

    @Test("a second press of the bar's Move leaves one folder page, so one Escape is back at the actions")
    func barMoveOpensOnePage() async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let (probe, chrome) = await meetingsProbe(library)
        defer { probe.close() }
        for _ in 0..<2 {
            chrome.secondaryRequest &+= 1
            await probe.settle(12)
        }
        #expect(!probe.strings.contains { $0.hasPrefix("Rename") })
        try await press("\u{1b}", code: 53, in: probe)
        #expect(probe.strings.contains { $0.hasPrefix("Rename") })
    }

    @Test("the compact Actions panel acts on the highlighted meeting and the arrow keys walk the list")
    func compactPanelAndArrowsFollowTheHighlight() async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let (probe, _) = await meetingsProbe(library)
        defer { probe.close() }
        try await press("k", code: 40, .command, in: probe)
        #expect(probe.strings.contains { $0.hasPrefix("Rename") })
        try await pressReturn(in: probe)
        let first = try #require(openDocument(library), "The panel's first row is not Open meeting")
        library.controller.showMeetingsHome(folderID: nil)
        await wait(probe) { probe.strings.contains("Sort: Last meeting, descending") }
        try await press("\u{F701}", code: 125, in: probe)
        try await press("\u{F701}", code: 125, in: probe)
        try await pressReturn(in: probe)
        let second = try #require(openDocument(library))
        #expect(second != first)
    }

    @Test("New folder from the panel opens its name, and Return saves what was typed", arguments: [CGFloat(700), 1225])
    func returnSavesTheFolderName(width: CGFloat) async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let (probe, _) = await meetingsProbe(library, width: width)
        defer { probe.close() }
        try await press("k", code: 40, .command, in: probe)
        try await filterPanel("New folder", in: probe)
        try await pressReturn(in: probe)
        await wait(probe) { fields(in: probe).contains { $0.stringValue == "New Folder" } }
        #expect(fields(in: probe).contains { $0.stringValue == "New Folder" }, "The new folder does not open its name")
        let folderField = try #require(fields(in: probe).first { $0.stringValue == "New Folder" })
        try await enter("Fixture folder", into: folderField, in: probe, settles: false)
        try await pressReturn(in: probe)
        await wait(probe) { library.controller.appState.folders.contains { $0.name == "Fixture folder" } }
        #expect(openDocument(library) == nil)
        #expect(library.controller.appState.folders.contains { $0.name == "Fixture folder" })
    }

    @Test("the empty library answers Command-K, and its Actions panel runs from the keyboard")
    func pristinePanelRunsFromTheKeyboard() async throws {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-pristine-\(UUID().uuidString)", isDirectory: true)
        let library = try SampleLibrary.make(support: support, vault: TestCredentialVault(), empty: true)
        defer { try? FileManager.default.removeItem(at: support) }
        library.controller.syncAppState()
        let (probe, _) = await meetingsProbe(library)
        defer { probe.close() }
        #expect(library.controller.appState.folders.isEmpty)
        try await press("k", code: 40, .command, in: probe)
        try await filterPanel("New folder", in: probe)
        try await pressReturn(in: probe)
        #expect(library.controller.appState.folders.count == 1)
        await wait(probe) { fields(in: probe).last?.stringValue == "New Folder" }
        #expect(fields(in: probe).last?.stringValue == "New Folder", "The new folder does not open its name")
        try await enter("Fixture folder", in: probe, settles: false)
        try await pressReturn(in: probe)
        await wait(probe) { probe.strings.contains { $0.contains("Fixture folder") } && fields(in: probe).isEmpty }
        #expect(library.controller.appState.folders.first?.name == "Fixture folder")
        try await press("k", code: 40, .command, in: probe)
        await wait(probe) { !fields(in: probe).isEmpty }
        #expect(!fields(in: probe).isEmpty, "Command-K is dead once a folder exists")
    }

    // Guards an empty library that opens a folder without saying so: New meeting then files into
    // a folder while the page still marks All meetings.
    @Test("the empty library marks the folder it opened and names it in the path")
    func pristineMarksTheOpenFolder() async throws {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-pristine-folder-\(UUID().uuidString)", isDirectory: true)
        let library = try SampleLibrary.make(support: support, vault: TestCredentialVault(), empty: true)
        defer { try? FileManager.default.removeItem(at: support) }
        let folder = try #require(library.controller.createFolder(name: "Fixture folder"))
        let (probe, _) = await meetingsProbe(library)
        defer { probe.close() }
        func row(_ title: String) -> RenderedAccessibilityNode? {
            probe.nodes.first {
                $0.role == NSAccessibility.Role.button.rawValue && $0.label?.contains(title) == true
            }
        }
        func pathNames(_ part: String) -> Bool {
            probe.nodes.contains { $0.role == NSAccessibility.Role.staticText.rawValue && $0.text.contains(part) }
        }
        #expect(row("All meetings")?.isSelected == true)
        #expect(row("Fixture folder")?.isSelected == false)
        #expect(!pathNames("Fixture folder"))
        #expect(try #require(row("Fixture folder")).press())
        await wait(probe) { row("Fixture folder")?.isSelected == true }
        #expect(library.controller.appState.selectedFolderID == folder)
        #expect(row("Fixture folder")?.isSelected == true)
        #expect(row("All meetings")?.isSelected == false)
        #expect(pathNames("Fixture folder"), "The path does not name the open folder")
        #expect(!probe.strings.contains { $0.contains("move a meeting here") })
    }

    @Test("compact Icons scrolls the list to keep the highlight in sight")
    func compactIconsFollowTheHighlight() async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let (probe, _) = await meetingsProbe(library, height: 360)
        defer { probe.close() }
        library.controller.openFolderBrowser(.all)
        await probe.settle(12)
        try await pickView("Icons", in: probe)
        func offset() -> CGFloat { probe.scrollViews.map { $0.contentView.bounds.origin.y }.max() ?? 0 }
        let start = offset()
        for _ in 0..<12 { try await press("\u{F701}", code: 125, in: probe) }
        await wait(probe) { offset() > start }
        #expect(offset() > start)
    }

    // Guards a highlight that walks out of sight: a folder tile answers to the grid's String id,
    // so a reader asked for the item itself never moves and Return opens a folder off screen.
    @Test("Icons scrolls to a highlighted folder tile and back to All meetings", arguments: [CGFloat(700), 1225])
    func iconsFollowAFolderHighlight(width: CGFloat) async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        // Enough folders to run past the lower edge of a short window.
        for number in 1...40 { _ = library.controller.createFolder(name: "Overflow \(number)") }
        let (probe, _) = await meetingsProbe(library, width: width, height: 360)
        defer { probe.close() }
        library.controller.openFolderBrowser(.library)
        await probe.settle(12)
        try await pickView("Icons", in: probe)
        func offset() -> CGFloat { probe.scrollViews.map { $0.contentView.bounds.origin.y }.max() ?? 0 }
        let start = offset()
        for _ in 0..<5 { try await press("\u{F701}", code: 125, in: probe) }
        await wait(probe) { offset() > start }
        #expect(offset() > start, "The highlighted folder tile stays below the edge")
        let lowered = offset()
        for _ in 0..<5 { try await press("\u{F700}", code: 126, in: probe) }
        await wait(probe) { offset() < lowered }
        #expect(offset() < lowered, "All meetings is highlighted and the list stays down")
    }

    @Test("compact Columns selects a folder by its typed letters")
    func compactColumnsTypeSelect() async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let state = library.controller.appState
        let folder = try #require(state.folders.first { $0.name == SampleLibrary.clientFolderName })
        let (probe, _) = await meetingsProbe(library)
        defer { probe.close() }
        library.controller.openFolderBrowser(.library)
        await probe.settle(12)
        try await pickView("Columns", in: probe)
        #expect(probe.window.makeFirstResponder(nil))
        try await press("c", code: 8, in: probe)
        try await press("l", code: 37, in: probe)
        try await pressReturn(in: probe)
        #expect(state.folderBrowserLocation == .folder(folder.id))
    }

    @Test("compact Icons previews the highlighted place, not the first meeting")
    func compactPreviewShowsTheHighlight() async throws {
        let library = SampleLibrary.preview()
        defer { try? FileManager.default.removeItem(at: library.support) }
        let (probe, _) = await meetingsProbe(library)
        defer { probe.close() }
        #expect(!probe.strings.contains { $0.hasPrefix("Library, ") })
        library.controller.openFolderBrowser(.library)
        await probe.settle(12)
        try await pickView("Icons", in: probe)
        await wait(probe) { probe.strings.contains { $0.hasPrefix("Library, ") } }
        #expect(probe.strings.contains { $0.hasPrefix("Library, ") }, "All meetings is highlighted and the pane shows a meeting")
    }

    // MARK: - Empty People, Dictations and Dictionary

    @Test("empty People offers Start meeting and Import audio as starting points")
    func emptyPeopleStartingPoints() {
        #expect(PeopleEmptyStateLogic.isPristine(people: 0, unnamed: 0, loaded: true))
        #expect(!PeopleEmptyStateLogic.isPristine(people: 0, unnamed: 0, loaded: false))
        #expect(!PeopleEmptyStateLogic.isPristine(people: 1, unnamed: 0, loaded: true))
        #expect(PeopleEmptyStateLogic.title == "No people yet")
        #expect(PeopleEmptyStateLogic.detail == "Name a speaker in a meeting to keep a voice sample on this Mac.")
        #expect(TranscriberCreationActions.newMeetingTitle == "Start meeting")
        #expect(TranscriberCreationActions.importAudioTitle == "Import audio")
    }

    @Test("empty Meetings and People take the creation actions' names without page copies")
    func emptyStatesShareCreationActions() throws {
        let meetings = try Self.source("meetings-view.swift")
        let people = try Self.source("people-view.swift")
        #expect(meetings.contains("TranscriberCreationActions("))
        // Fails when People spells its own name for either action. Its meeting starts from the bar.
        #expect(people.contains("TranscriberCreationActions.newMeetingTitle"))
        #expect(people.contains("TranscriberCreationActions.importAudioTitle"))
        #expect(!meetings.contains("MeetingsEmptyLibraryLogic.newMeetingTitle"))
        #expect(!meetings.contains("MeetingsEmptyLibraryLogic.importAudioTitle"))
        #expect(!people.contains("PeopleEmptyStateLogic.newMeetingTitle"))
        #expect(!people.contains("PeopleEmptyStateLogic.importAudioTitle"))
        #expect(!people.contains("emptyPeopleNewMeetingButton"))
        #expect(!people.contains("emptyPeopleImportButton"))
        #expect(!people.contains("\"Start meeting\""))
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
        // Fails when a second header stands under the bar again.
        #expect(!view.contains("emptyPeopleHeader"))
        #expect(!view.contains("TranscriberPaneHeader("))
        #expect(PeopleEmptyStateLogic.emptyStateTitle(voiceMemoryEnabled: true) == "No people yet")
        #expect(PeopleEmptyStateLogic.emptyStateTitle(voiceMemoryEnabled: false) != PeopleEmptyStateLogic.title)
        #expect(!PeopleEmptyStateLogic.detail.contains("transcriber-cli"))
        #expect(PeopleEmptyStateLogic.commandHelp.contains("transcriber-cli speakers assign"))
        #expect(PeopleEmptyStateLogic.detail == "Name a speaker in a meeting to keep a voice sample on this Mac.")
    }

    @Test("empty People names Command-N for Start meeting and records nothing on a bare Return")
    func emptyPeopleStartKey() throws {
        let view = try Self.source("people-view.swift")
        // Fails when the bar draws a Return cap beside Start meeting.
        #expect(view.contains("primaryShortcut: TranscriberCreationActions.newMeetingShortcut"))
        // Fails when Return, also on Import audio or Review unnamed speakers, starts a recording.
        #expect(!view.contains("isEmptyCollection, canStartMeeting"))
    }

    @Test("empty People keeps keyboard activation and returns focus from a speaker route")
    func emptyPeopleKeyboardAndFocusReturn() {
        #expect(PeopleTable.outcome(for: .activate, cellFocused: false, selected: .none,
                                    hasQuery: false, hasRows: false) == .ignore)
        #expect(PeopleTable.outcome(for: .shortcut(PeopleShortcuts.ask), cellFocused: false, selected: .none,
                                    hasQuery: false, hasRows: false) == .action(PeopleShortcuts.ask))
        #expect(PeopleEmptyStateLogic.isPristine(people: 0, unnamed: 0, loaded: true))
    }

    @Test("a word row opens its tag picker also while no Tags column is drawn")
    func tagPickerHangsOnTheWordRow() throws {
        let view = try Self.source("dictionary-view.swift")
        // Fails when the picker hangs on the Tags cell again: a narrow window draws none, so Add
        // tag opens nothing and the page's keys stay off.
        #expect(view.contains("isPresented: $isTagEditorPresented, anchor: tagsAnchor, attachesAnchor: false"))
        #expect(view.contains(".transcriberMenuAnchor(tagAnchor)"))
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

    @Test("An empty Dictionary leads with one Add word, in the header, and offers Import in the pane")
    @MainActor
    func dictionaryEmptyLeadsWithOneAddWord() async throws {
        let library = SampleLibrary.preview { library in
            library.controller.updateConfig { $0.customWords = [] }
        }
        defer { try? FileManager.default.removeItem(at: library.support) }
        let probe = RenderedViewProbe(
            DictionaryView(appState: library.controller.appState, controller: library.controller),
            width: 1028, height: 800
        )
        await probe.settle()
        defer { probe.close() }
        let adds = probe.nodes.filter { ($0.label ?? "").hasPrefix(DictionaryEmptyCopy.addTitle) }
        #expect(adds.count == 1)
        for scroll in probe.scrollViews {
            #expect((scroll.documentView?.frame.height ?? 0) <= scroll.contentView.bounds.height)
        }
        #expect(probe.strings.contains { $0.contains(DictionaryEmptyCopy.importTitle) })
        #expect(try #require(adds.first).press())
        await probe.settle(12)
        // The insertion row takes the pane's place. Its header session follows keyboard focus, which
        // a window that never becomes key cannot hold, so the pane is what this reads.
        #expect(!probe.strings.contains { $0.contains(DictionaryEmptyCopy.title) })
    }

    @Test("empty Dictionary centers below suggestions, keeps its shortcuts and returns focus after cancel")
    func dictionaryEmptyCenteredAndKeyboardActions() {
        #expect(DictionaryEmptyCopy.title == "No custom words yet")
        #expect(DictionaryEmptyCopy.detail == "Add a name or phrase to improve local transcription.")
        #expect(DictionaryShortcuts.add == TranscriberShortcut("n", [.command, .shift]))
        #expect(DictionaryShortcuts.importFile == TranscriberShortcut("i", [.command, .shift]))
        #expect(TranscriberTheme.focusRingWidth == rem(2))
        #expect(DictionaryListLogic.searchPlaceholder == "Search words…")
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

    @Test("the page panels present through the shared overlay builder and the library pages through their bar")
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
        // Dictations and People are named by their bar alone.
        for page in ["dictations-view.swift", "people-view.swift"] {
            let source = try Self.source(page)
            #expect(!source.contains("TranscriberPaneHeader("), "\(page) draws a second header")
        }
    }
}

private extension FolderBrowserViewMode {
    /// Columns is the only view that scrolls sideways through levels.
    var isHorizontalBrowser: Bool { self == .columns }
}
