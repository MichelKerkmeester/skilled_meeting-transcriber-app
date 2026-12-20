// ───────────────────────────────────────────────────────────────
// MODULE: Dashboard Root View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import MuesliCore

// MARK: - 2. DASHBOARD WINDOW LAYOUT
enum DashboardWindowLayout {
    /// Narrow enough to sit beside a call window while preserving a useful
    /// notes editor when the sidebar is collapsed or hidden.
    ///
    /// Unzoomed: the SwiftUI root and the tests use these as they are, and the AppKit window
    /// minimum scales them through `minimumContentSize(factor:visible:)`.
    static let minimumContentWidth: CGFloat = 520
    static let minimumContentHeight: CGFloat = 600
    static let compactQuickNotesThreshold: CGFloat = 600
    /// The expanded sidebar column, Raycast's 196 point side list.
    static let sidebarWidth: CGFloat = 196
    /// The icon rail width when the sidebar is collapsed in regular mode or shown in compact mode.
    static let collapsedSidebarWidth: CGFloat = 68
    /// Compact mode starts below the width where an inline full sidebar would leave the detail
    /// under 560 points: 560 + 196 + the one point hairline is 757, rounded up to 760.
    static let sidebarOverlayBreakpoint: CGFloat = 760
    static var baseContentSize: CGSize { CGSize(width: minimumContentWidth, height: minimumContentHeight) }

    /// The zoomed minimum, clamped to the screen. Never below the base, so it is the base at
    /// actual size and at every smaller step, on any screen.
    static func minimumContentSize(factor: CGFloat, visible: CGSize?) -> CGSize {
        MuesliZoomWindowSizing.contentSize(base: baseContentSize, factor: factor, visible: visible)
    }

    /// The breakpoint scales like a CSS media query in rem, so it compares in unzoomed points.
    static func usesCompactQuickNotes(width: CGFloat, hasOpenMeeting: Bool) -> Bool {
        hasOpenMeeting && width < rem(compactQuickNotesThreshold)
    }

    /// True when the window is narrow enough for the compact sidebar: the rail by default, or
    /// the full sidebar as an overlay when opened.
    static func usesCompactSidebar(width: CGFloat) -> Bool {
        usesCompactSidebar(width: width, factor: MuesliTheme.zoom.factor)
    }

    /// The compact breakpoint at an explicit zoom factor, so the unzoomed points rule can be
    /// checked at more than one zoom step without changing the process-wide zoom.
    static func usesCompactSidebar(width: CGFloat, factor: CGFloat) -> Bool {
        width < MuesliMetrics(factor: factor).rem(sidebarOverlayBreakpoint)
    }

    /// The width of the inline sidebar column in points for a presentation style. The overlay
    /// sits above the layout, so its inline column is the rail.
    static func inlineWidth(for style: DashboardSidebarPresentationStyle, factor: CGFloat = MuesliTheme.zoom.factor) -> CGFloat {
        MuesliMetrics(factor: factor).rem(style == .inline ? sidebarWidth : collapsedSidebarWidth)
    }

    /// The width the detail column shows inside the window: the window less the inline sidebar
    /// and its hairline. The compact rail and the compact overlay share the rail width, so
    /// opening the overlay leaves the detail width unchanged.
    static func detailWidth(
        windowWidth: CGFloat,
        style: DashboardSidebarPresentationStyle,
        hairline: CGFloat = MuesliTheme.hairline,
        factor: CGFloat = MuesliTheme.zoom.factor
    ) -> CGFloat {
        windowWidth - inlineWidth(for: style, factor: factor) - hairline
    }
}

// MARK: - 3. WINDOW SIZE ENVIRONMENT KEYS
private struct CompactQuickNotesEnvironmentKey: EnvironmentKey {
    static let defaultValue = false
}

private struct PresentingContentSizeEnvironmentKey: EnvironmentKey {
    static let defaultValue: CGSize? = nil
}

/// Carries the window content size from the layout reader up to the sheets presented outside it, so
/// every sheet in the window can read one value.
private struct WindowContentSizePreferenceKey: PreferenceKey {
    static let defaultValue: CGSize? = nil

    static func reduce(value: inout CGSize?, nextValue: () -> CGSize?) {
        value = nextValue() ?? value
    }
}

// MARK: - 4. ENVIRONMENT VALUES
extension EnvironmentValues {
    var usesCompactQuickNotes: Bool {
        get { self[CompactQuickNotesEnvironmentKey.self] }
        set { self[CompactQuickNotesEnvironmentKey.self] = newValue }
    }

    /// The content size of the window a sheet hangs from. A sheet is bounded by that window, which
    /// is often smaller than the screen, so a zoomed sheet sizes itself against this as well.
    /// Absent outside the dashboard, where the screen stays the only bound.
    var zoomPresentingContentSize: CGSize? {
        get { self[PresentingContentSizeEnvironmentKey.self] }
        set { self[PresentingContentSizeEnvironmentKey.self] = newValue }
    }
}

// MARK: - 5. DASHBOARD CONTENT LAYOUT
/// The sidebar column and the detail beside it, or the compact rail plus the overlay above the
/// detail. The sidebar has one width and no drag handle, so it is a plain stack rather than a
/// split view: an AppKit split pane can end up narrower or wider than the column it holds, and a
/// fixed-width column centered in a narrower pane loses the first letters of every row. Here the
/// column is pinned to its leading edge and clipped, so anything too wide can only run off its
/// trailing side, behind a Raycast hairline. The presentation model owns which of the three
/// presentations is drawn.
struct DashboardContentLayout<SidebarContent: View, DetailContent: View>: View {
    var presentation: DashboardSidebarPresentation = DashboardSidebarPresentation()
    let usesCompactQuickNotes: Bool
    @ViewBuilder let sidebar: (DashboardSidebarPresentationStyle, FocusState<DashboardSidebarFocus?>.Binding) -> SidebarContent
    @ViewBuilder let detail: () -> DetailContent
    @State private var detailAsksForTopEdge = false
    @State private var windowButtonsMaxX: CGFloat = 0
    @FocusState private var sidebarFocus: DashboardSidebarFocus?

    var body: some View {
        GeometryReader { proxy in
            columns(titlebarHeight: proxy.safeAreaInsets.top)
        }
        .background(WindowButtonsEdgeReader(maxX: $windowButtonsMaxX))
        .onChange(of: presentation.isOverlayOpen) { wasOpen, isOpen in
            if isOpen {
                sidebarFocus = .overlayToggle
            } else if wasOpen {
                sidebarFocus = presentation.style == .rail ? .railToggle : nil
            }
        }
    }

    // The titlebar is see-through and the traffic lights sit over the sidebar. A screen whose
    // first line is a Raycast bar asks to run up to the window's top edge, as Raycast's search
    // bar does; it gets that only beside a sidebar wide enough to keep the lights off the bar.
    // Every other screen keeps the titlebar's height clear above its first line, and the sidebar
    // always does. The cleared strips move the window like a titlebar.
    private func columns(titlebarHeight: CGFloat) -> some View {
        let style = presentation.style
        let showsSidebar = !usesCompactQuickNotes
        let inlineStyle: DashboardSidebarPresentationStyle = style == .overlay ? .rail : style
        let inlineWidth = DashboardWindowLayout.inlineWidth(for: inlineStyle)
        let showsOverlay = showsSidebar && style == .overlay
        let reachesTop = DashboardTopEdge.detailReachesTop(
            requested: detailAsksForTopEdge,
            hasSidebar: showsSidebar,
            sidebarWidth: inlineWidth,
            barInset: rem(16),
            windowButtonsMaxX: windowButtonsMaxX
        )
        return ZStack(alignment: .leading) {
            HStack(spacing: 0) {
                if showsSidebar {
                    sidebar(inlineStyle, $sidebarFocus)
                        .padding(.top, titlebarHeight)
                        .frame(width: inlineWidth, alignment: .leading)
                        .frame(maxHeight: .infinity)
                        .clipped()
                        .accessibilityHidden(showsOverlay)
                        .allowsHitTesting(!showsOverlay)
                    Rectangle()
                        .fill(MuesliTheme.listHairline)
                        .frame(width: 1)
                        .accessibilityHidden(true)
                }

                detail()
                    .environment(\.usesCompactQuickNotes, usesCompactQuickNotes)
                    .onPreferenceChange(DashboardReachesTopEdgeKey.self) { asks in
                        guard detailAsksForTopEdge != asks else { return }
                        detailAsksForTopEdge = asks
                    }
                    .padding(.top, reachesTop ? 0 : titlebarHeight)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(MuesliTheme.backgroundBase)
                    .accessibilityHidden(showsOverlay)
                    .allowsHitTesting(!showsOverlay)
            }

            if showsSidebar {
                DashboardSidebarOverlay(
                    isOpen: showsOverlay,
                    titlebarHeight: titlebarHeight,
                    protectedWidth: rem(DashboardWindowLayout.sidebarWidth),
                    onDismiss: { trigger in
                        switch trigger {
                        case .outsideClick:
                            presentation.outsideInteraction()
                        case .escape:
                            presentation.escapePressed()
                        }
                    }
                ) {
                    sidebar(.overlay, $sidebarFocus)
                }
                .zIndex(2)
                .allowsHitTesting(showsOverlay)
            }
        }
        .overlay(alignment: .top) {
            if titlebarHeight > 0 {
                HStack(spacing: 0) {
                    if showsSidebar {
                        WindowDragStrip().frame(width: inlineWidth + 1)
                    }
                    if reachesTop {
                        Color.clear.allowsHitTesting(false)
                    } else {
                        WindowDragStrip()
                    }
                }
                .frame(height: titlebarHeight)
                .accessibilityHidden(true)
            }
        }
        .ignoresSafeArea(.container, edges: .top)
        // Each column's background and the hairline between them reach the window's top edge.
        .background(alignment: .topLeading) {
            HStack(spacing: 0) {
                if showsSidebar {
                    MuesliTheme.backgroundBase.frame(width: inlineWidth)
                    MuesliTheme.listHairline.frame(width: 1)
                }
                MuesliTheme.backgroundBase
            }
            .ignoresSafeArea(.container, edges: .top)
            .accessibilityHidden(true)
        }
    }
}

/// When the detail column may run up under the see-through titlebar.
enum DashboardTopEdge {
    /// The room kept between the last traffic light and the first thing of a lifted bar.
    static let buttonsClearance: CGFloat = 8

    /// Only a screen that asks, only beside a sidebar, and only while the sidebar column and the
    /// bar's leading inset keep the bar's first glyph clear of the traffic lights, which do not
    /// follow the app's zoom. `windowButtonsMaxX` is 0 in a window without them.
    static func detailReachesTop(
        requested: Bool,
        hasSidebar: Bool,
        sidebarWidth: CGFloat,
        barInset: CGFloat,
        windowButtonsMaxX: CGFloat
    ) -> Bool {
        guard requested, hasSidebar else { return false }
        guard windowButtonsMaxX > 0 else { return true }
        return sidebarWidth + 1 + barInset >= windowButtonsMaxX + buttonsClearance
    }
}

/// Set by a screen whose first line is a Raycast bar, so the dashboard lets it reach the top edge.
struct DashboardReachesTopEdgeKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

extension View {
    /// Asks the dashboard to run this screen up to the window's top edge, under the titlebar.
    func dashboardReachesTopEdge(_ asks: Bool = true) -> some View {
        preference(key: DashboardReachesTopEdgeKey.self, value: asks)
    }
}

/// Reports where the window's traffic lights end, in window points from the left edge.
private struct WindowButtonsEdgeReader: NSViewRepresentable {
    @Binding var maxX: CGFloat

    func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.onChange = { value in
            DispatchQueue.main.async { if maxX != value { maxX = value } }
        }
        return view
    }

    func updateNSView(_ nsView: ReaderView, context: Context) {
        nsView.report()
    }

    final class ReaderView: NSView {
        var onChange: ((CGFloat) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            report()
        }

        override func layout() {
            super.layout()
            report()
        }

        func report() {
            guard let window, let zoom = window.standardWindowButton(.zoomButton), let parent = zoom.superview else {
                onChange?(0)
                return
            }
            onChange?(parent.convert(zoom.frame, to: nil).maxX)
        }
    }
}

// MARK: - 7. DASHBOARD ROOT VIEW
struct DashboardRootView: View {
    let appState: AppState
    let controller: MuesliController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var featureTourTargetFrames: [FeatureTourTarget: CGRect] = [:]
    @State private var sidebarPresentation: DashboardSidebarPresentation
    @State private var windowContentSize: CGSize?
    @State private var meetingsChrome = MeetingsListChrome()

    init(
        appState: AppState,
        controller: MuesliController,
        sidebarPresentation: DashboardSidebarPresentation = DashboardSidebarPresentation()
    ) {
        self.appState = appState
        self.controller = controller
        _sidebarPresentation = State(initialValue: sidebarPresentation)
    }

    var sidebarView: SidebarView {
        sidebarContent(sidebarPresentation.isCollapsed ? .rail : .inline, focus: nil)
    }

    private func sidebarContent(
        _ style: DashboardSidebarPresentationStyle,
        focus: FocusState<DashboardSidebarFocus?>.Binding?
    ) -> SidebarView {
        SidebarView(
            appState: appState,
            controller: controller,
            isCollapsed: style == .rail,
            onToggleCollapsed: toggleSidebar,
            onDestinationChosen: { sidebarPresentation.destinationChosen() },
            surface: style == .overlay ? MuesliTheme.backgroundRaised : MuesliTheme.backgroundBase,
            toggleFocus: focus,
            toggleFocusValue: style == .overlay ? .overlayToggle : .railToggle
        )
    }

    private func toggleSidebar() {
        DashboardSidebarCommand.perform(sidebarPresentation)
    }

    var body: some View {
        GeometryReader { proxy in
            let usesCompactQuickNotes = DashboardWindowLayout.usesCompactQuickNotes(
                width: proxy.size.width,
                hasOpenMeeting: hasOpenMeeting
            )
            let usesCompactSidebar = DashboardWindowLayout.usesCompactSidebar(width: proxy.size.width)

            DashboardContentLayout(
                presentation: sidebarPresentation,
                usesCompactQuickNotes: usesCompactQuickNotes
            ) { style, focus in
                sidebarContent(style, focus: focus)
            } detail: {
                VStack(spacing: 0) {
                    detailContent.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        bottomEdge
                    }
            }
            .onChange(of: usesCompactSidebar, initial: true) { _, isCompact in
                sidebarPresentation.update(isCompact: isCompact)
            }
            .onChange(of: usesCompactQuickNotes, initial: true) { _, hidesSidebar in
                sidebarPresentation.update(isHidden: hidesSidebar)
            }
            // The window a sheet hangs from is smaller than the screen at some point, so its size
            // travels up to the sheets that present outside this reader.
            .preference(key: WindowContentSizePreferenceKey.self, value: proxy.size)
        }
        .tint(MuesliTheme.accent)
        // The pages' Command-K panels read the window's sidebar model from here.
        .environment(sidebarPresentation)
        .frame(
            minWidth: DashboardWindowLayout.minimumContentWidth,
            minHeight: DashboardWindowLayout.minimumContentHeight
        )
        .onPreferenceChange(FeatureTourTargetPreferenceKey.self) { frames in
            guard FeatureTourFrameTracking.hasMeaningfulChange(
                from: featureTourTargetFrames,
                to: frames
            ) else { return }
            featureTourTargetFrames = frames
        }
        .onPreferenceChange(WindowContentSizePreferenceKey.self) { size in
            guard windowContentSize != size else { return }
            windowContentSize = size
        }
        .overlay {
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
        // Global search floats over the window instead of a sheet, so it can fade in place. The
        // screens beneath leave their keys and VoiceOver to it while it is open. The meeting
        // overlay covers the whole window and takes the same keys and accessibility focus.
        .environment(\.muesliKeyMonitorsSuspended, appState.globalSearchPresented || appState.meetingNowOverlay != nil)
        .accessibilityHidden(appState.globalSearchPresented || appState.meetingNowOverlay != nil)
        .overlay {
            GlobalSearchOverlay(controller: controller, appState: appState)
        }
        .overlay {
            ZStack {
                if let candidate = appState.meetingNowOverlay {
                    MeetingNowOverlay(
                        candidate: candidate,
                        defaultAction: appState.config.meetingJoinDefaultAction,
                        captureMode: MeetingCaptureModeControl.eventMode(
                            choices: appState.eventCaptureModes,
                            eventID: candidate.event.resolvedCalendarOccurrence.eventID,
                            hasMeetingLink: candidate.event.meetingURL != nil,
                            fallback: appState.config.meetingCaptureModeDefault
                        ),
                        onAction: { action in controller.meetingNowOverlayDidAct(action) },
                        onSelectCaptureMode: { mode in
                            controller.setCaptureMode(
                                mode,
                                forEventID: candidate.event.resolvedCalendarOccurrence.eventID
                            )
                        },
                        onDismiss: { controller.dismissMeetingNowOverlay() },
                        onSnooze: { controller.snoozeMeetingNowOverlay() }
                    )
                    .transition(.opacity)
                    .zIndex(102)
                }
            }
            .animation(
                MuesliMotion.animation(.easeOut(duration: 0.16), reduceMotion: reduceMotion),
                value: appState.meetingNowOverlay != nil
            )
        }
        .overlay {
            MuesliItemContextMenuPresenter()
        }
        .onChange(of: appState.selectedTab) { _, tab in
            if appState.activeFeatureTour == nil, let feature = NewFeature.sidebar(tab) {
                NewFeatureDiscovery.shared.markUsed(feature)
            }
        }
        .onChange(of: appState.focusSearchField) { _, focus in
            if focus {
                appState.focusSearchField = false
                appState.globalSearchPresented = true
            }
        }
        .alert(
            appState.contributionMilestonePrompt?.title ?? "\(AppIdentity.displayName) milestone",
            isPresented: Binding(
                get: { appState.contributionMilestonePrompt != nil },
                set: { if !$0 { controller.dismissContributionMilestonePrompt() } }
            )
        ) {
            if appState.contributionMilestonePrompt?.showGitHubStar == true {
                Button("Star on GitHub") {
                    controller.openContributionMilestoneAction(.githubStar)
                }
            }
            if appState.contributionMilestonePrompt?.showBuyMeCoffee == true {
                Button("Buy Me a Coffee") {
                    controller.openContributionMilestoneAction(.buyMeCoffee)
                }
            }
            if appState.contributionMilestonePrompt?.showTweetAboutMuesli == true {
                Button("Tweet about \(AppIdentity.displayName)") {
                    controller.openContributionMilestoneAction(.tweetAboutMuesli)
                }
            }
            if appState.contributionMilestonePrompt?.showPostOnLinkedIn == true {
                Button("Post about \(AppIdentity.displayName) on LinkedIn") {
                    controller.openContributionMilestoneAction(.postOnLinkedIn)
                }
            }
            Button("Later", role: .cancel) {
                controller.dismissContributionMilestonePrompt()
            }
        } message: {
            Text(appState.contributionMilestonePrompt?.message ?? "")
        }
        .onAppear {
            controller.recordContributionMilestonePromptSeen()
        }
        .onChange(of: appState.contributionMilestonePrompt?.id) { _, _ in
            controller.recordContributionMilestonePromptSeen()
        }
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
        .font(MuesliTheme.body())
        // At actual size this is `.regular`, the environment default, so nothing changes there.
        .controlSize(MuesliTheme.controlSize(.regular))
        // Applied last so every sheet in the window sees it, including those presented outside the
        // layout reader that measures the window.
        .environment(\.zoomPresentingContentSize, windowContentSize)
    }

    private var bottomEdgeLayout: (composer: MeetingsBottomEdge.Composer, showsActionBar: Bool) {
        MeetingsBottomEdge.layout(
            tab: appState.selectedTab,
            navigation: appState.meetingsNavigationState,
            searchActive: appState.isSearchActive,
            showsPeople: meetingsChrome.showsPeople,
            chatPanelOpen: meetingsChrome.chatPanelOpen,
            documentOpen: showsMeetingDocument
        )
    }

    /// The width the detail column shows inside the window: the window less the inline sidebar
    /// and its hairline. The column itself can lay out wider than the window at the minimum
    /// size, so the floating panel measures against this rather than the column it sits in.
    /// The compact overlay sits above the detail, so its width is the same as the closed rail.
    private var visibleDetailWidth: CGFloat? {
        guard let width = windowContentSize?.width else { return nil }
        if DashboardWindowLayout.usesCompactQuickNotes(width: width, hasOpenMeeting: hasOpenMeeting) { return width }
        return DashboardWindowLayout.detailWidth(windowWidth: width, style: sidebarPresentation.style, hairline: MuesliTheme.hairline)
    }

    /// The composer and, on the list screens and a meeting page, the action bar under it.
    @ViewBuilder
    private var bottomEdge: some View {
        let layout = bottomEdgeLayout
        let collapsed = layout.composer == .collapsed
        let floats = layout.composer.floats
        let visibleColumn = visibleDetailWidth
        let panelWidth = ChatPopoverMetrics.live.panelWidth(visibleColumn: visibleColumn)
        VStack(spacing: 0) {
            // One structural location across every destination preserves the native editor,
            // draft, selection and undo stack while browsing. Folding it away and floating it as
            // a panel only change its frame and chrome, never its place in the tree, so a draft
            // survives the panel closing and the move between the list and a meeting.
            if layout.composer != .none {
                MeetingChatView(appState: appState, controller: controller,
                                coordinator: controller.meetingChatCoordinator, docked: true,
                                focusRequest: meetingsChrome.chatFocusRequest,
                                onEscape: floats ? { meetingsChrome.closeChatPanel() } : nil,
                                floats: floats)
                    .id(appState.privateMode)
                    .frame(height: collapsed ? 0 : nil)
                    .clipped()
                    // The page's fill behind the docked composer, so list rows never scroll under it.
                    .background(MuesliTheme.backgroundBase.opacity(
                        ChatPopoverMetrics.dockedComposerFillOpacity(floats: floats, collapsed: collapsed)))
                    .padding(floats ? rem(6) : 0)
                    .background(MuesliTheme.backgroundRaised.opacity(floats ? 1 : 0),
                                in: RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge))
                    .overlay {
                        RoundedRectangle(cornerRadius: MuesliTheme.cornerLarge)
                            .strokeBorder(MuesliTheme.borderStrong.opacity(floats ? 1 : 0), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
                    .shadow(color: .black.opacity(floats ? 0.45 : 0), radius: rem(18), y: rem(8))
                    .frame(maxWidth: floats ? panelWidth : .infinity)
                    .fixedSize(horizontal: false, vertical: floats)
                    .padding(.trailing, floats ? rem(8) : 0)
                    .padding(.bottom, floats ? rem(6) + (showsMeetingDocument ? rem(MuesliActionBar.height) : 0) : 0)
                    // Trailing inside the part of the column the window shows, so the panel's
                    // trailing edge and Send stay on screen even when the column runs wider.
                    .frame(maxWidth: floats ? (visibleColumn ?? .infinity) : .infinity, alignment: .trailing)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // Zero height in the inset, drawn upward from the bar: the panel floats over
                    // the page instead of taking room from it.
                    .frame(height: floats ? 0 : nil, alignment: .bottom)
                    .allowsHitTesting(!collapsed)
                    .accessibilityHidden(collapsed)
                    .zIndex(1)
            }
            if layout.showsActionBar, let bar = meetingsChrome.bar {
                MuesliActionBar(
                    title: bar.title,
                    detail: bar.detail,
                    toast: bar.toast,
                    toastActionLabel: bar.toastActionLabel,
                    onToastAction: { meetingsChrome.toastActionRequest &+= 1 },
                    notice: barNotice.map { $0.noticeView(appState: appState, controller: controller) },
                    hintLabel: bar.hintLabel,
                    hintShortcut: bar.hintShortcut,
                    onHint: { meetingsChrome.hintRequest &+= 1 },
                    secondaryLabel: bar.secondaryLabel,
                    secondaryShortcut: bar.secondaryShortcut,
                    onSecondary: { meetingsChrome.secondaryRequest &+= 1 },
                    primaryLabel: bar.primaryLabel,
                    onPrimary: { meetingsChrome.primaryRequest &+= 1 },
                    primaryEscapeHint: bar.primaryEscapeHint,
                    dropsSecondaryWhenTight: bar.dropsSecondaryWhenTight,
                    onAsk: {
                        if appState.selectedTab == .timeTurner || appState.selectedTab == .vidshots {
                            controller.showMeetingChatWindow()
                        } else {
                            meetingsChrome.toggleChatPanel()
                        }
                    },
                    onActions: { meetingsChrome.actionsRequest &+= 1 },
                    allowsCompactActions: appState.selectedTab == .people
                )
            }
        }
    }

    /// The notice a list screen's bar carries; none over a meeting page, Time Turner or Vidshots
    /// and none on an empty Dictations page before a first session exists.
    private var barNotice: ActivityNotice? {
        guard !showsMeetingDocument, !appState.isSearchActive else { return nil }
        if appState.selectedTab == .dictations, appState.dictationRows.isEmpty { return nil }
        return ActivityNotice.current(tab: appState.selectedTab,
                                      formattingInvited: ActivityNotice.formattingInvited(appState.config),
                                      syncInvited: ActivityNotice.syncInvited(appState.config),
                                      iCloudFailed: appState.iCloudBridgeState == .error,
                                      sessionSuppressed: appState.dictationsSetupTipsDismissed)
    }

    /// True while the window shows a meeting page, whichever screen opened it.
    private var showsMeetingDocument: Bool {
        guard case .document = appState.meetingsNavigationState else { return false }
        if appState.isSearchActive { return true }
        return appState.selectedTab == .meetings
    }

    private var hasOpenMeeting: Bool {
        if case .document = appState.meetingsNavigationState {
            return true
        }
        return false
    }

    @ViewBuilder
    private var detailContent: some View {
        if appState.isSearchActive,
           case .document(let id) = appState.meetingsNavigationState {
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
                chrome: meetingsChrome
            )
            .id(id)
        } else if appState.isSearchActive {
            SearchResultsView(appState: appState, controller: controller)
        } else {
            switch appState.selectedTab {
            case .timeTurner:
                TimeTurnerPage(appState: appState, controller: controller, chrome: meetingsChrome)
            case .dictations:
                DictationsView(appState: appState, controller: controller, chrome: meetingsChrome)
            case .vidshots:
                VidshotsPage(appState: appState, controller: controller, chrome: meetingsChrome)
            case .insights:
                InsightsView(
                    initialSection: appState.insightsInitialSection,
                    loadSnapshot: { range in
                        if let rendered = controller.insightsRenderSnapshot { return rendered }
                        return try await controller.insightsSnapshot(range: range)
                    },
                    loadCuriosity: { range, now in
                        try await controller.insightsWordsBeforeCodeSwitch(range: range, now: now)
                    },
                    onBack: { controller.closeInsights() },
                    originTab: appState.insightsReturnTab,
                    onAsk: { controller.showMeetingChatWindow() },
                    onOpenDictations: {
                        appState.meetingsNavigationState = .browser
                        appState.selectedTab = .dictations
                        controller.syncAppState()
                    }
                )
            case .meetings:
                MeetingsView(appState: appState, controller: controller, chrome: meetingsChrome)
            case .templates:
                TemplatesPage(appState: appState, controller: controller)
            case .meetingChat:
                MeetingsView(appState: appState, controller: controller, chrome: meetingsChrome)
            case .people:
                PeopleView(appState: appState, controller: controller, chrome: meetingsChrome)
            case .dictionary:
                DictionaryView(appState: appState, controller: controller)
            case .models:
                ModelsView(appState: appState, controller: controller)
            case .shortcuts:
                ShortcutsView(appState: appState, controller: controller)
            case .settings:
                SettingsView(appState: appState, controller: controller)
            case .about:
                AboutView(
                    appState: appState,
                    onShare: { controller.openContributionSidebarShare($0) },
                    onOpenManualDiagnosticReport: { controller.openManualDiagnosticReport() },
                    onSetAutomaticDiagnosticIssuePrompts: { controller.setAutomaticDiagnosticIssuePrompts($0) }
                )
            }
        }
    }
}
