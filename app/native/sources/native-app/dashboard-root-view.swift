// ───────────────────────────────────────────────────────────────
// MODULE: Dashboard Root View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import SwiftUI
import TranscriberCore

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
        TranscriberZoomWindowSizing.contentSize(base: baseContentSize, factor: factor, visible: visible)
    }

    /// The breakpoint scales like a CSS media query in rem, so it compares in unzoomed points.
    static func usesCompactQuickNotes(width: CGFloat, hasOpenMeeting: Bool) -> Bool {
        hasOpenMeeting && width < rem(compactQuickNotesThreshold)
    }

    /// True when the window is narrow enough for the compact sidebar: the rail by default, or
    /// the full sidebar as an overlay when opened.
    static func usesCompactSidebar(width: CGFloat) -> Bool {
        usesCompactSidebar(width: width, factor: TranscriberTheme.zoom.factor)
    }

    /// The compact breakpoint at an explicit zoom factor, so the unzoomed points rule can be
    /// checked at more than one zoom step without changing the process-wide zoom.
    static func usesCompactSidebar(width: CGFloat, factor: CGFloat) -> Bool {
        width < TranscriberMetrics(factor: factor).rem(sidebarOverlayBreakpoint)
    }

    /// The width of the inline sidebar column in points for a presentation style. The overlay
    /// sits above the layout, so its inline column is the rail.
    static func inlineWidth(for style: DashboardSidebarPresentationStyle, factor: CGFloat = TranscriberTheme.zoom.factor) -> CGFloat {
        TranscriberMetrics(factor: factor).rem(style == .inline ? sidebarWidth : collapsedSidebarWidth)
    }

    /// The width the detail column shows inside the window: the window less the inline sidebar
    /// and its hairline. The compact rail and the compact overlay share the rail width, so
    /// opening the overlay leaves the detail width unchanged.
    static func detailWidth(
        windowWidth: CGFloat,
        style: DashboardSidebarPresentationStyle,
        hairline: CGFloat = TranscriberTheme.hairline,
        factor: CGFloat = TranscriberTheme.zoom.factor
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

/// The window's content size as its sheets read it. It lives in an object of its own, so a resize
/// step reaches only what reads it. Stored in the root view, each step described the window twice.
@MainActor
@Observable
final class PresentingContentSize {
    var size: CGSize?
}

/// Hands the size to the views inside, and is the one part of the root that follows it.
private struct PresentingContentSizeModifier: ViewModifier {
    let model: PresentingContentSize

    func body(content: Content) -> some View {
        content.environment(\.zoomPresentingContentSize, model.size)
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
    /// Whether the rail's toggle can take the keyboard. Nil reads macOS Keyboard navigation, the only
    /// time a button takes it. Without it SwiftUI hands the request to the first text field of the
    /// page, such as the meeting title, and selects all its text.
    var toggleTakesKeyboard: Bool?
    @ViewBuilder let sidebar: (DashboardSidebarPresentationStyle, FocusState<DashboardSidebarFocus?>.Binding) -> SidebarContent
    @ViewBuilder let detail: () -> DetailContent
    @State private var detailAsksForTopEdge = false
    @State private var windowButtonsMaxX: CGFloat = 0
    @FocusState private var sidebarFocus: DashboardSidebarFocus?
    @FocusState private var detailHoldsFocus: Bool
    @State private var pageKeyboard = CoveredPageKeyboard()

    var body: some View {
        GeometryReader { proxy in
            columns(titlebarHeight: proxy.safeAreaInsets.top)
        }
        .onAppear { presentation.overlayWillOpen = { [pageKeyboard] in MainActor.assumeIsolated { pageKeyboard.suspend() } } }
        .background(CoveredPageWindowReader(keyboard: pageKeyboard))
        .background(WindowButtonsEdgeReader(maxX: $windowButtonsMaxX))
    }

    /// Gives the keyboard back after a close. With Keyboard navigation the rail's toggle takes it,
    /// where the reader opened the overlay. A Mac without it lets no button take the focus, so the
    /// text the page was typing in goes on where it stopped.
    private func returnKeyboard() async {
        if !NSApplication.shared.isFullKeyboardAccessEnabled {
            for _ in 0..<20 where presentation.style == .rail && pageKeyboard.holdsEditor {
                if pageKeyboard.resume() { return }
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
        await focusRailToggle()
    }

    /// Gives the rail's toggle the keyboard after a close. The leaving overlay can still hold the
    /// focus when the rail appears, and a request made then is dropped, so it is repeated for a
    /// moment until it holds.
    private func focusRailToggle() async {
        guard toggleTakesKeyboard ?? NSApp.isFullKeyboardAccessEnabled else { return }
        for _ in 0..<20 where presentation.style == .rail && sidebarFocus != .railToggle {
            sidebarFocus = .railToggle
            try? await Task.sleep(for: .milliseconds(16))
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
            barInset: DashboardRootViewMetrics.barInset,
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
                        .disabled(showsOverlay)
                        .environment(\.transcriberCoveredByPanel, showsOverlay)
                        // A view that was disabled drops the first focus it is given, so the rail
                        // comes back as a new one.
                        .onAppear {
                            guard presentation.takesFocusReturn() else { return }
                            Task { await returnKeyboard() }
                        }
                        .id(showsOverlay)
                    Rectangle()
                        .fill(TranscriberTheme.listHairline)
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
                    // Never wider than its column and pinned to its start: a page that cannot get
                    // narrow enough runs off the window's end and can move or cover no sidebar.
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                    .background(TranscriberTheme.backgroundBase)
                    .accessibilityHidden(showsOverlay)
                    .allowsHitTesting(!showsOverlay)
                    // The overlay is modal. A disabled page gives up its focus and leaves the key
                    // loop, so Tab stays in the panel, and its key monitors leave every key alone.
                    .disabled(showsOverlay)
                    .environment(\.transcriberCoveredByPanel, showsOverlay)
                    .transformEnvironment(\.transcriberKeyMonitorsSuspended) { if showsOverlay { $0 = true } }
                    .focused($detailHoldsFocus)
                    .environment(\.transcriberControlHoldsFocus, detailHoldsFocus)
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
                        .id(presentation.overlayOpenings)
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
                    TranscriberTheme.backgroundBase.frame(width: inlineWidth)
                    TranscriberTheme.listHairline.frame(width: 1)
                }
                TranscriberTheme.backgroundBase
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

// MARK: - 6. PAGE GLYPH
extension DashboardTab {
    /// The glyph before a page's name in its bar, the same one its sidebar row draws.
    var barSymbol: TranscriberPhosphorName? {
        TranscriberGlyphTranslation.descriptor(for: sidebarIcon)?.name
    }
}

extension PerformanceCounters.Name {
    /// The dashboard root body ran, describing the window again.
    static let dashboardBodyRuns = PerformanceCounters.Name(rawValue: "dashboardBodyRuns")
}

// MARK: - 7. DASHBOARD ROOT VIEW
struct DashboardRootView: View {
    let appState: AppState
    let controller: TranscriberController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var featureTourTargetFrames: [FeatureTourTarget: CGRect] = [:]
    @State private var sidebarPresentation: DashboardSidebarPresentation
    @State private var calendarPermission = CalendarPermissionState()
    @State private var presentingContentSize = PresentingContentSize()
    @State private var meetingsChrome = MeetingsListChrome()

    init(
        appState: AppState,
        controller: TranscriberController,
        sidebarPresentation: DashboardSidebarPresentation = DashboardSidebarPresentation()
    ) {
        self.appState = appState
        self.controller = controller
        _sidebarPresentation = State(initialValue: sidebarPresentation)
    }

    /// Lets a host write the same chrome instance that the dashboard reads.
    @MainActor
    init(
        appState: AppState,
        controller: TranscriberController,
        sidebarPresentation: DashboardSidebarPresentation,
        meetingsChrome: MeetingsListChrome
    ) {
        self.appState = appState
        self.controller = controller
        _sidebarPresentation = State(initialValue: sidebarPresentation)
        _meetingsChrome = State(initialValue: meetingsChrome)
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
            isOverlay: style == .overlay,
            onToggleCollapsed: toggleSidebar,
            onDestinationChosen: { sidebarPresentation.destinationChosen() },
            surface: style == .overlay ? TranscriberTheme.backgroundRaised : TranscriberTheme.backgroundBase,
            toggleFocus: focus,
            toggleFocusValue: style == .overlay ? .overlayToggle : .railToggle
        )
    }

    private func toggleSidebar() {
        DashboardSidebarCommand.perform(sidebarPresentation)
    }

    var body: some View {
        let _ = PerformanceCounters.count(.dashboardBodyRuns)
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
                EquatableSidebarView(content: sidebarContent(style, focus: focus),
                                     style: style, model: sidebarPresentation)
                    .equatable()
            } detail: {
                VStack(spacing: 0) {
                    DashboardDetailContentView(
                        appState: appState,
                        controller: controller,
                        meetingsChrome: meetingsChrome,
                        calendarPermission: calendarPermission
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .environment(\.settingsWindowWidth, proxy.size.width)
                }
                    .safeAreaInset(edge: .top, spacing: 0) {
                        DashboardHeaderView(
                            appState: appState,
                            controller: controller,
                            meetingsChrome: meetingsChrome,
                            windowWidth: proxy.size.width,
                            usesCompactQuickNotes: usesCompactQuickNotes
                        )
                    }
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        DashboardBottomEdgeView(
                            appState: appState,
                            controller: controller,
                            meetingsChrome: meetingsChrome,
                            sidebarPresentation: sidebarPresentation,
                            windowWidth: proxy.size.width
                        )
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
        .background {
            DashboardStartMeetingShortcutView(
                appState: appState,
                controller: controller,
                sidebarPresentation: sidebarPresentation
            )
        }
        .tint(TranscriberTheme.accent)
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
            guard presentingContentSize.size != size else { return }
            presentingContentSize.size = size
        }
        .overlayPreferenceValue(FolderDragTargetKey.self) { anchor in
            FolderDragFeedbackOverlay(appState: appState, anchor: anchor)
        }
        .overlay {
            DashboardFeatureTourOverlayView(
                appState: appState,
                controller: controller,
                featureTourTargetFrames: $featureTourTargetFrames
            )
        }
        // Global search floats over the window instead of a sheet, so it can fade in place. The
        // screens beneath leave their keys and VoiceOver to it while it is open. The meeting
        // overlay takes the same keys and accessibility focus while it covers this window.
        .modifier(DashboardPageStateModifier(appState: appState))
        .overlay {
            GlobalSearchOverlay(controller: controller, appState: appState)
        }
        .overlay {
            TranscriberItemContextMenuPresenter()
        }
        .modifier(DashboardPageVisitModifier(appState: appState))
        .background {
            DashboardHistoryButtonsView(appState: appState, controller: controller)
        }
        .modifier(DashboardSelectedTabModifier(appState: appState))
        .modifier(DashboardChatPanelModifier(meetingsChrome: meetingsChrome, controller: controller))
        .modifier(DashboardAchievementSheetModifier(appState: appState, controller: controller))
        .onAppear {
            controller.recordAchievementCelebrationSeen()
        }
        .modifier(DashboardAchievementSeenModifier(appState: appState, controller: controller))
        .modifier(DashboardDiagnosticSheetModifier(appState: appState, controller: controller))
        .supersededMeetingEditAlert(appState: appState, copy: { controller.copyToClipboard($0) },
                                    onAnswered: { id in controller.removeSupersededEdits { $0.id == id } })
        .font(TranscriberTheme.body())
        // At actual size this is `.regular`, the environment default, so nothing changes there.
        .controlSize(TranscriberTheme.controlSize(.regular))
        // Applied last so every sheet in the window sees it, including those presented outside the
        // layout reader that measures the window.
        .modifier(PresentingContentSizeModifier(model: presentingContentSize))
    }

    private var hasOpenMeeting: Bool {
        if case .document = appState.meetingsNavigationState {
            return true
        }
        return false
    }
}

// MARK: - 7b. EQUATABLE SHELLS
/// The sidebar as the dashboard describes it, compared on the inputs that change what it draws.
/// A width step describes the window again and would rebuild every folder row, so the dashboard
/// wraps the sidebar in this shell and calls .equatable(). While the compared inputs hold, the
/// older description stands and the sidebar's body does not run. The two actions and the focus
/// binding stay out of the comparison. The actions read the presentation model through the root's
/// state box, which keeps the same model instance at the same place in the tree across a width
/// step, and the binding addresses the layout's focus storage, which persists the same way, so an
/// older action or binding does what a newer one does. What the sidebar reads itself, appState,
/// config, zoom, theme and the environment values, still reaches its body directly, and a change
/// of style, surface or focus value fails the comparison and describes it again.
struct EquatableSidebarView: View, Equatable {
    let content: SidebarView
    let style: DashboardSidebarPresentationStyle
    /// The model the sidebar reads from the environment, compared by identity so a replaced model
    /// never leaves an older action acting on the old one.
    let model: DashboardSidebarPresentation

    static func == (left: Self, right: Self) -> Bool {
        left.style == right.style
            && left.content.surface == right.content.surface
            && left.content.toggleFocusValue == right.content.toggleFocusValue
            && left.content.appState === right.content.appState
            && left.content.controller === right.content.controller
            && left.model === right.model
    }

    var body: some View { content }
}

/// The chat composer as the dashboard's bottom edge describes it, compared on the inputs that
/// change what it draws. A width step describes the window again, and the composer holds a
/// closure, so without this shell every step would run its body and rebuild the whole composer.
/// The escape action stays out of the comparison. It closes the panel through the chrome object
/// the root keeps in its state box, the same instance across a width step, so an older closure
/// closes the same panel. Whether the action is there at all is compared, because its presence
/// changes what Escape does. The fold is compared because the composer stores no measured size
/// while it is folded, so the pass that unfolds it must describe the view again with the fold
/// off and measure the size of now. The shell serves this one bottom edge, where the composer's
/// other inputs are constant. What the composer reads itself, appState, the coordinator, zoom and
/// the environment, still reaches its body directly.
struct EquatableMeetingChatView: View, Equatable {
    let content: MeetingChatView

    static func == (left: Self, right: Self) -> Bool {
        left.content.docked == right.content.docked
            && left.content.focusRequest == right.content.focusRequest
            && left.content.floats == right.content.floats
            && left.content.isFoldedAway == right.content.isFoldedAway
            && (left.content.onEscape == nil) == (right.content.onEscape == nil)
            && left.content.appState === right.content.appState
            && left.content.controller === right.content.controller
            && left.content.coordinator === right.content.coordinator
    }

    var body: some View { content }
}

// MARK: - 8. BOTTOM EDGE
private struct DashboardBottomEdgeView: View {
    let appState: AppState
    let controller: TranscriberController
    let meetingsChrome: MeetingsListChrome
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
            showsPeople: meetingsChrome.showsPeople,
            chatPanelOpen: meetingsChrome.chatPanelOpen,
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
                                focusRequest: meetingsChrome.chatFocusRequest,
                                onEscape: floats ? { meetingsChrome.closeChatPanel() } : nil,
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

// MARK: - 9. HEADER
private struct DashboardHeaderView: View {
    let appState: AppState
    let controller: TranscriberController
    let meetingsChrome: MeetingsListChrome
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
            && !meetingsChrome.showsPeople && !appState.meetingsActivity.showsFeed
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

    /// The list screens' action bar, drawn as the first row of the page so the selected item's
    /// actions and the Actions panel sit at the top, joined to the page header under it.
    @ViewBuilder
    private var headerBar: some View {
        if bottomEdgeLayout.showsActionBar, let bar = meetingsChrome.bar {
            TranscriberActionBar(
                title: bar.title,
                detail: bar.detail,
                context: bar.context,
                titleSymbol: appState.selectedTab.barSymbol,
                toast: bar.toast,
                toastActionLabel: bar.toastActionLabel,
                onToastAction: { meetingsChrome.toastActionRequest &+= 1 },
                notice: barNotice.map { $0.noticeView(appState: appState, controller: controller) },
                hintLabel: bar.hintLabel,
                hintShortcut: bar.hintShortcut,
                onHint: { meetingsChrome.hintRequest &+= 1 },
                secondaryLabel: bar.secondaryLabel,
                secondaryShortcut: bar.secondaryShortcut,
                secondaryEnabled: bar.secondaryEnabled,
                onSecondary: { meetingsChrome.secondaryRequest &+= 1 },
                primaryLabel: bar.primaryLabel,
                onPrimary: { meetingsChrome.primaryRequest &+= 1 },
                primaryEnabled: bar.primaryEnabled,
                primaryShortcut: bar.primaryShortcut,
                primaryEscapeHint: bar.primaryEscapeHint,
                onAsk: bar.showsAsk ? {
                    // The same window Command-J opens on the page that asks in a window.
                    if bar.asksInWindow { controller.showMeetingChatWindow() } else { meetingsChrome.toggleChatPanel() }
                } : nil,
                onActions: { meetingsChrome.actionsRequest &+= 1 },
                editSession: bar.editSession,
                onSave: { meetingsChrome.primaryRequest &+= 1 },
                onCancel: { meetingsChrome.cancelRequest &+= 1 },
                onShowError: { meetingsChrome.showErrorRequest &+= 1 }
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

// MARK: - 10. DETAIL CONTENT
private struct DashboardDetailContentView: View {
    let appState: AppState
    let controller: TranscriberController
    let meetingsChrome: MeetingsListChrome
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
                    chrome: meetingsChrome,
                    initialPageSize: proxy.size
                )
                .id(id)
            }
        } else {
            switch appState.selectedTab {
            case .dictations:
                DictationsView(appState: appState, controller: controller, chrome: meetingsChrome)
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
                MeetingsView(appState: appState, controller: controller, chrome: meetingsChrome)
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
                MeetingsView(appState: appState, controller: controller, chrome: meetingsChrome)
            case .people:
                PeopleView(appState: appState, controller: controller, chrome: meetingsChrome)
            case .dictionary:
                DictionaryView(appState: appState, controller: controller)
            case .models, .shortcuts, .settings, .about:
                SettingsPageView(appState: appState, controller: controller)
            }
        }
    }
}

// MARK: - 11. WINDOW OVERLAYS AND SHORTCUTS
private struct DashboardStartMeetingShortcutView: View {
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

private struct DashboardFeatureTourOverlayView: View {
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

private struct DashboardHistoryButtonsView: View {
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

// MARK: - 12. STATE MODIFIERS
private struct DashboardPageStateModifier: ViewModifier {
    let appState: AppState

    func body(content: Content) -> some View {
        content
            .environment(\.transcriberKeyMonitorsSuspended, appState.isPageCovered)
            .environment(\.transcriberListKeysSuspended, appState.sidebarHoldsKeys)
            .accessibilityHidden(appState.isPageCovered)
    }
}

private struct DashboardPageVisitModifier: ViewModifier {
    let appState: AppState

    func body(content: Content) -> some View {
        content
            .onChange(of: appState.pageVisit, initial: true) { _, visit in
                appState.pageVisits.record(visit)
            }
    }
}

private struct DashboardSelectedTabModifier: ViewModifier {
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

private struct DashboardChatPanelModifier: ViewModifier {
    let meetingsChrome: MeetingsListChrome
    let controller: TranscriberController

    func body(content: Content) -> some View {
        content
            .onChange(of: meetingsChrome.chatPanelOpen) { _, isOpen in
                if isOpen { controller.meetingChatCoordinator.prepareSearch() }
            }
    }
}

private struct DashboardAchievementSheetModifier: ViewModifier {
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

private struct DashboardAchievementSeenModifier: ViewModifier {
    let appState: AppState
    let controller: TranscriberController

    func body(content: Content) -> some View {
        content
            .onChange(of: appState.achievementCelebration?.id) { _, _ in
                controller.recordAchievementCelebrationSeen()
            }
    }
}

private struct DashboardDiagnosticSheetModifier: ViewModifier {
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

// MARK: - DASHBOARD ROOT VIEW METRICS
/// Local lengths of the dashboard root. The theme applies the window zoom when it reads a length.
private enum DashboardRootViewMetrics {
    /// The side inset of a page's bar, which the window buttons must clear when the page reaches
    /// the top edge.
    static var barInset: CGFloat { rem(16) }
}
