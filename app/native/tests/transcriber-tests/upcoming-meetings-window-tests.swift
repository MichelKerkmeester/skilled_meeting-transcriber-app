// ───────────────────────────────────────────────────────────────
// MODULE: Upcoming Meetings Window Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Testing
import Foundation
@testable import TranscriberApp

@Suite("Upcoming meetings window")
struct UpcomingMeetingsWindowTests {
    @Test("hour windows roll forward across midnight and daylight saving")
    func rollingHourWindows() throws {
        let zone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let now = try #require(cal.date(from: DateComponents(year: 2026, month: 3, day: 7, hour: 23)))
        for hours in [6, 12] {
            let end = try #require(UpcomingMeetingsWindow.endDate(from: now, calendar: cal, dayCount: 1, hourCount: hours))
            #expect(end.timeIntervalSince(now) == Double(hours * 3600))
        }
    }

    @Test("hour preference round trips and invalid hours preserve legacy days")
    func hourPreferencePersistence() throws {
        var config = AppConfig()
        config.upcomingMeetingsHourCount = 12
        let restored = try JSONDecoder().decode(AppConfig.self, from: JSONEncoder().encode(config))
        #expect(restored.upcomingMeetingsWindow == .twelveHours)
        let invalid = try JSONDecoder().decode(AppConfig.self, from: Data(#"{"upcoming_meetings_hour_count":7,"upcoming_meetings_day_count":2}"#.utf8))
        #expect(invalid.upcomingMeetingsWindow == .twoDays)
        #expect(UpcomingMeetingsWindow.resolve(dayCount: 6) == .today)
        #expect(Set(UpcomingMeetingsWindow.allCases.map(\.settingID)).count == UpcomingMeetingsWindow.allCases.count)
    }

    @Test("today only ends at the next local day")
    func todayOnlyEndsAtNextLocalDay() throws {
        let now = try date(year: 2026, month: 4, day: 10, hour: 15)
        let end = try #require(UpcomingMeetingsWindow.endDate(from: now, calendar: calendar, dayCount: 1))
        let expected = try date(year: 2026, month: 4, day: 11, hour: 0)

        #expect(end == expected)
    }

    @Test("a Google meeting of tomorrow stays out of today only, and a Microsoft account keeps its 24 hours")
    func accountsEndWhereTheyShould() throws {
        let now = try date(year: 2026, month: 4, day: 10, hour: 15)
        let midnight = try date(year: 2026, month: 4, day: 11, hour: 0)
        let tomorrowMorning = try date(year: 2026, month: 4, day: 11, hour: 9)
        for hours in [nil, 6] as [Int?] {
            let google = UpcomingMeetingsWindow.end(for: .googleCalendar, from: now, calendar: calendar, dayCount: 1, hourCount: hours)
            #expect(google == midnight)
            #expect(tomorrowMorning > google)
        }
        #expect(UpcomingMeetingsWindow.end(for: .microsoftCalendar, from: now, calendar: calendar, dayCount: 1)
            == now.addingTimeInterval(86_400))
        #expect(UpcomingMeetingsWindow.end(for: .eventKit, from: now, calendar: calendar, dayCount: 1, hourCount: 6)
            == now.addingTimeInterval(21_600))
    }

    @Test("a meeting just after midnight is in today only late in the evening, one of the next morning is not")
    func nearMeetingsCrossMidnight() throws {
        let evening = try date(year: 2026, month: 4, day: 10, hour: 23).addingTimeInterval(50 * 60)
        for source in [UnifiedCalendarEvent.CalendarSource.eventKit, .googleCalendar] {
            let end = UpcomingMeetingsWindow.end(for: source, from: evening, calendar: calendar, dayCount: 1)
            #expect(evening.addingTimeInterval(20 * 60) < end)
            #expect(try date(year: 2026, month: 4, day: 11, hour: 9) > end)
        }
        // With time enough left in the day, the day still ends at midnight.
        let afternoon = try date(year: 2026, month: 4, day: 10, hour: 21)
        #expect(UpcomingMeetingsWindow.end(for: .eventKit, from: afternoon, calendar: calendar, dayCount: 1)
            == (try date(year: 2026, month: 4, day: 11, hour: 0)))
    }

    @Test("two and three day windows count calendar days")
    func multiDayWindowsCountCalendarDays() throws {
        let now = try date(year: 2026, month: 4, day: 10, hour: 23)
        let twoDayEnd = try date(year: 2026, month: 4, day: 12, hour: 0)
        let threeDayEnd = try date(year: 2026, month: 4, day: 13, hour: 0)

        #expect(UpcomingMeetingsWindow.endDate(from: now, calendar: calendar, dayCount: 2) == twoDayEnd)
        #expect(UpcomingMeetingsWindow.endDate(from: now, calendar: calendar, dayCount: 3) == threeDayEnd)
    }

    @Test("invalid day counts resolve to today")
    func invalidDayCountsResolveToDefault() throws {
        let now = try date(year: 2026, month: 4, day: 10, hour: 9)
        let defaultEnd = try date(year: 2026, month: 4, day: 11, hour: 0)

        #expect(UpcomingMeetingsWindow.resolve(dayCount: nil) == .today)
        #expect(UpcomingMeetingsWindow.resolve(dayCount: 7) == .today)
        #expect(UpcomingMeetingsWindow.endDate(from: now, calendar: calendar, dayCount: 7) == defaultEnd)
    }

    @Test("config decodes the persisted day count")
    func configDecodesPersistedDayCount() throws {
        let data = #"{"upcoming_meetings_day_count":1}"#.data(using: .utf8)!
        let config = try JSONDecoder().decode(AppConfig.self, from: data)

        #expect(config.upcomingMeetingsDayCount == 1)
    }

    @Test("config falls back for invalid persisted day count")
    func configFallsBackForInvalidPersistedDayCount() throws {
        let data = #"{"upcoming_meetings_day_count":99}"#.data(using: .utf8)!
        let config = try JSONDecoder().decode(AppConfig.self, from: data)

        #expect(config.upcomingMeetingsDayCount == UpcomingMeetingsWindow.defaultDayCount)
    }

    @Test("legacy config without persisted day count preserves widest coverage")
    func legacyConfigWithoutPersistedDayCountPreservesWidestCoverage() throws {
        let data = #"{}"#.data(using: .utf8)!
        let config = try JSONDecoder().decode(AppConfig.self, from: data)

        #expect(config.upcomingMeetingsDayCount == UpcomingMeetingsWindow.threeDays.dayCount)
    }

    @Test("hidden events outside narrowed windows are preserved")
    func hiddenEventsOutsideNarrowedWindowsArePreserved() {
        let staleIDs = UpcomingMeetingsWindow.staleHiddenEventIDs(
            hiddenIDs: ["today", "tomorrow"],
            visibleEventIDs: ["today"],
            dayCount: UpcomingMeetingsWindow.today.dayCount
        )

        #expect(staleIDs.isEmpty)
    }

    @Test("hidden events missing from the widest window are stale")
    func hiddenEventsMissingFromWidestWindowAreStale() {
        let staleIDs = UpcomingMeetingsWindow.staleHiddenEventIDs(
            hiddenIDs: ["today", "deleted"],
            visibleEventIDs: ["today"],
            dayCount: UpcomingMeetingsWindow.threeDays.dayCount
        )

        #expect(staleIDs == ["deleted"])
    }

    @Test("hidden events are preserved after incomplete source refresh")
    func hiddenEventsArePreservedAfterIncompleteSourceRefresh() {
        let staleIDs = UpcomingMeetingsWindow.staleHiddenEventIDs(
            hiddenIDs: ["google-event"],
            visibleEventIDs: [],
            dayCount: UpcomingMeetingsWindow.threeDays.dayCount,
            canConfirmMissingEvents: false
        )

        #expect(staleIDs.isEmpty)
    }

    @Test("legacy hidden events without source hints are preserved")
    func legacyHiddenEventsWithoutSourceHintsArePreserved() {
        let staleIDs = UpcomingMeetingsWindow.staleHiddenEventIDs(
            hiddenIDs: ["legacy-hidden"],
            visibleEventIDs: [],
            dayCount: UpcomingMeetingsWindow.threeDays.dayCount,
            canConfirmMissingEvents: true,
            canConfirmMissingEventID: { _ in false }
        )

        #expect(staleIDs.isEmpty)
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func date(year: Int, month: Int, day: Int, hour: Int) throws -> Date {
        let components = DateComponents(
            timeZone: TimeZone(secondsFromGMT: 0)!,
            year: year,
            month: month,
            day: day,
            hour: hour
        )
        return try #require(calendar.date(from: components))
    }
}
