// ───────────────────────────────────────────────────────────────
// MODULE: Time Turner Page
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AIElementsSwift
import SwiftUI
import MuesliCore

/// The pure decisions of the Time Turner page: when the pristine setup card replaces browsing,
/// how the populated header wraps and which controls have anything to inspect.
enum TimeTurnerPageLogic {
    enum HeaderLayout: Equatable {
        case singleRow
        case stacked
    }

    struct SetupRow: Equatable {
        let icon: AIIconName
        let title: String
        let detail: String
    }

    static let setupTitle = "Find something you saw earlier"
    static let setupDetail = "Search your screen history by the words you remember."
    static let setupFooter = "Capture starts only when you confirm."
    static let setupAction = "Set up Time Turner"
    static let offChip = "Screen history off"
    static let privacyNote = "Screen history stays on this Mac"
    static let setupCardWidth: CGFloat = 564
    static let headerHeight: CGFloat = 55
    static let setupRows: [SetupRow] = [
        SetupRow(icon: .appWindow,
                 title: "Focused window only",
                 detail: "Time Turner takes regular screenshots and makes the text searchable."),
        SetupRow(icon: .clockCounterClockwise,
                 title: "Storage on this Mac",
                 detail: "Choose how often to capture and how long to keep your history."),
        SetupRow(icon: .pause,
                 title: "Pause or exclude apps",
                 detail: "Pause at any time or leave specific apps out of your history."),
    ]

    /// Capture off with an empty history store is the only pristine case. Any saved history keeps
    /// the saved days browsable even while capture is off.
    static func isPristine(enabled: Bool, hasSavedHistory: Bool) -> Bool {
        !enabled && !hasSavedHistory
    }

    /// The populated header keeps title, date and capture controls on one row while the page is
    /// wide enough for them, and stacks only below the width the row needs.
    static func headerLayout(width: CGFloat, factor: CGFloat = 1) -> HeaderLayout {
        width >= 1050 * factor ? .singleRow : .stacked
    }

    /// Search and expand have nothing to inspect in an empty day.
    static func showsInspectionControls(hasContent: Bool) -> Bool {
        hasContent
    }
}

/// A shared day and retained navigation selection across History and Recap.
struct TimeTurnerPage: View {
    @Bindable var appState: AppState
    let controller: MuesliController
    /// Shared with the dashboard, which draws the bottom action bar.
    var chrome = MeetingsListChrome()
    @Environment(DashboardSidebarPresentation.self) private var dashboardSidebar: DashboardSidebarPresentation?
    @Environment(\.meetingsListOpenPanel) private var openPanelOnAppear
    @State private var dayMoments: [VisualMemoryItem] = []
    @State private var cachedDay: Date?
    @State private var dateAnchorModel = MuesliMenuAnchorModel()
    @State private var hasSavedHistory = false
    @State private var showsSetup = false
    @State private var setupInitialStep = TimeTurnerSetupStep.introduction
    @State private var panel = MuesliActionPanelState()
    @FocusState private var setupButtonFocused: Bool

    private var memory: VisualMemoryController { controller.visualMemory }

    private var isPristine: Bool {
        TimeTurnerPageLogic.isPristine(enabled: appState.config.timeTurnerEnabled,
                                       hasSavedHistory: hasSavedHistory)
    }

    var body: some View {
        Group {
            if isPristine {
                pristinePage
            } else {
                browsingPage
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MuesliTheme.backgroundBase)
        .task(id: "\(memory.catalogRevision)|\(appState.config.timeTurnerEnabled)") {
            refreshHistoryAvailability()
        }
        .onAppear {
            configureAmbient()
            switch openPanelOnAppear {
            case .actions: panel.open()
            case .chat, .none: break
            }
        }
        .onDisappear {
            panel.close()
        }
        .onChange(of: chrome.actionsRequest) { _, _ in
            togglePanel()
        }
        .onChange(of: chrome.chatPanelOpen) { _, open in
            if !open { panel.close() }
        }
        .onChange(of: appState.requestsTimeTurnerPermissionSetup) { _, requested in
            // The populated page's controls consume the request themselves. Only the pristine
            // page, which mounts no controls, handles it here.
            guard requested, isPristine else { return }
            appState.requestsTimeTurnerPermissionSetup = false
            openSetup(.permissions)
        }
        .sheet(isPresented: $showsSetup, onDismiss: setupDismissed) {
            TimeTurnerSetupView(controller: controller, appState: appState, initialStep: setupInitialStep)
        }
    }

    // MARK: - 1. PRISTINE PAGE

    private var pristinePage: some View {
        VStack(spacing: 0) {
            pristineHeader
            Rectangle()
                .fill(MuesliTheme.listHairline)
                .frame(height: MuesliTheme.hairline)
            ZStack {
                TimeTurnerSetupCard(onSetUp: { openSetup(.introduction) },
                                    setupFocus: $setupButtonFocused)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if panel.isOpen { actionPanelOverlay }
        }
        .onChange(of: barContent, initial: true) { _, content in
            chrome.bar = content
        }
    }

    private var pristineHeader: some View {
        HStack(spacing: rem(10)) {
            Image(nsImage: TimeTurnerIcon.image(scale: MuesliTheme.zoom.factor))
                .frame(width: rem(20), height: rem(20))
            Text("Time Turner")
                .font(MuesliTheme.font(size: 15, weight: .semibold))
                .foregroundStyle(MuesliTheme.textPrimary)
            Spacer(minLength: MuesliTheme.spacing8)
            Text(TimeTurnerPageLogic.offChip)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textSecondary)
                .padding(.horizontal, rem(7))
                .padding(.vertical, rem(3))
                .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: MuesliTheme.cornerSmall))
                .fixedSize()
        }
        .padding(.horizontal, rem(24))
        .frame(height: rem(TimeTurnerPageLogic.headerHeight))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func openSetup(_ step: TimeTurnerSetupStep) {
        setupInitialStep = step
        showsSetup = true
    }

    /// Setup and permission sheets return here. Rechecking ambient access never turns capture on,
    /// and the card's button gets the keyboard back while the page stays pristine.
    private func setupDismissed() {
        configureAmbient()
        refreshHistoryAvailability()
        guard isPristine else { return }
        DispatchQueue.main.async { setupButtonFocused = true }
    }

    private func configureAmbient() {
        memory.configureAmbient(appState.config,
                                audioFallbackActive: appState.isMeetingRecording && !appState.config.useCoreAudioTap)
    }

    private func refreshHistoryAvailability() {
        let hasHistory = (try? memory.store?.hasMoments(from: .distantPast, until: .distantFuture)) ?? false
        if hasHistory != hasSavedHistory { hasSavedHistory = hasHistory }
    }

    // MARK: - 2. BROWSING PAGE

    private var browsingPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: rem(18)) {
                populatedHeader
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: rem(24)) {
                        tab("History", section: .history)
                        tab("Recap", section: .recap)
                        tab("To-dos", section: .todos)
                    }
                    Divider().overlay(MuesliTheme.surfaceBorder)
                }
                if appState.timeTurnerSection == .todos {
                    TimeTurnerTodosView(appState: appState, controller: controller)
                        .id(appState.timeTurnerNavigationID)
                } else if appState.timeTurnerShowsRecap {
                    TimeTurnerRecapView(day: appState.timeTurnerDay, selection: appState.timeTurnerSelectedRecap, controller: controller) { capture in
                        appState.openTimeTurnerCapture(capture)
                    }
                    .frame(maxWidth: rem(820), alignment: .leading)
                } else {
                    MemoryExplorerView(initialMoment: appState.timeTurnerSelectedCapture ??
                        dayMoments.last,
                        memory: controller.visualMemory, inline: true, externalDay: $appState.timeTurnerDay,
                        onNavigate: { day, time in
                            appState.timeTurnerDay = day
                            let moments = cachedDay.map { Calendar.current.isDate($0, inSameDayAs: day) } == true
                                ? dayMoments : []
                            if let index = VisualMemoryDayTimeline.nearestIndex(in: moments, to: time) {
                                appState.timeTurnerSelectedCapture = moments[index]
                            }
                        })
                        .id(appState.timeTurnerNavigationID)
                }
            }
            // The shared page insets, so the title sits where every other page title sits.
            .padding(.horizontal, MuesliTheme.pageInset)
            .padding(.top, MuesliTheme.pageTop)
            .padding(.bottom, MuesliTheme.pageInset)
        }
        .overlay(alignment: .bottomTrailing) {
            if panel.isOpen { actionPanelOverlay }
        }
        .onChange(of: barContent, initial: true) { _, content in
            chrome.bar = content
        }
        .task(id: "\(appState.timeTurnerDay)|\(controller.visualMemory.catalogRevision)") {
            let day = appState.timeTurnerDay
            let moments = (try? await controller.visualMemory.moments(on: day)) ?? []
            guard !Task.isCancelled else { return }
            dayMoments = moments
            cachedDay = day
        }
    }

    /// Title, date and capture controls share one row while the window fits them, so a populated
    /// page no longer stacks four levels above its content. A narrow window stacks the date under
    /// the title row.
    @ViewBuilder
    private var populatedHeader: some View {
        let showsDay = appState.timeTurnerSection != .todos
        if showsDay {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: MuesliTheme.spacing12) {
                    pageTitle
                    dayControls.fixedSize()
                    Spacer(minLength: rem(20))
                    captureControls.fixedSize()
                }
                .frame(minWidth: rem(1050))
                VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
                    HStack(spacing: MuesliTheme.spacing12) {
                        pageTitle
                        Spacer(minLength: rem(20))
                        captureControls.fixedSize()
                    }
                    dayControls
                }
            }
        } else {
            HStack(spacing: MuesliTheme.spacing12) {
                pageTitle
                Spacer(minLength: rem(20))
                captureControls.fixedSize()
            }
        }
    }

    private var pageTitle: some View {
        // The page title every dashboard page shares: 24 point medium in primary text.
        Text("Time Turner").font(MuesliTheme.title1()).foregroundStyle(MuesliTheme.textPrimary).fixedSize()
            .accessibilityAddTraits(.isHeader)
    }

    private func tab(_ title: String, section: AppState.TimeTurnerSection) -> some View {
        let selected = appState.timeTurnerSection == section
        return Button { appState.timeTurnerFocusedTodo = nil; appState.timeTurnerSection = section } label: {
            Text(title)
                .font(MuesliTheme.font(size: 14, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? MuesliTheme.textPrimary : MuesliTheme.textSecondary)
                .padding(.vertical, rem(10))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(selected ? MuesliTheme.accent : Color.clear).frame(height: rem(2))
                        .allowsHitTesting(false)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var captureControls: some View {
        TimeTurnerControls(controller: controller, appState: appState, isExpanded: .constant(true), standalone: true)
    }
    private var dayControls: some View {
        HStack(spacing: rem(10)) {
            Button { moveDay(-1) } label: { MuesliIcon(.caretLeft, size: MuesliTheme.glyphMedium) }.accessibilityLabel("Previous day")
                .disabled(Calendar.current.startOfDay(for: browsingDay) <= earliestDay)
            Button { openDayCalendar() } label: {
                HStack(spacing: rem(8)) {
                    Text(appState.timeTurnerShowsRecap ? (appState.timeTurnerSelectedRecap?.dayLabel ?? dayLabel) : dayLabel)
                    MuesliIcon(.calendarBlank, size: MuesliTheme.glyphMedium)
                }.font(MuesliTheme.body()).frame(width: rem(160), alignment: .center)
            }
            .muesliMenuAnchor(dateAnchorModel)
            .accessibilityLabel("Choose history date")
            Button { moveDay(1) } label: { MuesliIcon(.caretRight, size: MuesliTheme.glyphMedium) }
                .accessibilityLabel("Next day").disabled(Calendar.current.isDateInToday(browsingDay))
        }
        .onChange(of: appState.timeTurnerDay) { _, day in
            if let capture = appState.timeTurnerSelectedCapture, !Calendar.current.isDate(capture.capturedAt, inSameDayAs: day) {
                appState.timeTurnerSelectedCapture = nil
            }
        }
    }
    private var earliestDay: Date {
        Calendar.current.startOfDay(for: min(controller.visualMemory.captureReadyAt ?? Date(), Date()))
    }
    private var dayLabel: String { appState.timeTurnerDay.formatted(.dateTime.day().month(.abbreviated).year()) }

    private var browsingDay: Date {
        appState.timeTurnerShowsRecap ? (appState.timeTurnerSelectedRecap?.browsingDay() ?? appState.timeTurnerDay) : appState.timeTurnerDay
    }

    private func openDayCalendar() {
        MuesliDatePanelHost.shared.present(selection: browsingDay, range: earliestDay...Date(),
                                           anchor: .list(trigger: dateAnchorModel.screenFrame),
                                           parent: dateAnchorModel.window) { date in
            appState.timeTurnerSelectedRecap = nil
            appState.timeTurnerDay = max(earliestDay, min(Date(), date))
        }
    }

    private func moveDay(_ offset: Int) {
        if let day = Calendar.current.date(byAdding: .day, value: offset, to: browsingDay) {
            appState.timeTurnerSelectedRecap = nil
            appState.timeTurnerDay = max(earliestDay, min(Date(), day))
        }
    }

    // MARK: - 3. ACTION BAR AND PANEL

    private var barContent: MeetingsActionBarContent {
        MeetingsActionBarContent(title: "Time Turner",
                                 detail: TimeTurnerPageLogic.privacyNote,
                                 toast: nil)
    }

    private var actionSections: [MuesliActionSection] {
        var actions: [MuesliAction] = []
        if !appState.config.timeTurnerEnabled {
            actions.append(MuesliAction(id: "time-turner-setup", title: TimeTurnerPageLogic.setupAction,
                                        symbol: "clock.arrow.circlepath") {
                panel.close()
                openSetup(.introduction)
            })
        }
        actions.append(MuesliAction(id: "time-turner-settings", title: "Time Turner settings…",
                                    symbol: "gearSix") {
            panel.close()
            controller.openSettings(.pane(.experimental),
                                    anchor: SettingsSearchIndex.anchor("Time Turner"), source: "Time Turner")
        })
        actions.append(MuesliAction(id: "time-turner-insights", title: "Open insights", symbol: "chart.bar") {
            panel.close()
            controller.openInsights(section: .words)
        })
        var sections = [MuesliActionSection(id: "time-turner", title: "Time Turner", actions: actions)]
        sections.append(contentsOf: DashboardSidebarCommand.panelSections(dashboardSidebar))
        return sections
    }

    private var actionPanelOverlay: some View {
        let root = actionSections
        return ZStack(alignment: .bottomTrailing) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { panel.close() }
                .accessibilityHidden(true)
            MuesliActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                onRun: { action in
                    if let resolved = panel.run(action) { resolved.perform() }
                }
            )
            .padding(.trailing, rem(8))
            .padding(.bottom, rem(6))
        }
        .onChange(of: panel.query) { _, _ in panel.selection = nil }
    }

    private func togglePanel() {
        if panel.isOpen { panel.close() } else { panel.open() }
    }
}
