// ───────────────────────────────────────────────────────────────
// MODULE: Date Field Calendar Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import Foundation
import SwiftUI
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

    @Test("The calendar stays inside its window only where it fits beside its field")
    func calendarKeepsToItsWindow() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let window = CGRect(x: 100, y: 100, width: 900, height: 600)
        let anchor = TranscriberMenuPanelAnchor.list(trigger: CGRect(x: 200, y: 360, width: 120, height: 28))
        // The field has 312 points of window over it, the larger side, 300 of them past the gap and margin.
        let fits = TranscriberDatePanelHost.placementBounds(for: anchor, panelHeight: 280, visibleFrame: screen,
                                                            parentFrame: window)
        #expect(fits == window)
        let tooTall = TranscriberDatePanelHost.placementBounds(for: anchor, panelHeight: 320, visibleFrame: screen,
                                                               parentFrame: window)
        #expect(tooTall == screen)
        let alone = TranscriberDatePanelHost.placementBounds(for: anchor, panelHeight: 280, visibleFrame: screen,
                                                             parentFrame: nil)
        #expect(alone == screen)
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

    // Fails when the panel follows its month: a month of six weeks then runs out of the window that opened on five.
    @Test("every month fills six weeks in the panel and keeps its own days")
    func steadyGrid() {
        let cal = calendar("en_GB")
        for month in 1...12 {
            let model = TranscriberDatePickerModel(selection: date(2026, month, 15, calendar: cal), locale: Locale(identifier: "en_GB"))
            #expect(model.gridCells.count == 42)
            #expect(model.gridCells.compactMap(\.day) == model.cells.compactMap(\.day))
        }
    }

    @Test("A day typed in the open calendar stays pending until a click elsewhere keeps it")
    func pendingTypedDay() {
        let cal = calendar("en_US")
        let model = TranscriberDatePickerModel(selection: date(2026, 12, 15, calendar: cal), locale: Locale(identifier: "en_US"))
        #expect(model.pendingTyped == nil)
        model.text = "2026-12-22"
        #expect(model.pendingTyped.map { cal.component(.day, from: $0) } == 22)
        model.text = "2026-12-"
        #expect(model.pendingTyped == nil)
    }

    @Test("A weekday display reads its own text back, and a corrected day number wins over the weekday beside it",
          arguments: ["en_US", "en_GB", "nl_NL", "de_DE", "fr_FR", "ja_JP"])
    func weekdayDisplays(locale identifier: String) throws {
        let locale = Locale(identifier: identifier)
        let cal = calendar(identifier)
        let start = cal.startOfDay(for: date(2025, 10, 6, calendar: cal))
        for display in [TranscriberDateDisplay.medium, .weekday, .shortWeekday] {
            for offset in 0..<21 {
                let day = try #require(cal.date(byAdding: .day, value: offset, to: start))
                let text = TranscriberCalendarLogic.formatField(day, calendar: cal, locale: locale, display: display)
                #expect(TranscriberCalendarLogic.parse(text, calendar: cal, locale: locale) == day, "\(text)")
            }
        }
    }

    @Test("A date with a weekday that is not its own still reads")
    func correctedDay() {
        let cal = calendar("en_GB")
        let locale = Locale(identifier: "en_GB")
        let day = date(2025, 10, 9, calendar: cal)
        #expect(TranscriberCalendarLogic.formatField(day, calendar: cal, locale: locale, display: .weekday).hasPrefix("Thursday"))
        #expect(TranscriberCalendarLogic.parse("Thursday, 10 October 2025", calendar: cal, locale: locale)
            == cal.startOfDay(for: date(2025, 10, 10, calendar: cal)))
        #expect(TranscriberCalendarLogic.parse("Thursday", calendar: cal, locale: locale) == nil)
        #expect(TranscriberCalendarLogic.parse("Thursdayish 9", calendar: cal, locale: locale) == nil)
    }

    @Test("A field too narrow for its date takes a shorter form instead of cutting a word")
    func narrowFieldShortens() {
        let widths: [TranscriberDateDisplay: CGFloat] = [.weekday: 170, .shortWeekday: 100, .medium: 70]
        #expect(TranscriberDateDisplay.weekday.fitting(widths: widths, room: 200) == .weekday)
        #expect(TranscriberDateDisplay.weekday.fitting(widths: widths, room: 120) == .shortWeekday)
        #expect(TranscriberDateDisplay.weekday.fitting(widths: widths, room: 80) == .medium)
        #expect(TranscriberDateDisplay.weekday.fitting(widths: widths, room: 40) == .medium)
        // Nothing is measured yet, so the field keeps its own form.
        #expect(TranscriberDateDisplay.weekday.fitting(widths: [:], room: 0) == .weekday)
        #expect(TranscriberDateDisplay.shortWeekday.fitting(widths: widths, room: 200) == .shortWeekday)
    }

    @MainActor @Observable
    fileprivate final class DisplayModel { var display = TranscriberDateDisplay.weekday }

    private struct DisplayHost: View {
        let model: DisplayModel
        let day: Date
        let locale: Locale
        var body: some View {
            TranscriberDateField(itemID: "date", label: "Start date", selection: .constant(day), fillsWidth: true,
                                 display: model.display, locale: locale)
        }
    }

    @MainActor @Observable
    fileprivate final class WidthModel { var width: CGFloat = 320 }

    private struct PairHost: View {
        let model: WidthModel
        let first: Date
        let second: Date
        let locale: Locale
        var body: some View {
            VStack {
                field(first, other: second)
                field(second, other: first)
            }
            .frame(width: model.width)
        }

        private func field(_ day: Date, other: Date) -> some View {
            TranscriberDateField(itemID: "date", label: "Date", selection: .constant(day), fillsWidth: true,
                                 display: .weekday, alongside: [other], locale: locale)
        }
    }

    // Fails when each date picks its form alone: the shorter name kept the long form beside a short one.
    @Test("two dates of one width write in one form at every width")
    func pairedFieldsReadAlike() async {
        let locale = Locale(identifier: "en_GB")
        let dates = calendar("en_GB")
        let model = WidthModel()
        let probe = RenderedViewProbe(PairHost(model: model, first: date(2032, 9, 9, calendar: dates),
                                               second: date(2032, 9, 10, calendar: dates), locale: locale),
                                      width: 360, height: 100)
        defer { probe.close() }
        func texts(_ view: NSView) -> [String] {
            if let field = view as? NSTextField, field.isEditable { return [field.stringValue] }
            return view.subviews.flatMap(texts)
        }
        var long: Set<Bool> = []
        for width in stride(from: CGFloat(320), through: 160, by: -5) {
            model.width = width
            await probe.settle()
            let shown = probe.window.contentView.map(texts) ?? []
            let isLong = Set(shown.map { $0.contains("September") })
            #expect(shown.count == 2 && isLong.count == 1, "width \(width): \(shown)")
            long.formUnion(isLong)
        }
        // The widths span both forms, so the check above met the edge between them.
        #expect(long == [true, false])
    }

    // Fails when the text is written only as the field appears: "Add end date" then cut the long date.
    @Test("a field on screen takes the short date when a second date joins its row, and the long one back")
    func displayChangeRewritesTheText() async throws {
        let locale = Locale(identifier: "en_GB")
        let day = date(2025, 10, 9, calendar: calendar("en_GB"))
        let model = DisplayModel()
        let probe = RenderedViewProbe(DisplayHost(model: model, day: day, locale: locale), width: 400, height: 60)
        defer { probe.close() }
        await probe.settle()
        func fieldText() -> String? {
            func fields(_ view: NSView) -> [NSTextField] { (view as? NSTextField).map { [$0] } ?? view.subviews.flatMap(fields) }
            return probe.window.contentView.flatMap { fields($0).first { $0.isEditable }?.stringValue }
        }
        let long = try #require(fieldText())
        #expect(long.contains("October"))
        model.display = .shortWeekday
        await probe.settle()
        let short = try #require(fieldText())
        #expect(short.count < long.count && !short.contains("October"))
        model.display = .weekday
        await probe.settle()
        #expect(fieldText() == long)
    }

    // Fails when the calendar button is only as large as its glyph.
    @Test("the calendar button is a 24 point square inside the field")
    func calendarButtonTarget() async throws {
        let day = date(2025, 10, 9, calendar: calendar("en_GB"))
        let probe = RenderedViewProbe(
            TranscriberDateField(itemID: "date", label: "Start date", selection: .constant(day), width: 200),
            width: rem(240), height: rem(60))
        defer { probe.close() }
        await probe.settle()
        let button = try #require(probe.node(label: "Choose Start date from a calendar"))
        #expect(abs(button.frame.width - rem(24)) <= 1 && abs(button.frame.height - rem(24)) <= 1,
                "the target is \(button.frame.size)")
    }

    // Fails when the note shares the control's column, so the label centres on the two together.
    @Test("a note under a form row starts where the control does and leaves the label beside the control")
    func formRowNote() async throws {
        let probe = RenderedViewProbe(
            CalendarFormRow(label: "Time", note: AnyView(Text("Amsterdam"))) {
                Text("04:01").frame(height: TranscriberTheme.controlHeight)
            },
            width: rem(360), height: rem(80))
        defer { probe.close() }
        await probe.settle()
        let label = try #require(probe.node(containing: "Time"))
        let control = try #require(probe.node(containing: "04:01"))
        let note = try #require(probe.node(containing: "Amsterdam"))
        #expect(abs(label.frame.midY - control.frame.midY) <= 1)
        #expect(abs(note.frame.minX - control.frame.minX) <= 1)
    }

    // Guards the narrow All day switch sent to the far edge of its row, off the column where
    // the fields and the meeting link switch start.
    @Test("in the narrow form the All day switch stands at the start of its row")
    func allDaySwitchStartsItsRow() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let view = try String(contentsOf: root.appendingPathComponent("native/sources/native-app/calendar-event-editing.swift"),
                              encoding: .utf8)
        let row = try #require(view.components(separatedBy: "if !sharesTimeRow {").last?
            .components(separatedBy: "if refusedTyping").first)
        let switchAt = try #require(row.range(of: "allDaySwitch")?.lowerBound)
        let spacerAt = try #require(row.range(of: "Spacer(minLength: 0)")?.lowerBound)
        #expect(switchAt < spacerAt)
    }
}
