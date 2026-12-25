// ───────────────────────────────────────────────────────────────
// MODULE: Sidebar View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import SwiftUI
import TranscriberCore
import UniformTypeIdentifiers

// MARK: - 1b. RAIL SCROLL RULES
/// The compact rail's scroll rules: the selected destination is centred so its whole glyph and
/// selected plate are visible at any zoom, and the Settings row stays pinned at the foot.
enum SidebarRailLogic {
    static let scrollAnchor: UnitPoint = .center

    /// The numbered destinations that scroll, in the order the rail draws them. Chat stands where
    /// the App section stands, Terminal keeps its direct action and only Settings stays pinned.
    static func scrollingTabs(from saved: String) -> [DashboardTab] {
        SidebarOrder.numberedDisplayOrder(from: saved)
    }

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
    /// The overlay closes like a panel, so its toggle is a close mark behind the esc key cap.
    var closesOverlay = false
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
        // The close target's own margin is the space after the key cap.
        HStack(spacing: 0) {
            if closesOverlay {
                TranscriberShortcutHint(shortcut: .escape)
                    .accessibilityHidden(true)
            }
            Button(action: action) {
                TranscriberIcon(closesOverlay ? .x : .sidebarSimple, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(closesOverlay ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                    .frame(width: rem(Self.targetSize), height: rem(Self.targetSize))
                    .contentShape(Rectangle())
            }
            .buttonStyle(SidebarRowButtonStyle())
            .help(helpText)
            .accessibilityLabel(accessibilityTitle)
            .accessibilityIdentifier(Self.accessibilityIdentifier)
        }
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
    let controller: TranscriberController
    var isCollapsed: Bool = false
    /// Drawn as the compact overlay, which opens with the keyboard on the selected row.
    var isOverlay = false
    var onToggleCollapsed: () -> Void = {}
    var onDestinationChosen: () -> Void = {}
    var surface: Color = TranscriberTheme.backgroundBase
    var toggleFocus: FocusState<DashboardSidebarFocus?>.Binding? = nil
    var toggleFocusValue: DashboardSidebarFocus? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.meetingRecordingElapsedText) private var pinnedElapsedText
    @Environment(\.sidebarRenderState) private var renderState
    @AppStorage(SidebarOrder.preferenceKey) private var storedSidebarOrder = ""
    /// The order a move made while a reference picture supplies its own.
    @State private var renderedSidebarOrder: String?
    /// A reference picture supplies its order through the render state, never through the
    /// operator's preference domain. The running app keeps writing the same preference value.
    private var savedSidebarOrder: String {
        get { renderedSidebarOrder ?? renderState?.sidebarOrder ?? storedSidebarOrder }
        nonmutating set {
            if renderState?.sidebarOrder != nil {
                renderedSidebarOrder = newValue
            } else {
                storedSidebarOrder = newValue
            }
        }
    }
    private var savedSidebarOrderBinding: Binding<String> {
        Binding(get: { savedSidebarOrder }, set: { savedSidebarOrder = $0 })
    }
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    /// Holds the folds where a column is drawn without a window around it.
    @State private var ownFolds = DashboardSidebarPresentation()
    /// The folder tree, built once per change of its inputs instead of on every pass of body.
    /// The memo is a class on purpose: body only reads through it, and a pass that changes no
    /// input reuses the tree it kept.
    @State private var folderTreeMemo = FolderTreeMemo()
    /// How each selectable row of the full list stands, for the reveal of the selected one.
    @State private var rowStandings = SidebarRowStandings()
    private var folds: DashboardSidebarPresentation { dashboardSidebar ?? ownFolds }
    private var meetingsExpanded: Bool {
        get { folds.showsMeetingFolders }
        nonmutating set { folds.showsMeetingFolders = newValue }
    }
    @State private var meetingsHeaderPressed = false
    @State private var renamingFolderID: Int64?
    @State private var renamingFolderName = ""
    @State private var renameWarning: String?
    @State private var folderToDelete: MeetingFolder?
    @State private var showDeleteConfirmation = false
    @State private var hoveredFolder: Int64?
    /// The folder row under a held mouse button. The row answers a tap rather than being a button,
    /// so it has to tell its own plate about the press.
    @State private var pressedFolder: Int64?
    /// Bumps on every hover change so a pending clear only fires when nothing re-entered.
    @State private var hoverGeneration = 0
    @State private var hoversLiveMeeting = false
    /// The row whose name does not fit its room. The window draws that name whole, so the system
    /// tooltip leaves the row alone.
    @State private var cutName: SidebarNameTipRow?
    /// The cut name the pointer has rested on long enough.
    @State private var shownName: SidebarNameTipRow?
    /// A press or a menu puts the name away until the pointer leaves the row.
    @State private var quietName: SidebarNameTipRow?
    private var collapsedFolderIDs: Set<Int64> {
        get { folds.foldedFolderIDs }
        nonmutating set { folds.foldedFolderIDs = newValue }
    }
    /// The row under the pointer, which shows its View menu key in place of its count.
    @State private var hoveredTab: DashboardTab?
    @State private var hoveredSettingsRow = false
    /// The destination holding keyboard focus, which shows the same shortcut hint as hover.
    @FocusState private var focusedTab: DashboardTab?
    @FocusState private var focusedSection: SidebarSection?
    /// The folder row holding keyboard focus, which the arrow keys walk through the tree.
    @FocusState private var focusedFolder: Int64?
    @FocusState private var renameFocused: Bool
    /// The folder whose grip holds keyboard focus, which keeps the grip in view under it.
    @FocusState private var focusedGrip: Int64?
    /// True while any control of the column holds the keyboard. It is bound to the whole column, so
    /// a control added later is covered without a focus state of its own.
    @FocusState private var holdsKeys: Bool
    @State private var keyHolderID = UUID()
    /// The folder whose rename just ended, which takes the keyboard back once its row is drawn.
    @State private var folderAwaitingFocus: Int64?
    @State private var focusModality = TranscriberFocusModality.shared
    /// Raycast list density: one row is 28 points, one point apart.
    private var sidebarRowHeight: CGFloat { rem(SidebarMetrics.rowHeight) }
    private var sidebarRowSpacing: CGFloat { rem(1) }

    /// The one pending update decision the Settings row, its badge, tooltip, VoiceOver value,
    /// collapsed dot and routes read, shared with the update badge atom and the Settings page.
    private var settingsUpdateStatus: TranscriberUpdateBadge.Status? {
        TranscriberUpdateBadge.status(sparkle: appState.sparkleUpdateStatus,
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
        let _ = PerformanceCounters.count(.sidebarBodyRuns)
        Group {
            if isCollapsed {
                collapsedSidebar
            } else {
                expandedSidebar
            }
        }
        .focused($holdsKeys)
        // A page's list would otherwise take the arrows, Return, Space and Escape before this column.
        // The overlay can draw for the first time with the focus already inside it.
        .onChange(of: holdsKeys, initial: true) { _, holds in
            if holds { appState.sidebarKeyHolders.insert(keyHolderID) } else { appState.sidebarKeyHolders.remove(keyHolderID) }
        }
        .onDisappear { appState.sidebarKeyHolders.remove(keyHolderID) }
        .onAppear { if isOverlay { focusSelectedRow() } }
        // A press in the page moves the reader there without moving the focus, since a list row
        // answers a tap and takes no focus itself. The hold has to end with that press.
        .background { SidebarPagePressMonitor(isActive: holdsKeys) { holdsKeys = false } }
        .background {
            Color.clear
                .transcriberKeyMonitor(isActive: focusedMenuItemID != nil) { command, _ in
                    guard command == .itemMenu, let focusedMenuItemID else { return false }
                    return TranscriberSecondaryClickRegistry.shared.trigger(itemID: focusedMenuItemID)
                }
                // The pages leave the menu keys to this column while it holds the keyboard.
                .environment(\.transcriberListKeysSuspended, false)
        }
    }

    private var focusedMenuItemID: String? {
        SidebarItemMenu.itemID(focusedFolder: focusedFolder ?? focusedGrip, focusedTab: focusedTab,
                               focusedSection: focusedSection)
    }

    /// The overlay opens on the row of the page behind it, or on its close button when no row
    /// leads to that page.
    private func focusSelectedRow() {
        switch SidebarOverlayFocus.target(selectedTab: appState.selectedTab, selectedFolderID: appState.selectedFolderID,
                                          folders: appState.folders) {
        case .folder(let id): focusedFolder = id
        case .tab(let tab): focusedTab = tab
        case nil: toggleFocus?.wrappedValue = toggleFocusValue
        }
    }

    /// The capture control pinned under the sidebar header on every page: the primary Start
    /// meeting button at rest, or a live pill for the meeting that records, which opens that
    /// meeting in one click and keeps Stop beside it. A meeting that only processes leaves the
    /// microphone free, so its pill sits under the button instead of replacing it.
    @ViewBuilder private var captureControl: some View {
        let state = SidebarCaptureLogic.state(
            activeID: appState.activeMeetingCaptureID,
            processingIDs: Array(appState.meetingProcessingStageByMeeting.keys),
            isRecording: appState.isMeetingRecording && !appState.isMeetingCaptureEnding,
            isPaused: appState.isMeetingRecordingPaused
        )
        switch state {
        case .idle:
            startMeetingButton
        case .live(let id, let paused):
            livePill(id: id, live: true, paused: paused)
            MeetingAudioWarningSidebarNotice(appState: appState, meetingID: id, isCollapsed: isCollapsed)
        case .processing(let id):
            VStack(spacing: 0) {
                startMeetingButton
                livePill(id: id, live: false, paused: false)
                    .padding(.top, -TranscriberTheme.spacing6)
            }
        case .pausedAndProcessing(let liveID, let processingID):
            VStack(spacing: 0) {
                startMeetingButton
                livePill(id: liveID, live: true, paused: true)
                    .padding(.top, -TranscriberTheme.spacing6)
                livePill(id: processingID, live: false, paused: false)
                    .padding(.top, -TranscriberTheme.spacing6)
            }
        }
    }

    private var startMeetingButton: some View {
        let busy = appState.isMeetingRecording || appState.isMeetingStarting
        return Button {
            onDestinationChosen()
            controller.startMeetingFromCurrentPage()
        } label: {
            HStack(spacing: TranscriberTheme.spacing6) {
                TranscriberIcon(.microphone, size: TranscriberTheme.glyphMedium)
                if !isCollapsed {
                    Text(TranscriberCreationActions.newMeetingTitle).font(TranscriberTheme.captionMedium()).lineLimit(1)
                    Spacer(minLength: 0)
                    TranscriberShortcutHint(shortcut: MeetingsBottomEdge.newMeetingShortcut)
                }
            }
            .padding(.horizontal, isCollapsed ? 0 : sidebarRowHorizontalPadding)
            // The rail's target is that of its other items.
            .frame(width: isCollapsed ? SidebarViewMetrics.railItem.width : nil)
            .frame(maxWidth: isCollapsed ? nil : .infinity,
                   minHeight: isCollapsed ? TranscriberTheme.largeControlHeight : TranscriberTheme.controlHeight)
        }
        .buttonStyle(.transcriber(.primary))
        .disabled(busy)
        .help("\(TranscriberCreationActions.newMeetingTitle) (\(MeetingsBottomEdge.newMeetingShortcut.label))")
        .accessibilityLabel(TranscriberCreationActions.newMeetingTitle)
        .accessibilityIdentifier("dashboard.sidebar.startMeeting")
        .padding(.horizontal, sidebarRowOuterPadding)
        .padding(.vertical, TranscriberTheme.spacing6)
    }

    /// Two lines, because one line of the sidebar cannot hold a meeting title and its state: the
    /// title over the dot, the state in words and the elapsed clock. The rail keeps the dot alone,
    /// and its tooltip carries both lines.
    private func livePill(id: Int64, live: Bool, paused: Bool) -> some View {
        let title = SidebarCaptureLogic.pillTitle(
            meetingTitle: appState.folderBrowserMeetings.first { $0.id == id }?.title, live: live)
        let status = SidebarCaptureLogic.pillStatus(live: live, paused: paused)
        // On the rail Stop stands well clear of the pill, since a press on the wrong one of the two
        // ends the recording.
        let layout = isCollapsed ? AnyLayout(VStackLayout(spacing: TranscriberTheme.spacing12)) : AnyLayout(HStackLayout(spacing: TranscriberTheme.spacing4))
        return layout {
            Button {
                onDestinationChosen()
                if live, controller.openActiveMeetingNotes() { return }
                controller.showMeetingDocument(id: id)
            } label: {
                pillLabel(title: title, status: status, live: live, paused: paused)
            }
            .buttonStyle(SidebarRowButtonStyle())
            // Behind the button's own plate, so hover and press stay visible on the pill.
            .background(TranscriberTheme.surfaceSelected, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
            .help(!isCollapsed && cutName == .liveMeeting ? "" : "Open \(title), \(status.lowercased())")
            .onHover { hovering in
                hoversLiveMeeting = hovering
                forgetName()
            }
            .background { nameTipPlate(for: .liveMeeting, title: title) }
            .accessibilityLabel("\(title), \(status.lowercased())")
            .accessibilityHint("Opens the meeting")
            .accessibilityIdentifier("dashboard.sidebar.liveMeeting")
            if live {
                Button { controller.requestStopMeetingRecording() } label: {
                    // The filled red stop stays in the recording bar alone; here the coral glyph
                    // sits on the secondary plate.
                    TranscriberIcon(.stop, size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(TranscriberTheme.destructiveText)
                        // The rail's target is that of its other items.
                        .frame(width: isCollapsed ? SidebarViewMetrics.railItem.width : TranscriberTheme.controlHeight,
                               height: isCollapsed ? SidebarViewMetrics.railItem.height : TranscriberTheme.controlHeight)
                }
                .buttonStyle(.transcriber(.secondary))
                .help("Stop meeting")
                .accessibilityLabel("Stop meeting")
            }
        }
        .padding(.horizontal, sidebarRowOuterPadding)
        .padding(.vertical, TranscriberTheme.spacing6)
    }

    @ViewBuilder
    private func pillLabel(title: String, status: String, live: Bool, paused: Bool) -> some View {
        let dot = Circle()
            .fill(paused || !live ? TranscriberTheme.transcribing : TranscriberTheme.recording)
            .frame(width: TranscriberTheme.spacing8, height: TranscriberTheme.spacing8)
        if isCollapsed {
            // The rail has no room for the title or the state, so the dot carries the clock.
            VStack(spacing: TranscriberTheme.spacing4) {
                dot
                if live {
                    pillClock.font(TranscriberTheme.metadataMonospaced())
                }
            }
            .padding(.vertical, TranscriberTheme.spacing6)
            .frame(maxWidth: .infinity, minHeight: TranscriberTheme.controlHeight)
        } else {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                Text(title)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background { nameProbe(for: .liveMeeting, name: title, font: TranscriberTheme.nativeFont(size: 12, weight: .medium)) }
                HStack(spacing: TranscriberTheme.spacing6) {
                    dot
                    // Whole beside any title, which alone gives way to the pill edge.
                    Text(status)
                        .foregroundStyle(paused ? TranscriberTheme.warningText : TranscriberTheme.textSecondary)
                        .fixedSize()
                    Spacer(minLength: 0)
                    if live {
                        pillClock
                    } else {
                        // The line gives the pill its height, so the spinner takes no more
                        // than the line and the processing pill is as high as the paused one.
                        ProgressView().transcriberSpinner().frame(height: TranscriberTheme.spacing12)
                    }
                }
                .font(TranscriberTheme.metadata())
            }
            .padding(.horizontal, sidebarRowHorizontalPadding)
            .padding(.vertical, TranscriberTheme.spacing6)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The same clock the meeting page's recording bar shows, so the two never disagree.
    @ViewBuilder
    private var pillClock: some View {
        Group {
            if let pinnedElapsedText {
                Text(pinnedElapsedText)
            } else if let recorded = appState.meetingRecordedTime {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(recorded.clock(at: context.date))
                }
            }
        }
        .monospacedDigit()
        .foregroundStyle(TranscriberTheme.textSecondary)
        .fixedSize()
    }

    private var collapsedSidebar: some View {
        VStack(spacing: TranscriberTheme.spacing8) {
            sidebarToggleButton
                .padding(.top, TranscriberTheme.spacing16)
                .padding(.bottom, TranscriberTheme.spacing12)

            captureControl
            Button {
                onDestinationChosen()
                appState.globalSearchPresented = true
            } label: {
                TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: SidebarViewMetrics.railItem.width, height: SidebarViewMetrics.railItem.height)
            }.buttonStyle(SidebarRowButtonStyle()).help(SidebarShortcuts.searchHelp(on: appState.selectedTab))
                .accessibilityLabel(SidebarShortcuts.searchLabel)
                .featureTourTarget(.searchSidebar)

            ScrollViewReader { proxy in
                SidebarFadingScroll(surface: surface, cue: .caret, cuesAbove: true) {
                    // The groups of the full sidebar in the same order, each under a short rule.
                    VStack(spacing: TranscriberTheme.spacing8) {
                        ForEach(SidebarOrder.allSections(from: savedSidebarOrder), id: \.section) { group in
                            railRule
                            if group.section == .app {
                                collapsedChatItems
                            } else {
                                ForEach(group.tabs, id: \.rawValue) { tab in
                                    collapsedItem(tab: tab, icon: tab.sidebarIcon, label: tab.sidebarLabel)
                                        .id(tab.rawValue)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                // Never, not hidden: macOS may still show a hidden bar with a mouse attached, and a
                // bar that takes width of its own pushes these rows off the axis of the buttons
                // above and below. The caret and the fade say that more follows.
                .scrollIndicators(.never)
                .onAppear { scrollRail(proxy) }
                .onChange(of: appState.selectedTab) { _, _ in scrollRail(proxy) }
                // Centred, so the ring of a row the keyboard reaches never rests under a fade.
                .onChange(of: focusedTab) { _, tab in
                    if let tab, focusModality.lastInput == .keyboard {
                        proxy.scrollTo(tab.rawValue, anchor: SidebarRailLogic.scrollAnchor)
                    }
                }
                .modifier(SidebarTourScroll(row: tourRailRow, proxy: proxy))
            }
            Spacer(minLength: 0)
            collapsedSettingsItem
                .padding(.bottom, TranscriberTheme.spacing16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(surface)
    }

    /// The hairline between two groups of the rail, which has no room for their names.
    private var railRule: some View {
        Rectangle()
            .fill(TranscriberTheme.listHairline)
            .frame(width: SidebarViewMetrics.railRuleWidth, height: TranscriberTheme.hairline)
            .accessibilityHidden(true)
            // A rule over rows the window cuts parts nothing, so it leaves with its first row.
            .modifier(SidebarWholeRow(room: TranscriberTheme.spacing8 + SidebarViewMetrics.railItem.height))
    }

    /// The rail draws its rows under their tab names.
    private var tourRailRow: String? {
        guard case .tab(let tab) = SidebarRowKey.tourRow(appState.activeFeatureTourTarget) else { return nil }
        return tab.rawValue
    }

    /// Scrolls the compact rail so the complete selected target, its glyph and its selected
    /// plate alike, sits centred in view at any zoom, while Settings stays pinned at the foot.
    private func scrollRail(_ proxy: ScrollViewProxy) {
        guard let target = SidebarRailLogic.scrollTarget(selected: appState.selectedTab,
                                                         in: SidebarRailLogic.scrollingTabs(from: savedSidebarOrder)) else { return }
        proxy.scrollTo(target.rawValue, anchor: SidebarRailLogic.scrollAnchor)
    }

    private var sidebarToggleButton: some View {
        SidebarToggleButton(isCollapsed: isCollapsed, closesOverlay: isOverlay, action: onToggleCollapsed)
            .modifier(SidebarToggleFocus(focus: toggleFocus, value: toggleFocusValue))
    }

    private func collapsedItem(tab: DashboardTab, icon: String, label: String, tooltip: String? = nil) -> some View {
        Button {
            onDestinationChosen()
            if let feature = NewFeature.sidebar(tab) {
                NewFeatureDiscovery.shared.markUsed(feature)
            }
            withAnimation(navigationAnimation) {
                if tab == .meetings {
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
                TranscriberStoredIcon(symbol: icon, size: TranscriberTheme.glyphLarge)
            }
                .foregroundStyle(appState.selectedTab == tab ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                .frame(width: SidebarViewMetrics.railItem.width, height: SidebarViewMetrics.railItem.height)
                .background(Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
                .modifier(SidebarDragSourceModifier(tab: tab, label: label))
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: appState.selectedTab == tab))
        .focused($focusedTab, equals: tab)
        .modifier(OptionalSidebarReorderModifier(tab: tab, label: label, savedOrder: savedSidebarOrderBinding))
        .help(tooltip ?? SidebarShortcuts.help(for: tab, label: label, in: savedSidebarOrder))
        .accessibilityLabel(label)
        .accessibilityAddTraits(appState.selectedTab == tab ? .isSelected : [])
        // The rail has no room for the elapsed time, so the Meetings icon carries
        // the dot alone and the recording stays visible while collapsed.
        .overlay(alignment: .topTrailing) {
            if tab == .meetings, appState.isMeetingRecording, !appState.isMeetingCaptureEnding {
                Circle()
                    .fill(appState.isMeetingRecordingPaused ? TranscriberTheme.transcribing : TranscriberTheme.recording)
                    .frame(width: SidebarViewMetrics.railDotSide, height: SidebarViewMetrics.railDotSide)
                    .offset(x: -SidebarViewMetrics.railDotInset, y: SidebarViewMetrics.railDotInset)
                    .accessibilityLabel(appState.isMeetingRecordingPaused ? "Recording paused" : "Recording")
                    // Decorative: clicks belong to the Meetings button underneath.
                    .allowsHitTesting(false)
            }
        }
        // Match the expanded rows so a tour targeting the sidebar keeps its
        // spotlight when the rail is collapsed mid-tour.
        .featureTourTarget(tab.sidebarFeatureTourTarget)
        .modifier(SidebarWholeRow())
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
        .onAppear {
            guard let renderState else { return }
            meetingsExpanded = !renderState.isTreeFolded
            collapsedFolderIDs = renderState.collapsedFolderIDs
            renamingFolderID = renderState.renamingFolderID
            renamingFolderName = renderState.renamingText
            renameWarning = appState.folders.first { $0.id == renderState.renamingFolderID }.flatMap {
                SidebarFolderRename.warning(for: renderState.renamingText, renaming: $0, in: appState.folders)
            }
        }
        .onChange(of: appState.selectedTab) { _, tab in
            if tab == .meetings {
                meetingsExpanded = true
            }
            appState.folderDrag.clear()
        }
        .onChange(of: appState.folders) { _, folders in reconcileFolderStates(folders) } .task(id: appState.folderDrag.target) {
            guard let target = appState.folderDrag.target, collapsedFolderIDs.contains(target),
                  case .meeting(_, let from) = appState.folderDrag.source, from != target else { return }
            try? await Task.sleep(for: .milliseconds(600))
            if !Task.isCancelled, appState.folderDrag.target == target { collapsedFolderIDs.remove(target) }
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
                    // The row's grip is a focus stop of its own, and it leaves with the row.
                    let hadFocus = (focusedFolder ?? focusedGrip) == folder.id
                    controller.deleteFolder(id: folder.id)
                    controller.showMeetingsHome(folderID: appState.selectedFolderID)
                    // The row leaves the tree, so the keyboard moves to the row that held it.
                    if hadFocus {
                        if let parent = folder.parentID { focusedFolder = parent } else { focusedTab = .meetings }
                    }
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
            captureControl
            searchBar
            ScrollViewReader { proxy in
                SidebarFadingScroll(surface: surface, cue: moreBelowWords, cuesAbove: true,
                                    fadesOnlyCutRows: true) {
                    VStack(alignment: .leading, spacing: sidebarRowSpacing) {
                        navigationRows
                    }
                }
                .scrollIndicators(.automatic)
                .scrollBounceBehavior(.basedOnSize)
                .modifier(rowReveal(proxy, includesSettings: false))
                .modifier(SidebarTourScroll(row: SidebarRowKey.tourRow(appState.activeFeatureTourTarget), proxy: proxy))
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
        // The header and the capture control stay pinned above the scrolling rows, so Start
        // meeting is reachable at every zoom step.
        VStack(alignment: .leading, spacing: sidebarRowSpacing) {
            sidebarHeader
            captureControl
            ScrollViewReader { proxy in
                SidebarFadingScroll(surface: surface, cue: moreBelowWords, cuesAbove: true,
                                    fadesOnlyCutRows: true) {
                    VStack(alignment: .leading, spacing: sidebarRowSpacing) {
                        searchBar
                            .id(SidebarRowKey.search)
                        navigationRows
                        settingsFoot
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollIndicators(.automatic)
                .scrollBounceBehavior(.basedOnSize)
                .modifier(rowReveal(proxy, includesSettings: true))
                .modifier(SidebarTourScroll(row: SidebarRowKey.tourRow(appState.activeFeatureTourTarget), proxy: proxy))
            }
        }
    }

    private func rowReveal(_ proxy: ScrollViewProxy, includesSettings: Bool) -> some ViewModifier {
        // A picture forces its focused row through the render state, which no focus state carries.
        let forcedFocus = renderState?.focusedFolderID.map(SidebarRowKey.folder)
        let order = rowOrder(includesSettings: includesSettings)
        // A forced focus, a rename and a tour step each hold the list where their own row is.
        let isHeld = forcedFocus != nil || renamingFolderID != nil
            || SidebarRowKey.tourRow(appState.activeFeatureTourTarget) != nil
        return SidebarRowReveal(
            focused: forcedFocus ?? (focusedFolder ?? focusedGrip).map(SidebarRowKey.folder) ?? focusedTab.map(SidebarRowKey.tab),
            order: order,
            selectedTab: appState.selectedTab,
            selected: isHeld ? nil : SidebarFocusReveal.selectedRow(
                tab: appState.selectedTab, folderID: appState.selectedFolderID, folders: appState.folders, in: order),
            standings: rowStandings,
            isKeyboard: focusModality.lastInput == .keyboard,
            isForced: forcedFocus != nil,
            isForcedFromBelow: renderState?.focusMovesUp ?? false,
            dropTarget: appState.folderDrag.target,
            renaming: renamingFolderID,
            revealRenamed: { revealRenamedFolder($0, using: proxy) },
            proxy: proxy
        )
    }

    /// The rows of the scrolling list from top to bottom, headed by the first section's title.
    private func rowOrder(includesSettings: Bool) -> [SidebarRowKey] {
        let folders = meetingsExpanded ? folderTreePresentation.visibleFolders : []
        let groups = SidebarOrder.allSections(from: savedSidebarOrder)
        var rows: [SidebarRowKey] = []
        for (index, group) in groups.enumerated() {
            rows.append(index == 0 ? .top : .section(group.section))
            for tab in group.tabs {
                rows.append(.tab(tab))
                if tab == .meetings { rows += folders.map { .folder($0.id) } }
                if tab == .meetingChat, AgentTerminalScreenPolicy.sidebarItemVisible(privateMode: appState.privateMode) {
                    rows.append(.terminal)
                }
            }
        }
        if includesSettings { rows.append(.tab(.settings)) }
        return rows
    }

    /// "More above" and "More below" start where the labels of the destination rows start.
    private var moreBelowWords: SidebarMoreCue {
        .words(leadingInset: sidebarRowOuterPadding + sidebarRowHorizontalPadding
               + sidebarIconColumnWidth + TranscriberTheme.spacing8)
    }

    /// Header, search, footer and a few navigation rows in unzoomed points. Below
    /// this the pinned footer leaves too little of the navigation block to choose
    /// from, so the column scrolls as one instead. At 360 the footer still pins in
    /// a 600 point window at 150 percent, and the navigation above it scrolls.
    private var pinnedFooterMinimumHeight: CGFloat { rem(360) }

    private var navigationRows: some View {
        let groups = SidebarOrder.allSections(from: savedSidebarOrder)
        return VStack(alignment: .leading, spacing: sidebarRowSpacing) {
            ForEach(groups, id: \.section) { group in
                sectionBlock(group, isFirst: group.section == groups.first?.section)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One heading and all its rows form the drop target. App carries its preparation card and
    /// window rows, while the other groups draw their saved destinations and the Meetings tree.
    @ViewBuilder
    private func sectionBlock(_ group: (section: SidebarSection, tabs: [DashboardTab]), isFirst: Bool) -> some View {
        let renderedDrop = renderState?.sectionDrop
        VStack(alignment: .leading, spacing: sidebarRowSpacing) {
            if group.section == .app {
                modelPreparationStatus
            }
            sectionHeader(group.section)
                .id(isFirst ? SidebarRowKey.top : .section(group.section))
            if group.section == .app {
                chatWindowItems
            } else {
                ForEach(group.tabs, id: \.rawValue) { tab in
                    if tab == .meetings {
                        meetingsSection
                    } else {
                        sidebarItem(tab: tab, icon: tab.sidebarIcon, label: tab.sidebarLabel)
                            .id(SidebarRowKey.tab(tab))
                            .modifier(SidebarStandingReport(row: .tab(tab), standings: rowStandings))
                    }
                }
            }
        }
        .modifier(SidebarSectionDropModifier(
            section: group.section, savedOrder: savedSidebarOrderBinding, markerInset: sidebarRowOuterPadding,
            renderedInsertionAfter: renderedDrop?.section == group.section ? renderedDrop?.after : nil
        ))
    }

    /// A small gray header over a group of rows, as Raycast lists draw them. While a status card
    /// shows in the list, the head keeps a 4 u gap above it, so the card tightens a gap before it
    /// pushes any row out.
    private func sectionHeader(_ section: SidebarSection) -> some View {
        let topInset = appState.modelPreparationTitle != nil
            ? TranscriberTheme.spacing4 : SidebarViewMetrics.sectionHeaderTopInset
        return Text(section.title)
            .font(TranscriberTheme.metadata())
            .foregroundStyle(TranscriberTheme.textTertiary)
            .padding(.leading, sidebarRowOuterPadding + sidebarRowHorizontalPadding)
            .padding(.top, topInset)
            .padding(.bottom, SidebarViewMetrics.sectionHeaderBottomInset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .modifier(SidebarSectionDragSourceModifier(section: section))
            .modifier(SidebarSectionReorderModifier(section: section, savedOrder: savedSidebarOrderBinding))
            .focused($focusedSection, equals: section)
            .accessibilityAddTraits(.isHeader)
            // A heading over rows the window cuts names nothing, so it leaves with its first row.
            .modifier(SidebarWholeRow(room: sidebarRowSpacing + sidebarRowHeight))
    }

    /// A hairline over the one Settings row at the foot of the column.
    private var settingsFoot: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(TranscriberTheme.listHairline)
                .frame(height: TranscriberTheme.hairline)
                .padding(.horizontal, sidebarRowOuterPadding + sidebarRowHorizontalPadding)
                .padding(.vertical, TranscriberTheme.spacing6)
                .accessibilityHidden(true)
            settingsFootItem
                .id(SidebarRowKey.tab(.settings))
                .modifier(SidebarStandingReport(row: .tab(.settings), standings: rowStandings))
                .modifier(SidebarWholeRow())
                .padding(.bottom, TranscriberTheme.spacing12)
        }
    }

    @ViewBuilder
    private var sidebarHeader: some View {
        HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
            // The brand mark is Raycast's coral diamond: a 10 point square, 2 point corners,
            // turned 45 degrees. It sits apart from any status, so its coral reads as the brand.
            RoundedRectangle(cornerRadius: SidebarViewMetrics.brandMarkCorner)
                .fill(TranscriberTheme.recordingFill)
                .frame(width: TranscriberTheme.glyphMicro, height: TranscriberTheme.glyphMicro)
                .rotationEffect(.degrees(45))
                .frame(width: TranscriberTheme.glyphMedium, height: TranscriberTheme.glyphMedium)
                .accessibilityHidden(true)
            Text("Transcriber")
                .font(TranscriberTheme.paneTitle())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
                .fixedSize()
                .frame(maxWidth: .infinity, alignment: .leading)
            sidebarToggleButton
        }
        .padding(.leading, sidebarRowOuterPadding + sidebarRowHorizontalPadding)
        .padding(.trailing, sidebarRowOuterPadding)
        .padding(.top, TranscriberTheme.spacing4)
        .padding(.bottom, TranscriberTheme.spacing6)
    }

    @ViewBuilder
    private var searchBar: some View {
        Button {
            onDestinationChosen()
            appState.globalSearchPresented = true
        } label: {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(.magnifyingGlass, size: TranscriberTheme.glyphMedium)
                    .frame(width: sidebarIconColumnWidth)
                Text("Search")
                    .font(TranscriberTheme.callout())
                Spacer(minLength: 0)
                if let shortcut = SidebarShortcuts.search(on: appState.selectedTab) {
                    TranscriberShortcutHint(shortcut: shortcut)
                }
            }
            .foregroundStyle(TranscriberTheme.textSecondary)
            .padding(.horizontal, sidebarRowHorizontalPadding)
            .frame(height: sidebarRowHeight)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowButtonStyle())
        .accessibilityLabel(SidebarShortcuts.searchLabel)
        .accessibilityHint(SidebarShortcuts.search(on: appState.selectedTab)?.label ?? "")
        .featureTourTarget(.searchSidebar)
        .padding(.horizontal, sidebarRowOuterPadding)
        .modifier(SidebarWholeRow())
    }

    /// The count column of the Meetings row. The held caret stands inside it before the count, and
    /// the column grows only when the two no longer fit, so the New folder button stays put.
    private func meetingsCount(heldSelection: String?) -> SidebarCount {
        SidebarCount(text: formattedCount(appState.totalMeetingCount),
                     spoken: "\(appState.totalMeetingCount) meetings",
                     holdsSelection: heldSelection != nil,
                     minWidth: rem(SidebarRowAccessory.trailingColumnWidth))
    }

    @ViewBuilder
    private var meetingsSection: some View {
        VStack(alignment: .leading, spacing: sidebarRowSpacing) {
            // Unfiled is a place in the folder browser without a folder id, so the Meetings row
            // does not claim the selection while the browser sits there.
            let isSelected = appState.selectedTab == .meetings && appState.selectedFolderID == nil
                && appState.folderBrowserLocation != .unfiled
            // The whole tree folds under this row, so it marks a selected folder it hides, as a
            // folded parent does.
            let heldSelection = !meetingsExpanded && appState.selectedTab == .meetings
                ? appState.folders.first { $0.id == appState.selectedFolderID }?.name
                : nil
            HStack(spacing: 0) {
                // The tree's leading slot, inside the plate. Every folder row has the same one.
                if !appState.folders.isEmpty {
                    Button {
                        withAnimation(navigationAnimation) {
                            meetingsExpanded.toggle()
                        }
                    } label: {
                        TranscriberIcon(meetingsExpanded ? .caretDown : .caretRight, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(isSelected ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                            .frame(width: SidebarViewMetrics.folderDisclosureWidth)
                            .frame(maxHeight: .infinity)
                    }
                    .buttonStyle(SidebarRowButtonStyle())
                    .help(meetingsExpanded ? "Collapse meeting folders" : "Expand meeting folders")
                    .accessibilityLabel(meetingsExpanded ? "Collapse meeting folders" : "Expand meeting folders")
                } else {
                    Color.clear
                        .frame(width: SidebarViewMetrics.folderDisclosureWidth)
                        .frame(maxHeight: .infinity)
                }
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
                    HStack(spacing: 0) {
                        TranscriberIcon(.userSound, size: TranscriberTheme.glyphMedium)
                            .foregroundStyle(isSelected ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                            .frame(width: sidebarIconColumnWidth)
                        Text("Meetings")
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(isSelected ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.leading, TranscriberTheme.spacing6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        // The New folder button is drawn over this gap, so it stands before the count.
                        Color.clear
                            .frame(width: SidebarViewMetrics.meetingsHeaderActionWidth, height: TranscriberTheme.hairline)
                        // A folded tree's held caret stands before the count, as on a folded parent.
                        meetingsCount(heldSelection: heldSelection)
                    }
                    .padding(.trailing, sidebarRowHorizontalPadding)
                    .frame(maxWidth: .infinity, minHeight: sidebarRowHeight, maxHeight: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .modifier(SidebarDragSourceModifier(tab: .meetings, label: "Meetings"))
                }
                .buttonStyle(SidebarHeaderButtonStyle(isPressed: $meetingsHeaderPressed))
                .focused($focusedTab, equals: .meetings)
                .onKeyPress(keys: SidebarTreeKeys.keys) { press in handleTreeKey(press.key, on: nil) }
                .modifier(SidebarReorderModifier(tab: .meetings, label: "Meetings", savedOrder: savedSidebarOrderBinding, acceptsDrop: false))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityValue(SidebarTreeKeys.heldText(heldSelection) ?? "")
                .overlay(alignment: .trailing) {
                    HStack(spacing: 0) {
                        Button(action: createNewFolder) {
                            TranscriberIcon(.folderSimplePlus, size: TranscriberTheme.glyphSmall)
                                .foregroundStyle(isSelected ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                                .frame(width: SidebarViewMetrics.meetingsHeaderActionWidth)
                                .frame(maxHeight: .infinity)
                        }
                        .buttonStyle(SidebarRowButtonStyle())
                        .help("New Meeting Folder")
                        .accessibilityLabel("New meeting folder")
                        // An unseen copy of the count column, so the button keeps to the gap the
                        // row leaves for it however wide the count is.
                        meetingsCount(heldSelection: heldSelection)
                            .hidden()
                            .accessibilityHidden(true)
                    }
                    .padding(.trailing, sidebarRowHorizontalPadding)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(SidebarRowFeedback(isSelected: isSelected, isPressed: meetingsHeaderPressed, holdsSelection: heldSelection != nil))
            .id(SidebarRowKey.tab(.meetings))
            .modifier(SidebarStandingReport(row: .tab(.meetings), standings: rowStandings))
            .onHover { hovering in trackHover(.meetings, hovering) }
            .help(SidebarShortcuts.help(for: .meetings, label: "Meetings", in: savedSidebarOrder))
            .padding(.horizontal, sidebarRowOuterPadding)
            .featureTourTarget(.meetingsSidebar)
            .modifier(SidebarWholeRow())

            if meetingsExpanded {
                let folderTree = folderTreePresentation
                // Section children are indented as a group so nesting reads below the header.
                VStack(alignment: .leading, spacing: sidebarRowSpacing) {
                    ForEach(folderTree.visibleFolders) { folder in
                        let depth = folderTree.depth(of: folder)
                        let hasChildren = folderTree.hasChildren(folder.id)
                        let isCollapsed = collapsedFolderIDs.contains(folder.id)
                        let heldSelection = isCollapsed && appState.selectedTab == .meetings
                            ? SidebarFolderSelection.heldName(parentID: folder.id, selectedID: appState.selectedFolderID, folders: appState.folders)
                            : nil
                        if renamingFolderID == folder.id {
                            folderRenameField(folder: folder)
                                .padding(.leading, SidebarTreeLayout.iconLeading(depth: depth))
                                .id(SidebarRowKey.folder(folder.id))
                                .modifier(SidebarWholeRow())
                            // The reason takes one line under the field and editing continues.
                            if let renameWarning {
                                Text(renameWarning)
                                    .font(TranscriberTheme.metadata())
                                    .foregroundStyle(TranscriberTheme.warningText)
                                    .lineLimit(1)
                                    // Clear of the focus ring that the field draws outside itself.
                                    .padding(.top, TranscriberTheme.spacing4)
                                    .padding(.leading, SidebarTreeLayout.iconLeading(depth: depth) + sidebarRowHorizontalPadding)
                                    .accessibilityAddTraits(.isStaticText)
                                    .modifier(SidebarWholeRow())
                            }
                        } else {
                            meetingFilterRow(
                                folder: folder, depth: depth, icon: "folder",
                                label: folder.name,
                                count: appState.meetingCountsByFolder[folder.id] ?? 0,
                                isSelected: appState.selectedTab == .meetings && appState.selectedFolderID == folder.id,
                                heldSelection: heldSelection,
                                disclosureIcon: hasChildren ? (isCollapsed ? "chevron.right" : "chevron.down") : nil,
                                disclosureAction: hasChildren ? { toggleFolderCollapse(folder.id) } : nil
                            ) {
                                onDestinationChosen()
                                // An activity feed lies over the list, so the folder would not show.
                                appState.meetingsActivity = .meetings
                                controller.openFolderBrowser(.folder(folder.id))
                            }
                            .accessibilityValue(SidebarTreeKeys.accessibilityValue(
                                depth: depth, isExpanded: hasChildren ? !isCollapsed : nil, heldSelection: heldSelection))
                            .opacity(appState.folderDrag.source == .folder(folder.id) ? TranscriberTheme.opacityMedium : 1)
                            .onHover { hoverFolder(folder.id, $0) }
                            .overlay { dropFeedback(for: folder, tree: folderTree) }
                            .folderDragTarget(folder.id, appState: appState)
                            .background {
                                nameTipPlate(for: .folder(folder.id), title: folder.name, detail: SidebarNameTip.detail(
                                    for: folder, heldSelection: heldSelection, in: appState.folders))
                            }
                            .onDrag {
                                // The drag takes the mouse from the row, which then hears no release.
                                pressedFolder = nil
                                return appState.folderDrag.begin(.folder(folder.id))
                            } preview: {
                                FolderDragChip(title: folder.name)
                            }
                            .onDrop(of: [FolderDragSession.type], delegate: FolderDropDelegate(
                                folderID: folder.id, appState: appState, controller: controller, sidebar: true
                            ))
                            .id(SidebarRowKey.folder(folder.id))
                            .modifier(SidebarStandingReport(row: .folder(folder.id), standings: rowStandings))
                            .transcriberItemContextMenu(
                                // The page keeps its place while another folder is moved or renamed.
                                itemID: SidebarItemMenu.itemID(folder: folder.id),
                                title: folder.name,
                                sections: folderMenuSections(folder),
                                onSelect: { quietName = .folder(folder.id) }
                            )
                            .modifier(SidebarWholeRow())
                        }
                    }
                }
                .padding(.horizontal, sidebarRowOuterPadding)
            }
        }
        .modifier(SidebarDropModifier(tab: .meetings, savedOrder: savedSidebarOrderBinding, markerInset: sidebarRowOuterPadding))
    }

    private func folderMenuSections(_ folder: MeetingFolder) -> [TranscriberActionSection] {
        FolderMenu.sections(for: folder, in: appState.folders, commands: FolderMenu.Commands(
            open: {
                appState.meetingsActivity = .meetings
                controller.showMeetingsHome(folderID: folder.id)
            },
            createBeside: {
                if let parent = folder.parentID { createNewSubfolder(parentID: parent) } else { createNewFolder() }
            },
            createInside: { createNewSubfolder(parentID: folder.id) },
            rename: {
                renameWarning = nil
                renamingFolderID = folder.id
                renamingFolderName = folder.name
            },
            move: { parent in
                controller.moveFolder(id: folder.id, toParent: parent)
                if let parent { collapsedFolderIDs.remove(parent) }
            },
            reorder: { controller.reorderFolders(ids: $0, moved: folder.id) },
            delete: {
                folderToDelete = folder
                showDeleteConfirmation = true
            }
        ))
    }

    @ViewBuilder
    private func dropFeedback(for folder: MeetingFolder, tree: FolderTreePresentation) -> some View {
        let drag = appState.folderDrag
        if let target = drag.target, let source = drag.source {
            switch source {
            case .meeting(_, let from):
                if target == folder.id && target != from {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSelection)
                        .strokeBorder(TranscriberTheme.accentText, lineWidth: TranscriberTheme.focusRingWidth)
                        .allowsHitTesting(false)
                }
            case .folder(let id):
                if let branch = FolderOrder.branch(target, in: tree.visibleFolders),
                   let start = tree.visibleFolders.firstIndex(where: { $0.id == id }),
                   FolderOrder.moved(id, over: target, in: appState.folders) != nil {
                    let after = start < branch.lowerBound
                    if tree.visibleFolders[after ? branch.upperBound - 1 : branch.lowerBound].id == folder.id {
                        Rectangle().fill(TranscriberTheme.accentText)
                            .frame(height: TranscriberTheme.focusRingWidth)
                            .frame(maxHeight: .infinity, alignment: after ? .bottom : .top)
                            .allowsHitTesting(false)
                    }
                } else if target == folder.id && id != target {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerSelection)
                        .strokeBorder(TranscriberTheme.warningText, style: StrokeStyle(
                            lineWidth: TranscriberTheme.focusRingWidth, dash: [TranscriberTheme.spacing4]))
                        .allowsHitTesting(false)
                }
            }
        }
    }

    /// One tree row inside its plate: the indent, the leading slot the chevron or the grip is
    /// drawn over, the icon, the name and the count.
    private func meetingFilterRowContent(id: Int64, depth: Int, icon: String, label: String, count: Int,
                                         isSelected: Bool, holdsSelection: Bool) -> some View {
        HStack(spacing: 0) {
            Color.clear
                .frame(width: SidebarTreeLayout.iconLeading(depth: depth), height: TranscriberTheme.hairline)
            TranscriberStoredIcon(symbol: icon, size: TranscriberTheme.glyphMedium)
                .foregroundStyle(isSelected ? TranscriberTheme.accentText : TranscriberTheme.textTertiary)
                .frame(width: sidebarIconColumnWidth)
            // 13 point like the other sidebar rows; the count takes only its own width at the
            // trailing edge, so a folder name keeps its room in the 196 point column.
            if holdsSelection {
                // The name comes before the caret: where both do not fit, the held plate and the
                // tooltip say which folder is open inside, and the caret leaves.
                ViewThatFits(in: .horizontal) {
                    meetingFilterRowWords(id: id, label: label, count: count, isSelected: isSelected, drawsHeldCaret: true)
                    meetingFilterRowWords(id: id, label: label, count: count, isSelected: isSelected, drawsHeldCaret: false)
                }
            } else {
                meetingFilterRowWords(id: id, label: label, count: count, isSelected: isSelected, drawsHeldCaret: false)
            }
        }
        .padding(.trailing, sidebarRowHorizontalPadding)
        .frame(minHeight: sidebarRowHeight)
        .overlay(alignment: .leading) {
            // A hairline under each parent's chevron marks the rows nested below it.
            ForEach(SidebarTreeLayout.guideOffsets(depth: depth), id: \.self) { offset in
                Rectangle()
                    .fill(TranscriberTheme.listHairline)
                    .frame(width: TranscriberTheme.hairline)
                    .offset(x: offset)
                    .allowsHitTesting(false)
            }
        }
    }

    /// The name and the count of a folder row. The count takes its own width and ends on the count
    /// edge of every row, so the name has all the room up to it. The held caret stands before the
    /// count inside the clear space of its own box.
    private func meetingFilterRowWords(id: Int64, label: String, count: Int, isSelected: Bool, drawsHeldCaret: Bool) -> some View {
        HStack(spacing: 0) {
            Text(label)
                .font(TranscriberTheme.callout())
                .foregroundStyle(isSelected ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { nameProbe(for: .folder(id), name: label, font: TranscriberTheme.nativeFont(size: 13)) }
                .padding(.leading, TranscriberTheme.spacing6)
            SidebarCount(text: formattedCount(count), holdsSelection: drawsHeldCaret)
                .padding(.leading, drawsHeldCaret ? TranscriberTheme.spacing2 : TranscriberTheme.spacing4)
        }
    }

    /// The grip is its own button over the row's leading slot, so the clear waits a beat:
    /// crossing from the row onto the grip re-enters before the clear fires.
    private func hoverFolder(_ id: Int64, _ inside: Bool) {
        if inside {
            hoverGeneration += 1
            if hoveredFolder != id { forgetName() }
            hoveredFolder = id
        } else if hoveredFolder == id {
            hoverGeneration += 1
            let generation = hoverGeneration
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(80))
                if hoverGeneration == generation {
                    hoveredFolder = nil
                    forgetName()
                }
            }
        }
    }

    private func forgetName() {
        if shownName != nil { shownName = nil }
        if quietName != nil { quietName = nil }
    }

    /// Whether the pointer asks for the whole name of a row. A drag, a press and an open menu keep
    /// the window clear.
    private func asksForName(_ row: SidebarNameTipRow) -> Bool {
        guard appState.folderDrag.source == nil, quietName != row else { return false }
        switch row {
        case .folder(let id): return hoveredFolder == id || renderState?.hoveredFolderID == id
        case .liveMeeting: return hoversLiveMeeting
        }
    }

    /// Measures the name of the row under the pointer alone, so the other rows cost a resize nothing.
    @ViewBuilder
    private func nameProbe(for row: SidebarNameTipRow, name: String, font: NSFont) -> some View {
        if asksForName(row) {
            // A picture has no pointer that could rest, so it shows the name at once.
            SidebarNameProbe(name: name, font: font, delay: renderState == nil ? TranscriberBrowserMetrics.hoverDelay : .zero) { isCut in
                if isCut {
                    cutName = row
                } else if cutName == row {
                    cutName = nil
                }
                if shownName != nil { shownName = nil }
            } onRest: {
                shownName = row
            }
        }
    }

    @ViewBuilder
    private func nameTipPlate(for row: SidebarNameTipRow, title: String, detail: String? = nil) -> some View {
        if shownName == row, asksForName(row) {
            Color.clear.anchorPreference(key: SidebarNameTipKey.self, value: .bounds) {
                SidebarNameTip(title: title, detail: detail, row: $0)
            }
        }
    }

    /// Folder rows stay gestures so drag/drop and context menus keep working. The press fill
    /// comes from a long press that never completes, which leaves the tap and the drag to theirs.
    @ViewBuilder
    private func meetingFilterRow(
        folder: MeetingFolder,
        depth: Int,
        icon: String,
        label: String,
        count: Int,
        isSelected: Bool,
        heldSelection: String? = nil,
        disclosureIcon: String? = nil,
        disclosureAction: (() -> Void)? = nil,
        action: @escaping () -> Void
    ) -> some View {
        let chooseDestination = {
            action()
        }
        // Two folders may share a leaf name, so the tooltip and VoiceOver name the whole path.
        let path = MeetingsListLogic.folderPath(folder.id, folders: appState.folders) ?? label
        meetingFilterRowContent(id: folder.id, depth: depth, icon: icon, label: label, count: count,
                                isSelected: isSelected, holdsSelection: heldSelection != nil)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(SidebarRowFeedback(isSelected: isSelected,
                                         isPressed: pressedFolder == folder.id,
                                         holdsSelection: heldSelection != nil || renderState?.hoveredFolderID == folder.id,
                                         drawsFocus: renderState?.focusedFolderID == folder.id))
            .contentShape(Rectangle())
            .onTapGesture(perform: chooseDestination)
            .onLongPressGesture(minimumDuration: .infinity, perform: {}, onPressingChanged: { isPressing in
                if isPressing {
                    pressedFolder = folder.id
                    quietName = .folder(folder.id)
                } else if pressedFolder == folder.id {
                    pressedFolder = nil
                }
            })
            // The row stays a gesture so folder drag/drop and context menus keep working; it is
            // one keyboard/VoiceOver element. The disclosure overlay below remains its own Button.
            .help(cutName == .folder(folder.id) ? "" : [path, SidebarTreeKeys.heldText(heldSelection)].compactMap { $0 }.joined(separator: ", "))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(path), \(count) \(count == 1 ? "meeting" : "meetings")")
            .transcriberRowActivation(isSelected: isSelected, action: chooseDestination)
            .focused($focusedFolder, equals: folder.id)
            .onAppear {
                guard folderAwaitingFocus == folder.id else { return }
                folderAwaitingFocus = nil
                // Without Keyboard navigation the row takes no focus, and SwiftUI would select the
                // first text field of the page instead, such as the meeting title.
                if NSApp.isFullKeyboardAccessEnabled { focusedFolder = folder.id }
            }
            .onKeyPress(keys: SidebarTreeKeys.keys) { press in handleTreeKey(press.key, on: folder.id) }
            .overlay(alignment: .leading) {
                // The grip takes the empty leading slot on hover, on focus and while the row drags,
                // so a parent keeps its chevron until the drag starts. It opens the folder panel and
                // starts the reorder drag, the same treatment the notes block handle uses.
                let isDragSource = appState.folderDrag.source == .folder(folder.id)
                let cursorHandle = "folder-grip-\(folder.id)"
                let hasFocus = focusedFolder == folder.id || focusedGrip == folder.id || renderState?.focusedFolderID == folder.id
                let showsGrip = isDragSource || (disclosureIcon == nil && (hoveredFolder == folder.id || renderState?.hoveredFolderID == folder.id || hasFocus))
                if showsGrip {
                    Button {
                        quietName = .folder(folder.id)
                        // A key press opens the panel at the row, as the menu keys do. The pointer
                        // may rest anywhere then.
                        if focusedGrip == folder.id,
                           TranscriberSecondaryClickRegistry.shared.trigger(itemID: SidebarItemMenu.itemID(folder: folder.id)) { return }
                        let request = TranscriberMenuPanelRequest(title: folder.name, sections: folderMenuSections(folder), variant: .context)
                        TranscriberMenuPanelHost.shared.present(request, anchor: .pointer(NSEvent.mouseLocation))
                    } label: {
                        TranscriberGripDots()
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .frame(width: SidebarViewMetrics.folderDisclosureWidth, height: SidebarViewMetrics.folderDisclosureHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(SidebarRowButtonStyle())
                    .dragHandCursor(identifier: cursorHandle)
                    .focused($focusedGrip, equals: folder.id)
                    .onKeyPress(keys: SidebarTreeKeys.keys) { press in handleTreeKey(press.key, on: folder.id) }
                    .offset(x: SidebarTreeLayout.slotLeading(depth: depth))
                    .onDrag {
                        appState.folderDrag.begin(.folder(folder.id), cursorHandle: cursorHandle)
                    } preview: {
                        FolderDragChip(title: folder.name)
                    }
                    .onHover { hoverFolder(folder.id, $0) }
                    .help("Folder actions or drag to reorder")
                    .accessibilityLabel("Folder actions for \(label)")
                } else if let disclosureIcon, let disclosureAction {
                    // Stands in the row's leading slot, over the row's own target.
                    Button(action: disclosureAction) {
                        TranscriberStoredIcon(symbol: disclosureIcon, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .frame(width: SidebarViewMetrics.folderDisclosureWidth, height: SidebarViewMetrics.folderDisclosureHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(SidebarRowButtonStyle())
                    .offset(x: SidebarTreeLayout.slotLeading(depth: depth))
                    .help(disclosureIcon == "chevron.right" ? "Show subfolders" : "Hide subfolders")
                    .accessibilityLabel(disclosureIcon == "chevron.right" ? "Show subfolders of \(label)" : "Hide subfolders of \(label)")
                }
            }
    }

    @ViewBuilder
    private func folderRenameField(folder: MeetingFolder) -> some View {
        TextField("", text: $renamingFolderName)
            .textFieldStyle(.plain)
            .focused($renameFocused)
            // A picture opens on an active rename but cannot focus its field.
            .transcriberField("Folder name", value: renamingFolderName, isFocused: renameFocused || renderState != nil,
                              font: TranscriberTheme.callout())
            .onAppear { renameFocused = true }
            .onSubmit {
                renameWarning = SidebarFolderRename.warning(for: renamingFolderName, renaming: folder, in: appState.folders)
                guard renameWarning == nil else { return }
                controller.renameFolder(id: folder.id, name: SidebarFolderRename.trimmed(renamingFolderName))
                endRename(of: folder)
            }
            // Escape leaves the name as it was, as a Finder rename does. In the compact
            // overlay the field takes this Escape before the overlay closes.
            .onExitCommand { endRename(of: folder) }
            .onChange(of: renamingFolderName) { renameWarning = nil }
    }

    /// The field leaves the tree with the keyboard in it, so its folder's row takes the keyboard
    /// over and the arrows go on from there.
    private func endRename(of folder: MeetingFolder) {
        folderAwaitingFocus = folder.id
        renamingFolderID = nil
    }

    private var folderTreePresentation: FolderTreePresentation {
        folderTreeMemo.tree(folders: appState.folders, collapsed: collapsedFolderIDs)
    }

    private func toggleFolderCollapse(_ folderID: Int64) {
        withAnimation(TranscriberMotion.animation(TranscriberMotion.feedback, reduceMotion: reduceMotion)) {
            if collapsedFolderIDs.contains(folderID) {
                collapsedFolderIDs.remove(folderID)
            } else {
                collapsedFolderIDs.insert(folderID)
                // Folding hides the focused row, so the keyboard moves to the parent that holds it.
                if SidebarFolderSelection.heldName(parentID: folderID, selectedID: focusedFolder ?? focusedGrip, folders: appState.folders) != nil {
                    focusedFolder = folderID
                }
            }
        }
    }

    /// The tree keys on a folder row, or on the Meetings row that heads the tree when `id` is nil.
    private func handleTreeKey(_ key: KeyEquivalent, on id: Int64?) -> KeyPress.Result {
        let tree = folderTreePresentation
        let step = SidebarTreeKeys.step(key, on: id, visible: meetingsExpanded ? tree.visibleFolders : [],
                                        childrenByParent: tree.childrenByParent, collapsed: collapsedFolderIDs,
                                        isTreeOpen: meetingsExpanded, hasFolders: !appState.folders.isEmpty)
        switch step {
        case .focus(let folder):
            focusedFolder = folder
        case .focusMeetings:
            focusedTab = .meetings
        case .toggle(let folder):
            toggleFolderCollapse(folder)
        case .toggleTree:
            withAnimation(navigationAnimation) { meetingsExpanded.toggle() }
        case nil:
            return .ignored
        }
        return .handled
    }

    private func createNewFolder() {
        if let id = controller.createFolder(name: "New Folder") {
            withAnimation(navigationAnimation) {
                meetingsExpanded = true
            }
            renamingFolderID = id
            renamingFolderName = "New Folder"
            appState.meetingsActivity = .meetings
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
            appState.meetingsActivity = .meetings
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
                proxy.scrollTo(SidebarRowKey.folder(folderID), anchor: .center)
            }
        }
    }

    @ViewBuilder
    private var modelPreparationStatus: some View {
        if let title = appState.modelPreparationTitle {
            HStack(spacing: TranscriberTheme.spacing8) {
                Group {
                    if appState.modelPreparationIsComplete {
                        TranscriberIcon(.checkCircle, size: TranscriberTheme.glyphMedium, weight: .state)
                            .foregroundStyle(TranscriberTheme.successText)
                    } else if appState.isModelPreparingAfterDownload || appState.modelPreparationProgress == nil {
                        ProgressView()
                            .transcriberSpinner()
                    } else {
                        ProgressView(value: appState.modelPreparationProgress ?? 0, total: 1)
                            .progressViewStyle(.circular)
                            .controlSize(TranscriberTheme.controlSize(.small))
                            .frame(width: TranscriberTheme.glyphMedium, height: TranscriberTheme.glyphMedium)
                    }
                }
                .frame(width: sidebarIconColumnWidth, height: sidebarIconColumnWidth)

                VStack(alignment: .leading, spacing: SidebarViewMetrics.preparationStatusLineSpacing) {
                    Text(title)
                        .font(TranscriberTheme.sectionHeading())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                    if let detail = appState.modelPreparationDetail, !detail.isEmpty {
                        Text(detail)
                            .font(TranscriberTheme.metadata())
                            .foregroundStyle(TranscriberTheme.textTertiary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, sidebarRowHorizontalPadding)
            .padding(.vertical, TranscriberTheme.spacing8)
            .background(
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .fill(TranscriberTheme.backgroundRaised)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall)
                    .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline)
            )
            .padding(.horizontal, sidebarRowOuterPadding)
            .padding(.bottom, TranscriberTheme.spacing4)
            .modifier(SidebarWholeRow())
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
                if tab == .meetingChat {
                    controller.showMeetingChatIndex()
                } else {
                    appState.selectedTab = tab
                }
            }
        } label: {
            HStack(spacing: TranscriberTheme.spacing8) {
                Group {
                    TranscriberStoredIcon(symbol: icon, size: TranscriberTheme.glyphMedium)
                }
                    .foregroundStyle(isSelected ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                    .frame(width: sidebarIconColumnWidth, height: sidebarIconColumnWidth, alignment: .center)
                Text(label)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(isSelected ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                Spacer(minLength: 0)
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
        // A picture has no pointer, so it lays the hover plate under the row itself.
        .background(renderState?.hoveredTab == tab ? TranscriberTheme.backgroundHover : .clear,
                    in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        .focused($focusedTab, equals: tab)
        .onHover { hovering in trackHover(tab, hovering) }
        .help(SidebarShortcuts.help(for: tab, label: label, in: savedSidebarOrder))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .padding(.horizontal, sidebarRowOuterPadding)
        .featureTourTarget(tab.sidebarFeatureTourTarget)
        .modifier(OptionalSidebarReorderModifier(tab: tab, label: label, savedOrder: savedSidebarOrderBinding,
                                                 markerInset: sidebarRowOuterPadding))
        .modifier(SidebarWholeRow())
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
    private func settingsRowContent(badgeSize: TranscriberUpdateBadge.Size) -> some View {
        let isSelected = appState.selectedTab == .settings
        return HStack(spacing: TranscriberTheme.spacing6) {
            Button {
                onDestinationChosen()
                openSettingsFromSidebar()
            } label: {
                HStack(spacing: 0) {
                    TranscriberStoredIcon(symbol: DashboardTab.settings.sidebarIcon, size: TranscriberTheme.glyphMedium)
                        .foregroundStyle(isSelected ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                        .frame(width: rem(SidebarUpdateRowLogic.iconColumnWidth), height: rem(SidebarUpdateRowLogic.iconColumnWidth), alignment: .center)
                    Text(DashboardTab.settings.sidebarLabel)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(isSelected ? TranscriberTheme.textPrimary : TranscriberTheme.textSecondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.leading, rem(SidebarUpdateRowLogic.rowGap))
                        .layoutPriority(2)
                    Spacer(minLength: rem(SidebarUpdateRowLogic.rowGap))
                    if settingsUpdateStatus == nil, hoveredSettingsRow {
                        TranscriberShortcutHint(shortcut: SidebarShortcuts.settings)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, sidebarRowHorizontalPadding)
                .frame(minHeight: sidebarRowHeight)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(SidebarRowButtonStyle(isSelected: isSelected))
            .focused($focusedTab, equals: .settings)
            .onHover { hoveredSettingsRow = $0 }
            .help(settingsUpdateStatus?.help ?? "Settings (\(SidebarShortcuts.settings.label))")
            .accessibilityLabel(DashboardTab.settings.sidebarLabel)
            .accessibilityValue(SidebarUpdateRowLogic.accessibilityValue(updateLabel: settingsUpdateStatus?.accessibleName,
                                                                          tooltip: settingsUpdateStatus?.help))
            .accessibilityHint("Opens the Settings page")
            .accessibilityIdentifier("sidebar.settings")
            .featureTourTarget(DashboardTab.settings.sidebarFeatureTourTarget)
            if let status = settingsUpdateStatus {
                TranscriberUpdateBadge(state: status.state, destination: status.destination) {
                    onDestinationChosen()
                    openUpdateBadge()
                }
                .environment(\.transcriberUpdateBadgeSize, badgeSize)
                .layoutPriority(1)
                // The tag ends on the edge the counts of the other rows end on.
                .padding(.trailing, sidebarRowHorizontalPadding)
            }
        }
    }

    private var collapsedSettingsItem: some View {
        let isSelected = appState.selectedTab == .settings
        return Button {
            onDestinationChosen()
            openSettingsFromSidebar()
        } label: {
            TranscriberStoredIcon(symbol: DashboardTab.settings.sidebarIcon, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(isSelected ? TranscriberTheme.accentText : TranscriberTheme.textSecondary)
                .frame(width: SidebarViewMetrics.railItem.width, height: SidebarViewMetrics.railItem.height)
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: isSelected))
        .focused($focusedTab, equals: .settings)
        .help(settingsUpdateStatus?.help ?? "Settings (\(SidebarShortcuts.settings.label))")
        .accessibilityLabel(DashboardTab.settings.sidebarLabel)
        .accessibilityValue(settingsUpdateStatus?.accessibleName ?? "")
        .accessibilityIdentifier("sidebar.settings")
        .overlay(alignment: .topTrailing) {
            if settingsUpdateStatus != nil {
                Circle()
                    .fill(TranscriberTheme.accent)
                    .frame(width: SidebarViewMetrics.railDotSide, height: SidebarViewMetrics.railDotSide)
                    .offset(x: -SidebarViewMetrics.railDotInset, y: SidebarViewMetrics.railDotInset)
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
            .id(SidebarRowKey.tab(.meetingChat))
            .modifier(SidebarStandingReport(row: .tab(.meetingChat), standings: rowStandings))
        if AgentTerminalScreenPolicy.sidebarItemVisible(privateMode: appState.privateMode) {
            sidebarWindowItem(mode: .terminal, icon: ChatPageMode.terminal.symbolName, label: ChatPageMode.terminal.label)
                .id(SidebarRowKey.terminal)
        }
    }

    private func sidebarWindowItem(mode: ChatPageMode, icon: String, label: String) -> some View {
        Button {
            onDestinationChosen()
            controller.showMeetingChatWindow(mode: mode)
        } label: {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberStoredIcon(symbol: icon, size: TranscriberTheme.glyphMedium)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                    .frame(width: sidebarIconColumnWidth, height: sidebarIconColumnWidth, alignment: .center)
                Text(label)
                    .font(TranscriberTheme.callout())
                    .foregroundStyle(TranscriberTheme.textSecondary)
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
        .modifier(SidebarWholeRow())
    }

    @ViewBuilder
    private var collapsedChatItems: some View {
        collapsedItem(tab: .meetingChat, icon: DashboardTab.meetingChat.sidebarIcon, label: DashboardTab.meetingChat.sidebarLabel)
            .id(DashboardTab.meetingChat.rawValue)
        if AgentTerminalScreenPolicy.sidebarItemVisible(privateMode: appState.privateMode) {
            collapsedWindowItem(mode: .terminal, icon: ChatPageMode.terminal.symbolName, label: ChatPageMode.terminal.label)
        }
    }

    private func collapsedWindowItem(mode: ChatPageMode, icon: String, label: String) -> some View {
        Button {
            onDestinationChosen()
            controller.showMeetingChatWindow(mode: mode)
        } label: {
            TranscriberStoredIcon(symbol: icon, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: SidebarViewMetrics.railItem.width, height: SidebarViewMetrics.railItem.height)
                .background(Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: TranscriberTheme.cornerSmall))
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: false))
        .help(label)
        .accessibilityLabel(label)
        .modifier(SidebarWholeRow())
    }

    private var navigationAnimation: Animation? {
        TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)
    }

    /// The accessory on the right of a row: its View menu key while the pointer is over it or
    /// the keyboard rests on it, else its count, else the New badge of a feature not yet opened.
    /// All three end on one edge, so the hint never shifts the row.
    @ViewBuilder
    private func rowAccessory(_ tab: DashboardTab) -> some View {
        let accessory = SidebarRowAccessory.accessory(
            for: tab, isHovered: hoveredTab == tab || renderState?.hoveredTab == tab,
            isFocused: focusedTab == tab && focusModality.lastInput == .keyboard,
            dictationCount: appState.dictationStats.totalSessions,
            dictionaryCount: appState.config.customWords.count,
            savedOrder: savedSidebarOrder)
        Group {
            switch accessory {
            case .shortcut(let shortcut):
                TranscriberShortcutHint(shortcut: shortcut)
                    .accessibilityHidden(true)
            case .count(let count):
                Text(formattedCount(count))
                    .lineLimit(1)
                    .fixedSize()
                    .font(TranscriberTheme.metadata())
                    .monospacedDigit()
                    .foregroundStyle(TranscriberTheme.textTertiary)
            case .none:
                ZStack(alignment: .trailing) {
                    Color.clear.frame(height: TranscriberTheme.hairline)
                    if let feature = NewFeature.sidebar(tab) {
                        NewFeatureBadge(feature: feature)
                    }
                }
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

// MARK: - 4a. SIDEBAR COUNT
/// The count of a tree row, with the caret of a hidden selection before it. The caret's box keeps
/// clear space around the mark, so the pair never reads as one.
struct SidebarCount: View {
    let text: String
    /// What VoiceOver reads for the number, where the row is not read as one element.
    var spoken: String? = nil
    var holdsSelection = false
    /// The least room the pair takes, for a row whose count stands in a column.
    var minWidth: CGFloat = 0

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing2) {
            if holdsSelection {
                TranscriberIcon(.caretRight, size: SidebarViewMetrics.heldSelectionGlyph)
                    .foregroundStyle(TranscriberTheme.accentText)
                    .frame(width: SidebarViewMetrics.heldSelectionWidth)
            }
            Text(text)
                .font(TranscriberTheme.metadata())
                .monospacedDigit()
                .foregroundStyle(TranscriberTheme.textTertiary)
                .accessibilityLabel(spoken ?? text)
        }
        .frame(minWidth: minWidth, alignment: .trailing)
        // Keeps the pair at its own width, or the column's, whatever the row offers.
        .fixedSize()
    }
}

// MARK: - 4b. FOLDER TREE PRESENTATION
/// The visible folders of the sidebar tree in their saved order, with each folder's depth and
/// its children, so the nested list hides the rows under a collapsed parent.
struct FolderTreePresentation {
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

/// The folder tree of the sidebar, built once per change of its inputs. Body reads the tree on
/// every layout pass, and walking every folder on each pass added up while the window resized.
/// The memo keeps the last inputs and their tree, so a pass that changes nothing reuses it. A
/// class, so the view struct stays a plain value and the memo survives the passes of one column.
@MainActor
final class FolderTreeMemo {
    private var lastFolders: [MeetingFolder]?
    private var lastCollapsed: Set<Int64>?
    private var lastTree: FolderTreePresentation?
    /// How often the tree was actually built. A test reads it, nothing in the app does.
    private(set) var buildCount = 0

    func tree(folders: [MeetingFolder], collapsed: Set<Int64>) -> FolderTreePresentation {
        if let lastTree, lastFolders == folders, lastCollapsed == collapsed {
            return lastTree
        }
        let tree = FolderTreePresentation(folders: folders, collapsedFolderIDs: collapsed)
        lastFolders = folders
        lastCollapsed = collapsed
        lastTree = tree
        buildCount += 1
        return tree
    }
}

// MARK: - 5. FOLDER DROP DELEGATE
/// What a move or a reorder just did, with the one step that answers it: Undo or Try again.
struct FilingNotice: Identifiable {
    /// A finished move stays on offer this long. A failure stays until it is answered.
    static let successSeconds: TimeInterval = 12

    let id = UUID()
    /// The meeting that left its folder, so a list showing that folder can select its neighbour.
    var movedMeetingID: Int64? = nil
    var title: String? = nil
    let message: String
    let failed: Bool
    let perform: () -> Void
}

/// The filing notice as the card a page draws over its content. The page picks the place, and the
/// card carries the announcement and the timeout so every place behaves the same.
struct FilingNoticeBar: View {
    let appState: AppState

    var body: some View {
        if let notice = appState.filingNotice {
            TranscriberNotice(style: notice.failed ? .failure : .info, presentation: .outcome,
                              title: notice.title, message: notice.message,
                              actionTitle: notice.failed ? "Try again" : "Undo",
                              action: {
                                  appState.filingNotice = nil
                                  notice.perform()
                              },
                              onDismiss: { appState.filingNotice = nil }, help: notice.message)
                .padding(TranscriberTheme.spacing8)
                .background(TranscriberTheme.backgroundBase)
                .task(id: notice.id) {
                    AccessibilityNotification.Announcement(
                        [notice.title, notice.message].compactMap { $0 }.joined(separator: ". ")
                    ).post()
                    guard !notice.failed else { return }
                    try? await Task.sleep(for: .seconds(FilingNotice.successSeconds))
                    if !Task.isCancelled, appState.filingNotice?.id == notice.id { appState.filingNotice = nil }
                }
        }
    }
}

/// The frame of the row a drag would land on, for the chip the window draws beside it.
struct FolderDragTargetKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        PerformanceCounters.count(.folderDragTargetReductions)
        value = value ?? nextValue()
    }
}

extension PerformanceCounters.Name {
    /// A drag target preference was reduced over the rows that publish it.
    static let folderDragTargetReductions = PerformanceCounters.Name(rawValue: "folderDragTargetReductions")
    /// The sidebar's body ran, rebuilding its rows.
    static let sidebarBodyRuns = PerformanceCounters.Name(rawValue: "sidebarBodyRuns")
}

extension View {
    /// Publishes this row's frame as a drop target only while a drag is on foot. Every folder row
    /// wrote the preference on every layout pass, and reducing it over all the rows was one of the
    /// largest costs of a window resize while no drag ran. Nothing draws from the preference
    /// unless a drag has a target, so collecting targets only during a drag changes nothing visible.
    /// The preference stands on a plate behind the row, so the row that starts the drag keeps its
    /// identity when the plate comes and goes.
    func folderDragTarget(_ folderID: Int64, appState: AppState) -> some View {
        background {
            if appState.folderDrag.source != nil {
                Color.clear.anchorPreference(key: FolderDragTargetKey.self, value: .bounds) {
                    appState.folderDrag.target == folderID ? $0 : nil
                }
            }
        }
    }
}

/// The dragged item as a raised chip: the grip, its name and, over a target, what a drop does.
struct FolderDragChip: View {
    let title: String
    var detail: String? = nil

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            TranscriberGripDots()
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                Text(title)
                    .font(TranscriberTheme.calloutSemibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .lineLimit(1)
                if let detail {
                    Text(detail)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, TranscriberTheme.spacing12)
        .padding(.vertical, TranscriberTheme.spacing8)
        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
        .overlay {
            RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                .strokeBorder(TranscriberTheme.borderStrong, lineWidth: TranscriberTheme.hairline)
        }
        .frame(maxWidth: SidebarViewMetrics.dragChipMaxWidth, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Draws the drag chip over the window, beside the target row, so the sidebar's scroll view and
/// its narrow column never clip the destination line.
struct FolderDragFeedbackOverlay: View {
    let appState: AppState
    let anchor: Anchor<CGRect>?

    var body: some View {
        GeometryReader { proxy in
            if let anchor,
               let title = FolderDragFeedback.title(source: appState.folderDrag.source, folders: appState.folders,
                                                    meetings: appState.folderBrowserMeetings),
               let detail = FolderDragFeedback.hint(source: appState.folderDrag.source,
                                                    target: appState.folderDrag.target, folders: appState.folders) {
                let row = proxy[anchor]
                FolderDragChip(title: title, detail: detail)
                    .offset(x: row.maxX - TranscriberTheme.spacing6, y: row.minY + TranscriberTheme.spacing4)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - SIDEBAR NAME TIP
/// A sidebar row whose name can be longer than its room.
enum SidebarNameTipRow: Hashable {
    case folder(Int64)
    case liveMeeting
}

/// The whole name of a row that cuts it, for the window to draw beside the row.
struct SidebarNameTip {
    let title: String
    var detail: String? = nil
    let row: Anchor<CGRect>

    /// Whether `name` needs more than `room`. Half a point absorbs the rounding of the layout.
    static func isCut(_ name: String, room: CGFloat, font: NSFont) -> Bool {
        (name as NSString).size(withAttributes: [.font: font]).width > room + 0.5
    }

    /// Two folders may share a name, so the folders above it stand under the name.
    static func detail(for folder: MeetingFolder, heldSelection: String?, in folders: [MeetingFolder]) -> String? {
        let parent = folder.parentID.flatMap { MeetingsListLogic.folderPath($0, folders: folders) }.map { "In \($0)" }
        let lines = [parent, SidebarTreeKeys.heldText(heldSelection).map { $0.prefix(1).uppercased() + $0.dropFirst() }].compactMap { $0 }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }
}

struct SidebarNameTipKey: PreferenceKey {
    static let defaultValue: SidebarNameTip? = nil

    static func reduce(value: inout SidebarNameTip?, nextValue: () -> SidebarNameTip?) {
        value = value ?? nextValue()
    }
}

/// Lies behind the name of the row under the pointer, says whether the name is cut and, when it
/// is, when the pointer has rested on it.
struct SidebarNameProbe: View {
    let name: String
    let font: NSFont
    let delay: Duration
    let onMeasure: (Bool) -> Void
    let onRest: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let isCut = SidebarNameTip.isCut(name, room: proxy.size.width, font: font)
            Color.clear.task(id: isCut) {
                onMeasure(isCut)
                guard isCut else { return }
                try? await Task.sleep(for: delay)
                if !Task.isCancelled && !TranscriberMenuPanelHost.shared.isOpen { onRest() }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Draws the whole name over the window, beside its row, so the narrow column never clips it. A
/// long name wraps rather than being cut a second time.
struct SidebarNameTipOverlay: View {
    let tip: SidebarNameTip?

    var body: some View {
        GeometryReader { proxy in
            if let tip {
                let row = proxy[tip.row]
                let leading = row.maxX + TranscriberTheme.spacing4
                VStack(alignment: .leading, spacing: TranscriberTheme.spacing2) {
                    Text(tip.title)
                        .font(TranscriberTheme.callout())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    if let detail = tip.detail {
                        Text(detail)
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                .padding(.horizontal, TranscriberTheme.spacing12)
                .padding(.vertical, TranscriberTheme.spacing6)
                .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                .overlay {
                    RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                        .strokeBorder(TranscriberTheme.borderStrong, lineWidth: TranscriberTheme.hairline)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: max(0, min(SidebarViewMetrics.dragChipMaxWidth, proxy.size.width - leading - TranscriberTheme.spacing8)),
                       height: row.height, alignment: .leading)
                .offset(x: leading, y: row.minY)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The store presents a depth-first tree. A sibling and all its descendants form one range.
/// The right click menu of a folder, one list for the sidebar tree and the Meetings page, so both
/// show the same rows in the same order.
enum FolderMenu {
    struct Commands {
        let open: () -> Void
        /// A new folder beside this one, under the same parent.
        let createBeside: () -> Void
        let createInside: () -> Void
        let rename: () -> Void
        /// Nil moves the folder to the top level.
        let move: (Int64?) -> Void
        /// The whole saved order after a step up or down.
        let reorder: ([Int64]) -> Void
        let delete: () -> Void
    }

    /// Where a folder can go.
    struct Destination: Equatable {
        /// Nil is the top level.
        let folderID: Int64?
        let title: String
    }

    /// The top level and every folder by its path, without the folder itself, the folders inside
    /// it and the place it already stands in.
    static func destinations(for folder: MeetingFolder, in folders: [MeetingFolder]) -> [Destination] {
        var branch: Set<Int64> = [folder.id]
        var grew = true
        while grew {
            grew = false
            for other in folders where other.parentID.map(branch.contains) == true && !branch.contains(other.id) {
                branch.insert(other.id)
                grew = true
            }
        }
        let paths = MeetingsListLogic.folderPaths(folders: folders)
        let top = folder.parentID == nil ? [] : [Destination(folderID: nil, title: "Top level")]
        return top + folders.filter { !branch.contains($0.id) && $0.id != folder.parentID }
            .map { Destination(folderID: $0.id, title: paths[$0.id] ?? $0.name) }
    }

    static func sections(for folder: MeetingFolder, in folders: [MeetingFolder],
                         commands: Commands) -> [TranscriberActionSection] {
        let destinations = destinations(for: folder, in: folders)
        let pages = destinations.map { destination in
            TranscriberAction(id: "folder-move-\(destination.folderID.map(String.init) ?? "top")",
                              title: destination.title,
                              symbol: destination.folderID == nil ? "arrow.up.to.line" : "folder") {
                commands.move(destination.folderID)
            }
        }
        var actions = [
            TranscriberAction(id: "folder-open", title: "Open folder", symbol: "folder", perform: commands.open),
            TranscriberAction(id: "folder-new-beside", title: "New folder", symbol: "folder.badge.plus",
                              perform: commands.createBeside),
            TranscriberAction(id: "folder-new", title: "New subfolder", symbol: "folder.badge.plus",
                              perform: commands.createInside),
            TranscriberAction(id: "folder-rename", title: "Rename", symbol: "pencil", perform: commands.rename),
            TranscriberAction(id: "folder-move", title: "Move folder", symbol: "folder",
                              isEnabled: !pages.isEmpty,
                              children: [TranscriberActionSection(id: "folder-move-destinations", actions: pages,
                                                                  isSearchable: true)]) {},
        ]
        let siblings = folders.filter { $0.parentID == folder.parentID }
        if let position = siblings.firstIndex(where: { $0.id == folder.id }) {
            for offset in [-1, 1] {
                let target = position + offset
                actions.append(TranscriberAction(id: "folder-step-\(offset)", title: offset < 0 ? "Move up" : "Move down",
                    symbol: offset < 0 ? "arrow.up" : "arrow.down", isEnabled: siblings.indices.contains(target),
                    valueText: siblings.indices.contains(target) ? nil : (offset < 0 ? "First folder" : "Last folder")) {
                    guard siblings.indices.contains(target),
                          let ids = FolderOrder.moved(folder.id, over: siblings[target].id, in: folders) else { return }
                    commands.reorder(ids)
                })
            }
        }
        return [
            TranscriberActionSection(id: "folder", title: folder.name, actions: actions),
            TranscriberActionSection(id: "folder-delete", actions: [
                TranscriberAction(id: "folder-delete", title: "Delete folder…", symbol: "trash", role: .destructive,
                                  perform: commands.delete),
            ]),
        ]
    }
}

enum FolderOrder {
    static func branch(_ id: Int64, in folders: [MeetingFolder]) -> Range<Int>? {
        guard let start = folders.firstIndex(where: { $0.id == id }) else { return nil }
        var members: Set<Int64> = [id]
        var end = start + 1
        while end < folders.count, let parent = folders[end].parentID, members.contains(parent) {
            members.insert(folders[end].id)
            end += 1
        }
        return start..<end
    }

    static func moved(_ id: Int64, over target: Int64, in folders: [MeetingFolder]) -> [Int64]? {
        guard id != target, let source = branch(id, in: folders), let destination = branch(target, in: folders),
              folders[source.lowerBound].parentID == folders[destination.lowerBound].parentID else { return nil }
        var ids = folders.map(\.id)
        let group = Array(ids[source])
        ids.removeSubrange(source)
        let index = source.lowerBound < destination.lowerBound ? destination.upperBound - source.count : destination.lowerBound
        ids.insert(contentsOf: group, at: index)
        return ids
    }
}

/// The destination line a drag shows at the target row, from the same ordering rule the drop uses.
enum FolderDragFeedback {
    static func title(source: FolderDragSession.Source?, folders: [MeetingFolder],
                      meetings: [FolderMeetingRow]) -> String? {
        switch source {
        case .meeting(let id, _): meetings.first { $0.id == id }?.title
        case .folder(let id): folders.first { $0.id == id }?.name
        case nil: nil
        }
    }

    static func hint(source: FolderDragSession.Source?, target: Int64?, folders: [MeetingFolder]) -> String? {
        guard let target, let folder = folders.first(where: { $0.id == target }), let source else { return nil }
        switch source {
        case .meeting(_, let from):
            return from == target ? "Already in this folder" : "Move to \(folder.name)"
        case .folder(let id):
            guard id != target else { return nil }
            guard FolderOrder.moved(id, over: target, in: folders) != nil,
                  let start = folders.firstIndex(where: { $0.id == id }),
                  let branch = FolderOrder.branch(target, in: folders) else {
                return "Only folders at the same level can swap places"
            }
            return start < branch.lowerBound ? "Place after \(folder.name)" : "Place before \(folder.name)"
        }
    }
}

@MainActor @Observable
final class FolderDragSession {
    enum Source: Equatable {
        case folder(Int64)
        case meeting(Int64, from: Int64?)
    }
    /// A declared type, never a bare string: SwiftUI drops a string that resolves to no `UTType`,
    /// which leaves the row accepting nothing. The app bundle exports the same identifier.
    static let type = UTType(exportedAs: "app.transcriber.local-filing", conformingTo: .data)
    var source: Source?
    var target: Int64?
    private var cursorHandle: String?
    private var generation = UUID()

    func begin(_ item: Source, cursorHandle: String? = nil) -> NSItemProvider {
        clear()
        source = item
        self.cursorHandle = cursorHandle
        if let cursorHandle {
            DragHandCursorOwner.shared.beginSystemDrag(identifier: cursorHandle)
        }
        let token = generation
        let provider = NSItemProvider()
        // The provider outlives the source row. Its release also covers Escape and drops outside the window.
        let lifetime = DragLifetime { [weak self] in
            if self?.generation == token { self?.clear() }
        }
        provider.registerDataRepresentation(forTypeIdentifier: Self.type.identifier, visibility: .ownProcess) { [lifetime] load in
            withExtendedLifetime(lifetime) { load(Data(), nil) }
            return nil
        }
        return provider
    }

    func clear() {
        let oldCursorHandle = cursorHandle
        generation = UUID()
        source = nil
        target = nil
        cursorHandle = nil
        if let oldCursorHandle {
            DragHandCursorOwner.shared.endSystemDrag(identifier: oldCursorHandle)
        }
    }

    private final class DragLifetime: Sendable {
        let finish: @MainActor @Sendable () -> Void
        init(_ finish: @escaping @MainActor @Sendable () -> Void) { self.finish = finish }
        deinit { Task { @MainActor [finish] in finish() } }
    }
}

struct FolderDropDelegate: DropDelegate {
    let folderID: Int64?
    let appState: AppState
    let controller: TranscriberController
    var sidebar = false

    private var drag: FolderDragSession { appState.folderDrag }

    func dropEntered(info: DropInfo) {
        if sidebar { drag.target = folderID }
    }

    func dropExited(info: DropInfo) {
        if sidebar && drag.target == folderID { drag.target = nil }
    }

    private var operation: (() -> Void)? {
        switch drag.source {
        case .folder(let id):
            guard let folderID, let ids = FolderOrder.moved(id, over: folderID, in: appState.folders) else { return nil }
            return { controller.reorderFolders(ids: ids, moved: id) }
        case .meeting(let id, let from):
            guard from != folderID, appState.folderBrowserMeetings.contains(where: { $0.id == id && $0.folderID == from }) else { return nil }
            return { controller.moveMeeting(id: id, toFolder: folderID) }
        case nil: return nil
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: operation == nil ? .forbidden : .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        defer { drag.clear() }
        guard let operation else { return false }
        operation()
        return true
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
    static var sectionHeaderTopInset: CGFloat { TranscriberTheme.spacing10 }
    static var sectionHeaderBottomInset: CGFloat { TranscriberTheme.spacing3 }
    static var brandMarkCorner: CGFloat { rem(2) }
    static var meetingsHeaderActionWidth: CGFloat { rem(24) }
    static var folderDepthIndent: CGFloat { rem(12) }
    static var folderDisclosureWidth: CGFloat { rem(20) }
    static var folderDisclosureHeight: CGFloat { rem(TranscriberRowHeight.sidebar.height) }
    static var heldSelectionGlyph: CGFloat { TranscriberTheme.glyphMicro }
    static var heldSelectionWidth: CGFloat { rem(10) }
    static var preparationStatusLineSpacing: CGFloat { rem(1) }
    static var dragChipMaxWidth: CGFloat { rem(320) }
    static var railRuleWidth: CGFloat { rem(22) }
    /// The target of every rail item.
    static var railItem: CGSize { CGSize(width: rem(40), height: TranscriberTheme.largeControlHeight) }
    static var railDotSide: CGFloat { rem(7) }
    /// How far a rail item's dot stands in from the item's top trailing corner.
    static var railDotInset: CGFloat { rem(6) }
    static var scrollFadeHeight: CGFloat { rem(24) }
    /// Draws nothing, yet is not zero, which would take a cut row away from VoiceOver too.
    static let cutRowOpacity = 0.001
}

// MARK: - SIDEBAR SCROLL FADE
/// Which edges of a scrolling list hide rows, from the content's frame in the scroll view's own
/// space. Half a point of slack keeps a list that fits from fading on a rounding error. The
/// bottom inset is the room a content keeps below its last row, so a list scrolled to its end
/// does not count as hidden below.
enum SidebarScrollFadeLogic {
    static func hidden(content: CGRect, viewportHeight: CGFloat, bottomInset: CGFloat = 0) -> (above: Bool, below: Bool) {
        guard viewportHeight > 0 else { return (false, false) }
        return (content.minY < -0.5, content.maxY - bottomInset > viewportHeight + 0.5)
    }

    /// Whether a row is drawn: a list shows no row that one of its edges would cut, or that the
    /// cue over its top would cover. The top inset is the height of that cue while it shows. A row
    /// taller than the room left is drawn anyway, since it could never stand whole.
    static func standsWhole(row: CGRect, viewportHeight: CGFloat, topInset: CGFloat = 0) -> Bool {
        guard viewportHeight > 0, row.height <= viewportHeight - topInset else { return true }
        return row.minY >= topInset - 0.5 && row.maxY <= viewportHeight + 0.5
    }
}

/// What a cue band of a list says while rows hide past that edge.
enum SidebarMoreCue: Equatable {
    /// The words, starting at the given inset.
    case words(leadingInset: CGFloat)
    /// A caret in the middle of a rail too narrow for words.
    case caret
}

/// Draws a row of a scrolling list only while it stands whole in the list's window. The row stays
/// in the layout, so nothing moves and the keyboard scrolls to it as before. Outside a scroll view
/// it is always drawn.
struct SidebarWholeRow: ViewModifier {
    /// What still has to fit under the row before it is drawn, such as the caption under a tile.
    var room: CGFloat = 0
    /// Read here alone, so a change of its answer never builds the rows again.
    @Environment(\.sidebarCuedReach) private var cuedReach
    @State private var startsUnderCue = false
    @State private var rowID = UUID()

    func body(content: Content) -> some View {
        let room = room
        let cutOpacity = SidebarViewMetrics.cutRowOpacity
        let cueHeight = SidebarViewMetrics.scrollFadeHeight
        let topInset = cuedReach?.above == true ? cueHeight : 0
        // Read from the geometry of each drawing and never kept. A kept answer can stay "cut"
        // after a search shortens the list or the window grows, and the row is then missing.
        return content.visualEffect { effect, proxy in
            var row = proxy.frame(in: .scrollView(axis: .vertical))
            row.size.height += room
            let window = proxy.bounds(of: .scrollView(axis: .vertical))
            let isWhole = window.map {
                SidebarScrollFadeLogic.standsWhole(row: row, viewportHeight: $0.height, topInset: topInset)
            } ?? true
            return effect.opacity(isWhole ? 1 : cutOpacity)
        }
        .onGeometryChange(for: Bool.self) { proxy in
            proxy.frame(in: .scrollView(axis: .vertical)).minY < cueHeight - 0.5
        } action: { startsUnderCue = $0 }
        // One answer per row, so a scrolled point costs nothing until the foot reaches a row or
        // leaves it.
        .onGeometryChange(for: Bool.self) { proxy in
            Self.isCutAtFoot(row: proxy.frame(in: .scrollView(axis: .vertical)), room: room,
                             viewportHeight: proxy.bounds(of: .scrollView(axis: .vertical))?.height ?? 0)
        } action: { cuedReach?.setCut($0, row: rowID) }
        .onDisappear { cuedReach?.setCut(false, row: rowID) }
        // The cue lets the pointer through, so the list scrolls under it. A click on its words
        // must not open the row that is not drawn there.
        .allowsHitTesting(!(startsUnderCue && topInset > 0))
    }
}

extension SidebarWholeRow {
    /// Whether the foot of the list stands inside the row and the room it asks for. Half a point
    /// of rounding is no cut.
    nonisolated static func isCutAtFoot(row: CGRect, room: CGFloat, viewportHeight: CGFloat) -> Bool {
        viewportHeight > 0 && row.minY < viewportHeight - 0.5 && row.maxY + room > viewportHeight + 0.5
    }
}

private struct SidebarCuedReachKey: EnvironmentKey {
    static let defaultValue: SidebarScrollReach? = nil
}

extension EnvironmentValues {
    /// The list that draws a cue over its own top rows, for the rows that have to stand clear of it.
    fileprivate var sidebarCuedReach: SidebarScrollReach? {
        get { self[SidebarCuedReachKey.self] }
        set { self[SidebarCuedReachKey.self] = newValue }
    }
}

/// A list that shows that it goes on when the window cuts it. While rows hide below, a band of
/// its own under the list carries the cue, so the cue never lies over a row. In the sidebar its
/// scroll bar lies over the rows and takes no width from them.
///
/// A cue above takes no room. It lies over the top of the list while rows hide there, and the
/// rows it would cover are not drawn.
struct SidebarFadingScroll<Content: View>: View {
    let surface: Color
    var cue: SidebarMoreCue = .words(leadingInset: 0)
    /// A page list keeps the scroll bar the system setting asks for, and leaves it room.
    var keepsSystemScroller = false
    /// Carries the cue above the list too while rows hide there, for a list whose first rows can
    /// leave with nothing else to say so. Its rows take `SidebarWholeRow` to stand clear of it.
    var cuesAbove = false
    /// False for a list that rests on a whole row above its lower band, which the fade would cover.
    var fadesBelow = true
    /// True for a list with `cuesAbove` whose rows all take `SidebarWholeRow`: the lower fade shows
    /// only while the foot cuts a row, so it never greys a last row that stands whole.
    var fadesOnlyCutRows = false
    /// The room the content keeps under its last row, already scaled. That room is not a row, so
    /// it never counts as more below.
    var bottomInset: CGFloat = 0
    @ViewBuilder let content: () -> Content
    /// Read by the fades and the bands alone, so scrolling never builds the rows again.
    @State private var reach = SidebarScrollReach()

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.vertical) {
                content()
                    .environment(\.sidebarCuedReach, cuesAbove ? reach : nil)
                    .heldToListWidth()
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .scrollView) } action: { reach.content = $0 }
                    .background {
                        if !keepsSystemScroller { TranscriberOverlayScroller() }
                    }
            }
            .overlay(alignment: .top) { SidebarScrollFade(reach: reach, surface: surface, edge: .top) }
            .overlay(alignment: .top) {
                if cuesAbove { SidebarMoreAbove(reach: reach, cue: cue) }
            }
            .overlay(alignment: .bottom) {
                if fadesBelow {
                    SidebarScrollFade(reach: reach, surface: surface, edge: .bottom, onlyCutRows: fadesOnlyCutRows)
                }
            }
            SidebarMoreBelow(reach: reach, cue: cue)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { reach.listHeight = $0 }
        .onChange(of: bottomInset, initial: true) { _, inset in
            reach.bottomInset = inset
        }
    }
}

/// Which edges of one list hide rows. The lengths change with every scrolled point and are not
/// observed. Only a change of the answer draws anything.
@MainActor @Observable
final class SidebarScrollReach {
    private(set) var above = false
    private(set) var below = false
    /// Whether the foot of the list cuts one of its rows.
    private(set) var cutsRow = false
    @ObservationIgnored private var cutRows: Set<UUID> = []
    @ObservationIgnored var content: CGRect = .zero { didSet { update() } }
    /// The height of the list with its lower band, so showing that band never changes what counts as hidden.
    @ObservationIgnored var listHeight: CGFloat = 0 { didSet { update() } }
    /// The content's own room under its last row.
    @ObservationIgnored var bottomInset: CGFloat = 0 { didSet { update() } }

    func setCut(_ isCut: Bool, row: UUID) {
        if isCut { cutRows.insert(row) } else { cutRows.remove(row) }
        if cutsRow != !cutRows.isEmpty { cutsRow = !cutRows.isEmpty }
    }

    private func update() {
        let hidden = SidebarScrollFadeLogic.hidden(content: content, viewportHeight: listHeight, bottomInset: bottomInset)
        if hidden.above != above { above = hidden.above }
        if hidden.below != below { below = hidden.below }
    }
}

private struct SidebarScrollFade: View {
    let reach: SidebarScrollReach
    let surface: Color
    let edge: VerticalEdge
    var onlyCutRows = false

    var body: some View {
        if edge == .top ? reach.above : reach.below && (!onlyCutRows || reach.cutsRow) {
            LinearGradient(colors: [surface, Color.clear], startPoint: edge == .top ? .top : .bottom,
                           endPoint: edge == .top ? .bottom : .top)
                .frame(height: TranscriberTheme.spacing24)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// The mark of one cue band, the same above the list as under it: the words from the inset the
/// list asks for, or the caret in the middle of a rail.
private struct SidebarCueMark: View {
    let cue: SidebarMoreCue
    let words: Text
    let glyph: TranscriberPhosphorName

    var body: some View {
        switch cue {
        case .words(let leadingInset):
            words
                .font(TranscriberTheme.caption())
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, leadingInset)
        case .caret:
            TranscriberIcon(glyph, size: TranscriberTheme.glyphSmall)
                .frame(maxWidth: .infinity)
        }
    }
}

private extension View {
    /// The band a cue stands in. VoiceOver reads every row of the list, so the cue would only
    /// repeat what it finds.
    func sidebarCueBand() -> some View {
        foregroundStyle(TranscriberTheme.textTertiary)
            .frame(height: SidebarViewMetrics.scrollFadeHeight)
            .accessibilityHidden(true)
    }
}

private struct SidebarMoreAbove: View {
    let reach: SidebarScrollReach
    let cue: SidebarMoreCue

    var body: some View {
        if reach.above {
            SidebarCueMark(cue: cue, words: Text("More above"), glyph: .caretUp)
                .sidebarCueBand()
                .allowsHitTesting(false)
        }
    }
}

private struct SidebarMoreBelow: View {
    let reach: SidebarScrollReach
    let cue: SidebarMoreCue

    var body: some View {
        if reach.below {
            SidebarCueMark(cue: cue, words: Text("More below"), glyph: .caretDown)
                .sidebarCueBand()
        }
    }
}

/// Keeps the scroll bar of the list or page it stands in over the content, also with macOS scroll bars
/// set to always show, where it would otherwise
/// narrow every row or push the page past its edge.
struct TranscriberOverlayScroller: NSViewRepresentable {
    func makeNSView(context: Context) -> ScrollerView { ScrollerView() }

    func updateNSView(_ view: ScrollerView, context: Context) { view.apply() }

    @MainActor
    final class ScrollerView: NSView {
        override init(frame: NSRect) {
            super.init(frame: frame)
            // AppKit puts the preferred style back when the setting changes.
            NotificationCenter.default.addObserver(self, selector: #selector(preferredStyleChanged),
                                                   name: NSScroller.preferredScrollerStyleDidChangeNotification, object: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            apply()
        }

        @objc private func preferredStyleChanged() { apply() }

        /// Waits one turn, so the scroll view is around this view and AppKit has had its say.
        func apply() {
            Task { @MainActor [weak self] in self?.enclosingScrollView?.scrollerStyle = .overlay }
        }
    }
}

// MARK: - SIDEBAR ROW REVEAL
/// The rows of the scrolling list, by the id each one is drawn under.
enum SidebarRowKey: Hashable {
    case top
    case search
    case section(SidebarSection)
    case tab(DashboardTab)
    case folder(Int64)
    case terminal

    /// The row a tour step rings, or nil for a step that points somewhere else.
    static func tourRow(_ target: FeatureTourTarget?) -> SidebarRowKey? {
        guard let target else { return nil }
        if target == .searchSidebar { return .search }
        return DashboardTab.allCases.first { $0.sidebarFeatureTourTarget == target }.map(SidebarRowKey.tab)
    }
}

/// A row brought into view at the edge of a cut list would rest under its fade, so the list brings
/// in the row beyond it in the direction the keyboard moves.
enum SidebarFocusReveal {
    static func target(from old: SidebarRowKey?, to new: SidebarRowKey, in order: [SidebarRowKey]) -> SidebarRowKey {
        guard let old, let from = order.firstIndex(of: old), let to = order.firstIndex(of: new), from != to else { return new }
        let beyond = to + (from < to ? 1 : -1)
        return order.indices.contains(beyond) ? order[beyond] : new
    }

    /// The row after `row` in the list order. A focus a picture forces has no previous row to
    /// give a direction, so the list brings in the row below it and the focused row rests whole
    /// above the bottom fade.
    static func beyond(_ row: SidebarRowKey, in order: [SidebarRowKey]) -> SidebarRowKey? {
        guard let index = order.firstIndex(of: row), order.indices.contains(index + 1) else { return nil }
        return order[index + 1]
    }

    /// The row of the list that carries the selected plate, or nil where the list has none. A
    /// selected folder that a fold hides leaves the plate on its nearest shown parent, and a
    /// folded tree leaves it on the Meetings row.
    static func selectedRow(tab: DashboardTab, folderID: Int64?, folders: [MeetingFolder],
                            in order: [SidebarRowKey]) -> SidebarRowKey? {
        if tab == .meetings {
            let parents = Dictionary(folders.map { ($0.id, $0.parentID) }, uniquingKeysWith: { first, _ in first })
            var cursor = folderID
            var visited: Set<Int64> = []
            while let id = cursor, visited.insert(id).inserted {
                if order.contains(.folder(id)) { return .folder(id) }
                cursor = parents[id] ?? nil
            }
        }
        return order.contains(.tab(tab)) ? .tab(tab) : nil
    }

    /// Where the list scrolls so the selected row rests whole and clear of the fade, or nil while
    /// it already stands whole. The neighbour past the row goes to the edge that cut it.
    static func selection(_ row: SidebarRowKey, standing: SidebarRowStanding,
                          in order: [SidebarRowKey]) -> (row: SidebarRowKey, anchor: UnitPoint)? {
        guard let index = order.firstIndex(of: row) else { return nil }
        switch standing {
        case .whole: return nil
        case .below: return (target(from: index > 0 ? order[index - 1] : nil, to: row, in: order), .bottom)
        case .above: return (target(from: beyond(row, in: order), to: row, in: order), .top)
        }
    }
}

/// How a row stands against the window of its list.
enum SidebarRowStanding: Equatable {
    case whole, above, below

    static func of(row: CGRect, viewportHeight: CGFloat, topInset: CGFloat = 0) -> SidebarRowStanding {
        if SidebarScrollFadeLogic.standsWhole(row: row, viewportHeight: viewportHeight, topInset: topInset) { return .whole }
        return row.minY < topInset ? .above : .below
    }
}

/// The last standing each row reported. Not observed, so scrolling draws nothing again.
@MainActor
final class SidebarRowStandings {
    var rows: [SidebarRowKey: SidebarRowStanding] = [:]
}

private struct SidebarStandingReport: ViewModifier {
    let row: SidebarRowKey
    let standings: SidebarRowStandings
    @Environment(\.sidebarCuedReach) private var cuedReach

    func body(content: Content) -> some View {
        let topInset = cuedReach?.above == true ? SidebarViewMetrics.scrollFadeHeight : 0
        return content.onGeometryChange(for: SidebarRowStanding.self) { proxy in
            guard let window = proxy.bounds(of: .scrollView(axis: .vertical)) else { return .whole }
            return SidebarRowStanding.of(row: proxy.frame(in: .scrollView(axis: .vertical)),
                                         viewportHeight: window.height, topInset: topInset)
        } action: {
            standings.rows[row] = $0
        }
    }
}

/// Brings the row a tour step rings into view, so in a short window the ring never lands on the
/// rows pinned under the list.
private struct SidebarTourScroll<ID: Hashable>: ViewModifier {
    let row: ID?
    let proxy: ScrollViewProxy
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.onChange(of: row, initial: true) { _, row in
            guard let row else { return }
            // After this update, so the row is laid out and no other scroll of the step follows it.
            Task { @MainActor in
                withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
                    proxy.scrollTo(row, anchor: .center)
                }
            }
        }
    }
}

/// Follows the selection, the keyboard and a drag through the list.
private struct SidebarRowReveal: ViewModifier {
    let focused: SidebarRowKey?
    let order: [SidebarRowKey]
    let selectedTab: DashboardTab
    /// The row with the selected plate, or nil while something else holds the list.
    let selected: SidebarRowKey?
    let standings: SidebarRowStandings
    let isKeyboard: Bool
    /// True while a picture forces the focused row through the render state, which no key press
    /// precedes and no focus state carries.
    let isForced: Bool
    /// True where the forced focus stands for a keyboard that came up the list, which leaves the
    /// row above at the top edge.
    let isForcedFromBelow: Bool
    let dropTarget: Int64?
    /// The folder in rename mode, whose field comes into view through `revealRenamed`.
    let renaming: Int64?
    let revealRenamed: (Int64?) -> Void
    let proxy: ScrollViewProxy
    /// The last row that held the keyboard, which gives the direction of the next move.
    @State private var last: SidebarRowKey?

    func body(content: Content) -> some View {
        content
            .onAppear {
                // A picture sets the render state before the list exists, so no change fires for
                // its focused row; the list brings it in when it first appears.
                if isForced, let row = focused { reveal(row) }
            }
            .onChange(of: focused) { _, row in
                guard let row else { return }
                reveal(row)
            }
            .onChange(of: dropTarget) { _, target in
                if let target { proxy.scrollTo(SidebarRowKey.folder(target)) }
            }
            .onChange(of: renaming) { _, folderID in revealRenamed(folderID) }
            // When the list first stands and on every change of page.
            .task(id: selectedTab) { await revealSelected() }
    }

    /// Brings the selected row into a cut list. It waits for the rows to be laid out, and looks
    /// once more because the band under the list takes its height only after the first look.
    private func revealSelected() async {
        for _ in 0..<2 {
            try? await Task.sleep(for: .milliseconds(50))
            guard !Task.isCancelled, let selected, let standing = standings.rows[selected],
                  let move = SidebarFocusReveal.selection(selected, standing: standing, in: order) else { return }
            proxy.scrollTo(move.row, anchor: move.anchor)
        }
    }

    /// Brings a focused row into view. The keyboard and a forced focus bring in the neighbour
    /// beyond the row, so its ring lands whole clear of the fade at the cut edge.
    private func reveal(_ row: SidebarRowKey) {
        if isForced, isForcedFromBelow {
            let above = SidebarFocusReveal.target(from: SidebarFocusReveal.beyond(row, in: order), to: row, in: order)
            proxy.scrollTo(above, anchor: .top)
        } else if isKeyboard, !isForced, standings.rows[row] == .above,
                  let move = SidebarFocusReveal.selection(row, standing: .above, in: order) {
            // The scroll view counts a row under the top cue as in view, so a plain scroll to it
            // or to its neighbour would leave it there.
            proxy.scrollTo(move.row, anchor: move.anchor)
        } else if isKeyboard || isForced {
            let target = isForced && last == nil
                ? SidebarFocusReveal.beyond(row, in: order) ?? row
                : SidebarFocusReveal.target(from: last, to: row, in: order)
            proxy.scrollTo(target)
        } else if case .folder = row {
            proxy.scrollTo(row)
        }
        last = row
    }
}

// MARK: - SIDEBAR TREE LAYOUT
/// Where a tree row puts its parts, measured from the leading edge of its plate. A root folder
/// lines up with the Meetings row, and each level below moves in by one step.
enum SidebarTreeLayout {
    /// The leading edge of the chevron or grip slot.
    static func slotLeading(depth: Int) -> CGFloat {
        CGFloat(depth) * SidebarViewMetrics.folderDepthIndent
    }

    /// The leading edge of the icon, after the slot.
    static func iconLeading(depth: Int) -> CGFloat {
        slotLeading(depth: depth) + SidebarViewMetrics.folderDisclosureWidth
    }

    /// One guide per level above the row, each under the middle of that level's slot.
    static func guideOffsets(depth: Int) -> [CGFloat] {
        (0..<max(depth, 0)).map { slotLeading(depth: $0) + SidebarViewMetrics.folderDisclosureWidth / 2 }
    }
}

// MARK: - SIDEBAR ROW WIDTH
extension View {
    /// Holds the rows of a vertical list to the list's own width. The scroll view centres content
    /// that is wider than itself, which would cut the icons of a deeply nested folder off the
    /// leading edge at a large zoom. Held, a row that is too wide runs off its end.
    func heldToListWidth() -> some View {
        frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - SIDEBAR CAPTURE LOGIC
/// The pure rules behind the sidebar capture control, so the state, the folder a new meeting
/// lands in and the Command-N ownership are testable without a window.
enum SidebarCaptureLogic {
    enum State: Equatable {
        case idle
        case live(id: Int64, paused: Bool)
        case processing(id: Int64)
        /// A paused recording beside a meeting that processes: the paused pill keeps its Stop,
        /// and the processing pill stands under Start meeting with it.
        case pausedAndProcessing(liveID: Int64, processingID: Int64)
    }

    /// A recording meeting wins over a processing one. With several processing, the newest
    /// meeting id shows, since it is the one the user just ended. A paused recording keeps its
    /// pill and shows the processing one beside it, because the pause leaves the start free.
    static func state(activeID: Int64?, processingIDs: [Int64], isRecording: Bool, isPaused: Bool) -> State {
        if let activeID, isRecording {
            if isPaused, let newest = processingIDs.max() {
                return .pausedAndProcessing(liveID: activeID, processingID: newest)
            }
            return .live(id: activeID, paused: isPaused)
        }
        if let newest = processingIDs.max() { return .processing(id: newest) }
        return .idle
    }

    /// The folder a new meeting lands in: the selected folder while the Meetings page shows one,
    /// and no folder from any other page.
    static func folderForNewMeeting(tab: DashboardTab, selectedFolderID: Int64?) -> Int64? {
        tab == .meetings ? selectedFolderID : nil
    }

    static func pillTitle(meetingTitle: String?, live: Bool) -> String {
        let trimmed = meetingTitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmed.isEmpty { return trimmed }
        return live ? "Live meeting" : "Finished meeting"
    }

    /// The state in words, on its own line so a long title never pushes it out.
    static func pillStatus(live: Bool, paused: Bool) -> String {
        guard live else { return "Processing" }
        return paused ? "Paused" : "Recording"
    }
}

// MARK: - SIDEBAR FOLDER SELECTION
enum SidebarFolderSelection {
    /// The name of the selected folder when it sits anywhere below the given parent, for the
    /// folded parent's plate and announcement, or nil when the selection is elsewhere.
    static func heldName(parentID: Int64, selectedID: Int64?, folders: [MeetingFolder]) -> String? {
        guard let selectedID, selectedID != parentID else { return nil }
        let byID = Dictionary(folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        guard let selected = byID[selectedID] else { return nil }
        var cursor = selected.parentID
        var visited: Set<Int64> = []
        while let id = cursor, visited.insert(id).inserted {
            if id == parentID { return selected.name }
            cursor = byID[id]?.parentID
        }
        return nil
    }
}

// MARK: - SIDEBAR TREE KEYS
/// The keyboard rules of the folder tree under Meetings: Up and Down walk the visible rows, Left
/// folds a parent or goes to the row above it in the hierarchy, Right unfolds or enters.
enum SidebarTreeKeys {
    enum Step: Equatable {
        case focus(Int64)
        /// The Meetings row, which heads the tree.
        case focusMeetings
        case toggle(Int64)
        /// Folds or unfolds the whole tree under Meetings.
        case toggleTree
    }

    static let keys: Set<KeyEquivalent> = [.upArrow, .downArrow, .leftArrow, .rightArrow]

    static func step(_ key: KeyEquivalent, on id: Int64?, visible: [MeetingFolder], childrenByParent: [Int64: [Int64]],
                     collapsed: Set<Int64>, isTreeOpen: Bool = true, hasFolders: Bool = true) -> Step? {
        guard let id else {
            switch key {
            case .downArrow: return visible.first.map { .focus($0.id) }
            case .rightArrow:
                guard hasFolders else { return nil }
                return isTreeOpen ? visible.first.map { .focus($0.id) } : .toggleTree
            case .leftArrow: return hasFolders && isTreeOpen ? .toggleTree : nil
            default: return nil
            }
        }
        guard let index = visible.firstIndex(where: { $0.id == id }) else { return nil }
        let isParent = !(childrenByParent[id] ?? []).isEmpty
        switch key {
        case .upArrow:
            return index == 0 ? .focusMeetings : .focus(visible[index - 1].id)
        case .downArrow:
            return index + 1 < visible.count ? .focus(visible[index + 1].id) : nil
        case .leftArrow:
            if isParent, !collapsed.contains(id) { return .toggle(id) }
            guard let parent = visible[index].parentID, visible.contains(where: { $0.id == parent }) else { return .focusMeetings }
            return .focus(parent)
        case .rightArrow:
            guard isParent else { return nil }
            if collapsed.contains(id) { return .toggle(id) }
            return index + 1 < visible.count ? .focus(visible[index + 1].id) : nil
        default:
            return nil
        }
    }

    /// What VoiceOver reads after a folder's path and count: its level, whether it is open and
    /// the selected folder it hides.
    static func accessibilityValue(depth: Int, isExpanded: Bool?, heldSelection: String?) -> String {
        ["Level \(depth + 1)", isExpanded.map { $0 ? "expanded" : "collapsed" },
         heldText(heldSelection)].compactMap { $0 }.joined(separator: ", ")
    }

    /// The words for a selected folder a folded row hides, shared by its tooltip and VoiceOver.
    static func heldText(_ name: String?) -> String? { name.map { "contains selected folder \($0)" } }
}

// MARK: - SIDEBAR ITEM MENU
/// The action panel a focused row opens with Shift-F10 or the Menu key, by the id it registered.
enum SidebarItemMenu {
    /// Apart from the page's row of the same folder, which has fewer actions and its own name field.
    static func itemID(folder id: Int64) -> String { "sidebar-folder-\(id)" }
    static func itemID(tab: DashboardTab) -> String { "sidebar-tab-\(tab.rawValue)" }
    static func itemID(section: SidebarSection) -> String { "sidebar-section-\(section.rawValue)" }

    static func itemID(focusedFolder: Int64?, focusedTab: DashboardTab?,
                       focusedSection: SidebarSection? = nil) -> String? {
        focusedSection.map(itemID(section:)) ?? focusedFolder.map(itemID(folder:)) ?? focusedTab.map(itemID(tab:))
    }
}

// MARK: - SIDEBAR OVERLAY FOCUS
/// The row the overlay gives the keyboard when it opens: the open folder, or the page behind it.
enum SidebarOverlayFocus {
    enum Target: Equatable {
        case folder(Int64)
        case tab(DashboardTab)
    }

    static func target(selectedTab: DashboardTab, selectedFolderID: Int64?, folders: [MeetingFolder]) -> Target? {
        if selectedTab == .meetings, let selectedFolderID, folders.contains(where: { $0.id == selectedFolderID }) {
            return .folder(selectedFolderID)
        }
        return SidebarOrder.displayOrder(from: "").contains(selectedTab) || SidebarOrder.footer.contains(selectedTab)
            ? .tab(selectedTab) : nil
    }
}

// MARK: - SIDEBAR PAGE PRESS MONITOR
/// Reports a mouse press in the same window outside the column it fills. The press goes on to the
/// page unchanged, and the report follows it, so a field the press focused keeps its focus.
struct SidebarPagePressMonitor: NSViewRepresentable {
    let isActive: Bool
    let onPress: () -> Void

    func makeNSView(context: Context) -> MonitorView {
        let view = MonitorView()
        view.configure(isActive: isActive, onPress: onPress)
        return view
    }

    func updateNSView(_ view: MonitorView, context: Context) { view.configure(isActive: isActive, onPress: onPress) }

    static func dismantleNSView(_ view: MonitorView, coordinator: ()) { view.configure(isActive: false, onPress: {}) }

    @MainActor
    final class MonitorView: NSView {
        private var isActive = false
        private var onPress: () -> Void = {}
        private var monitor: Any?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            sync()
        }

        func configure(isActive: Bool, onPress: @escaping () -> Void) {
            self.isActive = isActive
            self.onPress = onPress
            sync()
        }

        /// Whether a press lands in this window beside the column.
        func isPagePress(_ event: NSEvent) -> Bool {
            guard isActive, let window, event.window === window else { return false }
            return !bounds.contains(convert(event.locationInWindow, from: nil))
        }

        private func sync() {
            if isActive, window != nil {
                guard monitor == nil else { return }
                monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] event in
                    MainActor.assumeIsolated {
                        guard let self, self.isPagePress(event) else { return }
                        Task { @MainActor [weak self] in self?.onPress() }
                    }
                    return event
                }
            } else if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }
    }
}

// MARK: - SIDEBAR FOLDER RENAME
enum SidebarFolderRename {
    static func trimmed(_ name: String) -> String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Why a name cannot be saved, or nil when it can. Only siblings must differ, so two parents
    /// may each hold a folder of the same name.
    static func warning(for name: String, renaming folder: MeetingFolder, in folders: [MeetingFolder]) -> String? {
        let name = trimmed(name)
        guard !name.isEmpty else { return "Enter a folder name" }
        let taken = folders.contains {
            $0.parentID == folder.parentID && $0.id != folder.id && $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
        }
        return taken ? "Name already in use" : nil
    }
}

// MARK: - SIDEBAR RENDER STATE
/// The section and edge a reference picture marks during a section drag.
struct SidebarSectionDropRenderState: Equatable {
    var section: SidebarSection
    var after: Bool
}

/// The folded tree or parents, the rename and the focused folder a reference picture opens on, since a
/// picture cannot click, type or focus. The running app never sets it.
struct SidebarRenderState: Equatable {
    var isTreeFolded = false
    var collapsedFolderIDs: Set<Int64> = []
    var renamingFolderID: Int64? = nil
    var renamingText = ""
    var focusedFolderID: Int64? = nil
    /// The keyboard reached the focused folder from below, so it rests first under the top fade.
    var focusMovesUp = false
    var hoveredTab: DashboardTab? = nil
    var hoveredFolderID: Int64? = nil
    var sidebarOrder: String? = nil
    var sectionDrop: SidebarSectionDropRenderState? = nil
}

private struct SidebarRenderStateKey: EnvironmentKey {
    static let defaultValue: SidebarRenderState? = nil
}

extension EnvironmentValues {
    var sidebarRenderState: SidebarRenderState? {
        get { self[SidebarRenderStateKey.self] }
        set { self[SidebarRenderStateKey.self] = newValue }
    }
}

extension SidebarView {
    private func reconcileFolderStates(_ folders: [MeetingFolder]) {
        let remaining = Set(folders.map(\.id))
        if let id = renamingFolderID, !remaining.contains(id) {
            renamingFolderID = nil
            renamingFolderName = ""
            renameWarning = nil
        }
        if let folder = folderToDelete, !remaining.contains(folder.id) {
            folderToDelete = nil
            showDeleteConfirmation = false
        }
        if let id = focusedFolder, !remaining.contains(id) { focusedFolder = nil }
        if let id = focusedGrip, !remaining.contains(id) { focusedGrip = nil }
        if let id = folderAwaitingFocus, !remaining.contains(id) { folderAwaitingFocus = nil }
        if let id = hoveredFolder, !remaining.contains(id) { hoveredFolder = nil }
        if let id = pressedFolder, !remaining.contains(id) { pressedFolder = nil }
    }
}
