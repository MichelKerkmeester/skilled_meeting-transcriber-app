// ───────────────────────────────────────────────────────────────
// MODULE: Sidebar View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import MuesliCore

// MARK: - 1b. RAIL SCROLL RULES
/// The compact rail's scroll rules: the selected destination is centred so its whole glyph and
/// selected plate are visible at any zoom, and the Settings row stays pinned at the foot.
enum SidebarRailLogic {
    static let scrollAnchor: UnitPoint = .center

    static func scrollTarget(selected: DashboardTab, in visible: [DashboardTab]) -> DashboardTab? {
        visible.contains(selected) ? selected : visible.first
    }
}

// MARK: - 2. SIDEBAR TOGGLE BUTTON
struct SidebarToggleButton: View {
    static let accessibilityIdentifier = "dashboard.sidebar.toggle"
    /// The 26 point hit target of the overlay's collapse toggle.
    static let targetSize: CGFloat = 26

    let isCollapsed: Bool
    let action: () -> Void

    /// The words the View menu item uses, so the button, its tooltip and the menu agree.
    var accessibilityTitle: String {
        DashboardSidebarCommand.title(isShown: !isCollapsed)
    }

    /// The tooltip names the key that does the same as the button.
    var helpText: String {
        DashboardSidebarCommand.helpText(isShown: !isCollapsed)
    }

    var body: some View {
        Button(action: action) {
            MuesliIcon(.sidebarSimple, size: MuesliTheme.glyphMedium)
                .foregroundStyle(MuesliTheme.textTertiary)
                .frame(width: rem(Self.targetSize), height: rem(Self.targetSize))
                .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowButtonStyle())
        .help(helpText)
        .accessibilityLabel(accessibilityTitle)
        .accessibilityIdentifier(Self.accessibilityIdentifier)
    }
}

// MARK: - 3. SIDEBAR VIEW
struct SidebarView: View {
    private var sidebarIconColumnWidth: CGFloat { rem(20) }
    /// Matches the search field's inner padding so the row icon column sits
    /// exactly under the magnifier instead of 6pt to its right.
    private var sidebarRowHorizontalPadding: CGFloat { rem(8) }
    private var sidebarRowOuterPadding: CGFloat { rem(8) }
    let appState: AppState
    let controller: MuesliController
    var isCollapsed: Bool = false
    var onToggleCollapsed: () -> Void = {}
    var onDestinationChosen: () -> Void = {}
    var surface: Color = MuesliTheme.backgroundBase
    var toggleFocus: FocusState<DashboardSidebarFocus?>.Binding? = nil
    var toggleFocusValue: DashboardSidebarFocus? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(SidebarOrder.preferenceKey) private var savedSidebarOrder = ""
    @State private var meetingsExpanded = true
    @State private var meetingsHeaderPressed = false
    @State private var renamingFolderID: Int64?
    @State private var renamingFolderName = ""
    @State private var folderToDelete: MeetingFolder?
    @State private var showDeleteConfirmation = false
    @State private var draggingFolderID: Int64?
    @State private var dragOrderedFolders: [MeetingFolder]?
    @State private var collapsedFolderIDs: Set<Int64> = []
    /// The row under the pointer, which shows its View menu key in place of its count.
    @State private var hoveredTab: DashboardTab?
    @State private var hoveredSettingsRow = false
    /// The destination holding keyboard focus, which shows the same shortcut hint as hover.
    @FocusState private var focusedTab: DashboardTab?
    /// Raycast list density: one row is 28 points, one point apart.
    private var sidebarRowHeight: CGFloat { rem(SidebarMetrics.rowHeight) }
    private var sidebarRowSpacing: CGFloat { rem(1) }

    /// The one pending update decision the Settings row, its badge, tooltip, VoiceOver value,
    /// collapsed dot and routes read, shared with the update badge atom and the Settings window.
    private var settingsUpdateStatus: MuesliUpdateBadge.Status? {
        MuesliUpdateBadge.status(sparkle: appState.sparkleUpdateStatus,
                                 modelUpdates: appState.modelLibrary.cleanupModelUpdates.count)
    }

    /// The Settings row opens the window on the tab that holds a pending update, or on its last tab.
    private func openSettingsFromSidebar() {
        controller.openSettings(settingsUpdateStatus?.settingsDestination)
    }

    /// The badge opens About for an app update and the cleanup models for a model update.
    private func openUpdateBadge() {
        controller.openSettings(settingsUpdateStatus?.settingsDestination ?? .about)
    }

    var body: some View {
        if isCollapsed {
            collapsedSidebar
        } else {
            expandedSidebar
        }
    }

    private var collapsedSidebar: some View {
        VStack(spacing: MuesliTheme.spacing8) {
            sidebarToggleButton
                .padding(.top, MuesliTheme.spacing16)
                .padding(.bottom, MuesliTheme.spacing12)

            Button {
                onDestinationChosen()
                appState.globalSearchPresented = true
            } label: {
                MuesliIcon(.magnifyingGlass, size: MuesliTheme.glyphMedium).frame(width: rem(36), height: rem(32))
            }.buttonStyle(.muesli(.quiet)).help("Search all history (⌘F)")
                .accessibilityLabel("Search all history")
                .featureTourTarget(.searchSidebar)

            ScrollViewReader { proxy in
                ScrollView(.vertical) {
                    VStack(spacing: MuesliTheme.spacing8) {
                        ForEach(SidebarOrder.displayOrder(from: savedSidebarOrder), id: \.rawValue) { tab in
                            collapsedItem(tab: tab, icon: tab.sidebarIcon, label: tab.sidebarLabel)
                                .id(tab.rawValue)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .scrollIndicators(.hidden)
                .onAppear { scrollRail(proxy) }
                .onChange(of: appState.selectedTab) { _, _ in scrollRail(proxy) }
            }
            Spacer(minLength: 0)
            collapsedChatItems
            collapsedSettingsItem
                .padding(.bottom, MuesliTheme.spacing16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(surface)
    }

    /// Scrolls the compact rail so the complete selected target, its glyph and its selected
    /// plate alike, sits centred in view at any zoom, while Settings stays pinned at the foot.
    private func scrollRail(_ proxy: ScrollViewProxy) {
        guard let target = SidebarRailLogic.scrollTarget(selected: appState.selectedTab,
                                                         in: SidebarOrder.displayOrder(from: savedSidebarOrder)) else { return }
        proxy.scrollTo(target.rawValue, anchor: SidebarRailLogic.scrollAnchor)
    }

    private var sidebarToggleButton: some View {
        SidebarToggleButton(isCollapsed: isCollapsed, action: onToggleCollapsed)
            .modifier(SidebarToggleFocus(focus: toggleFocus, value: toggleFocusValue))
    }

    private func collapsedItem(tab: DashboardTab, icon: String, label: String, tooltip: String? = nil) -> some View {
        Button {
            onDestinationChosen()
            if let feature = NewFeature.sidebar(tab) {
                NewFeatureDiscovery.shared.markUsed(feature)
            }
            withAnimation(navigationAnimation) {
                if tab == .timeTurner {
                    appState.searchQuery = ""
                    appState.selectedTab = .timeTurner
                } else if tab == .vidshots {
                    appState.searchQuery = ""
                    appState.selectedVidshotID = nil
                    appState.selectedTab = .vidshots
                } else if tab == .meetings {
                    // Mirror the expanded Meetings action: returning to the
                    // rail must restore the browser, not leave a document open,
                    // unless a meeting is recording and the row leads back to it.
                    meetingsExpanded = true
                    if appState.isMeetingRecording, controller.openActiveMeetingNotes() {
                        return
                    }
                    controller.showMeetingsHome()
                } else if tab == .meetingChat {
                    controller.showMeetingChatIndex()
                } else {
                    appState.selectedTab = tab
                }
            }
        } label: {
            Group {
                if tab == .vidshots { VidshotIcon().frame(width: rem(16), height: rem(16)) }
                else if tab == .timeTurner { Image(nsImage: TimeTurnerIcon.image(scale: MuesliTheme.zoom.factor)) }
                else { MuesliStoredIcon(symbol: icon, size: MuesliTheme.glyphLarge) }
            }
                .foregroundStyle(appState.selectedTab == tab ? MuesliTheme.accentText : MuesliTheme.textSecondary)
                .frame(width: rem(40), height: rem(36))
                .background(Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                .modifier(SidebarDragSourceModifier(tab: tab, label: label))
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: appState.selectedTab == tab))
        .modifier(OptionalSidebarReorderModifier(tab: tab, label: label, savedOrder: $savedSidebarOrder))
        .help(tooltip ?? SidebarShortcuts.help(for: tab, label: label, in: savedSidebarOrder))
        .accessibilityLabel(label)
        .accessibilityAddTraits(appState.selectedTab == tab ? .isSelected : [])
        // The rail has no room for the elapsed time, so the Meetings icon carries
        // the dot alone and the recording stays visible while collapsed.
        .overlay(alignment: .topTrailing) {
            if tab == .meetings, appState.isMeetingRecording {
                Circle()
                    .fill(appState.isMeetingRecordingPaused ? MuesliTheme.transcribing : MuesliTheme.recording)
                    .frame(width: rem(7), height: rem(7))
                    .offset(x: rem(-6), y: rem(6))
                    .accessibilityLabel(appState.isMeetingRecordingPaused ? "Recording paused" : "Recording")
                    // Decorative: clicks belong to the Meetings button underneath.
                    .allowsHitTesting(false)
            }
        }
        // Match the expanded rows so a tour targeting the sidebar keeps its
        // spotlight when the rail is collapsed mid-tour.
        .featureTourTarget(tab.sidebarFeatureTourTarget)
    }

    private var expandedSidebar: some View {
        // A pinned footer of fixed rows can take the whole column at a large zoom
        // step, leaving the navigation block no height. Below the height that keeps
        // a few rows visible beside the footer, the same rows scroll as one column
        // so every row stays reachable.
        GeometryReader { proxy in
            if proxy.size.height >= pinnedFooterMinimumHeight {
                pinnedFooterSidebar
            } else {
                scrollingSidebar
            }
        }
        .frame(maxHeight: .infinity)
        .background(surface)
        .onChange(of: appState.selectedTab) { _, tab in
            if tab == .meetings {
                meetingsExpanded = true
            }
            if draggingFolderID != nil {
                draggingFolderID = nil
                dragOrderedFolders = nil
            }
        }
        .alert(
            "Delete \"\(folderToDelete?.name ?? "")\"?",
            isPresented: $showDeleteConfirmation
        ) {
            Button("Cancel", role: .cancel) {
                folderToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let folder = folderToDelete {
                    controller.deleteFolder(id: folder.id)
                    controller.showMeetingsHome(folderID: appState.selectedFolderID)
                }
                folderToDelete = nil
            }
        } message: {
            let directCount = folderToDelete.map { folder in
                appState.directMeetingCountsByFolder[folder.id] ?? 0
            } ?? 0
            if directCount > 0 {
                Text("\(directCount) meeting\(directCount == 1 ? "" : "s") in this folder will be moved to Unfiled. Subfolders will be kept.")
            } else {
                Text("This folder will be permanently removed. Subfolders will be kept.")
            }
        }
    }

    /// The normal column: the navigation block scrolls on its own so a long
    /// Meetings folder tree cannot push the header and footer out of the window,
    /// or raise the window's minimum height past the screen. A ScrollView has no
    /// intrinsic minimum height, unlike a plain stack.
    private var pinnedFooterSidebar: some View {
        VStack(alignment: .leading, spacing: sidebarRowSpacing) {
            sidebarHeader
            searchBar
            ScrollViewReader { proxy in
                ScrollView(.vertical) {
                    // The App section follows Capture straight away, as one list.
                    VStack(alignment: .leading, spacing: sidebarRowSpacing) {
                        navigationRows
                        sidebarFooter(includesSettings: false)
                    }
                }
                .scrollIndicators(.automatic)
                .scrollBounceBehavior(.basedOnSize)
                .onChange(of: renamingFolderID) { _, folderID in
                    revealRenamedFolder(folderID, using: proxy)
                }
            }
            .frame(maxHeight: .infinity)
            // The Settings row stays at the foot of the column, below the scrolling rows.
            settingsFoot
        }
        .frame(maxHeight: .infinity)
    }

    /// Every row in one scroll view, for a column too short to show a useful
    /// number of navigation rows beside the pinned footer.
    private var scrollingSidebar: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: sidebarRowSpacing) {
                    sidebarHeader
                    searchBar
                    navigationRows
                    sidebarFooter(includesSettings: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.automatic)
            .scrollBounceBehavior(.basedOnSize)
            .onChange(of: renamingFolderID) { _, folderID in
                revealRenamedFolder(folderID, using: proxy)
            }
        }
    }

    /// Header, search, footer and a few navigation rows in unzoomed points. Below
    /// this the pinned footer leaves too little of the navigation block to choose
    /// from, so the column scrolls as one instead.
    private var pinnedFooterMinimumHeight: CGFloat { rem(480) }

    private var navigationRows: some View {
        VStack(alignment: .leading, spacing: sidebarRowSpacing) {
            ForEach(SidebarOrder.sections(from: savedSidebarOrder), id: \.section) { group in
                sectionHeader(group.section)
                ForEach(group.tabs, id: \.rawValue) { tab in
                    if tab == .meetings {
                        meetingsSection
                    } else {
                        sidebarItem(tab: tab, icon: tab.sidebarIcon, label: tab.sidebarLabel)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A small gray header over a group of rows, as Raycast lists draw them.
    private func sectionHeader(_ section: SidebarSection) -> some View {
        Text(section.title)
            .font(MuesliTheme.metadata())
            .foregroundStyle(MuesliTheme.textTertiary)
            .padding(.leading, sidebarRowOuterPadding + sidebarRowHorizontalPadding)
            .padding(.top, SidebarViewMetrics.sectionHeaderTopInset)
            .padding(.bottom, SidebarViewMetrics.sectionHeaderBottomInset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    /// The App rows after Capture. A column too short to pin the Settings row scrolls it with
    /// the rest.
    @ViewBuilder
    private func sidebarFooter(includesSettings: Bool) -> some View {
        VStack(alignment: .leading, spacing: sidebarRowSpacing) {
            modelPreparationStatus
            sectionHeader(.app)
            chatWindowItems
            if includesSettings {
                settingsFoot
            }
        }
    }

    /// A hairline over the one Settings row at the foot of the column.
    private var settingsFoot: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
                .padding(.horizontal, sidebarRowOuterPadding + sidebarRowHorizontalPadding)
                .padding(.vertical, MuesliTheme.spacing6)
                .accessibilityHidden(true)
            settingsFootItem
                .padding(.bottom, MuesliTheme.spacing12)
        }
    }

    @ViewBuilder
    private var sidebarHeader: some View {
        HStack(alignment: .center, spacing: MuesliTheme.spacing8) {
            // The brand mark is Raycast's coral diamond: a 10 point square, 2 point corners,
            // turned 45 degrees. It sits apart from any status, so its coral reads as the brand.
            RoundedRectangle(cornerRadius: SidebarViewMetrics.brandMarkCorner)
                .fill(MuesliTheme.recordingFill)
                .frame(width: rem(10), height: rem(10))
                .rotationEffect(.degrees(45))
                .frame(width: rem(16), height: rem(16))
                .accessibilityHidden(true)
            Text("Transcriber")
                .font(MuesliTheme.paneTitle())
                .foregroundStyle(MuesliTheme.textPrimary)
            Spacer(minLength: MuesliTheme.spacing8)
            sidebarToggleButton
        }
        .padding(.leading, sidebarRowOuterPadding + sidebarRowHorizontalPadding)
        .padding(.trailing, sidebarRowOuterPadding)
        .padding(.top, MuesliTheme.spacing4)
        .padding(.bottom, MuesliTheme.spacing6)
    }

    @ViewBuilder
    private var searchBar: some View {
        Button {
            onDestinationChosen()
            appState.globalSearchPresented = true
        } label: {
            HStack(spacing: MuesliTheme.spacing8) {
                MuesliIcon(.magnifyingGlass, size: MuesliTheme.glyphMedium)
                    .frame(width: sidebarIconColumnWidth)
                Text("Search")
                    .font(MuesliTheme.callout())
                Spacer(minLength: 0)
                MuesliShortcutHint(shortcut: SidebarShortcuts.search)
            }
            .foregroundStyle(MuesliTheme.textSecondary)
            .padding(.horizontal, sidebarRowHorizontalPadding)
            .frame(height: sidebarRowHeight)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowButtonStyle())
        .accessibilityLabel("Search all history")
        .accessibilityHint(SidebarShortcuts.search.label)
        .featureTourTarget(.searchSidebar)
        .padding(.horizontal, sidebarRowOuterPadding)
    }

    @ViewBuilder
    private var meetingsSection: some View {
        VStack(alignment: .leading, spacing: SidebarViewMetrics.meetingsSectionSpacing) {
            // Unfiled is a place in the folder browser without a folder id, so the Meetings row
            // does not claim the selection while the browser sits there.
            let isSelected = appState.selectedTab == .meetings && appState.selectedFolderID == nil
                && appState.folderBrowserLocation != .unfiled
            let showsRowActions = hoveredTab == .meetings || renamingFolderID != nil
            HStack(spacing: 0) {
                Button {
                    onDestinationChosen()
                    withAnimation(navigationAnimation) {
                        meetingsExpanded = true
                    }
                    // While a meeting records, the row is the way back into the
                    // live document rather than a way out of it.
                    if appState.isMeetingRecording, controller.openActiveMeetingNotes() {
                        return
                    }
                    controller.showMeetingsHome()
                } label: {
                    HStack(spacing: MuesliTheme.spacing8) {
                        MuesliIcon(.userSound, size: MuesliTheme.glyphMedium)
                            .foregroundStyle(isSelected ? MuesliTheme.accentText : MuesliTheme.textSecondary)
                            .frame(width: sidebarIconColumnWidth)
                        Text("Meetings")
                            .font(MuesliTheme.callout())
                            .foregroundStyle(isSelected ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                            .lineLimit(1)
                            .fixedSize()
                        if appState.isMeetingRecording {
                            // A static dot and a counting number keep Reduce Motion
                            // untouched while the recording stays visible here. A pause shows
                            // the amber dot alone: the narrow sidebar has no room for a word
                            // beside the name and the count, and the meeting page names it.
                            HStack(spacing: MuesliTheme.spacing6) {
                                Circle()
                                    .fill(appState.isMeetingRecordingPaused ? MuesliTheme.transcribing : MuesliTheme.recording)
                                    .frame(width: rem(7), height: rem(7))
                                if !appState.isMeetingRecordingPaused, let startedAt = controller.activeMeetingStartedAt {
                                    Text(startedAt, style: .timer)
                                        .lineLimit(1)
                                        .fixedSize()
                                }
                            }
                            .font(MuesliTheme.captionMedium())
                            .monospacedDigit()
                            .foregroundStyle(MuesliTheme.textSecondary)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel(appState.isMeetingRecordingPaused ? "Recording paused" : "Recording")
                        }
                        Spacer(minLength: 0)
                        if !showsRowActions {
                            Text(formattedCount(appState.totalMeetingCount))
                                .font(MuesliTheme.metadata())
                                .monospacedDigit()
                                .foregroundStyle(MuesliTheme.textTertiary)
                                .padding(.trailing, sidebarRowHorizontalPadding)
                                .accessibilityLabel("\(appState.totalMeetingCount) meetings")
                        }
                    }
                    .padding(.leading, sidebarRowHorizontalPadding)
                    .frame(maxWidth: .infinity, minHeight: sidebarRowHeight, maxHeight: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .modifier(SidebarDragSourceModifier(tab: .meetings, label: "Meetings"))
                }
                .buttonStyle(SidebarHeaderButtonStyle(isPressed: $meetingsHeaderPressed))
                .modifier(SidebarReorderModifier(tab: .meetings, label: "Meetings", savedOrder: $savedSidebarOrder, acceptsDrop: false))
                .accessibilityAddTraits(isSelected ? .isSelected : [])

                // The collapse and new folder controls show while the pointer is over the
                // row, so the row at rest reads as Raycast's one line: name and count.
                if showsRowActions {
                    Button {
                        withAnimation(navigationAnimation) {
                            meetingsExpanded.toggle()
                        }
                    } label: {
                        MuesliIcon(meetingsExpanded ? .caretDown : .caretRight, size: MuesliTheme.glyphSmall)
                            .foregroundStyle(isSelected ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
                            .frame(width: SidebarViewMetrics.meetingsHeaderActionWidth)
                            .frame(maxHeight: .infinity)
                    }
                    .buttonStyle(SidebarRowButtonStyle())
                    .help(meetingsExpanded ? "Collapse meeting folders" : "Expand meeting folders")
                    .accessibilityLabel(meetingsExpanded ? "Collapse meeting folders" : "Expand meeting folders")

                    Button(action: createNewFolder) {
                        MuesliIcon(.folderSimplePlus, size: MuesliTheme.glyphSmall)
                            .foregroundStyle(isSelected ? MuesliTheme.textSecondary : MuesliTheme.textTertiary)
                            .frame(width: SidebarViewMetrics.meetingsHeaderActionWidth)
                            // The trailing inset belongs to this target rather than a dead margin;
                            // it keeps the icon centers over the folder-count column below.
                            .padding(.trailing, SidebarViewMetrics.meetingsHeaderTrailingInset)
                            .frame(maxHeight: .infinity)
                    }
                    .buttonStyle(SidebarRowButtonStyle())
                    .help("New Meeting Folder")
                    .accessibilityLabel("New meeting folder")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(SidebarRowFeedback(isSelected: isSelected, isPressed: meetingsHeaderPressed))
            .onHover { hovering in trackHover(.meetings, hovering) }
            .help(SidebarShortcuts.help(for: .meetings, label: "Meetings", in: savedSidebarOrder))
            .padding(.horizontal, sidebarRowOuterPadding)
            .featureTourTarget(.meetingsSidebar)

            if meetingsExpanded {
                let folderTree = folderTreePresentation
                // Section children are indented as a group so nesting reads below the header.
                VStack(alignment: .leading, spacing: SidebarViewMetrics.meetingsSectionSpacing) {
                    ForEach(folderTree.visibleFolders) { folder in
                        let depth = folderTree.depth(of: folder)
                        let hasChildren = folderTree.hasChildren(folder.id)
                        let isCollapsed = collapsedFolderIDs.contains(folder.id)
                        if renamingFolderID == folder.id {
                            folderRenameField(folder: folder)
                                .padding(.leading, CGFloat(depth) * SidebarViewMetrics.folderDepthIndent)
                                .id(folder.id)
                        } else {
                            meetingFilterRow(
                                icon: "folder",
                                label: folder.name,
                                count: appState.meetingCountsByFolder[folder.id] ?? 0,
                                isSelected: appState.selectedTab == .meetings && appState.selectedFolderID == folder.id,
                                disclosureIcon: hasChildren ? (isCollapsed ? "chevron.right" : "chevron.down") : nil,
                                disclosureAction: hasChildren ? { toggleFolderCollapse(folder.id) } : nil
                            ) {
                                onDestinationChosen()
                                controller.openFolderBrowser(.folder(folder.id))
                            }
                            .padding(.leading, CGFloat(depth) * SidebarViewMetrics.folderDepthIndent)
                            .opacity(draggingFolderID == folder.id ? MuesliTheme.opacitySubtle : 1)
                            .onDrag {
                                draggingFolderID = folder.id
                                dragOrderedFolders = appState.folders
                                return NSItemProvider(object: "\(folder.id)" as NSString)
                            }
                            .onDrop(of: [.text], delegate: FolderDropDelegate(
                                folderID: folder.id,
                                dragOrderedFolders: $dragOrderedFolders,
                                draggingFolderID: $draggingFolderID,
                                commitOrder: { ids in controller.reorderFolders(ids: ids) }
                            ))
                            .dropDestination(for: String.self) { values, _ in
                                moveDroppedMeeting(values, to: folder.id)
                            }
                            .muesliItemContextMenu(
                                itemID: "folder-\(folder.id)",
                                title: folder.name,
                                sections: folderMenuSections(folder),
                                onSelect: { appState.selectedFolderID = folder.id }
                            )
                        }
                    }
                }
                .padding(.leading, SidebarViewMetrics.meetingsChildIndent)
                .padding(.horizontal, sidebarRowOuterPadding)
            }
        }
        .modifier(SidebarDropModifier(tab: .meetings, savedOrder: $savedSidebarOrder))
    }

    private func folderMenuSections(_ folder: MeetingFolder) -> [MuesliActionSection] {
        var actions = [
            MuesliAction(id: "folder-new", title: "New subfolder", symbol: "folder.badge.plus") {
                createNewSubfolder(parentID: folder.id)
            },
            MuesliAction(id: "folder-rename", title: "Rename", symbol: "pencil") {
                renamingFolderID = folder.id
                renamingFolderName = folder.name
            },
        ]
        if folder.parentID != nil {
            actions.append(MuesliAction(id: "folder-top", title: "Move to top level", symbol: "arrow.up.to.line") {
                controller.moveFolder(id: folder.id, toParent: nil)
            })
        }
        return [
            MuesliActionSection(id: "folder", title: folder.name, actions: actions),
            MuesliActionSection(id: "folder-delete", actions: [
                MuesliAction(id: "folder-delete", title: "Delete folder…", symbol: "trash", role: .destructive) {
                    folderToDelete = folder
                    showDeleteConfirmation = true
                },
            ]),
        ]
    }

    private func moveDroppedMeeting(_ values: [String], to folderID: Int64?) -> Bool {
        guard let value = values.first, value.hasPrefix("meeting-"),
              let id = Int64(value.dropFirst("meeting-".count)) else { return false }
        controller.moveMeeting(id: id, toFolder: folderID)
        return true
    }

    private func meetingFilterRowContent(icon: String, label: String, count: Int, isSelected: Bool) -> some View {
        HStack(spacing: MuesliTheme.spacing8) {
            MuesliStoredIcon(symbol: icon, size: MuesliTheme.glyphMedium)
                .foregroundStyle(isSelected ? MuesliTheme.accentText : MuesliTheme.textTertiary)
                .frame(width: sidebarIconColumnWidth)
            // 13 point like the other sidebar rows; the count takes only its own width at the
            // trailing edge, so a folder name keeps its room in the 196 point column.
            Text(label)
                .font(MuesliTheme.callout())
                .foregroundStyle(isSelected ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                .lineLimit(1)
            Spacer(minLength: MuesliTheme.spacing6)
            Text(formattedCount(count))
                .font(MuesliTheme.metadata())
                .monospacedDigit()
                .foregroundStyle(MuesliTheme.textTertiary)
                .fixedSize()
        }
        .padding(.horizontal, sidebarRowHorizontalPadding)
        .frame(minHeight: sidebarRowHeight)
    }

    /// Folder rows stay gestures so drag/drop and context menus keep working. They show
    /// hover and selection fills; a mouse-down fill would need a zero-distance gesture that
    /// competes with the drag source, so it is intentionally omitted.
    @ViewBuilder
    private func meetingFilterRow(
        icon: String,
        label: String,
        count: Int,
        isSelected: Bool,
        disclosureIcon: String? = nil,
        disclosureAction: (() -> Void)? = nil,
        action: @escaping () -> Void
    ) -> some View {
        let chooseDestination = {
            action()
        }
        meetingFilterRowContent(icon: icon, label: label, count: count, isSelected: isSelected)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(SidebarRowFeedback(isSelected: isSelected))
            .contentShape(Rectangle())
            .onTapGesture(perform: chooseDestination)
            // The row stays a gesture so folder drag/drop and context menus keep working; it is
            // one keyboard/VoiceOver element. The disclosure overlay below remains its own Button.
            .accessibilityElement(children: .combine)
            .muesliRowActivation(isSelected: isSelected, action: chooseDestination)
            .overlay(alignment: .leading) {
                if let disclosureIcon, let disclosureAction {
                    // Fills the indent left of the row; it never overlaps the row's own target.
                    Button(action: disclosureAction) {
                        MuesliStoredIcon(symbol: disclosureIcon, size: MuesliTheme.glyphSmall)
                            .foregroundStyle(MuesliTheme.textTertiary)
                            .frame(width: SidebarViewMetrics.folderDisclosureWidth, height: SidebarViewMetrics.folderDisclosureHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(SidebarRowButtonStyle())
                    .offset(x: -SidebarViewMetrics.folderDisclosureWidth)
                    .help(disclosureIcon == "chevron.right" ? "Show subfolders" : "Hide subfolders")
                    .accessibilityLabel(disclosureIcon == "chevron.right" ? "Show subfolders of \(label)" : "Hide subfolders of \(label)")
                }
            }
    }

    @ViewBuilder
    private func folderRenameField(folder: MeetingFolder) -> some View {
        HStack(spacing: MuesliTheme.spacing8) {
            MuesliIcon(.folderSimple, size: MuesliTheme.glyphSmall)
                .foregroundStyle(MuesliTheme.accentText)
                .frame(width: sidebarIconColumnWidth)
            TextField("Folder name", text: $renamingFolderName)
                .font(MuesliTheme.callout())
                .textFieldStyle(.plain)
                .onSubmit {
                    let trimmed = renamingFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty {
                        controller.renameFolder(id: folder.id, name: trimmed)
                    }
                    renamingFolderID = nil
                }
                // Escape leaves the name as it was, as a Finder rename does. In the compact
                // overlay the field takes this Escape before the overlay closes.
                .onExitCommand { renamingFolderID = nil }
        }
        .padding(.horizontal, sidebarRowHorizontalPadding)
        .padding(.vertical, MuesliTheme.spacing6)
        .background(
            RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                .fill(MuesliTheme.surfaceSelected.opacity(MuesliTheme.opacityStrong))
        )
    }

    private var folderTreePresentation: FolderTreePresentation {
        FolderTreePresentation(
            folders: dragOrderedFolders ?? appState.folders,
            collapsedFolderIDs: collapsedFolderIDs
        )
    }

    private func toggleFolderCollapse(_ folderID: Int64) {
        withAnimation(MuesliMotion.animation(.easeInOut(duration: 0.12), reduceMotion: reduceMotion)) {
            if collapsedFolderIDs.contains(folderID) {
                collapsedFolderIDs.remove(folderID)
            } else {
                collapsedFolderIDs.insert(folderID)
            }
        }
    }

    private func createNewFolder() {
        if let id = controller.createFolder(name: "New Folder") {
            withAnimation(navigationAnimation) {
                meetingsExpanded = true
            }
            renamingFolderID = id
            renamingFolderName = "New Folder"
            controller.showMeetingsHome(folderID: id)
        }
    }

    private func createNewSubfolder(parentID: Int64) {
        if let id = controller.createSubfolder(name: "New Folder", parentID: parentID) {
            withAnimation(navigationAnimation) {
                meetingsExpanded = true
                collapsedFolderIDs.remove(parentID)
            }
            renamingFolderID = id
            renamingFolderName = "New Folder"
            controller.showMeetingsHome(folderID: id)
        }
    }

    private func revealRenamedFolder(_ folderID: Int64?, using proxy: ScrollViewProxy) {
        // A new folder enters rename mode straight away; in a long tree its row can be below
        // the visible area, so bring it into view.
        guard let folderID else { return }
        Task { @MainActor in
            await Task.yield()
            withAnimation(navigationAnimation) {
                proxy.scrollTo(folderID, anchor: .center)
            }
        }
    }

    @ViewBuilder
    private var modelPreparationStatus: some View {
        if let title = appState.modelPreparationTitle {
            HStack(spacing: MuesliTheme.spacing8) {
                Group {
                    if appState.modelPreparationIsComplete {
                        MuesliIcon(.checkCircle, size: MuesliTheme.glyphMedium, weight: .state)
                            .foregroundStyle(MuesliTheme.successText)
                    } else if appState.isModelPreparingAfterDownload || appState.modelPreparationProgress == nil {
                        ProgressView()
                            .controlSize(MuesliTheme.controlSize(.small))
                            .frame(width: rem(16), height: rem(16))
                    } else {
                        ProgressView(value: appState.modelPreparationProgress ?? 0, total: 1)
                            .progressViewStyle(.circular)
                            .controlSize(MuesliTheme.controlSize(.small))
                            .frame(width: rem(16), height: rem(16))
                    }
                }
                .frame(width: sidebarIconColumnWidth, height: sidebarIconColumnWidth)

                VStack(alignment: .leading, spacing: SidebarViewMetrics.preparationStatusLineSpacing) {
                    Text(title)
                        .font(MuesliTheme.sectionHeading())
                        .foregroundStyle(MuesliTheme.textSecondary)
                        .lineLimit(1)
                    if let detail = appState.modelPreparationDetail, !detail.isEmpty {
                        Text(detail)
                            .font(MuesliTheme.metadata())
                            .foregroundStyle(MuesliTheme.textTertiary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, sidebarRowHorizontalPadding)
            .padding(.vertical, MuesliTheme.spacing8)
            .background(
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .fill(MuesliTheme.backgroundRaised)
            )
            .overlay(
                RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall)
                    .strokeBorder(MuesliTheme.surfaceBorder, lineWidth: 1)
            )
            .padding(.horizontal, sidebarRowOuterPadding)
            .padding(.bottom, MuesliTheme.spacing4)
        }
    }

    @ViewBuilder
    private func sidebarItem(tab: DashboardTab, icon: String, label: String) -> some View {
        let isSelected = appState.selectedTab == tab
        Button {
            onDestinationChosen()
            if let feature = NewFeature.sidebar(tab) {
                NewFeatureDiscovery.shared.markUsed(feature)
            }
            withAnimation(navigationAnimation) {
                if tab == .timeTurner {
                    appState.searchQuery = ""
                    appState.selectedTab = .timeTurner
                } else if tab == .vidshots {
                    appState.searchQuery = ""
                    appState.selectedVidshotID = nil
                    appState.selectedTab = .vidshots
                } else if tab == .meetingChat {
                    controller.showMeetingChatIndex()
                } else {
                    appState.selectedTab = tab
                }
            }
        } label: {
            HStack(spacing: MuesliTheme.spacing8) {
                Group {
                    if tab == .vidshots { VidshotIcon().frame(width: rem(14), height: rem(14)) }
                    else if tab == .timeTurner { Image(nsImage: TimeTurnerIcon.image(scale: MuesliTheme.zoom.factor)) }
                    else { MuesliStoredIcon(symbol: icon, size: MuesliTheme.glyphMedium) }
                }
                    .foregroundStyle(isSelected ? MuesliTheme.accentText : MuesliTheme.textSecondary)
                    .frame(width: sidebarIconColumnWidth, height: sidebarIconColumnWidth, alignment: .center)
                Text(label)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(isSelected ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                Spacer(minLength: 0)
                if let feature = NewFeature.sidebar(tab) {
                    NewFeatureBadge(feature: feature)
                }
                rowAccessory(tab)
            }
            .padding(.leading, sidebarRowHorizontalPadding)
            .padding(.trailing, sidebarRowHorizontalPadding)
            .frame(minHeight: sidebarRowHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .modifier(SidebarDragSourceModifier(tab: tab, label: label))
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: isSelected))
        .focused($focusedTab, equals: tab)
        .onHover { hovering in trackHover(tab, hovering) }
        .help(SidebarShortcuts.help(for: tab, label: label, in: savedSidebarOrder))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .padding(.horizontal, sidebarRowOuterPadding)
        .featureTourTarget(tab.sidebarFeatureTourTarget)
        .modifier(OptionalSidebarReorderModifier(tab: tab, label: label, savedOrder: $savedSidebarOrder))
    }

    /// The one Settings row at the foot of the column. It opens the Settings page like any other
    /// destination and is selected while that page is open. An app or model update waiting draws
    /// the compact text-only update badge beside it as its own button, so the Settings label
    /// stays on one line and the badge is the direct route to the update.
    private var settingsFootItem: some View {
        ViewThatFits(in: .horizontal) {
            settingsRowContent(badgeSize: .label)
            settingsRowContent(badgeSize: .indicator)
        }
        .padding(.horizontal, sidebarRowOuterPadding)
    }

    /// The Settings row reserves the icon column and the whole label before the update badge,
    /// so the badge drops to its indicator rather than letting the label truncate. The Settings
    /// button and the badge are separate controls, so the badge opens the update destination.
    private func settingsRowContent(badgeSize: MuesliUpdateBadge.Size) -> some View {
        let isSelected = appState.selectedTab == .settings
        return HStack(spacing: MuesliTheme.spacing6) {
            Button {
                onDestinationChosen()
                openSettingsFromSidebar()
            } label: {
                HStack(spacing: 0) {
                    MuesliStoredIcon(symbol: DashboardTab.settings.sidebarIcon, size: MuesliTheme.glyphMedium)
                        .foregroundStyle(isSelected ? MuesliTheme.accentText : MuesliTheme.textSecondary)
                        .frame(width: rem(SidebarUpdateRowLogic.iconColumnWidth), height: rem(SidebarUpdateRowLogic.iconColumnWidth), alignment: .center)
                    Text(DashboardTab.settings.sidebarLabel)
                        .font(MuesliTheme.callout())
                        .foregroundStyle(isSelected ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.leading, rem(SidebarUpdateRowLogic.rowGap))
                        .layoutPriority(2)
                    Spacer(minLength: rem(SidebarUpdateRowLogic.rowGap))
                    if settingsUpdateStatus == nil, hoveredSettingsRow {
                        MuesliShortcutHint(shortcut: SidebarShortcuts.settings)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, sidebarRowHorizontalPadding)
                .frame(minHeight: sidebarRowHeight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(SidebarRowButtonStyle(isSelected: isSelected))
            .onHover { hoveredSettingsRow = $0 }
            .help(settingsUpdateStatus?.help ?? "Settings (\(SidebarShortcuts.settings.label))")
            .accessibilityLabel(DashboardTab.settings.sidebarLabel)
            .accessibilityValue(SidebarUpdateRowLogic.accessibilityValue(updateLabel: settingsUpdateStatus?.accessibleName,
                                                                          tooltip: settingsUpdateStatus?.help))
            .accessibilityHint("Opens the Settings page")
            .accessibilityIdentifier("sidebar.settings")
            .featureTourTarget(DashboardTab.settings.sidebarFeatureTourTarget)
            if let status = settingsUpdateStatus {
                MuesliUpdateBadge(state: status.state, destination: status.destination) {
                    onDestinationChosen()
                    openUpdateBadge()
                }
                .environment(\.muesliUpdateBadgeSize, badgeSize)
                .layoutPriority(1)
            }
        }
    }

    private var collapsedSettingsItem: some View {
        let isSelected = appState.selectedTab == .settings
        return Button {
            onDestinationChosen()
            openSettingsFromSidebar()
        } label: {
            MuesliStoredIcon(symbol: DashboardTab.settings.sidebarIcon, size: MuesliTheme.glyphLarge)
                .foregroundStyle(isSelected ? MuesliTheme.accentText : MuesliTheme.textSecondary)
                .frame(width: rem(40), height: rem(36))
                .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: isSelected))
        .help(settingsUpdateStatus?.help ?? "Settings (\(SidebarShortcuts.settings.label))")
        .accessibilityLabel(DashboardTab.settings.sidebarLabel)
        .accessibilityValue(settingsUpdateStatus?.accessibleName ?? "")
        .accessibilityIdentifier("sidebar.settings")
        .overlay(alignment: .topTrailing) {
            if settingsUpdateStatus != nil {
                Circle()
                    .fill(MuesliTheme.accent)
                    .frame(width: rem(7), height: rem(7))
                    .offset(x: rem(-6), y: rem(6))
                    .accessibilityHidden(true)
                    // Decorative: clicks belong to the Settings button underneath.
                    .allowsHitTesting(false)
            }
        }
        .featureTourTarget(DashboardTab.settings.sidebarFeatureTourTarget)
    }

    /// Chat and its Terminal face open the separate chat window rather than a page, so the
    /// library stays where it was. Private mode hides the Terminal row, because the terminal
    /// is off while it is on.
    @ViewBuilder
    private var chatWindowItems: some View {
        sidebarItem(tab: .meetingChat, icon: DashboardTab.meetingChat.sidebarIcon, label: DashboardTab.meetingChat.sidebarLabel)
        if AgentTerminalScreenPolicy.sidebarItemVisible(privateMode: appState.privateMode) {
            sidebarWindowItem(mode: .terminal, icon: ChatPageMode.terminal.symbolName, label: ChatPageMode.terminal.label)
        }
    }

    private func sidebarWindowItem(mode: ChatPageMode, icon: String, label: String) -> some View {
        Button {
            onDestinationChosen()
            controller.showMeetingChatWindow(mode: mode)
        } label: {
            HStack(spacing: MuesliTheme.spacing8) {
                MuesliStoredIcon(symbol: icon, size: MuesliTheme.glyphMedium)
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .frame(width: sidebarIconColumnWidth, height: sidebarIconColumnWidth, alignment: .center)
                Text(label)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, sidebarRowHorizontalPadding)
            .frame(minHeight: sidebarRowHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: false))
        .help(label)
        .accessibilityLabel(label)
        .padding(.horizontal, sidebarRowOuterPadding)
    }

    @ViewBuilder
    private var collapsedChatItems: some View {
        collapsedItem(tab: .meetingChat, icon: DashboardTab.meetingChat.sidebarIcon, label: DashboardTab.meetingChat.sidebarLabel)
        if AgentTerminalScreenPolicy.sidebarItemVisible(privateMode: appState.privateMode) {
            collapsedWindowItem(mode: .terminal, icon: ChatPageMode.terminal.symbolName, label: ChatPageMode.terminal.label)
        }
    }

    private func collapsedWindowItem(mode: ChatPageMode, icon: String, label: String) -> some View {
        Button {
            onDestinationChosen()
            controller.showMeetingChatWindow(mode: mode)
        } label: {
            MuesliStoredIcon(symbol: icon, size: MuesliTheme.glyphLarge)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(40), height: rem(36))
                .background(Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: false))
        .help(label)
        .accessibilityLabel(label)
    }

    private var navigationAnimation: Animation? {
        MuesliMotion.animation(MuesliMotion.navigation, reduceMotion: reduceMotion)
    }

    /// The gray accessory on the right of a row: its View menu key while the pointer is over it
    /// or the keyboard rests on it, else its count when it has one. The column is a fixed width
    /// for both, so the hint never shifts the row.
    @ViewBuilder
    private func rowAccessory(_ tab: DashboardTab) -> some View {
        let accessory = SidebarRowAccessory.accessory(
            for: tab, isHovered: hoveredTab == tab, isFocused: focusedTab == tab,
            dictationCount: appState.dictationStats.totalSessions,
            dictionaryCount: appState.config.customWords.count,
            savedOrder: savedSidebarOrder)
        Group {
            switch accessory {
            case .shortcut(let shortcut):
                MuesliShortcutHint(shortcut: shortcut)
                    .accessibilityHidden(true)
            case .count(let count):
                Text(formattedCount(count))
                    .font(MuesliTheme.metadata())
                    .monospacedDigit()
                    .foregroundStyle(MuesliTheme.textTertiary)
            case .none:
                EmptyView()
            }
        }
        .frame(width: rem(SidebarRowAccessory.trailingColumnWidth), alignment: .trailing)
    }

    /// Shortens a large count so it keeps the trailing column's width: 1.2k, then 12k.
    private func formattedCount(_ count: Int) -> String {
        if count < 1000 { return "\(count)" }
        if count < 10000 {
            let k = Double(count) / 1000.0
            return String(format: "%.1fk", Double(Int(k * 10)) / 10.0)
        }
        return "\(count / 1000)k"
    }

    private func trackHover(_ tab: DashboardTab, _ hovering: Bool) {
        if hovering {
            hoveredTab = tab
        } else if hoveredTab == tab {
            hoveredTab = nil
        }
    }

}

// MARK: - 4b. FOLDER TREE PRESENTATION
/// The visible folders of the sidebar tree in their saved order, with each folder's depth and
/// its children, so the nested list hides the rows under a collapsed parent.
private struct FolderTreePresentation {
    let visibleFolders: [MeetingFolder]
    let depthByID: [Int64: Int]
    let childrenByParent: [Int64: [Int64]]

    init(folders: [MeetingFolder], collapsedFolderIDs: Set<Int64>) {
        let byID = Dictionary(uniqueKeysWithValues: folders.map { ($0.id, $0) })
        var childrenByParent: [Int64: [Int64]] = [:]
        for folder in folders {
            if let parentID = folder.parentID {
                childrenByParent[parentID, default: []].append(folder.id)
            }
        }

        var depthCache: [Int64: Int] = [:]
        func depth(for folder: MeetingFolder, visited: Set<Int64> = []) -> Int {
            if let cached = depthCache[folder.id] { return cached }
            guard let parentID = folder.parentID,
                  let parent = byID[parentID],
                  !visited.contains(folder.id) else {
                depthCache[folder.id] = 0
                return 0
            }
            var nextVisited = visited
            nextVisited.insert(folder.id)
            let value = 1 + depth(for: parent, visited: nextVisited)
            depthCache[folder.id] = value
            return value
        }

        var hiddenCache: [Int64: Bool] = [:]
        func isHidden(_ folder: MeetingFolder, visited: Set<Int64> = []) -> Bool {
            if let cached = hiddenCache[folder.id] { return cached }
            guard let parentID = folder.parentID,
                  let parent = byID[parentID],
                  !visited.contains(folder.id) else {
                hiddenCache[folder.id] = false
                return false
            }
            if collapsedFolderIDs.contains(parentID) {
                hiddenCache[folder.id] = true
                return true
            }
            var nextVisited = visited
            nextVisited.insert(folder.id)
            let hidden = isHidden(parent, visited: nextVisited)
            hiddenCache[folder.id] = hidden
            return hidden
        }

        var computedDepths: [Int64: Int] = [:]
        for folder in folders {
            computedDepths[folder.id] = depth(for: folder)
        }

        self.visibleFolders = folders.filter { !isHidden($0) }
        self.depthByID = computedDepths
        self.childrenByParent = childrenByParent
    }

    func depth(of folder: MeetingFolder) -> Int {
        depthByID[folder.id] ?? 0
    }

    func hasChildren(_ folderID: Int64) -> Bool {
        !(childrenByParent[folderID] ?? []).isEmpty
    }
}

// MARK: - 5. FOLDER DROP DELEGATE
struct FolderDropDelegate: DropDelegate {
    let folderID: Int64
    @Binding var dragOrderedFolders: [MeetingFolder]?
    @Binding var draggingFolderID: Int64?
    let commitOrder: ([Int64]) -> Void

    func dropEntered(info: DropInfo) {
        guard let dragID = draggingFolderID, dragID != folderID,
              var folders = dragOrderedFolders else { return }
        guard canReorder(dragID: dragID, targetID: folderID, folders: folders),
              let fromIndex = folders.firstIndex(where: { $0.id == dragID }),
              let toIndex = folders.firstIndex(where: { $0.id == folderID }) else { return }

        let draggedSubtree = subtreeIDs(rootedAt: dragID, folders: folders)
        let movedFolders = folders.filter { draggedSubtree.contains($0.id) }
        folders.removeAll { draggedSubtree.contains($0.id) }
        guard let adjustedTargetIndex = folders.firstIndex(where: { $0.id == folderID }) else { return }
        let insertionIndex: Int
        if toIndex > fromIndex {
            let targetSubtree = subtreeIDs(rootedAt: folderID, folders: folders)
            let lastTargetIndex = folders.indices.last { targetSubtree.contains(folders[$0].id) } ?? adjustedTargetIndex
            insertionIndex = lastTargetIndex + 1
        } else {
            insertionIndex = adjustedTargetIndex
        }

        MuesliMotion.perform {
            folders.insert(contentsOf: movedFolders, at: insertionIndex)
            dragOrderedFolders = folders
        }
    }

    func performDrop(info: DropInfo) -> Bool {
        if let folders = dragOrderedFolders {
            commitOrder(folders.map(\.id))
        }
        draggingFolderID = nil
        dragOrderedFolders = nil
        return true
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        guard let dragID = draggingFolderID,
              let folders = dragOrderedFolders,
              canReorder(dragID: dragID, targetID: folderID, folders: folders) else {
            return nil
        }
        return DropProposal(operation: .move)
    }

    private func canReorder(dragID: Int64, targetID: Int64, folders: [MeetingFolder]) -> Bool {
        guard dragID != targetID,
              let dragged = folders.first(where: { $0.id == dragID }),
              let target = folders.first(where: { $0.id == targetID }) else {
            return false
        }
        return dragged.parentID == target.parentID
    }

    private func subtreeIDs(rootedAt rootID: Int64, folders: [MeetingFolder]) -> Set<Int64> {
        var childrenByParent: [Int64: [Int64]] = [:]
        for folder in folders {
            if let parentID = folder.parentID {
                childrenByParent[parentID, default: []].append(folder.id)
            }
        }

        var result: Set<Int64> = []
        func visit(_ id: Int64) {
            guard result.insert(id).inserted else { return }
            for childID in childrenByParent[id] ?? [] {
                visit(childID)
            }
        }
        visit(rootID)
        return result
    }
}


// MARK: - 9. SIDEBAR TOGGLE FOCUS
/// Binds the sidebar toggle to the layout's focus state when it is drawn in a focusable slot.
private struct SidebarToggleFocus: ViewModifier {
    let focus: FocusState<DashboardSidebarFocus?>.Binding?
    let value: DashboardSidebarFocus?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let focus, let value {
            content.focused(focus, equals: value)
        } else {
            content
        }
    }
}

// MARK: - XCODE PREVIEW
#if DEBUG
#Preview("Sidebar", traits: .fixedLayout(width: 300, height: 720)) {
    let library = SampleLibrary.preview()
    return SidebarView(appState: library.controller.appState, controller: library.controller)
}
#endif

// MARK: - 10. SIDEBAR VIEW METRICS
/// Local lengths for the sidebar header, brand mark and status rows. The theme applies the window
/// zoom when it reads a length.
private enum SidebarViewMetrics {
    static var sectionHeaderTopInset: CGFloat { rem(10) }
    static var sectionHeaderBottomInset: CGFloat { rem(3) }
    static var brandMarkCorner: CGFloat { rem(2) }
    static var meetingsSectionSpacing: CGFloat { rem(2) }
    static var meetingsHeaderActionWidth: CGFloat { rem(26) }
    static var meetingsHeaderTrailingInset: CGFloat { rem(4) }
    static var meetingsChildIndent: CGFloat { rem(14) }
    static var folderDepthIndent: CGFloat { rem(16) }
    static var folderDisclosureWidth: CGFloat { rem(22) }
    static var folderDisclosureHeight: CGFloat { rem(28) }
    static var preparationStatusLineSpacing: CGFloat { rem(1) }
}
