// ───────────────────────────────────────────────────────────────
// MODULE: Microsoft Calendar Client
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/GraphCalendarClient.swift lines 6-347
import Foundation
import TranscriberCore

/// The Microsoft Graph client for Outlook and Microsoft 365 calendars. The account loop hands
/// Microsoft accounts here; the write methods run only after that account consented to editing.
@MainActor
struct MicrosoftCalendarClient: CalendarEventEditingClient, CalendarEventLookupClient {
    let transport: CalendarHTTPTransport
    let tokenProvider: (CalendarAccount, Bool) async throws -> String
    let isWriteConsented: (CalendarAccount) -> Bool
    private let base = "https://graph.microsoft.com/v1.0"
    private static let eventFields = "id,iCalUId,subject,body,start,end,isAllDay,isCancelled,location,attendees,"
        + "organizer,isOrganizer,responseStatus,onlineMeeting,webLink,showAs,type,seriesMasterId"

    init(
        transport: @escaping CalendarHTTPTransport = CalendarHTTP.urlSession,
        tokenProvider: @escaping (CalendarAccount, Bool) async throws -> String,
        isWriteConsented: @escaping (CalendarAccount) -> Bool = { _ in false }
    ) {
        self.transport = transport
        self.tokenProvider = tokenProvider
        self.isWriteConsented = isWriteConsented
    }

    // MARK: Reading

    func fetch(
        _ account: CalendarAccount,
        range: DateInterval,
        isEnabled: (CalendarAccountCalendar) -> Bool
    ) async throws -> CalendarAccountFetchResult {
        let infos = try await fetchCalendars(account: account)
        var events: [UnifiedCalendarEvent] = []
        var errors: [String] = []
        var unread = Set<String>()
        for calendar in infos where isEnabled(calendar) {
            do {
                events += try await fetchEvents(calendar: calendar, range: range, account: account)
            } catch {
                errors.append(CalendarFetchError(calendar: calendar.displayName, underlying: error).localizedDescription)
                unread.insert(calendar.id)
            }
        }
        return CalendarAccountFetchResult(calendars: infos, events: events, errors: errors, unreadCalendarIDs: unread)
    }

    func fetchCalendars(account: CalendarAccount) async throws -> [CalendarAccountCalendar] {
        let list: MicrosoftGraphList<MicrosoftGraphCalendar> = try await get("\(base)/me/calendars?$top=200",
                                                                              account: account)
        return (list.value ?? [])
            .map { calendar in
                CalendarAccountCalendar(
                    id: calendar.id,
                    accountID: account.id,
                    name: calendar.name ?? calendar.id,
                    isPrimary: calendar.isDefaultCalendar == true,
                    colorHex: calendar.hexColor.flatMap { $0.isEmpty ? nil : $0 },
                    accessRole: calendar.canEdit == true ? "writer" : "reader",
                    onlineMeetingProvider: calendar.allowedOnlineMeetingProviders?.first { $0 != "unknown" }
                )
            }
            .sorted { ($0.isPrimary ? 0 : 1, $0.name.lowercased()) < ($1.isPrimary ? 0 : 1, $1.name.lowercased()) }
    }

    /// Every occurrence in `range` (calendarView expands recurring meetings), following Graph's pages.
    func fetchEvents(
        calendar: CalendarAccountCalendar,
        range: DateInterval,
        account: CalendarAccount
    ) async throws -> [UnifiedCalendarEvent] {
        let iso = ISO8601DateFormatter()
        var components = URLComponents(string: "\(base)/me/calendars/\(Self.pathEncode(calendar.id))/calendarView")!
        components.queryItems = [
            URLQueryItem(name: "startDateTime", value: iso.string(from: range.start)),
            URLQueryItem(name: "endDateTime", value: iso.string(from: range.end)),
            URLQueryItem(name: "$top", value: "250"),
            URLQueryItem(name: "$select", value: Self.eventFields),
        ]
        var next: String? = components.url!.absoluteString
        var events: [UnifiedCalendarEvent] = []
        while let url = next, events.count < 5000 {
            let page: MicrosoftGraphList<MicrosoftGraphEvent> = try await get(url, account: account)
            events += (page.value ?? []).compactMap {
                UnifiedCalendarEvent(msEvent: $0, calendar: calendar, accountEmail: account.email)
            }
            next = page.nextLink
        }
        return events
    }

    func current(
        _ event: UnifiedCalendarEvent,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        guard let id = event.providerEventID else { return nil }
        return try await self.event(id, calendar: calendar, account: account)
    }

    private func event(
        _ id: String,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        let event: MicrosoftGraphEvent = try await get(
            "\(base)/me/events/\(Self.pathEncode(id))?$select=\(Self.eventFields)",
            account: account
        )
        return UnifiedCalendarEvent(msEvent: event, calendar: calendar, accountEmail: account.email)
    }

    // MARK: Changing events

    func create(
        _ draft: CalendarEventDraft,
        in calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        try requireConsent(account)
        var body = draft.graphBody()
        if draft.addMeet, let provider = calendar.onlineMeetingProvider {
            body["isOnlineMeeting"] = true
            body["onlineMeetingProvider"] = provider
        }
        let data = try await send(
            "POST",
            "\(base)/me/calendars/\(Self.pathEncode(calendar.id))/events",
            body: body,
            account: account
        )
        return decodeEvent(data, calendar: calendar, account: account)
    }

    /// Graph tells guests about changes the organizer makes itself, so there is no notify choice here.
    func update(
        _ event: UnifiedCalendarEvent,
        with draft: CalendarEventDraft,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        try requireConsent(account)
        guard let id = event.providerEventID else {
            throw CalendarClientError.http(0, "This event can't be changed.", .microsoft)
        }
        // Notes are sent only when changed: Outlook keeps formatted (HTML) bodies, which plain text would flatten.
        let notesChanged = draft.notes != (event.notes ?? "")
        let data = try await send(
            "PATCH",
            "\(base)/me/events/\(Self.pathEncode(id))",
            body: draft.graphBody(includeNotes: notesChanged),
            account: account
        )
        return decodeEvent(data, calendar: calendar, account: account)
    }

    func delete(_ event: UnifiedCalendarEvent, notify: Bool, account: CalendarAccount) async throws {
        try requireConsent(account)
        guard let id = event.providerEventID else {
            throw CalendarClientError.http(0, "This event can't be deleted.", .microsoft)
        }
        if notify && event.isOrganizer && event.hasOtherGuests {
            try await send(
                "POST",
                "\(base)/me/events/\(Self.pathEncode(id))/cancel",
                body: ["comment": ""],
                account: account
            )
        } else {
            try await send("DELETE", "\(base)/me/events/\(Self.pathEncode(id))", body: nil, account: account)
        }
    }

    func respond(
        _ event: UnifiedCalendarEvent,
        _ response: CalendarEventResponse,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        try requireConsent(account)
        guard let id = event.providerEventID else {
            throw CalendarClientError.http(0, "This event can't be answered.", .microsoft)
        }
        let action: String
        switch response {
        case .accepted: action = "accept"
        case .tentative: action = "tentativelyAccept"
        case .declined: action = "decline"
        case .needsAction:
            throw CalendarClientError.http(0, "Outlook can't un-answer an invitation.", .microsoft)
        }
        try await send(
            "POST",
            "\(base)/me/events/\(Self.pathEncode(id))/\(action)",
            body: ["sendResponse": true],
            account: account
        )
        return try await self.event(id, calendar: calendar, account: account)
    }

    private func requireConsent(_ account: CalendarAccount) throws {
        guard isWriteConsented(account) else { throw CalendarClientError.writeNotConsented }
    }

    // MARK: HTTP

    private func decodeEvent(
        _ data: Data,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) -> UnifiedCalendarEvent? {
        guard !data.isEmpty,
              let event = try? JSONDecoder().decode(MicrosoftGraphEvent.self, from: data) else {
            return nil
        }
        return UnifiedCalendarEvent(msEvent: event, calendar: calendar, accountEmail: account.email)
    }

    private func request(
        _ method: String,
        _ url: String,
        body: [String: Any]?,
        account: CalendarAccount,
        retry: Bool = true
    ) async throws -> Data {
        guard let url = URL(string: url) else { throw CalendarClientError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if method == "GET" { request.timeoutInterval = CalendarHTTP.readTimeout }
        let token = try await tokenProvider(account, !retry)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        // Times in UTC and descriptions as plain text, whatever the mailbox's settings.
        request.setValue("outlook.timezone=\"UTC\", outlook.body-content-type=\"text\"", forHTTPHeaderField: "Prefer")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let response = try await transport(request)
        if response.statusCode == 401 && retry {
            return try await self.request(method, url.absoluteString, body: body, account: account, retry: false)
        }
        guard (200..<300).contains(response.statusCode) else {
            throw CalendarClientError.http(response.statusCode,
                                           String(data: response.data, encoding: .utf8) ?? "",
                                           .microsoft)
        }
        return response.data
    }

    private func get<T: Decodable>(_ url: String, account: CalendarAccount) async throws -> T {
        let data = try await request("GET", url, body: nil, account: account)
        return try JSONDecoder().decode(T.self, from: data)
    }

    @discardableResult
    private func send(
        _ method: String,
        _ url: String,
        body: [String: Any]?,
        account: CalendarAccount
    ) async throws -> Data {
        try await request(method, url, body: body, account: account)
    }

    private static func pathEncode(_ value: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}

// MARK: - Microsoft Graph shapes

struct MicrosoftGraphList<T: Decodable>: Decodable {
    let value: [T]?
    let nextLink: String?

    enum CodingKeys: String, CodingKey {
        case value
        case nextLink = "@odata.nextLink"
    }
}

struct MicrosoftGraphCalendar: Decodable {
    let id: String
    let name: String?
    let hexColor: String?
    let canEdit: Bool?
    let isDefaultCalendar: Bool?
    let allowedOnlineMeetingProviders: [String]?
}

struct MicrosoftGraphEvent: Decodable {
    struct When: Decodable {
        let dateTime: String?
        let timeZone: String?
    }

    struct Address: Decodable {
        let name: String?
        let address: String?
    }

    struct Status: Decodable {
        let response: String?
    }

    struct Attendee: Decodable {
        let emailAddress: Address?
        let status: Status?
        let type: String?
    }

    struct Organizer: Decodable {
        let emailAddress: Address?
    }

    struct Body: Decodable {
        let content: String?
    }

    struct Location: Decodable {
        let displayName: String?
    }

    struct Online: Decodable {
        let joinUrl: String?
    }

    let id: String?
    let iCalUId: String?
    let subject: String?
    let body: Body?
    let start: When?
    let end: When?
    let isAllDay: Bool?
    let isCancelled: Bool?
    let location: Location?
    let attendees: [Attendee]?
    let organizer: Organizer?
    let isOrganizer: Bool?
    let responseStatus: Status?
    let onlineMeeting: Online?
    let webLink: String?
    let showAs: String?
    let type: String?
    let seriesMasterId: String?
}

extension CalendarEventResponse {
    init(graph: String?) {
        switch graph {
        case "accepted", "organizer": self = .accepted
        case "tentativelyAccepted": self = .tentative
        case "declined": self = .declined
        default: self = .needsAction
        }
    }
}

extension UnifiedCalendarEvent {
    /// Graph's UTC times look like "2026-11-05T14:00:00.0000000" (no zone suffix).
    private static func graphDate(_ value: String?) -> Date? {
        guard let value else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return formatter.date(from: String(value.prefix(19)))
    }

    /// An all-day event's date as local midnight (Graph gives all-day events as midnight-to-midnight).
    private static func graphDay(_ value: String?) -> Date? {
        guard let value else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: String(value.prefix(10)))
    }

    /// Returns nil for cancelled events. `accountEmail` tells which guest is me.
    init?(msEvent event: MicrosoftGraphEvent, calendar: CalendarAccountCalendar, accountEmail: String) {
        guard event.isCancelled != true else { return nil }
        let me = accountEmail.lowercased()
        let isOrganizer = event.isOrganizer ?? false
        let organizerEmail = event.organizer?.emailAddress?.address

        var guests: [CalendarEventGuest] = (event.attendees ?? []).filter { $0.type != "resource" }.compactMap { attendee in
            guard let email = attendee.emailAddress?.address else { return nil }
            let name = attendee.emailAddress?.name.flatMap { $0.isEmpty || $0 == email ? nil : $0 }
            return CalendarEventGuest(
                email: email,
                name: name,
                response: CalendarEventResponse(graph: attendee.status?.response),
                isSelf: email.lowercased() == me,
                isOrganizer: email.lowercased() == organizerEmail?.lowercased(),
                isOptional: attendee.type == "optional"
            )
        }
        // Graph lists guests without the organizer; put them first, as Google does.
        if !guests.isEmpty, let organizerEmail, !guests.contains(where: \.isOrganizer) {
            guests.insert(
                CalendarEventGuest(
                    email: organizerEmail,
                    name: event.organizer?.emailAddress?.name,
                    response: .accepted,
                    isSelf: organizerEmail.lowercased() == me || isOrganizer,
                    isOrganizer: true,
                    isOptional: false
                ),
                at: 0
            )
        }
        let myResponse: CalendarEventResponse? = isOrganizer
            ? (guests.isEmpty ? nil : .accepted)
            : CalendarEventResponse(graph: event.responseStatus?.response)

        let start: Date
        let end: Date
        let allDay = event.isAllDay == true
        if allDay, let allDayStart = Self.graphDay(event.start?.dateTime) {
            start = allDayStart
            end = Self.graphDay(event.end?.dateTime) ?? allDayStart.addingTimeInterval(86_400)
        } else if let timedStart = Self.graphDate(event.start?.dateTime),
                  let timedEnd = Self.graphDate(event.end?.dateTime) {
            (start, end) = (timedStart, timedEnd)
        } else {
            return nil
        }

        let location = event.location?.displayName.flatMap { $0.isEmpty ? nil : $0 }
        let description = event.body?.content.flatMap {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0
        }
        let link = event.onlineMeeting?.joinUrl
            ?? Self.findMeetingLink(in: [location, description].compactMap { $0 }.joined(separator: " "))
        let title = event.subject?.isEmpty == false ? event.subject! : "(No title)"
        let attendeeSnapshots = Dictionary(grouping: guests, by: \.email).compactMap { email, matches -> CalendarAttendee? in
            guard let guest = matches.first else { return nil }
            return CalendarAttendee(identifier: email, displayName: guest.displayName, emailAddress: email)
        }
        let eventID = event.id ?? event.iCalUId ?? title

        self.init(
            id: "\(event.iCalUId ?? event.id ?? title)|\(start.timeIntervalSince1970)",
            title: title,
            startDate: start,
            endDate: end,
            isAllDay: allDay,
            source: .microsoftCalendar,
            calendarID: calendar.id,
            calendarOccurrence: CalendarOccurrenceReference(
                provider: .microsoftCalendar,
                calendarID: calendar.id,
                eventID: eventID,
                seriesID: event.seriesMasterId,
                originalStartTime: start
            ),
            meetingURL: link.flatMap(URL.init(string:)),
            attendees: CalendarAttendee.deduplicated(attendeeSnapshots),
            location: location,
            notes: description,
            htmlLink: event.webLink.flatMap(URL.init(string:)),
            accountID: calendar.accountID,
            calendarName: calendar.name,
            calendarColorHex: calendar.colorHex,
            guests: guests,
            myResponse: myResponse,
            isOrganizer: isOrganizer,
            canModify: calendar.canWrite && isOrganizer,
            isRecurring: event.seriesMasterId != nil || event.type == "occurrence" || event.type == "exception"
        )
    }

    private static func findMeetingLink(in text: String) -> String? {
        guard !text.isEmpty else { return nil }
        return CalendarMonitor.findMeetingURL(in: text)?.absoluteString
    }
}

extension CalendarEventDraft {
    /// The fields Microsoft Graph expects. Times are local wall-clock times in the Mac's time zone.
    func graphBody(includeNotes: Bool = true) -> [String: Any] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        let timeZone = TimeZone.current.identifier
        var body: [String: Any] = [
            "subject": title.trimmingCharacters(in: .whitespacesAndNewlines),
            "location": ["displayName": location],
            "isAllDay": isAllDay,
        ]
        if includeNotes { body["body"] = ["contentType": "text", "content": notes] }
        var from = start
        var to = end
        if isAllDay {
            // Midnight to midnight, the end being the day after the last day.
            let cal = Calendar.current
            from = cal.startOfDay(for: start)
            let last = max(from, cal.startOfDay(for: end))
            to = cal.date(byAdding: .day, value: 1, to: last) ?? last.addingTimeInterval(86_400)
        }
        body["start"] = ["dateTime": formatter.string(from: from), "timeZone": timeZone]
        body["end"] = ["dateTime": formatter.string(from: to), "timeZone": timeZone]
        return body
    }
}
