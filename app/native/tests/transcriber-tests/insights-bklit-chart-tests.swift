// ───────────────────────────────────────────────────────────────
// MODULE: Insights Bklit Chart Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
@testable import TranscriberCore
@testable import TranscriberApp
import Testing

@Suite("Insights bklit charts")
struct InsightsBklitChartTests {
    // MARK: - Fixtures

    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private static var now: Date {
        utc.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12))!
    }

    private static let barValues = [435, 180, 0, 620, 930, 710, 380, 565, 0, 0, 805, 1040, 480, 630, 395, 145, 0, 745, 925, 1320, 840, 500, 0, 0, 650, 1030, 720, 950, 485, 275]

    private static func dailyActivity(values: [Int] = barValues) -> [InsightsDailyActivity] {
        let start = utc.date(from: DateComponents(year: 2026, month: 11, day: 20))!
        return values.enumerated().map { index, value in
            let date = utc.date(byAdding: .day, value: index, to: start)!
            return InsightsDailyActivity(date: date, words: value, meetings: 0, meetingWords: 0)
        }
    }

    private static func meetingActivity() -> [InsightsDailyActivity] {
        let start = utc.date(from: DateComponents(year: 2026, month: 11, day: 20))!
        let meetings = [0, 1, 0, 2, 0, 3, 0, 0, 1, 0, 0, 2, 0, 0, 0, 4, 0, 0, 1, 0, 0, 0, 2, 0, 0, 1, 0, 0, 0, 1]
        return meetings.enumerated().map { index, value in
            let date = utc.date(byAdding: .day, value: index, to: start)!
            return InsightsDailyActivity(date: date, words: 0, meetings: value, meetingWords: 0)
        }
    }

    private static func meetingsSnapshot() -> InsightsSnapshot {
        let base = wideSnapshot()
        return InsightsSnapshot(
            range: base.range, generatedAt: base.generatedAt, lifetime: base.lifetime, selected: base.selected,
            dailyActivity: meetingActivity(), currentStreakDays: base.currentStreakDays, longestStreakDays: base.longestStreakDays,
            activeDaysInRange: base.activeDaysInRange, dictationWords: base.dictationWords, meetingWords: base.meetingWords,
            modelUsage: base.modelUsage, appUsage: base.appUsage, meetingTypeUsage: base.meetingTypeUsage,
            firstDictation: base.firstDictation, cotypist: base.cotypist)
    }

    private static func wideSnapshot() -> InsightsSnapshot {
        let selected = InsightsTotals(dictationWords: 15755, dictationSessions: 184, meetingWords: 48360,
                                      meetings: 24, averageWPM: 138, meetingDurationSeconds: 45600)
        let lifetime = InsightsTotals(dictationWords: 58412, dictationSessions: 642, meetingWords: 174620,
                                      meetings: 86, averageWPM: 131, meetingDurationSeconds: 200000)
        return InsightsSnapshot(
            range: .thirtyDays,
            generatedAt: now,
            lifetime: lifetime,
            selected: selected,
            dailyActivity: dailyActivity(),
            currentStreakDays: 6,
            longestStreakDays: 12,
            activeDaysInRange: 24,
            dictationWords: [
                InsightsWordFrequency(word: "review", count: 42), InsightsWordFrequency(word: "launch", count: 36),
                InsightsWordFrequency(word: "Quillet", count: 28), InsightsWordFrequency(word: "brief", count: 24),
                InsightsWordFrequency(word: "notes", count: 21),
            ],
            meetingWords: [
                InsightsWordFrequency(word: "design", count: 96), InsightsWordFrequency(word: "release", count: 83),
                InsightsWordFrequency(word: "testing", count: 67), InsightsWordFrequency(word: "Halvik", count: 48),
                InsightsWordFrequency(word: "roadmap", count: 39),
            ],
            appUsage: [
                InsightsUsage(id: "bundle:com.apple.Notes", name: "Notes", sessions: 74, words: 10738),
                InsightsUsage(id: "bundle:com.apple.mail", name: "Mail", sessions: 46, words: 5000),
                InsightsUsage(id: "bundle:com.tinyspeck.slackmacgap", name: "Slack", sessions: 32, words: 3100),
                InsightsUsage(id: "bundle:com.apple.Safari", name: "Safari", sessions: 21, words: 2100),
                InsightsUsage(id: "bundle:com.apple.iCal", name: "Calendar", sessions: 7, words: 700),
                InsightsUsage(id: "bundle:com.apple.MobileSMS", name: "Messages", sessions: 4, words: 400),
            ],
            meetingTypeUsage: [
                InsightsUsage(id: "type:standup", name: "Standup", sessions: 9, words: 5000),
                InsightsUsage(id: "type:design review", name: "Design review", sessions: 6, words: 4000),
                InsightsUsage(id: "type:one-on-one", name: "One-on-one", sessions: 4, words: 2500),
                InsightsUsage(id: "type:planning", name: "Planning", sessions: 3, words: 1800),
                InsightsUsage(id: "type:workshop", name: "Workshop", sessions: 2, words: 1100),
            ]
        )
    }

    private static func firstDictationSnapshot() -> InsightsSnapshot {
        var values = [Int](repeating: 0, count: 30)
        values[29] = 24
        let totals = InsightsTotals(dictationWords: 24, dictationSessions: 1, meetingWords: 0,
                                    meetings: 0, averageWPM: 96, meetingDurationSeconds: 0)
        let first = InsightsFirstDictation(destinationName: "Notes",
                                           day: utc.startOfDay(for: now), words: 24)
        return InsightsSnapshot(
            range: .thirtyDays,
            generatedAt: now,
            lifetime: totals,
            selected: totals,
            dailyActivity: dailyActivity(values: values),
            currentStreakDays: 1,
            longestStreakDays: 1,
            activeDaysInRange: 1,
            dictationWords: [InsightsWordFrequency(word: "today", count: 1)],
            meetingWords: [],
            appUsage: [InsightsUsage(id: "bundle:com.apple.Notes", name: "Notes", sessions: 1, words: 24)],
            meetingTypeUsage: [],
            firstDictation: first
        )
    }

    private static func source(_ relative: String) throws -> String {
        let app = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: app.appendingPathComponent("native/sources/native-app/\(relative)"), encoding: .utf8)
    }

    // MARK: - 1. Header

    @MainActor
    @Test("header names the origin list then Insights and Back returns to the origin")
    func headerShowsOriginAndReturns() throws {
        #expect(InsightsPageLogic.originLabel(for: .meetings) == "Meetings")
        #expect(InsightsPageLogic.originLabel(for: .dictations) == "Dictations")
        #expect(InsightsPageLogic.originSymbol(for: .meetings) == .users)
        #expect(InsightsPageLogic.originSymbol(for: .dictations) == .waveform)
        let view = try Self.source("insights-view.swift")
        #expect(view.contains("TranscriberPaneHeader("))
        #expect(view.contains("TranscriberPaneCrumb(title: originLabel"))
        #expect(view.contains("TranscriberPaneCrumb(title: \"Insights\""))
        #expect(view.contains("onBack: onBack"))
        #expect(!view.contains("Back to Meetings"))
        #expect(!view.contains("Back to Dictations"))
        #expect(!view.contains("Private and on-device"))

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("insights-chart-return-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = DictationStore(databaseURL: directory.appendingPathComponent("test.db"))
        try store.migrateIfNeeded()
        let controller = TranscriberController(
            runtime: RuntimePaths(repoRoot: directory, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore(supportDirectory: directory))
        controller.appState.selectedTab = .dictations
        controller.openInsights(section: .words)
        #expect(controller.appState.insightsReturnTab == .dictations)
        #expect(InsightsPageLogic.originLabel(for: controller.appState.insightsReturnTab) == "Dictations")
        controller.closeInsights()
        #expect(controller.appState.selectedTab == .dictations)
    }

    // MARK: - 2. Period controls

    @Test("period controls offer the four ranges, default to 30 days and keep refresh and Save image")
    func periodControls() throws {
        #expect(InsightsPageLogic.rangeLabels.map(\.label) == ["30 days", "90 days", "12 months", "All time"])
        #expect(InsightsPageLogic.rangeLabels.map(\.range) == [.thirtyDays, .ninetyDays, .twelveMonths, .allTime])
        #expect(InsightsPageLogic.rangeLabel(.thirtyDays) == "30 days")
        let view = try Self.source("insights-view.swift")
        #expect(view.contains("@State private var range: InsightsRange = .thirtyDays"))
        #expect(view.contains("accessibilityLabel: \"Time range\""))
        #expect(view.contains("Refreshing local insights"))
        #expect(view.contains("Refresh local insights"))
        #expect(view.contains("Save image"))
        #expect(view.contains("buttonStyle(.transcriber(.primary))"))
        let sections = InsightsPageLogic.actionSections(
            range: .thirtyDays, metric: .words, snapshot: Self.wideSnapshot(),
            firstDictation: nil, refresh: {}, save: {}, copy: {}, ask: {}, openDictations: {},
            setRange: { _ in }, setMetric: { _ in })
        let period = try #require(sections.first { $0.id == "period" })
        #expect(period.actions.map(\.title) == ["30 days", "90 days", "12 months", "All time"])
        #expect(period.actions.first?.isChosen == true)
        #expect(sections.flatMap(\.actions).contains { $0.title == "Save image" })
        #expect(sections.flatMap(\.actions).contains { $0.title == "Refresh insights" })
    }

    // MARK: - 3. Period totals

    @Test("period totals show the date range and four agreed figures")
    func periodTotals() {
        let snapshot = Self.wideSnapshot()
        let calendar = Self.utc
        let label = InsightsPageLogic.dateRangeLabel(range: .thirtyDays, now: Self.now,
                                                     activity: snapshot.dailyActivity, calendar: calendar)
        #expect(label == "20 Nov – 19 Dec 2026")
        let ninety = InsightsPageLogic.dateRangeLabel(range: .ninetyDays, now: Self.now,
                                                      activity: snapshot.dailyActivity, calendar: calendar)
        #expect(ninety == "21 Sep – 19 Dec 2026")
        #expect(ninety != label)

        let items = InsightsPageLogic.periodItems(snapshot)
        #expect(items.map(\.label) == ["Words dictated", "Words transcribed", "Meetings", "Dictation pace"])
        #expect(items.map(\.value) == [15755.formatted(), 48360.formatted(), 24.formatted(), 138.formatted()])
        #expect(items.map(\.caption) == ["184 sessions", "In meetings", "12h 40m recorded", "Words per minute"])

        let lifetime = InsightsPageLogic.lifetimeItems(snapshot)
        #expect(lifetime.map(\.value) == [58412.formatted(), 174620.formatted(), 86.formatted(), "131 WPM"])
        #expect(lifetime.map(\.caption) == ["words dictated", "words transcribed", "meetings", "dictation pace"])
        #expect(InsightsPageLogic.durationCaption(0) == "0 min recorded")
        #expect(InsightsPageLogic.sessionCaption(1) == "1 session")
    }

    // MARK: - 4. Daily bars

    @Test("daily bars stagger to reveal and carry the board ticks, domain, footer and hover dimming")
    func dailyBarsStaggerToReveal() {
        let snapshot = Self.wideSnapshot()
        let calendar = Self.utc
        let points = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .thirtyDays, metric: .words, calendar: calendar)
        #expect(points.count == 30)
        let domain = TranscriberBarChartLogic.domain(for: points.map(\.value))
        #expect(domain.ticks == [0, 500, 1000, 1500])
        #expect(domain.maximum == 1500)
        let peak = TranscriberBarChartLogic.peakIndex(values: points.map(\.value))
        #expect(peak == 19)
        #expect(points[19].value == 1320)
        #expect(TranscriberDateFormatting.shortDate(points[19].date, calendar: calendar) == "9 Dec")

        let dates = points.map(\.date)
        let ticks = TranscriberBarChartLogic.xTickIndices(dates: dates, calendar: calendar)
        #expect(ticks == [0, 5, 11, 16, 21, 26, 29])
        #expect(ticks.compactMap { points[$0].tickLabel } == ["20 Nov", "25 Nov", "1 Dec", "6 Dec", "11 Dec", "16 Dec", "19 Dec"])

        #expect(TranscriberChartMotion.barDelay(index: 0, count: 30) == 0)
        let lastEnd = TranscriberChartMotion.reveal + TranscriberChartMotion.barDelay(index: 29, count: 30)
        #expect(abs(lastEnd - 1.2) < 0.0001)
        #expect(TranscriberChartMotion.barDelay(index: 10, count: 30) > TranscriberChartMotion.barDelay(index: 5, count: 30))
        #expect(TranscriberChartMotion.reveal == 1.1)
        #expect(TranscriberChartMotion.curveX1 == 0.85 && TranscriberChartMotion.curveX2 == 0.15)

        #expect(TranscriberBarChartLogic.hoverIndex(x: 1, width: 300, count: 30) == 0)
        #expect(TranscriberBarChartLogic.hoverIndex(x: 299, width: 300, count: 30) == 29)
        #expect(TranscriberBarChartLogic.hoverIndex(x: -1, width: 300, count: 30) == nil)
        #expect(TranscriberBarChartLogic.barOpacity(index: 3, activeIndex: 19) == 0.3)
        #expect(TranscriberBarChartLogic.barOpacity(index: 19, activeIndex: 19) == 1)

        let footer = InsightsPageLogic.busiestFooter(points: points, firstDictation: nil, now: Self.now,
                                                     calendar: calendar, unitName: InsightsMetric.words.unitName)
        #expect(footer.label == "Busiest day")
        #expect(footer.value == "9 Dec · \(1320.formatted()) words")
        #expect(InsightsPageLogic.activeDaysCaption(active: 24, total: 30) == "24 of 30 days active")

        let weekly = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .twelveMonths, metric: .words, calendar: calendar)
        let monthly = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .allTime, metric: .words, calendar: calendar)
        #expect(weekly.count < 30)
        #expect(monthly.count == 2)
        #expect(InsightsPageLogic.chartAggregation(for: .ninetyDays) == .daily)
        #expect(InsightsPageLogic.chartAggregation(for: .twelveMonths) == .weekly)
        #expect(InsightsPageLogic.chartAggregation(for: .allTime) == .monthly)
        let meetings = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .thirtyDays, metric: .meetings, calendar: calendar)
        #expect(meetings.allSatisfy { $0.value == 0 })
        #expect(TranscriberBarChartLogic.domain(for: [24]).ticks == [0, 10, 20, 30])

        let meetingPoints = InsightsPageLogic.chartPoints(snapshot: Self.meetingsSnapshot(), range: .thirtyDays,
                                                          metric: .meetings, calendar: calendar)
        let meetingFooter = InsightsPageLogic.busiestFooter(points: meetingPoints, firstDictation: nil, now: Self.now,
                                                            calendar: calendar, unitName: InsightsMetric.meetings.unitName)
        #expect(meetingFooter.label == "Busiest day")
        #expect(meetingFooter.value == "5 Dec · 4 meetings")
        #expect(!meetingFooter.value.contains("words"))
        let view = try? Self.source("insights-view.swift")
        #expect(view?.contains("unitName: metric.unitName") == true)
    }

    // MARK: - 5. Heatmap

    @Test("heatmap sweeps and shows focus count with levels, legend and streaks")
    func heatmapSweepsAndShowsFocusCount() {
        let snapshot = Self.wideSnapshot()
        let calendar = Self.utc
        let days = InsightsPageLogic.heatmapDays(snapshot)
        #expect(days.count == 30)
        let state = TranscriberCalendarHeatmapLogic.pages(from: days, now: Self.now, calendar: calendar)
        #expect(state.pages.count == 1)
        let weeks = TranscriberCalendarHeatmapLogic.weeks(from: days, calendar: calendar)
        #expect(weeks.count == 5)
        #expect(weeks.allSatisfy { $0.count == 7 })
        #expect(TranscriberCalendarHeatmapLogic.weekdayLabels == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])

        #expect(TranscriberCalendarHeatmapLogic.levelIndex(value: 0) == 0)
        #expect(TranscriberCalendarHeatmapLogic.levelIndex(value: 500) == 2)
        #expect(TranscriberCalendarHeatmapLogic.levelIndex(value: 800) == 3)
        #expect(TranscriberCalendarHeatmapLogic.levelIndex(value: 24) == 1)
        #expect(TranscriberCalendarHeatmapLogic.levelIndex(value: 1320) == 4)
        #expect(TranscriberCalendarHeatmapLogic.levelIndex(value: 20) == 1)
        #expect(TranscriberCalendarHeatmapLogic.color(level: 0) == TranscriberTheme.chartSequential1)
        #expect(TranscriberCalendarHeatmapLogic.color(level: 4) == TranscriberTheme.chartSequential5)
        #expect(TranscriberCalendarHeatmapLogic.ink(level: 0) == TranscriberTheme.textTertiary)
        #expect(TranscriberCalendarHeatmapLogic.ink(level: 4) == TranscriberTheme.backgroundBase)

        #expect(TranscriberChartMotion.cellDelay(column: 0, columns: 7) == 0)
        let lastColumn = TranscriberChartMotion.cellDelay(column: 6, columns: 7) + TranscriberChartMotion.cellSettle
        #expect(abs(lastColumn - 1.1) < 0.0001)
        #expect(TranscriberChartMotion.cellDelay(column: 3, columns: 7) > 0)

        let peakDay = days[19]
        #expect(TranscriberCalendarHeatmapLogic.tooltipText(for: peakDay, calendar: calendar) == "9 Dec · \(1320.formatted()) words")
        #expect(TranscriberCalendarHeatmapLogic.accessibilityValue(for: peakDay, calendar: calendar).contains("\(1320.formatted()) words"))
        #expect(TranscriberCalendarHeatmapLogic.valueText(1) == "1 word")
        #expect(TranscriberCalendarHeatmapLogic.tooltipText(for: peakDay, calendar: calendar,
                                                       unitName: "meetings", singularUnitName: "meeting") == "9 Dec · \(1320.formatted()) meetings")
        #expect(TranscriberCalendarHeatmapLogic.valueText(1, unitName: "meetings", singularUnitName: "meeting") == "1 meeting")
        #expect(TranscriberDateFormatting.columnIndex(for: peakDay.date, calendar: calendar) == 2)
        let heatmapSource = try? Self.source("design-system/organisms/calendar-heatmap.swift")
        #expect(heatmapSource?.contains("var accessibilityLabel: String = \"Dictation calendar\"") == true)
        #expect(heatmapSource?.contains("var unitName: String = \"words\"") == true)
        #expect(heatmapSource?.contains("var singularUnitName: String = \"word\"") == true)
        #expect(heatmapSource?.contains("TranscriberDateFormatting.shortDate") == true)
        #expect(heatmapSource?.contains("levelIndex(value: Int, maximum: Int)") == false)

        #expect(snapshot.currentStreakDays == 6)
        #expect(snapshot.longestStreakDays == 12)
        let computed = TranscriberCalendarHeatmapLogic.streaks(days: days, now: Self.now, calendar: calendar)
        #expect(computed.current == 6)
        #expect(computed.longest == 6)
        #expect(InsightsPageLogic.dayCount(snapshot.currentStreakDays) == "6 days")
        #expect(InsightsPageLogic.dayCount(snapshot.longestStreakDays) == "12 days")

        var longDays: [TranscriberCalendarHeatmapDay] = []
        let longStart = calendar.date(from: DateComponents(year: 2025, month: 12, day: 20))!
        for offset in 0..<365 {
            let date = calendar.date(byAdding: .day, value: offset, to: longStart)!
            longDays.append(TranscriberCalendarHeatmapDay(date: date, value: offset % 22 == 0 ? 40 : 0))
        }
        let paged = TranscriberCalendarHeatmapLogic.pages(from: longDays, now: Self.now, calendar: calendar)
        #expect(paged.pages.count >= 12)
        #expect(paged.pages.reduce(0) { $0 + $1.days.count } == longDays.count)
        #expect(calendar.isDate(paged.pages[paged.defaultIndex].days[0].date, equalTo: Self.now, toGranularity: .month))

        let source = try? Self.source("design-system/organisms/calendar-heatmap.swift")
        #expect(source?.contains("accessibilityReduceMotion") == true)
    }

    // MARK: - 6. Reduced motion

    @Test("reduced motion snaps bars and heatmap cells and skips every spring and morph")
    func reducedMotionSnapsBarsAndSkipsSprings() throws {
        #expect(TranscriberChartMotion.barAnimation(index: 3, count: 30, reduceMotion: true) == nil)
        #expect(TranscriberChartMotion.revealAnimation(reduceMotion: true) == nil)
        #expect(TranscriberChartMotion.morphAnimation(reduceMotion: true) == nil)
        #expect(TranscriberChartMotion.crosshairAnimation(reduceMotion: true) == nil)
        #expect(TranscriberChartMotion.cellAnimation(column: 4, columns: 7, reduceMotion: true) == nil)
        #expect(TranscriberChartMotion.shimmerAnimation(reduceMotion: true) == nil)
        #expect(TranscriberChartMotion.barAnimation(index: 3, count: 30, reduceMotion: false) != nil)
        #expect(TranscriberChartMotion.crosshairAnimation(reduceMotion: false) != nil)
        #expect(TranscriberChartMotion.tooltipAnimation(reduceMotion: true) != nil)
        #expect(TranscriberChartMotion.crosshairStiffness == 300)
        #expect(TranscriberChartMotion.crosshairDamping == 30)
        #expect(TranscriberChartMotion.tooltipDamping == 20)
        #expect(TranscriberChartMotion.tooltipFadeOutDelay == 0.12)
        #expect(TranscriberChartMotion.morph == 0.5)

        let chart = try Self.source("design-system/organisms/bar-chart.swift")
        let heatmap = try Self.source("design-system/organisms/calendar-heatmap.swift")
        #expect(chart.contains("accessibilityReduceMotion"))
        #expect(heatmap.contains("accessibilityReduceMotion"))
        let view = try Self.source("insights-view.swift")
        #expect(view.contains("accessibilityReduceMotion"))
        #expect(view.contains("InsightsShimmer"))
    }

    @Test("Data and range changes keep the page mounted and morph in place")
    func rangeChangesMorphInPlace() throws {
        let view = try Self.source("insights-view.swift")
        let start = try #require(view.range(of: "private func refresh()"))
        let end = try #require(view.range(of: "// MARK: - 7. Insights SHIMMER"))
        let refresh = String(view[start.lowerBound..<end.lowerBound])
        #expect(!refresh.contains("snapshot = nil"))
        #expect(!view.contains("snapshotRange"))
        let breakdown = try #require(view.range(of: "private func breakdownRow"))
        let next = try #require(view.range(of: "private func appBreakdownCard", range: breakdown.upperBound..<view.endIndex))
        let row = String(view[breakdown.lowerBound..<next.lowerBound])
        #expect(row.contains("HStack(alignment: .top, spacing: InsightsPageMetrics.cardGap)"))
        #expect(!row.contains("VStack"))
        #expect(row.contains("appBreakdownCard(data, narrow: narrow)"))
        #expect(row.contains("meetingTypeCard(data, narrow: narrow)"))
    }

    @Test("Breakdown rows stay visual and the chart tooltip fades with the tooltip roles")
    func breakdownRowsStayVisualAndTooltipFades() throws {
        let view = try Self.source("insights-view.swift")
        let first = try #require(view.range(of: "TranscriberListRow(icon: .symbol(\"note.text\")"))
        let firstEnd = try #require(view.range(of: ".frame(minHeight: InsightsPageMetrics.breakdownRowMinHeight)",
                                               range: first.upperBound..<view.endIndex))
        #expect(String(view[first.lowerBound..<firstEnd.upperBound]).contains("isInteractive: false"))
        let row = try #require(view.range(of: "private func breakdownListRow"))
        let rowEnd = try #require(view.range(of: "private func emptyBreakdown", range: row.upperBound..<view.endIndex))
        #expect(String(view[row.lowerBound..<rowEnd.lowerBound]).contains("isInteractive: false"))
        let chart = try Self.source("design-system/organisms/bar-chart.swift")
        let show = try #require(chart.range(of: "private func show(index: Int)"))
        let showEnd = try #require(chart.range(of: "private func moveFocus", range: show.upperBound..<chart.endIndex))
        let body = String(chart[show.lowerBound..<showEnd.lowerBound])
        #expect(body.contains("TranscriberChartMotion.tooltipFadeIn"))
        #expect(body.contains("TranscriberChartMotion.tooltipFadeOut"))
        #expect(!body.contains("morphAnimation"))
    }

    // MARK: - 7. Range morph

    @Test("range change morphs the domain and labels and keeps the reveal from replaying")
    func rangeMorphKeepsDomainAndRollsNumbers() throws {
        let old = TranscriberBarChartLogic.domain(for: [1320])
        let new = TranscriberBarChartLogic.domain(for: [24])
        #expect(old.ticks == [0, 500, 1000, 1500])
        #expect(new.ticks == [0, 10, 20, 30])
        let mid = TranscriberBarChartLogic.interpolate(from: old, to: new, progress: 0.5)
        #expect(abs(mid.maximum - 765) < 0.001)
        #expect(mid.ticks.count == 4)
        #expect(abs(mid.ticks[1] - 255) < 0.001)
        let end = TranscriberBarChartLogic.interpolate(from: old, to: new, progress: 1)
        #expect(end == new)
        let labels = TranscriberBarChartLogic.labelTransition(from: old, to: new)
        #expect(labels.fadingOut.contains(500))
        #expect(labels.cascadingIn.map(\.value) == [0, 10, 20, 30])
        #expect(labels.cascadingIn.first?.delay == 0)
        #expect(labels.cascadingIn.last?.delay == TranscriberChartMotion.morph * 3.0 / 4.0)

        let snapshot = Self.wideSnapshot()
        let thirty = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .thirtyDays, metric: .words, calendar: Self.utc)
        let monthly = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .allTime, metric: .words, calendar: Self.utc)
        #expect(thirty.first?.id == monthly.first?.id)
        #expect(thirty.count != monthly.count)

        let strip = try Self.source("design-system/molecules/stat-strip.swift")
        let view = try Self.source("insights-view.swift")
        let chart = try Self.source("design-system/organisms/bar-chart.swift")
        #expect(strip.contains(".contentTransition(.numericText())"))
        #expect(view.contains(".contentTransition(.numericText())"))
        #expect(chart.contains("revealBars = true"))
        #expect(chart.contains(".onChange(of: domain)"))
        let motion = try Self.source("design-system/tokens/theme.swift")
        #expect(motion.contains("morphAnimation"))
    }

    // MARK: - Store helpers

    private func makeStore() throws -> DictationStore {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-insights-chart-test-\(UUID().uuidString).db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        return store
    }

    // MARK: - 8. Session counts

    @Test("session counts agree across overview, app breakdown and lifetime figures")
    func sessionCountsAgreeAcrossOverviewAndApps() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        for index in 0..<4 {
            try store.insertDictation(text: "alpha beta gamma", durationSeconds: 3, targetAppName: "Notes",
                                      targetAppBundleID: "com.apple.Notes", startedAt: now.addingTimeInterval(Double(-index)), endedAt: now)
        }
        for index in 0..<2 {
            try store.insertDictation(text: "delta epsilon", durationSeconds: 2, targetAppName: "Mail",
                                      targetAppBundleID: "com.apple.Mail", startedAt: now.addingTimeInterval(Double(-index)), endedAt: now)
        }
        try store.insertDictation(text: "quill prompt", durationSeconds: 1, source: "quil", targetAppName: "Notes",
                                  startedAt: now, endedAt: now)
        try store.insertDictation(text: "computer use", durationSeconds: 1, source: "cua", targetAppName: "Notes",
                                  startedAt: now, endedAt: now)
        let deleted = try store.insertDictation(text: "deleted line", durationSeconds: 1, targetAppName: "Notes",
                                                startedAt: now, endedAt: now)
        try store.deleteDictation(id: deleted)

        let snapshot = try store.insightsSnapshot(range: .allTime, now: now)
        let appSessions = snapshot.appUsage.reduce(0) { $0 + $1.sessions }
        #expect(snapshot.selected.dictationSessions == 6)
        #expect(snapshot.lifetime.dictationSessions == 6)
        #expect(appSessions == 6)
        #expect(snapshot.selected.dictationSessions == snapshot.lifetime.dictationSessions)

        let fixture = Self.wideSnapshot()
        let rows = InsightsPageLogic.appRows(fixture)
        #expect(rows.reduce(0) { $0 + $1.sessions } == fixture.selected.dictationSessions)
        #expect(rows.last?.name == "Other apps")
        #expect(rows.last?.sessions == 11)
    }

    // MARK: - 9. Meeting types

    @Test("meeting types group unclassified meetings and count every finished meeting once")
    func meetingTypesGroupUnclassified() throws {
        let store = try makeStore()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12))!
        try store.insertMeeting(title: "One", calendarEventID: nil, startTime: now.addingTimeInterval(-1800),
                                endTime: now, rawTranscript: "alpha beta", formattedNotes: "",
                                micAudioPath: nil, systemAudioPath: nil, selectedTemplateName: "Standup")
        try store.insertMeeting(title: "Two", calendarEventID: nil, startTime: now.addingTimeInterval(-1800),
                                endTime: now, rawTranscript: "gamma delta", formattedNotes: "",
                                micAudioPath: nil, systemAudioPath: nil, selectedTemplateName: "Standup")
        try store.insertMeeting(title: "Three", calendarEventID: nil, startTime: now.addingTimeInterval(-1800),
                                endTime: now, rawTranscript: "epsilon zeta", formattedNotes: "",
                                micAudioPath: nil, systemAudioPath: nil, selectedTemplateName: "Design review")
        try store.insertMeeting(title: "Four", calendarEventID: nil, startTime: now.addingTimeInterval(-1800),
                                endTime: now, rawTranscript: "eta theta", formattedNotes: "",
                                micAudioPath: nil, systemAudioPath: nil)
        let live = try store.createLiveMeeting(title: "Live", calendarEventID: nil, startTime: now)
        try store.updateMeetingManualNotes(id: live, manualNotes: "not finished yet")

        let snapshot = try store.insightsSnapshot(range: .thirtyDays, now: now, calendar: calendar)
        #expect(snapshot.selected.meetings == 4)
        #expect(snapshot.meetingTypeUsage.map(\.name) == ["Standup", "Design review", "Unclassified"])
        #expect(snapshot.meetingTypeUsage.map(\.sessions) == [2, 1, 1])
        #expect(snapshot.meetingTypeUsage.reduce(0) { $0 + $1.sessions } == snapshot.selected.meetings)

        let rows = InsightsPageLogic.meetingTypeRows(snapshot)
        #expect(rows.first?.name == "Standup")
        #expect(rows.first?.percentage == "50%")
        #expect(rows.last?.name == "Unclassified")
        #expect(rows.last?.percentage == "25%")

        let source = try Self.source("insights-view.swift")
        #expect(source.contains("No completed meetings"))
        #expect(source.contains("Unclassified"))
    }

    // MARK: - 10. First dictation

    @Test("first dictation shows its destination, day and notice and hides the later sections")
    func firstDictationShowsDestinationAndNotice() throws {
        let snapshot = Self.firstDictationSnapshot()
        #expect(InsightsPageLogic.isFirstDictation(snapshot))
        #expect(!InsightsPageLogic.isFirstDictation(Self.wideSnapshot()))
        let calendar = Self.utc
        let notice = InsightsPageLogic.firstDictationNotice(try #require(snapshot.firstDictation), now: Self.now, calendar: calendar)
        #expect(notice.title == "Your first dictation is in Notes")
        #expect(notice.message == "You dictated 24 words today. Dictate again tomorrow to reach a two-day streak.")

        let items = InsightsPageLogic.periodItems(snapshot)
        #expect(items.map(\.value) == ["24", "0", "0", "96"])
        #expect(items.map(\.caption) == ["1 session", "No meetings yet", "0 min recorded", "Words per minute"])
        let points = InsightsPageLogic.chartPoints(snapshot: snapshot, range: .thirtyDays, metric: .words, calendar: calendar)
        let footer = InsightsPageLogic.busiestFooter(points: points, firstDictation: snapshot.firstDictation,
                                                     now: Self.now, calendar: calendar, unitName: InsightsMetric.words.unitName)
        #expect(footer.label == "First dictation today")
        #expect(footer.value == "24 words")
        #expect(InsightsPageLogic.dayCount(snapshot.currentStreakDays) == "1 day")
        #expect(InsightsPageLogic.appRows(snapshot).map(\.name) == ["Notes"])
        #expect(InsightsPageLogic.meetingTypeRows(snapshot).isEmpty)
        #expect(InsightsPageLogic.chartPoints(snapshot: snapshot, range: .thirtyDays, metric: .words, calendar: calendar).peakIndexForTest == 29)

        let earlier = calendar.date(byAdding: .day, value: -2, to: Self.now)!
        let earlierNotice = InsightsPageLogic.firstDictationNotice(
            InsightsFirstDictation(destinationName: "Notes", day: calendar.startOfDay(for: earlier), words: 24),
            now: Self.now, calendar: calendar)
        #expect(earlierNotice.message.contains("on 17 Dec 2026"))
        #expect(!earlierNotice.message.contains("today"))

        let store = try makeStore()
        try store.insertDictation(text: "one two three four", durationSeconds: 2.5, targetAppName: "Notes",
                                  startedAt: Self.now.addingTimeInterval(-3), endedAt: Self.now)
        let single = try store.insightsSnapshot(range: .thirtyDays, now: Self.now, calendar: calendar)
        #expect(single.firstDictation?.destinationName == "Notes")
        #expect(single.firstDictation?.words == 4)
        try store.insertDictation(text: "two three", durationSeconds: 2, targetAppName: "Mail",
                                  startedAt: Self.now.addingTimeInterval(-86_400 * 3), endedAt: Self.now.addingTimeInterval(-86_400 * 3))
        #expect(try store.insightsSnapshot(range: .thirtyDays, now: Self.now, calendar: calendar).firstDictation == nil)

        let source = try Self.source("insights-view.swift")
        #expect(source.contains("Your first dictation is in"))
        #expect(source.contains("Open Dictations"))
        #expect(source.contains("isFirstDictation"))
    }

    // MARK: - 11. Narrow layout

    @Test("narrow layout keeps four totals in one row and moves the period control beside Overview")
    func narrowLayoutKeepsFourTotals() throws {
        #expect(InsightsPageLogic.isNarrow(detailWidth: 671))
        #expect(InsightsPageLogic.isNarrow(detailWidth: 1028) == false)
        let wide = InsightsPageLogic.periodItems(Self.wideSnapshot())
        #expect(wide.count == 4)
        #expect(InsightsPageLogic.periodItems(Self.firstDictationSnapshot()).count == 4)
        let strip = try Self.source("design-system/molecules/stat-strip.swift")
        #expect(strip.contains("case regular, compact"))
        #expect(strip.contains("HStack(spacing: 0)"))
        #expect(TranscriberChartMetrics.plotHeightNarrow < TranscriberChartMetrics.plotHeight)
        #expect(TranscriberChartMetrics.cellHeightNarrow < TranscriberChartMetrics.cellHeight)
        #expect(TranscriberChartMetrics.heatmapCardHeightNarrow < TranscriberChartMetrics.heatmapCardHeight)
        let view = try Self.source("insights-view.swift")
        #expect(view.contains("if narrow { rangePicker }"))
        #expect(view.contains("size: narrow ? .compact : .regular"))
        #expect(view.contains("if narrow {"))
        #expect(view.contains("VStack(spacing: InsightsPageMetrics.cardGap)"))
        let heatmap = try Self.source("design-system/organisms/calendar-heatmap.swift")
        #expect(heatmap.contains("case regular, compact"))
    }

    // MARK: - 12. Save image privacy

    @MainActor
    @Test("Save image exports aggregate figures only and stays local")
    func saveImageExcludesPrivateContent() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let meetingID = try store.insertMeeting(
            title: "Board acquisition plan", calendarEventID: nil,
            startTime: now.addingTimeInterval(-2400), endTime: now,
            rawTranscript: "classified transcript words from the private meeting",
            formattedNotes: "confidential notes body", micAudioPath: nil, systemAudioPath: nil,
            selectedTemplateName: "Standup")
        _ = meetingID
        try store.insertDictation(text: "secret dictated sentence", durationSeconds: 3, targetAppName: "Notes",
                                  targetAppBundleID: "com.apple.Notes", startedAt: now.addingTimeInterval(-4), endedAt: now)
        let snapshot = try store.insightsSnapshot(range: .thirtyDays, now: now)
        let content = InsightsShareRenderer.content(snapshot: snapshot, rangeLabel: "30 days")
        let text = content.textLines.joined(separator: "\n")
        for forbidden in ["Board acquisition plan", "classified transcript", "confidential notes", "secret dictated", "avery@example.com", "Avery Quinn"] {
            #expect(!text.contains(forbidden))
        }
        #expect(text.contains("Words dictated"))
        #expect(text.contains("Type 1"))
        #expect(!text.contains("Standup"))
        #expect(InsightsShareRenderer.size == CGSize(width: 1200, height: 630))
        let image = try #require(InsightsShareRenderer.render(snapshot: snapshot, rangeLabel: "30 days"))
        #expect(image.size == InsightsShareRenderer.size)
        let png = try #require(InsightsShareRenderer.pngData(for: image))
        #expect(Array(png.prefix(8)) == [137, 80, 78, 71, 13, 10, 26, 10])

        let share = try Self.source("insights-share-view.swift")
        let view = try Self.source("insights-view.swift")
        for leaked in ["rawTranscript", "formattedNotes", "manualNotes", "participants", "emailAddress", "meetingTitle", "meeting.title"] {
            #expect(!share.contains(leaked), "insights-share-view.swift reads \(leaked)")
        }
        #expect(!share.contains("NSSharingServicePicker"))
        #expect(!share.contains("Copy Image"))
        #expect(!share.contains("Share…"))
        #expect(!view.contains("NSSharingServicePicker"))
        #expect(!view.contains("Copy Image"))
        #expect(view.contains("All stats stay on this Mac"))
        #expect(view.contains("Copy summary"))
        #expect(view.contains("TranscriberActionBar"))
        #expect(view.contains("TranscriberActionPanel"))
        #expect(view.contains("NSSavePanel"))
        #expect(share.contains("NSSavePanel") == false)
        #expect(share.contains("AppIdentity.displayName"))
        #expect(share.contains("AppIdentity.repositoryURL"))
    }

    // MARK: - 13. Save image template privacy

    @MainActor
    @Test("Save image replaces person-named meeting templates with anonymous type rows")
    func saveImageSanitizesMeetingTemplateNames() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertMeeting(
            title: "Roadmap sync", calendarEventID: nil,
            startTime: now.addingTimeInterval(-2400), endTime: now,
            rawTranscript: "invented transcript words", formattedNotes: "invented notes",
            micAudioPath: nil, systemAudioPath: nil, selectedTemplateName: "Avery Quinn")
        try store.insertMeeting(
            title: "Design review", calendarEventID: nil,
            startTime: now.addingTimeInterval(-1800), endTime: now,
            rawTranscript: "more invented transcript words", formattedNotes: "more invented notes",
            micAudioPath: nil, systemAudioPath: nil, selectedTemplateName: "Weekly planning")
        let snapshot = try store.insightsSnapshot(range: .thirtyDays, now: now)
        #expect(snapshot.meetingTypeUsage.map(\.name).sorted() == ["Avery Quinn", "Weekly planning"])

        let content = InsightsShareRenderer.content(snapshot: snapshot, rangeLabel: "30 days")
        let text = content.textLines.joined(separator: "\n")
        #expect(content.meetingTypes.map(\.name) == ["Type 1", "Type 2"])
        #expect(!text.contains("Avery Quinn"))
        #expect(!text.contains("Weekly planning"))
        #expect(text.contains("Type 1") && text.contains("Type 2"))
        let image = try #require(InsightsShareRenderer.render(snapshot: snapshot, rangeLabel: "30 days"))
        #expect(image.size == InsightsShareRenderer.size)
        let share = try Self.source("insights-share-view.swift")
        #expect(!share.contains("static func durationText"))
        #expect(!share.contains("static func dayText"))
        #expect(share.contains("TranscriberDateFormatting.durationText"))
        #expect(share.contains("TranscriberDateFormatting.dayCount"))
    }
}

private extension Array where Element == TranscriberBarChartPoint {
    var peakIndexForTest: Int? {
        TranscriberBarChartLogic.peakIndex(values: map(\.value))
    }
}
