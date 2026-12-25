// ───────────────────────────────────────────────────────────────
// MODULE: Insights Card Layout Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import TranscriberCore
@testable import TranscriberApp

@MainActor
@Suite("Insights card layout", .serialized)
struct InsightsCardLayoutTests {
    private static let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12))!

    private func isolatedStore(_ layout: InsightsCardLayout = .standard)
        throws -> (store: InsightsLayoutStore, defaults: UserDefaults, suite: String) {
        let suite = "InsightsCardLayoutTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let store = InsightsLayoutStore(defaults: defaults)
        store.save(layout)
        return (store, defaults, suite)
    }

    private func snapshot() -> InsightsSnapshot {
        let calendar = Calendar.current
        let start = calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: Self.now))!
        let days = (0..<30).map { index in
            InsightsDailyActivity(date: calendar.date(byAdding: .day, value: index, to: start)!,
                                  words: 500 + index * 10, meetings: 1 + index % 2,
                                  meetingWords: 200, averageWPM: 130)
        }
        let totals = InsightsTotals(dictationWords: 12_000, dictationSessions: 80,
                                    meetingWords: 6_000, meetings: 45, averageWPM: 135,
                                    meetingDurationSeconds: 36_000)
        return InsightsSnapshot(
            range: .thirtyDays,
            generatedAt: Self.now,
            lifetime: totals,
            selected: totals,
            dailyActivity: days,
            currentStreakDays: 5,
            longestStreakDays: 12,
            activeDaysInRange: 30,
            dictationWords: [InsightsWordFrequency(word: "lantern", count: 8)],
            meetingWords: [InsightsWordFrequency(word: "budget", count: 5)],
            modelUsage: [InsightsUsage(id: "whisper:small", name: "Whisper Small", sessions: 80,
                                       words: 12_000, backend: "whisper")],
            appUsage: [InsightsUsage(id: "notes", name: "Notes", sessions: 80, words: 12_000)],
            meetingTypeUsage: [InsightsUsage(id: "standup", name: "Standup", sessions: 45, words: 6_000)],
            cotypist: InsightsCotypistTotals(wordsAccepted: 420, suggestionsAccepted: 61,
                                             acceptanceRate: 0.4, rateDays: 14)
        )
    }

    private func page(store: InsightsLayoutStore, pasteboard: NSPasteboard,
                      restingCardHover: InsightsCard? = nil,
                      restingDrag: InsightsDragRestingState? = nil,
                      counterScope: String = "") -> InsightsView {
        let snapshot = snapshot()
        return InsightsView(
            initialSection: .words,
            loadSnapshot: { _ in snapshot },
            loadCuriosity: { _, _ in nil },
            onBack: {},
            restingCardHover: restingCardHover,
            restingDrag: restingDrag,
            clock: { Self.now },
            counterScope: counterScope,
            pasteboard: pasteboard,
            layoutStore: store
        )
    }

    @Test("the standard order packs the rows of the present page")
    func standardOrderPacksPresentRows() {
        let layout = InsightsCardLayout()
        #expect(layout.order == InsightsCard.allCases)
        #expect(layout.packedRows(available: Set(InsightsCard.allCases), narrow: false) == [
            [.periodTotals],
            [.dailyActivity, .streak],
            [.apps, .meetingTypes],
            [.models, .typingSuggestions],
            [.achievements],
            [.words],
            [.allTimeTotals],
            [.curiosities],
        ])
        #expect(layout.packedRows(available: Set(InsightsCard.allCases), narrow: true)
            == InsightsCard.allCases.map { [$0] })
    }

    @Test("moves at the first, middle and last places close the gap")
    func movesCloseTheGap() {
        let standard = InsightsCardLayout()
        let first = standard.moving(.periodTotals, relativeTo: .apps, after: true)
        #expect(first.order.first == .dailyActivity)
        #expect(first.order.firstIndex(of: .periodTotals) == 3)
        #expect(Set(first.order) == Set(InsightsCard.allCases))

        let middle = standard.moving(.models, by: -1)
        #expect(middle.order.firstIndex(of: .models) == 4)
        #expect(middle.order.firstIndex(of: .meetingTypes) == 5)

        let last = standard.moving(.curiosities, by: -1)
        #expect(last.order.firstIndex(of: .curiosities) == 9)
        #expect(last.order.firstIndex(of: .allTimeTotals) == 10)
        #expect(standard.moving(.curiosities, by: 1) == standard)

        let hidden = standard.hiding(.streak)
        let moved = hidden.moving(.dailyActivity, by: 1)
        #expect(moved.shown.firstIndex(of: .apps) == 1)
        #expect(moved.shown.firstIndex(of: .dailyActivity) == 2)
        #expect(moved.hidden == [.streak])
    }

    @Test("hide and show keep the card's place and the menu mark")
    func hideAndShowKeepThePlace() {
        let standard = InsightsCardLayout()
        let hidden = standard.hiding(.words)
        #expect(!hidden.shown.contains(.words))
        #expect(hidden.order == standard.order)
        #expect(hidden.showing(.words) == standard)

        var changed = hidden
        let sections = InsightsCardEditing.menuSections(
            layout: hidden,
            available: Set(InsightsCard.allCases).subtracting([.words]),
            canUndo: true,
            canRedo: false,
            toggle: { changed = changed.toggling($0) },
            undo: {}, redo: {}, reset: {}
        )
        let rows = sections[0].actions
        #expect(rows.count == InsightsCard.allCases.count)
        #expect(rows.first { $0.title == "Most-used words" }?.mark == .off)
        #expect(rows.first { $0.title == "Most-used words" }?.subtitle == "No figures in this period")
        #expect(rows.first { $0.title == "Daily activity" }?.mark == .on)
        #expect(sections.last?.actions.first?.title == "Reset layout")
        #expect(sections[1].actions.allSatisfy { $0.shortcutIsMenuOwned })

        rows.first { $0.title == "Most-used words" }?.perform()
        #expect(!changed.hidden.contains(.words))
    }

    @Test("a damaged value falls back without being written")
    func damagedValueFallsBackWithoutWriting() throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        isolated.defaults.set("not a layout", forKey: InsightsLayoutStore.preferenceKey)
        let before = isolated.defaults.string(forKey: InsightsLayoutStore.preferenceKey)
        #expect(isolated.store.load() == .standard)
        #expect(isolated.defaults.string(forKey: InsightsLayoutStore.preferenceKey) == before)
    }

    @Test("unknown, double and missing names reconcile without losing a card")
    func unknownAndMissingNamesReconcile() throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        isolated.defaults.set(
            "{\"order\":[\"words\",\"unknown\",\"words\",\"periodTotals\"],\"hidden\":[\"words\",\"unknown\"]}",
            forKey: InsightsLayoutStore.preferenceKey
        )
        let layout = isolated.store.load()
        #expect(layout.order == [
            .dailyActivity, .streak, .apps, .meetingTypes, .models, .typingSuggestions,
            .achievements, .words, .periodTotals, .allTimeTotals, .curiosities,
        ])
        #expect(layout.hidden == [.words])
        #expect(Set(layout.order) == Set(InsightsCard.allCases))

        let missing = InsightsCardLayout(order: InsightsCard.allCases.filter { $0 != .words })
        #expect(missing.order == InsightsCard.allCases)
    }

    @Test("an older plain order keeps its known cards in their chosen sequence")
    func olderPlainOrderKeepsKnownSequence() throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        isolated.defaults.set("curiosities,words,periodTotals", forKey: InsightsLayoutStore.preferenceKey)
        let layout = isolated.store.load()
        let known: [InsightsCard] = [.curiosities, .words, .periodTotals]
        #expect(layout.order.filter { known.contains($0) } == known)
        #expect(Set(layout.order) == Set(InsightsCard.allCases))
        #expect(layout.hidden.isEmpty)
    }

    @Test("the store round-trips names through a preference store of the test's own")
    func storeRoundTripsThroughIsolatedPreferences() throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        let session = InsightsLayoutSession(store: isolated.store)
        let changed = session.layout.moving(.periodTotals, relativeTo: .apps, after: true).hiding(.words)
        session.commit(changed)
        let reloaded = InsightsLayoutSession(store: isolated.store).layout
        #expect(reloaded == changed)
        #expect(reloaded.hidden == [.words])
    }

    @Test("Undo and Redo step through moves, hides and Reset layout")
    func undoAndRedoCoverEveryChange() throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        let session = InsightsLayoutSession(store: isolated.store)
        let original = session.layout
        session.commit(original.hiding(.words))
        #expect(session.canUndo)
        session.undo()
        #expect(session.layout == original)
        #expect(session.canRedo)
        session.redo()
        #expect(session.layout.hidden == [.words])
        session.reset()
        #expect(session.layout.isStandard)
        session.undo()
        #expect(session.layout.hidden == [.words])
        session.redo()
        #expect(session.layout.isStandard)
    }

    @Test("a drag saves its crossings as one step and Escape restores the origin")
    func dragIsOneUndoStepAndCancelRestores() throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        let session = InsightsLayoutSession(store: isolated.store)
        let original = session.layout
        session.beginInteraction()
        let moved = original.moving(.periodTotals, relativeTo: .apps, after: true)
        session.commitDuringInteraction(moved)
        let finished = moved.hiding(.words)
        session.commitDuringInteraction(finished)
        #expect(!session.canUndo)
        session.endInteraction(keep: true)
        #expect(session.canUndo)
        session.undo()
        #expect(session.layout == original)
        session.redo()
        #expect(session.layout == finished)

        session.beginInteraction()
        session.commitDuringInteraction(session.layout.hiding(.apps))
        session.endInteraction(keep: false)
        #expect(session.layout == finished)
    }

    @Test("a lone half-width card takes the whole row")
    func loneHalfWidthCardTakesWholeRow() async throws {
        let hidden = Set(InsightsCard.allCases.filter { $0 != .typingSuggestions })
        let isolated = try isolatedStore(InsightsCardLayout(hidden: hidden))
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let probe = RenderedViewProbe(page(store: isolated.store, pasteboard: pasteboard),
                                      width: 1000 * TranscriberTheme.zoom.factor,
                                      height: 1800 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle(16)
        let card = try #require(probe.node(label: "Typing suggestions card")).frame
        let expected = InsightsPageLogic.column(detailWidth: 1000 * TranscriberTheme.zoom.factor).content
        #expect(abs(card.width - expected) <= 2, "card \(card.width), row \(expected)")
    }

    @Test("a card hides on the page and the Cards menu brings it back")
    func pageHideAndCardsMenuRestore() async throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        defer { TranscriberMenuPanelHost.shared.close(notify: false) }
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let probe = RenderedViewProbe(page(store: isolated.store, pasteboard: pasteboard),
                                      width: 1200 * TranscriberTheme.zoom.factor,
                                      height: 2400 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle(16)

        try #require(probe.node(label: "Reorder Period totals")).focus()
        await probe.settle()
        #expect(try #require(probe.node(label: "Hide Period totals")).press())
        await probe.settle()
        #expect(isolated.store.load().hidden.contains(.periodTotals))
        #expect(probe.node(label: "Period totals card") == nil)
        #expect(probe.strings.contains { $0.contains("Hidden Period totals") })

        #expect(TranscriberMenuTriggerRegistry.shared.open(matching: { $0 == "insights.cards" }, in: probe.window))
        await probe.settle()
        #expect(TranscriberMenuPanelHost.shared.run(actionID: "insights-card-toggle-periodTotals"))
        await probe.settle()
        #expect(!isolated.store.load().hidden.contains(.periodTotals))
    }

    @Test("the grip and Hide of a resting card stay with VoiceOver and the keyboard while nothing draws them")
    func restingControlsStayReachable() async throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let probe = RenderedViewProbe(page(store: isolated.store, pasteboard: pasteboard),
                                      width: 1200 * TranscriberTheme.zoom.factor,
                                      height: 2400 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle(16)
        var cards = 0
        for card in InsightsCard.allCases where probe.node(label: "\(card.title) card") != nil {
            cards += 1
            #expect(probe.node(label: "Reorder \(card.title)") != nil, "no grip on \(card.title)")
            #expect(probe.node(label: "Hide \(card.title)") != nil, "no Hide on \(card.title)")
        }
        #expect(cards > 3, "the page drew \(cards) cards")

        // Hide works on a card nothing has touched yet.
        #expect(try #require(probe.node(label: "Hide Daily activity")).press())
        await probe.settle()
        #expect(isolated.store.load().hidden.contains(.dailyActivity))
    }

    @Test("arrow keys move a focused card without taking chart keys")
    func arrowKeysMoveFocusedCard() async throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let probe = RenderedViewProbe(page(store: isolated.store, pasteboard: pasteboard),
                                      width: 1200 * TranscriberTheme.zoom.factor,
                                      height: 2400 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle(16)
        let card = try #require(probe.node(label: "Reorder Daily activity"))
        card.focus()
        await probe.settle()
        #expect(probe.node(label: "Reorder Daily activity")?.isFocused == true)
        let before = isolated.store.load().order.firstIndex(of: .dailyActivity)!
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            let event = try #require(NSEvent.keyEvent(
                with: type, location: .zero, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: probe.window.windowNumber,
                context: nil, characters: "\u{F701}", charactersIgnoringModifiers: "\u{F701}",
                isARepeat: false, keyCode: 125))
            probe.window.sendEvent(event)
        }
        await probe.settle()
        let after = isolated.store.load().order.firstIndex(of: .dailyActivity)!
        #expect(after > before)
    }

    @Test("VoiceOver has the same move and hide actions as the card menu")
    func voiceOverActionsMatchCardMenu() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/insights-card-editing.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        #expect(source.contains(".accessibilityAction(named: \"Move earlier\")"))
        #expect(source.contains(".accessibilityAction(named: \"Move later\")"))
        #expect(source.contains(".accessibilityAction(named: \"Hide\")"))

        var layout = InsightsCardLayout()
        let sections = InsightsCardEditing.cardSections(layout: layout, card: .words, move: { card, offset in
            layout = layout.moving(card, by: offset)
        }, hide: { card in
            layout = layout.hiding(card)
        })
        #expect(sections[0].actions[0].isEnabled)
        sections[0].actions[0].perform()
        #expect(layout.order.firstIndex(of: .words) == 7)
        sections[1].actions[0].perform()
        #expect(layout.hidden == [.words])
    }

    @Test("drag offset and pointer hover stay outside the card run counter")
    func dragAndHoverDoNotRunCards() async throws {
        let isolated = try isolatedStore()
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let scope = UUID().uuidString
        let drag = InsightsDragRestingState(
            card: .dailyActivity,
            offset: CGSize(width: 120, height: 80),
            target: InsightsDropTarget(card: .streak, after: true, horizontal: true)
        )
        let probe = RenderedViewProbe(
            page(store: isolated.store, pasteboard: pasteboard,
                 restingCardHover: .dailyActivity, restingDrag: drag, counterScope: scope),
            width: 1200 * TranscriberTheme.zoom.factor,
            height: 2400 * TranscriberTheme.zoom.factor
        )
        defer { probe.close() }
        await probe.settle(16)
        let before = PerformanceCounters.value(.insightsCardRuns, scope: scope)
        #expect(before > 0)
        await probe.settle(16)
        #expect(PerformanceCounters.value(.insightsCardRuns, scope: scope) == before)
    }

    @Test("all hidden cards leave one message with the Cards action")
    func allHiddenLeavesMessageAndCardsAction() async throws {
        let isolated = try isolatedStore(InsightsCardLayout(hidden: Set(InsightsCard.allCases)))
        defer { isolated.defaults.removePersistentDomain(forName: isolated.suite) }
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let probe = RenderedViewProbe(page(store: isolated.store, pasteboard: pasteboard),
                                      width: 1000 * TranscriberTheme.zoom.factor,
                                      height: 1000 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle(16)
        #expect(probe.strings.contains("All cards are hidden"))
        #expect(probe.nodes.contains { $0.label == "Cards" })
        #expect(probe.strings.contains("Overview"))
    }
}
