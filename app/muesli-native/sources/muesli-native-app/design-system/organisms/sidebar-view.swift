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
    @State private var meetingsHeaderPressed = false
    /// The row under the pointer, which shows its View menu key in place of its count.
    @State private var hoveredTab: DashboardTab?
    @State private var hoveredSettingsRow = false
    /// The destination holding keyboard focus, which shows the same shortcut hint as hover.
    @FocusState private var focusedTab: DashboardTab?
    /// Raycast list density: one row is 28 points, one point apart.
    private var sidebarRowHeight: CGFloat { rem(SidebarMetrics.rowHeight) }
    private var sidebarRowSpacing: CGFloat { rem(1) }

    private struct UpdateCTA {
        let label: String
        let icon: String
        let accessibilityLabel: String
        let tooltip: String
    }

    /// Cleanup models update outside app releases; surface them on the Models row.
    private var modelsUpdateCTA: UpdateCTA? {
        let count = appState.modelLibrary.cleanupModelUpdates.count
        guard count > 0 else { return nil }
        return UpdateCTA(
            label: "Update",
            icon: "arrow.down",
            accessibilityLabel: count == 1 ? "Cleanup model update available" : "\(count) cleanup model updates available",
            tooltip: "A newer cleanup model is ready to install in Models"
        )
    }

    private var pendingUpdateCTA: UpdateCTA? {
        switch appState.sparkleUpdateStatus {
        case .available:
            return UpdateCTA(
                label: "Update",
                icon: "arrow.down",
                accessibilityLabel: "Update available",
                tooltip: "Open About for update instructions"
            )
        case .downloaded:
            return UpdateCTA(
                label: "Ready",
                icon: "arrow.clockwise",
                accessibilityLabel: "Update ready to install",
                tooltip: "Open About for update instructions"
            )
        case .idle, .checking, .busy, .installing, .upToDate, .disabled, .failed:
            return nil
        }
    }

    /// The Settings row carries the badges of the rows that moved into the Settings window:
    /// the app update first, then a cleanup model update.
    private var settingsUpdateCTA: UpdateCTA? { pendingUpdateCTA ?? modelsUpdateCTA }

    /// The Settings row opens the window on the tab that holds a pending update, or on its last tab.
    private func openSettingsFromSidebar() {
        let destination = SettingsUpdateBadge.destination(
            appUpdatePending: SettingsUpdateBadge.appUpdatePending(appState.sparkleUpdateStatus),
            modelUpdates: appState.modelLibrary.cleanupModelUpdates.count)
        controller.openSettings(destination)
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
            let isSelected = appState.selectedTab == .meetings
            HStack(spacing: 0) {
                Button {
                    onDestinationChosen()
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
                        Group {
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

            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(SidebarRowFeedback(isSelected: isSelected, isPressed: meetingsHeaderPressed))
            .onHover { hovering in trackHover(.meetings, hovering) }
            .help(SidebarShortcuts.help(for: .meetings, label: "Meetings", in: savedSidebarOrder))
            .padding(.horizontal, sidebarRowOuterPadding)
            .featureTourTarget(.meetingsSidebar)

        }
        .modifier(SidebarDropModifier(tab: .meetings, savedOrder: $savedSidebarOrder))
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
    private func updateBadge(_ updateCTA: UpdateCTA, size: MuesliUpdateBadge.Size = .label) -> some View {
        MuesliUpdateBadge(label: updateCTA.label,
                          symbol: updateCTA.icon,
                          size: size,
                          accessibilityLabel: updateCTA.accessibilityLabel,
                          accessibilityValue: updateCTA.accessibilityLabel)
            .help(updateCTA.tooltip)
    }

    @ViewBuilder
    private func sidebarItem(tab: DashboardTab, icon: String, label: String, updateCTA: UpdateCTA? = nil) -> some View {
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
                if let updateCTA {
                    updateBadge(updateCTA)
                }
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

    /// The one Settings row at the foot of the column. It opens the Settings window, which holds
    /// Settings, Models, Shortcuts and About, so it is never the selected page, and it carries the
    /// update badge of whichever of them holds one. Command-comma is its key.
    private var settingsFootItem: some View {
        Button {
            onDestinationChosen()
            openSettingsFromSidebar()
        } label: {
            ViewThatFits(in: .horizontal) {
                settingsRowContent(badgeSize: .label)
                settingsRowContent(badgeSize: .indicator)
            }
            .padding(.horizontal, sidebarRowHorizontalPadding)
            .frame(minHeight: sidebarRowHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: false))
        .onHover { hoveredSettingsRow = $0 }
        .help(settingsUpdateCTA?.tooltip ?? "Settings (\(SidebarShortcuts.settings.label))")
        .accessibilityLabel(DashboardTab.settings.sidebarLabel)
        .accessibilityValue(SidebarUpdateRowLogic.accessibilityValue(updateLabel: settingsUpdateCTA?.accessibilityLabel,
                                                                      tooltip: settingsUpdateCTA?.tooltip))
        .accessibilityHint("Opens the Settings window")
        .accessibilityIdentifier("sidebar.settings")
        .padding(.horizontal, sidebarRowOuterPadding)
        .featureTourTarget(DashboardTab.settings.sidebarFeatureTourTarget)
    }

    /// The Settings row reserves the icon column and the whole label before the update badge,
    /// so the badge drops to its indicator rather than letting the label truncate.
    private func settingsRowContent(badgeSize: MuesliUpdateBadge.Size) -> some View {
        HStack(spacing: 0) {
            MuesliStoredIcon(symbol: DashboardTab.settings.sidebarIcon, size: MuesliTheme.glyphMedium)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(SidebarUpdateRowLogic.iconColumnWidth), height: rem(SidebarUpdateRowLogic.iconColumnWidth), alignment: .center)
            Text(DashboardTab.settings.sidebarLabel)
                .font(MuesliTheme.font(size: 13))
                .foregroundStyle(MuesliTheme.textSecondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.leading, rem(SidebarUpdateRowLogic.rowGap))
                .layoutPriority(2)
            Spacer(minLength: rem(SidebarUpdateRowLogic.rowGap))
            if let settingsUpdateCTA {
                updateBadge(settingsUpdateCTA, size: badgeSize)
                    .layoutPriority(1)
            } else if hoveredSettingsRow {
                MuesliShortcutHint(shortcut: SidebarShortcuts.settings)
                    .accessibilityHidden(true)
            }
        }
    }

    private var collapsedSettingsItem: some View {
        Button {
            onDestinationChosen()
            openSettingsFromSidebar()
        } label: {
            MuesliStoredIcon(symbol: DashboardTab.settings.sidebarIcon, size: MuesliTheme.glyphLarge)
                .foregroundStyle(MuesliTheme.textSecondary)
                .frame(width: rem(40), height: rem(36))
                .clipShape(RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
        }
        .buttonStyle(SidebarRowButtonStyle(isSelected: false))
        .help(settingsUpdateCTA?.tooltip ?? "Settings (\(SidebarShortcuts.settings.label))")
        .accessibilityLabel(DashboardTab.settings.sidebarLabel)
        .accessibilityValue(settingsUpdateCTA?.accessibilityLabel ?? "")
        .accessibilityIdentifier("sidebar.settings")
        .overlay(alignment: .topTrailing) {
            if settingsUpdateCTA != nil {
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
    static var preparationStatusLineSpacing: CGFloat { rem(1) }
}
