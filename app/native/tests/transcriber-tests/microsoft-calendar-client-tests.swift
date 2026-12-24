// ───────────────────────────────────────────────────────────────
// MODULE: Microsoft Calendar Client Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CryptoKit
import Foundation
import TranscriberCore
import Network
import Testing
@testable import TranscriberApp

@Suite("Microsoft calendar client")
@MainActor
struct MicrosoftCalendarClientTests {
    private final class RequestRecorder {
        private(set) var requests: [URLRequest] = []
        func record(_ request: URLRequest) { requests.append(request) }
        func clear() { requests.removeAll() }
    }

    private final class FakeTokenServer: @unchecked Sendable {
        struct Received {
            let method: String
            let path: String
            let headers: [String: String]
            let body: String
        }

        private let queue = DispatchQueue(label: "microsoft-calendar-test-token-server")
        private var listener: NWListener?
        private let handler: (Received) -> (Int, String)
        private let lock = NSLock()
        private var recorded: [Received] = []

        var requests: [Received] { lock.withLock { recorded } }

        init(handler: @escaping (Received) -> (Int, String)) {
            self.handler = handler
        }

        func start() async throws -> URL {
            let params = NWParameters.tcp
            params.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
            params.allowLocalEndpointReuse = true
            let listener = try NWListener(using: params)
            self.listener = listener
            listener.newConnectionHandler = { [weak self] connection in
                self?.accept(connection)
            }
            let port: UInt16 = try await withCheckedThrowingContinuation { continuation in
                final class Flag: @unchecked Sendable { var done = false }
                let flag = Flag()
                listener.stateUpdateHandler = { state in
                    guard !flag.done else { return }
                    switch state {
                    case .ready:
                        flag.done = true
                        continuation.resume(returning: listener.port?.rawValue ?? 0)
                    case .failed(let error):
                        flag.done = true
                        continuation.resume(throwing: error)
                    default:
                        break
                    }
                }
                listener.start(queue: queue)
            }
            return URL(string: "http://127.0.0.1:\(port)/common/oauth2/v2.0/token")!
        }

        func stop() {
            queue.async { self.listener?.cancel(); self.listener = nil }
        }

        private func accept(_ connection: NWConnection) {
            connection.start(queue: queue)
            receive(connection, buffer: Data())
        }

        private func receive(_ connection: NWConnection, buffer: Data) {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, isComplete, error in
                guard let self else { return }
                var buffer = buffer
                if let data { buffer.append(data) }
                guard let text = String(data: buffer, encoding: .utf8),
                      let headerEnd = text.range(of: "\r\n\r\n") else {
                    if error != nil || isComplete { connection.cancel() } else { self.receive(connection, buffer: buffer) }
                    return
                }
                let headerText = String(text[..<headerEnd.lowerBound])
                let bodyText = String(text[headerEnd.upperBound...])
                let lines = headerText.components(separatedBy: "\r\n")
                let requestLine = lines.first ?? ""
                var headers: [String: String] = [:]
                for line in lines.dropFirst() {
                    guard let separator = line.firstIndex(of: ":") else { continue }
                    let name = line[..<separator].trimmingCharacters(in: .whitespaces).lowercased()
                    let value = line[line.index(after: separator)...].trimmingCharacters(in: .whitespaces)
                    headers[name] = value
                }
                let contentLength = Int(headers["content-length"] ?? "0") ?? 0
                if bodyText.utf8.count < contentLength {
                    self.receive(connection, buffer: buffer)
                    return
                }
                let parts = requestLine.split(separator: " ")
                let received = Received(
                    method: parts.first.map(String.init) ?? "",
                    path: parts.dropFirst().first.map(String.init) ?? "",
                    headers: headers,
                    body: bodyText
                )
                self.lock.withLock { self.recorded.append(received) }
                let (status, payload) = self.handler(received)
                let response = "HTTP/1.1 \(status) OK\r\nContent-Type: application/json\r\n"
                    + "Content-Length: \(payload.utf8.count)\r\nConnection: close\r\n\r\n\(payload)"
                connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in connection.cancel() })
            }
        }
    }

    private let account = CalendarAccount(
        id: "ms:avery.quinn@example.com",
        email: "avery.quinn@example.com",
        provider: .microsoft
    )
    private let calendar = CalendarAccountCalendar(
        id: "cal-primary",
        accountID: "ms:avery.quinn@example.com",
        name: "Calendar",
        isPrimary: true,
        colorHex: "#2B7DE9",
        accessRole: "reader",
        onlineMeetingProvider: "teamsForBusiness"
    )

    private func date(_ iso: String) -> Date {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: iso)!
    }

    private func requestBody(_ request: URLRequest) throws -> [String: Any] {
        let data = try #require(request.httpBody)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func formFields(_ body: String) -> [String: String] {
        var result: [String: String] = [:]
        for pair in body.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { continue }
            let key = String(parts[0]).removingPercentEncoding ?? String(parts[0])
            let value = String(parts[1]).removingPercentEncoding ?? String(parts[1])
            result[key] = value
        }
        return result
    }

    // MARK: - Graph read fixtures

    @Test("fetches the calendar list from fixture JSON")
    func fetchesCalendarListFromFixtureJSON() async throws {
        let recorder = RequestRecorder()
        let json = """
        {"value":[
          {"id":"cal-team","name":"Team","hexColor":"#59D499","canEdit":true,"isDefaultCalendar":false,
           "allowedOnlineMeetingProviders":["teamsForBusiness","unknown"]},
          {"id":"cal-primary","name":"Calendar","canEdit":false,"isDefaultCalendar":true,
           "allowedOnlineMeetingProviders":["unknown"]}
        ]}
        """
        let client = MicrosoftCalendarClient(
            transport: { request in
                recorder.record(request)
                return CalendarHTTPResponse(data: Data(json.utf8), statusCode: 200)
            },
            tokenProvider: { _, _ in "fixture-token" }
        )

        let calendars = try await client.fetchCalendars(account: account)
        #expect(calendars.map(\.id) == ["cal-primary", "cal-team"])
        #expect(calendars[0].isPrimary)
        #expect(calendars[0].accessRole == "reader")
        #expect(calendars[1].accessRole == "writer")
        #expect(calendars[1].onlineMeetingProvider == "teamsForBusiness")
        #expect(calendars[1].colorHex == "#59D499")

        let request = try #require(recorder.requests.first)
        #expect(request.url?.path == "/v1.0/me/calendars")
        #expect(request.url?.query?.contains("top=200") == true)
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-token")
        #expect(request.value(forHTTPHeaderField: "Prefer")?.contains("outlook.timezone") == true)
    }

    @Test("fetches events, follows pages and maps the Graph fixture fields")
    func fetchesEventsFromFixtureJSON() async throws {
        let recorder = RequestRecorder()
        let pageOne = """
        {"@odata.nextLink":"https://graph.microsoft.com/v1.0/me/calendars/cal-primary/calendarView?$skiptoken=fixture-page-2",
         "value":[{
           "id":"evt-1","iCalUId":"ical-1","subject":"Fixture planning",
           "body":{"content":"Agenda\\nJoin: https://teams.microsoft.com/meet/123"},
           "start":{"dateTime":"2026-12-18T14:00:00.0000000","timeZone":"UTC"},
           "end":{"dateTime":"2026-12-18T15:00:00.0000000","timeZone":"UTC"},
           "isAllDay":false,"isCancelled":false,
           "location":{"displayName":"Room 1"},
           "attendees":[
             {"emailAddress":{"name":"Avery Quinn","address":"avery.quinn@example.com"},"status":{"response":"accepted"},"type":"required"},
             {"emailAddress":{"name":"Jordan Vale","address":"jordan.vale@example.com"},"status":{"response":"tentativelyAccepted"},"type":"optional"}
           ],
           "organizer":{"emailAddress":{"name":"Avery Quinn","address":"avery.quinn@example.com"}},
           "isOrganizer":false,"responseStatus":{"response":"accepted"},
           "onlineMeeting":{"joinUrl":"https://teams.microsoft.com/l/meetup-join/fixture"},
           "webLink":"https://outlook.office.com/calendar/item/fixture",
           "showAs":"busy","type":"singleInstance"
         }]}
        """
        let pageTwo = """
        {"value":[
          {"id":"evt-2","iCalUId":"ical-2","subject":"Holiday",
           "start":{"dateTime":"2026-12-19T00:00:00.0000000","timeZone":"UTC"},
           "end":{"dateTime":"2026-12-20T00:00:00.0000000","timeZone":"UTC"},
           "isAllDay":true,"isCancelled":false,"showAs":"free","type":"singleInstance"},
          {"id":"evt-3","iCalUId":"ical-3","subject":"Cancelled fixture",
           "start":{"dateTime":"2026-12-19T10:00:00.0000000","timeZone":"UTC"},
           "end":{"dateTime":"2026-12-19T11:00:00.0000000","timeZone":"UTC"},
           "isAllDay":false,"isCancelled":true,"type":"singleInstance"}
        ]}
        """
        let client = MicrosoftCalendarClient(
            transport: { request in
                recorder.record(request)
                let json = request.url?.absoluteString.contains("fixture-page-2") == true ? pageTwo : pageOne
                return CalendarHTTPResponse(data: Data(json.utf8), statusCode: 200)
            },
            tokenProvider: { _, _ in "fixture-token" }
        )

        let range = DateInterval(start: date("2026-12-18T00:00:00Z"), end: date("2026-12-20T00:00:00Z"))
        let events = try await client.fetchEvents(calendar: calendar, range: range, account: account)
        #expect(events.count == 2)

        let timed = events[0]
        #expect(timed.title == "Fixture planning")
        #expect(timed.source == .microsoftCalendar)
        #expect(timed.calendarID == "cal-primary")
        #expect(timed.startDate == date("2026-12-18T14:00:00Z"))
        #expect(timed.endDate == date("2026-12-18T15:00:00Z"))
        #expect(timed.location == "Room 1")
        #expect(timed.notes?.contains("Agenda") == true)
        #expect(timed.htmlLink?.absoluteString == "https://outlook.office.com/calendar/item/fixture")
        #expect(timed.meetingURL?.absoluteString == "https://teams.microsoft.com/l/meetup-join/fixture")
        #expect(timed.myResponse == .accepted)
        #expect(timed.isOrganizer == false)
        #expect(timed.canModify == false)
        #expect(timed.isRecurring == false)
        #expect(timed.guests.count == 2)
        #expect(timed.guests[0].isOrganizer)
        #expect(timed.guests[1].isOptional)
        #expect(timed.guests[1].response == .tentative)
        #expect(timed.providerEventID == "evt-1")

        let holiday = events[1]
        #expect(holiday.title == "Holiday")
        #expect(holiday.isAllDay)
        let startDay = Calendar.current.dateComponents([.year, .month, .day], from: holiday.startDate)
        #expect(startDay.year == 2026 && startDay.month == 12 && startDay.day == 19)

        #expect(recorder.requests.count == 2)
        let first = try #require(recorder.requests.first)
        let firstURL = try #require(first.url)
        let components = try #require(URLComponents(url: firstURL, resolvingAgainstBaseURL: false))
        let query = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        #expect(components.path == "/v1.0/me/calendars/cal-primary/calendarView")
        #expect(query["startDateTime"] == "2026-12-18T00:00:00Z")
        #expect(query["endDateTime"] == "2026-12-20T00:00:00Z")
        #expect(query["$top"] == "250")
        #expect(query["$select"]?.contains("iCalUId") == true)
        #expect(first.value(forHTTPHeaderField: "Prefer")?.contains("outlook.body-content-type=\"text\"") == true)
        #expect(recorder.requests[1].url?.absoluteString.contains("fixture-page-2") == true)
    }

    @Test("a missing isOrganizer field never offers write actions")
    func missingOrganizerFlagDeniesWriteActions() throws {
        let json = """
        {"id":"evt-missing-organizer","iCalUId":"ical-missing","subject":"No organizer field",
         "start":{"dateTime":"2026-12-18T14:00:00.0000000","timeZone":"UTC"},
         "end":{"dateTime":"2026-12-18T15:00:00.0000000","timeZone":"UTC"},
         "isAllDay":false,"isCancelled":false,
         "attendees":[{"emailAddress":{"name":"Jordan Vale","address":"jordan.vale@example.com"},"type":"required"}],
         "type":"singleInstance"}
        """
        let event = try JSONDecoder().decode(MicrosoftGraphEvent.self, from: Data(json.utf8))
        let calendar = CalendarAccountCalendar(
            id: "cal-primary",
            accountID: account.id,
            name: "Calendar",
            isPrimary: true,
            colorHex: nil,
            accessRole: "writer",
            onlineMeetingProvider: nil
        )
        let mapped = try #require(UnifiedCalendarEvent(msEvent: event, calendar: calendar, accountEmail: account.email))
        #expect(!mapped.isOrganizer)
        #expect(!mapped.canModify)
        #expect(mapped.guests.first?.isSelf == false)
    }

    @Test("fetch collects per-calendar errors and skips disabled calendars")
    func fetchCollectsPerCalendarErrors() async throws {
        let recorder = RequestRecorder()
        let calendarList = """
        {"value":[
          {"id":"cal-primary","name":"Calendar","canEdit":true,"isDefaultCalendar":true},
          {"id":"cal-team","name":"Team","canEdit":true,"isDefaultCalendar":false}
        ]}
        """
        let eventPage = """
        {"value":[{"id":"evt-1","iCalUId":"ical-1","subject":"Kept event",
          "start":{"dateTime":"2026-12-18T14:00:00.0000000","timeZone":"UTC"},
          "end":{"dateTime":"2026-12-18T15:00:00.0000000","timeZone":"UTC"},
          "isAllDay":false,"isCancelled":false,"type":"singleInstance"}]}
        """
        let transport: CalendarHTTPTransport = { request in
            recorder.record(request)
            let path = request.url?.path ?? ""
            if path == "/v1.0/me/calendars" {
                return CalendarHTTPResponse(data: Data(calendarList.utf8), statusCode: 200)
            }
            if path.contains("/calendars/cal-team/") {
                let body = #"{"error":{"message":"fixture failure"}}"#
                return CalendarHTTPResponse(data: Data(body.utf8), statusCode: 500)
            }
            return CalendarHTTPResponse(data: Data(eventPage.utf8), statusCode: 200)
        }
        let client = MicrosoftCalendarClient(transport: transport, tokenProvider: { _, _ in "fixture-token" })
        let range = DateInterval(start: date("2026-12-18T00:00:00Z"), end: date("2026-12-19T00:00:00Z"))

        let result = try await client.fetch(account, range: range, isEnabled: { _ in true })
        #expect(result.calendars.count == 2)
        #expect(result.events.map(\.title) == ["Kept event"])
        #expect(result.errors.count == 1)
        #expect(result.errors[0].contains("Team"))
        #expect(result.errors[0].contains("fixture failure"))

        recorder.clear()
        let primaryOnly = try await client.fetch(account, range: range, isEnabled: { $0.id == "cal-primary" })
        #expect(primaryOnly.events.count == 1)
        #expect(recorder.requests.contains { $0.url?.path.contains("/calendars/cal-team/") == true } == false)
    }

    // MARK: - Consent and write requests

    @Test("write scopes stay off without consent and write calls refuse")
    func writeScopesStayOffWithoutConsent() async throws {
        #expect(MicrosoftCalendarScopes.scope(editing: false) == "offline_access User.Read Calendars.Read")
        #expect(!MicrosoftCalendarScopes.scope(editing: false).contains("Calendars.ReadWrite"))
        #expect(MicrosoftCalendarScopes.scope(editing: true).contains("Calendars.ReadWrite"))
        #expect(MicrosoftCalendarAuthSettings(clientID: "  ").isConfigured == false)
        #expect(MicrosoftCalendarAuthSettings(clientID: "fixture-client-id").isConfigured)
        let auth = MicrosoftCalendarAuth(settings: { MicrosoftCalendarAuthSettings(clientID: "") },
                                         vault: TestCredentialVault())
        #expect(!auth.isConfigured)

        let recorder = RequestRecorder()
        let client = MicrosoftCalendarClient(
            transport: { request in
                recorder.record(request)
                return CalendarHTTPResponse(data: Data("{}".utf8), statusCode: 200)
            },
            tokenProvider: { _, _ in "fixture-token" }
        )
        let event = fixtureEvent()
        let draft = CalendarEventDraft(event)
        let calendarID = calendar

        let calls: [() async throws -> Void] = [
            { _ = try await client.create(draft, in: calendarID, account: self.account) },
            { _ = try await client.update(event, with: draft, calendar: calendarID, account: self.account) },
            { try await client.delete(event, notify: false, account: self.account) },
            { _ = try await client.respond(event, .accepted, calendar: calendarID, account: self.account) },
        ]
        for call in calls {
            do {
                try await call()
                Issue.record("write call ran without consent")
            } catch let error as CalendarClientError {
                guard case .writeNotConsented = error else {
                    Issue.record("unexpected error \(error)")
                    continue
                }
            } catch {
                Issue.record("unexpected error \(error)")
            }
        }
        #expect(recorder.requests.isEmpty)
    }

    @Test("write operations round-trip through Graph requests with consent")
    func writeOperationsRoundTripWithConsent() async throws {
        let recorder = RequestRecorder()
        let eventJSON = """
        {"id":"evt-1","iCalUId":"ical-1","subject":"Fixture updated",
         "start":{"dateTime":"2026-12-18T14:00:00.0000000","timeZone":"UTC"},
         "end":{"dateTime":"2026-12-18T15:00:00.0000000","timeZone":"UTC"},
         "isAllDay":false,"isCancelled":false,"isOrganizer":true,
         "organizer":{"emailAddress":{"name":"Avery Quinn","address":"avery.quinn@example.com"}},
         "attendees":[{"emailAddress":{"name":"Jordan Vale","address":"jordan.vale@example.com"},"status":{"response":"needsAction"},"type":"required"}],
         "responseStatus":{"response":"accepted"},"type":"singleInstance"}
        """
        let createdJSON = """
        {"id":"evt-created","iCalUId":"ical-created","subject":"Fixture created",
         "start":{"dateTime":"2026-12-18T14:00:00.0000000","timeZone":"UTC"},
         "end":{"dateTime":"2026-12-18T15:00:00.0000000","timeZone":"UTC"},
         "isAllDay":false,"isCancelled":false,"isOrganizer":true,
         "organizer":{"emailAddress":{"name":"Avery Quinn","address":"avery.quinn@example.com"}},
         "responseStatus":{"response":"accepted"},"type":"singleInstance"}
        """
        let client = MicrosoftCalendarClient(
            transport: { request in
                recorder.record(request)
                let path = request.url?.path ?? ""
                if request.httpMethod == "POST" && path.hasSuffix("/events") {
                    return CalendarHTTPResponse(data: Data(createdJSON.utf8), statusCode: 201)
                }
                if request.httpMethod == "PATCH" {
                    return CalendarHTTPResponse(data: Data(eventJSON.utf8), statusCode: 200)
                }
                if request.httpMethod == "POST" && path.hasSuffix("/accept") {
                    return CalendarHTTPResponse(data: Data("{}".utf8), statusCode: 202)
                }
                if request.httpMethod == "DELETE" || path.hasSuffix("/cancel") {
                    return CalendarHTTPResponse(data: Data(), statusCode: 204)
                }
                return CalendarHTTPResponse(data: Data(eventJSON.utf8), statusCode: 200)
            },
            tokenProvider: { _, _ in "fixture-token" },
            isWriteConsented: { _ in true }
        )
        let calendar = calendar
        let start = date("2026-12-18T14:00:00Z")
        let end = date("2026-12-18T15:00:00Z")
        var draft = CalendarEventDraft()
        draft.title = "Fixture created"
        draft.start = start
        draft.end = end
        draft.location = "Room 2"
        draft.notes = "Fixture notes"
        draft.addMeet = true

        let created = try #require(try await client.create(draft, in: calendar, account: account))
        #expect(created.title == "Fixture created")
        #expect(created.source == .microsoftCalendar)
        let createRequest = try #require(recorder.requests.last)
        #expect(createRequest.httpMethod == "POST")
        #expect(createRequest.url?.path == "/v1.0/me/calendars/cal-primary/events")
        let createBody = try requestBody(createRequest)
        #expect(createBody["subject"] as? String == "Fixture created")
        #expect(createBody["isOnlineMeeting"] as? Bool == true)
        #expect(createBody["onlineMeetingProvider"] as? String == "teamsForBusiness")
        #expect((createBody["location"] as? [String: Any])?["displayName"] as? String == "Room 2")

        let event = fixtureEvent()
        var updateDraft = CalendarEventDraft(event)
        updateDraft.title = "Fixture updated"
        let updated = try #require(try await client.update(event, with: updateDraft, calendar: calendar, account: account))
        #expect(updated.title == "Fixture updated")
        let updateRequest = try #require(recorder.requests.last)
        #expect(updateRequest.httpMethod == "PATCH")
        #expect(updateRequest.url?.path == "/v1.0/me/events/evt-1")
        let updateBody = try requestBody(updateRequest)
        #expect(updateBody["subject"] as? String == "Fixture updated")
        #expect(updateBody["body"] == nil)

        try await client.delete(event, notify: false, account: account)
        #expect(recorder.requests.last?.httpMethod == "DELETE")
        #expect(recorder.requests.last?.url?.path == "/v1.0/me/events/evt-1")
        try await client.delete(event, notify: true, account: account)
        #expect(recorder.requests.last?.httpMethod == "POST")
        #expect(recorder.requests.last?.url?.path == "/v1.0/me/events/evt-1/cancel")

        let responded = try #require(try await client.respond(event, .accepted, calendar: calendar, account: account))
        #expect(responded.title == "Fixture updated")
        let respondRequests = recorder.requests.suffix(2)
        #expect(respondRequests.first?.httpMethod == "POST")
        #expect(respondRequests.first?.url?.path == "/v1.0/me/events/evt-1/accept")
        #expect(try requestBody(try #require(respondRequests.first))["sendResponse"] as? Bool == true)
        #expect(respondRequests.last?.httpMethod == "GET")
    }

    // MARK: - Auth flow

    @Test("authorization URL carries PKCE and read-only scopes by default")
    func authorizationURLUsesPKCE() throws {
        let pkce = try MicrosoftPKCE.generate()
        #expect(pkce.verifier.count >= 43)
        #expect(MicrosoftPKCE.base64URL(Data(SHA256.hash(data: Data(pkce.verifier.utf8)))) == pkce.challenge)
        #expect(!pkce.state.isEmpty)

        let readScope = MicrosoftCalendarScopes.scope(editing: false)
        let url = MicrosoftCalendarAuth.authorizationURL(
            clientID: "fixture-client-id",
            redirectURI: "http://127.0.0.1:53682",
            scope: readScope,
            challenge: pkce.challenge,
            state: pkce.state,
            loginHint: "avery.quinn@example.com"
        )
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let items = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        #expect(components.host == "login.microsoftonline.com")
        #expect(components.path == "/common/oauth2/v2.0/authorize")
        #expect(items["client_id"] == "fixture-client-id")
        #expect(items["redirect_uri"] == "http://127.0.0.1:53682")
        #expect(items["response_type"] == "code")
        #expect(items["response_mode"] == "query")
        #expect(items["code_challenge"] == pkce.challenge)
        #expect(items["code_challenge_method"] == "S256")
        #expect(items["state"] == pkce.state)
        #expect(items["prompt"] == "select_account")
        #expect(items["login_hint"] == "avery.quinn@example.com")
        #expect(items["scope"]?.contains("User.Read") == true)
        #expect(items["scope"]?.contains("Calendars.Read") == true)
        #expect(items["scope"]?.contains("offline_access") == true)
        #expect(items["scope"]?.contains("Calendars.ReadWrite") == false)
    }

    @Test("PKCE generation aborts when secure random bytes fail")
    func pkceGenerationChecksRandomStatus() throws {
        do {
            _ = try MicrosoftPKCE.generate { _, _ in -1 }
            Issue.record("PKCE generation succeeded with a failing random source")
        } catch let error as MicrosoftCalendarAuthError {
            guard case .randomGenerationFailed = error else {
                Issue.record("unexpected error \(error)")
                return
            }
        }
    }

    @Test("loopback callback escapes the error parameter in its HTML response")
    func loopbackCallbackEscapesHTMLError() async throws {
        let server = MicrosoftLoopbackCallback(expectedState: "fixture-state", timeoutSeconds: 5)
        let redirect = try await server.start()
        let injected = "access_denied%3Cscript%3Ealert(1)%3C%2Fscript%3E%26"
        let url = try #require(URL(string: "\(redirect)/?error=\(injected)"))
        let (data, response) = try await URLSession.shared.data(from: url)
        #expect((response as? HTTPURLResponse)?.statusCode == 400)
        let html = String(data: data, encoding: .utf8) ?? ""
        #expect(!html.contains("<script>"))
        #expect(html.contains("&lt;script&gt;"))
        #expect(html.contains("&amp;"))
        #expect(MicrosoftLoopbackCallback.htmlEscaped("<b>&\"'") == "&lt;b&gt;&amp;&quot;&#39;")
    }

    @Test("loopback callback captures the code and reports a denied consent")
    func loopbackCallbackHandlesRedirect() async throws {
        let server = MicrosoftLoopbackCallback(expectedState: "fixture-state", timeoutSeconds: 5)
        let redirect = try await server.start()
        let successURL = try #require(URL(string: "\(redirect)/?code=fixture-code&state=fixture-state"))
        let (data, response) = try await URLSession.shared.data(from: successURL)
        #expect((response as? HTTPURLResponse)?.statusCode == 200)
        #expect(String(data: data, encoding: .utf8)?.contains("Sign-in complete") == true)
        let code = try await server.waitForCode()
        #expect(code == "fixture-code")

        let denied = MicrosoftLoopbackCallback(expectedState: "fixture-state", timeoutSeconds: 5)
        let deniedRedirect = try await denied.start()
        let deniedURL = try #require(URL(string: "\(deniedRedirect)/?error=access_denied&state=fixture-state"))
        let (deniedData, deniedResponse) = try await URLSession.shared.data(from: deniedURL)
        #expect((deniedResponse as? HTTPURLResponse)?.statusCode == 400)
        #expect(String(data: deniedData, encoding: .utf8)?.contains("Sign-in failed") == true)
        do {
            _ = try await denied.waitForCode()
            Issue.record("denied consent returned a code")
        } catch let error as MicrosoftCalendarAuthError {
            guard case .server(let message) = error else {
                Issue.record("unexpected error \(error)")
                return
            }
            #expect(message.contains("access_denied"))
        }
    }

    @Test("token exchange and refresh talk to a fake server")
    func tokenExchangeWithFakeServer() async throws {
        let server = FakeTokenServer { request in
            let fields = self.formFields(request.body)
            if fields["grant_type"] == "refresh_token" {
                return (200, """
                {"access_token":"fixture-access-2","refresh_token":"fixture-refresh-2",
                 "expires_in":1800,"scope":"offline_access User.Read Calendars.Read","token_type":"Bearer"}
                """)
            }
            return (200, """
            {"access_token":"fixture-access","refresh_token":"fixture-refresh",
             "expires_in":3600,"scope":"offline_access User.Read Calendars.Read","token_type":"Bearer"}
            """)
        }
        let endpoint = try await server.start()
        defer { server.stop() }
        let vault = TestCredentialVault()
        let auth = MicrosoftCalendarAuth(
            settings: { MicrosoftCalendarAuthSettings(clientID: "fixture-client-id") },
            vault: vault,
            tokenEndpoint: endpoint
        )
        #expect(auth.isConfigured)

        let tokens = try await auth.exchangeAuthorizationCode(
            code: "fixture-code",
            verifier: "fixture-verifier",
            redirectURI: "http://127.0.0.1:53682",
            clientID: "fixture-client-id",
            scope: MicrosoftCalendarScopes.scope(editing: false)
        )
        #expect(tokens.accessToken == "fixture-access")
        #expect(tokens.refreshToken == "fixture-refresh")
        #expect(tokens.scopes?.contains("Calendars.ReadWrite") == false)
        #expect(tokens.expiresAt > Date().addingTimeInterval(3500))

        let first = try #require(server.requests.first)
        #expect(first.method == "POST")
        #expect(first.path == "/common/oauth2/v2.0/token")
        #expect(first.headers["content-type"] == "application/x-www-form-urlencoded")
        let firstFields = formFields(first.body)
        #expect(firstFields["grant_type"] == "authorization_code")
        #expect(firstFields["client_id"] == "fixture-client-id")
        #expect(firstFields["code"] == "fixture-code")
        #expect(firstFields["code_verifier"] == "fixture-verifier")
        #expect(firstFields["redirect_uri"] == "http://127.0.0.1:53682")
        #expect(firstFields["scope"] == "offline_access User.Read Calendars.Read")

        let refreshed = try await auth.refreshTokens(
            accountID: "ms:avery.quinn@example.com",
            refreshToken: tokens.refreshToken,
            editing: false
        )
        #expect(refreshed.accessToken == "fixture-access-2")
        #expect(refreshed.refreshToken == "fixture-refresh-2")
        let second = try #require(server.requests.last)
        let secondFields = formFields(second.body)
        #expect(secondFields["grant_type"] == "refresh_token")
        #expect(secondFields["refresh_token"] == "fixture-refresh")
        #expect(secondFields["scope"] == "offline_access User.Read Calendars.Read")
        #expect(try auth.loadTokens(for: "ms:avery.quinn@example.com")?.refreshToken == "fixture-refresh-2")

        let storedToken = try await auth.accessToken(
            for: CalendarAccount(id: "ms:avery.quinn@example.com",
                                 email: "avery.quinn@example.com",
                                 provider: .microsoft)
        )
        #expect(storedToken == "fixture-access-2")
    }

    private func fixtureEvent() -> UnifiedCalendarEvent {
        UnifiedCalendarEvent(
            id: "evt-1",
            title: "Fixture planning",
            startDate: date("2026-12-18T14:00:00Z"),
            endDate: date("2026-12-18T15:00:00Z"),
            isAllDay: false,
            source: .microsoftCalendar,
            calendarID: calendar.id,
            calendarOccurrence: CalendarOccurrenceReference(
                provider: .microsoftCalendar,
                calendarID: calendar.id,
                eventID: "evt-1",
                originalStartTime: date("2026-12-18T14:00:00Z")
            ),
            notes: "Old notes",
            accountID: account.id,
            calendarName: calendar.name,
            guests: [
                CalendarEventGuest(email: "avery.quinn@example.com", name: "Avery Quinn", response: .accepted,
                                   isSelf: true, isOrganizer: true, isOptional: false),
                CalendarEventGuest(email: "jordan.vale@example.com", name: "Jordan Vale", response: .needsAction,
                                   isSelf: false, isOrganizer: false, isOptional: false),
            ],
            myResponse: .accepted,
            isOrganizer: true,
            canModify: true,
            isRecurring: false
        )
    }
}
