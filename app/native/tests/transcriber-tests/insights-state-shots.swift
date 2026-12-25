// ───────────────────────────────────────────────────────────────
// MODULE: Insights State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the sidebar and Insights, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import Foundation
import SwiftUI
@testable import TranscriberApp
@testable import TranscriberCore

@MainActor
enum InsightsStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] {
        let window = NSSize(width: 1225, height: 800)
        let tall = NSSize(width: 1240, height: 1760)
        // At 150 percent these pages stack, far past one and a half times their height at 100.
        let allApps = stackedAware(tall, at150: 4_500), stacked = stackedAware(tall, at150: 3_700)
        let withBadges = stackedAware(tall, at150: 4_200)
        // Its own height at 150, so the page that pins the zoom does not draw the same picture again.
        let narrow = stackedAware(NSSize(width: 520, height: 2000), at150: 3_600)
        return [
            insights("21s-insights-all-apps", "Other apps and Other types opened: every row in place, each with its words, and Show fewer at the end",
                     snapshot: figures(), open: [.apps, .meetingTypes], size: allApps, achievements: largeAchievements()),
            insights("21s-insights-all-apps-150", "Other apps and Other types opened at 150 percent zoom: every row in place, each with its words, and Show fewer at the end",
                     snapshot: figures(), open: [.apps, .meetingTypes], zoom: .percent150, size: NSSize(width: 1225, height: 4500),
                     achievements: largeAchievements()),
            insights("21t-insights-typing-suggestions", "Apps beside meeting types, and under them the models beside the typing figures",
                     snapshot: figures(), size: stacked),
            insights("21t-insights-typing-suggestions-150", "The same rows stacked at 150 percent zoom",
                     snapshot: figures(), zoom: .percent150, size: NSSize(width: 1225, height: 3700)),
            insights("21t-insights-no-suggestions", "Without typing suggestions the models take their row, and unrecorded ones show their note",
                     snapshot: figures(typing: false), size: stacked),
            insights("21w-insights-twelve-months", "A period that crosses the new year: both years named, weekly bars and the month pager",
                     snapshot: year(), size: stacked, restingRange: .twelveMonths),
            insights("21x-insights-long-names", "Long app, model and type names and large counts",
                     snapshot: longNames(), size: withBadges, achievements: largeAchievements()),
            insights("21y-insights-row-hover", "The pointer on Other apps and on the Words dictated tile",
                     snapshot: figures(), size: withBadges, achievements: largeAchievements(),
                     resting: InsightsRestingInteraction(appFoldRow: .hover, tile: (.words, .hover))),
            // The tiles stand far down the stacked page, so at this zoom only the whole page shows them.
            insights("21y-insights-row-hover-150", "The same pointers at 150 percent zoom, on the whole stacked page",
                     snapshot: figures(), zoom: .percent150, size: NSSize(width: 1225, height: 4200), achievements: largeAchievements(),
                     resting: InsightsRestingInteraction(appFoldRow: .hover, tile: (.words, .hover))),
            insights("21z-insights-focus", "The focus ring on Other apps and on the Words dictated tile, and a calendar day chosen by keyboard",
                     snapshot: figures(), size: withBadges, achievements: largeAchievements(),
                     resting: InsightsRestingInteraction(appFoldRow: .focused, tile: (.words, .focused),
                                                         day: figures().dailyActivity[19].date)),
            insights("21aa-insights-card-controls", "The grip and Hide control under the pointer on Daily activity",
                     snapshot: figures(), size: stacked, restingCardHover: .dailyActivity),
            insights("21ab-insights-card-controls-150", "The card controls under the pointer at 150 percent zoom",
                     snapshot: figures(), zoom: .percent150, size: NSSize(width: 1225, height: 3700),
                     restingCardHover: .dailyActivity),
            insights("21ac-insights-cards-menu", "The Cards menu with every card marked, History and Reset layout",
                     snapshot: figures(), size: window, opensCardsMenu: true),
            insights("21ad-insights-cards-menu-150", "The Cards menu at 150 percent zoom",
                     snapshot: figures(), zoom: .percent150, size: NSSize(width: 1225, height: 1000),
                     opensCardsMenu: true),
            insights("21ae-insights-card-drag", "Daily activity mid-drag with its offset and the drop mark on Dictation streaks",
                     snapshot: figures(), size: stacked,
                     restingDrag: InsightsDragRestingState(
                         card: .dailyActivity,
                         offset: CGSize(width: 160, height: 120),
                         target: InsightsDropTarget(card: .streak, after: true, horizontal: true))),
            insights("21af-insights-card-drag-150", "The card drag and drop mark at 150 percent zoom",
                     snapshot: figures(), zoom: .percent150, size: NSSize(width: 1225, height: 3700),
                     restingDrag: InsightsDragRestingState(
                         card: .dailyActivity,
                         offset: CGSize(width: 160, height: 120),
                         target: InsightsDropTarget(card: .streak, after: true, horizontal: true))),
            insights("21ag-insights-two-cards-hidden", "Most-used words and Curiosities hidden, with the other cards closing the gaps",
                     snapshot: figures(), size: stacked, hiddenCards: [.words, .curiosities]),
            insights("21ah-insights-two-cards-hidden-150", "Two hidden cards and the closed gaps at 150 percent zoom",
                     snapshot: figures(), zoom: .percent150, size: NSSize(width: 1225, height: 3700),
                     hiddenCards: [.words, .curiosities]),
            insights("21ai-insights-all-cards-hidden", "Every card hidden, with one message and the Cards action under Overview",
                     snapshot: figures(), size: window, hiddenCards: InsightsCard.allCases),
            insights("21aj-insights-all-cards-hidden-150", "The all-hidden message and Cards action at 150 percent zoom",
                     snapshot: figures(), zoom: .percent150, size: NSSize(width: 1225, height: 1000),
                     hiddenCards: InsightsCard.allCases),
            insights("21ak-insights-one-narrow", "One narrow column with the same cards and the Cards action in sight",
                     snapshot: figures(), size: narrow),
            insights("21al-insights-one-narrow-150", "The narrow card column at 150 percent zoom",
                     snapshot: figures(), zoom: .percent150, size: NSSize(width: 520, height: 3000)),
            refreshFailed("21n-insights-refresh-failed", "Earlier figures kept under the card of a failed refresh", size: window),
            updating("21u-insights-updating", "The saved figures on screen at once, with Updating figures in the bar", zoom: .percent100, size: window),
            insights("21v-insights-1920", "Insights on a large window: the cards keep the widest column and stand centred under the full-width bar",
                     snapshot: figures(), size: NSSize(width: 1920, height: 1080)),
        ]
    }

    static func components() -> [Shot] { [] }

    /// The canvas of a tall page that pins no zoom. A run at 150 percent grows its height by the
    /// zoom, so this hands it the height that growth has to start from.
    private static func stackedAware(_ size: NSSize, at150: CGFloat) -> NSSize {
        guard ProcessInfo.processInfo.environment["TRANSCRIBER_SCREENSHOT_ZOOM"] == "150" else { return size }
        return NSSize(width: size.width, height: ceil(at150 / TranscriberZoomStep.percent150.factor))
    }

    /// One badge per track with the widest counts a tile has to hold: 500,000 words and 1,000
    /// meetings, two tracks still locked.
    private static func largeAchievements() -> [Achievement] {
        let counts: [AchievementTrack: (count: Int, tiers: Int)] = [
            .meetings: (1_000, 6), .hours: (320, 5), .words: (500_000, 5), .notes: (180, 5),
            .people: (0, 0), .terms: (64, 4), .templates: (0, 0), .streak: (31, 5),
        ]
        let day = InsightsBoardFixture.now.addingTimeInterval(-86_400 * 9)
        return AchievementTrack.allCases.map { track in
            let standing = counts[track] ?? (0, 0)
            return Achievement(track: track, count: standing.count, unlockedTiers: standing.tiers,
                               unlocked: standing.tiers > 0 ? day : nil)
        }
    }

    /// The board's figures with invented models and typing suggestions, which the board draws none of.
    private static func figures(typing: Bool = true) -> InsightsSnapshot {
        let base = InsightsBoardFixture.wide
        // The extra Retro meeting type joins the ring's total, so the selected meetings rise with it.
        let selected = InsightsTotals(dictationWords: base.selected.dictationWords,
                                      dictationSessions: base.selected.dictationSessions,
                                      meetingWords: base.selected.meetingWords,
                                      meetings: base.selected.meetings + 1,
                                      averageWPM: base.selected.averageWPM,
                                      meetingDurationSeconds: base.selected.meetingDurationSeconds)
        return InsightsSnapshot(
            range: base.range, generatedAt: base.generatedAt, lifetime: base.lifetime, selected: selected,
            dailyActivity: base.dailyActivity, currentStreakDays: base.currentStreakDays,
            longestStreakDays: base.longestStreakDays, activeDaysInRange: base.activeDaysInRange,
            dictationWords: base.dictationWords, meetingWords: base.meetingWords,
            modelUsage: [
                InsightsUsage(id: "whisper:small", name: "Whisper Small", sessions: 96, words: 8400, backend: "whisper"),
                InsightsUsage(id: "openai-realtime:gpt-live-transcribe:wss://api.example.com/v1/realtime",
                              name: "Realtime transcription", sessions: 52, words: 5100,
                              backend: "openai-realtime", endpoint: "wss://api.example.com/v1/realtime"),
                InsightsUsage(id: "unknown", name: "Not recorded", sessions: 36, words: 2255),
            ],
            appUsage: base.appUsage, meetingTypeUsage: base.meetingTypeUsage + [
                InsightsUsage(id: "type:retro", name: "Retro", sessions: 1, words: 600),
            ],
            cotypist: typing ? InsightsCotypistTotals(wordsAccepted: 4210, suggestionsAccepted: 612, acceptanceRate: 0.38, rateDays: 14) : nil)
    }

    /// Twelve months ending on the board's day, so the range starts in the year before. Every
    /// figure has a wave of its own, so each of the four sparklines draws a readable line.
    private static func year() -> InsightsSnapshot {
        let base = figures()
        let today = Calendar.current.startOfDay(for: base.generatedAt)
        let days = (0..<365).reversed().compactMap { back -> InsightsDailyActivity? in
            guard let date = Calendar.current.date(byAdding: .day, value: -back, to: today) else { return nil }
            let day = Double(back)
            let dictated = Int((820 + 320 * sin(day / 22)).rounded())
            let transcribed = Int((2500 + 1500 * sin(day / 27 + 1)).rounded())
            let meetings = max(0, Int((2 + 1.6 * sin(day / 18)).rounded()))
            let pace = 110 + 24 * sin(day / 24 + 2)
            return InsightsDailyActivity(date: date, words: dictated + transcribed, meetings: meetings,
                                         meetingWords: transcribed, averageWPM: pace)
        }
        return InsightsSnapshot(
            range: .twelveMonths, generatedAt: base.generatedAt, lifetime: base.lifetime, selected: base.selected,
            dailyActivity: days, currentStreakDays: base.currentStreakDays, longestStreakDays: base.longestStreakDays,
            activeDaysInRange: days.filter { $0.words > 0 }.count, dictationWords: base.dictationWords,
            meetingWords: base.meetingWords, modelUsage: base.modelUsage, appUsage: base.appUsage,
            meetingTypeUsage: base.meetingTypeUsage)
    }

    /// Invented names far longer than a column, and counts that fit the stated session totals.
    private static func longNames() -> InsightsSnapshot {
        let base = figures()
        func usage(_ prefix: String, _ sessions: [Int], backend: String? = nil, endpoint: String? = nil) -> [InsightsUsage] {
            sessions.enumerated().map { index, count in
                InsightsUsage(id: "\(prefix)-\(index + 1)", name: "\(prefix) \(index + 1) with a very long invented name",
                              sessions: count, words: 640_000 - (index + 1) * 1_000, backend: backend, endpoint: endpoint)
            }
        }
        // Twelve app shares sum to the 184 dictation sessions and nine type shares to the 25
        // meetings, so no row reads past 100 percent.
        let appSessions = [33, 28, 24, 21, 19, 17, 15, 11, 7, 4, 3, 2]
        let modelSessions = (1...7).map { 409 - $0 * 9 }
        let typeSessions = [7, 5, 4, 3, 2, 1, 1, 1, 1]
        let lifetime = InsightsTotals(dictationWords: 500_000, dictationSessions: base.lifetime.dictationSessions,
                                      meetingWords: 640_000, meetings: 1_000, averageWPM: base.lifetime.averageWPM,
                                      meetingDurationSeconds: 1_152_000)
        return InsightsSnapshot(
            range: base.range, generatedAt: base.generatedAt, lifetime: lifetime, selected: base.selected,
            dailyActivity: base.dailyActivity, currentStreakDays: base.currentStreakDays,
            longestStreakDays: base.longestStreakDays, activeDaysInRange: base.activeDaysInRange,
            dictationWords: base.dictationWords, meetingWords: base.meetingWords,
            modelUsage: usage("Model", modelSessions, backend: "openai-realtime",
                              endpoint: "wss://a-very-long-invented-host.speech.example.com/v1/realtime"),
            appUsage: usage("App", appSessions), meetingTypeUsage: usage("Type", typeSessions), cotypist: base.cotypist)
    }

    /// A preference domain invented for one picture, never the settings of the app.
    private static func preferenceStore(named: String, hidden: [InsightsCard] = []) -> InsightsLayoutStore {
        let suite = "InsightsStateShots.\(named)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let store = InsightsLayoutStore(defaults: defaults)
        store.save(InsightsCardLayout(hidden: Set(hidden)))
        return store
    }

    /// The saved figures arrive and the newer read fails after them.
    private static func refreshFailed(_ name: String, _ state: String, size: NSSize) -> Shot {
        struct Failure: Error {}
        let snapshot = figures()
        let store = preferenceStore(named: name)
        return Shot(name: name, state: state, size: size, view: { _ in
            AnyView(InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot }, loadFigures: { _ in
                AsyncThrowingStream { answers in
                    answers.yield(InsightsFigures(snapshot: snapshot, isUpdating: true))
                    answers.finish(throwing: Failure())
                }
            }, loadCuriosity: { _, _ in nil }, onBack: {}, clock: { InsightsBoardFixture.now },
                layoutStore: store)
                .background(TranscriberTheme.backgroundBase))
        })
    }

    private static func insights(_ name: String, _ state: String, snapshot: InsightsSnapshot,
                                 open: Set<InsightsBreakdownCard> = [], zoom: TranscriberZoomStep? = nil,
                                 size: NSSize, restingRange: InsightsRange? = nil,
                                 achievements: [Achievement] = [],
                                 resting: InsightsRestingInteraction? = nil,
                                 restingCardHover: InsightsCard? = nil,
                                 restingDrag: InsightsDragRestingState? = nil,
                                 hiddenCards: [InsightsCard] = [],
                                 opensCardsMenu: Bool = false) -> Shot {
        let store = preferenceStore(named: name, hidden: hiddenCards)
        var shot = Shot(name: name, state: state, size: size, view: { _ in
            AnyView(InsightsView(initialSection: .words, achievements: achievements,
                                 loadSnapshot: { _ in snapshot }, loadCuriosity: { _, _ in nil },
                                 onBack: {}, restingOpenBreakdowns: open, restingRange: restingRange,
                                 restingInteraction: resting, restingCardHover: restingCardHover,
                                 restingDrag: restingDrag,
                                 clock: { InsightsBoardFixture.now }, layoutStore: store)
                .background(TranscriberTheme.backgroundBase))
        })
        if opensCardsMenu {
            shot.afterLayout = { _, window in
                _ = TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == "insights.cards" }, in: window)
            }
        }
        shot.zoom = zoom
        // A state page drawn at another zoom grows its canvas, so its full content stays in view.
        shot.scalesHeightWithZoom = true
        return shot
    }

    /// The saved figures with the newer ones still on their way, which the app passes through fast.
    private static func updating(_ name: String, _ state: String, zoom: TranscriberZoomStep, size: NSSize) -> Shot {
        let snapshot = figures()
        let store = preferenceStore(named: name)
        var shot = Shot(name: name, state: state, size: size, view: { _ in
            AnyView(InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot }, loadFigures: { _ in
                AsyncThrowingStream { answers in
                    answers.yield(InsightsFigures(snapshot: snapshot, isUpdating: true))
                    Task {
                        try? await Task.sleep(for: .seconds(3_600))
                        answers.finish()
                    }
                }
            }, loadCuriosity: { _, _ in nil }, onBack: {}, clock: { InsightsBoardFixture.now },
                layoutStore: store)
                .background(TranscriberTheme.backgroundBase))
        })
        shot.zoom = zoom
        return shot
    }
}
