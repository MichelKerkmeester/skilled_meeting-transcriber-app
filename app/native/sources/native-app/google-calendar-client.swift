// ───────────────────────────────────────────────────────────────
// MODULE: Google Calendar Client
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/CalendarClient.swift lines 135-235
import Foundation
import TranscriberCore

// MARK: - 1. SHARED CALENDAR EVENT MODEL

struct UnifiedCalendarEvent: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
    let source: CalendarSource
    /// Identifier of the calendar this event belongs to.
    /// EventKit: `EKCalendar.calendarIdentifier`. Google: the calendar list `id`.
    /// Optional because legacy events deserialized from older state may not have it.
    var calendarID: String? = nil
    var calendarOccurrence: CalendarOccurrenceReference? = nil
    var meetingURL: URL? = nil
    /// The address this person has on the meeting, when the calendar tells it. A Google Meet link
    /// opens under this account, because a browser with several Google accounts takes its first.
    var joinAccount: String? = nil
    var attendees: [CalendarAttendee] = []
    var location: String? = nil
    var notes: String? = nil
    var htmlLink: URL? = nil
    var accountID: String? = nil
    var calendarName: String? = nil
    var calendarColorHex: String? = nil
    var guests: [CalendarEventGuest] = []
    var myResponse: CalendarEventResponse? = nil
    var isOrganizer: Bool = false
    var canModify: Bool = false
    var isRecurring: Bool = false

    enum CalendarSource: String, Sendable {
        case eventKit
        case googleCalendar
        case microsoftCalendar

        var occurrenceProvider: CalendarOccurrenceReference.Provider {
            switch self {
            case .eventKit:
                return .eventKit
            case .googleCalendar:
                return .googleCalendar
            case .microsoftCalendar:
                return .microsoftCalendar
            }
        }
    }

    var resolvedCalendarOccurrence: CalendarOccurrenceReference {
        calendarOccurrence ?? CalendarOccurrenceReference(
            provider: source.occurrenceProvider,
            calendarID: calendarID,
            eventID: id,
            originalStartTime: startDate
        )
    }

    /// Drop events whose `calendarID` is in `disabledCalendarIDs`. Events with `nil`
    /// calendarID always pass through (they predate per-calendar filtering).
    static func filter(
        _ events: [UnifiedCalendarEvent],
        disabledCalendarIDs: Set<String>
    ) -> [UnifiedCalendarEvent] {
        guard !disabledCalendarIDs.isEmpty else { return events }
        return events.filter { event in
            guard let id = event.calendarID else { return true }
            return !disabledCalendarIDs.contains(id)
        }
    }
}

// MARK: - 2. GOOGLE CALENDAR LIST MODEL

struct GoogleCalendarSummary: Identifiable, Equatable {
    let id: String
    let summary: String
    let isPrimary: Bool
    let colorHex: String?
    var accessRole: String = "reader"

    var canWrite: Bool { accessRole == "writer" || accessRole == "owner" }
}

struct GoogleCalendarFetchResult {
    let events: [UnifiedCalendarEvent]
    /// Calendars whose events could not be read this time.
    let unreadCalendarIDs: Set<String>
}

enum GoogleCalendarClientError: Error, LocalizedError {
    case requestFailed(String)
    case staleRequest

    var errorDescription: String? {
        switch self {
        case .requestFailed(let message):
            return "Google Calendar request failed: \(message)"
        case .staleRequest:
            return "Google Calendar request was superseded"
        }
    }
}

// MARK: - 3. GOOGLE CALENDAR API CLIENT

@MainActor
final class GoogleCalendarClient {
    private let auth = GoogleCalendarAuthManager.shared

    private static let baseURL = "https://www.googleapis.com/calendar/v3"

    private struct EventWindowScope: Equatable {
        let dayCount: Int
        let startOfDay: Date

        func covers(_ scope: EventWindowScope, calendar: Calendar = .current) -> Bool {
            guard
                let end = calendar.date(byAdding: .day, value: dayCount, to: startOfDay),
                let scopeEnd = calendar.date(byAdding: .day, value: scope.dayCount, to: scope.startOfDay)
            else {
                return false
            }
            return startOfDay <= scope.startOfDay && end >= scopeEnd
        }

        func overlaps(_ scope: EventWindowScope, calendar: Calendar = .current) -> Bool {
            guard
                let end = calendar.date(byAdding: .day, value: dayCount, to: startOfDay),
                let scopeEnd = calendar.date(byAdding: .day, value: scope.dayCount, to: scope.startOfDay)
            else {
                return false
            }
            return startOfDay < scopeEnd && scope.startOfDay < end
        }
    }

    /// Stored sync token per calendar from last full fetch — subsequent requests
    /// return only changes for that calendar.
    private var syncTokens: [String: String] = [:]
    /// Cached events keyed by calendar ID, then by event ID. A 410 (sync token
    /// expired) for one calendar invalidates only that calendar's cache.
    private var cachedEventsByCalendar: [String: [String: UnifiedCalendarEvent]] = [:]
    /// Window/day represented by each per-calendar event cache.
    private var cachedEventScopesByCalendar: [String: EventWindowScope] = [:]
    /// The event window used for the current sync tokens. Google incremental
    /// sync does not include a new time range, so changing the selected window
    /// requires a full re-fetch.
    private var cachedEventWindowDayCount: Int?
    /// The local day that anchored the current event window. The selected
    /// window may stay at the same day count while the query range advances at
    /// midnight, which also requires a full re-fetch.
    private var cachedEventWindowStartOfDay: Date?
    private var upcomingEventsFetchGeneration = 0

    /// Fetch upcoming events from `calendars`, minus any in `disabledCalendarIDs`.
    /// Per-calendar sync tokens keep each event fetch incremental.
    func fetchUpcomingEvents(
        from calendars: [GoogleCalendarSummary],
        daysAhead: Int = UpcomingMeetingsWindow.defaultDayCount,
        disabledCalendarIDs: Set<String> = [],
        now: Date = Date()
    ) async throws -> GoogleCalendarFetchResult {
        upcomingEventsFetchGeneration += 1
        let fetchGeneration = upcomingEventsFetchGeneration

        let resolvedDayCount = UpcomingMeetingsWindow.resolve(dayCount: daysAhead).dayCount
        let windowScope = EventWindowScope(
            dayCount: resolvedDayCount,
            startOfDay: Calendar.current.startOfDay(for: now)
        )
        resetEventSyncIfNeededForWindow(daysAhead: resolvedDayCount, now: now)

        guard let future = UpcomingMeetingsWindow.endDate(from: now, dayCount: resolvedDayCount) else {
            throw GoogleCalendarClientError.requestFailed("invalid upcoming events window")
        }

        let enabled = calendars.filter { !disabledCalendarIDs.contains($0.id) }
        var failedCalendarIDs = Set<String>()
        // Drop cached events for any calendar that's now disabled or absent so
        // we don't leak stale events into the merged result.
        let keepIDs = Set(enabled.map(\.id))
        let calendarIDsToRemove = cachedEventsByCalendar.keys.filter { !keepIDs.contains($0) }
        for calID in calendarIDsToRemove {
            try ensureCurrentFetch(fetchGeneration)
            cachedEventsByCalendar.removeValue(forKey: calID)
            cachedEventScopesByCalendar.removeValue(forKey: calID)
            syncTokens.removeValue(forKey: calID)
        }

        for calendar in enabled {
            do {
                try await fetchEvents(
                    forCalendarID: calendar.id,
                    canWrite: calendar.canWrite,
                    daysAhead: resolvedDayCount,
                    windowScope: windowScope,
                    fetchGeneration: fetchGeneration,
                    now: now
                )
            } catch let authError as GoogleCalendarAuthError {
                throw authError
            } catch GoogleCalendarClientError.staleRequest {
                throw GoogleCalendarClientError.staleRequest
            } catch {
                try ensureCurrentFetch(fetchGeneration)
                fputs("[google-cal] events fetch failed for one calendar, keeping cached events: \(Self.logReason(error))\n", stderr)
                failedCalendarIDs.insert(calendar.id)
            }
        }

        let merged = cachedEventsByCalendar
            .filter { calendarID, _ in
                guard let cachedScope = cachedEventScopesByCalendar[calendarID] else {
                    return false
                }
                if cachedScope == windowScope {
                    return true
                }
                guard failedCalendarIDs.contains(calendarID) else {
                    return false
                }
                return cachedScope.covers(windowScope) ||
                    (cachedScope.dayCount == windowScope.dayCount && cachedScope.overlaps(windowScope))
            }
            .values
            .flatMap { $0.values }
            .filter { $0.endDate > now && $0.startDate < future }
        return GoogleCalendarFetchResult(
            events: merged.sorted { $0.startDate < $1.startDate },
            unreadCalendarIDs: failedCalendarIDs
        )
    }

    /// A network error prints the whole request address, and that holds the calendar id, often an
    /// email address. Only this client's own errors are printed in full, the rest by domain and code.
    static func logReason(_ error: Error) -> String {
        if let own = error as? GoogleCalendarClientError { return String(describing: own) }
        let error = error as NSError
        return "\(error.domain) \(error.code)"
    }

    /// Fetch events for a single calendar, populating `cachedEventsByCalendar[calendarID]`.
    /// Uses the per-calendar sync token if present; falls back to a windowed query otherwise.
    /// Handles pagination, 401 refresh, and 410 sync-token expiry per calendar.
    private func fetchEvents(
        forCalendarID calendarID: String,
        canWrite: Bool,
        daysAhead: Int,
        windowScope: EventWindowScope,
        fetchGeneration: Int,
        now: Date,
        isRetry: Bool = false
    ) async throws {
        var token = try await auth.validAccessToken()
        let isoFormatter = Self.isoFormatter

        let isFullWindowFetch = syncTokens[calendarID] == nil
        var bucket = isFullWindowFetch ? [:] : cachedEventsByCalendar[calendarID] ?? [:]
        var pageToken: String? = nil
        var tokenRetried = false

        let escapedID = calendarID.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? calendarID

        repeat {
            var components = URLComponents(string: "\(Self.baseURL)/calendars/\(escapedID)/events")!

            if let pageToken {
                components.queryItems = [URLQueryItem(name: "pageToken", value: pageToken)]
            } else if let syncToken = syncTokens[calendarID] {
                components.queryItems = [URLQueryItem(name: "syncToken", value: syncToken)]
            } else {
                guard let future = UpcomingMeetingsWindow.endDate(from: now, dayCount: daysAhead) else {
                    throw GoogleCalendarClientError.requestFailed("invalid upcoming events window")
                }
                components.queryItems = [
                    URLQueryItem(name: "timeMin", value: isoFormatter.string(from: now)),
                    URLQueryItem(name: "timeMax", value: isoFormatter.string(from: future)),
                    URLQueryItem(name: "singleEvents", value: "true"),
                    URLQueryItem(name: "orderBy", value: "startTime"),
                    URLQueryItem(name: "maxResults", value: "250"),
                ]
            }

            var request = URLRequest(url: components.url!, timeoutInterval: CalendarHTTP.readTimeout)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

            let (data, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0

            if statusCode == 410 {
                guard !isRetry else {
                    fputs("[google-cal] 410 on full re-fetch of one calendar, giving up\n", stderr)
                    throw GoogleCalendarClientError.requestFailed("events sync token expired during full re-fetch")
                }
                fputs("[google-cal] sync token expired for one calendar, performing full re-fetch\n", stderr)
                try ensureCurrentFetch(fetchGeneration)
                syncTokens.removeValue(forKey: calendarID)
                return try await fetchEvents(
                    forCalendarID: calendarID,
                    canWrite: canWrite,
                    daysAhead: daysAhead,
                    windowScope: windowScope,
                    fetchGeneration: fetchGeneration,
                    now: now,
                    isRetry: true
                )
            }

            if statusCode == 401 && !tokenRetried {
                tokenRetried = true
                token = try await auth.validAccessToken()
                continue
            }

            guard statusCode == 200 else {
                // The status only. The answer of the service can repeat an address or an event.
                fputs("[google-cal] API error \(statusCode) for one calendar\n", stderr)
                if statusCode == 401 || statusCode == 403 {
                    throw GoogleCalendarAuthError.notAuthenticated
                }
                throw GoogleCalendarClientError.requestFailed("events returned \(statusCode)")
            }

            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw GoogleCalendarClientError.requestFailed("events returned malformed JSON")
            }

            if let items = json["items"] as? [[String: Any]] {
                for item in items {
                    guard let id = item["id"] as? String else { continue }
                    if item["status"] as? String == "cancelled" {
                        bucket.removeValue(forKey: id)
                        continue
                    }
                    if let event = parseEvent(item, calendarID: calendarID, canWrite: canWrite) {
                        bucket[id] = event
                    }
                }
            }
            if let nextPage = json["nextPageToken"] as? String {
                pageToken = nextPage
            } else {
                pageToken = nil
                try ensureCurrentFetch(fetchGeneration)
                if let newSyncToken = json["nextSyncToken"] as? String {
                    syncTokens[calendarID] = newSyncToken
                }
                cachedEventsByCalendar[calendarID] = bucket
                cachedEventScopesByCalendar[calendarID] = windowScope
            }
        } while pageToken != nil
    }

    private func ensureCurrentFetch(_ fetchGeneration: Int) throws {
        guard fetchGeneration == upcomingEventsFetchGeneration else {
            throw GoogleCalendarClientError.staleRequest
        }
    }

    /// Enumerate every Google calendar the authenticated user can read.
    /// Does not touch the event cache — purely descriptive.
    func fetchCalendarList() async throws -> [GoogleCalendarSummary] {
        var token = try await auth.validAccessToken()
        var pageToken: String? = nil
        var tokenRetried = false
        var results: [GoogleCalendarSummary] = []

        repeat {
            var components = URLComponents(string: "\(Self.baseURL)/users/me/calendarList")!
            var items: [URLQueryItem] = [
                URLQueryItem(name: "maxResults", value: "250"),
                URLQueryItem(name: "minAccessRole", value: "reader"),
            ]
            if let pageToken {
                items.append(URLQueryItem(name: "pageToken", value: pageToken))
            }
            components.queryItems = items

            var request = URLRequest(url: components.url!, timeoutInterval: CalendarHTTP.readTimeout)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

            let (data, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0

            if statusCode == 401 && !tokenRetried {
                tokenRetried = true
                token = try await auth.validAccessToken()
                continue
            }

            guard statusCode == 200 else {
                fputs("[google-cal] calendarList error \(statusCode)\n", stderr)
                if statusCode == 401 || statusCode == 403 {
                    throw GoogleCalendarAuthError.notAuthenticated
                }
                throw GoogleCalendarClientError.requestFailed("calendarList returned \(statusCode)")
            }

            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw GoogleCalendarClientError.requestFailed("calendarList returned malformed JSON")
            }
            if let entries = json["items"] as? [[String: Any]] {
                for entry in entries {
                    if let summary = Self.parseCalendarListEntry(entry) {
                        results.append(summary)
                    }
                }
            }
            pageToken = json["nextPageToken"] as? String
        } while pageToken != nil

        return results.sorted { lhs, rhs in
            if lhs.isPrimary != rhs.isPrimary { return lhs.isPrimary }
            return lhs.summary.localizedCaseInsensitiveCompare(rhs.summary) == .orderedAscending
        }
    }

    /// Parse a single `calendarList` entry. Static + pure for tests.
    static func parseCalendarListEntry(_ entry: [String: Any]) -> GoogleCalendarSummary? {
        guard let id = entry["id"] as? String else { return nil }
        let summary = (entry["summaryOverride"] as? String)
            ?? (entry["summary"] as? String)
            ?? id
        let isPrimary = (entry["primary"] as? Bool) ?? false
        let bgColor = entry["backgroundColor"] as? String
        let colorHex = bgColor?.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        return GoogleCalendarSummary(
            id: id,
            summary: summary,
            isPrimary: isPrimary,
            colorHex: colorHex,
            accessRole: entry["accessRole"] as? String ?? "reader"
        )
    }

    /// Clear cached state (call on sign-out).
    func resetSync() {
        syncTokens.removeAll()
        cachedEventsByCalendar.removeAll()
        cachedEventScopesByCalendar.removeAll()
        cachedEventWindowDayCount = nil
        cachedEventWindowStartOfDay = nil
    }

    @discardableResult
    func resetEventSyncIfNeededForWindow(
        daysAhead: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        let resolvedDayCount = UpcomingMeetingsWindow.resolve(dayCount: daysAhead).dayCount
        let windowStartOfDay = calendar.startOfDay(for: now)
        guard cachedEventWindowDayCount != resolvedDayCount ||
            cachedEventWindowStartOfDay != windowStartOfDay else { return false }
        syncTokens.removeAll()
        cachedEventWindowDayCount = resolvedDayCount
        cachedEventWindowStartOfDay = windowStartOfDay
        return true
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
    private static let dateOnlyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = .current
        return f
    }()

    func parseEvent(_ item: [String: Any], calendarID: String, canWrite: Bool = true) -> UnifiedCalendarEvent? {
        guard let id = item["id"] as? String,
              let summary = item["summary"] as? String else { return nil }

        let startDict = item["start"] as? [String: Any] ?? [:]
        let endDict = item["end"] as? [String: Any] ?? [:]

        let isoFormatter = Self.isoFormatter
        let dateOnlyFormatter = Self.dateOnlyFormatter

        let startDate: Date
        let endDate: Date
        let isAllDay: Bool

        if let dateTimeStr = startDict["dateTime"] as? String,
           let start = isoFormatter.date(from: dateTimeStr) {
            startDate = start
            isAllDay = false
            if let endStr = endDict["dateTime"] as? String, let end = isoFormatter.date(from: endStr) {
                endDate = end
            } else {
                endDate = start.addingTimeInterval(3600)
            }
        } else if let dateStr = startDict["date"] as? String,
                  let start = dateOnlyFormatter.date(from: dateStr) {
            startDate = start
            isAllDay = true
            if let endStr = endDict["date"] as? String, let end = dateOnlyFormatter.date(from: endStr) {
                endDate = end
            } else {
                endDate = start.addingTimeInterval(86400)
            }
        } else {
            return nil
        }

        // Extract meeting URL from hangoutLink or conferenceData
        let meetingURL: URL? = {
            if let hangout = item["hangoutLink"] as? String, let url = URL(string: hangout) {
                return url
            }
            if let confData = item["conferenceData"] as? [String: Any],
               let entryPoints = confData["entryPoints"] as? [[String: Any]] {
                for ep in entryPoints {
                    if ep["entryPointType"] as? String == "video",
                       let uri = ep["uri"] as? String, let url = URL(string: uri) {
                        return url
                    }
                }
            }
            // Non-Google meeting links (Slack huddles, Zoom, ...) usually live in
            // the event description or location rather than conferenceData.
            if let description = item["description"] as? String,
               let url = CalendarMonitor.findMeetingURL(in: description) {
                return url
            }
            if let location = item["location"] as? String,
               let url = CalendarMonitor.findMeetingURL(in: location) {
                return url
            }
            return nil
        }()
        let recurringEventID = item["recurringEventId"] as? String
        let originalStartTime: Date = {
            guard let originalStart = item["originalStartTime"] as? [String: Any] else {
                return startDate
            }
            if let value = originalStart["dateTime"] as? String,
               let date = isoFormatter.date(from: value) {
                return date
            }
            if let value = originalStart["date"] as? String,
               let date = dateOnlyFormatter.date(from: value) {
                return date
            }
            return startDate
        }()
        let occurrence = CalendarOccurrenceReference(
            provider: .googleCalendar,
            calendarID: calendarID,
            eventID: id,
            seriesID: recurringEventID,
            originalStartTime: originalStartTime
        )

        let organizer = item["organizer"] as? [String: Any]
        let organizerEmail = organizer?["email"] as? String
        let isOrganizer = organizer?["self"] as? Bool ?? false
        let guests: [CalendarEventGuest] = (item["attendees"] as? [[String: Any]] ?? [])
            .filter { $0["resource"] as? Bool != true }
            .compactMap { attendee in
                guard let email = attendee["email"] as? String, !email.isEmpty else { return nil }
                let rawName = attendee["displayName"] as? String
                let name = rawName?.isEmpty == true ? nil : rawName
                let response = CalendarEventResponse(rawValue: attendee["responseStatus"] as? String ?? "needsAction")
                    ?? .needsAction
                let isGuestOrganizer = attendee["organizer"] as? Bool
                    ?? (email.lowercased() == organizerEmail?.lowercased())
                return CalendarEventGuest(
                    email: email,
                    name: name,
                    response: response,
                    isSelf: attendee["self"] as? Bool ?? false,
                    isOrganizer: isGuestOrganizer,
                    isOptional: attendee["optional"] as? Bool ?? false
                )
            }
        let myResponse: CalendarEventResponse? = guests.first(where: \.isSelf)?.response
            ?? (isOrganizer && !guests.isEmpty ? .accepted : nil)
        let attendeeSnapshots = guests.compactMap { guest in
            CalendarAttendee(identifier: guest.email, displayName: guest.displayName, emailAddress: guest.email)
        }
        let location = (item["location"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let notes = (item["description"] as? String).flatMap {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0
        }
        let htmlLink = (item["htmlLink"] as? String).flatMap(URL.init(string:))

        return UnifiedCalendarEvent(
            id: id,
            title: summary,
            startDate: startDate,
            endDate: endDate,
            isAllDay: isAllDay,
            source: .googleCalendar,
            calendarID: calendarID,
            calendarOccurrence: occurrence,
            meetingURL: meetingURL,
            joinAccount: guests.first(where: \.isSelf)?.email,
            attendees: CalendarAttendee.deduplicated(attendeeSnapshots),
            location: location,
            notes: notes,
            htmlLink: htmlLink,
            guests: guests,
            myResponse: myResponse,
            isOrganizer: isOrganizer,
            canModify: canWrite && isOrganizer,
            isRecurring: recurringEventID != nil
        )
    }
}

// MARK: - 4. GOOGLE CALENDAR WRITE CLIENT

/// The write half of the Google Calendar client, used by the event editing views only after
/// the account consented to write access.
@MainActor
struct GoogleCalendarWriteClient: CalendarEventEditingClient, CalendarEventLookupClient {
    let transport: CalendarHTTPTransport
    let tokenProvider: (CalendarAccount, Bool) async throws -> String
    let isWriteConsented: (CalendarAccount) -> Bool
    private let base = "https://www.googleapis.com/calendar/v3"

    init(
        transport: @escaping CalendarHTTPTransport = CalendarHTTP.urlSession,
        tokenProvider: @escaping (CalendarAccount, Bool) async throws -> String,
        isWriteConsented: @escaping (CalendarAccount) -> Bool = { _ in false }
    ) {
        self.transport = transport
        self.tokenProvider = tokenProvider
        self.isWriteConsented = isWriteConsented
    }

    func create(
        _ draft: CalendarEventDraft,
        in calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        try requireConsent(account)
        var body = draft.googleBody
        if draft.addMeet {
            body["conferenceData"] = ["createRequest": [
                "requestId": UUID().uuidString,
                "conferenceSolutionKey": ["type": "hangoutsMeet"],
            ]]
        }
        let url = eventURL(calendar: calendar.id,
                           query: [URLQueryItem(name: "conferenceDataVersion", value: "1")])
        let data = try await request("POST", url, body: body, account: account)
        return Self.event(from: data, calendar: calendar)
    }

    func update(
        _ event: UnifiedCalendarEvent,
        with draft: CalendarEventDraft,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        try requireConsent(account)
        guard let id = event.providerEventID else {
            throw CalendarClientError.http(0, "This event can't be changed.", .google)
        }
        let url = eventURL(calendar: calendar.id, event: id, query: [Self.notify(false)])
        let data = try await request("PATCH", url, body: draft.googleBody, account: account)
        return Self.event(from: data, calendar: calendar)
    }

    func delete(_ event: UnifiedCalendarEvent, notify: Bool, account: CalendarAccount) async throws {
        try requireConsent(account)
        guard let id = event.providerEventID else {
            throw CalendarClientError.http(0, "This event can't be deleted.", .google)
        }
        let url = eventURL(calendar: event.calendarID ?? "", event: id, query: [Self.notify(notify)])
        _ = try await request("DELETE", url, body: nil, account: account)
    }

    func respond(
        _ event: UnifiedCalendarEvent,
        _ response: CalendarEventResponse,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        try requireConsent(account)
        guard let id = event.providerEventID else {
            throw CalendarClientError.http(0, "This event can't be answered.", .google)
        }
        // The whole guest list goes back, with only my answer changed (Google replaces the list).
        let attendees: [[String: Any]] = event.guests.map { guest in
            var attendee: [String: Any] = [
                "email": guest.email,
                "responseStatus": guest.isSelf ? response.rawValue : guest.response.rawValue,
            ]
            if guest.isOptional { attendee["optional"] = true }
            if let name = guest.name { attendee["displayName"] = name }
            return attendee
        }
        let url = eventURL(calendar: calendar.id, event: id, query: [Self.notify(true)])
        let data = try await request("PATCH", url, body: ["attendees": attendees], account: account)
        return Self.event(from: data, calendar: calendar)
    }

    func current(
        _ event: UnifiedCalendarEvent,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        guard let id = event.providerEventID else { return nil }
        let data = try await request("GET", eventURL(calendar: calendar.id, event: id), body: nil, account: account)
        guard let item = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CalendarClientError.invalidResponse
        }
        // Google still answers for a deleted event.
        guard item["status"] as? String != "cancelled" else { return nil }
        return Self.event(from: data, calendar: calendar)
    }

    private func requireConsent(_ account: CalendarAccount) throws {
        guard isWriteConsented(account) else { throw CalendarClientError.writeNotConsented }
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
                                           .google)
        }
        return response.data
    }

    private func eventURL(calendar: String, event: String? = nil, query: [URLQueryItem] = []) -> String {
        var path = "\(base)/calendars/\(Self.pathEncode(calendar))/events"
        if let event { path += "/\(Self.pathEncode(event))" }
        var components = URLComponents(string: path)!
        if !query.isEmpty { components.queryItems = query }
        return components.url!.absoluteString
    }

    private static func notify(_ on: Bool) -> URLQueryItem {
        URLQueryItem(name: "sendUpdates", value: on ? "all" : "none")
    }

    private static func pathEncode(_ value: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~@")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }

    private static func event(from data: Data, calendar: CalendarAccountCalendar) -> UnifiedCalendarEvent? {
        guard let item = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              var event = GoogleCalendarClient().parseEvent(item, calendarID: calendar.id, canWrite: calendar.canWrite) else {
            return nil
        }
        event.accountID = calendar.accountID
        event.calendarName = calendar.name
        event.calendarColorHex = calendar.colorHex
        return event
    }
}
