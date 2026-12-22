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

    /// Recorded meeting duration, such as "12h 40m recorded" or "0 min recorded".
    static func durationText(_ seconds: Double) -> String {
        let totalMinutes = Int((seconds / 60).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 { return "\(hours)h \(minutes)m recorded" }
        return "\(minutes) min recorded"
    }

    /// Streak day count, such as "1 day" or "6 days".
    static func dayCount(_ days: Int) -> String {
        days == 1 ? "1 day" : "\(days) days"
    }

    private static func monthName(_ month: Int?) -> String {
        shortMonthNames[min(max((month ?? 1) - 1, 0), 11)]
    }
}
