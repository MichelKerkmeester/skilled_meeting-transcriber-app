// ───────────────────────────────────────────────────────────────
// MODULE: Insights View
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import AppKit
import TranscriberCore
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

    /// Names what one bar of the chart holds, since a long period draws weeks or months.
    func subtitle(per aggregation: TranscriberBarChartAggregation) -> String {
        let period: String
        switch aggregation {
        case .daily: period = "day"
        case .weekly: period = "week"
        case .monthly: period = "month"
        }
        switch self {
        case .words: return "Words dictated per \(period)"
        case .meetings: return "Meetings recorded per \(period)"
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
    /// The space above the first row.
    static var contentTop: CGFloat { TranscriberTheme.spacing20 }
    static var contentBottom: CGFloat { TranscriberTheme.spacing16 }
    static var sectionGap: CGFloat { TranscriberTheme.spacing16 }
    static var overviewHeight: CGFloat { TranscriberTheme.controlHeight }
    static var overviewGap: CGFloat { TranscriberTheme.spacing8 }
    static var cardPadding: CGFloat { TranscriberTheme.spacing20 }
    static var cardGap: CGFloat { TranscriberTheme.spacing16 }
    /// Both insets of a card, so a second column of figures starts where the All time strip,
    /// whose columns halve the whole card, starts its own.
    static var typingColumnGap: CGFloat { cardPadding * 2 }
    static var subtitleTop: CGFloat { TranscriberTheme.spacing4 }
    static var chartTop: CGFloat { TranscriberTheme.spacing8 }
    static var footerGap: CGFloat { TranscriberTheme.spacing8 }
    /// The least room a card keeps between its content and its footer.
    static var footerClearance: CGFloat { TranscriberTheme.spacing12 }
    static var footerHeight: CGFloat { TranscriberTheme.controlHeight }
    static let tileTitleMinimumScale: CGFloat = 0.8
    static let shimmerAngle = Angle.degrees(20)
    static var footerGlyphSize: CGFloat { TranscriberTheme.glyphSmall }
    /// Where the texts of a stacked footer begin, under the label beside its glyph.
    static var footerTextInset: CGFloat { footerGlyphSize + footerGap }
    static var streakCardWidth: CGFloat { TranscriberChartMetrics.heatmapCardWidth }
    static var streakCardHeight: CGFloat { TranscriberChartMetrics.heatmapCardHeight }
    static var statGap: CGFloat { TranscriberTheme.spacing4 }
    static var streakGap: CGFloat { TranscriberTheme.spacing24 }
    static var streakTop: CGFloat { TranscriberTheme.spacing4 }
    static var streakBottom: CGFloat { TranscriberTheme.spacing8 }
    static var rowLabelWidth: CGFloat { rem(94) }
    /// The most the app names take before they end in an ellipsis, so the meters keep their length.
    static var appLabelMaximum: CGFloat { rem(160) }
    /// From this width Most-used words stands in two columns.
    static var wordsColumnsBreakpoint: CGFloat { rem(760) }
    /// The room the fold row's hover plate keeps left and right of its text.
    static var foldRowInset: CGFloat { TranscriberTheme.spacing8 }
    /// The least column for a model's words and route, so the meters beside short ones start on one line.
    static var modelLabelWidth: CGFloat { rem(220) }
    /// The size of the metadata line under a row's name, at actual size, for measuring it.
    static let modelLineSize: CGFloat = 11
    /// What a model row keeps beside that column for its glyph, gaps, shortest meter, count and share.
    static var modelRowReserve: CGFloat { rem(150) }
    /// Below this a stacked model card cannot hold that column beside its meter and figures.
    static var modelTightBreakpoint: CGFloat { rem(480) }
    static var chipPaddingH: CGFloat { TranscriberTheme.spacing8 }
    static var chipPaddingV: CGFloat { TranscriberTheme.spacing4 }
    static var chipGap: CGFloat { TranscriberTheme.spacing8 }
    static var chipCorner: CGFloat { TranscriberTheme.cornerSmall }
    static var wordsRowGap: CGFloat { TranscriberTheme.spacing12 }
    static var breakdownHeaderGap: CGFloat { TranscriberTheme.spacing12 }
    static var breakdownHeaderBottom: CGFloat { TranscriberTheme.spacing12 }
    static var narrowBreakpoint: CGFloat { rem(900) }
    /// Below this a stacked breakdown card cannot hold its columns side by side.
    static var tightBreakpoint: CGFloat { rem(420) }
    /// The pitch of a ranked row, which holds a name over its words.
    static var breakdownRowMinHeight: CGFloat { rem(TranscriberRowHeight.twoLine.height) }
    static var errorHeight: CGFloat { rem(220) }
    static var skeletonBreakdownHeight: CGFloat { rem(250) }
    static var skeletonCorner: CGFloat { TranscriberTheme.cornerLarge }
    static var skeletonBlockRadius: CGFloat { TranscriberTheme.cornerSmall }
    static var skeletonLineHeight: CGFloat { rem(16) }
    static var skeletonBarHeight: CGFloat { rem(28) }
    static var skeletonLabelWidth: CGFloat { rem(122) }
    static var skeletonValueWidth: CGFloat { rem(98) }
    static var skeletonCaptionWidth: CGFloat { rem(72) }
    static var skeletonCaptionHeight: CGFloat { rem(12) }
    static var skeletonGap: CGFloat { TranscriberTheme.spacing6 }
    static var shimmerOpacity: Double = 0.12
    static var toastSeconds: UInt64 = 2
    static var saveButtonHeight: CGFloat { TranscriberTheme.controlHeight }
    static var saveButtonPadding: CGFloat { TranscriberTheme.spacing12 }
    static var saveButtonGap: CGFloat { TranscriberTheme.spacing6 }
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
    /// Where a model ran, shown after its words.
    var route: String? = nil
}

/// The breakdown cards whose fold row can open.
enum InsightsBreakdownCard: Hashable {
    case apps, models, meetingTypes
}

/// What a picture holds a pointer or the keyboard on, since a render can do neither.
struct InsightsRestingInteraction: Equatable {
    /// The row that opens the rest of Dictations by app.
    var appFoldRow: TranscriberPictureState? = nil
    var tile: (track: AchievementTrack, state: TranscriberPictureState)? = nil
    /// A calendar day the keyboard has chosen.
    var day: Date? = nil

    static func == (left: Self, right: Self) -> Bool {
        left.appFoldRow == right.appFoldRow
            && left.tile?.track == right.tile?.track
            && left.tile?.state == right.tile?.state
            && left.day == right.day
    }
}

// MARK: - 5. Insights PAGE LOGIC
/// The pure decisions of the redesign: the date range label, the period totals,
/// the breakdown rows with their fold, the chart aggregation and ticks, the first-dictation notice,
/// the summary copy and the action panel sections.
enum InsightsPageLogic {
    static func isNarrow(detailWidth: CGFloat) -> Bool {
        detailWidth < InsightsPageMetrics.narrowBreakpoint
    }

    static let rangePreferenceKey = "insights.range.v1"

    /// Whether the breakdown cards drop to their smallest form, so no card holds the page wider
    /// than the window.
    static func isTight(detailWidth: CGFloat) -> Bool {
        detailWidth < InsightsPageMetrics.tightBreakpoint
    }

    /// The model card drops its meters before the other cards do, since its column is wider.
    static func isModelTight(pageWidth: CGFloat?) -> Bool {
        pageWidth.map { $0 < InsightsPageMetrics.modelTightBreakpoint } ?? false
    }

    /// The page's column on the shared grid, in points as drawn: the margin that centres it on a
    /// wide window, its gutter and the width left for the cards.
    static func column(detailWidth: CGFloat, factor: CGFloat = TranscriberTheme.zoom.factor)
        -> (margin: CGFloat, gutter: CGFloat, content: CGFloat) {
        let gutter = TranscriberFluidLength.pageGutter.points(width: detailWidth, factor: factor)
        let margin = max(0, (detailWidth - TranscriberPageGrid.wideColumn * factor) / 2)
        return (margin, gutter, max(0, detailWidth - 2 * (margin + gutter)))
    }

    /// The page's side paddings. The column is centred in the whole detail width, and a scroll bar
    /// that takes space sits inside the trailing gutter, so both gutters look the same and no card
    /// moves when the bar appears.
    static func sidePaddings(detailWidth: CGFloat, viewportWidth: CGFloat?) -> (leading: CGFloat, trailing: CGFloat) {
        let grid = column(detailWidth: detailWidth)
        let side = grid.margin + grid.gutter
        let scrollBar = max(0, detailWidth - (viewportWidth ?? detailWidth))
        return (side, max(0, side - scrollBar))
    }

    /// The figures the loading state lays its shapes out with. None of them shows: the real cards are
    /// drawn hidden, so the shapes take the loaded cards' heights at every width and zoom.
    static func placeholder(range: InsightsRange, now: Date, calendar: Calendar = .current) -> InsightsSnapshot {
        let today = calendar.startOfDay(for: now)
        let start = range.startDate(now: now, calendar: calendar).map { calendar.startOfDay(for: $0) }
            ?? calendar.date(byAdding: .day, value: -29, to: today) ?? today
        var days: [InsightsDailyActivity] = []
        var day = start
        while day <= today {
            days.append(InsightsDailyActivity(date: day, words: 2, meetings: 1, meetingWords: 1, averageWPM: 1))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        let totals = InsightsTotals(dictationWords: 1, dictationSessions: 1, meetingWords: 1, meetings: 1, averageWPM: 1)
        return InsightsSnapshot(range: range, generatedAt: now, lifetime: totals, selected: totals, dailyActivity: days,
                                currentStreakDays: 1, longestStreakDays: 1, activeDaysInRange: days.count,
                                dictationWords: [], meetingWords: [])
    }

    /// The months the streak calendar shows, such as "Nov / Dec". A range long enough to page by
    /// month names its month in the pager instead, so it has none here.
    static func monthsLabel(_ days: [TranscriberCalendarHeatmapDay], now: Date, calendar: Calendar = .current) -> String? {
        let pages = TranscriberCalendarHeatmapLogic.pages(from: days, now: now, calendar: calendar).pages
        guard pages.count == 1, let shown = pages.first?.days.map(\.date), let first = shown.min(), let last = shown.max() else { return nil }
        var style = Date.FormatStyle.dateTime.month(.abbreviated)
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        let start = first.formatted(style), end = last.formatted(style)
        return start == end ? end : "\(start) / \(end)"
    }
    static let rangeLabels: [(range: InsightsRange, label: String)] = [
        (.sevenDays, "7 days"), (.thirtyDays, "30 days"), (.ninetyDays, "90 days"), (.twelveMonths, "12 months"), (.allTime, "All time"),
    ]

    static func rangeLabel(_ range: InsightsRange) -> String {
        rangeLabels.first { $0.range == range }?.label ?? "30 days"
    }

    static func dateRangeLabel(range: InsightsRange, now: Date, activity: [InsightsDailyActivity], calendar: Calendar) -> String {
        let end = calendar.startOfDay(for: now)
        let firstDrawn = activity.map { calendar.startOfDay(for: $0.date) }.min()
        let start: Date
        if let explicit = range.startDate(now: now, calendar: calendar).map({ calendar.startOfDay(for: $0) }) {
            // The row names the days the chart actually covers, so it never starts before them.
            start = firstDrawn.map { max($0, explicit) } ?? explicit
        } else {
            start = firstDrawn ?? end
        }
        let sameYear = calendar.component(.year, from: start) == calendar.component(.year, from: end)
        let startText = sameYear ? startRangeText(start, calendar: calendar) : endRangeText(start, calendar: calendar)
        let endText = endRangeText(end, calendar: calendar)
        return "\(startText) – \(endText)"
    }

    static func startRangeText(_ date: Date, calendar: Calendar) -> String {
        TranscriberDateFormatting.shortDate(date, calendar: calendar)
    }

    static func endRangeText(_ date: Date, calendar: Calendar) -> String {
        TranscriberDateFormatting.fullDate(date, calendar: calendar)
    }

    static func sessionCaption(_ count: Int) -> String {
        count == 1 ? "1 session" : "\(count.formatted()) sessions"
    }

    static func durationCaption(_ seconds: Double) -> String {
        TranscriberDateFormatting.durationText(seconds)
    }

    static func periodItems(_ snapshot: InsightsSnapshot, calendar: Calendar = .current) -> [TranscriberStatStripItem] {
        let selected = snapshot.selected
        let transcribedCaption = selected.meetings == 0 ? "No meetings yet" : "In meetings"
        // The first dictation has one day to plot, which would leave one cell with a line beside
        // three without, so no cell draws one and the cells stay alike.
        let days = snapshot.firstDictation == nil ? snapshot.dailyActivity.sorted { $0.date < $1.date } : []
        return [
            TranscriberStatStripItem(id: "words", symbol: .microphone, label: "Words dictated",
                                value: selected.dictationWords.formatted(), caption: sessionCaption(selected.dictationSessions),
                                trend: trend(days, unit: ("word", "words"), calendar: calendar, value: \.dictationWords),
                                trendColor: TranscriberTheme.chartCategory2),
            TranscriberStatStripItem(id: "transcribed", symbol: .fileText, label: "Words transcribed",
                                value: selected.meetingWords.formatted(), caption: transcribedCaption,
                                trend: trend(days, unit: ("word", "words"), calendar: calendar, value: \.meetingWords),
                                trendColor: TranscriberTheme.chartCategory1),
            TranscriberStatStripItem(id: "meetings", symbol: .userSound, label: "Meetings",
                                value: selected.meetings.formatted(), caption: durationCaption(selected.meetingDurationSeconds),
                                trend: trend(days, unit: ("meeting", "meetings"), calendar: calendar, value: \.meetings),
                                trendColor: TranscriberTheme.chartCategory5),
            TranscriberStatStripItem(id: "pace", symbol: .gauge, label: "Dictation pace",
                                value: "\(Int(selected.averageWPM.rounded()))", caption: "Words per minute",
                                trend: paceTrend(days, calendar: calendar),
                                trendColor: TranscriberTheme.chartCategory3),
        ]
    }

    /// The daily sparkline of one figure, each sample labelled with its date and value for the
    /// hover tooltip. A period with no activity at all draws no line.
    static func trend(_ days: [InsightsDailyActivity], unit: (one: String, many: String), calendar: Calendar,
                      value: KeyPath<InsightsDailyActivity, Int>) -> [TranscriberSparklinePoint] {
        guard days.contains(where: { $0[keyPath: value] > 0 }) else { return [] }
        return days.map { day in
            let count = day[keyPath: value]
            return TranscriberSparklinePoint(
                value: Double(count),
                label: "\(TranscriberDateFormatting.shortDate(day.date, calendar: calendar)) · \(count.formatted()) \(count == 1 ? unit.one : unit.many)")
        }
    }

    /// The pace of each day that held a timed dictation. A silent day has no pace, so it leaves the
    /// line out instead of dropping it to zero.
    static func paceTrend(_ days: [InsightsDailyActivity], calendar: Calendar) -> [TranscriberSparklinePoint] {
        let spoken = days.filter { $0.averageWPM > 0 }
        guard spoken.count > 1 else { return [] }
        return spoken.map { day in
            TranscriberSparklinePoint(
                value: day.averageWPM,
                label: "\(TranscriberDateFormatting.shortDate(day.date, calendar: calendar)) · \(Int(day.averageWPM.rounded()).formatted()) WPM")
        }
    }

    /// The donut slices of the meeting type breakdown, one categorical colour per type and the
    /// neutral rest colour for the folded remainder.
    static func meetingTypeSlices(_ rows: [InsightsBreakdownRow]) -> [TranscriberDonutSlice] {
        rows.enumerated().map { index, row in
            TranscriberDonutSlice(id: row.id, label: row.name, value: row.sessions,
                                  color: row.isFolded ? TranscriberTheme.chartCategoryRest : TranscriberTheme.chartCategory(index))
        }
    }

    /// The meter colour of an app breakdown row, in categorical order with the rest in smoke.
    static func appRowColor(_ row: InsightsBreakdownRow, index: Int) -> Color {
        row.isFolded ? TranscriberTheme.chartCategoryRest : TranscriberTheme.chartCategory(index + 1)
    }

    static func lifetimeItems(_ snapshot: InsightsSnapshot) -> [TranscriberStatStripItem] {
        let life = snapshot.lifetime
        return [
            TranscriberStatStripItem(id: "lifetime-words", symbol: .microphone, label: "words dictated",
                                value: life.dictationWords.formatted(), caption: "words dictated"),
            TranscriberStatStripItem(id: "lifetime-transcribed", symbol: .fileText, label: "words transcribed",
                                value: life.meetingWords.formatted(), caption: "words transcribed"),
            TranscriberStatStripItem(id: "lifetime-meetings", symbol: .userSound, label: "meetings",
                                value: life.meetings.formatted(), caption: "meetings"),
            TranscriberStatStripItem(id: "lifetime-pace", symbol: .gauge, label: "dictation pace",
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

    static func appRows(_ snapshot: InsightsSnapshot, isOpen: Bool = false) -> [InsightsBreakdownRow] {
        openable(usage: snapshot.appUsage, total: snapshot.selected.dictationSessions, foldLabel: "Other apps", isOpen: isOpen)
    }

    static func meetingTypeRows(_ snapshot: InsightsSnapshot, isOpen: Bool = false) -> [InsightsBreakdownRow] {
        openable(usage: snapshot.meetingTypeUsage, total: snapshot.selected.meetings, foldLabel: "Other types", isOpen: isOpen)
    }

    /// The button under the meeting type donut. The legend already gives the folded remainder
    /// with its figures, so the button names none and only opens and folds the types.
    static func meetingTypeToggle(_ rows: [InsightsBreakdownRow]) -> InsightsBreakdownRow? {
        guard let fold = rows.last, fold.isFolded else { return nil }
        // An open card already ends on the row that folds it again.
        guard fold.sessions > 0 else { return fold }
        return InsightsBreakdownRow(id: fold.id, name: "Show all types", sessions: 0, words: 0,
                                    fraction: 0, percentage: "", isFolded: true)
    }

    /// The folded rows, or every row followed by the one that folds them again.
    static func openable(usage: [InsightsUsage], total: Int?, foldLabel: String, isOpen: Bool) -> [InsightsBreakdownRow] {
        let folded = breakdown(usage: usage, total: total, foldLabel: foldLabel)
        guard isOpen, folded.last?.isFolded == true else { return folded }
        let close = InsightsBreakdownRow(id: "folded", name: "Show fewer", sessions: 0, words: 0,
                                         fraction: 0, percentage: "", isFolded: true)
        return breakdown(usage: usage, total: total, foldLabel: foldLabel, limit: .max) + [close]
    }

    /// The models the dictations ran on, ranked. Sessions without a recorded model are not ranked,
    /// and each share counts only the sessions whose model is known.
    static func modelRows(_ snapshot: InsightsSnapshot, isOpen: Bool = false) -> [InsightsBreakdownRow] {
        let known = snapshot.modelUsage.filter { $0.id != "unknown" }
        let routes = Dictionary(known.map { ($0.id, modelRoute($0)) }, uniquingKeysWith: { first, _ in first })
        return openable(usage: known, total: nil, foldLabel: "Other models", isOpen: isOpen).map { row in
            var row = row
            row.route = row.isFolded ? nil : routes[row.id] ?? nil
            return row
        }
    }

    /// Where a model ran, led by the company that made it. A model the app cannot name keeps
    /// its route alone.
    static func modelRoute(_ usage: InsightsUsage) -> String? {
        guard let backend = usage.backend else { return nil }
        let host = usage.endpoint.flatMap { URL(string: $0)?.host }
        let route: String
        if backend == "openai-realtime" {
            route = host ?? "Endpoint not recorded"
        } else if let endpoint = usage.endpoint {
            route = host ?? endpoint
        } else {
            route = "On-device · \(backend)"
        }
        return ModelMaker.line(modelMaker(usage, backend: backend), route)
    }

    /// The figures key a model as its backend, its id and, for a hosted one, its endpoint. The
    /// maker is read from the id alone, by the same rule every other list of models follows.
    private static func modelMaker(_ usage: InsightsUsage, backend: String) -> String? {
        var model = usage.id
        if model.hasPrefix(backend + ":") { model.removeFirst(backend.count + 1) }
        if let endpoint = usage.endpoint, model.hasSuffix(":" + endpoint) { model.removeLast(endpoint.count + 1) }
        return BackendOption(backend: backend, model: model, label: "", sizeLabel: "",
                             description: "", recommended: false).maker
    }

    /// The line under a ranked row's name.
    static func rankedSubtitle(_ row: InsightsBreakdownRow) -> String {
        [wordCount(row.words), row.route].compactMap { $0 }.joined(separator: " · ")
    }

    /// The words column of the model card: wide enough for its longest line, so no company or
    /// route is cut and every meter starts on one line, and never so wide that the meter and the
    /// figures lose their room. A card that is not measured yet takes the least column.
    static func modelColumnWidth(_ rows: [InsightsBreakdownRow], cardContent: CGFloat?) -> CGFloat {
        let least = InsightsPageMetrics.modelLabelWidth
        guard let cardContent else { return least }
        let font = TranscriberTheme.nativeFont(size: InsightsPageMetrics.modelLineSize, weight: .medium)
        let widest = rows.filter { $0.sessions > 0 }
            .map { (rankedSubtitle($0) as NSString).size(withAttributes: [.font: font]).width.rounded(.up) }
            .max() ?? 0
        // The two points of air keep a line that measures exactly the column from being cut.
        let wanted = max(least, widest + TranscriberTheme.spacing2)
        return max(least, min(wanted, cardContent - InsightsPageMetrics.modelRowReserve))
    }

    /// The name column of the app card: wide enough for its longest app name, never past the
    /// most an app name takes, and never so wide that the meter and the figures lose their room.
    static func appColumnWidth(_ rows: [InsightsBreakdownRow], cardContent: CGFloat?) -> CGFloat {
        let least = InsightsPageMetrics.rowLabelWidth
        guard let cardContent else { return least }
        let font = TranscriberTheme.nativeFont(size: TranscriberListMetrics.titleSize, weight: .medium)
        let widest = rows.filter { $0.sessions > 0 }
            .map { ($0.name as NSString).size(withAttributes: [.font: font]).width.rounded(.up) }
            .max() ?? 0
        let wanted = max(least, widest + TranscriberTheme.spacing2)
        let room = min(InsightsPageMetrics.appLabelMaximum, cardContent - InsightsPageMetrics.modelRowReserve)
        return max(least, min(wanted, room))
    }

    static func unrecordedModelNote(_ snapshot: InsightsSnapshot) -> String? {
        let sessions = snapshot.modelUsage.first { $0.id == "unknown" }?.sessions ?? 0
        guard sessions > 0 else { return nil }
        let noun = sessions == 1 ? "session" : "sessions"
        return "Model not recorded for \(sessions.formatted()) earlier or synced \(noun). New dictations on this Mac will appear here by model."
    }

    /// The figures of the accepted typing suggestions. Untaken suggestions are kept for a limited
    /// time, so a longer period says how many days its share covers.
    static func typingItems(_ totals: InsightsCotypistTotals, range: InsightsRange) -> [TranscriberStatStripItem] {
        func item(_ id: String, _ value: String, _ label: String) -> TranscriberStatStripItem {
            TranscriberStatStripItem(id: id, symbol: .cursorText, label: label, value: value, caption: label)
        }
        var items = [
            item("typing-words", totals.wordsAccepted.formatted(), "Words written for you"),
            item("typing-accepted", totals.suggestionsAccepted.formatted(), "Suggestions accepted"),
        ]
        if let rate = totals.acceptanceRate {
            let days: Int
            switch range {
            case .sevenDays: days = 7
            case .thirtyDays: days = 30
            case .ninetyDays: days = 90
            case .twelveMonths: days = 365
            case .allTime: days = .max
            }
            items.append(item("typing-rate", rate.formatted(.percent.precision(.fractionLength(0))),
                              days > totals.rateDays ? "Taken, last \(totals.rateDays) days" : "Of suggestions shown"))
        }
        return items
    }

    static func wordCount(_ words: Int) -> String {
        words == 1 ? "1 word" : "\(words.formatted()) words"
    }

    /// A ranked row's count. Large counts take the compact form so the fixed count column never
    /// cuts a figure with an ellipsis.
    static func countText(_ count: Int) -> String {
        count.formatted(.number.notation(.compactName))
    }

    static func chartAggregation(for range: InsightsRange) -> TranscriberBarChartAggregation {
        switch range {
        case .sevenDays, .thirtyDays, .ninetyDays: return .daily
        case .twelveMonths: return .weekly
        case .allTime: return .monthly
        }
    }

    static func chartPoints(snapshot: InsightsSnapshot, range: InsightsRange, metric: InsightsMetric,
                            calendar: Calendar = .current) -> [TranscriberBarChartPoint] {
        let samples = snapshot.dailyActivity.map { day in
            TranscriberBarChartSample(date: day.date, value: Double(metric == .words ? day.dictationWords : day.meetings))
        }
        let aggregation = chartAggregation(for: range)
        let grouped = TranscriberBarChartLogic.group(samples: samples, by: aggregation, calendar: calendar)
        let bucketDays = TranscriberBarChartLogic.group(
            samples: samples.map { TranscriberBarChartSample(date: $0.date, value: 1) }, by: aggregation, calendar: calendar)
        let dates = grouped.map(\.date)
        let ticks = Set(TranscriberBarChartLogic.xTickIndices(dates: dates, calendar: calendar))
        return grouped.enumerated().map { index, sample in
            let label = TranscriberDateFormatting.shortDate(sample.date, calendar: calendar)
            return TranscriberBarChartPoint(id: "bar-\(index)", date: sample.date, value: sample.value,
                                       dateLabel: TranscriberDateFormatting.date(sample.date, seenFrom: snapshot.generatedAt, calendar: calendar),
                                       weekdayLabel: TranscriberDateFormatting.weekdayDate(sample.date, calendar: calendar),
                                       tickLabel: ticks.contains(index) ? label : nil,
                                       level: metric == .words ? dictationLevel(words: sample.value, days: bucketDays[index].value) : nil)
        }
    }

    /// The calendar's word band for a bar, from its words per day, so one colour means one pace in
    /// the chart, the calendar and its legend, whether a bar holds a day, a week or a month.
    static func dictationLevel(words: Double, days: Double) -> Int {
        guard words > 0, days > 0 else { return 0 }
        return TranscriberCalendarHeatmapLogic.levelIndex(value: max(1, Int((words / days).rounded())))
    }

    static func activeDaysCaption(active: Int, total: Int) -> String {
        "\(active) of \(max(total, active)) days active"
    }

    /// The days the shown metric drew a bar for, so the count and the bars always agree.
    static func activeDays(_ days: [InsightsDailyActivity], metric: InsightsMetric) -> Int {
        days.filter { (metric == .words ? $0.dictationWords : $0.meetings) > 0 }.count
    }

    /// Why an achievement cannot share its image yet, or nil when the period has figures to draw.
    static func shareUnavailableReason(canExport: Bool, isLoaded: Bool) -> String? {
        if canExport { return nil }
        return isLoaded ? "No activity in this period to share. Choose a longer period." : "Loading your activity"
    }

    static func busiestFooter(points: [TranscriberBarChartPoint], firstDictation: InsightsFirstDictation?,
                              now: Date, calendar: Calendar = .current,
                              unitName: String = InsightsMetric.words.unitName,
                              aggregation: TranscriberBarChartAggregation = .daily) -> (label: String, value: String) {
        if let first = firstDictation {
            let isToday = calendar.isDate(first.day, inSameDayAs: now)
            let label = isToday ? "First dictation today" : "First dictation on \(TranscriberDateFormatting.date(first.day, seenFrom: now, calendar: calendar))"
            let value = first.words == 1 ? "1 word" : "\(first.words.formatted()) words"
            return (label, value)
        }
        if let peak = points.max(by: { $0.value < $1.value }), peak.value > 0 {
            let peakName = busiestPeriod(peak.date, aggregation: aggregation, now: now, calendar: calendar)
            return (peakName.label, "\(peakName.span) · \(TranscriberBarChartLogic.valueText(Int(peak.value).formatted(), unitName: unitName))")
        }
        return ("No activity yet", "")
    }

    /// The word and the dates for one bar of the chart, so a bar that holds a week or a month is
    /// never called a day. A bar's date is the first day it holds.
    private static func busiestPeriod(_ start: Date, aggregation: TranscriberBarChartAggregation,
                                      now: Date, calendar: Calendar) -> (label: String, span: String) {
        func day(_ date: Date) -> String {
            TranscriberDateFormatting.date(date, seenFrom: now, calendar: calendar)
        }
        switch aggregation {
        case .daily:
            return ("Busiest day", day(start))
        case .weekly:
            let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
            return ("Busiest week", "\(day(start)) – \(day(end))")
        case .monthly:
            let parts = calendar.dateComponents([.month, .year], from: start)
            let month = TranscriberDateFormatting.shortMonthNames[min(max((parts.month ?? 1) - 1, 0), 11)]
            let sameYear = calendar.component(.year, from: start) == calendar.component(.year, from: now)
            return ("Busiest month", sameYear ? month : "\(month) \(parts.year ?? 0)")
        }
    }

    static func heatmapDays(_ snapshot: InsightsSnapshot) -> [TranscriberCalendarHeatmapDay] {
        snapshot.dailyActivity.map { TranscriberCalendarHeatmapDay(date: $0.date, value: $0.dictationWords) }
    }

    static func fullDateText(_ date: Date, calendar: Calendar = .current) -> String {
        TranscriberDateFormatting.fullDate(date, calendar: calendar)
    }

    static func firstDictationNotice(_ first: InsightsFirstDictation, now: Date, calendar: Calendar = .current) -> (title: String, message: String) {
        let isToday = calendar.isDate(first.day, inSameDayAs: now)
        let dayText = isToday ? "today" : "on \(fullDateText(first.day, calendar: calendar))"
        let title = "Your first dictation is in \(first.destinationName)"
        let message = "You dictated \(first.words.formatted()) words \(dayText). Dictate again tomorrow to reach a two\u{2011}day streak."
        return (title, message)
    }

    /// A quiet period: nothing in the chosen range while the library holds earlier history, so
    /// the page offers All time instead of repeating empty cards.
    static func hasActivity(_ totals: InsightsTotals) -> Bool {
        totals.dictationSessions > 0 || totals.meetings > 0
    }

    static func quietPeriodNotice(_ snapshot: InsightsSnapshot, range: InsightsRange) -> (title: String, message: String)? {
        let selected = snapshot.selected, life = snapshot.lifetime
        guard range != .allTime, selected.dictationSessions == 0, selected.meetings == 0,
              life.dictationSessions > 0 || life.meetings > 0 else { return nil }
        return ("No activity in these \(rangeLabel(range).lowercased())",
                "You have \(life.meetings.formatted()) \(life.meetings == 1 ? "meeting" : "meetings") and \(life.dictationWords.formatted()) dictated words in All time.")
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
        TranscriberDateFormatting.dayCount(days)
    }

    static func actionSections(range: InsightsRange, metric: InsightsMetric, snapshot: InsightsSnapshot?,
                               firstDictation: InsightsFirstDictation?, refresh: @escaping () -> Void,
                               save: @escaping () -> Void, copyImage: @escaping () -> Void = {},
                               copy: @escaping () -> Void, ask: @escaping () -> Void,
                               openDictations: @escaping () -> Void, setRange: @escaping (InsightsRange) -> Void,
                               setMetric: @escaping (InsightsMetric) -> Void) -> [TranscriberActionSection] {
        var sections: [TranscriberActionSection] = []
        var actions: [TranscriberAction] = [
            TranscriberAction(id: "refresh", title: "Refresh insights", symbol: "arrow.clockwise",
                         isEnabled: snapshot.map { hasActivity($0.lifetime) } != false, perform: refresh),
            TranscriberAction(id: "save-image", title: "Save image", symbol: "arrow.down.to.line",
                         isEnabled: snapshot.map { hasActivity($0.selected) } == true, perform: save),
            TranscriberAction(id: "copy-image", title: "Copy image", symbol: "photo",
                         shortcut: InsightsShortcuts.copyImage, isEnabled: snapshot.map { hasActivity($0.selected) } == true,
                         perform: copyImage),
            TranscriberAction(id: "copy-summary", title: "Copy summary", symbol: "doc.on.doc",
                         shortcut: InsightsShortcuts.copySummary, isEnabled: snapshot.map { hasActivity($0.selected) } == true, perform: copy),
            TranscriberAction(id: "ask", title: "Ask about activity", symbol: "bubble.left.and.text.bubble.right",
                         shortcut: InsightsShortcuts.ask, perform: ask),
        ]
        if firstDictation != nil {
            actions.append(TranscriberAction(id: "open-dictations", title: "Open Dictations", symbol: "waveform", perform: openDictations))
        }
        sections.append(TranscriberActionSection(id: "insights", title: "Insights", actions: actions))
        sections.append(TranscriberActionSection(id: "period", title: "Period", actions: rangeLabels.map { item in
            TranscriberAction(id: "range-\(item.range.rawValue)", title: item.label, symbol: "calendar",
                         isChosen: item.range == range, perform: { setRange(item.range) })
        }))
        sections.append(TranscriberActionSection(id: "metric", title: "Daily activity", actions: InsightsMetric.allCases.map { item in
            TranscriberAction(id: "metric-\(item.rawValue)", title: item.label, symbol: item == .words ? "waveform" : "person.wave.2",
                         isChosen: item == metric, perform: { setMetric(item) })
        }))
        return sections
    }
}

/// The keyboard shortcuts the Insights footer and panel share.
enum InsightsShortcuts {
    static let copySummary = TranscriberShortcut("c", .command)
    static let copyImage = TranscriberShortcut("c", [.command, .shift])
    static let ask = TranscriberShortcut("j", .command)
    static let actions = TranscriberShortcut("k", .command)
}

// MARK: - 6. Insights VIEW
struct InsightsView: View {
    let initialSection: InsightsSection
    /// One badge per achievement track, and the badge whose detail card is open.
    let achievements: [Achievement]
    @Binding var detail: Achievement?
    /// The support asks the detail card still shows, and what a click on one does.
    let supportActions: [ContributionMilestoneAction]
    let onSupport: (ContributionMilestoneAction) -> Void
    let loadSnapshot: (InsightsRange) async throws -> InsightsSnapshot
    /// Answers with the saved figures first and newer ones behind them. It takes the place of
    /// `loadSnapshot` when it is set.
    let loadFigures: ((InsightsRange) -> AsyncThrowingStream<InsightsFigures, Error>)?
    let loadCuriosity: (InsightsRange, Date) async throws -> Double?
    let onBack: () -> Void
    let onAsk: () -> Void
    let onOpenDictations: () -> Void
    private var canExport: Bool {
        snapshot.map { InsightsPageLogic.hasActivity($0.selected) && $0.range == range } == true
    }

    /// The chosen period, kept for the next visit.
    @AppStorage(InsightsPageLogic.rangePreferenceKey) private var range: InsightsRange = .thirtyDays
    @State private var metric: InsightsMetric
    /// The day a press on Daily activity keeps open, cleared with its period.
    @State private var pinnedDay: Date?
    /// The month page the streak calendar shows in a paged range.
    @State private var streakPageIndex = 0
    @State private var snapshot: InsightsSnapshot?
    @State private var errorMessage: String?
    @State private var loadGeneration = 0
    @State private var isRefreshing = false
    /// True while the figures on screen are saved ones and newer ones are being worked out.
    @State private var isUpdating = false
    @State private var showsCuriosities = false
    /// The cards whose fold row is open.
    @State private var openBreakdowns: Set<InsightsBreakdownCard> = []
    @State private var initialScrollGate = InsightsInitialScrollGate()
    @State private var panel = TranscriberActionPanelState()
    @State private var cardsMenuOpen = false
    @State private var itemMenuOpen = false
    @StateObject private var layoutSession: InsightsLayoutSession
    @StateObject private var dragSession: InsightsDragSession
    @FocusState private var focusedCard: InsightsCard?
    @State private var toast: String?
    @State private var toastActionLabel: String?
    @State private var toastAction: () -> Void = {}
    @State private var toastGeneration = 0
    /// The width the scroll view gives its content, narrower than the page when a scroll bar shows.
    @State private var viewportWidth: CGFloat?
    /// Reports where the header bar and the cards stand, for the layout tests.
    private let onLayout: ((String, CGRect) -> Void)?
    /// Where Copy image puts the picture. A test hands in its own, never the person's.
    private let pasteboard: NSPasteboard
    /// The moment the date range ends on before the first figures arrive.
    private let clock: () -> Date
    /// Keeps the counts of one test's page apart from pages other tests draw at the same time.
    private let counterScope: String
    /// A bar the render harness shows as hovered, since a screenshot has no pointer.
    private let restingHoverIndex: Int?
    private let restingInteraction: InsightsRestingInteraction?
    /// Card controls a reference picture shows under its pointer. This is not page state.
    private let restingCardHover: InsightsCard?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        initialSection: InsightsSection,
        achievements: [Achievement] = [],
        detail: Binding<Achievement?> = .constant(nil),
        supportActions: [ContributionMilestoneAction] = [],
        onSupport: @escaping (ContributionMilestoneAction) -> Void = { _ in },
        loadSnapshot: @escaping (InsightsRange) async throws -> InsightsSnapshot,
        loadFigures: ((InsightsRange) -> AsyncThrowingStream<InsightsFigures, Error>)? = nil,
        loadCuriosity: @escaping (InsightsRange, Date) async throws -> Double?,
        onBack: @escaping () -> Void,
        onAsk: @escaping () -> Void = {},
        onOpenDictations: @escaping () -> Void = {},
        restingPinnedDay: Date? = nil,
        restingOpenBreakdowns: Set<InsightsBreakdownCard> = [],
        restingHoverIndex: Int? = nil,
        restingRange: InsightsRange? = nil,
        restingInteraction: InsightsRestingInteraction? = nil,
        restingCardHover: InsightsCard? = nil,
        restingDrag: InsightsDragRestingState? = nil,
        clock: @escaping () -> Date = Date.init,
        counterScope: String = "",
        onLayout: ((String, CGRect) -> Void)? = nil,
        pasteboard: NSPasteboard = .general,
        layoutStore: InsightsLayoutStore = InsightsLayoutStore()
    ) {
        self.onLayout = onLayout
        self.pasteboard = pasteboard
        _layoutSession = StateObject(wrappedValue: InsightsLayoutSession(store: layoutStore))
        _dragSession = StateObject(wrappedValue: InsightsDragSession(resting: restingDrag))
        self.restingCardHover = restingCardHover
        _range = AppStorage(wrappedValue: restingRange ?? .thirtyDays, InsightsPageLogic.rangePreferenceKey)
        self.initialSection = initialSection
        self.achievements = achievements
        _detail = detail
        self.supportActions = supportActions
        self.onSupport = onSupport
        self.loadSnapshot = loadSnapshot
        self.loadFigures = loadFigures
        self.loadCuriosity = loadCuriosity
        self.onBack = onBack
        self.onAsk = onAsk
        self.onOpenDictations = onOpenDictations
        self.clock = clock
        self.counterScope = counterScope
        _metric = State(initialValue: initialSection == .meetings ? .meetings : .words)
        // A day the render harness shows pinned, since a screenshot cannot press a bar.
        _pinnedDay = State(initialValue: restingPinnedDay)
        self.restingHoverIndex = restingHoverIndex
        self.restingInteraction = restingInteraction
        _openBreakdowns = State(initialValue: restingOpenBreakdowns)
    }

    private var actionRoot: [TranscriberActionSection] {
        var sections = InsightsPageLogic.actionSections(
            range: range, metric: metric, snapshot: snapshot,
            firstDictation: snapshot?.firstDictation,
            refresh: { isRefreshing = true; loadGeneration += 1 },
            save: { saveImage() },
            copyImage: { copyImage() },
            copy: { copySummary() },
            ask: { onAsk() },
            openDictations: { onOpenDictations() },
            setRange: { newRange in selectRange(newRange) },
            setMetric: { newMetric in metric = newMetric }
        )
        let available = snapshot.map {
            availableCards($0, range: range, achievements: achievements, canExport: canExport)
        } ?? []
        sections.append(contentsOf: cardMenuSections(layout: layoutSession.layout, available: available))
        return sections
    }

    var body: some View {
        GeometryReader { proxy in
            let narrow = InsightsPageLogic.isNarrow(detailWidth: proxy.size.width)
            let tight = InsightsPageLogic.isTight(detailWidth: proxy.size.width)
            VStack(spacing: 0) {
                // The action bar is the page's only header row, so it closes itself with its rule.
                actionBar
                ScrollViewReader { scrollProxy in
                    ScrollView {
                        InsightsCards(inputs: cardsInputs(narrow: narrow, tight: tight, detailHeight: proxy.size.height),
                                      counterScope: counterScope) { inputs in
                            cards(inputs)
                        }
                        .equatable()
                        .padding(.top, InsightsPageMetrics.contentTop)
                        .padding(.bottom, InsightsPageMetrics.contentBottom)
                        // One column on a wide window, so the charts keep their shape.
                        .padding(.leading, InsightsPageLogic.sidePaddings(detailWidth: proxy.size.width, viewportWidth: viewportWidth).leading)
                        .padding(.trailing, InsightsPageLogic.sidePaddings(detailWidth: proxy.size.width, viewportWidth: viewportWidth).trailing)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { viewportWidth = $0 }
                    }
                    .sheet(item: $detail) { badge in
                        AchievementCard(badge: badge, supportActions: supportActions, onSupport: onSupport,
                                        onDismiss: { detail = nil },
                                        onPrimary: {
                                            detail = nil
                                            saveImage()
                                        },
                                        primaryUnavailable: InsightsPageLogic.shareUnavailableReason(
                                            canExport: canExport, isLoaded: snapshot != nil && !isRefreshing))
                    }
                    .task(id: loadGeneration) { await refresh() }
                    // Wait for the loaded stack to register its anchors before navigating to a badge.
                    .onChange(of: snapshot != nil) { _, loaded in
                        guard initialSection != .words, initialScrollGate.consume(hasSnapshot: loaded) else { return }
                        let inputs = cardsInputs(narrow: narrow, tight: tight, detailHeight: proxy.size.height)
                        if reduceMotion {
                            scrollToInitialSection(scrollProxy, inputs: inputs)
                        } else {
                            withAnimation(TranscriberMotion.reveal) {
                                scrollToInitialSection(scrollProxy, inputs: inputs)
                            }
                        }
                    }
                    .onChange(of: layoutSession.layout) { previous, current in
                        guard let card = card(for: initialSection),
                              !previous.hidden.contains(card), current.hidden.contains(card) else { return }
                        scrollProxy.scrollTo(InsightsOverviewAnchor(), anchor: .top)
                    }
                }
            }
            .background(TranscriberTheme.backgroundBase.ignoresSafeArea())
            .background(
                InsightsLayoutUndoKeyMonitor(
                    isActive: !panel.isOpen && !cardsMenuOpen && !itemMenuOpen && !keysSuspended,
                    canUndo: layoutSession.canUndo,
                    canRedo: layoutSession.canRedo,
                    undo: { layoutSession.undo() },
                    redo: { layoutSession.redo() }
                )
                .frame(width: 0, height: 0)
            )
            .onDisappear {
                if dragSession.isActive { dragSession.finish(keep: false) }
                layoutSession.detach()
            }
            .overlay(alignment: .topTrailing) {
                // Under the header bar, so the panel drops from the Actions button.
                if panel.isOpen { panelOverlay.padding(.top, rem(TranscriberActionBar.height)) }
            }
            .overlay {
                keyboardShortcuts
            }
            .transcriberKeyMonitor(isActive: true) { command, focus in
                handleKey(command, focus: focus)
            }
        }
    }

    /// Everything under the action bar, inside the side paddings.
    private func cards(_ inputs: InsightsCardsInputs) -> some View {
        VStack(alignment: .leading, spacing: inputs.cardGap) {
            // The overview row keeps the range in reach through the loading, error and
            // empty states, so the page never jumps when the first figures arrive.
            if let snapshot = inputs.snapshot {
                overview(inputs)
                content(snapshot, inputs: inputs)
                // The privacy note closes the page under its last card.
                if InsightsPageLogic.hasActivity(snapshot.lifetime) { privacyNote }
            } else if let errorMessage = inputs.errorMessage {
                // The overview row keeps Refresh, as it does over loaded figures.
                overview(inputs)
                errorState(errorMessage)
                privacyNote
            } else {
                overview(inputs)
                loadingState(inputs: inputs)
            }
        }
    }

    /// What the cards draw from, as this pass of the page sees it.
    private func cardsInputs(narrow: Bool, tight: Bool, detailHeight: CGFloat) -> InsightsCardsInputs {
        // Only the first-use message stands in the free height. Any other page stays still while the
        // window changes its height.
        let isEmpty = snapshot.map { !InsightsPageLogic.hasActivity($0.lifetime) } ?? false
        let layout = layoutSession.layout
        let available = snapshot.map {
            availableCards($0, range: range, achievements: achievements, canExport: canExport)
        } ?? []
        let rows = layout.packedRows(available: available, narrow: narrow)
        let appsShareRow = rows.contains { $0.count == 2 && $0.contains(.apps) }
        let modelsShareRow = rows.contains { $0.count == 2 && $0.contains(.models) }
        return InsightsCardsInputs(
            snapshot: snapshot, errorMessage: errorMessage, range: range, metric: metric,
            layout: layout, focusedCard: focusedCard,
            draggedCard: dragSession.activeCard, dropTarget: dragSession.dropTarget,
            narrow: narrow, tight: tight, cardGap: cardGap, freeHeight: isEmpty ? freeHeight(detailHeight) : 0,
            modelTight: tight || InsightsPageLogic.isModelTight(pageWidth: viewportWidth),
            modelColumnWidth: snapshot.map { modelColumnWidth($0, narrow: narrow, sharesRow: modelsShareRow) }
                ?? InsightsPageMetrics.modelLabelWidth,
            appColumnWidth: snapshot.map { appColumnWidth($0, narrow: narrow, sharesRow: appsShareRow) }
                ?? InsightsPageMetrics.rowLabelWidth,
            wordsColumns: (viewportWidth ?? 0) >= InsightsPageMetrics.wordsColumnsBreakpoint,
            zoom: TranscriberTheme.zoom.factor, day: Calendar.current.startOfDay(for: clock()),
            openBreakdowns: openBreakdowns, pinnedDay: pinnedDay, streakPageIndex: streakPageIndex,
            achievements: achievements, canExport: canExport, isRefreshing: isRefreshing, isUpdating: isUpdating,
            showsCuriosities: showsCuriosities, reduceMotion: reduceMotion,
            restingHoverIndex: restingHoverIndex, restingInteraction: restingInteraction,
            initialSection: initialSection, reportsLayout: onLayout != nil)
    }

    // MARK: - 6a. Page geometry

    /// The gap between two cards, which narrows with the page. Already scaled by the zoom.
    private var cardGap: CGFloat { TranscriberFluidLength.cardGap.points(width: viewportWidth ?? 0) }

    /// The height under the overview row, where the first-use message sits centred.
    private func freeHeight(_ detailHeight: CGFloat) -> CGFloat {
        max(InsightsPageMetrics.errorHeight,
            detailHeight - rem(TranscriberActionBar.height) - InsightsPageMetrics.contentTop - InsightsPageMetrics.overviewHeight
                - cardGap - InsightsPageMetrics.contentBottom)
    }

    /// The period choice as the shared chip face beside the date range, so every period stays
    /// one click away without a row of segments competing with the figures.
    private var rangePicker: some View {
        let ranges = InsightsRange.allCases
        return TranscriberMenuTrigger(
            itemID: "insights.range",
            title: "Time range",
            sections: [TranscriberActionSection(id: "range", actions: ranges.map { item in
                TranscriberAction(id: "range-\(item.rawValue)", title: InsightsPageLogic.rangeLabel(item), symbol: "",
                                  mark: item == range ? .on : .off) { selectRange(item) }
            }, kind: .radio)],
            keepsSectionTitles: true,
            selectedID: "range-\(range.rawValue)",
            help: "Time range",
            variant: .list
        ) {
            TranscriberScopeChipLabel(title: InsightsPageLogic.rangeLabel(range))
                .transcriberScopeChip()
        }
        .fixedSize()
        .accessibilityLabel("Time range")
    }

    private func selectRange(_ newValue: InsightsRange) {
        guard newValue != range else { return }
        range = newValue
        pinnedDay = nil
        if panel.isOpen { panel.close() }
        loadGeneration += 1
    }

    private func cardMenuSections(layout: InsightsCardLayout,
                                  available: Set<InsightsCard>) -> [TranscriberActionSection] {
        InsightsCardEditing.menuSections(
            layout: layout,
            available: available,
            canUndo: layoutSession.canUndo,
            canRedo: layoutSession.canRedo,
            toggle: { toggleCard($0) },
            undo: { layoutSession.undo() },
            redo: { layoutSession.redo() },
            reset: { layoutSession.reset() }
        )
    }

    /// The same Cards trigger fits beside the wide actions and as a glyph in the tightest row.
    private func cardsButton(_ inputs: InsightsCardsInputs, glyphOnly: Bool) -> some View {
        let available = inputs.snapshot.map {
            availableCards($0, range: inputs.range, achievements: inputs.achievements, canExport: inputs.canExport)
        } ?? []
        return TranscriberMenuTrigger(
            itemID: "insights.cards",
            title: "Cards",
            sections: cardMenuSections(layout: inputs.layout, available: available),
            keepsSectionTitles: true,
            placeholder: "Search cards…",
            queryLabel: "Search cards",
            help: "Show, hide and arrange cards",
            onOpen: { cardsMenuOpen = true },
            onClose: { cardsMenuOpen = false },
            kind: .secondary,
            alignsTrailing: true
        ) {
            Group {
                if glyphOnly {
                    TranscriberIcon(.cards, size: TranscriberTheme.glyphSmall)
                        .frame(width: InsightsPageMetrics.saveButtonHeight)
                } else {
                    TranscriberButtonLabel("Cards", leading: .cards, trailing: .caretDown)
                }
            }
        }
        .fixedSize()
        .accessibilityIdentifier("insights.cards")
    }

    private var refreshButton: some View { refreshControl(glyphOnly: false) }

    private var refreshGlyphButton: some View { refreshControl(glyphOnly: true) }

    private func refreshControl(glyphOnly: Bool) -> some View {
        Button {
            guard !isRefreshing else { return }
            isRefreshing = true
            loadGeneration += 1
        } label: {
            Group {
                if glyphOnly {
                    TranscriberIcon(.arrowClockwise, size: TranscriberTheme.glyphSmall)
                        .frame(width: InsightsPageMetrics.saveButtonHeight)
                } else {
                    Text("Refresh")
                        .font(TranscriberTheme.captionMedium())
                        .padding(.horizontal, InsightsPageMetrics.saveButtonPadding)
                }
            }
                // The spinner takes the label's place, so the button keeps its width.
                .opacity(isRefreshing ? 0 : 1)
                .overlay {
                    if isRefreshing {
                        // The native control has fixed sizes, so it is scaled into the glyph frame.
                        ProgressView()
                            .controlSize(.small)
                            .scaleEffect(TranscriberTheme.zoom.factor)
                            .frame(width: TranscriberTheme.glyphSmall, height: TranscriberTheme.glyphSmall)
                    }
                }
            .frame(minHeight: InsightsPageMetrics.saveButtonHeight)
        }
        .buttonStyle(.transcriber(.secondary))
        .fixedSize()
        .disabled(isRefreshing || snapshot.map { InsightsPageLogic.hasActivity($0.lifetime) } == false)
        .help(isRefreshing ? "Refreshing local insights" : "Refresh local insights")
        .accessibilityLabel(isRefreshing ? "Refreshing local insights" : "Refresh local insights")
    }

    // MARK: - 6b. Content

    @ViewBuilder
    private func content(_ data: InsightsSnapshot, inputs: InsightsCardsInputs) -> some View {
        if let errorMessage = inputs.errorMessage {
            // A calm card: the read can be tried again and nothing on this Mac is lost.
            TranscriberNotice(style: .info, presentation: .outcome,
                              title: "Couldn't refresh",
                              message: "Showing the previous results.",
                              glyph: .warning,
                              actionTitle: "Try again",
                              action: { loadGeneration += 1 },
                              help: errorMessage)
        }
        if !InsightsPageLogic.hasActivity(data.lifetime) {
            // One button, as every empty page has. Start meeting stands in the sidebar beside it
            // with the same key.
            TranscriberEmptyState(symbol: "chart.bar", title: "No activity yet",
                                  detail: "Dictate or record a meeting to see activity here.") {
                Button(action: onOpenDictations) {
                    Text("Open Dictations")
                        .font(TranscriberTheme.captionSemibold())
                        .padding(.horizontal, TranscriberTheme.spacing12)
                        .frame(minHeight: TranscriberTheme.controlHeight)
                }
                .buttonStyle(.transcriber(.primary))
            }
            .frame(maxWidth: .infinity, minHeight: inputs.freeHeight)
        } else {
            if let quiet = InsightsPageLogic.quietPeriodNotice(data, range: inputs.range) {
                // A quiet range is a choice of period and reports no fault, so it takes the raised card.
                TranscriberNotice(style: .neutral, presentation: .panel, title: quiet.title, message: quiet.message,
                                  actionTitle: "Show all time", action: { selectRange(.allTime) })
            } else if let first = data.firstDictation {
                firstDictationNotice(first, now: data.generatedAt)
            }
            cardRows(data, inputs: inputs)
        }
    }

    /// Cards this snapshot can draw. Notices and the first-use page keep their own places, while
    /// the person's order and hidden names apply to every card that remains.
    private func availableCards(_ data: InsightsSnapshot, range: InsightsRange,
                                achievements: [Achievement], canExport: Bool) -> Set<InsightsCard> {
        guard InsightsPageLogic.hasActivity(data.lifetime) else { return [] }
        var cards: Set<InsightsCard> = []
        if InsightsPageLogic.quietPeriodNotice(data, range: range) == nil {
            cards.formUnion([.periodTotals, .dailyActivity, .streak])
            if data.firstDictation == nil {
                cards.formUnion([.apps, .meetingTypes])
                if !data.modelUsage.isEmpty { cards.insert(.models) }
                if data.cotypist != nil { cards.insert(.typingSuggestions) }
            } else {
                cards.insert(.apps)
                if data.cotypist != nil { cards.insert(.typingSuggestions) }
            }
        }
        if !achievements.isEmpty { cards.insert(.achievements) }
        if canExport && data.firstDictation == nil {
            cards.formUnion([.words, .curiosities])
            if range != .allTime { cards.insert(.allTimeTotals) }
        }
        return cards
    }

    @ViewBuilder
    private func cardRows(_ data: InsightsSnapshot, inputs: InsightsCardsInputs) -> some View {
        let available = availableCards(data, range: inputs.range,
                                       achievements: inputs.achievements, canExport: inputs.canExport)
        let visible = inputs.layout.shown.filter { available.contains($0) }
        let rows = inputs.layout.packedRows(available: available, narrow: inputs.narrow)
        if rows.isEmpty, !available.isEmpty {
            emptyCardState(inputs)
        } else {
            InsightsCardFlowLayout(cards: visible, narrow: inputs.narrow, gap: inputs.cardGap) {
                ForEach(visible, id: \.self) { card in
                    let lone = rows.first { $0.contains(card) }?.count == 1
                    editableCard(card, data: data, inputs: inputs, lone: lone)
                        // The layout reads the order of its direct children, so the held card is raised here.
                        .zIndex(inputs.draggedCard == card ? 1 : 0)
                }
            }
            .environment(\.insightsAppColumnWidth, inputs.appColumnWidth)
            .environment(\.transcriberDonutLegendRowHeight,
                         inputs.narrow ? nil : InsightsPageMetrics.breakdownRowMinHeight)
        }
    }

    @ViewBuilder
    private func cardView(_ card: InsightsCard, data: InsightsSnapshot, inputs: InsightsCardsInputs,
                          lone: Bool, actions: InsightsCardEditingActions) -> some View {
        switch card {
        case .periodTotals:
            periodStrip(data, narrow: inputs.narrow)
        case .dailyActivity:
            dailyActivityCard(data, narrow: inputs.narrow)
                .modifier(InsightsLayoutReport(id: "chart", report: onLayout))
                .id(inputs.initialSection == .meetings ? InsightsSection.meetings : InsightsSection.words)
        case .streak:
            streaksCard(data, narrow: inputs.narrow || lone)
                .overlayPreferenceValue(TranscriberCalendarHeatmapGridKey.self) { grid in
                    // Only a layout test asks where the loaded grid stands.
                    if onLayout != nil { atCalendarGrid(grid) { _ in Color.clear } }
                }
                .modifier(InsightsLayoutReport(id: "streak", report: onLayout))
                .id(InsightsSection.streak)
        case .apps:
            appBreakdownCard(data, tight: inputs.tight,
                             stretches: data.firstDictation == nil
                                 && inputs.openBreakdowns.isDisjoint(with: [.apps, .meetingTypes]))
        case .meetingTypes:
            meetingTypeCard(data, tight: inputs.tight,
                            stretches: inputs.openBreakdowns.isDisjoint(with: [.apps, .meetingTypes]))
        case .models:
            modelBreakdownCard(data, inputs: inputs,
                               stretches: !inputs.openBreakdowns.contains(.models))
        case .typingSuggestions:
            typingCard(data, narrow: inputs.narrow,
                       stretches: data.firstDictation == nil && !inputs.openBreakdowns.contains(.models))
        case .achievements:
            AchievementGallery(badges: inputs.achievements, narrow: inputs.narrow,
                               restingTile: inputs.restingInteraction?.tile) { detail = $0 }
                .id(InsightsSection.achievements)
        case .words:
            wordsCard(data, columns: inputs.wordsColumns)
        case .allTimeTotals:
            lifetimeStrip(data, narrow: inputs.narrow)
        case .curiosities:
            curiosities(data, actions: actions)
        }
    }

    private func editableCard(_ card: InsightsCard, data: InsightsSnapshot,
                              inputs: InsightsCardsInputs, lone: Bool) -> some View {
        let actions = editingActions(for: card, inputs: inputs)
        return InsightsEditableCard(
            card: card,
            inputs: inputs,
            lone: lone,
            restingHover: restingCardHover == card,
            focusedCard: $focusedCard,
            actions: actions,
            dragSession: dragSession
        ) {
            cardView(card, data: data, inputs: inputs, lone: lone, actions: actions)
        }
    }

    private func editingActions(for card: InsightsCard,
                                inputs: InsightsCardsInputs) -> InsightsCardEditingActions {
        InsightsCardEditingActions(
            move: { offset in moveCard(card, by: offset) },
            hide: { setCardHidden(card, true) },
            sections: {
                InsightsCardEditing.cardSections(layout: inputs.layout, card: card,
                                                 move: { card, offset in moveCard(card, by: offset) },
                                                 hide: { card in setCardHidden(card, true) })
            },
            dragChanged: { translation in dragChanged(card, translation: translation) },
            dragEnded: { dragEnded(card) },
            menuOpened: { itemMenuOpen = true },
            menuClosed: { itemMenuOpen = false }
        )
    }

    private func emptyCardState(_ inputs: InsightsCardsInputs) -> some View {
        let title = inputs.layout.shown.isEmpty ? "All cards are hidden" : "No cards to show in this period"
        return TranscriberEmptyState(
            symbol: "cards",
            title: title,
            detail: "Use Cards to choose which cards appear."
        ) {
            cardsButton(inputs, glyphOnly: false)
        }
        .frame(maxWidth: .infinity, minHeight: InsightsPageMetrics.errorHeight)
    }

    private func card(for section: InsightsSection) -> InsightsCard? {
        switch section {
        case .streak: return .streak
        case .words, .meetings: return .dailyActivity
        case .pace: return .periodTotals
        case .achievements: return .achievements
        }
    }

    /// A hidden or unavailable destination leaves the page at its Overview rather than at a
    /// scroll anchor that no card carries.
    private func scrollToInitialSection(_ proxy: ScrollViewProxy, inputs: InsightsCardsInputs) {
        guard let card = card(for: inputs.initialSection) else { return }
        let available = inputs.snapshot.map {
            availableCards($0, range: inputs.range, achievements: inputs.achievements, canExport: inputs.canExport)
        } ?? []
        if inputs.layout.hidden.contains(card) || !available.contains(card) {
            proxy.scrollTo(InsightsOverviewAnchor(), anchor: .top)
        } else {
            proxy.scrollTo(inputs.initialSection, anchor: .top)
        }
    }

    private func moveCard(_ card: InsightsCard, by offset: Int) {
        guard !layoutSession.isInteracting else { return }
        let current = layoutSession.layout
        let next = current.moving(card, by: offset)
        guard next != current else { return }
        withAnimation(TranscriberMotion.animation(TranscriberMotion.navigation, reduceMotion: reduceMotion)) {
            layoutSession.commit(next)
        }
    }

    private func toggleCard(_ card: InsightsCard) {
        setCardHidden(card, !layoutSession.layout.hidden.contains(card))
    }

    private func setCardHidden(_ card: InsightsCard, _ hidden: Bool) {
        guard !layoutSession.isInteracting else { return }
        let current = layoutSession.layout
        guard current.hidden.contains(card) != hidden else { return }
        let next = hidden ? current.hiding(card) : current.showing(card)
        layoutSession.commit(next)
        if hidden {
            if focusedCard == card { focusedCard = nil }
            showToast("Hidden \(card.title)", actionLabel: "Undo") {
                layoutSession.undo()
            }
        }
    }

    private func dragChanged(_ card: InsightsCard, translation: CGSize) {
        if dragSession.activeCard == nil {
            layoutSession.beginInteraction()
            dragSession.begin(card: card, commit: { source, target, after in
                let current = self.layoutSession.layout
                let next = current.moving(source, relativeTo: target, after: after)
                guard next != current else { return false }
                self.layoutSession.commitDuringInteraction(next)
                return true
            }, end: { keep in
                self.layoutSession.endInteraction(keep: keep)
            })
            if dragSession.activeCard == nil { layoutSession.endInteraction(keep: false) }
        }
        guard dragSession.activeCard == card else { return }
        dragSession.update(card: card, translation: translation)
    }

    private func dragEnded(_ card: InsightsCard) {
        guard dragSession.activeCard == card else { return }
        dragSession.finish(keep: true)
    }

    /// One row, or the range under the title and the actions under it when a narrow window cannot
    /// hold the row whole. A narrow pane keeps its actions on the second line and never adds a third.
    private func overview(_ inputs: InsightsCardsInputs) -> some View {
        let data = inputs.snapshot
        let title = Text("Overview")
            .font(TranscriberTheme.title3())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .fixedSize()
        let dates = Text(InsightsPageLogic.dateRangeLabel(range: range, now: data?.generatedAt ?? clock(),
                                                          activity: data?.dailyActivity ?? [], calendar: .current))
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .fixedSize()
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: InsightsPageMetrics.overviewGap) {
                title
                dates
                rangePicker
                Spacer()
                cardsButton(inputs, glyphOnly: false)
                refreshButton
                copyImageButton(glyphOnly: false)
                copySummaryButton(glyphOnly: false)
            }
            // The same row with Copy image as its glyph, before anything moves to a second line.
            HStack(alignment: .center, spacing: InsightsPageMetrics.overviewGap) {
                title
                dates
                rangePicker
                Spacer()
                cardsButton(inputs, glyphOnly: false)
                refreshButton
                copyImageButton(glyphOnly: true)
                copySummaryButton(glyphOnly: false)
            }
            // Dates that name two years are wider, so Refresh gives up its word as well.
            HStack(alignment: .center, spacing: InsightsPageMetrics.overviewGap) {
                title
                dates
                rangePicker
                Spacer()
                cardsButton(inputs, glyphOnly: true)
                refreshGlyphButton
                copyImageButton(glyphOnly: true)
                copySummaryButton(glyphOnly: false)
            }
            // A narrower pane puts the actions under the title, dates and period chip.
            VStack(alignment: .leading, spacing: InsightsPageMetrics.overviewGap) {
                HStack(alignment: .firstTextBaseline, spacing: InsightsPageMetrics.overviewGap) {
                    title
                    dates
                    rangePicker
                }
                HStack(spacing: InsightsPageMetrics.overviewGap) {
                    cardsButton(inputs, glyphOnly: false)
                    refreshButton
                    copyImageButton(glyphOnly: true)
                    copySummaryButton(glyphOnly: false)
                }
            }
            // The tightest window keeps two lines by shortening the actions to glyphs.
            VStack(alignment: .leading, spacing: InsightsPageMetrics.overviewGap) {
                HStack(alignment: .firstTextBaseline, spacing: InsightsPageMetrics.overviewGap) {
                    title
                    dates
                }
                HStack(spacing: InsightsPageMetrics.overviewGap) {
                    rangePicker
                    cardsButton(inputs, glyphOnly: true)
                    refreshGlyphButton
                    copyImageButton(glyphOnly: true)
                    copySummaryButton(glyphOnly: true)
                }
            }
        }
        .frame(minHeight: InsightsPageMetrics.overviewHeight)
        .accessibilityElement(children: .contain)
        .id(InsightsOverviewAnchor())
    }

    private func copySummaryButton(glyphOnly: Bool) -> some View {
        Button { copySummary() } label: {
            Group {
                if glyphOnly {
                    TranscriberIcon(.copy, size: TranscriberTheme.glyphSmall)
                        .frame(width: InsightsPageMetrics.saveButtonHeight)
                } else {
                    Text("Copy summary")
                        .font(TranscriberTheme.captionMedium())
                        .padding(.horizontal, InsightsPageMetrics.saveButtonPadding)
                }
            }
            .frame(minHeight: InsightsPageMetrics.saveButtonHeight)
        }
        .buttonStyle(.transcriber(.secondary))
        .fixedSize()
        .disabled(!canExport)
        .help("Copy a text summary of this period (\(InsightsShortcuts.copySummary.label))")
        .accessibilityLabel("Copy summary")
    }

    private func copyImageButton(glyphOnly: Bool) -> some View {
        Button { copyImage() } label: {
            Group {
                if glyphOnly {
                    TranscriberIcon(.image, size: TranscriberTheme.glyphSmall)
                        .frame(width: InsightsPageMetrics.saveButtonHeight)
                } else {
                    Text("Copy image")
                        .font(TranscriberTheme.captionMedium())
                        .padding(.horizontal, InsightsPageMetrics.saveButtonPadding)
                }
            }
            .frame(minHeight: InsightsPageMetrics.saveButtonHeight)
        }
        .buttonStyle(.transcriber(.secondary))
        .fixedSize()
        .disabled(!canExport)
        .help("Copy an image of your aggregate figures (\(InsightsShortcuts.copyImage.label))")
        .accessibilityLabel("Copy image")
    }

    private func periodStrip(_ data: InsightsSnapshot, narrow: Bool, reports: Bool = true) -> some View {
        TranscriberStatStrip(
            items: InsightsPageLogic.periodItems(data),
            size: narrow ? .compact : .regular,
            layout: .cells,
            accessibilityLabel: "Period totals"
        )
        .modifier(InsightsLayoutReport(id: "strip", report: reports ? onLayout : nil))
        .id(InsightsSection.pace)
    }

    private func panelTitle(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.paneTitle())
            .foregroundStyle(TranscriberTheme.textPrimary)
            .lineLimit(1)
    }

    private func panelCaption(_ text: String) -> some View {
        Text(text)
            .font(TranscriberTheme.captionMedium())
            .foregroundStyle(TranscriberTheme.textSecondary)
    }

    private func dailyActivityCard(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        let points = InsightsPageLogic.chartPoints(snapshot: data, range: range, metric: metric)
        let aggregation = InsightsPageLogic.chartAggregation(for: range)
        let subtitle = metric.subtitle(per: aggregation)
        let footer = InsightsPageLogic.busiestFooter(points: points, firstDictation: data.firstDictation,
                                                     now: data.generatedAt, unitName: metric.unitName,
                                                     aggregation: aggregation)
        let padding = InsightsPageMetrics.cardPadding
        let picker = TranscriberSegmentedControl(
            options: InsightsMetric.allCases,
            selection: $metric,
            accessibilityLabel: "Activity metric",
            selectedKind: .tinted,
            size: .control(.regular),
            title: { $0.label }
        )
        return TranscriberCard(style: .raised, inset: padding) {
            VStack(alignment: .leading, spacing: 0) {
                // The subtitle stands on the title line, and moves under it only when that line is full.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: TranscriberTheme.spacing8) {
                        panelTitle("Daily activity")
                        panelCaption(subtitle).fixedSize()
                        Spacer(minLength: TranscriberTheme.spacing8)
                        picker
                    }
                    VStack(alignment: .leading, spacing: InsightsPageMetrics.subtitleTop) {
                        HStack(alignment: .center) {
                            panelTitle("Daily activity")
                            Spacer()
                            picker
                        }
                        panelCaption(subtitle)
                    }
                }
                TranscriberBarChart(
                    points: points,
                    plotHeight: TranscriberChartMetrics.plotHeight,
                    accessibilityLabel: "\(subtitle) chart",
                    emptyMessage: metric == .words ? "No dictation words in this period yet." : "No meetings in this period yet.",
                    unitName: metric.unitName,
                    ramp: metric == .words ? .heat : .cool,
                    pinned: $pinnedDay,
                    restingIndex: restingHoverIndex
                )
                .padding(.top, InsightsPageMetrics.chartTop)
                Spacer(minLength: InsightsPageMetrics.footerClearance)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: InsightsPageMetrics.footerGap) {
                        dailyFooterLead(footer)
                        Spacer(minLength: 0)
                        dailyFooterTrail(data, metric: metric)
                    }
                    VStack(alignment: .leading, spacing: InsightsPageMetrics.footerGap) {
                        // Stacked, the label and the value take a line each and keep it, so the
                        // footer's height follows its form and not the width of the day's text.
                        // The loading shapes then keep the height the figures arrive at.
                        dailyFooterStackedLead(footer)
                        dailyFooterTrail(data, metric: metric)
                            .padding(.leading, InsightsPageMetrics.footerTextInset)
                    }
                }
                .frame(minHeight: InsightsPageMetrics.footerHeight)
            }
            .frame(minHeight: TranscriberChartMetrics.chartCardHeight - padding * 2, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func dailyFooterLead(_ footer: (label: String, value: String)) -> some View {
        HStack(spacing: InsightsPageMetrics.footerGap) {
            TranscriberIcon(.chartBar, size: InsightsPageMetrics.footerGlyphSize)
                .foregroundStyle(TranscriberTheme.textSecondary)
            panelCaption(footer.label)
            if !footer.value.isEmpty {
                Text(footer.value)
                    .font(TranscriberTheme.captionSemibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .contentTransition(.numericText())
            }
        }
    }

    /// The lead of a stacked footer: the label on one line and the value on the next, each kept
    /// to its line, so a longer day never adds a line the loading shapes do not have.
    private func dailyFooterStackedLead(_ footer: (label: String, value: String)) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: InsightsPageMetrics.footerGap) {
                TranscriberIcon(.chartBar, size: InsightsPageMetrics.footerGlyphSize)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                panelCaption(footer.label)
                    .lineLimit(1)
            }
            if !footer.value.isEmpty {
                Text(footer.value)
                    .font(TranscriberTheme.captionSemibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .help(footer.value)
                    .padding(.leading, InsightsPageMetrics.footerTextInset)
            }
        }
    }

    @ViewBuilder
    private func dailyFooterTrail(_ data: InsightsSnapshot, metric: InsightsMetric) -> some View {
        if pinnedDay == nil {
            panelCaption(InsightsPageLogic.activeDaysCaption(active: InsightsPageLogic.activeDays(data.dailyActivity, metric: metric), total: data.dailyActivity.count))
        } else {
            Button { pinnedDay = nil } label: {
                Text("Clear selection")
                    .font(TranscriberTheme.captionMedium())
                    .padding(.horizontal, TranscriberTheme.spacing8)
                    .frame(height: InsightsPageMetrics.footerHeight)
            }
            .buttonStyle(.transcriber(.secondary))
            .fixedSize()
        }
    }

    /// Beside Daily activity the card has its own width. Stacked under it, the calendar takes the
    /// whole column.
    private func streaksCard(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        let days = InsightsPageLogic.heatmapDays(data)
        let padding = InsightsPageMetrics.cardPadding
        let pageState = TranscriberCalendarHeatmapLogic.pages(from: days, now: data.generatedAt, calendar: .current)
        return TranscriberCard(style: .raised, inset: padding) {
            VStack(alignment: .leading, spacing: 0) {
                // The title line is as high as the one beside it, with its segments.
                HStack(alignment: .center) {
                    panelTitle("Dictation streaks")
                    Spacer()
                    if pageState.pages.count > 1 {
                        TranscriberHeatmapPager(pages: pageState.pages, pageIndex: $streakPageIndex)
                    } else if let months = InsightsPageLogic.monthsLabel(days, now: data.generatedAt) {
                        panelCaption(months)
                    }
                }
                .frame(height: TranscriberTheme.controlHeight)
                // Fixed, so the figures and weekdays stay put when a paged month has fewer weeks. The
                // calendar takes the spare height and keeps its key on the bottom.
                streakValues(data)
                    .padding(.top, InsightsPageMetrics.streakTop)
                InsightsStreakCalendar(days: days, now: data.generatedAt, narrow: narrow,
                                       restingDate: restingInteraction?.day, pageIndex: $streakPageIndex)
                    .padding(.top, InsightsPageMetrics.streakBottom)
            }
            .frame(minHeight: narrow ? nil : InsightsPageMetrics.streakCardHeight - padding * 2,
                   maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: narrow ? nil : InsightsPageMetrics.streakCardWidth)
        .frame(maxWidth: narrow ? .infinity : nil)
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
                .font(TranscriberTheme.title2())
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(TranscriberTheme.textPrimary)
            Text(label)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func firstDictationNotice(_ first: InsightsFirstDictation, now: Date) -> some View {
        let notice = InsightsPageLogic.firstDictationNotice(first, now: now)
        return TranscriberNotice(
            style: .neutral,
            presentation: .panel,
            title: notice.title,
            message: notice.message,
            actionTitle: "Open Dictations",
            action: onOpenDictations
        )
    }

    private func appBreakdownCard(_ data: InsightsSnapshot, tight: Bool, stretches: Bool = false) -> some View {
        let rows = InsightsPageLogic.appRows(data, isOpen: openBreakdowns.contains(.apps))
        let padding = InsightsPageMetrics.cardPadding
        return TranscriberCard(style: .raised, inset: padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Dictations by app")
                        .font(TranscriberTheme.paneTitle())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Spacer()
                    if !rows.isEmpty, !InsightsPageLogic.isFirstDictation(data) {
                        Text(InsightsPageLogic.sessionCaption(data.selected.dictationSessions))
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                .padding(.bottom, InsightsPageMetrics.breakdownHeaderBottom)
                if InsightsPageLogic.isFirstDictation(data), let first = data.firstDictation {
                    TranscriberListRow(icon: .symbol("note.text"), title: first.destinationName,
                                  accessories: [.text("1 session · \(first.words.formatted()) words")],
                                  isSelected: false, isInteractive: false, horizontalInset: 0, onSelect: {}, onActivate: {})
                        .frame(minHeight: InsightsPageMetrics.breakdownRowMinHeight)
                } else if rows.isEmpty {
                    emptyBreakdown(title: "No dictations yet", message: "Dictate once to see your apps here.")
                } else {
                    InsightsAppNameColumn { nameWidth in
                        VStack(spacing: 0) {
                            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                                breakdownListRow(row, card: .apps, icon: appIcon(for: row),
                                                 color: InsightsPageLogic.appRowColor(row, index: index), tight: tight,
                                                 titleWidth: nameWidth)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity)
    }

    /// The name column of the app card at the width the page has now.
    private func appColumnWidth(_ data: InsightsSnapshot, narrow: Bool, sharesRow: Bool) -> CGFloat {
        let rows = InsightsPageLogic.appRows(data, isOpen: openBreakdowns.contains(.apps))
        let cardContent = viewportWidth.map { width in
            let content = InsightsPageLogic.column(detailWidth: width).content
            let card = narrow || !sharesRow ? content : (content - cardGap) / 2
            return card - 2 * InsightsPageMetrics.cardPadding
        }
        return InsightsPageLogic.appColumnWidth(rows, cardContent: cardContent)
    }

    /// The words column of the model card at the width the page has now.
    private func modelColumnWidth(_ data: InsightsSnapshot, narrow: Bool, sharesRow: Bool) -> CGFloat {
        let rows = InsightsPageLogic.modelRows(data, isOpen: openBreakdowns.contains(.models))
        // The card shares the row only when both its own card and the typing figures are shown.
        let cardContent = viewportWidth.map { width in
            let content = InsightsPageLogic.column(detailWidth: width).content
            let card = narrow || !sharesRow ? content : (content - cardGap) / 2
            return card - 2 * InsightsPageMetrics.cardPadding
        }
        return InsightsPageLogic.modelColumnWidth(rows, cardContent: cardContent)
    }

    private func modelBreakdownCard(_ data: InsightsSnapshot, inputs: InsightsCardsInputs, stretches: Bool) -> some View {
        let narrow = inputs.narrow
        let rows = InsightsPageLogic.modelRows(data, isOpen: openBreakdowns.contains(.models))
        return TranscriberCard(style: .raised, inset: InsightsPageMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: 0) {
                panelTitle("Dictations by model")
                    .padding(.bottom, InsightsPageMetrics.breakdownHeaderBottom)
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        breakdownListRow(row, card: .models, icon: row.isFolded ? "square.grid.2x2" : "waveform",
                                         color: InsightsPageLogic.appRowColor(row, index: index), tight: inputs.modelTight,
                                         titleWidth: inputs.modelColumnWidth)
                    }
                }
                if let note = InsightsPageLogic.unrecordedModelNote(data) {
                    // Beside the typing figures the note rests on the bottom inset, level with their last caption.
                    if stretches && !narrow {
                        Spacer(minLength: 0)
                    }
                    panelCaption(note)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, rows.isEmpty ? 0 : InsightsPageMetrics.breakdownHeaderGap)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity)
    }

    private func meetingTypeCard(_ data: InsightsSnapshot, tight: Bool, stretches: Bool = false) -> some View {
        let rows = InsightsPageLogic.meetingTypeRows(data, isOpen: openBreakdowns.contains(.meetingTypes))
        // The donut draws every type the rows name, the folded remainder among them.
        let slices = InsightsPageLogic.meetingTypeSlices(rows.filter { $0.sessions > 0 })
        // The fold row stands under the ring, so this card ends where the app list does.
        let foldRow = InsightsPageLogic.meetingTypeToggle(rows).map { toggle in
            breakdownListRow(toggle, card: .meetingTypes, icon: appIcon(for: toggle),
                             color: TranscriberTheme.chartCategoryRest, tight: true)
                // A ranked row asks for the whole width, and here it takes its words only.
                .fixedSize(horizontal: true, vertical: false)
        }
        let padding = InsightsPageMetrics.cardPadding
        return TranscriberCard(style: .raised, inset: padding) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Meetings by type")
                        .font(TranscriberTheme.paneTitle())
                        .foregroundStyle(TranscriberTheme.textPrimary)
                    Spacer()
                    if data.selected.meetings > 0 {
                        Text(data.selected.meetings == 1 ? "1 meeting" : "\(data.selected.meetings.formatted()) meetings")
                            .font(TranscriberTheme.captionMedium())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
                .padding(.bottom, InsightsPageMetrics.breakdownHeaderBottom)
                if rows.isEmpty {
                    HStack(alignment: .top, spacing: InsightsPageMetrics.breakdownHeaderGap) {
                        TranscriberIcon(.userSound, size: TranscriberTheme.glyphLarge)
                            .foregroundStyle(TranscriberTheme.textSecondary)
                        VStack(alignment: .leading, spacing: InsightsPageMetrics.statGap) {
                            Text("No completed meetings")
                                .font(TranscriberTheme.headline())
                                .foregroundStyle(TranscriberTheme.textPrimary)
                            Text("Finish a transcript to see meeting types and common words here.")
                                .font(TranscriberTheme.captionMedium())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                } else {
                    TranscriberDonutChart(slices: slices, caption: "Meetings", stacked: tight, footer: foldRow)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity)
    }

    /// One ranked row. The fold row is a button that opens the rest of its card in place.
    /// A button without figures of its own speaks none.
    @ViewBuilder
    private func breakdownListRow(_ row: InsightsBreakdownRow, card: InsightsBreakdownCard, icon iconName: String,
                                  color: Color, tight: Bool, titleWidth: CGFloat? = nil) -> some View {
        if row.isFolded {
            let isOpen = openBreakdowns.contains(card)
            let resting = card == .apps ? restingInteraction?.appFoldRow : nil
            Button { toggleBreakdown(card) } label: {
                rankedRow(row, icon: isOpen ? "chevron.up" : "chevron.down", color: color, tight: tight, titleWidth: titleWidth)
                    .padding(.horizontal, InsightsPageMetrics.foldRowInset)
                    .contentShape(Rectangle())
                    // Only the button answers in the app, so the row inside stays at rest.
                    .transcriberPictureState(resting == nil ? nil : .rest)
            }
            .buttonStyle(.transcriber(.quiet, compresses: false))
            .transcriberPictureState(resting)
            // The plate reaches past the text, which stays on the card's line.
            .padding(.horizontal, -InsightsPageMetrics.foldRowInset)
            .transcriberForcedFocus()
            // Space presses a focused button, and Return has to open the rows as well.
            .onKeyPress(.return) {
                toggleBreakdown(card)
                return .handled
            }
            .help(isOpen ? "Show fewer rows" : "Show every row")
            .accessibilityLabel(row.name)
            .accessibilityValue(row.sessions == 0 ? "" : "\(InsightsPageLogic.sessionCaption(row.sessions)), \(row.percentage)")
        } else {
            rankedRow(row, icon: iconName, color: color, tight: tight, titleWidth: titleWidth)
        }
    }

    private func toggleBreakdown(_ card: InsightsBreakdownCard) {
        if openBreakdowns.remove(card) == nil { openBreakdowns.insert(card) }
    }

    private func rankedRow(_ row: InsightsBreakdownRow, icon iconName: String, color: Color, tight: Bool,
                           titleWidth: CGFloat?) -> some View {
        // A row that only opens or closes the fold names no figures.
        let isClose = row.sessions == 0
        // A tight card has no room for the meter, so the count and share stand for it.
        let meter: [TranscriberListAccessory] = tight || isClose ? []
            : [.tintedMeter(row.fraction, color: color, label: "\(row.name) meter, \(row.percentage)")]
        let accessories = isClose ? [] : meter + [.stat(InsightsPageLogic.countText(row.sessions)), .percent(row.percentage)]
        return TranscriberListRow(
            icon: .symbol(iconName),
            title: row.name,
            subtitle: isClose ? nil : InsightsPageLogic.rankedSubtitle(row),
            subtitleBelowTitle: true,
            titleColumnWidth: tight ? nil : titleWidth ?? InsightsPageMetrics.rowLabelWidth,
            accessories: accessories,
            isSelected: false,
            accessibilityHint: "\(row.sessions) \(row.sessions == 1 ? "session" : "sessions"), \(row.percentage)",
            isInteractive: false,
            horizontalInset: 0,
            onSelect: {},
            onActivate: {}
        )
        .frame(minHeight: InsightsPageMetrics.breakdownRowMinHeight)
    }

    private func emptyBreakdown(title: String, message: String) -> some View {
        HStack(alignment: .top, spacing: InsightsPageMetrics.breakdownHeaderGap) {
            TranscriberIcon(.microphone, size: TranscriberTheme.glyphLarge)
                .foregroundStyle(TranscriberTheme.textSecondary)
            VStack(alignment: .leading, spacing: InsightsPageMetrics.statGap) {
                Text(title)
                    .font(TranscriberTheme.headline())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                Text(message)
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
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
        return "macwindow"
    }

    private func wordsCard(_ data: InsightsSnapshot, columns: Bool) -> some View {
        let layout = columns
            ? AnyLayout(HStackLayout(alignment: .top, spacing: InsightsPageMetrics.cardGap))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: InsightsPageMetrics.wordsRowGap))
        return TranscriberCard(style: .raised, inset: InsightsPageMetrics.cardPadding) {
            VStack(alignment: .leading, spacing: InsightsPageMetrics.wordsRowGap) {
                Text("Most-used words")
                    .font(TranscriberTheme.paneTitle())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                layout {
                    wordChipRow(symbol: .microphone, label: "Dictations", words: data.dictationWords, stacked: columns)
                    wordChipRow(symbol: .userSound, label: "Meetings", words: data.meetingWords, stacked: columns)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The name stands over its chips in a column of two, and beside their first line in a row.
    private func wordChipRow(symbol: TranscriberPhosphorName, label: String, words: [InsightsWordFrequency],
                             stacked: Bool) -> some View {
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: InsightsPageMetrics.chipGap))
            : AnyLayout(HStackLayout(alignment: .top, spacing: InsightsPageMetrics.sectionGap))
        return layout {
            HStack(spacing: TranscriberTheme.spacing8) {
                TranscriberIcon(symbol, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(TranscriberTheme.textSecondary)
                Text(label)
                    .font(TranscriberTheme.calloutMedium())
                    .foregroundStyle(TranscriberTheme.textPrimary)
            }
            .padding(.vertical, InsightsPageMetrics.chipPaddingV)
            .frame(width: stacked ? nil : InsightsPageMetrics.rowLabelWidth, alignment: .leading)
            if words.isEmpty {
                Text("No words to show for this period yet.")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            } else {
                TranscriberWordFlowLayout(spacing: InsightsPageMetrics.chipGap) {
                    ForEach(Array(words.prefix(5))) { item in
                        HStack(spacing: InsightsPageMetrics.chipGap) {
                            Text(item.word)
                                .font(TranscriberTheme.captionMedium())
                                .foregroundStyle(TranscriberTheme.textPrimary)
                            Text("\(item.count)")
                                .font(TranscriberTheme.metadata())
                                .monospacedDigit()
                                .foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        .padding(.horizontal, InsightsPageMetrics.chipPaddingH)
                        .padding(.vertical, InsightsPageMetrics.chipPaddingV)
                        .background(TranscriberTheme.surfacePrimary, in: RoundedRectangle(cornerRadius: InsightsPageMetrics.chipCorner))
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(item.word), used \(item.count.formatted()) times")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func lifetimeStrip(_ data: InsightsSnapshot, narrow: Bool) -> some View {
        TranscriberStatStrip(
            items: InsightsPageLogic.lifetimeItems(data),
            size: narrow ? .compact : .regular,
            layout: .inline,
            title: "All time",
            titleSymbol: .clock,
            accessibilityLabel: "All time totals"
        )
    }

    /// Drawn only when a typing suggestion was accepted in the period. Beside the models its figures
    /// stand under each other, so the two cards pair. Stacked, the card is as wide as the page, and
    /// they take the columns of the All time strip so it is not mostly empty.
    @ViewBuilder
    private func typingCard(_ data: InsightsSnapshot, narrow: Bool, stretches: Bool = false) -> some View {
        if let totals = data.cotypist {
            TranscriberCard(style: .raised, inset: InsightsPageMetrics.cardPadding) {
                VStack(alignment: .leading, spacing: InsightsPageMetrics.breakdownHeaderBottom) {
                    panelTitle("Typing suggestions")
                    typingFigures(InsightsPageLogic.typingItems(totals, range: data.range), narrow: narrow)
                }
                .frame(maxWidth: .infinity, maxHeight: stretches ? .infinity : nil, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func typingFigures(_ items: [TranscriberStatStripItem], narrow: Bool) -> some View {
        if narrow {
            // One column only where two cannot hold their words.
            ViewThatFits(in: .horizontal) {
                typingColumns(items, count: 2)
                typingColumns(items, count: 1)
            }
        } else {
            ForEach(items) { item in
                streakValue(item.value, label: item.caption)
            }
        }
    }

    private func typingColumns(_ items: [TranscriberStatStripItem], count: Int) -> some View {
        EqualCells(columns: count, columnSpacing: InsightsPageMetrics.typingColumnGap,
                   rowSpacing: InsightsPageMetrics.breakdownHeaderBottom) {
            ForEach(items) { item in
                streakValue(item.value, label: item.caption)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func curiosities(_ data: InsightsSnapshot,
                             actions: InsightsCardEditingActions? = nil) -> some View {
        InsightsCuriositiesView(isExpanded: $showsCuriosities, actions: actions) {
            try await loadCuriosity(data.range, data.generatedAt)
        }
        .id(data.generatedAt)
    }

    // MARK: - 6c. Loading and error

    /// The loaded page's shapes with nothing in them, so no card moves when the figures arrive.
    @ViewBuilder
    private func loadingState(inputs: InsightsCardsInputs) -> some View {
        let shape = InsightsPageLogic.placeholder(range: inputs.range, now: clock())
        let available: Set<InsightsCard> = [.periodTotals, .dailyActivity, .streak, .apps, .meetingTypes]
        let visible = inputs.layout.shown.filter { available.contains($0) }
        let rows = inputs.layout.packedRows(available: available, narrow: inputs.narrow)
        if rows.isEmpty {
            emptyCardState(inputs)
        } else {
            InsightsCardFlowLayout(cards: visible, narrow: inputs.narrow, gap: inputs.cardGap) {
                ForEach(visible, id: \.self) { card in
                    let lone = rows.first { $0.contains(card) }?.count == 1
                    loadingCard(card, shape: shape, inputs: inputs, lone: lone)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Loading your activity")
            .onAppear { AccessibilityNotification.Announcement("Loading your activity").post() }
        }
    }

    @ViewBuilder
    private func loadingCard(_ card: InsightsCard, shape: InsightsSnapshot,
                             inputs: InsightsCardsInputs, lone: Bool) -> some View {
        switch card {
        case .periodTotals:
            skeletonStrip(shape, narrow: inputs.narrow)
                .modifier(InsightsLayoutReport(id: "strip", report: onLayout))
        case .dailyActivity:
            skeletonCard(dailyActivityCard(shape, narrow: inputs.narrow))
                .modifier(InsightsLayoutReport(id: "chart", report: onLayout))
        case .streak:
            skeletonCard(streaksCard(shape, narrow: inputs.narrow || lone))
                .modifier(InsightsLayoutReport(id: "streak", report: onLayout))
        case .apps, .meetingTypes:
            skeletonCard(Color.clear.frame(height: InsightsPageMetrics.skeletonBreakdownHeight))
        default:
            EmptyView()
        }
    }

    /// The totals strip as one card of four cells, each with a label, a figure and a caption line.
    /// The hidden strip under them gives the height and the columns, so the shapes stay inside it.
    private func skeletonStrip(_ shape: InsightsSnapshot, narrow: Bool) -> some View {
        skeletonCard(periodStrip(shape, narrow: narrow, reports: false)) { columns in
            EqualCells(columns: columns, columnSpacing: 0, rowSpacing: TranscriberTheme.spacing16) {
                ForEach(0..<4, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: InsightsPageMetrics.skeletonGap) {
                        skeletonBar(width: InsightsPageMetrics.skeletonLabelWidth, height: InsightsPageMetrics.skeletonLineHeight)
                        skeletonBar(width: InsightsPageMetrics.skeletonValueWidth, height: InsightsPageMetrics.skeletonBarHeight)
                        skeletonBar(width: InsightsPageMetrics.skeletonCaptionWidth, height: InsightsPageMetrics.skeletonCaptionHeight)
                    }
                    .padding(.leading, InsightsPageMetrics.cardPadding)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
            }
            .modifier(InsightsLayoutReport(id: "strip-shapes", report: onLayout))
            .frame(maxHeight: .infinity)
        }
    }

    private func skeletonBar(width: CGFloat, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: InsightsPageMetrics.skeletonBlockRadius)
            .fill(TranscriberTheme.surfacePrimary)
            .frame(width: width, height: height)
    }

    /// An empty card the size of the real one it stands for, with its placeholder shapes over it and
    /// one shimmer across the whole card.
    /// `shapes` gets the columns a hidden totals strip chose, and one for every other card.
    private func skeletonCard(_ real: some View, @ViewBuilder shapes: @escaping (Int) -> some View) -> some View {
        real
            .hidden()
            .disabled(true)
            .background {
                RoundedRectangle(cornerRadius: InsightsPageMetrics.skeletonCorner)
                    .fill(TranscriberTheme.backgroundRaised)
            }
            .overlayPreferenceValue(TranscriberStatStripColumnsKey.self, alignment: .bottom) { shapes($0) }
            // Only the streak card holds a calendar. Its week rows say where theirs stand.
            .overlayPreferenceValue(TranscriberCalendarHeatmapGridKey.self) { grid in
                atCalendarGrid(grid) { skeletonCalendar(height: $0.height) }
            }
            .modifier(InsightsShimmer(reduceMotion: reduceMotion))
            .accessibilityHidden(true)
    }

    private func skeletonCard(_ real: some View) -> some View {
        skeletonCard(real) { _ in EmptyView() }
    }

    /// Draws `content` over a calendar's week rows, at their place and width, and reports that
    /// place. A card with no calendar draws nothing.
    private func atCalendarGrid(_ grid: Anchor<CGRect>?,
                                @ViewBuilder content: @escaping (CGRect) -> some View) -> some View {
        GeometryReader { proxy in
            if let grid {
                let frame = proxy[grid]
                content(frame)
                    .frame(width: frame.width, height: frame.height, alignment: .top)
                    .modifier(InsightsLayoutReport(id: "streak-grid", report: onLayout))
                    .padding(.leading, frame.minX)
                    .padding(.top, frame.minY)
            }
        }
        .allowsHitTesting(false)
    }

    /// Placeholder cells for as many weeks as fill `height`, seven days each.
    private func skeletonCalendar(height: CGFloat) -> some View {
        let gap = TranscriberChartMetrics.cellGap
        let weeks = max(1, Int(((height + gap) / (TranscriberChartMetrics.cellHeight + gap)).rounded()))
        return VStack(spacing: gap) {
            ForEach(0..<weeks, id: \.self) { _ in
                HStack(spacing: TranscriberChartMetrics.cellGap) {
                    ForEach(0..<TranscriberCalendarHeatmapLogic.columnCount, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: TranscriberChartMetrics.cellCornerRadius)
                            .fill(TranscriberTheme.surfacePrimary)
                            .frame(height: TranscriberChartMetrics.cellHeight)
                    }
                }
            }
        }
    }

    /// A failed initial read keeps the overview row above and offers the same period again,
    /// so the range stays reachable and no zero values stand in for the missing figures.
    private func errorState(_ error: String) -> some View {
        TranscriberNotice(style: .info, presentation: .outcome,
                          title: "Couldn't load your activity",
                          message: "Your meetings and dictations are still on this Mac.",
                          glyph: .warning,
                          actionTitle: "Try again",
                          action: { loadGeneration += 1 },
                          help: error)
    }

    // MARK: - 6d. Action bar and panel

    private var actionBar: some View {
        TranscriberActionBar(
            title: "Insights",
            // A read over figures already on screen says so after the title, so the page name and
            // its glyph stay in the bar while the figures update.
            detail: isUpdating ? "Updating figures" : isRefreshing && snapshot != nil ? "Refreshing local insights" : nil,
            titleSymbol: .chartBar,
            toast: toast,
            toastActionLabel: toastActionLabel,
            onToastAction: {
                let action = toastAction
                toastGeneration += 1
                toast = nil
                toastActionLabel = nil
                toastAction = {}
                action()
            },
            history: TranscriberActionBarHistory(
                canUndo: layoutSession.canUndo,
                canRedo: layoutSession.canRedo,
                onUndo: { layoutSession.undo() },
                onRedo: { layoutSession.redo() }
            ),
            pageActionLabel: "Save image",
            pageActionSymbol: .downloadSimple,
            pageActionEnabled: canExport,
            pageActionHelp: "Save an image of your aggregate figures",
            onPageAction: { saveImage() },
            onAsk: onAsk,
            onActions: { togglePanel() },
            placement: .headerWithRule
        )
        .modifier(InsightsLayoutReport(id: "bar", report: onLayout))
    }

    private var privacyNote: some View {
        HStack(spacing: TranscriberTheme.spacing6) {
            TranscriberIcon(.lockSimple, size: TranscriberTheme.glyphSmall)
                .accessibilityHidden(true)
            Text("All stats stay on this Mac.")
                .font(TranscriberTheme.captionMedium())
        }
        .foregroundStyle(TranscriberTheme.textSecondary)
        .accessibilityElement(children: .combine)
    }

    private var panelOverlay: some View {
        let root = actionRoot
        return ZStack(alignment: TranscriberActionBarPlacement.header.panelAlignment) {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { panel.close() }
                .accessibilityHidden(true)
            TranscriberActionPanel(
                pageTitle: panel.pageTitle,
                sections: panel.visibleSections(root: root),
                selectedID: panel.selectedID(root: root),
                query: $panel.query,
                placeholder: "Search insights actions…",
                queryLabel: "Search insights actions",
                onBack: { panel.back() },
                listedSections: panel.currentSections(root: root),
                onRun: runPanelAction
            )
            .transcriberActionPanelInset()
        }
    }

    @Environment(\.transcriberKeyMonitorsSuspended) private var keysSuspended

    private var keyboardShortcuts: some View {
        ZStack {
            Button("") { copySummary() }
                .keyboardShortcut("c", modifiers: .command)
            Button("") { copyImage() }
                .keyboardShortcut("c", modifiers: [.command, .shift])
            Button("") { onAsk() }
                .keyboardShortcut("j", modifiers: .command)
            Button("") { togglePanel() }
                .keyboardShortcut("k", modifiers: .command)
        }
        .disabled(keysSuspended)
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

    private func runPanelAction(_ action: TranscriberAction) {
        guard let action = panel.run(action) else { return }
        action.perform()
    }

    private func handleKey(_ command: TranscriberListCommand, focus: TranscriberKeyRouting.Focus) -> Bool {
        if command == .escape, dragSession.isActive {
            dragSession.finish(keep: false)
            return true
        }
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
                if let action = TranscriberActionPanelLogic.flattened(panel.visibleSections(root: root)).first(where: { $0.id == current }) {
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
                guard let action = TranscriberActionPanelLogic.action(for: shortcut, in: panel.currentSections(root: root)) else { return false }
                runPanelAction(action)
                return true
            }
        }
        switch command {
        case .escape:
            // A field holding the keyboard cancels its own edit first.
            guard focus == .none else { return false }
            // This monitor sees the key before the chart does, so it clears the pin for it.
            if pinnedDay != nil { pinnedDay = nil } else { onBack() }
            return true
        case .shortcut(let shortcut):
            if shortcut == TranscriberActionBarHistory.undoShortcut
                || shortcut == TranscriberActionBarHistory.redoShortcut {
                // The layout key monitor takes these only outside fields and open panels.
                // A field keeps its own text history.
                return false
            }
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
            if shortcut == InsightsShortcuts.copyImage {
                copyImage()
                return true
            }
            return false
        default:
            return false
        }
    }

    // MARK: - 6e. Actions

    private func copySummary() {
        guard canExport, let snapshot else { return }
        let label = InsightsPageLogic.rangeLabel(range)
        let text = InsightsPageLogic.summaryText(snapshot: snapshot, rangeLabel: label, now: snapshot.generatedAt)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        showToast("Copied summary")
    }

    private func copyImage() {
        guard canExport, let snapshot else { return }
        let label = InsightsPageLogic.rangeLabel(range)
        guard let image = InsightsShareRenderer.render(snapshot: snapshot, rangeLabel: label) else {
            showToast("The image couldn't be copied")
            return
        }
        pasteboard.clearContents()
        showToast(pasteboard.writeObjects([image]) ? "Copied image" : "The image couldn't be copied")
    }

    private func saveImage() {
        guard canExport, let snapshot else { return }
        let label = InsightsPageLogic.rangeLabel(range)
        guard let image = InsightsShareRenderer.render(snapshot: snapshot, rangeLabel: label),
              let png = InsightsShareRenderer.pngData(for: image) else {
            showToast("The image couldn't be saved")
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
                    showToast("The image couldn't be saved")
                }
            }
        }
    }

    private func showToast(_ message: String, actionLabel: String? = nil,
                           action: @escaping () -> Void = {}) {
        toastGeneration += 1
        let generation = toastGeneration
        toastActionLabel = actionLabel
        toastAction = action
        withAnimation(TranscriberMotion.animation(.easeOut(duration: TranscriberChartMotion.tooltipFadeIn), reduceMotion: reduceMotion)) {
            toast = message
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: InsightsPageMetrics.toastSeconds * 1_000_000_000)
            guard generation == toastGeneration else { return }
            withAnimation(TranscriberMotion.animation(.easeOut(duration: TranscriberChartMotion.tooltipFadeOut), reduceMotion: reduceMotion)) {
                toast = nil
                toastActionLabel = nil
                toastAction = {}
            }
        }
    }

    // MARK: - 6f. Loading

    private func refresh() async {
        let generation = loadGeneration
        isRefreshing = true
        defer {
            if loadGeneration == generation {
                isRefreshing = false
                isUpdating = false
            }
        }
        errorMessage = nil
        let requestedRange = range
        do {
            if let loadFigures {
                for try await figures in loadFigures(requestedRange) {
                    try Task.checkCancellation()
                    guard loadGeneration == generation else { return }
                    snapshot = figures.snapshot
                    isUpdating = figures.isUpdating
                }
            } else {
                let result = try await loadSnapshot(requestedRange)
                try Task.checkCancellation()
                guard loadGeneration == generation else { return }
                snapshot = result
            }
            PerformanceCounters.count(.insightsLoads)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled, loadGeneration == generation else { return }
            if let snapshot { range = snapshot.range }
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
                    LinearGradient(colors: [.clear, TranscriberTheme.textPrimary.opacity(InsightsPageMetrics.shimmerOpacity), .clear],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: width / 3)
                        // Taller than its block, so the tilted band never shows its own ends.
                        .scaleEffect(y: 3)
                        .rotationEffect(InsightsPageMetrics.shimmerAngle)
                        .offset(x: phase * width * 1.4)
                }
                .clipShape(RoundedRectangle(cornerRadius: InsightsPageMetrics.skeletonCorner))
                .allowsHitTesting(false)
                .onAppear {
                    phase = -1
                    withAnimation(TranscriberChartMotion.shimmerAnimation(reduceMotion: false)) {
                        phase = 1
                    }
                }
            }
        }
    }
}

// MARK: - 8. Insights INITIAL SCROLL GATE
struct InsightsInitialScrollGate {
    private(set) var hasScrolled = false

    mutating func consume(hasSnapshot: Bool) -> Bool {
        guard hasSnapshot, !hasScrolled else { return false }
        hasScrolled = true
        return true
    }
}

// MARK: - 9. Insights CURIOSITY MODEL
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

// MARK: - 10. Insights CURIOSITIES VIEW
private struct InsightsCuriositiesView: View {
    @Binding var isExpanded: Bool
    var actions: InsightsCardEditingActions? = nil
    let load: () async throws -> Double?
    @StateObject private var model = InsightsCuriosityModel()
    @State private var retryGeneration = 0

    private struct Request: Equatable {
        let isExpanded: Bool
        let retryGeneration: Int
    }

    var body: some View {
        TranscriberCard(style: .raised, inset: InsightsPageMetrics.cardPadding) {
            // The card pads and fills each child on its own, so the row and its text share one stack.
            VStack(alignment: .leading, spacing: 0) {
                // The native disclosure arrow and its gap have fixed sizes, so the row draws its own.
                Button {
                    isExpanded.toggle()
                } label: {
                    HStack(spacing: TranscriberTheme.spacing8) {
                        TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                            .foregroundStyle(TranscriberTheme.textSecondary)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        Text("Curiosities")
                            .font(TranscriberTheme.calloutSemibold())
                            .foregroundStyle(TranscriberTheme.textPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, TranscriberTheme.spacing8)
                    .padding(.vertical, TranscriberTheme.spacing4)
                    .insightsCardDrag(actions)
                }
                .buttonStyle(.transcriber(.quiet, compresses: false))
                // The hover fill gets room around the label while the caret stays on the card's edge.
                .padding(.horizontal, -TranscriberTheme.spacing8)
                .padding(.vertical, -TranscriberTheme.spacing4)
                .accessibilityLabel("Curiosities")
                .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
                if isExpanded {
                    VStack(alignment: .leading, spacing: InsightsPageMetrics.footerGap) {
                        HStack(alignment: .firstTextBaseline, spacing: InsightsPageMetrics.overviewGap) {
                            if let value = model.value {
                                Text(value.formatted(.number.precision(.fractionLength(0...1))))
                                    .font(TranscriberTheme.title2())
                                    .foregroundStyle(TranscriberTheme.accentText)
                            }
                            Text("English words before a language switch")
                                .font(TranscriberTheme.headline())
                                .foregroundStyle(TranscriberTheme.textPrimary)
                        }
                        if let error = model.errorMessage {
                            Text(error)
                                .font(TranscriberTheme.callout())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                            Button { retryGeneration += 1 } label: { TranscriberButtonLabel("Try again") }
                                .buttonStyle(.transcriber(.secondary, size: .regular))
                        } else if !model.isLoaded {
                            ProgressView("Loading curiosity…")
                                .controlSize(TranscriberTheme.controlSize(.small))
                        } else if model.value == nil {
                            Text("No eligible language switches recorded yet.")
                                .font(TranscriberTheme.callout())
                                .foregroundStyle(TranscriberTheme.textSecondary)
                        }
                        Text("Just for fun: the median English stretch in Bodhan Flex Mixed dictations during this period. Estimated on this Mac from the original transcript; Romanized switches may be missed.")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, InsightsPageMetrics.breakdownHeaderBottom)
                }
            }
        }
        .task(id: Request(isExpanded: isExpanded, retryGeneration: retryGeneration)) {
            await model.load(isExpanded: isExpanded, using: load)
        }
    }
}

// MARK: - 11. Insights LAYOUT REPORT
/// Tells a layout test where a part of the page stands. Without a listener it does nothing.
private struct InsightsLayoutReport: ViewModifier {
    let id: String
    let report: ((String, CGRect) -> Void)?

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { report?(id, $0) }
    }
}

// MARK: - 12. Insights CARDS SHELL
/// Everything outside the cards that decides what they draw.
struct InsightsCardsInputs: Equatable {
    let snapshot: InsightsSnapshot?
    let errorMessage: String?
    let range: InsightsRange
    let metric: InsightsMetric
    let layout: InsightsCardLayout
    let focusedCard: InsightsCard?
    let draggedCard: InsightsCard?
    let dropTarget: InsightsDropTarget?
    let narrow: Bool
    let tight: Bool
    /// The gap between two cards, which follows the window in whole steps.
    let cardGap: CGFloat
    /// The height the first-use message centres in, 0 while there is activity to show.
    let freeHeight: CGFloat
    let modelTight: Bool
    let modelColumnWidth: CGFloat
    let appColumnWidth: CGFloat
    let wordsColumns: Bool
    let zoom: CGFloat
    /// The day the page is drawn on. The dates shown before the first figures arrive read the clock
    /// themselves, so a new day has to describe the cards again.
    let day: Date
    let openBreakdowns: Set<InsightsBreakdownCard>
    let pinnedDay: Date?
    let streakPageIndex: Int
    let achievements: [Achievement]
    let canExport: Bool
    let isRefreshing: Bool
    let isUpdating: Bool
    let showsCuriosities: Bool
    let reduceMotion: Bool
    let restingHoverIndex: Int?
    let restingInteraction: InsightsRestingInteraction?
    let initialSection: InsightsSection
    let reportsLayout: Bool
}

private struct InsightsOverviewAnchor: Hashable {}

/// The cards of the page, described again only when an input changes. A step of a resize moves the
/// side paddings around them and mostly none of the inputs, so the cards take their new size in
/// layout and no card is built again. A breakpoint, a narrower gap or a squeezed model column is an
/// input, and there the cards do follow the width. The content must read the window's width from the
/// inputs only, since a direct read would describe every card on every step.
private struct InsightsCards<Content: View>: View, Equatable {
    let inputs: InsightsCardsInputs
    let counterScope: String
    @ViewBuilder let content: (InsightsCardsInputs) -> Content

    nonisolated static func == (left: Self, right: Self) -> Bool {
        left.inputs == right.inputs
    }

    var body: some View {
        let _ = PerformanceCounters.count(.insightsCardRuns, scope: counterScope)
        content(inputs)
    }
}

private struct InsightsAppColumnWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

private extension EnvironmentValues {
    /// The measured name column of the app card, nil where the card takes the shared label width.
    var insightsAppColumnWidth: CGFloat? {
        get { self[InsightsAppColumnWidthKey.self] }
        set { self[InsightsAppColumnWidthKey.self] = newValue }
    }
}

/// Hands the app card's rows the name column the page measured for them.
private struct InsightsAppNameColumn<Content: View>: View {
    @Environment(\.insightsAppColumnWidth) private var width
    @ViewBuilder let content: (CGFloat?) -> Content

    var body: some View {
        content(width)
    }
}

/// The calendar of the streak card. Stacked under the chart it follows the width of the window, so
/// it keeps the measured width itself and a resize step describes the calendar and not the page.
private struct InsightsStreakCalendar: View {
    let days: [TranscriberCalendarHeatmapDay]
    let now: Date
    let narrow: Bool
    let restingDate: Date?
    @Binding var pageIndex: Int
    @State private var measuredWidth: CGFloat?

    var body: some View {
        TranscriberCalendarHeatmap(days: days, now: now, size: .regular, showsLegend: true,
                                   width: narrow ? measuredWidth : nil,
                                   legendHeight: InsightsPageMetrics.footerHeight,
                                   restingDate: restingDate,
                                   pageIndex: $pageIndex)
            // Takes the room offered, never the calendar's own width, so a calendar measured
            // for a wider window cannot hold the card open.
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { if narrow { measuredWidth = $0 } }
    }
}

extension PerformanceCounters.Name {
    /// The cards of the Insights page were described again.
    static let insightsCardRuns = PerformanceCounters.Name(rawValue: "insightsCardRuns")
    /// An Insights page has all its figures, saved and new ones.
    static let insightsLoads = PerformanceCounters.Name(rawValue: "insightsLoads")
}

// MARK: - 13. FORCED FOCUS
private struct TranscriberPanelFocusForcedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Buttons take the keyboard only while the Mac's keyboard navigation setting is on, which a
    /// test process cannot change. A test sets this to let the panel's controls take it anyway.
    var transcriberPanelFocusForced: Bool {
        get { self[TranscriberPanelFocusForcedKey.self] }
        set { self[TranscriberPanelFocusForcedKey.self] = newValue }
    }
}

private struct TranscriberForcedFocusModifier: ViewModifier {
    @Environment(\.transcriberPanelFocusForced) private var forced

    @ViewBuilder
    func body(content: Content) -> some View {
        if forced { content.focusable() } else { content }
    }
}

extension View {
    /// Lets a button take the keyboard in a test that asks for it. In the app nothing changes.
    func transcriberForcedFocus() -> some View { modifier(TranscriberForcedFocusModifier()) }
}
