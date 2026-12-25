// ───────────────────────────────────────────────────────────────
// MODULE: Achievement Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@Suite("Achievements")
struct AchievementTests {
    private static let day1 = Date(timeIntervalSince1970: 1_765_000_000)
    private static let day2 = day1.addingTimeInterval(86_400)
    private static let day3 = day2.addingTimeInterval(86_400)

    @Test("tier math names the earned tier, the next goal and the progress toward it")
    func tierMath() {
        let locked = Achievement(track: .meetings, count: 10, unlockedTiers: 0, unlocked: nil)
        #expect(!locked.isUnlocked)
        #expect(locked.title == "Meetings captured")
        #expect(locked.next == 25)
        #expect(locked.progress == 0.4)
        #expect(locked.detail == "Next: 25 meetings")

        let middle = Achievement(track: .meetings, count: 120, unlockedTiers: 3, unlocked: Self.day1)
        #expect(middle.title == "100 meetings captured")
        #expect(middle.goal == 100)
        #expect(middle.next == 200)
        #expect(middle.progress == 0.6)
        #expect(middle.tierLabel == "Tier 3 of 6")

        let done = Achievement(track: .streak, count: 140, unlockedTiers: 6, unlocked: Self.day1)
        #expect(done.isComplete)
        #expect(done.next == nil)
        #expect(done.progress == 1)
        #expect(done.title == "100-day streak")
        #expect(done.detail == "Every tier unlocked")
    }

    @Test("the first scan seeds every reached tier silently, one badge per track")
    func silentBackfill() {
        var ledger = AchievementLedger()
        let update = ledger.update([.meetings: 230, .words: 61_000, .streak: 12], now: Self.day1)
        #expect(update.celebration == nil)
        #expect(update.badges.count == AchievementTrack.allCases.count)
        #expect(update.badges.map(\.track) == AchievementTrack.allCases)
        let meetings = update.badges.first { $0.track == .meetings }
        #expect(meetings?.unlockedTiers == 4)
        #expect(meetings?.unlocked == Self.day1)
        #expect(update.badges.first { $0.track == .words }?.unlockedTiers == 4)
        #expect(update.badges.first { $0.track == .notes }?.isUnlocked == false)
        #expect(ledger.seeded)
    }

    @Test("a later scan celebrates only the highest new tier, never a burst")
    func oneCelebrationPerUnlock() {
        var ledger = AchievementLedger()
        _ = ledger.update([.meetings: 20, .notes: 0], now: Self.day1)
        let crossed = ledger.update([.meetings: 60, .notes: 12, .hours: 1], now: Self.day2)
        // Meetings jumped two tiers and notes two, hours one: the highest new tier wins, the
        // earlier track in order breaks the tie, and every crossing is still recorded.
        #expect(crossed.celebration?.track == .meetings)
        #expect(crossed.celebration?.unlockedTiers == 2)
        #expect(crossed.badges.first { $0.track == .notes }?.unlockedTiers == 2)
        #expect(crossed.badges.first { $0.track == .hours }?.unlockedTiers == 1)
        ledger.celebrated()
        let again = ledger.update([.meetings: 60, .notes: 12, .hours: 1], now: Self.day3)
        #expect(again.celebration == nil)
    }

    @Test("a celebration no one saw waits in the saved ledger until it is answered")
    func unseenCelebrationSurvivesQuit() throws {
        var ledger = AchievementLedger()
        _ = ledger.update([.meetings: 20], now: Self.day1)
        #expect(ledger.update([.meetings: 60], now: Self.day2).celebration?.unlockedTiers == 2)

        // The app quits with no window open: the next launch still has the tier to celebrate.
        var relaunched = try JSONDecoder().decode(AchievementLedger.self, from: JSONEncoder().encode(ledger))
        #expect(relaunched.update([.meetings: 60], now: Self.day3).celebration?.track == .meetings)
        // A lower tier on another track does not replace it, and a higher one does.
        #expect(relaunched.update([.meetings: 60, .notes: 1], now: Self.day3).celebration?.track == .meetings)
        #expect(relaunched.update([.meetings: 60, .notes: 30], now: Self.day3).celebration?.track == .notes)

        relaunched.celebrated()
        var answered = try JSONDecoder().decode(AchievementLedger.self, from: JSONEncoder().encode(relaunched))
        #expect(answered.update([.meetings: 60, .notes: 30], now: Self.day3).celebration == nil)
    }

    @Test("a ledger saved before the wait was stored decodes with nothing pending")
    func olderLedgerDecodes() throws {
        let ledger = try JSONDecoder().decode(AchievementLedger.self, from: Data(#"{"dates":{},"seeded":true}"#.utf8))
        #expect(ledger.seeded)
        #expect(ledger.pending == nil)
    }

    @Test("Share image explains why it waits when the period has nothing to draw")
    func shareNeedsActivity() {
        #expect(InsightsPageLogic.shareUnavailableReason(canExport: true, isLoaded: true) == nil)
        #expect(InsightsPageLogic.shareUnavailableReason(canExport: false, isLoaded: true)?.contains("No activity") == true)
        #expect(InsightsPageLogic.shareUnavailableReason(canExport: false, isLoaded: false) == "Loading your activity")
    }

    @Test("an unlock date survives a later deletion that lowers the count")
    func datesSurviveDeletion() {
        var ledger = AchievementLedger()
        _ = ledger.update([:], now: Self.day1)
        _ = ledger.update([.meetings: 30], now: Self.day2)
        ledger.celebrated()
        let after = ledger.update([.meetings: 5], now: Self.day3)
        let meetings = after.badges.first { $0.track == .meetings }
        #expect(meetings?.unlockedTiers == 1)
        #expect(meetings?.unlocked == Self.day2)
        #expect(after.celebration == nil)
    }

    @Test("the ledger round-trips through the app config and an old config decodes empty")
    func ledgerPersistsInConfig() throws {
        var ledger = AchievementLedger()
        _ = ledger.update([.words: 1_200], now: Self.day1)
        var config = AppConfig()
        config.achievementLedger = ledger
        let data = try JSONEncoder().encode(config)
        let decoded = try JSONDecoder().decode(AppConfig.self, from: data)
        #expect(decoded.achievementLedger == ledger)
        let old = try JSONDecoder().decode(AppConfig.self, from: Data("{}".utf8))
        #expect(old.achievementLedger == AchievementLedger())
    }

    @Test("an earned tile shows the date and how close the next tier is, or that none is left")
    func tileLines() throws {
        let compact = IntegerFormatStyle<Int>.number.notation(.compactName).rounded(rule: .down)
        let day = Self.day1.formatted(.dateTime.day().month(.abbreviated))
        let middle = Achievement(track: .meetings, count: 86, unlockedTiers: 2, unlocked: Self.day1)
        // The count never breaks inside: its spaces are unbreakable.
        #expect(AchievementPresentation.tileLine(middle, now: Self.day1) == "\(day) · 86\u{00A0}of\u{00A0}100")
        // 99,600 of 100,000 words must not read as the goal reached.
        let close = Achievement(track: .words, count: 99_600, unlockedTiers: 4, unlocked: Self.day1)
        let line = try #require(AchievementPresentation.tileLine(close, now: Self.day1))
        #expect(line == "\(day) · \(99_600.formatted(compact))\u{00A0}of\u{00A0}\(100_000.formatted(compact))")
        #expect(99_600.formatted(compact) != 100_000.formatted(compact))
        let done = Achievement(track: .streak, count: 140, unlockedTiers: 6, unlocked: Self.day1)
        #expect(AchievementPresentation.tileLine(done, now: Self.day1) == "\(day) · Every tier")
        let locked = Achievement(track: .templates, count: 0, unlockedTiers: 0, unlocked: nil)
        #expect(AchievementPresentation.tileLine(locked, now: Self.day1) == nil)
    }

    @Test("the celebration only thanks, and the detail line names the next goal")
    func nextGoalWords() {
        let badge = Achievement(track: .meetings, count: 120, unlockedTiers: 3, unlocked: Self.day1)
        #expect(AchievementPresentation.celebrationLine(badge) == "Thanks for making \(AppIdentity.displayName) part of your day.")
        #expect(AchievementPresentation.detailLine(badge).hasSuffix(". Next: 200 meetings"))
        let streak = Achievement(track: .streak, count: 8, unlockedTiers: 3, unlocked: Self.day1)
        #expect(streak.detail == "Next: 14-day streak")
    }

    @Test("a measure's badge takes the colour of its Insights total, and no two tiles side by side share one")
    func trackColours() {
        #expect(AchievementTrack.words.color == TranscriberTheme.chartCategory2)
        #expect(AchievementTrack.hours.color == TranscriberTheme.chartCategory1)
        #expect(AchievementTrack.meetings.color == TranscriberTheme.chartCategory5)
        #expect(AchievementTrack.streak.color == TranscriberTheme.chartCategory3)
        #expect(AchievementTrack.terms.color == TranscriberTheme.chartCategory7)
        let tracks = AchievementTrack.allCases
        for columns in [2, 4] {
            for (index, track) in tracks.enumerated() {
                if (index + 1) % columns != 0, index + 1 < tracks.count {
                    #expect(track.color != tracks[index + 1].color, "\(track) beside its twin at \(columns) columns")
                }
                if index + columns < tracks.count {
                    #expect(track.color != tracks[index + columns].color, "\(track) above its twin at \(columns) columns")
                }
            }
        }
    }

    @Test("two across, no tile touches one of its own colour or a second locked tile")
    func twoAcrossOrder() {
        let locked: Set<AchievementTrack> = [.people, .templates]
        let badges = AchievementTrack.allCases.map { track in
            Achievement(track: track, count: locked.contains(track) ? 0 : 1_000,
                        unlockedTiers: locked.contains(track) ? 0 : 1,
                        unlocked: locked.contains(track) ? nil : Self.day1)
        }
        let order = AchievementPresentation.galleryOrder(badges, columns: 2)
        #expect(Set(order.map(\.track)) == Set(badges.map(\.track)))
        for (first, badge) in order.enumerated() {
            for (second, other) in order.enumerated() where second > first && second / 2 - first / 2 <= 1 {
                #expect(badge.isUnlocked || other.isUnlocked, "\(badge.track) touches \(other.track)")
                if badge.isUnlocked && other.isUnlocked {
                    #expect(badge.track.color != other.track.color, "\(badge.track) touches \(other.track)")
                }
            }
        }
        #expect(AchievementPresentation.galleryOrder(badges, columns: 4) == badges)
        // More locked tiles than the rows can part keep the given order.
        let none = AchievementTrack.allCases.map { Achievement(track: $0, count: 0, unlockedTiers: 0, unlocked: nil) }
        #expect(AchievementPresentation.galleryOrder(none, columns: 2) == none)
    }

    @MainActor
    @Test("support asks drop the ones already given and the gallery renders every track")
    func presentationAndRendering() {
        #expect(AchievementPresentation.supportActions(starClicked: false, coffeeClicked: false) == [.githubStar, .buyMeCoffee])
        #expect(AchievementPresentation.supportActions(starClicked: true, coffeeClicked: false) == [.buyMeCoffee])
        #expect(AchievementPresentation.supportActions(starClicked: true, coffeeClicked: true).isEmpty)

        var ledger = AchievementLedger()
        let badges = ledger.update([.meetings: 120, .words: 6_000], now: Self.day1).badges
        #expect(AchievementPresentation.unlockedCaption(badges) == "2 of 8 unlocked")
        let host = NSHostingView(rootView: AchievementGallery(badges: badges) { _ in }.frame(width: 960))
        let size = host.fittingSize
        #expect(size.width > 0)
        #expect(size.height > TranscriberChartMetrics.badgeSize * 2)
    }
}
