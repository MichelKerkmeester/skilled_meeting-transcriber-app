// ───────────────────────────────────────────────────────────────
// MODULE: Date Field Calendar Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Date field and calendar")
@MainActor
struct DateFieldCalendarTests {
    private func calendar(_ identifier: String) -> Calendar {
        TranscriberCalendarLogic.localeCalendar(Locale(identifier: identifier))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    @Test("The locale calendar and its first weekday order the weekday row and the leading blanks")
    func firstWeekday() {
        let us = calendar("en_US")
        let uk = calendar("en_GB")
        #expect(us.firstWeekday == 1)
        #expect(uk.firstWeekday == 2)
        #expect(TranscriberCalendarLogic.weekdaySymbols(calendar: us).first == "Sun")
        #expect(TranscriberCalendarLogic.weekdaySymbols(calendar: uk).first == "Mon")
        // 1 December 2026 is a Tuesday.
        let month = date(2026, 12, 1, calendar: us)
        let usCells = TranscriberCalendarLogic.cells(for: month, selected: month, today: month, calendar: us)
        #expect(usCells.prefix(2).allSatisfy { $0.day == nil })
        #expect(usCells[2].day == 1)
        let ukCells = TranscriberCalendarLogic.cells(for: month, selected: month, today: month, calendar: uk)
        #expect(ukCells.prefix(1).allSatisfy { $0.day == nil })
        #expect(ukCells[1].day == 1)
        #expect(usCells.count % 7 == 0)
        #expect(ukCells.count % 7 == 0)
    }

    @Test("The month grid marks the selected day, today and days outside the allowed range")
    func gridStates() {
        let cal = calendar("en_US")
        let month = date(2026, 12, 1, calendar: cal)
        let selected = date(2026, 12, 18, calendar: cal)
        let today = date(2026, 12, 10, calendar: cal)
        let range = date(2026, 12, 5, calendar: cal)...date(2026, 12, 20, calendar: cal)
        let cells = TranscriberCalendarLogic.cells(for: month, selected: selected, today: today, calendar: cal, range: range)
        let days = cells.compactMap(\.date)
        #expect(days.count == 31)
        let day10 = cells.first { $0.day == 10 }
        #expect(day10?.isToday == true && day10?.isSelected == false && day10?.isEnabled == true)
        let day18 = cells.first { $0.day == 18 }
        #expect(day18?.isSelected == true)
        #expect(cells.first { $0.day == 4 }?.isEnabled == false)
        #expect(cells.first { $0.day == 5 }?.isEnabled == true)
        #expect(cells.first { $0.day == 21 }?.isEnabled == false)
    }

    @Test("Months step across the year, days clamp to the range and typing reads ISO and locale dates")
    func navigationAndParsing() {
        let cal = calendar("en_US")
        let locale = Locale(identifier: "en_US")
        let december = date(2026, 12, 15, calendar: cal)
        let january = TranscriberCalendarLogic.addingMonths(1, to: december, calendar: cal)
        #expect(cal.component(.year, from: january) == 2027)
        #expect(cal.component(.month, from: january) == 1)
        let range = date(2026, 12, 10, calendar: cal)...date(2026, 12, 20, calendar: cal)
        #expect(TranscriberCalendarLogic.moved(date(2026, 12, 20, calendar: cal), byDays: 1, calendar: cal, range: range) == cal.startOfDay(for: date(2026, 12, 20, calendar: cal)))
        #expect(TranscriberCalendarLogic.movedByMonths(december, byMonths: 1, calendar: cal, range: range) == cal.startOfDay(for: date(2026, 12, 20, calendar: cal)))
        let parsedISO = TranscriberCalendarLogic.parse("2026-12-18", calendar: cal, locale: locale)
        #expect(parsedISO == cal.startOfDay(for: date(2026, 12, 18, calendar: cal)))
        let formatted = TranscriberCalendarLogic.formatField(date(2026, 12, 18, calendar: cal), calendar: cal, locale: locale)
        #expect(TranscriberCalendarLogic.parse(formatted, calendar: cal, locale: locale) == parsedISO)
        #expect(TranscriberCalendarLogic.parse("not a date", calendar: cal, locale: locale) == nil)
        #expect(TranscriberCalendarLogic.isoString(date(2026, 12, 18, calendar: cal), calendar: cal) == "2026-12-18")
    }

    @Test("The picker model times out nothing: typed dates commit, invalid text stays open, arrows move within range")
    func model() {
        let cal = calendar("en_US")
        let start = date(2026, 12, 15, calendar: cal)
        let range = date(2026, 12, 10, calendar: cal)...date(2026, 12, 20, calendar: cal)
        let model = TranscriberDatePickerModel(selection: start, range: range, locale: Locale(identifier: "en_US"),
                                          now: { date(2026, 12, 10, calendar: cal) })
        var committed: [Date] = []
        var closed = 0
        model.onSelect = { committed.append($0) }
        model.onClose = { closed += 1 }
        model.moveSelection(byDays: 7)
        #expect(cal.component(.day, from: model.selected) == 20)
        model.moveSelection(byDays: 1)
        #expect(cal.component(.day, from: model.selected) == 20)
        model.moveSelection(byMonths: 1)
        #expect(cal.component(.day, from: model.selected) == 20)
        model.text = "bad"
        #expect(!model.commitTyped())
        #expect(model.isInvalid)
        #expect(committed.isEmpty && closed == 0)
        model.text = "2026-12-12"
        #expect(model.commitTyped())
        #expect(cal.component(.day, from: committed.last ?? start) == 12)
        #expect(closed == 1)
        #expect(model.weekdaySymbols.first == "Sun")
        #expect(model.title().contains("December"))
    }
}
