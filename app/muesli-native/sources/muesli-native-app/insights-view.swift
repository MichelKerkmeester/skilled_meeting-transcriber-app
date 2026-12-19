// ───────────────────────────────────────────────────────────────
// MODULE: Insights View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AIElementsSwift
import AppKit
import MuesliCore
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 2. Insights METRIC
enum InsightsMetric: String, CaseIterable, Hashable {
    case words, meetings

    var label: String {
        switch self {
        case .words: return "Dictated"
        case .meetings: return "Meetings"
        }
    }

    var subtitle: String {
        switch self {
        case .words: return "Words dictated per day"
        case .meetings: return "Meetings recorded per day"
        }
    }

    var unitName: String {
        switch self {
        case .words: return "words"
        case .meetings: return "meetings"
        }
    }
}

// MARK: - 3. Insights PAGE METRICS
/// The geometry of the Insights page at actual size, in unzoomed points. Every length is read
/// through this enum so the page carries no raw literals.
enum InsightsPageMetrics {
    static var contentInset: CGFloat { rem(32) }
    static var contentInsetNarrow: CGFloat { rem(16) }
    static var contentTop: CGFloat { rem(12) }
    static var contentBottom: CGFloat { rem(16) }
    static var sectionGap: CGFloat { rem(16) }
    static var overviewHeight: CGFloat { rem(24) }
    static var overviewGap: CGFloat { rem(12) }
    static var overviewTitleSize: CGFloat { rem(18) }
    static var captionSize: CGFloat { rem(12) }
    static var cardPadding: CGFloat { rem(20) }
    static var narrowCardPadding: CGFloat { rem(16) }
    static var cardGap: CGFloat { rem(16) }
    static var panelTitleSize: CGFloat { rem(15) }
    static var subtitleSize: CGFloat { rem(12) }
    static var subtitleTop: CGFloat { rem(4) }
    static var chartTop: CGFloat { rem(8) }
    static var footerGap: CGFloat { MuesliTheme.spacing8 }
    static var footerGlyphSize: CGFloat { MuesliTheme.glyphSmall }
    static var streakCardWidth: CGFloat { MuesliChartMetrics.heatmapCardWidth }
    static var streakCardHeight: CGFloat { MuesliChartMetrics.heatmapCardHeight }
    static var streakCardHeightNarrow: CGFloat { MuesliChartMetrics.heatmapCardHeightNarrow }
    static var valueSize: CGFloat { rem(20) }
    static var statLabelSize: CGFloat { rem(12) }
    static var statGap: CGFloat { rem(4) }
    static var streakGap: CGFloat { rem(24) }
    static var streakTop: CGFloat { rem(10) }
    static var streakBottom: CGFloat { rem(12) }
    static var narrowStreakInnerHeight: CGFloat { rem(144) }
    static var narrowStreakGap: CGFloat { rem(24) }
    static var rowLabelWidth: CGFloat { rem(94) }
    static var rowLabelWidthNarrow: CGFloat { rem(98) }
    static var chipFontSize: CGFloat { rem(12) }
    static var chipCountSize: CGFloat { rem(11) }
    static var chipPaddingH: CGFloat { MuesliTheme.spacing8 }
    static var chipPaddingV: CGFloat { MuesliTheme.spacing4 }
    static var chipGap: CGFloat { MuesliTheme.spacing8 }
    static var chipCorner: CGFloat { MuesliTheme.cornerSmall }
    static var wordsRowGap: CGFloat { rem(12) }
    static var breakdownHeaderGap: CGFloat { rem(12) }
    static var breakdownHeaderBottom: CGFloat { rem(12) }
    static var cardRadius: CGFloat { MuesliTheme.cornerMedium }
    static var narrowBreakpoint: CGFloat { rem(900) }
    static var emptyStateGap: CGFloat { rem(12) }
    static var emptyTitleSize: CGFloat { rem(14) }
    static var breakdownRowMinHeight: CGFloat { rem(36) }
    static var errorHeight: CGFloat { rem(220) }
    static var errorTitleSize: CGFloat { rem(18) }
    static var errorGap: CGFloat { rem(14) }
    static var skeletonSmallHeight: CGFloat { rem(136) }
    static var skeletonChartHeight: CGFloat { rem(316) }
    static var skeletonRowHeight: CGFloat { rem(264) }
    static var skeletonCorner: CGFloat { MuesliTheme.cornerMedium }
    static var skeletonBlockRadius: CGFloat { MuesliTheme.cornerSmall }
    static var skeletonLineHeight: CGFloat { rem(12) }
    static var skeletonBarHeight: CGFloat { rem(30) }
    static var skeletonLabelWidth: CGFloat { rem(130) }
    static var skeletonValueWidth: CGFloat { rem(230) }
    static var skeletonPadding: CGFloat { rem(24) }
    static var skeletonGap: CGFloat { rem(12) }
    static var shimmerOpacity: Double = 0.12
    static var toastSeconds: UInt64 = 2
    static var scrollAnimation: TimeInterval = 0.28
    static var headerGap: CGFloat { rem(12) }
    static var refreshIconSize: CGFloat { MuesliTheme.glyphMedium }
    static var refreshButtonSize: CGFloat { rem(32) }
    static var saveButtonHeight: CGFloat { rem(28) }
    static var saveButtonPadding: CGFloat { rem(12) }
    static var saveButtonFontSize: CGFloat { rem(12) }
    static var saveButtonCorner: CGFloat { MuesliTheme.cornerMedium }
    static var saveButtonGap: CGFloat { rem(6) }
    static var wordsRowLabelSize: CGFloat { rem(13) }
    static var emptyLineHeight: CGFloat { rem(16) }
    static var wordChipSpacing: CGFloat { rem(9) }
    static var chipFlowDefaultWidth: CGFloat { rem(420) }
}

// MARK: - 4. Insights BREAKDOWN ROW
struct InsightsBreakdownRow: Identifiable, Equatable {
    let id: String
    let name: String
    let sessions: Int
    let words: Int
    let fraction: Double
    let percentage: String
    let isFolded: Bool
}

// MARK: - 5. Insights PAGE LOGIC
/// The pure decisions of the redesign: the origin crumb, the date range label, the period totals,
/// the breakdown rows with their fold, the chart aggregation and ticks, the first-dictation notice,
/// the summary copy and the action panel sections.
enum InsightsPageLogic {
    static func originLabel(for tab: DashboardTab) -> String {
        tab == .dictations ? "Dictations" : "Meetings"
    }

    static func originSymbol(for tab: DashboardTab) -> AIIconName {
        tab == .dictations ? .waveform : .users
    }

    static func isNarrow(detailWidth: CGFloat) -> Bool {
        detailWidth < InsightsPageMetrics.narrowBreakpoint
    }

    static let rangeLabels: [(range: InsightsRange, label: String)] = [
        (.thirtyDays, "30 days"), (.ninetyDays, "90 days"), (.twelveMonths, "12 months"), (.allTime, "All time"),
    ]

    static func rangeLabel(_ range: InsightsRange) -> String {
        rangeLabels.first { $0.range == range }?.label ?? "30 days"
    }

    static func dateRangeLabel(range: InsightsRange, now: Date, activity: [InsightsDailyActivity], calendar: Calendar) -> String {
        let end = calendar.startOfDay(for: now)
        let start: Date
        if let explicit = range.startDate(now: now, calendar: calendar) {
            start = calendar.startOfDay(for: explicit)
        } else {
            start = activity.first.map { calendar.startOfDay(for: $0.date) } ?? end
        }
        let startText = startRangeText(start, calendar: calendar)
        let endText = endRangeText(end, calendar: calendar)
        return "\(startText) – \(endText)"
    }

    static func startRangeText(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.day, .month], from: date)
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        return "\(parts.day ?? 1) \(months[min(max((parts.month ?? 1) - 1, 0), 11)])"
    }

    static func endRangeText(_ date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.day, .month, .year], from: date)
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        return "\(parts.day ?? 1) \(months[min(max((parts.month ?? 1) - 1, 0), 11)]) \(parts.year ?? 0)"
    }

    static func sessionCaption(_ count: Int) -> String {
        count == 1 ? "1 session" : "\(count.formatted()) sessions"
    }

    static func durationCaption(_ seconds: Double) -> String {
        let totalMinutes = Int((seconds / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 { return "\(hours)h \(minutes)m recorded" }
        return "\(minutes) min recorded"
    }

    static func periodItems(_ snapshot: InsightsSnapshot) -> [MuesliStatStripItem] {
        let selected = snapshot.selected
        let transcribedCaption = selected.meetings == 0 ? "No meetings yet" : "In meetings"
        return [
            MuesliStatStripItem(id: "words", symbol: .microphone, label: "Words dictated",
                                value: selected.dictationWords.formatted(), caption: sessionCaption(selected.dictationSessions)),
            MuesliStatStripItem(id: "transcribed", symbol: .fileText, label: "Words transcribed",
                                value: selected.meetingWords.formatted(), caption: transcribedCaption),
            MuesliStatStripItem(id: "meetings", symbol: .users, label: "Meetings",
                                value: selected.meetings.formatted(), caption: durationCaption(selected.meetingDurationSeconds)),
            MuesliStatStripItem(id: "pace", symbol: .gauge, label: "Dictation pace",
                                value: "\(Int(selected.averageWPM.rounded()))", caption: "Words per minute"),
        ]
    }

    static func lifetimeItems(_ snapshot: InsightsSnapshot) -> [MuesliStatStripItem] {
        let life = snapshot.lifetime
        return [
            MuesliStatStripItem(id: "lifetime-words", symbol: .microphone, label: "words dictated",
                                value: life.dictationWords.formatted(), caption: "words dictated"),
            MuesliStatStripItem(id: "lifetime-transcribed", symbol: .fileText, label: "words transcribed",
                                value: life.meetingWords.formatted(), caption: "words transcribed"),
            MuesliStatStripItem(id: "lifetime-meetings", symbol: .users, label: "meetings",
                                value: life.meetings.formatted(), caption: "meetings"),
            MuesliStatStripItem(id: "lifetime-pace", symbol: .gauge, label: "dictation pace",
                                value: "\(Int(life.averageWPM.rounded())) WPM", caption: "dictation pace"),
        ]
    }

    static func breakdown(usage: [InsightsUsage], total: Int? = nil, foldLabel: String, limit: Int = 5) -> [InsightsBreakdownRow] {
        let sorted = usage.sorted { first, second in
            if first.sessions != second.sessions { return first.sessions > second.sessions }
            if first.words != second.words { return first.words > second.words }
            return first.id < second.id
        }
        let rowsTotal = max(1, total ?? sorted.reduce(0) { $0 + $1.sessions })
        func row(id: String, name: String, sessions: Int, words: Int, folded: Bool) -> InsightsBreakdownRow {
            let fraction = min(1, max(0, Double(sessions) / Double(rowsTotal)))
            let percent = Int((Double(sessions) / Double(rowsTotal) * 100).rounded())
            return InsightsBreakdownRow(id: id, name: name, sessions: sessions, words: words,
                                        fraction: fraction, percentage: "\(percent)%", isFolded: folded)
        }
        guard sorted.count > limit, limit > 1 else {
            return sorted.prefix(limit).map { row(id: $0.id, name: $0.name, sessions: $0.sessions, words: $0.words, folded: false) }
        }
        let top = sorted.prefix(limit - 1).map { row(id: $0.id, name: $0.name, sessions: $0.sessions, words: $0.words, folded: false) }
        let rest = sorted.dropFirst(limit - 1)
        let sessions = rest.reduce(0) { $0 + $1.sessions }
        let words = rest.reduce(0) { $0 + $1.words }
        return top + [row(id: "folded", name: foldLabel, sessions: sessions, words: words, folded: true)]
    }

    static func appRows(_ snapshot: InsightsSnapshot) -> [InsightsBreakdownRow] {
        breakdown(usage: snapshot.appUsage, total: snapshot.selected.dictationSessions, foldLabel: "Other apps")
    }

    static func meetingTypeRows(_ snapshot: InsightsSnapshot) -> [InsightsBreakdownRow] {
        breakdown(usage: snapshot.meetingTypeUsage, total: snapshot.selected.meetings, foldLabel: "Other types")
    }

    static func chartAggregation(for range: InsightsRange) -> MuesliBarChartAggregation {
        switch range {
        case .thirtyDays, .ninetyDays: return .daily
        case .twelveMonths: return .weekly
        case .allTime: return .monthly
        }
    }

    static func chartPoints(snapshot: InsightsSnapshot, range: InsightsRange, metric: InsightsMetric,
                            calendar: Calendar = .current) -> [MuesliBarChartPoint] {
        let samples = snapshot.dailyActivity.map { day in
            MuesliBarChartSample(date: day.date, value: Double(metric == .words ? day.dictationWords : day.meetings))
        }
        let grouped = MuesliBarChartLogic.group(samples: samples, by: chartAggregation(for: range), calendar: calendar)
        let dates = grouped.map(\.date)
        let ticks = Set(MuesliBarChartLogic.xTickIndices(dates: dates, calendar: calendar))
        return grouped.enumerated().map { index, sample in
            let label = MuesliCalendarHeatmapLogic.shortDate(sample.date, calendar: calendar)
            return MuesliBarChartPoint(id: "bar-\(index)", date: sample.date, value: sample.value,
                                       dateLabel: label, tickLabel: ticks.contains(index) ? label : nil)
        }
    }

    static func activeDaysCaption(active: Int, total: Int) -> String {
        "\(active) of \(max(total, active)) days active"
    }

    static func busiestFooter(points: [MuesliBarChartPoint], firstDictation: InsightsFirstDictation?,
                              now: Date, calendar: Calendar = .current) -> (label: String, value: String) {
        if let first = firstDictation {
            let isToday = calendar.isDate(first.day, inSameDayAs: now)
            let label = isToday ? "First dictation today" : "First dictation on \(MuesliCalendarHeatmapLogic.shortDate(first.day, calendar: calendar))"
            let value = first.words == 1 ? "1 word" : "\(first.words.formatted()) words"
            return (label, value)
        }
        if let peak = points.max(by: { $0.value < $1.value }), peak.value > 0 {
            return ("Busiest day", "\(MuesliCalendarHeatmapLogic.shortDate(peak.date, calendar: calendar)) · \(Int(peak.value).formatted()) words")
        }
        return ("No activity yet", "")
    }

    static func heatmapDays(_ snapshot: InsightsSnapshot) -> [MuesliCalendarHeatmapDay] {
        snapshot.dailyActivity.map { MuesliCalendarHeatmapDay(date: $0.date, value: $0.dictationWords) }
    }

    static func fullDateText(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.day, .month, .year], from: date)
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let month = months[min(max((parts.month ?? 1) - 1, 0), 11)]
        return "\(parts.day ?? 1) \(month) \(parts.year ?? 0)"
    }

    static func firstDictationNotice(_ first: InsightsFirstDictation, now: Date, calendar: Calendar = .current) -> (title: String, message: String) {
        let isToday = calendar.isDate(first.day, inSameDayAs: now)
        let dayText = isToday ? "today" : "on \(fullDateText(first.day, calendar: calendar))"
        let title = "Your first dictation is in \(first.destinationName)"
        let message = "You dictated \(first.words.formatted()) words \(dayText). Dictate again tomorrow to reach a two-day streak."
        return (title, message)
    }

    static func isFirstDictation(_ snapshot: InsightsSnapshot) -> Bool {
        snapshot.firstDictation != nil
    }

    static func summaryText(snapshot: InsightsSnapshot, rangeLabel: String, now: Date, calendar: Calendar = .current) -> String {
        let selected = snapshot.selected
        let life = snapshot.lifetime
        var lines: [String] = []
        lines.append("Insights for \(rangeLabel)")
        lines.append("Words dictated: \(selected.dictationWords.formatted()) (\(sessionCaption(selected.dictationSessions)))")
        lines.append("Words transcribed: \(selected.meetingWords.formatted()) (\(selected.meetings == 0 ? "No meetings yet" : "In meetings"))")
        lines.append("Meetings: \(selected.meetings.formatted()) (\(durationCaption(selected.meetingDurationSeconds)))")
        lines.append("Dictation pace: \(Int(selected.averageWPM.rounded())) words per minute")
        lines.append("Current streak: \(dayCount(snapshot.currentStreakDays))")
        lines.append("All-time best: \(dayCount(snapshot.longestStreakDays))")
        let apps = appRows(snapshot)
        if !apps.isEmpty {
            lines.append("Dictations by app: " + apps.map { "\($0.name) \($0.sessions)" }.joined(separator: ", "))
        }
        let types = meetingTypeRows(snapshot)
        if !types.isEmpty {
            lines.append("Meetings by type: " + types.map { "\($0.name) \($0.sessions)" }.joined(separator: ", "))
        }
        if snapshot.firstDictation == nil {
            lines.append("All time: \(life.dictationWords.formatted()) words dictated, \(life.meetingWords.formatted()) words transcribed, \(life.meetings.formatted()) meetings, \(Int(life.averageWPM.rounded())) WPM dictation pace")
        }
        return lines.joined(separator: "\n")
    }

    static func dayCount(_ days: Int) -> String {
        days == 1 ? "1 day" : "\(days) days"
    }

    static func actionSections(range: InsightsRange, metric: InsightsMetric, snapshot: InsightsSnapshot?, originLabel: String,
                               firstDictation: InsightsFirstDictation?, refresh: @escaping () -> Void,
                               save: @escaping () -> Void, copy: @escaping () -> Void, ask: @escaping () -> Void,
                               openDictations: @escaping () -> Void, setRange: @escaping (InsightsRange) -> Void,
                               setMetric: @escaping (InsightsMetric) -> Void) -> [MuesliActionSection] {
        var sections: [MuesliActionSection] = []
        var actions: [MuesliAction] = [
            MuesliAction(id: "refresh", title: "Refresh insights", symbol: "arrow.clockwise", perform: refresh),
            MuesliAction(id: "save-image", title: "Save image", symbol: "arrow.down.to.line",
                         isEnabled: snapshot != nil, perform: save),
            MuesliAction(id: "copy-summary", title: "Copy summary", symbol: "doc.on.doc",
                         shortcut: InsightsShortcuts.copySummary, isEnabled: snapshot != nil, perform: copy),
            MuesliAction(id: "ask", title: "Ask about activity", symbol: "bubble.left.and.text.bubble.right",
                         shortcut: InsightsShortcuts.ask, perform: ask),
        ]
        if firstDictation != nil {
            actions.append(MuesliAction(id: "open-dictations", title: "Open Dictations", symbol: "waveform", perform: openDictations))
        }
        sections.append(MuesliActionSection(id: "insights", title: "Insights", actions: actions))
        sections.append(MuesliActionSection(id: "period", title: "Period", actions: rangeLabels.map { item in
            MuesliAction(id: "range-\(item.range.rawValue)", title: item.label, symbol: "calendar",
                         isChosen: item.range == range, perform: { setRange(item.range) })
        }))
        sections.append(MuesliActionSection(id: "metric", title: "Daily activity", actions: InsightsMetric.allCases.map { item in
            MuesliAction(id: "metric-\(item.rawValue)", title: item.label, symbol: item == .words ? "waveform" : "person.2",
                         isChosen: item == metric, perform: { setMetric(item) })
        }))
        return sections
    }
}

/// The keyboard shortcuts the Insights footer and panel share.
enum InsightsShortcuts {
    static let copySummary = MuesliShortcut("c", .command)
    static let ask = MuesliShortcut("j", .command)
    static let actions = MuesliShortcut("k", .command)
}

// MARK: - 6. Insights VIEW
struct InsightsView: View {
    let initialSection: InsightsSection
    let loadSnapshot: (InsightsRange) async throws -> InsightsSnapshot
    let loadCuriosity: (InsightsRange, Date) async throws -> Double?
    let onBack: () -> Void
    let originTab: DashboardTab
    let onAsk: () -> Void
    let onOpenDictations: () -> Void

    @State private var range: InsightsRange = .thirtyDays
    @State private var metric: InsightsMetric
    @State private var snapshot: InsightsSnapshot?
    @State private var errorMessage: String?
    @State private var loadGeneration = 0
    @State private var isRefreshing = false
    @State private var snapshotRange: InsightsRange?
    @State private var showsCuriosities = false
    @State private var initialScrollGate = InsightsInitialScrollGate()
    @State private var panel = MuesliActionPanelState()
    @State private var toast: String?
    @State private var toastGeneration = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        initialSection: InsightsSection,
        loadSnapshot: @escaping (InsightsRange) async throws -> InsightsSnapshot,
        loadCuriosity: @escaping (InsightsRange, Date) async throws -> Double?,
        onBack: @escaping () -> Void,
        originTab: DashboardTab = .meetings,
        onAsk: @escaping () -> Void = {},
        onOpenDictations: @escaping () -> Void = {}
    ) {
        self.initialSection = initialSection
        self.loadSnapshot = loadSnapshot
        self.loadCuriosity = loadCuriosity
        self.onBack = onBack
        self.originTab = originTab
        self.onAsk = onAsk
        self.onOpenDictations = onOpenDictations
        _metric = State(initialValue: initialSection == .meetings ? .meetings : .words)
    }

    private var originLabel: String { InsightsPageLogic.originLabel(for: originTab) }

    private var actionRoot: [MuesliActionSection] {
        InsightsPageLogic.actionSections(
            range: range, metric: metric, snapshot: snapshot, originLabel: originLabel,
            firstDictation: snapshot?.firstDictation,
            refresh: { isRefreshing = true; loadGeneration += 1 },
            save: { saveImage() },
            copy: { copySummary() },
            ask: { onAsk() },
            openDictations: { onOpenDictations() },
            setRange: { newRange in selectRange(newRange) },
            setMetric: { newMetric in metric = newMetric }
        )
    }

    var body: some View {
        GeometryReader { proxy in
            let narrow = InsightsPageLogic.isNarrow(detailWidth: proxy.size.width)
            VStack(spacing: 0) {
                header(narrow: narrow)
                ScrollViewReader { scrollProxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: InsightsPageMetrics.sectionGap) {
                            if let snapshot {
                                content(snapshot, narrow: narrow)
                            } else if let errorMessage {
                                errorState(errorMessage)
                            } else {
                                loadingState(narrow: narrow)
                            }
                        }
                        .padding(.top, InsightsPageMetrics.contentTop)
                        .padding(.horizontal, narrow ? InsightsPageMetrics.contentInsetNarrow : InsightsPageMetrics.contentInset)
                        .padding(.bottom, InsightsPageMetrics.contentBottom)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .task(id: loadGeneration) {
                        await refresh()
                        guard initialScrollGate.consume(hasSnapshot: snapshot != nil) else { return }
                        if reduceMotion {
                            scrollProxy.scrollTo(initialSection, anchor: .top)
                        } else {
                            withAnimation(.easeInOut(duration: InsightsPageMetrics.scrollAnimation)) {
                                scrollProxy.scrollTo(initialSection, anchor: .top)
                            }
                        }
                    }
                }
                actionBar
            }
            .background(MuesliTheme.backgroundBase.ignoresSafeArea())
            .overlay(alignment: .bottomTrailing) {
                if panel.isOpen { panelOverlay }
            }
            .overlay {
                keyboardShortcuts
            }
            .muesliKeyMonitor(isActive: true) { command, _ in
                handleKey(command)
            }
        }
    }

    // MARK: - 6a. Header

    private func header(narrow: Bool) -> some View {
        MuesliPaneHeader(
            crumbs: [
                MuesliPaneCrumb(title: originLabel, symbol: InsightsPageLogic.originSymbol(for: originTab)),
                MuesliPaneCrumb(title: "Insights", symbol: .chartBar, isCurrentPage: true),
            ],
            canGoBack: true,
            canGoForward: false,
            onBack: onBack,
            onForward: {},
            accessory: {
                HStack(spacing: InsightsPageMetrics.headerGap) {
                    if !narrow { rangePicker }
                    refreshButton
                    saveButton
                }
            }
        )
    }

    private var rangePicker: some View {
        MuesliSegmentedControl(
            options: InsightsRange.allCases,
            selection: Binding(
                get: { range },
                set: { newValue in selectRange(newValue) }
            ),
            accessibilityLabel: "Time range",
            selectedKind: .tinted,
            title: { InsightsPageLogic.rangeLabel($0) }
        )
    }

    private func selectRange(_ newValue: InsightsRange) {
        guard newValue != range else { return }
        range = newValue
        if panel.isOpen { panel.close() }
        loadGeneration += 1
    }

    private var refreshButton: some View {
        Button {
            guard !isRefreshing else { return }
            isRefreshing = true
            loadGeneration += 1
        } label: {
            Group {
                if isRefreshing {
                    ProgressView().controlSize(MuesliTheme.controlSize(.small))
                } else {
                    MuesliIcon(.arrowClockwise, size: InsightsPageMetrics.refreshIconSize)
                }
            }
            .frame(width: InsightsPageMetrics.refreshButtonSize, height: InsightsPageMetrics.refreshButtonSize)
        }
        .buttonStyle(.muesli(.quiet))
        .foregroundStyle(MuesliTheme.textSecondary)
        .disabled(isRefreshing)
        .help(isRefreshing ? "Refreshing local insights" : "Refresh local insights")
        .accessibilityLabel(isRefreshing ? "Refreshing local insights" : "Refresh local insights")
    }

    private var saveButton: some View {
        Button {
            saveImage()
        } label: {
            HStack(spacing: InsightsPageMetrics.saveButtonGap) {
                MuesliIcon(.arrowLineDown, size: InsightsPageMetrics.refreshIconSize)
                Text("Save image")
                    .font(MuesliTheme.font(size: InsightsPageMetrics.saveButtonFontSize, weight: .semibold))
            }
            .padding(.horizontal, InsightsPageMetrics.saveButtonPadding)
            .frame(minHeight: InsightsPageMetrics.saveButtonHeight)
        }
        .buttonStyle(.muesli(.primary))
        .fixedSize()
        .disabled(snapshot == nil)
        .help("Save an image of your aggregate figures")
        .accessibilityLabel("Save image")
    }

    // MARK: - 6b. Content

    @ViewBuilder
    private func content(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        if let errorMessage {
            HStack(spacing: MuesliTheme.spacing8) {
                MuesliIcon(.warning, size: MuesliTheme.glyphSmall, weight: .state)
                Text("Couldn’t refresh: \(errorMessage) Showing the previous results.")
                    .font(MuesliTheme.caption())
                Spacer()
            }
            .foregroundStyle(MuesliTheme.warningText)
        }
        overview(data, narrow: narrow)
        periodStrip(data, narrow: narrow)
        chartRow(data, narrow: narrow)
        if let first = data.firstDictation {
            firstDictationNotice(first, now: data.generatedAt)
        }
        breakdownRow(data, narrow: narrow)
        if !InsightsPageLogic.isFirstDictation(data) {
            wordsCard(data)
            lifetimeStrip(data)
            curiosities(data)
        }
    }

    private func overview(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        HStack(alignment: .center, spacing: InsightsPageMetrics.overviewGap) {
            Text("Overview")
                .font(MuesliTheme.font(size: InsightsPageMetrics.overviewTitleSize, weight: .medium))
                .foregroundStyle(MuesliTheme.textPrimary)
            Text(InsightsPageLogic.dateRangeLabel(range: range, now: data.generatedAt, activity: data.dailyActivity, calendar: .current))
                .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
            Spacer()
            if narrow { rangePicker }
        }
        .frame(height: InsightsPageMetrics.overviewHeight)
        .accessibilityElement(children: .combine)
    }

    private func periodStrip(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        MuesliStatStrip(
            items: InsightsPageLogic.periodItems(data),
            size: narrow ? .compact : .regular,
            layout: .cells,
            accessibilityLabel: "Period totals"
        )
        .id(InsightsSection.pace)
    }

    private func chartRow(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        let chart = dailyActivityCard(data, narrow: narrow)
            .id(initialSection == .meetings ? InsightsSection.meetings : .words)
        let streaks = streaksCard(data, narrow: narrow)
            .id(InsightsSection.streak)
        return Group {
            if narrow {
                VStack(spacing: InsightsPageMetrics.cardGap) {
                    chart
                    streaks
                }
            } else {
                HStack(alignment: .top, spacing: InsightsPageMetrics.cardGap) {
                    chart
                    streaks
                }
            }
        }
    }

    private func dailyActivityCard(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        let points = InsightsPageLogic.chartPoints(snapshot: data, range: range, metric: metric)
        let footer = InsightsPageLogic.busiestFooter(points: points, firstDictation: data.firstDictation, now: data.generatedAt)
        let cardHeight = narrow ? MuesliChartMetrics.chartCardHeightNarrow : MuesliChartMetrics.chartCardHeight
        let padding = narrow ? InsightsPageMetrics.narrowCardPadding : InsightsPageMetrics.cardPadding
        return MuesliCard(style: .inset, inset: padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    Text("Daily activity")
                        .font(MuesliTheme.font(size: InsightsPageMetrics.panelTitleSize, weight: .semibold))
                        .foregroundStyle(MuesliTheme.textPrimary)
                    Spacer()
                    MuesliSegmentedControl(
                        options: InsightsMetric.allCases,
                        selection: $metric,
                        accessibilityLabel: "Activity metric",
                        selectedKind: .tinted,
                        size: .compact,
                        title: { $0.label }
                    )
                }
                Text(metric.subtitle)
                    .font(MuesliTheme.font(size: InsightsPageMetrics.subtitleSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textSecondary)
                    .padding(.top, InsightsPageMetrics.subtitleTop)
                MuesliBarChart(
                    points: points,
                    plotHeight: narrow ? MuesliChartMetrics.plotHeightNarrow : MuesliChartMetrics.plotHeight,
                    accessibilityLabel: metric == .words ? "Daily words dictated chart" : "Daily meetings recorded chart",
                    emptyMessage: metric == .words ? "No dictation words in this period yet." : "No meetings in this period yet.",
                    unitName: metric.unitName
                )
                .padding(.top, InsightsPageMetrics.chartTop)
                HStack(spacing: InsightsPageMetrics.footerGap) {
                    MuesliIcon(.chartBar, size: InsightsPageMetrics.footerGlyphSize)
                        .foregroundStyle(MuesliTheme.textSecondary)
                    Text(footer.label)
                        .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .medium))
                        .foregroundStyle(MuesliTheme.textSecondary)
                    if !footer.value.isEmpty {
                        Text(footer.value)
                            .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .semibold))
                            .foregroundStyle(MuesliTheme.textPrimary)
                            .contentTransition(.numericText())
                    }
                    Spacer()
                    Text(InsightsPageLogic.activeDaysCaption(active: data.activeDaysInRange, total: data.dailyActivity.count))
                        .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .medium))
                        .foregroundStyle(MuesliTheme.textSecondary)
                }
            }
            .frame(height: cardHeight - padding * 2, alignment: .topLeading)
        }
        .frame(height: cardHeight)
    }

    private func streaksCard(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        let days = InsightsPageLogic.heatmapDays(data)
        if narrow {
            return AnyView(
                MuesliCard(style: .inset, inset: InsightsPageMetrics.narrowCardPadding) {
                    HStack(alignment: .top, spacing: InsightsPageMetrics.narrowStreakGap) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Dictation streaks")
                                .font(MuesliTheme.font(size: InsightsPageMetrics.panelTitleSize, weight: .semibold))
                                .foregroundStyle(MuesliTheme.textPrimary)
                            Spacer(minLength: InsightsPageMetrics.streakTop)
                            streakValues(data)
                            Spacer(minLength: InsightsPageMetrics.streakTop)
                            MuesliCalendarHeatmapLegend()
                        }
                        Spacer(minLength: 0)
                        MuesliCalendarHeatmap(days: days, now: data.generatedAt, size: .compact, showsLegend: false)
                    }
                    .frame(height: InsightsPageMetrics.narrowStreakInnerHeight, alignment: .topLeading)
                }
                .frame(height: InsightsPageMetrics.streakCardHeightNarrow)
            )
        }
        return AnyView(
            MuesliCard(style: .inset, inset: InsightsPageMetrics.cardPadding) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Dictation streaks")
                        .font(MuesliTheme.font(size: InsightsPageMetrics.panelTitleSize, weight: .semibold))
                        .foregroundStyle(MuesliTheme.textPrimary)
                    Spacer(minLength: InsightsPageMetrics.streakTop)
                    streakValues(data)
                    Spacer(minLength: InsightsPageMetrics.streakBottom)
                    MuesliCalendarHeatmap(days: days, now: data.generatedAt, size: .regular, showsLegend: true)
                }
                .frame(height: InsightsPageMetrics.streakCardHeight - InsightsPageMetrics.cardPadding * 2, alignment: .topLeading)
            }
            .frame(width: InsightsPageMetrics.streakCardWidth, height: InsightsPageMetrics.streakCardHeight)
        )
    }

    private func streakValues(_ data: InsightsSnapshot) -> some View {
        HStack(spacing: InsightsPageMetrics.streakGap) {
            streakValue(InsightsPageLogic.dayCount(data.currentStreakDays), label: "Current streak")
            streakValue(InsightsPageLogic.dayCount(data.longestStreakDays), label: "All-time best")
        }
    }

    private func streakValue(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: InsightsPageMetrics.statGap) {
            Text(value)
                .font(MuesliTheme.font(size: InsightsPageMetrics.valueSize, weight: .medium))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(MuesliTheme.textPrimary)
            Text(label)
                .font(MuesliTheme.font(size: InsightsPageMetrics.statLabelSize, weight: .medium))
                .foregroundStyle(MuesliTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func firstDictationNotice(_ first: InsightsFirstDictation, now: Date) -> some View {
        let notice = InsightsPageLogic.firstDictationNotice(first, now: now)
        return MuesliNotice(
            style: .info,
            presentation: .panel,
            title: notice.title,
            message: notice.message,
            actionTitle: "Open Dictations",
            action: onOpenDictations
        )
    }

    private func breakdownRow(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        Group {
            if narrow {
                VStack(spacing: InsightsPageMetrics.cardGap) {
                    appBreakdownCard(data, narrow: true)
                    meetingTypeCard(data, narrow: true)
                }
            } else {
                HStack(alignment: .top, spacing: InsightsPageMetrics.cardGap) {
                    appBreakdownCard(data, narrow: false)
                    meetingTypeCard(data, narrow: false)
                }
            }
        }
    }

    private func appBreakdownCard(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        let rows = InsightsPageLogic.appRows(data)
        let padding = narrow ? InsightsPageMetrics.narrowCardPadding : InsightsPageMetrics.cardPadding
        return MuesliCard(style: .inset, inset: padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Dictations by app")
                        .font(MuesliTheme.font(size: InsightsPageMetrics.panelTitleSize, weight: .semibold))
                        .foregroundStyle(MuesliTheme.textPrimary)
                    Spacer()
                    if !rows.isEmpty, !InsightsPageLogic.isFirstDictation(data) {
                        Text(InsightsPageLogic.sessionCaption(data.selected.dictationSessions))
                            .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .medium))
                            .foregroundStyle(MuesliTheme.textSecondary)
                    }
                }
                .padding(.bottom, InsightsPageMetrics.breakdownHeaderBottom)
                if InsightsPageLogic.isFirstDictation(data), let first = data.firstDictation {
                    MuesliListRow(icon: .symbol("note.text"), title: first.destinationName,
                                  accessories: [.text("1 session · \(first.words.formatted()) words")],
                                  isSelected: false, onSelect: {}, onActivate: {})
                        .frame(minHeight: InsightsPageMetrics.breakdownRowMinHeight)
                } else if rows.isEmpty {
                    emptyBreakdown(title: "No dictations yet", message: "Dictate once to see your apps here.")
                } else {
                    VStack(spacing: 0) {
                        ForEach(rows) { row in
                            breakdownListRow(row, icon: appIcon(for: row), narrow: narrow)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity)
    }

    private func meetingTypeCard(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        let rows = InsightsPageLogic.meetingTypeRows(data)
        let padding = narrow ? InsightsPageMetrics.narrowCardPadding : InsightsPageMetrics.cardPadding
        return MuesliCard(style: .inset, inset: padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Meetings by type")
                        .font(MuesliTheme.font(size: InsightsPageMetrics.panelTitleSize, weight: .semibold))
                        .foregroundStyle(MuesliTheme.textPrimary)
                    Spacer()
                    if data.selected.meetings > 0 {
                        Text(data.selected.meetings == 1 ? "1 meeting" : "\(data.selected.meetings.formatted()) meetings")
                            .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .medium))
                            .foregroundStyle(MuesliTheme.textSecondary)
                    }
                }
                .padding(.bottom, InsightsPageMetrics.breakdownHeaderBottom)
                if rows.isEmpty {
                    HStack(alignment: .top, spacing: InsightsPageMetrics.breakdownHeaderGap) {
                        MuesliIcon(.users, size: MuesliTheme.glyphLarge)
                            .foregroundStyle(MuesliTheme.textSecondary)
                        VStack(alignment: .leading, spacing: InsightsPageMetrics.statGap) {
                            Text("No completed meetings")
                                .font(MuesliTheme.font(size: InsightsPageMetrics.emptyTitleSize, weight: .semibold))
                                .foregroundStyle(MuesliTheme.textPrimary)
                            Text("Finish a transcript to see meeting types and common words here.")
                                .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .medium))
                                .foregroundStyle(MuesliTheme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                } else {
                    VStack(spacing: 0) {
                        ForEach(rows) { row in
                            breakdownListRow(row, icon: meetingTypeIcon(for: row), narrow: narrow)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity)
    }

    private func breakdownListRow(_ row: InsightsBreakdownRow, icon iconName: String, narrow: Bool) -> some View {
        var accessories: [MuesliListAccessory] = [
            .meter(row.fraction, label: "\(row.name) meter, \(row.percentage)"),
            .stat(row.sessions.formatted()),
        ]
        if !narrow { accessories.append(.percent(row.percentage)) }
        return MuesliListRow(
            icon: .symbol(iconName),
            title: row.name,
            titleColumnWidth: narrow ? InsightsPageMetrics.rowLabelWidthNarrow : InsightsPageMetrics.rowLabelWidth,
            accessories: accessories,
            isSelected: false,
            accessibilityHint: "\(row.sessions) \(row.sessions == 1 ? "session" : "sessions"), \(row.percentage)",
            onSelect: {},
            onActivate: {}
        )
        .frame(minHeight: InsightsPageMetrics.breakdownRowMinHeight)
    }

    private func emptyBreakdown(title: String, message: String) -> some View {
        HStack(alignment: .top, spacing: InsightsPageMetrics.breakdownHeaderGap) {
            MuesliIcon(.microphone, size: MuesliTheme.glyphLarge)
                .foregroundStyle(MuesliTheme.textSecondary)
            VStack(alignment: .leading, spacing: InsightsPageMetrics.statGap) {
                Text(title)
                    .font(MuesliTheme.font(size: InsightsPageMetrics.emptyTitleSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                Text(message)
                    .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textSecondary)
            }
            Spacer(minLength: 0)
        }
    }

    private func appIcon(for row: InsightsBreakdownRow) -> String {
        if row.isFolded { return "square.grid.2x2" }
        let name = row.name.lowercased()
        if name.contains("notes") { return "note.text" }
        if name.contains("mail") { return "envelope" }
        if name.contains("slack") || name.contains("messages") || name.contains("chat") { return "message.fill" }
        if name.contains("safari") || name.contains("chrome") || name.contains("browser") { return "globe" }
        return "app.dashed"
    }

    private func meetingTypeIcon(for row: InsightsBreakdownRow) -> String {
        let name = row.name.lowercased()
        if row.name == "Unclassified" { return "square.grid.2x2" }
        if name.contains("standup") || name.contains("sync") { return "waveform" }
        if name.contains("design") || name.contains("review") { return "doc.text" }
        if name.contains("one") || name.contains("1:1") { return "person.2" }
        if name.contains("plan") { return "calendar" }
        return "square.grid.2x2"
    }

    private func wordsCard(_ data: InsightsSnapshot) -> some View {
        MuesliCard(style: .inset, inset: InsightsPageMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: InsightsPageMetrics.wordsRowGap) {
                Text("Most-used words")
                    .font(MuesliTheme.font(size: InsightsPageMetrics.panelTitleSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                wordChipRow(symbol: .microphone, label: "Dictations", words: data.dictationWords)
                wordChipRow(symbol: .users, label: "Meetings", words: data.meetingWords)
            }
        }
    }

    private func wordChipRow(symbol: AIIconName, label: String, words: [InsightsWordFrequency]) -> some View {
        HStack(alignment: .center, spacing: InsightsPageMetrics.sectionGap) {
            HStack(spacing: MuesliTheme.spacing8) {
                MuesliIcon(symbol, size: MuesliTheme.glyphSmall)
                    .foregroundStyle(MuesliTheme.textSecondary)
                Text(label)
                    .font(MuesliTheme.font(size: InsightsPageMetrics.wordsRowLabelSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textPrimary)
            }
            .frame(width: InsightsPageMetrics.rowLabelWidth, alignment: .leading)
            if words.isEmpty {
                Text("No words to show for this period yet.")
                    .font(MuesliTheme.font(size: InsightsPageMetrics.captionSize, weight: .medium))
                    .foregroundStyle(MuesliTheme.textSecondary)
            } else {
                InsightsChipFlowLayout(spacing: InsightsPageMetrics.chipGap) {
                    ForEach(Array(words.prefix(5))) { item in
                        HStack(spacing: InsightsPageMetrics.chipGap) {
                            Text(item.word)
                                .font(MuesliTheme.font(size: InsightsPageMetrics.chipFontSize, weight: .medium))
                                .foregroundStyle(MuesliTheme.textPrimary)
                            Text("\(item.count)")
                                .font(MuesliTheme.font(size: InsightsPageMetrics.chipCountSize, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(MuesliTheme.textSecondary)
                        }
                        .padding(.horizontal, InsightsPageMetrics.chipPaddingH)
                        .padding(.vertical, InsightsPageMetrics.chipPaddingV)
                        .background(MuesliTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: InsightsPageMetrics.chipCorner))
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(item.word), used \(item.count.formatted()) times")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func lifetimeStrip(_ data: InsightsSnapshot) -> some View {
        MuesliStatStrip(
            items: InsightsPageLogic.lifetimeItems(data),
            layout: .inline,
            title: "All time",
            titleSymbol: .clock,
            accessibilityLabel: "All time totals"
        )
    }

    private func curiosities(_ data: InsightsSnapshot) -> some View {
        InsightsCuriositiesView(isExpanded: $showsCuriosities) {
            try await loadCuriosity(data.range, data.generatedAt)
        }
        .id(data.generatedAt)
    }

    // MARK: - 6c. Loading and error

    private func loadingState(narrow: Bool) -> some View {
        VStack(alignment: .leading, spacing: InsightsPageMetrics.sectionGap) {
            InsightsLoadingStatus()
            VStack(alignment: .leading, spacing: InsightsPageMetrics.skeletonGap) {
                skeletonBlock(height: narrow ? MuesliStatStripMetrics.compactCellsHeight : MuesliStatStripMetrics.cellsHeight, showsBars: false)
                skeletonBlock(height: narrow ? MuesliChartMetrics.chartCardHeightNarrow : MuesliChartMetrics.chartCardHeight, showsBars: true)
                skeletonBlock(height: InsightsPageMetrics.skeletonRowHeight, showsBars: false)
            }
        }
    }

    private func skeletonBlock(height: CGFloat, showsBars: Bool) -> some View {
        RoundedRectangle(cornerRadius: InsightsPageMetrics.skeletonCorner)
            .fill(MuesliTheme.backgroundRaised)
            .frame(height: height)
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: InsightsPageMetrics.skeletonGap) {
                    RoundedRectangle(cornerRadius: InsightsPageMetrics.skeletonBlockRadius)
                        .fill(MuesliTheme.surfacePrimary)
                        .frame(width: InsightsPageMetrics.skeletonLabelWidth, height: InsightsPageMetrics.skeletonLineHeight)
                    RoundedRectangle(cornerRadius: InsightsPageMetrics.skeletonBlockRadius)
                        .fill(MuesliTheme.surfacePrimary)
                        .frame(width: InsightsPageMetrics.skeletonValueWidth, height: InsightsPageMetrics.skeletonBarHeight)
                    if showsBars {
                        HStack(alignment: .bottom, spacing: InsightsPageMetrics.chipGap) {
                            ForEach(0..<12, id: \.self) { index in
                                RoundedRectangle(cornerRadius: InsightsPageMetrics.skeletonBlockRadius)
                                    .fill(MuesliTheme.surfacePrimary)
                                    .frame(maxWidth: .infinity, minHeight: InsightsPageMetrics.skeletonLineHeight,
                                           maxHeight: InsightsPageMetrics.skeletonLineHeight * CGFloat((index % 5) + 2))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .bottom)
                    }
                }
                .padding(InsightsPageMetrics.skeletonPadding)
            }
            .modifier(InsightsShimmer(reduceMotion: reduceMotion))
            .accessibilityHidden(true)
    }

    private func errorState(_ message: String) -> some View {
        MuesliCard(style: .inset, inset: InsightsPageMetrics.cardPadding) {
            VStack(spacing: InsightsPageMetrics.errorGap) {
                MuesliIcon(.waveform, size: MuesliTheme.glyphDisplay, weight: .display, badge: .warning)
                    .foregroundStyle(MuesliTheme.accentText)
                Text("Insights could not be calculated")
                    .font(MuesliTheme.font(size: InsightsPageMetrics.errorTitleSize, weight: .semibold))
                    .foregroundStyle(MuesliTheme.textPrimary)
                Text(message)
                    .font(MuesliTheme.callout())
                    .foregroundStyle(MuesliTheme.textSecondary)
                Button("Try Again") { loadGeneration += 1 }
                    .buttonStyle(.muesli(.secondary))
            }
            .frame(maxWidth: .infinity, minHeight: InsightsPageMetrics.errorHeight)
        }
    }

    // MARK: - 6d. Action bar and panel

    private var actionBar: some View {
        MuesliActionBar(
            title: "Insights",
            detail: "All stats stay on this Mac.",
            detailSymbol: .lockSimple,
            toast: toast,
            secondaryLabel: "Copy summary",
            secondaryShortcut: InsightsShortcuts.copySummary,
            onSecondary: { copySummary() },
            onAsk: onAsk,
            onActions: { togglePanel() }
        )
    }

    private var panelOverlay: some View {
        let root = actionRoot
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
                placeholder: "Search insights actions…",
                queryLabel: "Search insights actions",
                onBack: { panel.back() },
                onRun: runPanelAction
            )
            .padding(.trailing, MuesliTheme.spacing8)
            .padding(.bottom, MuesliTheme.spacing6)
        }
    }

    private var keyboardShortcuts: some View {
        ZStack {
            Button("") { copySummary() }
                .keyboardShortcut("c", modifiers: .command)
            Button("") { onAsk() }
                .keyboardShortcut("j", modifiers: .command)
            Button("") { togglePanel() }
                .keyboardShortcut("k", modifiers: .command)
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
    }

    private func togglePanel() {
        if panel.isOpen {
            panel.close()
        } else {
            panel.open()
        }
    }

    private func runPanelAction(_ action: MuesliAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    private func handleKey(_ command: MuesliListCommand) -> Bool {
        let root = actionRoot
        if panel.isOpen {
            switch command {
            case .moveUp:
                panel.move(by: -1, root: root)
                return true
            case .moveDown:
                panel.move(by: 1, root: root)
                return true
            case .activate:
                let current = panel.selectedID(root: root)
                if let action = MuesliActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
                    runPanelAction(action)
                }
                return true
            case .escape:
                panel.back()
                return true
            case .itemMenu:
                return false
            case .shortcut(let shortcut):
                if shortcut == InsightsShortcuts.actions {
                    panel.close()
                    return true
                }
                guard let action = MuesliActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
                runPanelAction(action)
                return true
            }
        }
        switch command {
        case .escape:
            onBack()
            return true
        case .shortcut(let shortcut):
            if shortcut == InsightsShortcuts.actions {
                togglePanel()
                return true
            }
            if shortcut == InsightsShortcuts.ask {
                onAsk()
                return true
            }
            if shortcut == InsightsShortcuts.copySummary {
                copySummary()
                return true
            }
            return false
        default:
            return false
        }
    }

    // MARK: - 6e. Actions

    private func copySummary() {
        guard let snapshot else { return }
        let label = InsightsPageLogic.rangeLabel(range)
        let text = InsightsPageLogic.summaryText(snapshot: snapshot, rangeLabel: label, now: snapshot.generatedAt)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        showToast("Copied summary")
    }

    private func saveImage() {
        guard let snapshot else { return }
        let label = InsightsPageLogic.rangeLabel(range)
        guard let image = InsightsShareRenderer.render(snapshot: snapshot, rangeLabel: label),
              let png = InsightsShareRenderer.pngData(for: image) else {
            showToast("The image couldn’t be saved")
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "\(AppIdentity.displayName) activity – \(label).png"
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            Task { @MainActor in
                let result = await Task.detached(priority: .utility) {
                    InsightsShareFileWriter.write(png, to: url)
                }.value
                switch result {
                case .saved:
                    showToast("Saved image")
                case .failed:
                    showToast("The image couldn’t be saved")
                }
            }
        }
    }

    private func showToast(_ message: String) {
        toastGeneration += 1
        let generation = toastGeneration
        withAnimation(MuesliMotion.animation(.easeOut(duration: MuesliChartMotion.tooltipFadeIn), reduceMotion: reduceMotion)) {
            toast = message
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: InsightsPageMetrics.toastSeconds * 1_000_000_000)
            guard generation == toastGeneration else { return }
            withAnimation(MuesliMotion.animation(.easeOut(duration: MuesliChartMotion.tooltipFadeOut), reduceMotion: reduceMotion)) {
                toast = nil
            }
        }
    }

    // MARK: - 6f. Loading

    private func refresh() async {
        let generation = loadGeneration
        isRefreshing = true
        defer { if loadGeneration == generation { isRefreshing = false } }
        if snapshotRange != range { snapshot = nil }
        errorMessage = nil
        let requestedRange = range
        do {
            let result = try await loadSnapshot(requestedRange)
            try Task.checkCancellation()
            guard loadGeneration == generation else { return }
            snapshot = result
            snapshotRange = requestedRange
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled, loadGeneration == generation else { return }
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - 7. Insights SHIMMER
/// The skeleton's diagonal shimmer sweep. Reduce Motion keeps the skeleton still.
private struct InsightsShimmer: ViewModifier {
    let reduceMotion: Bool
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content.overlay {
            if !reduceMotion {
                GeometryReader { proxy in
                    let width = proxy.size.width
                    LinearGradient(colors: [.clear, MuesliTheme.textPrimary.opacity(InsightsPageMetrics.shimmerOpacity), .clear],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                        .frame(width: width / 3)
                        .offset(x: phase * width * 1.4)
                }
                .allowsHitTesting(false)
                .onAppear {
                    phase = -1
                    withAnimation(MuesliChartMotion.shimmerAnimation(reduceMotion: false)) {
                        phase = 1
                    }
                }
            }
        }
    }
}

// MARK: - 8. Insights LOADING COPY
enum InsightsLoadingCopy {
    static let messages = [
        "Calculating your private activity history",
        "Insights are computed on this Mac and never uploaded",
        "Your transcripts and statistics stay under your control",
        "Hybrid AI works best when you choose what stays local",
    ]
}

// MARK: - 9. Insights LOADING STATUS
private struct InsightsLoadingStatus: View {
    @State private var messageIndex = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        MuesliCard(style: .raised, inset: rem(16)) {
            HStack(spacing: rem(16)) {
                ProgressView()
                    .controlSize(MuesliTheme.controlSize(.small))
                    .tint(MuesliTheme.accent)
                VStack(alignment: .leading, spacing: rem(4)) {
                    Text("Building your Insights")
                        .font(MuesliTheme.font(size: 14, weight: .semibold))
                        .foregroundStyle(MuesliTheme.textPrimary)
                    ZStack(alignment: .leading) {
                        Text(InsightsLoadingCopy.messages[messageIndex])
                            .id(messageIndex)
                            .transition(.opacity)
                    }
                    .font(MuesliTheme.font(size: 12, weight: .medium))
                    .foregroundStyle(MuesliTheme.textSecondary)
                }
                Spacer()
                MuesliIcon(.shieldCheck, size: MuesliTheme.glyphLarge, weight: .state)
                    .foregroundStyle(MuesliTheme.accentText)
            }
            .padding(.horizontal, rem(4))
        }
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 2_200_000_000)
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: InsightsPageMetrics.scrollAnimation)) {
                    messageIndex = (messageIndex + 1) % InsightsLoadingCopy.messages.count
                }
            }
        }
    }
}

// MARK: - 10. Insights INITIAL SCROLL GATE
struct InsightsInitialScrollGate {
    private(set) var hasScrolled = false

    mutating func consume(hasSnapshot: Bool) -> Bool {
        guard hasSnapshot, !hasScrolled else { return false }
        hasScrolled = true
        return true
    }
}

// MARK: - 11. WORD CHIP FLOW LAYOUT
/// Wraps word chips onto as many rows as the width needs, keeping each row as tall as its
/// tallest chip.
private struct InsightsChipFlowLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        layout(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(proposal: ProposedViewSize(width: bounds.width, height: proposal.height), subviews: subviews)
        for (index, point) in result.points.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y), anchor: .topLeading, proposal: .unspecified)
        }
    }

    func layout(sizes: [CGSize], width: CGFloat) -> (size: CGSize, points: [CGPoint]) {
        var points: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for size in sizes {
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            points.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return (CGSize(width: width, height: y + rowHeight), points)
    }

    private func layout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, points: [CGPoint]) {
        layout(sizes: subviews.map { $0.sizeThatFits(.unspecified) },
               width: proposal.width ?? InsightsPageMetrics.chipFlowDefaultWidth)
    }
}

// MARK: - 12. Insights CURIOSITY MODEL
/// Caches even an empty result for this snapshot, and rejects cancelled completions.
@MainActor
final class InsightsCuriosityModel: ObservableObject {
    @Published private(set) var value: Double?
    @Published private(set) var isLoaded = false
    @Published private(set) var errorMessage: String?

    func load(isExpanded: Bool, using loader: () async throws -> Double?) async {
        guard isExpanded, !isLoaded else { return }
        do {
            try Task.checkCancellation()
            errorMessage = nil
            let result = try await loader()
            try Task.checkCancellation()
            value = result
            isLoaded = true
        } catch is CancellationError {
            // Closing or replacing the snapshot cancels the query without caching a result.
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = "Couldn't load this curiosity. Try again."
        }
    }
}

// MARK: - 13. Insights CURIOSITIES VIEW
private struct InsightsCuriositiesView: View {
    @Binding var isExpanded: Bool
    let load: () async throws -> Double?
    @StateObject private var model = InsightsCuriosityModel()
    @State private var retryGeneration = 0

    private struct Request: Equatable {
        let isExpanded: Bool
        let retryGeneration: Int
    }

    var body: some View {
        MuesliCard(style: .inset, inset: MuesliTheme.spacing16) {
            DisclosureGroup(isExpanded: $isExpanded) {
                VStack(alignment: .leading, spacing: InsightsPageMetrics.footerGap) {
                    HStack(alignment: .firstTextBaseline, spacing: InsightsPageMetrics.overviewGap) {
                        if let value = model.value {
                            Text(value.formatted(.number.precision(.fractionLength(0...1))))
                                .font(MuesliTheme.title2())
                                .foregroundStyle(MuesliTheme.accentText)
                        }
                        Text("English words before a language switch")
                            .font(MuesliTheme.headline())
                            .foregroundStyle(MuesliTheme.textPrimary)
                    }
                    if let error = model.errorMessage {
                        Text(error)
                            .font(MuesliTheme.callout())
                            .foregroundStyle(MuesliTheme.textSecondary)
                        Button("Try Again") { retryGeneration += 1 }
                            .buttonStyle(.muesli(.secondary))
                    } else if !model.isLoaded {
                        ProgressView("Loading curiosity…")
                            .controlSize(MuesliTheme.controlSize(.small))
                    } else if model.value == nil {
                        Text("No eligible language switches recorded yet.")
                            .font(MuesliTheme.callout())
                            .foregroundStyle(MuesliTheme.textSecondary)
                    }
                    Text("Just for fun: the median English stretch in Bodhan Flex Mixed dictations during this period. Estimated on this Mac from the original transcript; Romanized switches may be missed.")
                        .font(MuesliTheme.caption())
                        .foregroundStyle(MuesliTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, InsightsPageMetrics.breakdownHeaderBottom)
            } label: {
                HStack(spacing: InsightsPageMetrics.footerGap) {
                    Text("Curiosities")
                        .font(MuesliTheme.font(size: InsightsPageMetrics.wordsRowLabelSize, weight: .semibold))
                        .foregroundStyle(MuesliTheme.textPrimary)
                }
            }
            .tint(MuesliTheme.textSecondary)
        }
        .task(id: Request(isExpanded: isExpanded, retryGeneration: retryGeneration)) {
            await model.load(isExpanded: isExpanded, using: load)
        }
    }
}
