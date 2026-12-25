// ───────────────────────────────────────────────────────────────
// MODULE: Insights Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

/// Where the header bar and the cards stand while the page loads and after, in a hosted page whose
/// scroll bar takes space. The page is measured at the zoom the process already has, so the suite
/// changes it only in the check that asks for it through the environment.
@MainActor
@Suite("Insights layout", .serialized)
struct InsightsLayoutTests {
    @MainActor
    private final class Page {
        var frames: [String: CGRect] = [:]
        var isOpen = false
    }

    private static let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12))!

    /// Thirty days of figures, enough for the loaded page to run past the window and scroll.
    private static func snapshot(apps: [InsightsUsage] = [InsightsUsage(id: "a", name: "Notes", sessions: 74, words: 10)],
                                 types: [InsightsUsage] = [InsightsUsage(id: "t", name: "Standup", sessions: 9, words: 10)],
                                 models: [InsightsUsage] = [], cotypist: InsightsCotypistTotals? = nil)
        -> InsightsSnapshot {
        let calendar = Calendar.current
        let start = calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now))!
        let days = (0..<30).map { index in
            InsightsDailyActivity(date: calendar.date(byAdding: .day, value: index, to: start)!,
                                  words: 400 + index * 20, meetings: index % 3, meetingWords: 100, averageWPM: 130)
        }
        let totals = InsightsTotals(dictationWords: 15755, dictationSessions: 184, meetingWords: 48360,
                                    meetings: 24, averageWPM: 138, meetingDurationSeconds: 45600)
        return InsightsSnapshot(
            range: .thirtyDays, generatedAt: now, lifetime: totals, selected: totals, dailyActivity: days,
            currentStreakDays: 6, longestStreakDays: 12, activeDaysInRange: 30, dictationWords: [], meetingWords: [],
            modelUsage: models, appUsage: apps, meetingTypeUsage: types, cotypist: cotypist)
    }

    private func settle(_ probe: RenderedViewProbe<some View>) async {
        await probe.settle()
        for scroll in probe.scrollViews {
            scroll.scrollerStyle = .legacy
            scroll.tile()
        }
        await probe.settle()
    }

    // At 390 the totals keep two columns in a tight window. The last width is the detail of the 520
    // point window beside the rail.
    @Test("the header bar and the cards keep their places when the figures arrive", arguments: [
        CGFloat(1180), CGFloat(1000), CGFloat(672), CGFloat(390), CGFloat(278),
    ])
    func loadingKeepsEveryPlace(width: CGFloat) async throws {
        let page = Page()
        let view = InsightsView(
            initialSection: .words,
            loadSnapshot: { _ in
                while !page.isOpen { try await Task.sleep(for: .milliseconds(10)) }
                return Self.snapshot()
            },
            loadCuriosity: { _, _ in nil }, onBack: {}, clock: { Self.now },
            onLayout: { page.frames[$0] = $1 })
        let probe = RenderedViewProbe(view, width: width * TranscriberTheme.zoom.factor, height: 700 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await settle(probe)
        let loading = page.frames
        page.isOpen = true
        await settle(probe)
        let loaded = page.frames

        // The scroll bar is there, so the equality below covers it.
        let scroll = try #require(probe.scrollViews.first)
        #expect((scroll.documentView?.frame.height ?? 0) > scroll.contentView.bounds.height)
        #expect(scroll.contentView.bounds.width < scroll.frame.width)
        // The streak grid is the placeholder cells while loading and the week rows afterwards.
        for id in ["bar", "strip", "chart", "streak", "streak-grid"] {
            let before = try #require(loading[id], "\(id) before")
            let after = try #require(loaded[id], "\(id) after")
            #expect(abs(before.minX - after.minX) <= 1, "\(id) moved across: \(before) to \(after)")
            #expect(abs(before.minY - after.minY) <= 1, "\(id) moved down: \(before) to \(after)")
            #expect(abs(before.width - after.width) <= 1, "\(id) changed width: \(before) to \(after)")
            #expect(abs(before.height - after.height) <= 1, "\(id) changed height: \(before) to \(after)")
        }
        // The loading shapes of the totals stay inside their card.
        let card = try #require(loading["strip"])
        let shapes = try #require(loading["strip-shapes"])
        #expect(shapes.minY >= card.minY - 1 && shapes.maxY <= card.maxY + 1, "shapes \(shapes) outside the card \(card)")
        let strip = try #require(loaded["strip"])
        let bar = try #require(loaded["bar"])
        #expect(bar.minX == 0 && abs(bar.width - width * TranscriberTheme.zoom.factor) <= 1, "the bar is \(bar)")
        let leading = strip.minX - bar.minX
        let trailing = bar.maxX - strip.maxX
        #expect(abs(leading - trailing) <= 1, "gutters \(leading) and \(trailing)")
    }

    @Test("the loading calendar stands where the loaded weeks do at 150 percent",
          .enabled(if: ProcessInfo.processInfo.environment["TRANSCRIBER_ZOOM_GLOBAL_TESTS"] == "1"))
    func loadingCalendarKeepsItsPlaceZoomed() async throws {
        TranscriberTheme.zoom.set(.percent150)
        defer { TranscriberTheme.zoom.set(.percent100) }
        try await loadingKeepsEveryPlace(width: 1000)
    }

    @Test("a date within a label's width of the period end gives its place to it")
    func crowdedEndTickLeaves() {
        func kept(_ centres: [CGFloat]) -> Set<Int> {
            TranscriberBarChartLogic.clearTicks(centres.enumerated().map { (index: $0.offset, centre: $0.element, width: 40) },
                                                gap: 4)
        }
        // The end stands 79 points past its neighbour, one short of a label's width of room.
        #expect(kept([0, 100, 179]) == [0, 2])
        #expect(kept([0, 100, 180]) == [0, 1, 2])
        // Further from the end the small gap is enough.
        #expect(kept([0, 44, 124]) == [0, 1, 2])
    }

    @Test("side by side, the rows of the two breakdowns stand on the same lines")
    func pairedListsEndTogether() async throws {
        let apps = ["Notes", "Mail", "Slack", "Safari", "Finder"]
        func usage(_ names: [String]) -> [InsightsUsage] {
            names.enumerated().map { InsightsUsage(id: $0.element, name: $0.element, sessions: 9 - $0.offset, words: 100) }
        }
        let snapshot = Self.snapshot(apps: usage(apps),
                                     types: usage(["Standup", "Review", "Planning", "Workshop", "Retro"]))
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot },
                                loadCuriosity: { _, _ in nil }, onBack: {}, clock: { Self.now })
        let probe = RenderedViewProbe(view, width: 1000 * TranscriberTheme.zoom.factor, height: 2000 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle()
        // A ranked row speaks its name and its figures in one, a legend row its share as its name.
        let ranked = probe.nodes.filter { node in
            node.text.contains { text in apps.contains { text.hasPrefix("\($0), ") && text.contains("100 words") } }
        }.map(\.frame).sorted { $0.minY < $1.minY }
        let legend = probe.nodes.filter { $0.label?.hasSuffix(" percent") == true }.map(\.frame).sorted { $0.minY < $1.minY }
        try #require(ranked.count == 5 && legend.count == 5, "\(ranked.count) rows beside \(legend.count)")
        for (row, entry) in zip(ranked, legend) {
            // The ranked row speaks from the box of its words, so the centres tell the line.
            #expect(abs(row.midY - entry.midY) <= 1, "\(entry) beside \(row)")
        }
    }

    // At 1000 the two cards stand side by side, and at 640 they stack with the legend at its own pitch.
    @Test("with more types than the legend holds, the button under the ring ends on the legend's last row",
          arguments: [CGFloat(1000), CGFloat(640)])
    func typeToggleEndsWithTheLegend(width: CGFloat) async throws {
        func usage(_ names: [String]) -> [InsightsUsage] {
            names.enumerated().map { InsightsUsage(id: $0.element, name: $0.element, sessions: 9 - $0.offset, words: 100) }
        }
        let snapshot = Self.snapshot(apps: usage(["Notes", "Mail", "Slack", "Safari", "Finder", "Terminal"]),
                                     types: usage(["Standup", "Review", "Planning", "Workshop", "Retro", "Kickoff"]))
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot },
                                loadCuriosity: { _, _ in nil }, onBack: {}, clock: { Self.now })
        let probe = RenderedViewProbe(view, width: width * TranscriberTheme.zoom.factor, height: 2600 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle()
        let button = try #require(probe.node(label: "Show all types")).frame
        // Screen frames count upwards, so the last row is the one with the smallest y.
        let last = try #require(probe.nodes.filter { $0.label?.hasSuffix(" percent") == true }.map(\.frame)
            .min { $0.minY < $1.minY })
        #expect(abs(button.minY - last.minY) <= 1, "\(button) beside \(last)")
        #expect(button.maxX <= last.minX, "\(button) stands under the ring, left of \(last)")
    }

    @Test("side by side, the model card's note ends level with the typing card's last caption")
    func modelAndTypingEndTogether() async throws {
        let snapshot = Self.snapshot(
            models: [InsightsUsage(id: "whisper:small", name: "Whisper Small", sessions: 96, words: 8400, backend: "whisper"),
                     InsightsUsage(id: "unknown", name: "Not recorded", sessions: 36, words: 2255)],
            cotypist: InsightsCotypistTotals(wordsAccepted: 4210, suggestionsAccepted: 612, acceptanceRate: 0.38, rateDays: 14))
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot },
                                loadCuriosity: { _, _ in nil }, onBack: {}, clock: { Self.now })
        let probe = RenderedViewProbe(view, width: 1000 * TranscriberTheme.zoom.factor, height: 2000 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle()
        let note = try #require(probe.node(containing: "Model not recorded")).frame
        let caption = try #require(probe.node(containing: "Taken, last 14 days")).frame
        // Screen frames count upwards, so the lower edge is the smallest y.
        #expect(abs(note.minY - caption.minY) <= 1, "\(note) beside \(caption)")
    }

    @Test("the achievements stand two across on a narrow page, and one across only where two cannot",
          arguments: [(CGFloat(340), 2), (CGFloat(246), 1)])
    func achievementColumns(width: CGFloat, columns: Int) async throws {
        let badges = InsightsBoardFixture.achievements(InsightsBoardFixture.wide)
        let probe = RenderedViewProbe(AchievementGallery(badges: badges, onSelect: { _ in }),
                                      width: width * TranscriberTheme.zoom.factor, height: 1600 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle()
        let tiles = try badges.map { badge in
            try #require(probe.nodes.first { $0.label?.hasPrefix("\(badge.title), ") == true }, "\(badge.title)").frame
        }
        #expect(Set(tiles.map { $0.minX.rounded() }).count == columns, "\(tiles)")
        // The tiles of a row draw to one height, however their words wrap.
        for row in Dictionary(grouping: tiles, by: { $0.midY.rounded() }).values {
            #expect(Set(row.map { $0.height.rounded() }).count == 1, "\(row)")
        }
    }

    @Test("the Curiosities row opens on a press and says whether it is open")
    func curiositiesRowSaysItsState() async throws {
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in Self.snapshot() },
                                loadCuriosity: { _, _ in nil }, onBack: {}, clock: { Self.now })
        let probe = RenderedViewProbe(view, width: 1000 * TranscriberTheme.zoom.factor, height: 2000 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle()
        let closed = try #require(probe.node(label: "Curiosities"))
        #expect(closed.value == "Collapsed")
        #expect(closed.press())
        await probe.settle()
        #expect(probe.node(label: "Curiosities")?.value == "Expanded")
        #expect(probe.strings.contains { $0.contains("No eligible language switches") })
        // One card holds both. Two cards would put their padding and the gap between them here.
        let row = try #require(probe.node(label: "Curiosities")).frame
        let heading = try #require(probe.node(containing: "English words before a language switch")).frame
        let gap = row.minY - heading.maxY
        #expect(row.height > 0 && heading.height > 0)
        #expect(gap >= 0 && gap < TranscriberTheme.spacing20, "gap \(gap) from \(row) to \(heading)")
    }

    @Test("the first dictation draws no sparkline in any cell, so the cells stay alike")
    func firstDictationStripHasNoLines() {
        let base = Self.snapshot()
        let first = InsightsSnapshot(
            range: base.range, generatedAt: base.generatedAt, lifetime: base.lifetime, selected: base.selected,
            dailyActivity: base.dailyActivity, currentStreakDays: 1, longestStreakDays: 1, activeDaysInRange: 1,
            dictationWords: [], meetingWords: [],
            firstDictation: InsightsFirstDictation(destinationName: "Notes", day: Self.now, words: 24))
        #expect(InsightsPageLogic.periodItems(base).contains { $0.showsTrend })
        #expect(!InsightsPageLogic.periodItems(first).contains { $0.showsTrend })
    }

    /// Fails when the tooltip under a sparkline slides left over the words of its own cell again.
    @Test("a tooltip under a sparkline starts no further left than the line while the card has room")
    func sparklineTooltipStaysOffTheFigure() {
        // Measured from the leading edge of the line, with the card reaching well past it on both sides.
        let card: ClosedRange<CGFloat> = -200...600
        func x(_ side: TranscriberSparklineTooltipSide, at point: CGFloat, within: ClosedRange<CGFloat>) -> CGFloat {
            TranscriberSparklineLogic.tooltipX(side, x: point, width: 180, within: within)
        }
        // Near the start it grows to the right of the point, and further on it centres on it.
        #expect(x(.below, at: 0, within: card) == 90)
        #expect(x(.below, at: 130, within: card) == 130)
        #expect(x(.above, at: 0, within: card) == 0)
        // At the card's end its edge wins, and the tooltip rests on it.
        #expect(x(.below, at: 560, within: card) == 510)
        #expect(x(.below, at: 0, within: -900...68) == -22)
        #expect(x(.above, at: 0, within: -900...68) == -22)
        // A card narrower than the tooltip centres it, as above.
        #expect(x(.below, at: 0, within: -10...70) == 30)
    }

    // At 800 no line fits beside a whole figure in four cells, and each still fits beside its value.
    @Test("four cells too narrow for a line beside a figure keep their lines under the labels")
    func narrowCellsKeepTheirLines() async {
        let items = InsightsPageLogic.periodItems(Self.snapshot())
        let probe = RenderedViewProbe(TranscriberStatStrip(items: items, size: .regular),
                                      width: 800 * TranscriberTheme.zoom.factor, height: 200 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle()
        let lines = probe.nodes.filter { $0.label?.hasSuffix(" trend") == true }
        #expect(lines.count == 4, "\(probe.strings)")
        #expect(Set(lines.map { $0.frame.midY.rounded() }).count == 1, "\(lines.map(\.frame))")
    }

    @Test("a totals strip too narrow for two labels takes one column")
    func narrowStripTakesOneColumn() {
        let items = InsightsPageLogic.periodItems(Self.snapshot())
        func height(_ width: CGFloat) -> CGFloat {
            NSHostingController(rootView: TranscriberStatStrip(items: items, size: .compact))
                .sizeThatFits(in: NSSize(width: width * TranscriberTheme.zoom.factor, height: 2000)).height
        }
        // Four rows against two.
        #expect(height(278) > height(600) * 1.5, "\(height(278)) against \(height(600))")
    }
}
