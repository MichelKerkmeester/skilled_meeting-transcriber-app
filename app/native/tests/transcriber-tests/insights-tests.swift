// ───────────────────────────────────────────────────────────────
// MODULE: Insights Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
@testable import TranscriberCore
@testable import TranscriberApp
import SQLite3
import SwiftUI
import Testing

@Suite("Local Insights", .serialized)
struct InsightsTests {
    private func makeStore() throws -> DictationStore {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-insights-test-\(UUID().uuidString).db")
        let store = DictationStore(databaseURL: url)
        try store.migrateIfNeeded()
        return store
    }

    @Test("WBCS takes the median across all saved Bodhan English stretches")
    func wordsBeforeCodeSwitchMedian() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let sample = BodhanLanguageSample(startSeconds: 0, endSeconds: 10,
            languageCode: "hi", wasAutoDetected: true)
        try store.insertDictation(
            text: "I went घर then we came वापस", durationSeconds: 10,
            startedAt: now.addingTimeInterval(-10), endedAt: now,
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [2, 4])
        )
        try store.insertDictation(
            text: "we should go घर", durationSeconds: 10,
            startedAt: now.addingTimeInterval(-20), endedAt: now.addingTimeInterval(-10),
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [3])
        )
        #expect(try store.wordsBeforeCodeSwitch() == 3)
    }

    @Test("WBCS ignores dictations without saved Bodhan measurements")
    func wordsBeforeCodeSwitchRequiresBodhanMeasurement() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertDictation(
            text: "I think नमस्ते", durationSeconds: 2,
            startedAt: now.addingTimeInterval(-2), endedAt: now
        )
        #expect(try store.wordsBeforeCodeSwitch() == nil)
    }

    @Test("Insights snapshots never query optional language-switch history")
    func snapshotDoesNotReadCuriosityHistory() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let sample = BodhanLanguageSample(startSeconds: 0, endSeconds: 10,
            languageCode: "hi", wasAutoDetected: true)
        try store.insertDictation(
            text: "we went घर", durationSeconds: 10,
            startedAt: now.addingTimeInterval(-10), endedAt: now,
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [2])
        )
        try store.insertDictation(
            text: "long ago we went घर", durationSeconds: 10,
            startedAt: now.addingTimeInterval(-200 * 86400 - 10),
            endedAt: now.addingTimeInterval(-200 * 86400),
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [6])
        )
        #expect(try store.insightsWordsBeforeCodeSwitch(range: .ninetyDays, now: now) == 2)
        #expect(try store.insightsWordsBeforeCodeSwitch(range: .allTime, now: now) == 4)
        let expected = try store.insightsSnapshot(range: .ninetyDays, now: now)
        // Making the optional table unavailable catches any accidental access,
        // including a query that discards its calculated value.
        try executeWBCTestSQL(store, "DROP TABLE bodhan_wbcs_measurements")
        #expect(try store.insightsSnapshot(range: .ninetyDays, now: now) == expected)
        #expect(throws: (any Error).self) {
            try store.insightsWordsBeforeCodeSwitch(range: .ninetyDays, now: now)
        }
    }

    @Test("Curiosity loads only on expansion and caches values including no measurements")
    @MainActor
    func curiosityLoadsOnDemand() async {
        for result in [nil, 3.0] as [Double?] {
            let model = InsightsCuriosityModel()
            var calls = 0
            let loader: () async throws -> Double? = { calls += 1; return result }
            await model.load(isExpanded: false, using: loader)
            #expect(calls == 0)
            #expect(!model.isLoaded)
            await model.load(isExpanded: true, using: loader)
            await model.load(isExpanded: false, using: loader)
            await model.load(isExpanded: true, using: loader)
            #expect(calls == 1)
            #expect(model.isLoaded)
            #expect(model.value == result)
            // A new snapshot gets its own model and must load fresh data.
            let refreshed = InsightsCuriosityModel()
            await refreshed.load(isExpanded: true, using: loader)
            #expect(calls == 2)
        }
    }

    @Test("Cancelled curiosity completions are not cached, and errors can be retried")
    @MainActor
    func curiosityCancellationAndRetry() async {
        let model = InsightsCuriosityModel()
        let worker = Task {
            await model.load(isExpanded: true) {
                withUnsafeCurrentTask { $0?.cancel() }
                return 99
            }
        }
        await worker.value
        #expect(!model.isLoaded)
        #expect(model.value == nil)
        #expect(model.errorMessage == nil)
        await model.load(isExpanded: true) { throw CocoaError(.fileReadUnknown) }
        #expect(!model.isLoaded)
        #expect(model.errorMessage != nil)
        await model.load(isExpanded: true) { 2 }
        #expect(model.value == 2)
        #expect(model.isLoaded)
        #expect(model.errorMessage == nil)
    }

    @Test("Cancelled language-switch queries throw instead of returning an empty measurement")
    func curiosityStoreCancellation() async throws {
        let store = try makeStore()
        let worker = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            #expect(throws: CancellationError.self) {
                try store.wordsBeforeCodeSwitch()
            }
        }
        await worker.value
    }

    @Test("Bodhan mixed transcript counts switches inside a single audio window")
    func bodhanMixedSwitchesWithinWindow() {
        #expect(WordsBeforeCodeSwitch.bodhanMixedRunLengths(in: "I went घर फिर we came वापस") == [2, 2])
        #expect(WordsBeforeCodeSwitch.bodhanMixedRunLengths(in: "I think yeh bahut accha hai") == [2])
        #expect(WordsBeforeCodeSwitch.bodhanMixedRunLengths(in: "I kept speaking English") == [])
    }

    @Test("Bodhan measurements survive reopening and retain detected window languages")
    func bodhanMeasurementsPersist() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let sample = BodhanLanguageSample(startSeconds: 0, endSeconds: 8,
            languageCode: "hi", wasAutoDetected: true)
        let id = try store.insertDictation(
            text: "I went घर फिर", durationSeconds: 8,
            startedAt: now.addingTimeInterval(-8), endedAt: now,
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [2])
        )
        let reopened = DictationStore(databaseURL: store.resolvedDatabaseURL)
        #expect(try reopened.wordsBeforeCodeSwitch() == 2)
        #expect(try reopened.bodhanWBCSMeasurement(dictationID: id)?.languageSamples == [sample])
    }

    @Test("WBCS excludes ineligible Bodhan output, unfinished runs, and Quill")
    func wordsBeforeCodeSwitchExclusions() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let sample = BodhanLanguageSample(startSeconds: 0, endSeconds: 10,
            languageCode: "hi", wasAutoDetected: false)
        let coreID = try store.insertDictation(
            text: "I think नमस्ते", durationSeconds: 10,
            startedAt: now.addingTimeInterval(-10), endedAt: now,
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: nil)
        )
        try store.insertDictation(
            text: "I kept speaking English", durationSeconds: 10,
            startedAt: now.addingTimeInterval(-20), endedAt: now.addingTimeInterval(-10),
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [])
        )
        try store.insertQuilDictation(
            outputText: "I think नमस्ते", originalText: "original", instruction: "summarize",
            backend: "test", model: "test", durationSeconds: 10,
            startedAt: now.addingTimeInterval(-30), endedAt: now.addingTimeInterval(-20)
        )
        #expect(try store.wordsBeforeCodeSwitch() == nil)
        #expect(try store.bodhanWBCSMeasurement(dictationID: coreID)?.runLengths == nil)
        #expect(try store.bodhanWBCSMeasurement(dictationID: coreID)?.languageSamples == [sample])
    }

    @Test("WBCS applies history filters to stored Bodhan runs")
    func wordsBeforeCodeSwitchFilters() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let sample = BodhanLanguageSample(startSeconds: 0, endSeconds: 10,
            languageCode: "hi", wasAutoDetected: true)
        let id = try store.insertDictation(
            text: "I घर", durationSeconds: 10,
            targetAppName: "Notes", targetAppBundleID: "com.apple.Notes",
            startedAt: now.addingTimeInterval(-10), endedAt: now,
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [1])
        )
        try store.insertDictation(
            text: "I think we घर", durationSeconds: 10, source: "ios",
            startedAt: now.addingTimeInterval(-110), endedAt: now.addingTimeInterval(-100),
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [3])
        )
        #expect(try store.wordsBeforeCodeSwitch() == 2)
        #expect(try store.wordsBeforeCodeSwitch(origin: .fromIPhone) == 3)
        #expect(try store.wordsBeforeCodeSwitch(targetApplication:
            DictationTargetApplication(name: "Notes", bundleID: "com.apple.Notes")) == 1)
        let boundary = ISO8601DateFormatter().string(from: now.addingTimeInterval(-50))
        #expect(try store.wordsBeforeCodeSwitch(fromDate: boundary) == 1)
        #expect(try store.wordsBeforeCodeSwitch(toDate: boundary) == 3)
        try store.deleteDictation(id: id)
        #expect(try store.wordsBeforeCodeSwitch() == 3)
    }

    @Test("WBCS reads saved runs beyond the former history limit")
    func wordsBeforeCodeSwitchPersistentHistory() throws {
        let store = try makeStore()
        try executeWBCTestSQL(store, """
        WITH RECURSIVE records(id) AS (
            SELECT 1 UNION ALL SELECT id + 1 FROM records WHERE id < 2050
        )
        INSERT INTO dictations(timestamp, raw_text, word_count, source)
        SELECT '2026-09-26T00:00:00Z', 'I घर', 2, 'dictation' FROM records
        """)
        try executeWBCTestSQL(store, """
        INSERT INTO bodhan_wbcs_measurements(dictation_id, version, language_samples, run_lengths)
        SELECT id, 1, x'5B5D', x'5B315D' FROM dictations
        """)
        let reopened = DictationStore(databaseURL: store.resolvedDatabaseURL)
        #expect(try reopened.wordsBeforeCodeSwitch() == 1)
        #expect(try wbcsMeasurementCount(store) == 2050)
    }

    @Test("Transcript edits preserve the spoken measurement; deletion removes it")
    func wordsBeforeCodeSwitchPersistsAcrossTextEdits() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let sample = BodhanLanguageSample(startSeconds: 0, endSeconds: 2,
            languageCode: "hi", wasAutoDetected: true)
        let id = try store.insertDictation(
            text: "I think घर", durationSeconds: 2,
            startedAt: now.addingTimeInterval(-2), endedAt: now,
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [2])
        )
        // An installation of the earlier PR revision can have this trigger.
        try executeWBCTestSQL(store, """
        CREATE TRIGGER bodhan_wbcs_invalidate_update AFTER UPDATE OF raw_text ON dictations
        BEGIN DELETE FROM bodhan_wbcs_measurements WHERE dictation_id = NEW.id; END
        """)
        try store.migrateIfNeeded()
        #expect(try store.wordsBeforeCodeSwitch() == 2)
        try executeWBCTestSQL(store, "UPDATE dictations SET raw_text = 'I घर again' WHERE id = \(id)")
        #expect(try store.wordsBeforeCodeSwitch() == 2)
        #expect(try store.bodhanWBCSMeasurement(dictationID: id)?.languageSamples == [sample])
        try executeWBCTestSQL(store, "UPDATE dictations SET source = 'quil' WHERE id = \(id)")
        #expect(try store.wordsBeforeCodeSwitch() == nil)
        try executeWBCTestSQL(store, "UPDATE dictations SET source = 'dictation' WHERE id = \(id)")
        #expect(try store.wordsBeforeCodeSwitch() == 2)
        try store.deleteDictation(id: id)
        #expect(try wbcsMeasurementCount(store) == 0)
    }

    @Test("A failed optional measurement write leaves the dictation in history")
    func measurementFailureKeepsDictation() throws {
        let store = try makeStore()
        try executeWBCTestSQL(store, """
        CREATE TRIGGER reject_bodhan_measurement BEFORE INSERT ON bodhan_wbcs_measurements
        BEGIN SELECT RAISE(ABORT, 'injected measurement failure'); END
        """)
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let sample = BodhanLanguageSample(startSeconds: 0, endSeconds: 2,
            languageCode: "hi", wasAutoDetected: true)
        let id = try store.insertDictation(
            text: "I went घर", durationSeconds: 2,
            startedAt: now.addingTimeInterval(-2), endedAt: now,
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [2])
        )
        #expect(try store.dictation(id: id)?.rawText == "I went घर")
        #expect(try store.wordsBeforeCodeSwitch() == nil)
    }

    @Test("Clearing history before a measurement write leaves no language samples")
    func clearedDictationRejectsLateMeasurement() throws {
        let store = try makeStore()
        try executeWBCTestSQL(store, """
        CREATE TRIGGER clear_new_dictation AFTER INSERT ON dictations
        BEGIN UPDATE dictations SET deleted_at = 123 WHERE id = NEW.id; END
        """)
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let sample = BodhanLanguageSample(startSeconds: 0, endSeconds: 2,
            languageCode: "hi", wasAutoDetected: true)
        _ = try store.insertDictation(
            text: "I went घर", durationSeconds: 2,
            startedAt: now.addingTimeInterval(-2), endedAt: now,
            bodhanMeasurement: BodhanWBCSMeasurement(languageSamples: [sample], runLengths: [2])
        )
        #expect(try wbcsMeasurementCount(store) == 0)
        #expect(try store.wordsBeforeCodeSwitch() == nil)
    }

    @Test("Model and app usage survive reopening, group by identity, and follow range and deletion")
    func attributionBreakdowns() throws {
        let store = try makeStore()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 10, day: 7))!
        let model = DictationModelIdentity(backend: "bodhan", model: "flex-int8", name: "Bodhan Flex Lite")
        let first = try store.insertDictation(text: "one two", durationSeconds: 2,
            targetAppName: "Notes", targetAppBundleID: "com.apple.Notes",
            startedAt: now, endedAt: now, transcriptionModel: model)
        try store.insertDictation(text: "three", durationSeconds: 1,
            targetAppName: "Renamed Notes", targetAppBundleID: "com.apple.Notes",
            startedAt: now, endedAt: now, transcriptionModel: model)
        try store.insertDictation(text: "legacy", durationSeconds: 1, startedAt: now, endedAt: now)
        let old = calendar.date(byAdding: .day, value: -100, to: now)!
        try store.insertDictation(text: "older", durationSeconds: 1,
            targetAppName: "Old App", startedAt: old, endedAt: old, transcriptionModel: model)
        let reopened = DictationStore(databaseURL: store.resolvedDatabaseURL)
        try reopened.migrateIfNeeded()
        let snapshot = try reopened.insightsSnapshot(range: .ninetyDays, now: now, calendar: calendar)
        #expect(snapshot.modelUsage.first?.id == "bodhan:flex-int8")
        #expect(snapshot.modelUsage.first?.sessions == 2)
        #expect(snapshot.modelUsage.first?.words == 3)
        #expect(snapshot.modelUsage.last?.id == "unknown")
        #expect(snapshot.modelUsage.last?.sessions == 1)
        #expect(snapshot.appUsage.first?.id == "bundle:com.apple.Notes")
        #expect(snapshot.appUsage.first?.sessions == 2)
        #expect(snapshot.appUsage.count == 2)
        #expect(try reopened.insightsSnapshot(range: .allTime, now: now, calendar: calendar).modelUsage.first?.sessions == 3)
        try reopened.deleteDictation(id: first)
        let deleted = try reopened.insightsSnapshot(range: .ninetyDays, now: now, calendar: calendar)
        #expect(deleted.modelUsage.first(where: { $0.id == "bodhan:flex-int8" })?.words == 1)
        #expect(deleted.appUsage.first(where: { $0.id == "bundle:com.apple.Notes" })?.sessions == 1)
    }

    @Test("Model usage retains the actual endpoint and keeps different routes separate")
    func modelEndpointAttribution() throws {
        let store = try makeStore()
        let now = Date()
        let endpoints = ["https://speech.example.com/v1/transcriptions", "https://speech.example.com/v2/transcriptions"]
        for endpoint in endpoints {
            try store.insertDictation(text: "hello world", durationSeconds: 2,
                startedAt: now, endedAt: now,
                transcriptionModel: .init(backend: "hosted", model: "  model-a  ", name: "Model A", endpoint: endpoint))
        }
        // A local fallback is attributed to the local model, not the failed hosted route.
        try store.insertDictation(text: "local result", durationSeconds: 2,
            startedAt: now, endedAt: now,
            transcriptionModel: .init(backend: "whisper", model: "small", name: "Whisper Small"))
        let reopened = DictationStore(databaseURL: store.resolvedDatabaseURL)
        try reopened.migrateIfNeeded()
        let snapshot = try reopened.insightsSnapshot(range: .allTime, now: now)
        let hosted = snapshot.modelUsage.filter { $0.backend == "hosted" }
        #expect(hosted.count == 2)
        #expect(Set(hosted.compactMap(\.endpoint)) == Set(endpoints))
        #expect(hosted.allSatisfy { $0.sessions == 1 && $0.words == 2 })
        #expect(hosted.allSatisfy { $0.id.hasPrefix("hosted:model-a:") })
        let local = try #require(snapshot.modelUsage.first { $0.backend == "whisper" })
        #expect(local.id == "whisper:small")
        #expect(local.endpoint == nil)
        #expect(snapshot.appUsage.allSatisfy { $0.backend == nil && $0.endpoint == nil })
    }

    @Test("Attribution excludes Quill and computer commands")
    func attributionExcludesOtherModes() throws {
        let store = try makeStore()
        let now = Date()
        for source in ["quil", "cua"] {
            try store.insertDictation(text: "some command", durationSeconds: 1, source: source,
                targetAppName: "Notes", startedAt: now, endedAt: now,
                transcriptionModel: .init(backend: "test", model: "test", name: "Test"))
        }
        let snapshot = try store.insightsSnapshot(range: .allTime, now: now)
        #expect(snapshot.modelUsage.isEmpty)
        #expect(snapshot.appUsage.isEmpty)
    }

    @Test("Heatmap pages keep every day and open on the current month")
    func currentMonthFocus() {
        for firstWeekday in [1, 2] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(secondsFromGMT: 0)!
            calendar.firstWeekday = firstWeekday
            let now = calendar.date(from: DateComponents(year: 2026, month: 10, day: 7))!
            for range in InsightsRange.allCases {
                var day = range.startDate(now: now, calendar: calendar)
                    ?? calendar.date(byAdding: .year, value: -3, to: now)!
                var activity: [InsightsDailyActivity] = []
                while day <= now {
                    activity.append(.init(date: day, words: 0, meetings: 0))
                    day = calendar.date(byAdding: .day, value: 1, to: day)!
                }
                let heatmapDays = activity.map { TranscriberCalendarHeatmapDay(date: $0.date, value: 0) }
                let state = TranscriberCalendarHeatmapLogic.pages(from: heatmapDays, now: now, calendar: calendar)
                #expect(state.pages.reduce(0) { $0 + $1.days.count } == heatmapDays.count)
                #expect(state.pages.indices.contains(state.defaultIndex))
                if state.pages.indices.contains(state.defaultIndex) {
                    #expect(state.pages[state.defaultIndex].days.contains {
                        calendar.isDate($0.date, equalTo: now, toGranularity: .month)
                    })
                }
            }
            #expect(TranscriberCalendarHeatmapLogic.pages(from: [], now: now, calendar: calendar).pages.isEmpty)
        }
    }

    @Test("empty history returns a complete zero-filled range")
    func emptyHistory() throws {
        let store = try makeStore()
        // 2026-07-15T00:00:00Z
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let snapshot = try store.insightsSnapshot(range: .thirtyDays, now: now)

        #expect(snapshot.selected.totalWords == 0)
        #expect(snapshot.dailyActivity.count == 30)
        #expect(snapshot.activeDaysInRange == 0)
        #expect(snapshot.dictationWords.isEmpty)
        #expect(snapshot.meetingWords.isEmpty)
    }

    @Test("range aggregates dictations and only finished meeting states")
    func rangeAggregation() throws {
        let store = try makeStore()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let recent = calendar.date(byAdding: .day, value: -2, to: now)!
        let old = calendar.date(byAdding: .day, value: -45, to: now)!

        try store.insertDictation(text: "Nordic signal signal", durationSeconds: 60, startedAt: recent.addingTimeInterval(-60), endedAt: recent)
        try store.insertDictation(text: "old archive", durationSeconds: 60, startedAt: old.addingTimeInterval(-60), endedAt: old)
        try store.insertMeeting(
            title: "Finished", calendarEventID: nil, startTime: recent,
            endTime: recent.addingTimeInterval(120), rawTranscript: "product rhythm rhythm",
            formattedNotes: "", micAudioPath: nil, systemAudioPath: nil
        )
        let live = try store.createLiveMeeting(title: "Still live", calendarEventID: nil, startTime: recent)
        try store.updateMeetingManualNotes(id: live, manualNotes: "should stay private from insights")

        let snapshot = try store.insightsSnapshot(range: .thirtyDays, now: now, calendar: calendar)
        #expect(snapshot.lifetime.dictationWords == 5)
        #expect(snapshot.selected.dictationWords == 3)
        #expect(snapshot.selected.meetings == 1)
        #expect(snapshot.selected.meetingWords == 3)
        #expect(snapshot.selected.averageWPM == 3)
        #expect(snapshot.dailyActivity.reduce(0) { $0 + $1.dictationWords } == 3)
        #expect(snapshot.dailyActivity.reduce(0) { $0 + $1.meetingWords } == 3)
        #expect(snapshot.dailyActivity.reduce(0) { $0 + $1.meetings } == 1)
        #expect(snapshot.dictationWords.first?.word == "signal")
        #expect(snapshot.meetingWords.first?.word == "rhythm")
    }

    @Test("average pace excludes words without a measured duration")
    func averagePaceExcludesUntimedWords() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertDictation(
            text: "one two",
            durationSeconds: 60,
            startedAt: now.addingTimeInterval(-60),
            endedAt: now
        )
        try store.insertDictation(
            text: "three four five",
            durationSeconds: 0,
            startedAt: now,
            endedAt: now
        )

        let snapshot = try store.insightsSnapshot(range: .allTime, now: now)

        #expect(snapshot.lifetime.totalWords == 5)
        #expect(snapshot.lifetime.averageWPM == 2)
        #expect(snapshot.selected.averageWPM == 2)
    }

    @Test("Quill insights use the spoken prompt and exclude model output")
    func quillInsightsUseSpokenPrompt() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertDictation(
            text: "spokenanchor",
            durationSeconds: 60,
            startedAt: now.addingTimeInterval(-60),
            endedAt: now
        )
        try store.insertQuilDictation(
            outputText: "generatedartifact generatedartifact generatedartifact",
            originalText: "highlightartifact highlightartifact",
            instruction: "rewriteprompt concisely",
            backend: "gemma4LiteRT",
            model: "gemma-4-e4b-it",
            durationSeconds: 60,
            startedAt: now.addingTimeInterval(-60),
            endedAt: now
        )

        let snapshot = try store.insightsSnapshot(range: .allTime, now: now)
        let words = Set(snapshot.dictationWords.map(\.word))

        #expect(snapshot.lifetime.dictationWords == 3)
        #expect(snapshot.lifetime.dictationSessions == 1)
        #expect(snapshot.lifetime.averageWPM == 1.5)
        #expect(words.contains("spokenanchor"))
        #expect(words.contains("rewriteprompt"))
        #expect(!words.contains("generatedartifact"))
        #expect(!words.contains("highlightartifact"))
    }

    @Test("selected average pace uses the caller's local-day boundary")
    func selectedAveragePaceUsesLocalDayBoundary() throws {
        let store = try makeStore()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Asia/Kolkata"))
        let localMidnightRecord = try #require(calendar.date(from: DateComponents(
            year: 2026,
            month: 7,
            day: 1,
            hour: 0,
            minute: 15
        )))
        let now = try #require(calendar.date(from: DateComponents(
            year: 2026,
            month: 7,
            day: 30,
            hour: 12
        )))
        try store.insertDictation(
            text: "one two",
            durationSeconds: 60,
            startedAt: localMidnightRecord.addingTimeInterval(-60),
            endedAt: localMidnightRecord
        )

        let snapshot = try store.insightsSnapshot(
            range: .thirtyDays,
            now: now,
            calendar: calendar
        )

        #expect(snapshot.selected.dictationWords == 2)
        #expect(snapshot.selected.averageWPM == 2)
    }

    @Test("snapshot reads every metric from one SQLite view")
    func snapshotUsesOneSQLiteReadView() throws {
        let store = try makeStore()
        let writer = DictationStore(databaseURL: store.databasePath())
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertDictation(
            text: "initial",
            durationSeconds: 60,
            startedAt: now.addingTimeInterval(-60),
            endedAt: now
        )
        _ = try store.insightsSnapshot(range: .thirtyDays, now: now, calendar: calendar)

        let snapshot = try store.insightsSnapshot(
            range: .thirtyDays,
            now: now,
            calendar: calendar,
            afterLifetimeRead: {
                try writer.insertDictation(
                    text: "later cache commit",
                    durationSeconds: 60,
                    startedAt: now.addingTimeInterval(-60),
                    endedAt: now
                )
                _ = try writer.insightsSnapshot(
                    range: .thirtyDays,
                    now: now,
                    calendar: calendar
                )
            }
        )

        #expect(snapshot.lifetime.dictationWords == 1)
        #expect(snapshot.selected.dictationWords == 1)
        #expect(snapshot.dailyActivity.reduce(0) { $0 + $1.words } == 1)
        #expect(snapshot.dictationWords == [InsightsWordFrequency(word: "initial", count: 1)])

        let refreshed = try store.insightsSnapshot(
            range: .thirtyDays,
            now: now,
            calendar: calendar
        )
        #expect(refreshed.lifetime.dictationWords == 4)
        #expect(refreshed.selected.dictationWords == 4)
    }

    @Test("deleted history is absent from totals, activity, and vocabulary")
    func deletedHistory() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let id = try store.insertDictation(
            text: "vanishing vocabulary", durationSeconds: 10,
            startedAt: now.addingTimeInterval(-10), endedAt: now
        )
        let beforeDeletion = try store.insightsSnapshot(range: .allTime, now: now)
        #expect(beforeDeletion.lifetime.totalWords == 2)
        #expect(beforeDeletion.dictationWords.contains { $0.word == "vocabulary" })

        try store.deleteDictation(id: id)

        let snapshot = try store.insightsSnapshot(range: .allTime, now: now)
        #expect(snapshot.lifetime.totalWords == 0)
        #expect(snapshot.activeDaysInRange == 0)
        #expect(snapshot.dictationWords.isEmpty)
    }

    @Test("incremental cache adds newly completed records without rebuilding prior contributions")
    func incrementalAddition() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertDictation(text: "alpha alpha", durationSeconds: 10, startedAt: now.addingTimeInterval(-10), endedAt: now)
        let first = try store.insightsSnapshot(range: .allTime, now: now)
        #expect(first.lifetime.totalWords == 2)

        let meetingID = try store.createLiveMeeting(title: "Notes", calendarEventID: nil, startTime: now)
        _ = try store.insightsSnapshot(range: .allTime, now: now)
        try store.updateMeetingManualNotes(id: meetingID, manualNotes: "bravo bravo bravo")
        try store.updateMeetingStatus(id: meetingID, status: .noteOnly)

        let updated = try store.insightsSnapshot(range: .allTime, now: now)
        #expect(updated.lifetime.totalWords == 5)
        #expect(updated.lifetime.meetings == 1)
        #expect(updated.meetingWords.first == InsightsWordFrequency(word: "bravo", count: 3))
    }

    @Test("lossless contribution codec round trips sorted token counts")
    func contributionCodecRoundTrip() {
        let pairs = (1...2_000).map {
            InsightsContributionCodec.Pair(tokenID: Int64($0 * 3), count: ($0 % 17) + 1)
        }
        let encoded = InsightsContributionCodec.encode(pairs)
        let decoded = InsightsContributionCodec.decode(encoded)

        #expect(decoded == pairs)
        #expect(encoded.count < pairs.count * MemoryLayout<InsightsContributionCodec.Pair>.stride)
    }

    @Test("contribution codec rejects oversized and malformed frames without allocating")
    func contributionCodecRejectsInvalidFrames() {
        let oversized = Data([1]) + encodedVarint(UInt64(InsightsContributionCodec.maximumDecodedBytes + 1))
        let exceedsInt = Data([1]) + encodedVarint(UInt64(Int.max) + 1) + Data([0x01])
        let truncatedRaw = Data([0]) + encodedVarint(8) + Data([0x01, 0x01])
        let unknownMarker = Data([2, 0])

        #expect(InsightsContributionCodec.decode(oversized).isEmpty)
        #expect(InsightsContributionCodec.decode(exceedsInt).isEmpty)
        #expect(InsightsContributionCodec.decode(truncatedRaw).isEmpty)
        #expect(InsightsContributionCodec.decode(unknownMarker).isEmpty)
    }

    @Test("initial cache construction crosses bounded reconciliation batches")
    func initialCacheConstructionIsBatched() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        for index in 0..<130 {
            let end = now.addingTimeInterval(Double(-index))
            try store.insertDictation(
                text: "batchword batchword",
                durationSeconds: 1,
                startedAt: end.addingTimeInterval(-1),
                endedAt: end
            )
        }

        let snapshot = try store.insightsSnapshot(range: .allTime, now: now)
        let footprint = try cacheFootprint(store)

        #expect(snapshot.lifetime.dictationWords == 260)
        #expect(snapshot.dictationWords.first == InsightsWordFrequency(word: "batchword", count: 260))
        #expect(footprint.records == 130)
    }

    @Test("changing calendar timezone rebuilds the cache without changing lifetime totals")
    func timezoneCacheSignatureRebuild() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertDictation(
            text: "timezone boundary",
            durationSeconds: 5,
            startedAt: now.addingTimeInterval(-5),
            endedAt: now
        )
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        var losAngeles = Calendar(identifier: .gregorian)
        losAngeles.timeZone = TimeZone(identifier: "America/Los_Angeles")!

        let first = try store.insightsSnapshot(range: .allTime, now: now, calendar: utc)
        let rebuilt = try store.insightsSnapshot(range: .allTime, now: now, calendar: losAngeles)

        #expect(first.lifetime == rebuilt.lifetime)
        #expect(try cacheFootprint(store).records == 1)
    }

    private func analysed(_ store: DictationStore) -> Int {
        PerformanceCounters.value(.insightsAnalysis, scope: store.resolvedDatabaseURL.path)
    }

    private func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    /// Fifty meetings of one hour before `now`, all with the same three words.
    private func addMeetings(to store: DictationStore, now: Date) throws -> [Int64] {
        try (0..<50).map { index in
            try store.insertMeeting(
                title: "Meeting \(index)", calendarEventID: nil, startTime: now.addingTimeInterval(-3_600), endTime: now,
                rawTranscript: "aurora planning budget", formattedNotes: "", micAudioPath: nil, systemAudioPath: nil)
        }
    }

    @Test("saved figures answer before the first change is analysed, and a new title needs no analysis")
    func savedFiguresAnswerFirst() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let calendar = utcCalendar()
        let ids = try addMeetings(to: store, now: now)
        #expect(try store.savedInsightsSnapshot(range: .allTime, now: now, calendar: calendar) == nil)

        let first = try store.insightsSnapshot(range: .allTime, now: now, calendar: calendar)
        #expect(analysed(store) == 50)
        #expect(try store.savedInsightsSnapshot(range: .allTime, now: now, calendar: calendar)?.isCurrent == true)

        for id in ids { try store.updateMeetingTitle(id: id, title: "Renamed") }
        let saved = try #require(try store.savedInsightsSnapshot(range: .allTime, now: now, calendar: calendar))
        #expect(!saved.isCurrent)
        #expect(saved.snapshot == first)
        #expect(try store.insightsSnapshot(range: .allTime, now: now, calendar: calendar) == first)
        #expect(analysed(store) == 50)
        #expect(try store.savedInsightsSnapshot(range: .allTime, now: now, calendar: calendar)?.isCurrent == true)
    }

    @Test("a changed transcript is analysed again and replaces its old words")
    func changedTextIsAnalysedAgain() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let calendar = utcCalendar()
        let ids = try addMeetings(to: store, now: now)
        _ = try store.insightsSnapshot(range: .allTime, now: now, calendar: calendar)

        try store.updateMeetingTranscript(id: ids[0], rawTranscript: "glacier glacier")
        let changed = try store.insightsSnapshot(range: .allTime, now: now, calendar: calendar)
        #expect(analysed(store) == 51)
        #expect(changed.meetingWords.first { $0.word == "aurora" }?.count == 49)
        #expect(changed.meetingWords.first { $0.word == "glacier" }?.count == 2)
    }

    @Test("another time zone counts every record under its new day without an analysis")
    func timeZoneChangeKeepsTheAnalysis() throws {
        let store = try makeStore()
        // 2026-07-15T00:00:00Z, still the evening of the 14th in Los Angeles.
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        var losAngeles = utcCalendar()
        losAngeles.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        _ = try addMeetings(to: store, now: now)
        try store.insertDictation(text: "fjord fjord", durationSeconds: 5, startedAt: now, endedAt: now.addingTimeInterval(5))
        _ = try store.insightsSnapshot(range: .allTime, now: now, calendar: utcCalendar())
        #expect(analysed(store) == 51)

        #expect(try store.savedInsightsSnapshot(range: .allTime, now: now, calendar: losAngeles)?.isCurrent == false)
        let moved = try store.insightsSnapshot(range: .allTime, now: now, calendar: losAngeles)
        #expect(analysed(store) == 51)

        let fresh = try makeStore()
        _ = try addMeetings(to: fresh, now: now)
        try fresh.insertDictation(text: "fjord fjord", durationSeconds: 5, startedAt: now, endedAt: now.addingTimeInterval(5))
        #expect(try fresh.insightsSnapshot(range: .allTime, now: now, calendar: losAngeles) == moved)
    }

    /// Leaves the cache as the version without text hashes wrote it, then upgrades it.
    private func returnToEarlierCache(_ store: DictationStore) throws {
        try executeWBCTestSQL(store, """
        ALTER TABLE insights_record_cache DROP COLUMN source_text_hash;
        DELETE FROM insights_cache_meta WHERE key = 'complete';
        """)
        try store.migrateIfNeeded()
    }

    @Test("figures of an earlier version show at once and get their text marks without an analysis")
    func earlierCacheIsTakenOver() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let calendar = utcCalendar()
        let ids = try addMeetings(to: store, now: now)
        let first = try store.insightsSnapshot(range: .allTime, now: now, calendar: calendar)
        try returnToEarlierCache(store)
        #expect(try store.savedInsightsSnapshot(range: .allTime, now: now, calendar: calendar)?.snapshot == first)
        _ = try store.insightsSnapshot(range: .allTime, now: now, calendar: calendar)
        for id in ids { try store.updateMeetingTitle(id: id, title: "Renamed") }
        #expect(try store.insightsSnapshot(range: .allTime, now: now, calendar: calendar) == first)
        #expect(analysed(store) == 50)
    }

    @Test("the page gets saved figures first, then the right ones with the same moment")
    func loaderAnswersTwiceAfterAChange() async throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let calendar = utcCalendar()
        let loader = InsightsSnapshotLoader(databaseURL: store.resolvedDatabaseURL)
        func answers() async throws -> [InsightsFigures] {
            var result: [InsightsFigures] = []
            for try await figures in loader.figures(range: .allTime, now: now, calendar: calendar) { result.append(figures) }
            return result
        }
        let ids = try addMeetings(to: store, now: now)
        // The very first run has nothing to show ahead of the analysis.
        let first = try await answers()
        #expect(first.map(\.isUpdating) == [false])
        #expect(try await answers() == first)

        try store.updateMeetingTranscript(id: ids[0], rawTranscript: "glacier glacier")
        let changed = try await answers()
        #expect(changed.map(\.isUpdating) == [true, false])
        #expect(changed.first?.snapshot == first.first?.snapshot)
        #expect(changed.last?.snapshot.meetingWords.contains { $0.word == "glacier" } == true)
        #expect(Set(changed.map(\.snapshot.generatedAt)) == [now])
    }

    @Test("one visit to the page is enough to take over the figures of an earlier version")
    func loaderTakesOverEarlierCache() async throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let calendar = utcCalendar()
        let loader = InsightsSnapshotLoader(databaseURL: store.resolvedDatabaseURL)
        func answers() async throws -> [InsightsFigures] {
            var result: [InsightsFigures] = []
            for try await figures in loader.figures(range: .allTime, now: now, calendar: calendar) { result.append(figures) }
            return result
        }
        let ids = try addMeetings(to: store, now: now)
        let first = try store.insightsSnapshot(range: .allTime, now: now, calendar: calendar)
        try returnToEarlierCache(store)

        // Current figures are the only answer, so nothing but the loader itself can add the marks.
        #expect(try await answers() == [InsightsFigures(snapshot: first, isUpdating: false)])
        for id in ids { try store.updateMeetingTitle(id: id, title: "Renamed") }
        let renamed = try await answers()
        #expect(renamed.map(\.isUpdating) == [true, false])
        #expect(renamed.last?.snapshot == first)
        #expect(analysed(store) == 50)
    }

    @Test("unchanged snapshots reuse the same record cache")
    func unchangedSnapshotReusesCache() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertDictation(text: "cache efficiency efficiency", durationSeconds: 15, startedAt: now.addingTimeInterval(-15), endedAt: now)
        let first = try store.insightsSnapshot(range: .allTime, now: now)
        let before = try cacheFootprint(store)
        let second = try store.insightsSnapshot(range: .allTime, now: now)
        let after = try cacheFootprint(store)

        #expect(second == first)
        #expect(after.records == before.records)
        #expect(after.blobBytes == before.blobBytes)
    }

    @MainActor
    @Test("a failed first read offers Try again and keeps Refresh in the overview row")
    func errorStateKeepsRefresh() async throws {
        struct Failure: Error {}
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in throw Failure() },
                                loadCuriosity: { _, _ in nil }, onBack: {})
        let probe = RenderedViewProbe(view, width: 1000, height: 700)
        defer { probe.close() }
        await probe.settle()
        #expect(probe.node(containing: "Couldn't load your activity") != nil)
        #expect(probe.node(containing: "Try again") != nil)
        #expect(probe.node(label: "Refresh local insights") != nil)
    }

    @Test("a date from another year names its year")
    func otherYearsAreNamed() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let january = Date(timeIntervalSince1970: 1_768_003_200)
        let december = Date(timeIntervalSince1970: 1_765_324_800)
        #expect(TranscriberDateFormatting.date(december, seenFrom: january, calendar: calendar) == "10 Dec 2025")
        #expect(TranscriberDateFormatting.date(january, seenFrom: january, calendar: calendar) == "10 Jan")
        #expect(InsightsPageLogic.dateRangeLabel(range: .ninetyDays, now: january, activity: [], calendar: calendar)
            .hasPrefix("13 Oct 2025 – "))
    }

    @MainActor
    @Test("a refresh that fails keeps the figures and offers Try again")
    func failedRefreshKeepsFigures() async {
        struct Failure: Error {}
        let snapshot = Self.pageSnapshot()
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot }, loadFigures: { _ in
            AsyncThrowingStream { answers in
                answers.yield(InsightsFigures(snapshot: snapshot, isUpdating: true))
                answers.finish(throwing: Failure())
            }
        }, loadCuriosity: { _, _ in nil }, onBack: {})
        let probe = RenderedViewProbe(view, width: 1000, height: 900)
        defer { probe.close() }
        await probe.settle()
        #expect(probe.node(containing: "Couldn't refresh") != nil)
        #expect(probe.node(containing: "Try again") != nil)
        #expect(probe.node(containing: "Dictations by app") != nil)
    }

    /// Invented figures for a drawn page: eight apps, eight meeting types and three models.
    private static func pageSnapshot(cotypist: InsightsCotypistTotals? = nil, models: [InsightsUsage]? = nil,
                                     apps usedApps: [InsightsUsage]? = nil) -> InsightsSnapshot {
        let now = Date(timeIntervalSince1970: 1_797_681_600)
        let totals = InsightsTotals(dictationWords: 900, dictationSessions: 36, meetingWords: 500, meetings: 36, averageWPM: 120)
        let apps = (1...8).map { InsightsUsage(id: "name:app \($0)", name: "App \($0)", sessions: 9 - $0, words: 100 * (9 - $0)) }
        let types = (1...8).map { InsightsUsage(id: "type:\($0)", name: "Type \($0)", sessions: 9 - $0, words: 50) }
        let usedModels = models ?? [
            InsightsUsage(id: "whisper:small", name: "Small model", sessions: 20, words: 500, backend: "whisper"),
            InsightsUsage(id: "whisper:large", name: "Large model", sessions: 10, words: 300, backend: "whisper"),
            InsightsUsage(id: "unknown", name: "Not recorded", sessions: 6, words: 100),
        ]
        return InsightsSnapshot(
            range: .thirtyDays, generatedAt: now, lifetime: totals, selected: totals,
            dailyActivity: [InsightsDailyActivity(date: now, words: 900, meetings: 3, meetingWords: 500)],
            currentStreakDays: 1, longestStreakDays: 2, activeDaysInRange: 1, dictationWords: [], meetingWords: [],
            modelUsage: usedModels, appUsage: usedApps ?? apps, meetingTypeUsage: types, cotypist: cotypist)
    }

    @MainActor
    private static func drawnPage(_ snapshot: InsightsSnapshot, pasteboard: NSPasteboard? = nil) async -> RenderedViewProbe<InsightsView> {
        // Never the general pasteboard, which belongs to the person at the Mac.
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot },
                                loadCuriosity: { _, _ in nil }, onBack: {},
                                pasteboard: pasteboard ?? NSPasteboard.withUniqueName())
        // Wide and tall, so every card is drawn side by side and inside the window.
        let probe = RenderedViewProbe(view, width: 1200, height: 2400)
        await probe.settle(16)
        return probe
    }

    @Test("an open breakdown lists every row and ends on the one that folds it again")
    func openBreakdownListsEveryRow() {
        let snapshot = Self.pageSnapshot()
        #expect(InsightsPageLogic.appRows(snapshot).map(\.name) == ["App 1", "App 2", "App 3", "App 4", "Other apps"])
        let open = InsightsPageLogic.appRows(snapshot, isOpen: true)
        #expect(open.map(\.name) == (1...8).map { "App \($0)" } + ["Show fewer"])
        #expect(open.dropLast().map(\.words) == (1...8).map { 100 * (9 - $0) })
        #expect(InsightsPageLogic.meetingTypeRows(snapshot, isOpen: true).count == 9)
    }

    @MainActor
    @Test("the drawn Other apps row opens all eight apps in place")
    func otherAppsOpens() async throws {
        let probe = await Self.drawnPage(Self.pageSnapshot())
        defer { probe.close() }
        #expect(probe.node(containing: "App 8") == nil)
        let fold = try #require(probe.node(label: "Other apps"))
        #expect(fold.press())
        await probe.settle()
        for index in 1...8 { #expect(probe.node(containing: "App \(index)") != nil, "App \(index)") }
        #expect(probe.node(label: "Show fewer") != nil)
    }

    // Fails when the fold row stops answering Return, which needs a handler of its own. Space is
    // what macOS itself presses a focused button with.
    @MainActor
    @Test("Return opens the folded apps and closes them again")
    func foldRowAnswersReturn() async throws {
        let page = InsightsKeyPage(Self.pageSnapshot())
        defer { page.close() }
        await page.settle()
        #expect(!page.hasRow("App 8"))
        try await page.press("\r", keyCode: 36, on: "Other apps")
        #expect(page.hasRow("App 8"))
        try await page.press("\r", keyCode: 36, on: "Show fewer")
        #expect(!page.hasRow("App 8"))
        #expect(page.node("Other apps") != nil)
    }

    @MainActor
    @Test("the legend names the folded types once, and the button under it only opens them")
    func otherTypesOpen() async throws {
        let snapshot = Self.pageSnapshot()
        let toggle = try #require(InsightsPageLogic.meetingTypeToggle(InsightsPageLogic.meetingTypeRows(snapshot)))
        #expect(toggle.name == "Show all types")
        #expect(toggle.sessions == 0)
        let open = InsightsPageLogic.meetingTypeRows(snapshot, isOpen: true)
        #expect(InsightsPageLogic.meetingTypeToggle(open)?.name == "Show fewer")

        let probe = await Self.drawnPage(snapshot)
        defer { probe.close() }
        #expect(probe.node(label: "Other types") == nil)
        #expect(probe.node(containing: "Type 8") == nil)
        let button = try #require(probe.node(label: "Show all types"))
        #expect(button.press())
        await probe.settle()
        #expect(probe.node(containing: "Type 8") != nil)
        #expect(probe.node(label: "Show fewer") != nil)
    }

    @Test("models rank by sessions, leave out the unrecorded ones and keep their route")
    func modelRanking() {
        let snapshot = Self.pageSnapshot()
        let rows = InsightsPageLogic.modelRows(snapshot)
        #expect(rows.map(\.name) == ["Small model", "Large model"])
        #expect(rows.map(\.percentage) == ["67%", "33%"])
        #expect(rows.first?.route == "OpenAI · On-device · whisper")
        #expect(InsightsPageLogic.unrecordedModelNote(snapshot)
            == "Model not recorded for 6 earlier or synced sessions. New dictations on this Mac will appear here by model.")
        let endpoint = "wss://api.example.com/v1/realtime"
        let hosted = InsightsUsage(id: "openai-realtime:gpt-live-transcribe:" + endpoint, name: "Hosted", sessions: 1,
                                   words: 1, backend: "openai-realtime", endpoint: endpoint)
        #expect(InsightsPageLogic.modelRoute(hosted) == "OpenAI · api.example.com")
    }

    @Test("every model names the company that made it, and an unknown id names none")
    func modelRoutesNameTheMaker() {
        func route(_ backend: String, _ model: String, endpoint: String? = nil) -> String? {
            let id = [backend, model, endpoint].compactMap { $0 }.joined(separator: ":")
            return InsightsPageLogic.modelRoute(InsightsUsage(id: id, name: model, sessions: 1, words: 1,
                                                              backend: backend, endpoint: endpoint))
        }
        #expect(route("whisper", "small.en") == "OpenAI · On-device · whisper")
        #expect(route("fluidaudio", ModelSourceTable.parakeetV3) == "NVIDIA · On-device · fluidaudio")
        #expect(route("openai-realtime", "house-model", endpoint: "wss://api.example.com/v1/realtime")
            == "api.example.com")
        #expect(route("custom", "house-model") == "On-device · custom")
    }

    @Test("the model column holds its longest line whole, and leaves a narrow card its meter")
    func modelColumnHoldsItsLines() {
        let endpoint = "wss://api.example.com/v1/realtime"
        let usage = [
            InsightsUsage(id: "whisper:small", name: "Whisper", sessions: 4, words: 8_400, backend: "whisper"),
            InsightsUsage(id: "parakeet-unified:" + ModelSourceTable.parakeetUnified, name: "Parakeet",
                          sessions: 3, words: 128_400, backend: "parakeet-unified"),
            InsightsUsage(id: "openai-realtime:gpt-live-transcribe:" + endpoint, name: "Realtime", sessions: 2,
                          words: 8_400, backend: "openai-realtime", endpoint: endpoint),
        ]
        let rows = InsightsPageLogic.modelRows(Self.pageSnapshot(models: usage))
        let font = TranscriberTheme.nativeFont(size: InsightsPageMetrics.modelLineSize, weight: .medium)
        let wide = InsightsPageLogic.modelColumnWidth(rows, cardContent: 1_000)
        for row in rows {
            let line = InsightsPageLogic.rankedSubtitle(row)
            let width = (line as NSString).size(withAttributes: [.font: font]).width
            #expect(width <= wide, "\(line) is \(width)")
        }
        let least = InsightsPageMetrics.modelLabelWidth
        #expect(InsightsPageLogic.modelColumnWidth(rows, cardContent: least + InsightsPageMetrics.modelRowReserve) == least)
        #expect(InsightsPageLogic.modelColumnWidth(rows, cardContent: nil) == least)
        #expect(InsightsPageLogic.isModelTight(pageWidth: InsightsPageMetrics.modelTightBreakpoint - 1))
        #expect(!InsightsPageLogic.isModelTight(pageWidth: InsightsPageMetrics.modelTightBreakpoint))
        #expect(!InsightsPageLogic.isModelTight(pageWidth: nil))
    }

    @Test("the activity words name what one bar holds: a day, a week or a month")
    func activityWordsFollowTheBars() {
        // Fails when weekly bars are still read as the words of one day.
        func words(_ range: InsightsRange, _ metric: InsightsMetric) -> String {
            metric.subtitle(per: InsightsPageLogic.chartAggregation(for: range))
        }
        #expect(words(.thirtyDays, .words) == "Words dictated per day")
        #expect(words(.twelveMonths, .words) == "Words dictated per week")
        #expect(words(.allTime, .words) == "Words dictated per month")
        #expect(words(.twelveMonths, .meetings) == "Meetings recorded per week")
    }

    @Test("the app name column follows its longest name, stops at its most and never drops under the label width")
    func appColumnFollowsItsNames() {
        func rows(_ name: String) -> [InsightsBreakdownRow] {
            InsightsPageLogic.appRows(Self.pageSnapshot(apps: [InsightsUsage(id: "name:a", name: name, sessions: 4,
                                                                             words: 10)]))
        }
        let least = InsightsPageMetrics.rowLabelWidth
        let medium = InsightsPageLogic.appColumnWidth(rows("Invented Notepad"), cardContent: 1_000)
        #expect(medium > least && medium <= InsightsPageMetrics.appLabelMaximum)
        #expect(InsightsPageLogic.appColumnWidth(rows(String(repeating: "Invented ", count: 12)), cardContent: 1_000)
            == InsightsPageMetrics.appLabelMaximum)
        #expect(InsightsPageLogic.appColumnWidth(rows("Notes"), cardContent: 1_000) == least)
        #expect(InsightsPageLogic.appColumnWidth(rows("Invented Notepad"),
                                                 cardContent: least + InsightsPageMetrics.modelRowReserve) == least)
        #expect(InsightsPageLogic.appColumnWidth(rows("Invented Notepad"), cardContent: nil) == least)
    }

    @MainActor
    @Test("the drawn page names the most used model, and never an unrecorded one")
    func modelsAreDrawn() async {
        let probe = await Self.drawnPage(Self.pageSnapshot())
        defer { probe.close() }
        #expect(probe.node(containing: "Dictations by model") != nil)
        #expect(probe.node(containing: "Small model") != nil)
        #expect(!probe.strings.contains { $0.hasPrefix("Not recorded") })
    }

    @MainActor
    @Test("accepted typing suggestions show their figures, and a library without any shows none")
    func typingSuggestionFigures() async {
        let totals = InsightsCotypistTotals(wordsAccepted: 4200, suggestionsAccepted: 610, acceptanceRate: 0.4, rateDays: 14)
        #expect(InsightsPageLogic.typingItems(totals, range: .thirtyDays).map(\.caption)
            == ["Words written for you", "Suggestions accepted", "Taken, last 14 days"])
        #expect(InsightsPageLogic.typingItems(totals, range: .sevenDays).last?.caption == "Of suggestions shown")
        let unrated = InsightsCotypistTotals(wordsAccepted: 1, suggestionsAccepted: 1, acceptanceRate: nil, rateDays: 14)
        #expect(InsightsPageLogic.typingItems(unrated, range: .thirtyDays).count == 2)

        let drawn = await Self.drawnPage(Self.pageSnapshot(cotypist: totals))
        #expect(drawn.node(containing: "Words written for you") != nil)
        drawn.close()
        let without = await Self.drawnPage(Self.pageSnapshot())
        defer { without.close() }
        #expect(without.node(containing: "Words written for you") == nil)
    }

    @Test("a chart peak is called a day, a week or a month after what its bar holds")
    func busiestPeriodFollowsAggregation() throws {
        let calendar = utcCalendar()
        func day(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: year, month: month, day: day)))
        }
        let now = try day(2026, 12, 19)
        func footer(_ date: Date, _ aggregation: TranscriberBarChartAggregation) -> (label: String, value: String) {
            InsightsPageLogic.busiestFooter(points: [TranscriberBarChartPoint(id: "bar-0", date: date, value: 7)],
                                            firstDictation: nil, now: now, calendar: calendar,
                                            aggregation: aggregation)
        }

        let daily = footer(try day(2026, 12, 9), .daily)
        #expect(daily.label == "Busiest day")
        #expect(daily.value == "9 Dec · 7 words")
        let weekly = footer(try day(2026, 2, 9), .weekly)
        #expect(weekly.label == "Busiest week")
        #expect(weekly.value == "9 Feb – 15 Feb · 7 words")
        // A week across the new year names the year that is not this one.
        #expect(footer(try day(2025, 12, 29), .weekly).value == "29 Dec 2025 – 4 Jan · 7 words")
        let monthly = footer(try day(2026, 2, 1), .monthly)
        #expect(monthly.label == "Busiest month")
        #expect(monthly.value == "Feb · 7 words")
        #expect(footer(try day(2025, 2, 1), .monthly).value == "Feb 2025 · 7 words")
    }

    @MainActor
    @Test("a stacked typing suggestions card sets its figures in two columns")
    func stackedTypingFiguresTakeColumns() async throws {
        let totals = InsightsCotypistTotals(wordsAccepted: 4200, suggestionsAccepted: 610, acceptanceRate: 0.4, rateDays: 14)
        let snapshot = Self.pageSnapshot(cotypist: totals)
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot },
                                loadCuriosity: { _, _ in nil }, onBack: {},
                                pasteboard: NSPasteboard.withUniqueName())
        let probe = RenderedViewProbe(view, width: 700 * TranscriberTheme.zoom.factor,
                                      height: 3200 * TranscriberTheme.zoom.factor)
        defer { probe.close() }
        await probe.settle(16)

        let words = try #require(probe.node(containing: "Words written for you")).frame
        let accepted = try #require(probe.node(containing: "Suggestions accepted")).frame
        let rate = try #require(probe.node(containing: "Taken, last 14 days")).frame
        #expect(accepted.minX > words.maxX, "\(accepted) is not beside \(words)")
        #expect(abs(accepted.midY - words.midY) <= 1, "\(accepted) is not level with \(words)")
        #expect(abs(rate.minX - words.minX) <= 1, "\(rate) leaves the first column of \(words)")
        #expect(abs(rate.midY - words.midY) > words.height / 2, "\(rate) is not on its own row")
    }

    @MainActor
    @Test("a pointer on an achievement tile draws its plate")
    func hoveredAchievementTileDrawsAPlate() throws {
        let badges = AchievementTrack.allCases.map { Achievement(track: $0, count: 0, unlockedTiers: 0, unlocked: nil) }
        func pixels(_ state: TranscriberPictureState?) throws -> Data {
            let gallery = AchievementGallery(badges: badges, restingTile: state.map { (track: AchievementTrack.words, state: $0) },
                                             onSelect: { _ in })
                .frame(width: 900 * TranscriberTheme.zoom.factor)
            let renderer = ImageRenderer(content: gallery)
            let image = try #require(renderer.cgImage)
            return try #require(NSBitmapImageRep(cgImage: image).tiffRepresentation)
        }

        let resting = try pixels(nil)
        #expect(try pixels(nil) == resting, "two renders of one gallery differ, so the comparison proves nothing")
        #expect(try pixels(.hover) != resting)
    }

    @MainActor
    @Test("Copy image puts the period's picture on the pasteboard, from the button and the action panel")
    func copyImage() async throws {
        let snapshot = Self.pageSnapshot()
        let sections = InsightsPageLogic.actionSections(
            range: .thirtyDays, metric: .words, snapshot: snapshot,
            firstDictation: nil, refresh: {}, save: {}, copy: {}, ask: {}, openDictations: {},
            setRange: { _ in }, setMetric: { _ in })
        let action = try #require(sections.flatMap(\.actions).first { $0.id == "copy-image" })
        #expect(action.isEnabled)
        #expect(action.shortcut == InsightsShortcuts.copyImage)

        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let probe = await Self.drawnPage(snapshot, pasteboard: pasteboard)
        defer { probe.close() }
        let button = try #require(probe.node(label: "Copy image"))
        #expect(button.press())
        await probe.settle()
        #expect(pasteboard.canReadObject(forClasses: [NSImage.self], options: nil))
    }

    @MainActor
    @Test("saved figures show at once with Updating figures until the newer ones arrive")
    func savedFiguresShowFirst() async {
        let snapshot = Self.pageSnapshot()
        let (stream, answers) = AsyncThrowingStream.makeStream(of: InsightsFigures.self)
        let view = InsightsView(initialSection: .words, loadSnapshot: { _ in throw CancellationError() },
                                loadFigures: { _ in stream }, loadCuriosity: { _, _ in nil }, onBack: {})
        let probe = RenderedViewProbe(view, width: 1200, height: 900)
        defer { probe.close() }
        answers.yield(InsightsFigures(snapshot: snapshot, isUpdating: true))
        await probe.settle()
        #expect(probe.node(containing: "Dictations by app") != nil)
        // The page name and glyph stay while the newer figures are on their way.
        #expect(probe.nodes.contains { ($0.label ?? "").hasPrefix("Insights") })
        #expect(probe.strings.contains { $0.contains("Updating figures") })
        #expect(probe.node(label: "Refreshing local insights") != nil)
        answers.yield(InsightsFigures(snapshot: snapshot, isUpdating: false))
        answers.finish()
        await probe.settle()
        #expect(!probe.strings.contains { $0.contains("Updating figures") })
        #expect(probe.node(label: "Refresh local insights") != nil)
    }

    @Test("Insights keeps the shared gutter and its column at every width and zoom")
    func insightsKeepsTheGrid() {
        let findings = PageGridSweep.findings(page: "Insights", breakpoints: [TranscriberPageGrid.twoColumnBreakpoint]) { window, factor in
            let column = InsightsPageLogic.column(detailWidth: window, factor: factor)
            return PageGridSweep.Layout(gutter: column.gutter, list: column.content, others: [])
        }
        #expect(findings.isEmpty, "\(findings.prefix(3))")
    }

    @MainActor
    @Test("share card renders as a fixed-size PNG")
    func shareCardRendering() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertDictation(
            text: "shareable local activity", durationSeconds: 12,
            startedAt: now.addingTimeInterval(-12), endedAt: now
        )
        let snapshot = try store.insightsSnapshot(range: .twelveMonths, now: now)

        let image = try #require(InsightsShareRenderer.render(snapshot: snapshot, rangeLabel: "12 months"))
        let png = try #require(InsightsShareRenderer.pngData(for: image))
        let template = try #require(InsightsShareRenderer.renderTemplate())
        let templatePNG = try #require(InsightsShareRenderer.pngData(for: template))

        #expect(image.size == InsightsShareRenderer.size)
        #expect(Array(png.prefix(8)) == [137, 80, 78, 71, 13, 10, 26, 10])
        #expect(template.size == InsightsShareRenderer.size)
        #expect(Array(templatePNG.prefix(8)) == [137, 80, 78, 71, 13, 10, 26, 10])
    }

    @Test("share image write failures return inline feedback")
    func shareImageWriteFailure() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("transcriber-share-write-failure-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let result = InsightsShareFileWriter.write(Data([0x89, 0x50, 0x4E, 0x47]), to: directory)

        guard case .failed(let message) = result else {
            Issue.record("Writing image data to a directory should fail")
            return
        }
        #expect(!message.isEmpty)
    }

    @Test("calendar range remains day-correct across daylight saving changes")
    func daylightSavingRange() throws {
        let store = try makeStore()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 3, day: 20, hour: 12))!

        let snapshot = try store.insightsSnapshot(range: .thirtyDays, now: now, calendar: calendar)
        #expect(snapshot.dailyActivity.count == 30)
        #expect(calendar.isDate(snapshot.dailyActivity.first!.date, inSameDayAs: calendar.date(byAdding: .day, value: -29, to: now)!))
        #expect(calendar.isDate(snapshot.dailyActivity.last!.date, inSameDayAs: now))
    }

    @Test("word analysis removes stop words and ranks ties alphabetically")
    func wordAnalysis() {
        let words = InsightsWordAnalyzer.frequencies(
            in: "The aurora aurora and fjord fjord beacon",
            limit: 10
        )
        #expect(!words.contains { $0.word == "the" || $0.word == "and" })
        #expect(words.map(\.word).prefix(2) == ["aurora", "fjord"])
        #expect(words.first?.count == 2)
    }

    @Test("word analysis removes Dutch function words")
    func dutchFunctionWordsAreLeftOutOfFrequencies() {
        let words = InsightsWordAnalyzer.frequencies(
            in: "De planning en de begroting van het team zijn klaar voor een nieuwe planning en een nieuwe begroting",
            limit: 10
        )
        let functionWords: Set<String> = ["de", "het", "een", "en", "van", "voor", "zijn"]
        #expect(!words.contains { functionWords.contains($0.word) })
        #expect(words.contains { $0.word == "planning" && $0.count == 2 })
        #expect(words.contains { $0.word == "begroting" && $0.count == 2 })
    }

    @Test("word analysis accepts Unicode and rejects numeric noise")
    func unicodeWordAnalysis() {
        let words = InsightsWordAnalyzer.frequencies(in: "नमस्ते नमस्ते 1234 x café café", limit: 10)
        #expect(words.contains { $0.word == "नमस्ते" && $0.count == 2 })
        #expect(words.contains { $0.word == "café" && $0.count == 2 })
        #expect(!words.contains { $0.word == "1234" || $0.word == "x" })
    }

    @Test("meeting word analysis removes diarization labels and transcript annotations")
    func meetingLabelsAreRemoved() {
        let transcript = """
        [00:01:04] Speaker 1: Roadmap roadmap planning
        [00:01:08] You: Product launch
        [00:01:12] Others: [MUSIC PLAYING] Product review
        """
        let words = InsightsWordAnalyzer.meetingFrequencies(in: transcript, limit: 20)

        #expect(!words.contains { ["speaker", "you", "others", "music", "playing"].contains($0.word) })
        #expect(words.first?.word == "product")
        #expect(words.first?.count == 2)
        #expect(words.contains { $0.word == "roadmap" && $0.count == 2 })
    }

    @Test("word analysis is deterministically capped for large input")
    func largeInputIsCapped() {
        let text = (0..<200).map { "term" + String(repeating: "a", count: $0 + 2) }.joined(separator: " ")
        let words = InsightsWordAnalyzer.frequencies(in: text, limit: 48)
        #expect(words.count == 48)
        #expect(words == words.sorted { $0.count == $1.count ? $0.word < $1.word : $0.count > $1.count })
    }

    @Test("insights entry section scroll happens only after the first successful load")
    func initialSectionScrollIsOneShot() {
        var gate = InsightsInitialScrollGate()
        let beforeSnapshot = gate.consume(hasSnapshot: false)
        let firstSnapshot = gate.consume(hasSnapshot: true)
        let refreshedSnapshot = gate.consume(hasSnapshot: true)

        #expect(!beforeSnapshot)
        #expect(firstSnapshot)
        #expect(!refreshedSnapshot)
    }

    @Test("app breakdown folds rows past four into Other apps with rounded percentages")
    func breakdownFoldsOtherApps() {
        let usage = [
            InsightsUsage(id: "bundle:notes", name: "Notes", sessions: 74, words: 10738),
            InsightsUsage(id: "bundle:mail", name: "Mail", sessions: 46, words: 5000),
            InsightsUsage(id: "bundle:slack", name: "Slack", sessions: 32, words: 3000),
            InsightsUsage(id: "bundle:safari", name: "Safari", sessions: 21, words: 2000),
            InsightsUsage(id: "bundle:calendar", name: "Calendar", sessions: 7, words: 700),
            InsightsUsage(id: "bundle:messages", name: "Messages", sessions: 4, words: 400),
        ]
        let rows = InsightsPageLogic.breakdown(usage: usage, total: 184, foldLabel: "Other apps")
        #expect(rows.count == 5)
        #expect(rows.map(\.name) == ["Notes", "Mail", "Slack", "Safari", "Other apps"])
        #expect(rows.map(\.percentage) == ["40%", "25%", "17%", "11%", "6%"])
        #expect(rows.last?.sessions == 11)
        #expect(rows.last?.isFolded == true)
        #expect(rows.first?.fraction ?? 0 == 74.0 / 184.0)
    }

    @Test("activity heatmap weeks stay Monday to Sunday in seven padded columns")
    func activityHeatmapWeeksStayPadded() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 1
        let start = calendar.date(from: DateComponents(year: 2026, month: 6, day: 20))!
        let days = (0..<45).map { offset in
            TranscriberCalendarHeatmapDay(date: calendar.date(byAdding: .day, value: offset, to: start)!, value: offset % 3)
        }
        let weeks = TranscriberCalendarHeatmapLogic.weeks(from: days, calendar: calendar)
        #expect(!weeks.isEmpty)
        #expect(weeks.allSatisfy { $0.count == 7 })
        #expect(weeks.reduce(0) { $0 + $1.compactMap { $0 }.count } == days.count)
        for week in weeks {
            for column in 0..<7 {
                if let day = week[column] {
                    #expect(TranscriberDateFormatting.columnIndex(for: day.date, calendar: calendar) == column)
                }
            }
        }
    }

    @Test("activity heatmap keeps Monday through Sunday columns regardless of locale first weekday")
    func activityHeatmapUsesMondayFirstColumns() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 1
        let sunday = calendar.date(from: DateComponents(year: 2026, month: 6, day: 28))!
        let monday = calendar.date(from: DateComponents(year: 2026, month: 6, day: 29))!
        #expect(TranscriberDateFormatting.columnIndex(for: monday, calendar: calendar) == 0)
        #expect(TranscriberDateFormatting.columnIndex(for: sunday, calendar: calendar) == 6)
        let days = [TranscriberCalendarHeatmapDay(date: sunday, value: 1), TranscriberCalendarHeatmapDay(date: monday, value: 2)]
        let weeks = TranscriberCalendarHeatmapLogic.weeks(from: days, calendar: calendar)
        #expect(weeks.count == 2)
        #expect(weeks[0][6]?.date == sunday)
        #expect(weeks[1][0]?.date == monday)
    }

    @Test("saved dictation sessions exclude Quill and computer use and agree with app usage")
    func savedDictationSessionsExcludeQuillAndComputerUse() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        let kept = try store.insertDictation(text: "one two three", durationSeconds: 2, targetAppName: "Notes",
                                             targetAppBundleID: "com.apple.Notes", startedAt: now, endedAt: now)
        try store.insertDictation(text: "four five", durationSeconds: 2, targetAppName: "Mail",
                                  targetAppBundleID: "com.apple.Mail", startedAt: now, endedAt: now)
        try store.insertDictation(text: "command", durationSeconds: 1, source: "quil",
                                  targetAppName: "Notes", startedAt: now, endedAt: now)
        try store.insertDictation(text: "click", durationSeconds: 1, source: "cua",
                                  targetAppName: "Notes", startedAt: now, endedAt: now)
        let removed = try store.insertDictation(text: "gone", durationSeconds: 1, targetAppName: "Notes",
                                                startedAt: now, endedAt: now)
        try store.deleteDictation(id: removed)
        let snapshot = try store.insightsSnapshot(range: .allTime, now: now)
        let appSessions = snapshot.appUsage.reduce(0) { $0 + $1.sessions }
        #expect(snapshot.selected.dictationSessions == 2)
        #expect(snapshot.lifetime.dictationSessions == 2)
        #expect(appSessions == snapshot.selected.dictationSessions)
        #expect(snapshot.appUsage.contains { $0.id == "bundle:com.apple.Notes" && $0.sessions == 1 })
        #expect(kept > 0)
    }

    @Test("meeting type usage groups applied template names and folds untyped meetings into Unclassified")
    func meetingTypeUsageGroupsUnclassified() throws {
        let store = try makeStore()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 10, day: 7))!
        for _ in 0..<2 {
            try store.insertMeeting(title: "One", calendarEventID: nil, startTime: now.addingTimeInterval(-1800),
                                    endTime: now, rawTranscript: "alpha beta", formattedNotes: "",
                                    micAudioPath: nil, systemAudioPath: nil, selectedTemplateName: "Standup")
        }
        try store.insertMeeting(title: "Two", calendarEventID: nil, startTime: now.addingTimeInterval(-1800),
                                endTime: now, rawTranscript: "gamma delta", formattedNotes: "",
                                micAudioPath: nil, systemAudioPath: nil)
        let snapshot = try store.insightsSnapshot(range: .thirtyDays, now: now, calendar: calendar)
        #expect(snapshot.selected.meetings == 3)
        #expect(snapshot.meetingTypeUsage.first?.name == "Standup")
        #expect(snapshot.meetingTypeUsage.first?.sessions == 2)
        #expect(snapshot.meetingTypeUsage.last?.name == "Unclassified")
        #expect(snapshot.meetingTypeUsage.last?.sessions == 1)
        #expect(snapshot.meetingTypeUsage.reduce(0) { $0 + $1.sessions } == snapshot.selected.meetings)
    }

    @Test("meeting duration is reported from finished meetings only")
    func meetingDurationTotals() throws {
        let store = try makeStore()
        let now = Date(timeIntervalSince1970: 1_784_092_800)
        try store.insertMeeting(title: "Finished", calendarEventID: nil, startTime: now.addingTimeInterval(-2400),
                                endTime: now, rawTranscript: "product rhythm", formattedNotes: "",
                                micAudioPath: nil, systemAudioPath: nil)
        _ = try store.createLiveMeeting(title: "Live", calendarEventID: nil, startTime: now)
        let snapshot = try store.insightsSnapshot(range: .thirtyDays, now: now)
        #expect(snapshot.selected.meetingDurationSeconds == 2400)
        #expect(snapshot.lifetime.meetingDurationSeconds == 2400)
    }

    @Test("first dictation is present only with exactly one saved non-deleted dictation lifetime")
    func firstDictationRequiresOneLifetimeDictation() throws {
        let store = try makeStore()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 12))!
        try store.insertDictation(text: "one two three four", durationSeconds: 2.5, targetAppName: "Notes",
                                  startedAt: now.addingTimeInterval(-3), endedAt: now)
        let single = try store.insightsSnapshot(range: .thirtyDays, now: now, calendar: calendar)
        let first = try #require(single.firstDictation)
        #expect(first.destinationName == "Notes")
        #expect(first.words == 4)
        #expect(calendar.isDate(first.day, inSameDayAs: now))
        #expect(single.selected.averageWPM == 96)

        try store.insertDictation(text: "older record", durationSeconds: 2, targetAppName: "Mail",
                                  startedAt: now.addingTimeInterval(-86_400 * 40), endedAt: now.addingTimeInterval(-86_400 * 40))
        let two = try store.insightsSnapshot(range: .thirtyDays, now: now, calendar: calendar)
        #expect(two.firstDictation == nil)

        let quillStore = try makeStore()
        try quillStore.insertDictation(text: "command", durationSeconds: 1, source: "quil",
                                       targetAppName: "Notes", startedAt: now, endedAt: now)
        #expect(try quillStore.insightsSnapshot(range: .thirtyDays, now: now, calendar: calendar).firstDictation == nil)
    }

    private func encodedVarint(_ value: UInt64) -> Data {
        var remaining = value
        var result = Data()
        repeat {
            var byte = UInt8(remaining & 0x7f)
            remaining >>= 7
            if remaining != 0 { byte |= 0x80 }
            result.append(byte)
        } while remaining != 0
        return result
    }

    private func cacheFootprint(_ store: DictationStore) throws -> (records: Int, blobBytes: Int) {
        var db: OpaquePointer?
        guard sqlite3_open(store.databasePath().path, &db) == SQLITE_OK else {
            throw NSError(domain: "InsightsTests", code: 1)
        }
        defer { sqlite3_close(db) }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT COUNT(*), COALESCE(SUM(length(token_blob)),0) FROM insights_record_cache", -1, &statement, nil) == SQLITE_OK else {
            throw NSError(domain: "InsightsTests", code: 2)
        }
        defer { sqlite3_finalize(statement) }
        guard sqlite3_step(statement) == SQLITE_ROW else { throw NSError(domain: "InsightsTests", code: 3) }
        return (Int(sqlite3_column_int(statement, 0)), Int(sqlite3_column_int(statement, 1)))
    }

    private func executeWBCTestSQL(_ store: DictationStore, _ sql: String) throws {
        var db: OpaquePointer?
        guard sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK else {
            throw NSError(domain: "InsightsTests", code: 10)
        }
        defer { sqlite3_close(db) }
        guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else {
            throw NSError(domain: "InsightsTests", code: 11,
                userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db))])
        }
    }

    private func wbcsMeasurementCount(_ store: DictationStore) throws -> Int {
        var db: OpaquePointer?
        guard sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK else {
            throw NSError(domain: "InsightsTests", code: 12)
        }
        defer { sqlite3_close(db) }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT COUNT(*) FROM bodhan_wbcs_measurements", -1, &statement, nil) == SQLITE_OK else {
            throw NSError(domain: "InsightsTests", code: 13)
        }
        defer { sqlite3_finalize(statement) }
        guard sqlite3_step(statement) == SQLITE_ROW else {
            throw NSError(domain: "InsightsTests", code: 14)
        }
        return Int(sqlite3_column_int(statement, 0))
    }
}

/// A window that behaves as key without ever being ordered onto the screen, so SwiftUI moves the
/// real keyboard focus.
private final class InsightsKeyWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var isKeyWindow: Bool { true }
    override var isVisible: Bool { true }
}

/// The Insights page in such a window, wide and tall enough to draw every card at once.
@MainActor
private final class InsightsKeyPage {
    private let window: InsightsKeyWindow
    private let host: NSHostingView<AnyView>

    init(_ snapshot: InsightsSnapshot) {
        _ = NSApplication.shared
        let frame = NSRect(x: 0, y: 0, width: 1200, height: 2400)
        window = InsightsKeyWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        // Never the general pasteboard, which belongs to the person at the Mac.
        let page = InsightsView(initialSection: .words, loadSnapshot: { _ in snapshot },
                                loadCuriosity: { _, _ in nil }, onBack: {},
                                pasteboard: NSPasteboard.withUniqueName())
        // A test process cannot turn on the Mac's keyboard navigation, so the buttons are told to
        // take the keyboard.
        host = NSHostingView(rootView: AnyView(page.environment(\.transcriberPanelFocusForced, true)))
        host.sizingOptions = []
        window.contentView = host
    }

    func node(_ label: String) -> RenderedAccessibilityNode? {
        _ = renderedText(host)
        return RenderedAccessibilityNode.all(host).first { $0.label == label }
    }

    /// A ranked row speaks its figures after its name, so its label only starts with the name.
    func hasRow(_ name: String) -> Bool {
        _ = renderedText(host)
        return RenderedAccessibilityNode.all(host).contains { ($0.label ?? "").hasPrefix(name) }
    }

    func settle() async {
        for _ in 0..<16 {
            host.layoutSubtreeIfNeeded()
            await Task.yield()
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    /// Moves the keyboard to the control, then presses and releases one key on it.
    func press(_ characters: String, keyCode: UInt16, on label: String) async throws {
        // Keys go to the first responder, which the accessibility focus alone does not move.
        window.makeFirstResponder(host)
        try #require(node(label), "no control \(label)").focus()
        await settle()
        #expect(node(label)?.isFocused == true, "\(label) did not take the keyboard")
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            window.sendEvent(try #require(NSEvent.keyEvent(
                with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: characters, charactersIgnoringModifiers: characters, isARepeat: false,
                keyCode: keyCode)))
        }
        await settle()
    }

    func close() {
        window.contentView = nil
        window.close()
    }
}
