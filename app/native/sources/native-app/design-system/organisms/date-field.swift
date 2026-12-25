// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Date Field
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The custom date field and calendar of the Menu panel family: a pure calendar model over the
// person's locale calendar and first weekday, the day grid, keyboard entry and the floating
// panel every date field and graphical calendar opens.
// MARK: - 1. IMPORTS
import AppKit
import Observation
import SwiftUI

// MARK: - 2. CALENDAR LOGIC
/// One cell of the month grid: a day of the month or a leading or trailing blank.
struct TranscriberCalendarCell: Equatable {
    let day: Int?
    let date: Date?
    let isEnabled: Bool
    let isSelected: Bool
    let isToday: Bool
}

/// The pure calendar rules: the person's locale calendar, its first weekday, the month grid,
/// month navigation, day movement within a range and the typed date formats.
enum TranscriberCalendarLogic {
    /// The person's locale calendar, which carries the locale's first weekday.
    static func localeCalendar(_ locale: Locale) -> Calendar {
        locale.calendar
    }

    /// The short weekday symbols in the calendar's week order, starting at its first weekday.
    static func weekdaySymbols(calendar: Calendar) -> [String] {
        let symbols = calendar.shortWeekdaySymbols
        guard symbols.count == 7 else { return symbols }
        let shift = max(0, min(6, calendar.firstWeekday - 1))
        return Array(symbols[shift...] + symbols[..<shift])
    }

    static func startOfMonth(_ date: Date, calendar: Calendar) -> Date {
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }

    /// The month grid: leading blanks up to the first weekday, each day with its selected,
    /// today and range state, padded to whole weeks.
    static func cells(for month: Date, selected: Date, today: Date, calendar: Calendar,
                      range: ClosedRange<Date>? = nil) -> [TranscriberCalendarCell] {
        let start = startOfMonth(month, calendar: calendar)
        let dayRange = calendar.range(of: .day, in: .month, for: start) ?? 1..<1
        let firstWeekday = calendar.component(.weekday, from: start)
        let leading = (firstWeekday - calendar.firstWeekday + 7) % 7
        let blank = TranscriberCalendarCell(day: nil, date: nil, isEnabled: false, isSelected: false, isToday: false)
        var cells = Array(repeating: blank, count: leading)
        let todayStart = calendar.startOfDay(for: today)
        let selectedStart = calendar.startOfDay(for: selected)
        let lowerBound = range.map { calendar.startOfDay(for: $0.lowerBound) }
        let upperBound = range.map { calendar.startOfDay(for: $0.upperBound) }
        for day in dayRange {
            guard let date = calendar.date(byAdding: .day, value: day - 1, to: start) else { continue }
            let dayStart = calendar.startOfDay(for: date)
            let enabled: Bool
            if let lowerBound, let upperBound {
                enabled = dayStart >= lowerBound && dayStart <= upperBound
            } else {
                enabled = true
            }
            cells.append(TranscriberCalendarCell(day: day, date: date, isEnabled: enabled,
                                            isSelected: calendar.isDate(dayStart, inSameDayAs: selectedStart),
                                            isToday: calendar.isDate(dayStart, inSameDayAs: todayStart)))
        }
        while cells.count % 7 != 0 { cells.append(blank) }
        return cells
    }

    static func monthTitle(_ month: Date, calendar: Calendar, locale: Locale) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = locale
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: month)
    }

    static func fullDateLabel(_ date: Date, calendar: Calendar, locale: Locale) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = locale
        formatter.dateStyle = .full
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    static func addingMonths(_ delta: Int, to month: Date, calendar: Calendar) -> Date {
        calendar.date(byAdding: .month, value: delta, to: startOfMonth(month, calendar: calendar)) ?? month
    }

    /// Clamps a date to the allowed day range, comparing whole days.
    static func clamped(_ date: Date, to range: ClosedRange<Date>?, calendar: Calendar) -> Date {
        guard let range else { return date }
        let lower = calendar.startOfDay(for: range.lowerBound)
        let upper = calendar.startOfDay(for: range.upperBound)
        let day = calendar.startOfDay(for: date)
        if day < lower { return lower }
        if day > upper { return upper }
        return day
    }

    /// Moves the date by whole days inside the range, clamping at either end.
    static func moved(_ date: Date, byDays days: Int, calendar: Calendar, range: ClosedRange<Date>?) -> Date {
        let moved = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: date)) ?? date
        return clamped(moved, to: range, calendar: calendar)
    }

    /// Moves the date by months keeping the day of the month where it exists, clamped to range.
    static func movedByMonths(_ date: Date, byMonths months: Int, calendar: Calendar,
                              range: ClosedRange<Date>?) -> Date {
        let moved = calendar.date(byAdding: .month, value: months, to: date) ?? date
        return clamped(moved, to: range, calendar: calendar)
    }

    /// The field's readable date in the person's locale.
    static func formatField(_ date: Date, calendar: Calendar, locale: Locale,
                            display: TranscriberDateDisplay = .medium) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = locale
        if let template = display.template {
            formatter.setLocalizedDateFormatFromTemplate(template)
        } else {
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
        }
        return formatter.string(from: date)
    }

    /// The text without a weekday at its start or end, since the day number alone decides. A
    /// person who only changes the number need not correct the weekday beside it.
    static func withoutWeekday(_ text: String, calendar: Calendar, locale: Locale) -> String {
        let names = DateFormatter()
        names.calendar = calendar
        names.locale = locale
        let edges = CharacterSet.whitespaces.union(CharacterSet(charactersIn: ",.()"))
        let text = text.trimmingCharacters(in: edges)
        // Longest first, so "Thursday" never leaves "rsday" behind.
        let weekdays = ((names.weekdaySymbols ?? []) + (names.shortWeekdaySymbols ?? [])).sorted { $0.count > $1.count }
        for weekday in weekdays {
            for options in [String.CompareOptions([.anchored, .caseInsensitive]), [.anchored, .backwards, .caseInsensitive]] {
                guard let found = text.range(of: weekday, options: options, locale: locale) else { continue }
                // "Sunrise" starts with a short weekday and is not one.
                let next = options.contains(.backwards) ? text[..<found.lowerBound].last : text[found.upperBound...].first
                guard next?.isLetter != true else { continue }
                return text.replacingCharacters(in: found, with: "").trimmingCharacters(in: edges)
            }
        }
        return text
    }

    /// Reads a typed date: the unambiguous yyyy-MM-dd form first, then the locale's medium,
    /// short and long forms, with or without a weekday. Returns nil for anything else.
    static func parse(_ text: String, calendar: Calendar, locale: Locale) -> Date? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        // As it stands first, since a month may be written like a weekday.
        return parseDate(trimmed, calendar: calendar, locale: locale)
            ?? parseDate(withoutWeekday(trimmed, calendar: calendar, locale: locale), calendar: calendar, locale: locale)
    }

    private static func parseDate(_ text: String, calendar: Calendar, locale: Locale) -> Date? {
        let iso = DateFormatter()
        iso.calendar = calendar
        iso.locale = Locale(identifier: "en_US_POSIX")
        iso.dateFormat = "yyyy-MM-dd"
        iso.isLenient = false
        if let date = iso.date(from: text) { return calendar.startOfDay(for: date) }
        for style in [DateFormatter.Style.medium, .short, .long] {
            let formatter = DateFormatter()
            formatter.calendar = calendar
            formatter.locale = locale
            formatter.dateStyle = style
            formatter.timeStyle = .none
            formatter.isLenient = false
            if let date = formatter.date(from: text) { return calendar.startOfDay(for: date) }
        }
        return nil
    }

    /// The ISO form the panel's example shows and the keyboard accepts everywhere.
    static func isoString(_ date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

/// How a closed date field writes its date. A weekday display also draws the field in the boxed
/// chrome of the form fields beside it.
enum TranscriberDateDisplay: Equatable, Sendable {
    case medium
    /// "Thursday, 9 October 2025", for a date with a row of its own.
    case weekday
    /// "Thu, 9 Oct 2025", where two dates share a row.
    case shortWeekday

    var template: String? {
        switch self {
        case .medium: return nil
        case .weekday: return "EEEEdMMMMyyyy"
        case .shortWeekday: return "EEEdMMMyyyy"
        }
    }

    var isBoxed: Bool { self != .medium }

    /// This way of writing the date and the shorter ones a narrow field falls back to, longest first.
    var forms: [TranscriberDateDisplay] {
        switch self {
        case .weekday: return [.weekday, .shortWeekday, .medium]
        case .shortWeekday: return [.shortWeekday, .medium]
        case .medium: return [.medium]
        }
    }

    /// The first form whose text fits in `room`, so a field never cuts a date mid-word. Before
    /// anything is measured the field keeps its own form, and the shortest one is the last resort.
    func fitting(widths: [TranscriberDateDisplay: CGFloat], room: CGFloat) -> TranscriberDateDisplay {
        guard room > 0 else { return self }
        return forms.first { (widths[$0] ?? 0) <= room } ?? forms.last ?? self
    }
}

// MARK: - 3. MODEL
/// The open date picker's state: the highlighted day, the displayed month, the allowed range
/// and the typed field text.
@MainActor
@Observable
final class TranscriberDatePickerModel {
    var selected: Date
    var displayedMonth: Date
    var range: ClosedRange<Date>?
    var calendar: Calendar
    var locale: Locale
    var text: String
    var isInvalid = false
    var now: () -> Date
    var onSelect: (Date) -> Void = { _ in }
    var onClose: () -> Void = {}
    var monthTitle: String = ""

    init(selection: Date, range: ClosedRange<Date>? = nil, locale: Locale = .autoupdatingCurrent,
         now: @escaping () -> Date = Date.init) {
        self.locale = locale
        let calendar = TranscriberCalendarLogic.localeCalendar(locale)
        self.calendar = calendar
        self.range = range
        self.now = now
        let clamped = TranscriberCalendarLogic.clamped(selection, to: range, calendar: calendar)
        self.selected = clamped
        self.displayedMonth = TranscriberCalendarLogic.startOfMonth(clamped, calendar: calendar)
        self.text = TranscriberCalendarLogic.isoString(clamped, calendar: calendar)
    }

    var cells: [TranscriberCalendarCell] {
        TranscriberCalendarLogic.cells(for: displayedMonth, selected: selected, today: now(),
                                  calendar: calendar, range: range)
    }

    /// The cells with blank days up to six weeks. The panel's window takes its size once, as it opens,
    /// so every month has the height of the longest and nothing moves from month to month.
    var gridCells: [TranscriberCalendarCell] {
        let days = cells
        let blank = TranscriberCalendarCell(day: nil, date: nil, isEnabled: false, isSelected: false, isToday: false)
        return days + Array(repeating: blank, count: max(0, 42 - days.count))
    }

    var weekdaySymbols: [String] {
        TranscriberCalendarLogic.weekdaySymbols(calendar: calendar)
    }

    func title() -> String {
        TranscriberCalendarLogic.monthTitle(displayedMonth, calendar: calendar, locale: locale)
    }

    func changeMonth(by delta: Int) {
        displayedMonth = TranscriberCalendarLogic.addingMonths(delta, to: displayedMonth, calendar: calendar)
        let first = displayedMonth
        if !cells.contains(where: { $0.isSelected && $0.isEnabled }) {
            let clamped = TranscriberCalendarLogic.clamped(first, to: range, calendar: calendar)
            selected = clamped
            displayedMonth = TranscriberCalendarLogic.startOfMonth(clamped, calendar: calendar)
            text = TranscriberCalendarLogic.isoString(selected, calendar: calendar)
        }
    }

    /// Keyboard day navigation: moves the highlight by days, wraps months and clamps to range.
    func moveSelection(byDays days: Int) {
        setSelected(TranscriberCalendarLogic.moved(selected, byDays: days, calendar: calendar, range: range))
    }

    func moveSelection(byMonths months: Int) {
        setSelected(TranscriberCalendarLogic.movedByMonths(selected, byMonths: months, calendar: calendar, range: range))
    }

    /// Highlights one day without committing it, as arrow keys do.
    func highlight(_ date: Date) {
        setSelected(TranscriberCalendarLogic.clamped(date, to: range, calendar: calendar))
    }

    private func setSelected(_ date: Date) {
        selected = date
        displayedMonth = TranscriberCalendarLogic.startOfMonth(date, calendar: calendar)
        text = TranscriberCalendarLogic.isoString(date, calendar: calendar)
        isInvalid = false
    }

    /// A click or Return on a day commits it and closes the panel.
    func commit(_ date: Date) {
        let clamped = TranscriberCalendarLogic.clamped(date, to: range, calendar: calendar)
        selected = clamped
        isInvalid = false
        onSelect(clamped)
        onClose()
    }

    func commitSelection() {
        commit(selected)
    }

    /// A typed day that no key has committed yet, or nil when the text says the highlighted day or
    /// cannot be read.
    var pendingTyped: Date? {
        TranscriberCalendarLogic.parse(text, calendar: calendar, locale: locale)
            .map { TranscriberCalendarLogic.clamped($0, to: range, calendar: calendar) }
            .flatMap { calendar.isDate($0, inSameDayAs: selected) ? nil : $0 }
    }

    /// Parses the typed date and commits it. Invalid text marks the field and keeps the panel open.
    func commitTyped() -> Bool {
        guard let date = TranscriberCalendarLogic.parse(text, calendar: calendar, locale: locale) else {
            isInvalid = true
            return false
        }
        commit(date)
        return true
    }
}

// MARK: - 4. CALENDAR PANEL VIEW
/// The custom calendar and typed date field drawn inside the floating host: a month header,
/// the locale's weekday row, the day grid and a date field that accepts the ISO form.
struct TranscriberCalendarPanelView: View {
    let model: TranscriberDatePickerModel
    /// False inside a menu, which brings its own panel.
    var drawsSurface = true
    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
            HStack(spacing: TranscriberTheme.spacing4) {
                Button { model.changeMonth(by: -1) } label: {
                    TranscriberIcon(.caretLeft, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Previous month")
                Text(model.title())
                    .font(TranscriberTheme.calloutSemibold())
                    .foregroundStyle(TranscriberTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .accessibilityAddTraits(.isHeader)
                Button { model.changeMonth(by: 1) } label: {
                    TranscriberIcon(.caretRight, size: TranscriberTheme.glyphSmall)
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Next month")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(TranscriberDateFieldMetrics.dayColumnWidth), spacing: TranscriberDateFieldMetrics.dayGridSpacing), count: 7), spacing: TranscriberDateFieldMetrics.dayGridSpacing) {
                ForEach(Array(model.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(TranscriberTheme.metadata())
                        .foregroundStyle(TranscriberTheme.textTertiary)
                        .frame(width: TranscriberDateFieldMetrics.dayColumnWidth,
                               height: TranscriberDateFieldMetrics.weekdayRowHeight)
                        .accessibilityHidden(true)
                }
                ForEach(Array(model.gridCells.enumerated()), id: \.offset) { _, cell in
                    dayCell(cell)
                }
            }
            TextField("", text: Binding(get: { model.text }, set: { model.text = $0; model.isInvalid = false }))
                .textFieldStyle(.plain)
                .font(TranscriberTheme.callout().monospacedDigit())
                .focused($fieldFocused)
                .transcriberField("yyyy-MM-dd", value: model.text, isFocused: fieldFocused, isInvalid: model.isInvalid,
                             font: TranscriberTheme.callout(), accessibilityLabel: "Date", chrome: .boxed)
                .onSubmit {
                    if model.commitTyped() { model.onClose() }
                }
                .accessibilityLabel("Date")
            if model.isInvalid {
                Text("Enter a date like 2026-12-18.")
                    .font(TranscriberTheme.metadata())
                    .foregroundStyle(TranscriberTheme.destructiveText)
            }
        }
        .padding(TranscriberTheme.spacing12)
        .frame(width: TranscriberDateFieldMetrics.panelWidth)
        .modifier(CalendarPanelSurface(isDrawn: drawsSurface))
    }

    @ViewBuilder
    private func dayCell(_ cell: TranscriberCalendarCell) -> some View {
        if let day = cell.day, let date = cell.date {
            let label = TranscriberCalendarLogic.fullDateLabel(date, calendar: model.calendar, locale: model.locale)
            Button {
                model.commit(date)
            } label: {
                Text("\(day)")
                    .font(TranscriberTheme.captionMedium())
                    .foregroundStyle(cell.isSelected ? TranscriberTheme.onAccent
                                     : (cell.isEnabled ? TranscriberTheme.textPrimary : TranscriberTheme.textTertiary))
                    .frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight)
                    .background {
                        if cell.isSelected {
                            Circle().fill(TranscriberTheme.accent)
                        } else if cell.isToday {
                            Circle().strokeBorder(TranscriberTheme.accentText, lineWidth: 1)
                        }
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!cell.isEnabled)
            .accessibilityLabel(label)
            .accessibilityValue(cell.isSelected ? "Selected" : (cell.isToday ? "Today" : ""))
            .accessibilityAddTraits(cell.isSelected ? .isSelected : [])
        } else {
            Color.clear.frame(width: TranscriberTheme.controlHeight, height: TranscriberTheme.controlHeight).accessibilityHidden(true)
        }
    }
}

/// The fill, edge and shadow of the calendar panel, for a month that floats on its own.
private struct CalendarPanelSurface: ViewModifier {
    let isDrawn: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isDrawn {
            content
                .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberDateFieldMetrics.panelCorner))
                .overlay {
                    RoundedRectangle(cornerRadius: TranscriberDateFieldMetrics.panelCorner)
                        .strokeBorder(TranscriberTheme.listBorder, lineWidth: 1)
                        .allowsHitTesting(false)
                }
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(TranscriberTheme.textPrimary.opacity(TranscriberListMetrics.topHighlightOpacity))
                        .frame(height: 1)
                        .padding(.top, TranscriberDateFieldMetrics.highlightInset)
                        .padding(.horizontal, TranscriberTheme.spacing12)
                        .allowsHitTesting(false)
                }
                .transcriberElevation(.overlay)
        } else {
            content
        }
    }
}

// MARK: - 5. DATE PANEL HOST
/// The floating host for the date field's calendar and the graphical calendar. It takes the
/// keyboard without activating the app, routes the calendar keys and closes on the same triggers
/// as the Menu panel host.
@MainActor
final class TranscriberDatePanelHost {
    static let shared = TranscriberDatePanelHost()
    private(set) var window: TranscriberMenuPanelWindow?
    private var model: TranscriberDatePickerModel?
    private var hostingView: NSView?
    private var parentWindow: NSWindow?
    private var parentWasKey = false
    private var onClose: (() -> Void)?
    private var observers: [NSObjectProtocol] = []
    private var keyMonitor: Any?
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var isClosing = false

    var isOpen: Bool { window != nil }

    /// The frame the calendar is placed in: its window where the calendar fits beside its field,
    /// else the screen, so a calendar of fixed height never covers the field it came from.
    static func placementBounds(for anchor: TranscriberMenuPanelAnchor, panelHeight: CGFloat, visibleFrame: CGRect,
                                parentFrame: CGRect?, zoom: CGFloat = 1) -> CGRect {
        guard case .list = anchor,
              let window = TranscriberMenuPanelLayout.windowBounds(for: anchor, visibleFrame: visibleFrame,
                                                                   parentFrame: parentFrame, zoom: zoom)
        else { return visibleFrame }
        let beside = TranscriberMenuPanelLayout.room(for: anchor, visibleFrame: window, parentFrame: nil, zoom: zoom)
        return beside * zoom >= panelHeight ? window : visibleFrame
    }

    func present(selection: Date, range: ClosedRange<Date>? = nil, locale: Locale = .autoupdatingCurrent,
                 anchor: TranscriberMenuPanelAnchor, parent: NSWindow?, onClose: (() -> Void)? = nil,
                 onSelect: @escaping (Date) -> Void) {
        close()
        self.onClose = onClose
        let model = TranscriberDatePickerModel(selection: selection, range: range, locale: locale)
        let host = self
        model.onSelect = onSelect
        model.onClose = { host.close() }
        self.model = model
        self.parentWindow = parent
        self.parentWasKey = parent?.isKeyWindow ?? false
        let panelWidth = TranscriberDateFieldMetrics.panelWidth
        let margin = TranscriberElevation.windowMargin(.live)
        let root = TranscriberCalendarPanelView(model: model).padding(margin)
        let hosting = NSHostingView(rootView: root)
        hosting.layoutSubtreeIfNeeded()
        let fitted = hosting.fittingSize
        let panelHeight = max((fitted.height.isFinite ? fitted.height : 0) - 2 * margin,
                              TranscriberDateFieldMetrics.minimumPanelHeight)
        let panelSize = CGSize(width: panelWidth, height: panelHeight)
        let visible = TranscriberMenuPanelLayout.visibleFrame(
            for: anchor,
            screens: NSScreen.screens.map { ($0.frame, $0.visibleFrame) },
            parentVisibleFrame: parent?.screen?.visibleFrame
        )
        let zoom = TranscriberTheme.zoom.factor
        let bounds = Self.placementBounds(for: anchor, panelHeight: panelHeight, visibleFrame: visible,
                                          parentFrame: parent?.frame, zoom: zoom)
        let frame = TranscriberMenuPanelLayout.place(anchor: anchor, panelSize: panelSize,
                                                visibleFrame: bounds, zoom: zoom)
        let panelWindow = TranscriberMenuPanelWindow()
        let windowFrame = NSRect(x: frame.origin.x - margin, y: frame.origin.y - margin,
                                 width: panelSize.width + 2 * margin, height: panelSize.height + 2 * margin)
        panelWindow.setFrame(windowFrame, display: false)
        hosting.frame = NSRect(origin: .zero, size: windowFrame.size)
        hosting.autoresizingMask = [.width, .height]
        panelWindow.contentView = hosting
        self.window = panelWindow
        self.hostingView = hosting
        if let parent { parent.addChildWindow(panelWindow, ordered: .above) }
        panelWindow.makeKeyAndOrderFront(nil)
        installMonitors(for: panelWindow, parent: parent)
    }

    private func installMonitors(for panelWindow: NSWindow, parent: NSWindow?) {
        let host = self
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { event in
            MainActor.assumeIsolated {
                if event.window !== panelWindow { host.close(keepingTyped: true) }
            }
            return event
        }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in
            Task { @MainActor in host.close(keepingTyped: true) }
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated {
                guard event.window === panelWindow else { return event }
                return host.handleKey(event) ? nil : event
            }
        }
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.willSleepNotification,
                     NSApplication.didChangeScreenParametersNotification, NSApplication.didHideNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                Task { @MainActor in host.close() }
            })
        }
        if let parent {
            for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification, NSWindow.willBeginSheetNotification] {
                observers.append(NotificationCenter.default.addObserver(forName: name, object: parent, queue: .main) { _ in
                    Task { @MainActor in host.close() }
                })
            }
        }
        observers.append(NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification,
                                                                object: panelWindow, queue: .main) { [weak host] _ in
            Task { @MainActor in
                guard let host, host.window === panelWindow, panelWindow.isVisible else { return }
                host.close(keepingTyped: true)
            }
        })
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        guard let model else { return false }
        if (event.window?.firstResponder as? NSTextView)?.isFieldEditor == true {
            // The typed field keeps printable keys, arrows and Return; Escape closes.
            if event.keyCode == 53 { close(); return true }
            return false
        }
        switch event.keyCode {
        case 48: return true
        case 53: close(); return true
        case 123: model.moveSelection(byDays: -1); return true
        case 124: model.moveSelection(byDays: 1); return true
        case 125: model.moveSelection(byDays: 7); return true
        case 126: model.moveSelection(byDays: -7); return true
        case 116: model.moveSelection(byMonths: -1); return true
        case 121: model.moveSelection(byMonths: 1); return true
        case 36, 76, 49: model.commitSelection(); return true
        default:
            break
        }
        if event.modifierFlags.contains(.command), event.charactersIgnoringModifiers == "." {
            close()
            return true
        }
        return false
    }

    /// A click elsewhere keeps a day typed in the panel, as leaving the field does. Escape drops it.
    func close(keepingTyped: Bool = false) {
        guard let panelWindow = window, !isClosing else { return }
        isClosing = true
        if keepingTyped, let model, let typed = model.pendingTyped { model.onSelect(typed) }
        defer { isClosing = false }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        keyMonitor = nil
        localMonitor = nil
        globalMonitor = nil
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
        if let parent = parentWindow, panelWindow.parent != nil {
            parent.removeChildWindow(panelWindow)
        }
        panelWindow.orderOut(nil)
        panelWindow.contentView = nil
        let restoreParent = parentWindow
        let shouldRestore = parentWasKey && restoreParent?.isVisible == true && !(restoreParent?.isKeyWindow ?? true)
        window = nil
        model = nil
        hostingView = nil
        parentWindow = nil
        parentWasKey = false
        if shouldRestore { restoreParent?.makeKey() }
        // The field only commits typed text while its calendar is shut, so it has to hear about a
        // calendar that was dismissed without a choice too.
        let closed = onClose
        onClose = nil
        closed?()
    }
}

// MARK: - 6. DATE FIELD
/// What a field that is still being typed in says so far. Clicking a button leaves the caret in the
/// field, so a form that acts on a click asks for this instead of trusting the last committed date.
enum TranscriberTypedDate: Equatable {
    case readable(Date)
    case unreadable

    /// The typed date, or `committed` when nothing is being typed. Nil when it cannot be read.
    static func resolved(_ typed: TranscriberTypedDate?, committed: Date) -> Date? {
        switch typed {
        case nil: return committed
        case .readable(let date): return date
        case .unreadable: return nil
        }
    }
}

/// The closed date field: the date in the person's locale, editable by typing yyyy-MM-dd or the
/// locale form, with a calendar button that opens the custom calendar panel below it.
struct TranscriberDateField: View {
    let itemID: String
    var label: String? = nil
    @Binding var selection: Date
    var range: ClosedRange<Date>? = nil
    var width: CGFloat? = nil
    /// Takes the width of its form column instead of a fixed one.
    var fillsWidth = false
    var display: TranscriberDateDisplay = .medium
    /// The dates of other fields as wide as this one, so all of them write in one form: the longest
    /// that holds every one of these dates.
    var alongside: [Date] = []
    /// Draws the invalid edge for a form that already knows the date is wrong, such as an end
    /// before its start.
    var marksInvalid = false
    var locale: Locale = .autoupdatingCurrent
    var now: () -> Date = Date.init
    /// Told what the text says on every keystroke, and nil once the field shows its own date again.
    var onTyping: ((TranscriberTypedDate?) -> Void)? = nil
    @State private var text: String = ""
    @State private var isInvalid = false
    @State private var isOpen = false
    @State private var isHovering = false
    @State private var anchorModel = TranscriberMenuAnchorModel()
    @State private var formWidths: [TranscriberDateDisplay: CGFloat] = [:]
    @State private var textRoom: CGFloat = 0
    @FocusState private var isFocused: Bool
    @Environment(\.transcriberLooksEnabled) private var looksEnabled

    private var calendar: Calendar { TranscriberCalendarLogic.localeCalendar(locale) }

    /// The form of the date the field's width has room for.
    private var shownDisplay: TranscriberDateDisplay {
        // The text field keeps a little air beside its words.
        display.fitting(widths: formWidths, room: textRoom - TranscriberTheme.spacing4)
    }

    private func written(_ date: Date, as form: TranscriberDateDisplay) -> String {
        TranscriberCalendarLogic.formatField(date, calendar: calendar, locale: locale, display: form)
    }

    private func displayed(_ date: Date) -> String {
        written(date, as: shownDisplay)
    }

    private var corner: CGFloat {
        display.isBoxed ? TranscriberTheme.cornerMedium : rem(TranscriberMenuTriggerLayout.popUpCorner)
    }

    /// The edges of the shared field in a form, and the plain one of a pop-up button elsewhere.
    /// The closed field's plain edge is the button edge, and a disabled one wears the faint edge
    /// of every disabled field.
    private var edges: [(color: Color, width: CGFloat)] {
        guard looksEnabled else { return [(TranscriberTheme.listBorder, TranscriberTheme.hairline)] }
        let invalid = isInvalid || marksInvalid
        guard display.isBoxed else { return [(invalid ? TranscriberTheme.destructiveText : TranscriberTheme.surfaceBorder, 1)] }
        return TranscriberFieldStyle.edges(chrome: .boxed, isFocused: false, isInvalid: invalid)
    }

    private var resolvedWidth: CGFloat {
        width ?? 150
    }

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing4) {
            TextField("", text: $text)
                .textFieldStyle(.plain)
                .font(TranscriberTheme.callout())
                .foregroundStyle(TranscriberFieldStyle.ink(isPlaceholder: false, looksEnabled: looksEnabled))
                .focused($isFocused)
                .onSubmit { commitTyped() }
                .accessibilityLabel(label ?? "Date")
                // AppKit dims a disabled field's own text a second time, so the field draws the
                // words itself then and they take the one disabled ink.
                .opacity(looksEnabled ? 1 : 0)
                .overlay(alignment: .leading) {
                    if !looksEnabled {
                        Text(text)
                            .font(TranscriberTheme.callout())
                            .foregroundStyle(TranscriberFieldStyle.ink(isPlaceholder: false, looksEnabled: false))
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { textRoom = $0 }
                // Each form is measured unseen, so the choice between them needs no font arithmetic.
                .background(alignment: .leading) {
                    ZStack(alignment: .leading) {
                        ForEach(display.forms, id: \.self) { form in
                            // As wide as the widest date this form has to hold.
                            ZStack(alignment: .leading) {
                                ForEach(Array(([selection] + alongside).enumerated()), id: \.offset) { _, date in
                                    Text(written(date, as: form))
                                        .font(TranscriberTheme.callout())
                                        .lineLimit(1)
                                        .fixedSize()
                                }
                            }
                            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { formWidths[form] = $0 }
                        }
                    }
                    .hidden()
                    .accessibilityHidden(true)
                }
            Button(action: openCalendar) {
                TranscriberIcon(.calendarBlank, size: TranscriberTheme.glyphSmall)
                    .foregroundStyle(looksEnabled && (isOpen || isFocused)
                        ? TranscriberTheme.textSecondary : TranscriberTheme.textTertiary)
                    .frame(width: TranscriberDateFieldMetrics.calendarButton,
                           height: TranscriberDateFieldMetrics.calendarButton)
                    .contentShape(Rectangle())
            }
            // The field is the plate, so a disabled glyph draws no second box inside it.
            .buttonStyle(.transcriber(.quiet, disabledPlate: false))
            .accessibilityLabel("Choose \(label ?? "date") from a calendar")
        }
        .padding(.leading, TranscriberDateFieldMetrics.fieldLeadingInset)
        .padding(.trailing, TranscriberTheme.spacing6)
        .frame(width: fillsWidth ? nil : rem(resolvedWidth), height: rem(TranscriberMenuTriggerLayout.popUpHeight))
        .frame(maxWidth: fillsWidth ? .infinity : nil)
        .background {
            RoundedRectangle(cornerRadius: corner)
                .fill(looksEnabled && isHovering && !isFocused && !isOpen
                    ? TranscriberTheme.backgroundHover : TranscriberTheme.surfacePrimary)
        }
        .overlay {
            ForEach(Array(edges.enumerated()), id: \.offset) { _, edge in
                RoundedRectangle(cornerRadius: corner)
                    .strokeBorder(edge.color, lineWidth: edge.width)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .top) {
            if !display.isBoxed {
                RoundedRectangle(cornerRadius: corner)
                    .fill(TranscriberTheme.textPrimary.opacity(TranscriberListMetrics.topHighlightOpacity))
                    .frame(height: 1)
                    .padding(.horizontal, TranscriberDateFieldMetrics.highlightInset)
                    .allowsHitTesting(false)
            }
        }
        // Outside the field, so the edge of a wrong date stays in sight under the ring.
        .transcriberFocusRing(RoundedRectangle(cornerRadius: corner), isFocused: isFocused, showsForPointer: true)
        .transcriberMenuAnchor(anchorModel)
        .onHover { isHovering = $0 }
        .onAppear { text = displayed(selection) }
        .onChange(of: selection) { _, date in
            if !isFocused { text = displayed(date) }
        }
        // A second date beside this one, or a narrower column, asks for a shorter form while the
        // field is on screen.
        .onChange(of: shownDisplay) { _, _ in
            if !isFocused { text = displayed(selection) }
        }
        .onChange(of: isFocused) { _, focused in
            if !focused && !isOpen { commitTypedIfFocused() }
        }
        .onChange(of: text) { _, _ in
            isInvalid = false
            guard let onTyping else { return }
            onTyping(text == displayed(selection) ? nil
                : TranscriberCalendarLogic.parse(text, calendar: calendar, locale: locale)
                    .map { .readable(TranscriberCalendarLogic.clamped($0, to: range, calendar: calendar)) } ?? .unreadable)
        }
        .onDisappear { onTyping?(nil) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label ?? "Date")
        .accessibilityValue(written(selection, as: display))
    }

    private func commitTyped() {
        guard let date = TranscriberCalendarLogic.parse(text, calendar: calendar, locale: locale) else {
            isInvalid = true
            return
        }
        let clamped = TranscriberCalendarLogic.clamped(date, to: range, calendar: calendar)
        selection = clamped
        text = displayed(clamped)
        isInvalid = false
        onTyping?(nil)
    }

    private func commitTypedIfFocused() {
        if let date = TranscriberCalendarLogic.parse(text, calendar: calendar, locale: locale) {
            let clamped = TranscriberCalendarLogic.clamped(date, to: range, calendar: calendar)
            if clamped != selection { selection = clamped }
            text = displayed(selection)
            isInvalid = false
        } else {
            text = displayed(selection)
            isInvalid = false
        }
        onTyping?(nil)
    }

    private func openCalendar() {
        // The calendar opens on the day typed beside it, not on the one before it.
        commitTypedIfFocused()
        isOpen = true
        TranscriberDatePanelHost.shared.present(selection: selection, range: range, locale: locale,
                                           anchor: .list(trigger: anchorModel.screenFrame),
                                           parent: anchorModel.window, onClose: { isOpen = false }) { [self] date in
            selection = date
            text = displayed(date)
            isOpen = false
        }
    }
}

// MARK: - 7. GALLERY STATES
/// The boxed field focused and with a wrong date, for the date field's gallery.
struct TranscriberDateFieldStateGallery: View {
    let date: Date
    var locale: Locale = .autoupdatingCurrent

    var body: some View {
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            field("focused").environment(\.transcriberForcedInteractionState, .focused)
            field("invalid", marksInvalid: true)
        }
    }

    private func field(_ state: String, marksInvalid: Bool = false) -> some View {
        TranscriberDateField(itemID: "gallery-date-\(state)", label: "Start date", selection: .constant(date),
                             width: 220, display: .weekday, marksInvalid: marksInvalid, locale: locale, now: { date })
    }
}

// MARK: - 8. TRANSCRIBER DATE FIELD METRICS
/// Local lengths for the calendar panel, day grid and date field. The theme applies the window
/// zoom when it builds a font or reads a length, while the highlight inset stays one point so it
/// matches the hairline it offsets.
private enum TranscriberDateFieldMetrics {
    static let highlightInset: CGFloat = 1

    static var dayGridSpacing: CGFloat { TranscriberTheme.spacing2 }
    static var panelCorner: CGFloat { rem(12) }
    static var fieldLeadingInset: CGFloat { TranscriberTheme.spacing10 }
    /// The least square a pointer target may have, inside the closed field's height.
    static var calendarButton: CGFloat { rem(24) }
    static var dayColumnWidth: CGFloat { rem(28) }
    static var weekdayRowHeight: CGFloat { rem(20) }
    static var panelWidth: CGFloat { rem(252) }
    /// The least height the floating calendar is placed with.
    static var minimumPanelHeight: CGFloat { rem(300) }
}
