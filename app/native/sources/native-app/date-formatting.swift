// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Date Formatting
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// The one set of date and duration text rules shared by the chart organisms, the Insights page
/// and its saved image. One month-name table, Monday-first column mapping and duration wording
/// keep every chart, summary and export on the same labels.
enum TranscriberDateFormatting {
    static let shortMonthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    /// Sunday first, matching `Calendar.component(.weekday)`.
    static let shortWeekdayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    /// Monday is column zero and Sunday is column six, independent of the locale's first weekday.
    static func columnIndex(for date: Date, calendar: Calendar) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7
    }

    /// Short day and month text, such as "9 Dec".
    static func shortDate(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.day, .month], from: date)
        return "\(parts.day ?? 1) \(monthName(parts.month))"
    }

    /// Day, month and year text, such as "19 Dec 2026".
    static func fullDate(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.day, .month, .year], from: date)
        return "\(parts.day ?? 1) \(monthName(parts.month)) \(parts.year ?? 0)"
    }

    /// Weekday and short date, such as "Wed, 9 Dec", for a chart tooltip that names the day.
    static func weekdayDate(_ date: Date, calendar: Calendar = .current) -> String {
        let weekday = calendar.component(.weekday, from: date)
        let name = shortWeekdayNames[min(max(weekday - 1, 0), 6)]
        return "\(name), \(shortDate(date, calendar: calendar))"
    }

    /// Day and month text, naming the year when it is not the year of the reference day.
    static func date(_ date: Date, seenFrom reference: Date, calendar: Calendar = .current) -> String {
        calendar.component(.year, from: date) == calendar.component(.year, from: reference)
            ? shortDate(date, calendar: calendar) : fullDate(date, calendar: calendar)
    }

    /// Recorded meeting duration, such as "12h 40m recorded" or "0 min recorded".
    static func durationText(_ seconds: Double) -> String {
        let totalMinutes = Int((seconds / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 { return "\(hours)h \(minutes)m recorded" }
        return "\(minutes) min recorded"
    }

    /// A running recording's clock, such as "21:09" or "1:02:09".
    static func elapsedClock(from start: Date, to end: Date) -> String {
        let total = max(Int(end.timeIntervalSince(start)), 0)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// Streak day count, such as "1 day" or "6 days".
    static func dayCount(_ days: Int) -> String {
        days == 1 ? "1 day" : "\(days) days"
    }

    /// The date of a row in a list, such as "25.12.2026". Day, month and year always stand in this
    /// order and at this length, whatever the region or the year, so dates line up down a list and
    /// a day never has to be guessed.
    static func listDate(_ date: Date, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.day, .month, .year], from: date)
        return String(format: "%02d.%02d.%04d", parts.day ?? 1, parts.month ?? 1, parts.year ?? 0)
    }

    /// The date of a row with its clock time, such as "25.12.2026 09:53". The clock follows the region.
    static func listDateTime(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        var clock = Date.FormatStyle(date: .omitted, time: .shortened)
        clock.locale = locale
        clock.timeZone = timeZone
        return "\(listDate(date, timeZone: timeZone)) \(date.formatted(clock))"
    }

    private static func monthName(_ month: Int?) -> String {
        shortMonthNames[min(max((month ?? 1) - 1, 0), 11)]
    }
}
