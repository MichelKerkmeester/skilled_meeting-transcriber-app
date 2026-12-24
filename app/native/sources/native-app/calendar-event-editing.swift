// ───────────────────────────────────────────────────────────────
// MODULE: Calendar Event Editing
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/EventEditing.swift lines 14-474
import AppKit
import Foundation
import Observation
import SwiftUI

enum CalendarEventEditingMode: Equatable {
    case detail
    case edit
    case confirmDelete
}

enum CalendarEditingCopy {
    static let writeNotConsented = "Allow editing for this calendar account in Settings > Meetings first."
    static let viewOnly = "View only. Allow editing in Settings > Meetings to change events."
}

enum CalendarEventDateFormatting {
    static func day(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .omitted)
    }

    static func timeRange(_ start: Date, _ end: Date) -> String {
        let from = start.formatted(date: .omitted, time: .shortened)
        let to = end.formatted(date: .omitted, time: .shortened)
        return "\(from) to \(to)"
    }
}

/// What an event form says when a typed date or time cannot be read.
enum CalendarTypedCopy {
    static let unreadable = "Enter a time such as 14:30 and a date such as 2026-12-18."
}

/// The dates and times still being typed. A button does not take the caret out of a field, so
/// saving reads these instead of waiting for a field to hand its text over.
struct CalendarTypedDates: Equatable {
    var startDay: TranscriberTypedDate?
    var endDay: TranscriberTypedDate?
    var startTime: TranscriberTypedDate?
    var endTime: TranscriberTypedDate?

    /// The draft with everything typed in it, or nil when a part of it cannot be read.
    func applied(to draft: CalendarEventDraft) -> CalendarEventDraft? {
        let times = draft.isAllDay ? [] : [startTime, endTime]
        guard !([startDay, endDay] + times).contains(.unreadable) else { return nil }
        var draft = draft
        if case .readable(let day) = startDay {
            draft.moveStart(to: CalendarTimeEntry.date(on: day, keepingTimeOf: draft.start))
        }
        if case .readable(let time) = startTime, !draft.isAllDay {
            draft.moveStart(to: CalendarTimeEntry.date(on: draft.start, keepingTimeOf: time))
        }
        if case .readable(let day) = endDay {
            draft.end = CalendarTimeEntry.date(on: day, keepingTimeOf: draft.end)
        }
        if case .readable(let time) = endTime, !draft.isAllDay {
            draft.end = CalendarTimeEntry.date(on: draft.end, keepingTimeOf: time)
        }
        return draft
    }
}

extension CalendarTypedDates {
    /// The end is not after the start, counting what is still being typed. The form says so from
    /// the same answer that turns its button off, so the button is never off without a reason.
    func endsTooEarly(in draft: CalendarEventDraft) -> Bool {
        applied(to: draft).map { !$0.isValid } ?? false
    }
}

/// What an event form did to the calendar, so the lists beside it need not wait for a refresh.
enum CalendarEventChange: Equatable {
    case saved(UnifiedCalendarEvent?)
    case deleted(UnifiedCalendarEvent)
}

/// The state of one event's detail, edit and confirm-delete views.
@MainActor
@Observable
final class CalendarEventEditorModel {
    let event: UnifiedCalendarEvent
    let calendar: CalendarAccountCalendar
    let account: CalendarAccount
    let client: any CalendarEventEditingClient
    let isWriteConsented: Bool

    var mode: CalendarEventEditingMode = .detail
    var draft: CalendarEventDraft
    var typed = CalendarTypedDates()
    /// A save was refused because typed text could not be read.
    var refusedTyping = false
    var onChange: (CalendarEventChange) -> Void = { _ in }
    var updatedEvent: UnifiedCalendarEvent?
    var busy = false
    var error: String?
    var didDelete = false
    var showsAllGuests = false

    init(
        event: UnifiedCalendarEvent,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount,
        client: any CalendarEventEditingClient,
        isWriteConsented: Bool
    ) {
        self.event = event
        self.calendar = calendar
        self.account = account
        self.client = client
        self.isWriteConsented = isWriteConsented
        self.draft = CalendarEventDraft(event)
    }

    var currentEvent: UnifiedCalendarEvent { updatedEvent ?? event }
    var canEdit: Bool { isWriteConsented }
    var showsEditActions: Bool { isWriteConsented && event.canModify }
    var showsDeleteAction: Bool { showsEditActions }
    var showsRSVP: Bool { isWriteConsented && event.myResponse != nil }
    /// Text that cannot be read keeps Save on, because pressing it is what says so.
    var canSave: Bool { !typed.endsTooEarly(in: draft) }

    func startEditing() {
        guard showsEditActions else { return }
        draft = CalendarEventDraft(currentEvent)
        typed = CalendarTypedDates()
        refusedTyping = false
        error = nil
        mode = .edit
    }

    func cancelEditing() {
        error = nil
        mode = .detail
    }

    func requestDelete() {
        guard showsDeleteAction else { return }
        error = nil
        mode = .confirmDelete
    }

    func cancelDelete() {
        error = nil
        mode = .detail
    }

    func save() async {
        guard isWriteConsented else {
            error = CalendarEditingCopy.writeNotConsented
            return
        }
        guard let whole = typed.applied(to: draft) else {
            refusedTyping = true
            return
        }
        guard whole.isValid else { return }
        draft = whole
        typed = CalendarTypedDates()
        refusedTyping = false
        busy = true
        error = nil
        defer { busy = false }
        do {
            let updated = try await client.update(currentEvent, with: draft, calendar: calendar, account: account)
            if let updated { updatedEvent = updated }
            mode = .detail
            onChange(.saved(updated))
        } catch {
            self.error = error.localizedDescription
        }
    }

    func delete(notify: Bool = false) async {
        guard isWriteConsented else {
            error = CalendarEditingCopy.writeNotConsented
            return
        }
        busy = true
        error = nil
        defer { busy = false }
        do {
            try await client.delete(event, notify: notify, account: account)
            didDelete = true
            onChange(.deleted(event))
        } catch {
            self.error = error.localizedDescription
        }
    }

    func respond(_ response: CalendarEventResponse) async {
        guard isWriteConsented else {
            error = CalendarEditingCopy.writeNotConsented
            return
        }
        guard response != currentEvent.myResponse else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            let updated = try await client.respond(currentEvent, response, calendar: calendar, account: account)
            if let updated { updatedEvent = updated }
            onChange(.saved(updated))
        } catch {
            self.error = error.localizedDescription
        }
    }
}

/// The state of the new-event form and its calendar target picker.
@MainActor
@Observable
final class CalendarNewEventModel {
    let day: Date
    let targets: [CalendarEventWriteTarget]
    let client: any CalendarEventEditingClient
    let isWriteConsented: Bool

    var draft: CalendarEventDraft
    var typed = CalendarTypedDates()
    var refusedTyping = false
    var onChange: (CalendarEventChange) -> Void = { _ in }
    var selectedTargetIndex = 0
    var createdEvent: UnifiedCalendarEvent?
    var busy = false
    var error: String?
    var finished = false

    init(
        day: Date,
        targets: [CalendarEventWriteTarget],
        client: any CalendarEventEditingClient,
        isWriteConsented: Bool,
        now: Date = Date()
    ) {
        self.day = day
        self.targets = targets.filter {
            $0.account.isEnabled && $0.calendar.canWrite && $0.calendar.accountID == $0.account.id
                && !$0.calendar.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        self.client = client
        self.isWriteConsented = isWriteConsented
        self.draft = CalendarEventDraft.new(on: day, now: now)
    }

    var selectedTarget: CalendarEventWriteTarget? {
        if targets.indices.contains(selectedTargetIndex) { return targets[selectedTargetIndex] }
        return nil
    }

    var canCreate: Bool {
        isWriteConsented && selectedTarget != nil && !typed.endsTooEarly(in: draft) && !busy
    }

    func create() async {
        guard !busy, !finished else { return }
        guard isWriteConsented else {
            error = CalendarEditingCopy.writeNotConsented
            return
        }
        guard let target = selectedTarget else {
            error = "No writable calendar is available."
            return
        }
        guard let whole = typed.applied(to: draft) else {
            refusedTyping = true
            return
        }
        guard whole.isValid else {
            error = "The event needs a valid time range."
            return
        }
        draft = whole
        typed = CalendarTypedDates()
        refusedTyping = false
        busy = true
        error = nil
        defer { busy = false }
        do {
            createdEvent = try await client.create(draft, in: target.calendar, account: target.account)
            finished = true
            onChange(.saved(createdEvent))
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Event popover

/// The lengths of the event forms that no shared metric names.
private enum CalendarEventFormMetrics {
    /// A form in a popover of its own. An inline one takes its card's width.
    static var popoverWidth: CGFloat { rem(340) }
    /// The column of glyphs beside the lines of an event's details.
    static var glyphColumn: CGFloat { rem(16) }
}

/// An event's details, with answering, editing and deleting only when the account consented to
/// write access and the provider says the event can be changed.
struct CalendarEventPopover: View {
    @Bindable var model: CalendarEventEditorModel
    var dismiss: () -> Void = {}
    var onClose: () -> Void = {}
    var inline = false

    var body: some View {
        TranscriberCard(style: .raised, inset: TranscriberTheme.spacing16) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                switch model.mode {
                case .detail, .confirmDelete:
                    details
                case .edit:
                    editor
                }
                if let error = model.error, model.mode != .edit {
                    TranscriberNotice(style: .warning, message: error)
                }
                if inline && model.mode != .edit {
                    CalendarFormFooter {
                        Button(action: dismiss) { TranscriberButtonLabel("Close") }
                            .buttonStyle(.transcriber(.secondary, size: .regular))
                            .keyboardShortcut(.cancelAction)
                    }
                }
            }
            .font(TranscriberTheme.callout())
            .frame(width: inline ? nil : CalendarEventFormMetrics.popoverWidth, alignment: .leading)
            .frame(maxWidth: inline ? .infinity : nil, alignment: .leading)
            .disabled(model.busy)
        }
    }

    @ViewBuilder
    private var details: some View {
        let event = model.currentEvent
        Text(event.title)
            .font(TranscriberTheme.headline())
            .strikethrough(event.isDeclined)
            .fixedSize(horizontal: false, vertical: true)
        detailLine(
            .clock,
            event.isAllDay
                ? "\(CalendarEventDateFormatting.day(event.startDate)) · All day"
                : "\(CalendarEventDateFormatting.day(event.startDate)) · \(CalendarEventDateFormatting.timeRange(event.startDate, event.endDate))"
        )
        if event.isRecurring {
            detailLine(.clockClockwise, "Repeats")
        }
        if let name = event.calendarName {
            detailLine(.calendarBlank, name)
        }
        if let location = event.location {
            detailLine(.pushPinSimple, location)
        }
        if let notes = event.notes {
            detailLine(.textAlignLeft, notes)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .lineLimit(4)
        }
        if !event.guests.isEmpty {
            guestList(event)
        }
        if model.showsRSVP {
            rsvp(event)
        }
        if model.mode == .confirmDelete {
            deleteConfirmation(event)
        } else {
            actions(event)
        }
        if !model.isWriteConsented {
            Text(CalendarEditingCopy.viewOnly)
                .font(TranscriberTheme.caption())
                .foregroundStyle(TranscriberTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func detailLine(_ icon: TranscriberPhosphorName, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
            TranscriberIcon(icon, size: TranscriberTheme.glyphSmall)
                .foregroundStyle(TranscriberTheme.textSecondary)
                .frame(width: CalendarEventFormMetrics.glyphColumn)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func guestList(_ event: UnifiedCalendarEvent) -> some View {
        let shown = model.showsAllGuests ? event.guests : Array(event.guests.prefix(6))
        return VStack(alignment: .leading, spacing: TranscriberTheme.spacing4) {
            detailLine(.users, event.guests.count == 1 ? "1 guest" : "\(event.guests.count) guests")
            ForEach(shown) { guest in
                HStack(spacing: TranscriberTheme.spacing6) {
                    TranscriberIcon(guestIcon(guest.response), size: TranscriberTheme.glyphSmall, weight: .state)
                        .foregroundStyle(guestColor(guest.response))
                        .frame(width: CalendarEventFormMetrics.glyphColumn)
                    Text(guest.isSelf ? "\(guest.displayName) (you)" : guest.displayName)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if guest.isOrganizer {
                        Text("organizer")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                    if guest.isOptional {
                        Text("optional")
                            .font(TranscriberTheme.caption())
                            .foregroundStyle(TranscriberTheme.textSecondary)
                    }
                }
            }
            if event.guests.count > shown.count {
                Button { model.showsAllGuests = true } label: {
                    TranscriberButtonLabel("Show all \(event.guests.count)")
                }
                .buttonStyle(.transcriber(.quiet, size: .regular))
                .accessibilityLabel("Show all \(event.guests.count) guests")
            }
        }
    }

    private func guestIcon(_ response: CalendarEventResponse) -> TranscriberPhosphorName {
        switch response {
        case .accepted: return .check
        case .tentative: return .question
        case .declined: return .x
        case .needsAction: return .minusCircle
        }
    }

    private func guestColor(_ response: CalendarEventResponse) -> Color {
        switch response {
        case .accepted: return TranscriberTheme.successText
        case .tentative: return TranscriberTheme.warningText
        case .declined: return TranscriberTheme.destructiveText
        case .needsAction: return TranscriberTheme.textSecondary
        }
    }

    /// "Going?" with Yes, Maybe and No.
    private func rsvp(_ event: UnifiedCalendarEvent) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Text("Going?")
                .foregroundStyle(TranscriberTheme.textSecondary)
            Spacer()
            ForEach(
                [(CalendarEventResponse.accepted, "Yes"), (.tentative, "Maybe"), (.declined, "No")],
                id: \.0
            ) { response, label in
                let isCurrent = event.myResponse == response
                Button { Task { await model.respond(response) } } label: { TranscriberButtonLabel(label) }
                .buttonStyle(.transcriber(isCurrent ? .primary : .secondary, size: .regular))
                .accessibilityAddTraits(isCurrent ? .isSelected : [])
            }
        }
        .padding(.top, TranscriberTheme.spacing4)
    }

    private func actions(_ event: UnifiedCalendarEvent) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            if let joinURL = event.joinLink() {
                Button {
                    NSWorkspace.shared.open(joinURL)
                    onClose()
                } label: { TranscriberButtonLabel("Join") }
                .buttonStyle(.transcriber(.primary, size: .regular))
            }
            if let link = event.htmlLink {
                Button {
                    NSWorkspace.shared.open(link)
                    onClose()
                } label: {
                    TranscriberIcon(.arrowSquareOut, size: TranscriberTheme.glyphSmall)
                }
                .buttonStyle(.transcriberIcon(size: .compact, tone: .quiet))
                .accessibilityLabel(event.source == .microsoftCalendar ? "Open in Outlook" : "Open in Google Calendar")
            }
            Spacer()
            if model.showsEditActions {
                Button {
                    model.startEditing()
                } label: {
                    TranscriberIcon(.pencilSimple, size: TranscriberTheme.glyphSmall)
                }
                .buttonStyle(.transcriberIcon(size: .compact, tone: .quiet))
                .accessibilityLabel("Edit")
                .help("Edit")
                Button {
                    model.requestDelete()
                } label: {
                    TranscriberIcon(.trash, size: TranscriberTheme.glyphSmall)
                }
                .buttonStyle(.transcriberIcon(size: .compact, tone: .quiet))
                .accessibilityLabel("Delete")
                .help("Delete")
            }
        }
        .padding(.top, TranscriberTheme.spacing4)
    }

    private func deleteConfirmation(_ event: UnifiedCalendarEvent) -> some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Text(event.isRecurring ? "Delete this occurrence?" : "Delete this event?")
            Spacer()
            Button { model.cancelDelete() } label: { TranscriberButtonLabel("Cancel") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
            Button(role: .destructive) { Task { await model.delete(notify: false) } } label: {
                TranscriberButtonLabel("Delete")
            }
            .buttonStyle(.transcriber(.destructive, size: .regular))
        }
    }

    @ViewBuilder
    private var editor: some View {
        CalendarFormHeader(title: "Edit event", detail: "\(model.account.provider.name) · Can edit")
        CalendarEventForm(
            draft: $model.draft,
            typed: $model.typed,
            refusedTyping: $model.refusedTyping,
            targets: [CalendarEventWriteTarget(account: model.account, calendar: model.calendar)],
            selectedTargetIndex: .constant(0),
            isRecurring: model.event.isRecurring,
            meetingLinkLabel: nil
        )
        if let error = model.error {
            TranscriberNotice(style: .warning,
                              message: "\(model.account.provider.name) couldn't save this edit. Your changes are still here.",
                              detail: error)
        }
        CalendarFormFooter {
            Button {
                if inline { dismiss() } else { model.cancelEditing() }
            } label: { TranscriberButtonLabel("Cancel") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
                .keyboardShortcut(.cancelAction)
            Button {
                Task {
                    await model.save()
                    if inline && model.mode == .detail { dismiss() }
                }
            } label: { TranscriberButtonLabel(model.error == nil ? "Save" : "Try again") }
                .buttonStyle(.transcriber(.primary, size: .regular))
                .disabled(!model.canSave)
        }
    }
}

// MARK: - New event

/// Creates an event when at least one account consented to write access.
struct CalendarNewEventPopover: View {
    @Bindable var model: CalendarNewEventModel
    var dismiss: () -> Void = {}
    var inline = false

    private var meetingLinkLabel: String? {
        guard let calendar = model.selectedTarget?.calendar else { return nil }
        switch model.selectedTarget?.account.provider {
        case .some(.apple): return nil
        case .some(.microsoft):
            switch calendar.onlineMeetingProvider {
            case "teamsForBusiness": return "Add Teams meeting"
            case "skypeForConsumer", "skypeForBusiness": return "Add Skype meeting"
            default: return nil
            }
        default:
            return "Add Google Meet"
        }
    }

    var body: some View {
        TranscriberCard(style: .raised, inset: TranscriberTheme.spacing16) {
            VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
                CalendarFormHeader(title: "New event",
                                   detail: model.selectedTarget.map { "\($0.account.provider.name) · Can edit" })
                if model.isWriteConsented && !model.targets.isEmpty {
                    CalendarEventForm(
                        draft: $model.draft,
                        typed: $model.typed,
                        refusedTyping: $model.refusedTyping,
                        targets: model.targets,
                        selectedTargetIndex: $model.selectedTargetIndex,
                        isRecurring: false,
                        meetingLinkLabel: meetingLinkLabel
                    )
                } else {
                    Text(model.isWriteConsented ? "No writable calendar is available." : CalendarEditingCopy.viewOnly)
                        .font(TranscriberTheme.caption())
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let error = model.error {
                    TranscriberNotice(style: .warning, message: "The event wasn't added. Your details are still here.", detail: error)
                }
                CalendarFormFooter {
                    Button(action: dismiss) { TranscriberButtonLabel("Cancel") }
                        .buttonStyle(.transcriber(.secondary, size: .regular))
                        .keyboardShortcut(.cancelAction)
                    Button { Task { await model.create() } } label: {
                        TranscriberButtonLabel(model.selectedTarget.map { "Add to \($0.calendar.displayName)" } ?? "Add event")
                    }
                    .buttonStyle(.transcriber(.primary, size: .regular))
                    .disabled(!model.canCreate)
                }
            }
            .font(TranscriberTheme.callout())
            .frame(width: inline ? nil : CalendarEventFormMetrics.popoverWidth, alignment: .leading)
            .frame(maxWidth: inline ? .infinity : nil, alignment: .leading)
            .disabled(model.busy)
        }
    }
}

// MARK: - Form

/// The title of an event form with the provider it writes to at the far end.
private struct CalendarFormHeader: View {
    let title: String
    let detail: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: TranscriberTheme.spacing8) {
            Text(title)
                .font(TranscriberTheme.headline())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: TranscriberTheme.spacing8)
            if let detail {
                Text(detail)
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
        CalendarCardRule()
    }
}

/// The closing rule and trailing buttons of an event form.
private struct CalendarFormFooter<Buttons: View>: View {
    @ViewBuilder let buttons: Buttons

    var body: some View {
        CalendarCardRule()
        HStack(spacing: TranscriberTheme.spacing8) {
            Spacer(minLength: 0)
            buttons
        }
    }
}

struct CalendarField: View {
    let placeholder: String
    @Binding var text: String
    var axis: Axis = .horizontal
    var accessibilityLabel: String? = nil
    var onSubmit: () -> Void = {}
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField("", text: $text, axis: axis)
            .textFieldStyle(.plain)
            .focused($isFocused)
            .onSubmit(onSubmit)
            .transcriberField(placeholder, value: text, isFocused: isFocused, accessibilityLabel: accessibilityLabel ?? placeholder)
    }
}

/// Reads and writes the clock part of a date, for a field that a person types a time into.
enum CalendarTimeEntry {
    /// Accepts "9", "9:30", "0930", "14.30" and "2:30 pm". Nil for anything that is not a time.
    static func parse(_ text: String) -> (hour: Int, minute: Int)? {
        var rest = text.lowercased().filter { !$0.isWhitespace }
        rest = rest.replacingOccurrences(of: "a.m.", with: "am").replacingOccurrences(of: "p.m.", with: "pm")
        var afternoon: Bool?
        if rest.hasSuffix("am") || rest.hasSuffix("pm") {
            afternoon = rest.hasSuffix("pm")
            rest.removeLast(2)
        }
        let parts = rest.split(whereSeparator: { $0 == ":" || $0 == "." }).map(String.init)
        guard (1...2).contains(parts.count), parts.allSatisfy({ $0.allSatisfy { ("0"..."9").contains($0) } }) else { return nil }
        let hourText, minuteText: String
        if parts.count == 2 {
            (hourText, minuteText) = (parts[0], parts[1])
        } else {
            let digits = parts[0]
            (hourText, minuteText) = digits.count > 2 ? (String(digits.dropLast(2)), String(digits.suffix(2))) : (digits, "00")
        }
        guard hourText.count <= 2, minuteText.count == 2, var hour = Int(hourText), let minute = Int(minuteText),
              (0..<60).contains(minute) else { return nil }
        if let afternoon {
            guard (1...12).contains(hour) else { return nil }
            hour = hour % 12 + (afternoon ? 12 : 0)
        }
        return (0..<24).contains(hour) ? (hour, minute) : nil
    }

    /// The time as the field writes it: the reader's short form, with the leading zero a 24 hour
    /// clock takes, so it reads as the clocks and the calendar rows beside it do.
    static func text(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    static func date(_ date: Date, at time: (hour: Int, minute: Int), calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: date) ?? date
    }

    /// `day` with the clock time of `time`, so choosing another day never moves the hour.
    static func date(on day: Date, keepingTimeOf time: Date, calendar: Calendar = .current) -> Date {
        let clock = calendar.dateComponents([.hour, .minute], from: time)
        return date(day, at: (clock.hour ?? 0, clock.minute ?? 0), calendar: calendar)
    }
}

/// A typed clock time. What cannot be read keeps the last time and marks the field. The countdown
/// widget asks for its time with it too.
struct CalendarTimeField: View {
    let label: String
    @Binding var date: Date
    @Binding var typed: TranscriberTypedDate?
    @State private var text = ""
    @State private var isInvalid = false
    @FocusState private var isFocused: Bool

    private var shown: String { CalendarTimeEntry.text(date) }

    var body: some View {
        TextField("", text: $text)
            .textFieldStyle(.plain)
            .focused($isFocused)
            .onSubmit(commit)
            .transcriberField("Time", value: isFocused || isInvalid ? text : shown, isFocused: isFocused,
                              isInvalid: isInvalid, accessibilityLabel: label)
            .frame(width: CalendarCardMetrics.timeWidth)
            .onAppear { text = shown }
            .onChange(of: date) { _, _ in if !isFocused { text = shown } }
            .onChange(of: isFocused) { _, focused in if !focused { commit() } }
            .onChange(of: text) { _, _ in
                isInvalid = false
                report()
            }
            .onDisappear { typed = nil }
    }

    private func report() {
        typed = text == shown ? nil
            : CalendarTimeEntry.parse(text).map { .readable(CalendarTimeEntry.date(date, at: $0)) } ?? .unreadable
    }

    private func commit() {
        guard let time = CalendarTimeEntry.parse(text) else {
            isInvalid = true
            return
        }
        isInvalid = false
        // Leaving a field that was only looked at must not move the event by its seconds.
        let now = Calendar.current.dateComponents([.hour, .minute], from: date)
        if now.hour != time.hour || now.minute != time.minute { date = CalendarTimeEntry.date(date, at: time) }
        text = shown
        typed = nil
    }
}

/// The labelled rows of an event: calendar, title, date, time, place, notes and, for a new
/// event, the provider's meeting link.
private struct CalendarEventForm: View {
    @Binding var draft: CalendarEventDraft
    @Binding var typed: CalendarTypedDates
    @Binding var refusedTyping: Bool
    let targets: [CalendarEventWriteTarget]
    @Binding var selectedTargetIndex: Int
    let isRecurring: Bool
    let meetingLinkLabel: String?
    @State private var asksEndDate = false
    @State private var width: CGFloat = 0

    private var showsEndDate: Bool {
        asksEndDate || draft.isAllDay || !Calendar.current.isDate(draft.start, inSameDayAs: draft.end)
    }

    /// The room beside the labels. Until it is measured the wide form stands.
    private func fits(_ least: CGFloat) -> Bool {
        width == 0 || width - CalendarCardMetrics.formLabelWidth - CalendarCardMetrics.formLabelGap >= least
    }

    var body: some View {
        // One start field for every form, so a form that turns narrow keeps what is being typed in it.
        let sharesDateRow = fits(CalendarCardMetrics.twoDatesWidth)
        let sharesTimeRow = fits(CalendarCardMetrics.timeRowWidth)
        let dateRow = sharesDateRow ? AnyLayout(HStackLayout(spacing: TranscriberTheme.spacing8))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: TranscriberTheme.spacing8))
        VStack(alignment: .leading, spacing: TranscriberTheme.spacing12) {
            CalendarFormRow(label: "Calendar") {
                if targets.count == 1, let target = targets.first {
                    Text("\(target.calendar.displayName) · \(target.account.email)")
                        .foregroundStyle(TranscriberTheme.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        // The one calendar stands in the box of the fields under it, with a quieter
                        // edge, because there is nothing to choose.
                        .padding(.horizontal, TranscriberTheme.spacing8)
                        .frame(maxWidth: .infinity, minHeight: TranscriberTheme.controlHeight, alignment: .leading)
                        .background(TranscriberTheme.backgroundRaised, in: RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium))
                        .overlay(RoundedRectangle(cornerRadius: TranscriberTheme.cornerMedium)
                            .strokeBorder(TranscriberTheme.surfaceBorder, lineWidth: TranscriberTheme.hairline))
                } else {
                    TranscriberPopUpButton(
                        itemID: "calendar-event.calendar",
                        label: "Calendar",
                        choices: targets.enumerated().map { index, target in
                            TranscriberAction(id: "target-\(index)", title: "\(target.calendar.displayName) · \(target.account.email)", symbol: "")
                        },
                        selectedIndex: selectedTargetIndex,
                        isFormField: true
                    ) { index in
                        selectedTargetIndex = index
                    }
                }
            }
            CalendarFormRow(label: "Title") { CalendarField(placeholder: "Title", text: $draft.title) }
            CalendarFormRow(label: "Date") {
                dateRow {
                    dateField("Start date", start, typed: $typed.startDay, itemID: "calendar-event.start",
                              alongside: showsEndDate ? [draft.end] : [])
                    if !showsEndDate {
                        Button { asksEndDate = true } label: { TranscriberButtonLabel("Add end date") }
                            .buttonStyle(.transcriber(.secondary, size: .regular))
                            .fixedSize()
                    } else if sharesDateRow {
                        Text("to").foregroundStyle(TranscriberTheme.textSecondary)
                        endDateField
                    }
                }
            }
            if showsEndDate, !sharesDateRow {
                CalendarFormRow(label: "End date") { endDateField }
            }
            if !draft.isAllDay || sharesTimeRow {
                CalendarFormRow(label: "Time") {
                    VStack(alignment: .leading, spacing: TranscriberTheme.spacing8) {
                        HStack(spacing: TranscriberTheme.spacing8) {
                            if !draft.isAllDay {
                                CalendarTimeField(label: "Start time", date: start, typed: $typed.startTime)
                                Text("to").foregroundStyle(TranscriberTheme.textSecondary)
                                CalendarTimeField(label: "End time", date: $draft.end, typed: $typed.endTime)
                                if sharesTimeRow {
                                    zoneNameText
                                }
                            }
                            Spacer(minLength: 0)
                            if sharesTimeRow {
                                Text("All day")
                                    .foregroundStyle(TranscriberTheme.textSecondary)
                                    .fixedSize()
                                allDaySwitch
                            }
                        }
                        // A row too narrow for the zone beside the times puts it on its own line
                        // under them, as the end date and All day already wrap, so nothing clips.
                        if !draft.isAllDay, !sharesTimeRow {
                            zoneNameText
                        }
                    }
                }
            }
            if !sharesTimeRow {
                CalendarFormRow(label: "All day") {
                    Spacer(minLength: 0)
                    allDaySwitch
                }
            }
            if refusedTyping {
                TranscriberNotice(style: .warning, message: CalendarTypedCopy.unreadable)
            } else if typed.endsTooEarly(in: draft) {
                TranscriberNotice(style: .warning, message: "The end must be after the start.")
            }
            CalendarFormRow(label: "Location") { CalendarField(placeholder: "Add a place", text: $draft.location, accessibilityLabel: "Location") }
            CalendarFormRow(label: "Notes") { CalendarField(placeholder: "Add notes", text: $draft.notes, axis: .vertical, accessibilityLabel: "Notes") }
            if let meetingLinkLabel {
                CalendarFormRow(label: "Meeting link") {
                    Toggle(meetingLinkLabel, isOn: $draft.addMeet)
                        .labelsHidden()
                        .toggleStyle(.transcriberSwitch)
                    Text(meetingLinkLabel).foregroundStyle(TranscriberTheme.textSecondary)
                }
            }
            if isRecurring {
                Text("Changes only this occurrence.")
                    .font(TranscriberTheme.caption())
                    .foregroundStyle(TranscriberTheme.textSecondary)
            }
        }
        // No row may widen what is measured here, or a form that is too wide would never turn narrow.
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .onChange(of: typed) { _, _ in refusedTyping = false }
    }

    private var endDateField: some View {
        dateField("End date", $draft.end, typed: $typed.endDay, itemID: "calendar-event.end", alongside: [draft.start])
    }

    private var allDaySwitch: some View {
        Toggle("All day", isOn: $draft.isAllDay)
            .labelsHidden()
            .toggleStyle(.transcriberSwitch)
    }

    private var start: Binding<Date> {
        Binding(get: { draft.start }, set: { if $0 != draft.start { draft.moveStart(to: $0) } })
    }

    /// "Amsterdam", so the times never leave their zone in doubt.
    private static var zoneName: String {
        let last = TimeZone.current.identifier.split(separator: "/").last.map(String.init) ?? TimeZone.current.identifier
        return last.replacingOccurrences(of: "_", with: " ")
    }

    private var zoneNameText: some View {
        Text(Self.zoneName)
            .font(TranscriberTheme.caption())
            .foregroundStyle(TranscriberTheme.textSecondary)
            .lineLimit(1)
            .help(TimeZone.current.localizedName(for: .generic, locale: .current) ?? Self.zoneName)
    }

    /// The long form, which the field itself shortens only where its width cannot hold it. The two
    /// dates of an event share a width, so each also measures the other and they read alike.
    private func dateField(_ title: String, _ date: Binding<Date>, typed: Binding<TranscriberTypedDate?>, itemID: String,
                           alongside: [Date]) -> some View {
        TranscriberDateField(
            itemID: itemID, label: title,
            selection: Binding(
                get: { date.wrappedValue },
                set: { date.wrappedValue = CalendarTimeEntry.date(on: $0, keepingTimeOf: date.wrappedValue) }
            ),
            fillsWidth: true,
            display: .weekday,
            alongside: alongside,
            onTyping: { typed.wrappedValue = $0 }
        )
    }
}

// MARK: - Header button

/// The "+" action for a calendar header: a new event on `day`, shown only when write access is
/// consented.
struct CalendarNewEventButton: View {
    let isWriteConsented: Bool
    let day: () -> Date
    let targets: () -> [CalendarEventWriteTarget]
    let client: () -> any CalendarEventEditingClient
    var onOpen: (CalendarNewEventModel) -> Void

    var body: some View {
        Button {
            let model = CalendarNewEventModel(
                day: day(),
                targets: targets(),
                client: client(),
                isWriteConsented: isWriteConsented
            )
            onOpen(model)
        } label: {
            TranscriberButtonLabel("Add event", leading: .plus)
        }
        // Bordered, so the Find of the Settings page stays the one filled action on the surface.
        .buttonStyle(.transcriber(.secondary, size: .regular))
        .disabled(!isWriteConsented)
        .accessibilityLabel("New event")
        .help(isWriteConsented ? "New event" : "Allow editing on an account with a writable calendar to add events")
    }
}
