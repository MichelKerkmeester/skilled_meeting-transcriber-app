// ───────────────────────────────────────────────────────────────
// MODULE: Dashboard Root Parts
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

extension PerformanceCounters.Name {
    /// The dashboard root body ran, describing the window again.
    static let dashboardBodyRuns = PerformanceCounters.Name(rawValue: "dashboardBodyRuns")
}

// MARK: - 2. HEADER
struct DashboardHeaderView: View {
    let appState: AppState
    let controller: TranscriberController
    let chrome: MeetingsListChrome
    let windowWidth: CGFloat
    let usesCompactQuickNotes: Bool

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            // The meeting browser draws the notice under its own search rows.
            if !showsMeetingBrowser { FilingNoticeBar(appState: appState) }
            MeetingAudioWarningPageHeadNotice(
                appState: appState,
                widthWithoutSidebar: usesCompactQuickNotes ? windowWidth : nil)
        }
    }

    private var showsMeetingBrowser: Bool {
        appState.selectedTab == .meetings && !showsMeetingDocument
            && !chrome.showsPeople && !appState.meetingsActivity.showsFeed
    }

    private var bottomEdgeLayout: (composer: MeetingsBottomEdge.Composer, showsActionBar: Bool) {
        MeetingsBottomEdge.layout(
            tab: appState.selectedTab,
            navigation: appState.meetingsNavigationState,
            searchActive: appState.isSearchActive,
            showsPeople: chrome.showsPeople,
            chatPanelOpen: chrome.chatPanelOpen,
            documentOpen: showsMeetingDocument
        )
    }

    /// The list screens' action bar, drawn as the first row of the page so the selected item's
    /// actions and the Actions panel sit at the top, joined to the page header under it.
    @ViewBuilder
    private var headerBar: some View {
        if bottomEdgeLayout.showsActionBar, let bar = chrome.bar {
            TranscriberActionBar(
                title: bar.title,
                detail: bar.detail,
                context: bar.context,
                titleSymbol: appState.selectedTab.barSymbol,
                toast: bar.toast,
                toastActionLabel: bar.toastActionLabel,
                onToastAction: { chrome.toastActionRequest &+= 1 },
                notice: barNotice.map { $0.noticeView(appState: appState, controller: controller) },
                hintLabel: bar.hintLabel,
                hintShortcut: bar.hintShortcut,
                onHint: { chrome.hintRequest &+= 1 },
                secondaryLabel: bar.secondaryLabel,
                secondaryShortcut: bar.secondaryShortcut,
                secondaryEnabled: bar.secondaryEnabled,
                onSecondary: { chrome.secondaryRequest &+= 1 },
                primaryLabel: bar.primaryLabel,
                onPrimary: { chrome.primaryRequest &+= 1 },
                primaryEnabled: bar.primaryEnabled,
                primaryShortcut: bar.primaryShortcut,
                primaryEscapeHint: bar.primaryEscapeHint,
                onAsk: bar.showsAsk ? {
                    // The same window Command-J opens on the page that asks in a window.
                    if bar.asksInWindow { controller.showMeetingChatWindow() } else { chrome.toggleChatPanel() }
                } : nil,
                onActions: { chrome.actionsRequest &+= 1 },
                editSession: bar.editSession,
                onSave: { chrome.primaryRequest &+= 1 },
                onCancel: { chrome.cancelRequest &+= 1 },
                onShowError: { chrome.showErrorRequest &+= 1 }
            )
            // The bar hangs in a safe area inset, so without this a click between two buttons
            // would reach the row that has scrolled under it.
            .transcriberWindowDragArea()
        }
    }

    /// The notice a list screen's bar carries; none over a meeting page and none on an empty
    /// Dictations page before a first session exists.
    private var barNotice: ActivityNotice? {
        guard !showsMeetingDocument, !appState.isSearchActive else { return nil }
        if appState.selectedTab == .dictations, appState.dictationRows.isEmpty { return nil }
        return ActivityNotice.current(tab: appState.selectedTab,
                                      formattingInvited: ActivityNotice.formattingInvited(appState.config),
                                      syncInvited: ActivityNotice.syncInvited(appState.config),
                                      iCloudFailed: appState.iCloudBridgeState == .error,
                                      sessionSuppressed: appState.dictationsSetupTipsDismissed)
    }

    private var showsMeetingDocument: Bool {
        appState.showsMeetingDocument
    }
}

// MARK: - 3. BOTTOM EDGE
struct DashboardBottomEdgeView: View {
    let appState: AppState
    let controller: TranscriberController
    let chrome: MeetingsListChrome
    let sidebarPresentation: DashboardSidebarPresentation
    let windowWidth: CGFloat

    var body: some View {
        bottomEdge(windowWidth: windowWidth)
    }

    private var bottomEdgeLayout: (composer: MeetingsBottomEdge.Composer, showsActionBar: Bool) {
        MeetingsBottomEdge.layout(
            tab: appState.selectedTab,
            navigation: appState.meetingsNavigationState,
            searchActive: appState.isSearchActive,
            showsPeople: chrome.showsPeople,
            chatPanelOpen: chrome.chatPanelOpen,
            documentOpen: showsMeetingDocument
        )
    }

    /// The width the detail column shows inside the window: the window less the inline sidebar
    /// and its hairline. The column itself can lay out wider than the window at the minimum
    /// size, so the floating panel measures against this rather than the column it sits in.
    /// The compact overlay sits above the detail, so its width is the same as the closed rail.
    private func visibleDetailWidth(windowWidth width: CGFloat) -> CGFloat {
        if DashboardWindowLayout.usesCompactQuickNotes(width: width, hasOpenMeeting: hasOpenMeeting) { return width }
        return DashboardWindowLayout.detailWidth(windowWidth: width, style: sidebarPresentation.style, hairline: TranscriberTheme.hairline)
    }

    /// The composer along the bottom edge. The list screens' action bar is the page header.
    @ViewBuilder
    private func bottomEdge(windowWidth: CGFloat) -> some View {
        let layout = bottomEdgeLayout
        let collapsed = layout.composer == .collapsed
        let floats = layout.composer.floats
        let visibleColumn = visibleDetailWidth(windowWidth: windowWidth)
        let panelWidth = ChatPopoverMetrics.live.panelWidth(visibleColumn: visibleColumn)
        VStack(spacing: 0) {
            // One structural location across every destination preserves the native editor,
            // draft, selection and undo stack while browsing. Folding it away and floating it as
            // a panel only change its frame and chrome, never its place in the tree, so a draft
            // survives the panel closing and the move between the list and a meeting.
            if layout.composer != .none {
                EquatableMeetingChatView(content: MeetingChatView(appState: appState, controller: controller,
                                coordinator: controller.meetingChatCoordinator, docked: true,
                                focusRequest: chrome.chatFocusRequest,
                                onEscape: floats ? { chrome.closeChatPanel() } : nil,
                                floats: floats, isFoldedAway: collapsed))
                    .equatable()
                    .id(appState.privateMode)
                    .frame(height: collapsed ? 0 : nil)
                    .clipped()
                    // The page's fill behind the docked composer, so list rows never scroll under it.
                    .background(TranscriberTheme.backgroundBase.opacity(
                        ChatPopoverMetrics.dockedComposerFillOpacity(floats: floats, collapsed: collapsed)))
                    .padding(floats ? TranscriberTheme.spacing6 : 0)
                    .background(TranscriberTheme.backgroundRaised.opacity(floats ? 1 : 0),
                                in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel))
                    .overlay {
                        RoundedRectangle(cornerRadius: TranscriberTheme.cornerPanel)
                            .strokeBorder(TranscriberTheme.borderStrong.opacity(floats ? 1 : 0), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                    .transcriberElevation(floats ? .floating : nil)
                    .frame(maxWidth: floats ? panelWidth : .infinity)
                    .fixedSize(horizontal: false, vertical: floats)
                    .padding(.trailing, floats ? TranscriberTheme.spacing8 : 0)
                    .padding(.bottom, floats ? TranscriberTheme.spacing16 + (showsMeetingDocument ? rem(TranscriberActionBar.height) : 0) : 0)
                    // Trailing inside the part of the column the window shows, so the panel's
                    // trailing edge and Send stay on screen even when the column runs wider.
                    .frame(maxWidth: floats ? visibleColumn : .infinity, alignment: .trailing)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // Zero height in the inset, drawn upward from the page's foot: the panel floats over
                    // the page instead of taking room from it.
                    .frame(height: floats ? 0 : nil, alignment: .bottom)
                    .allowsHitTesting(!collapsed)
                    .accessibilityHidden(collapsed)
                    .zIndex(1)
            }
        }
    }

    private var showsMeetingDocument: Bool {
        appState.showsMeetingDocument
    }

    private var hasOpenMeeting: Bool {
        if case .document = appState.meetingsNavigationState {
            return true
        }
        return false
    }
}

// MARK: - 4. DETAIL CONTENT
struct DashboardDetailContentView: View {
    let appState: AppState
    let controller: TranscriberController
    let chrome: MeetingsListChrome
    let calendarPermission: CalendarPermissionState

    var body: some View {
        detailContent
    }

    /// Asks for calendar access, or opens System Settings once macOS will not ask again.
    private func reviewCalendarPermission() {
        calendarPermission.refresh()
        guard calendarPermission.canRequest else {
            CalendarIntegration.openPrivacy()
            return
        }
        Task { @MainActor in
            await calendarPermission.requestAccess()
            if calendarPermission.granted { await controller.calendarAccessDidChange() }
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        if appState.isSearchActive,
           case .document(let id) = appState.meetingsNavigationState {
            GeometryReader { proxy in
                MeetingDetailView(
                    meeting: appState.selectedMeeting,
                    controller: controller,
                    appState: appState,
                    onBack: {
                        appState.meetingsNavigationState = .browser
                        appState.selectedMeetingID = nil
                        appState.selectedMeetingRecord = nil
                    },
                    backLabel: "Back to Search",
                    chrome: chrome,
                    initialPageSize: proxy.size
                )
                .id(id)
            }
        } else {
            switch appState.selectedTab {
            case .dictations:
                DictationsView(appState: appState, controller: controller, chrome: chrome)
            case .insights:
                InsightsView(
                    initialSection: appState.insightsInitialSection,
                    achievements: appState.achievements,
                    detail: Binding(get: { appState.achievementDetail }, set: { appState.achievementDetail = $0 }),
                    supportActions: AchievementPresentation.supportActions(
                        starClicked: appState.config.contributionGitHubStarClicked,
                        coffeeClicked: appState.config.contributionBuyMeCoffeeClicked),
                    onSupport: controller.openAchievementSupport,
                    loadSnapshot: { range in
                        if let rendered = controller.insightsRenderSnapshot { return rendered }
                        return try await controller.insightsSnapshot(range: range)
                    },
                    loadFigures: { range in
                        if let rendered = controller.insightsRenderSnapshot { return InsightsSnapshotLoader.fixed(rendered) }
                        return InsightsSnapshotLoader(databaseURL: controller.speakerIdentityStore.resolvedDatabaseURL)
                            .figures(range: range)
                    },
                    loadCuriosity: { range, now in
                        try await controller.insightsWordsBeforeCodeSwitch(range: range, now: now)
                    },
                    onBack: { controller.closeInsights() },
                    onAsk: { controller.showMeetingChatWindow() },
                    onOpenDictations: {
                        appState.meetingsNavigationState = .browser
                        appState.selectedTab = .dictations
                        controller.syncAppState()
                    }
                )
            case .meetings:
                MeetingsView(appState: appState, controller: controller, chrome: chrome)
            case .templates:
                TemplatesPage(appState: appState, controller: controller)
            case .widgets:
                WidgetsPage(
                    screen: Binding(get: { appState.widgetsPageScreen }, set: { appState.widgetsPageScreen = $0 }),
                    events: appState.upcomingCalendarEvents,
                    calendarAllowed: CalendarAccountsPresentation.suppliesMeetings(
                        macAccess: calendarPermission.granted, accounts: appState.calendarAccounts),
                    onReviewCalendar: reviewCalendarPermission,
                    onEdit: { controller.openSettings(.pane(.appearance), anchor: SettingsSearchIndex.anchor("Widgets")) },
                    onAsk: { controller.showMeetingChatWindow() }
                )
                .onAppear { calendarPermission.refresh() }
                // Access can change in System Settings while the page is open.
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    calendarPermission.refresh()
                }
            case .meetingChat:
                MeetingsView(appState: appState, controller: controller, chrome: chrome)
            case .people:
                PeopleView(appState: appState, controller: controller, chrome: chrome)
            case .dictionary:
                DictionaryView(appState: appState, controller: controller)
            case .models, .shortcuts, .settings, .about:
                SettingsPageView(appState: appState, controller: controller)
            }
        }
    }
}

// MARK: - 5. WINDOW OVERLAYS AND SHORTCUTS
struct DashboardStartMeetingShortcutView: View {
    let appState: AppState
    let controller: TranscriberController
    let sidebarPresentation: DashboardSidebarPresentation

    var body: some View {
        Button("") {
            sidebarPresentation.destinationChosen()
            controller.startMeetingFromCurrentPage()
        }
        .keyboardShortcut("n", modifiers: .command)
        .disabled(appState.isMeetingRecording || appState.isMeetingStarting || appState.isPageCovered)
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
    }
}

struct DashboardFeatureTourOverlayView: View {
    let appState: AppState
    let controller: TranscriberController
    @Binding var featureTourTargetFrames: [FeatureTourTarget: CGRect]

    var body: some View {
        GeometryReader { proxy in
            if let invitation = appState.pendingFeatureTourInvitation {
                FeatureTourInvitationView(
                    tour: invitation,
                    onAccept: { controller.acceptFeatureTourInvitation() },
                    onSkip: { controller.skipFeatureTourInvitation() }
                )
                .frame(width: proxy.size.width, height: proxy.size.height)
                .zIndex(101)
            } else if let tour = appState.activeFeatureTour,
                      tour.steps.indices.contains(appState.featureTourStepIndex) {
                let step = tour.steps[appState.featureTourStepIndex]
                let globalRootFrame = proxy.frame(in: .global)
                let targetFrame = step.target
                    .flatMap { featureTourTargetFrames[$0] }
                    .map {
                        $0.offsetBy(
                            dx: -globalRootFrame.minX,
                            dy: -globalRootFrame.minY
                        )
                    }
                // Missing or not-yet-laid-out targets use the centered callout.
                // Keep navigation available even for an empty meeting library.
                FeatureTourOverlay(
                    tour: tour,
                    stepIndex: appState.featureTourStepIndex,
                    spotlightRect: targetFrame,
                    containerSize: proxy.size,
                    onBack: { controller.showPreviousFeatureTourStep() },
                    onNext: { controller.showNextFeatureTourStep() },
                    onDismiss: { controller.dismissFeatureTour() }
                )
                .zIndex(100)
            }
        }
    }
}

struct DashboardHistoryButtonsView: View {
    let appState: AppState
    let controller: TranscriberController

    var body: some View {
        // Command-[ and Command-] walk the same page history as the header chevrons on every
        // page. The buttons only carry the shortcuts, so they draw nothing and take no clicks.
        Group {
            Button("Back") { controller.stepPage(forward: false) }
                .keyboardShortcut("[", modifiers: .command)
                .disabled(!appState.canStepBack)
            Button("Forward") { controller.stepPage(forward: true) }
                .keyboardShortcut("]", modifiers: .command)
                .disabled(appState.pageVisits.forward.isEmpty)
        }
        .disabled(appState.isPageCovered)
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - 6. STATE MODIFIERS
struct DashboardPageStateModifier: ViewModifier {
    let appState: AppState

    func body(content: Content) -> some View {
        content
            .environment(\.transcriberKeyMonitorsSuspended, appState.isPageCovered)
            .environment(\.transcriberListKeysSuspended, appState.sidebarHoldsKeys)
            .accessibilityHidden(appState.isPageCovered)
    }
}

struct DashboardPageVisitModifier: ViewModifier {
    let appState: AppState

    func body(content: Content) -> some View {
        content
            .onChange(of: appState.pageVisit, initial: true) { _, visit in
                appState.pageVisits.record(visit)
            }
    }
}

struct DashboardSelectedTabModifier: ViewModifier {
    let appState: AppState

    func body(content: Content) -> some View {
        content
            .onChange(of: appState.selectedTab) { _, tab in
                if appState.activeFeatureTour == nil, let feature = NewFeature.sidebar(tab) {
                    NewFeatureDiscovery.shared.markUsed(feature)
                }
            }
    }
}

struct DashboardChatPanelModifier: ViewModifier {
    let chrome: MeetingsListChrome
    let controller: TranscriberController

    func body(content: Content) -> some View {
        content
            .onChange(of: chrome.chatPanelOpen) { _, isOpen in
                if isOpen { controller.meetingChatCoordinator.prepareSearch() }
            }
    }
}

struct DashboardAchievementSheetModifier: ViewModifier {
    let appState: AppState
    let controller: TranscriberController

    func body(content: Content) -> some View {
        content
            .sheet(item: Binding(
                get: { appState.achievementCelebration },
                set: { if $0 == nil { controller.dismissAchievementCelebration() } }
            )) { badge in
                AchievementCard(
                    badge: badge,
                    supportActions: AchievementPresentation.supportActions(
                        starClicked: appState.config.contributionGitHubStarClicked,
                        coffeeClicked: appState.config.contributionBuyMeCoffeeClicked),
                    onSupport: controller.openAchievementSupport,
                    onDismiss: controller.dismissAchievementCelebration,
                    onPrimary: { controller.openAchievementInInsights(badge) },
                    celebration: true
                )
            }
    }
}

struct DashboardAchievementSeenModifier: ViewModifier {
    let appState: AppState
    let controller: TranscriberController

    func body(content: Content) -> some View {
        content
            .onChange(of: appState.achievementCelebration?.id) { _, _ in
                controller.recordAchievementCelebrationSeen()
            }
    }
}

struct DashboardDiagnosticSheetModifier: ViewModifier {
    let appState: AppState
    let controller: TranscriberController

    func body(content: Content) -> some View {
        content
            .sheet(
                item: Binding<DiagnosticIncident?>(
                    get: { appState.pendingDiagnosticIncident },
                    set: { if $0 == nil { controller.dismissDiagnosticIncidentPrompt() } }
                )
            ) { incident in
                DiagnosticIncidentReportView(
                    incident: incident,
                    onOpenIssue: { controller.openDiagnosticIncidentIssue(incident) },
                    onDismiss: { controller.dismissDiagnosticIncidentPrompt() }
                )
            }
    }
}
