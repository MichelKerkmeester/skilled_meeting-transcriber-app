// ───────────────────────────────────────────────────────────────
// MODULE: Calendar Account Loop Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SwiftUI
import TranscriberCore
import Testing
@testable import TranscriberApp

private enum FixtureLoopFailure: LocalizedError {
    case failed
    var errorDescription: String? { "fixture failure" }
}

private func testDate(_ iso: String) -> Date {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter.date(from: iso)!
}

func testEvent(
    id: String,
    title: String,
    start: Date,
    end: Date? = nil,
    source: UnifiedCalendarEvent.CalendarSource = .googleCalendar,
    calendarID: String? = "cal-1",
    accountID: String? = "acc-1",
    location: String? = "Room 1",
    notes: String? = "Old notes",
    guests: [CalendarEventGuest] = [],
    canModify: Bool = true,
    myResponse: CalendarEventResponse? = .needsAction
) -> UnifiedCalendarEvent {
    UnifiedCalendarEvent(
        id: id,
        title: title,
        startDate: start,
        endDate: end ?? start.addingTimeInterval(1800),
        isAllDay: false,
        source: source,
        calendarID: calendarID,
        calendarOccurrence: CalendarOccurrenceReference(
            provider: source.occurrenceProvider,
            calendarID: calendarID,
            eventID: id,
            originalStartTime: start
        ),
        location: location,
        notes: notes,
        accountID: accountID,
        calendarName: "Calendar",
        guests: guests,
        myResponse: myResponse,
        isOrganizer: true,
        canModify: canModify,
        isRecurring: false
    )
}

@MainActor
final class RecordingEditingClient: CalendarEventEditingClient {
    struct UpdateCall {
        let eventID: String
        let draft: CalendarEventDraft
        let calendarID: String
        let accountID: String
    }

    struct DeleteCall {
        let eventID: String
        let notify: Bool
        let accountID: String
    }

    struct RespondCall {
        let eventID: String
        let response: CalendarEventResponse
        let calendarID: String
    }

    var createdCalls: [(CalendarEventDraft, String, String)] = []
    var updatedCalls: [UpdateCall] = []
    var deletedCalls: [DeleteCall] = []
    var respondedCalls: [RespondCall] = []

    func create(
        _ draft: CalendarEventDraft,
        in calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        createdCalls.append((draft, calendar.id, account.id))
        return testEvent(
            id: "created-event",
            title: draft.title,
            start: draft.start,
            end: draft.end,
            source: account.provider == .microsoft ? .microsoftCalendar : .googleCalendar,
            calendarID: calendar.id,
            accountID: account.id,
            location: draft.location.isEmpty ? nil : draft.location,
            notes: draft.notes.isEmpty ? nil : draft.notes,
            canModify: true,
            myResponse: .accepted
        )
    }

    func update(
        _ event: UnifiedCalendarEvent,
        with draft: CalendarEventDraft,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        updatedCalls.append(UpdateCall(eventID: event.id, draft: draft, calendarID: calendar.id, accountID: account.id))
        return testEvent(
            id: event.id,
            title: draft.title,
            start: draft.start,
            end: draft.end,
            source: event.source,
            calendarID: calendar.id,
            accountID: account.id,
            location: draft.location,
            notes: draft.notes,
            canModify: true,
            myResponse: event.myResponse
        )
    }

    func delete(_ event: UnifiedCalendarEvent, notify: Bool, account: CalendarAccount) async throws {
        deletedCalls.append(DeleteCall(eventID: event.id, notify: notify, accountID: account.id))
    }

    func respond(
        _ event: UnifiedCalendarEvent,
        _ response: CalendarEventResponse,
        calendar: CalendarAccountCalendar,
        account: CalendarAccount
    ) async throws -> UnifiedCalendarEvent? {
        respondedCalls.append(RespondCall(eventID: event.id, response: response, calendarID: calendar.id))
        return testEvent(
            id: event.id,
            title: event.title,
            start: event.startDate,
            end: event.endDate,
            source: event.source,
            calendarID: calendar.id,
            accountID: account.id,
            location: event.location,
            notes: event.notes,
            canModify: event.canModify,
            myResponse: response
        )
    }
}

private final class GoogleRequestRecorder {
    private(set) var requests: [URLRequest] = []
    func record(_ request: URLRequest) { requests.append(request) }
}

@Suite("Calendar account loop")
@MainActor
struct CalendarAccountLoopTests {
    private let googleAccount = CalendarAccount(
        id: "google:jordan.vale@example.com",
        email: "jordan.vale@example.com",
        provider: .google
    )
    private let microsoftAccount = CalendarAccount(
        id: "ms:avery.quinn@example.com",
        email: "avery.quinn@example.com",
        provider: .microsoft
    )
    private let googleCalendar = CalendarAccountCalendar(
        id: "primary",
        accountID: "google:jordan.vale@example.com",
        name: "Primary",
        isPrimary: true,
        colorHex: nil,
        accessRole: "writer",
        onlineMeetingProvider: nil
    )

    private var range: DateInterval {
        DateInterval(start: testDate("2026-12-18T00:00:00Z"), end: testDate("2026-12-19T00:00:00Z"))
    }

    private func makeController() throws -> TranscriberController {
        let support = FileManager.default.temporaryDirectory
            .appendingPathComponent("calendar-account-controller-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let store = DictationStore(databaseURL: support.appendingPathComponent("transcriber.db"))
        try store.migrateIfNeeded()
        return TranscriberController(
            runtime: RuntimePaths(repoRoot: support, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: store,
            configStore: makeTestConfigStore()
        )
    }

    // MARK: - Account loop

    /// Every answer of a loop, joined the way the controller joins them.
    private func joined(_ loop: CalendarAccountLoop) async -> CalendarAccountFetchResult {
        var answers = CalendarAnswers()
        let ids = loop.accounts.filter(\.isEnabled).map(\.id)
        answers.keep(ids)
        let questions = Dictionary(uniqueKeysWithValues: ids.map { ($0, answers.ask($0, at: range.start, upTo: range.end)) })
        for await arrival in loop.answers(range: range) {
            switch arrival {
            case .answer(let id, let result):
                guard let question = questions[id] else { Issue.record("an account that is off answered"); continue }
                let isUsed = answers.settle(question, result)
                #expect(isUsed)
            case .failure(let id, let error):
                guard let question = questions[id] else { Issue.record("an account that is off answered"); continue }
                answers.fail(question, error)
            }
        }
        let decision = CalendarMeetings.decide(answers, at: range.start, keys: .init(), shownIDs: [],
                                               accountsUntil: range.end, disabledCalendarIDs: [])
        return CalendarAccountFetchResult(calendars: answers.calendars, events: decision.list, errors: answers.errors)
    }

    @Test("a failing account collects its error and the others still return")
    func failingAccountDoesNotFailFetch() async {
        let accounts = [
            CalendarAccount(id: "ms:bad@example.com", email: "bad@example.com", provider: .microsoft),
            googleAccount,
        ]
        let loop = CalendarAccountLoop(accounts: accounts) { account, _, _ in
            if account.provider == .microsoft { throw FixtureLoopFailure.failed }
            return CalendarAccountFetchResult(events: [
                testEvent(id: "good", title: "Good event", start: testDate("2026-12-18T10:00:00Z")),
            ])
        }

        let result = await joined(loop)
        #expect(result.events.map(\.title) == ["Good event"])
        #expect(result.errors.count == 1)
        #expect(result.errors[0].contains("bad@example.com"))
        #expect(result.errors[0].contains("fixture failure"))
    }

    @Test("the same meeting across accounts appears once")
    func sameMeetingAcrossAccountsAppearsOnce() async {
        let accounts = [googleAccount, microsoftAccount]
        let loop = CalendarAccountLoop(accounts: accounts) { account, _, _ in
            let source: UnifiedCalendarEvent.CalendarSource = account.provider == .microsoft ? .microsoftCalendar : .googleCalendar
            return CalendarAccountFetchResult(events: [
                testEvent(id: "shared", title: "Shared meeting",
                          start: testDate("2026-12-18T10:00:00Z"), source: source),
            ])
        }

        let result = await joined(loop)
        #expect(result.events.count == 1)
        #expect(result.events[0].title == "Shared meeting")
        #expect(result.errors.isEmpty)
    }

    @Test("an event id collision across accounts keeps the first copy")
    func collisionCaseKeepsFirstCopy() async {
        let accounts = [googleAccount, microsoftAccount]
        let loop = CalendarAccountLoop(accounts: accounts) { account, _, _ in
            let title = account.provider == .microsoft ? "Second copy" : "First copy"
            let start = account.provider == .microsoft
                ? testDate("2026-12-18T16:00:00Z")
                : testDate("2026-12-18T15:00:00Z")
            return CalendarAccountFetchResult(events: [
                testEvent(id: "collision", title: title, start: start),
                testEvent(id: "other", title: "Earlier event", start: testDate("2026-12-18T09:00:00Z")),
            ])
        }

        let result = await joined(loop)
        #expect(result.events.map(\.title) == ["Earlier event", "First copy"])
        #expect(result.events.count == 2)
    }

    @Test("disabled accounts are skipped and per-calendar errors survive")
    func disabledAccountAndPerCalendarErrors() async {
        let disabled = CalendarAccount(id: "google:disabled@example.com",
                                       email: "disabled@example.com",
                                       provider: .google,
                                       isEnabled: false)
        var fetchedIDs: [String] = []
        let loop = CalendarAccountLoop(accounts: [disabled, googleAccount]) { account, _, _ in
            fetchedIDs.append(account.id)
            return CalendarAccountFetchResult(
                events: [testEvent(id: "kept", title: "Kept event", start: testDate("2026-12-18T10:00:00Z"))],
                errors: ["Team: HTTP 500"]
            )
        }

        let result = await joined(loop)
        #expect(fetchedIDs == [googleAccount.id])
        #expect(result.events.map(\.title) == ["Kept event"])
        #expect(result.errors == ["Team: HTTP 500"])
    }

    // MARK: - Consent and presentation

    @Test("write consent defaults off and persists per account")
    func consentStoreDefaultsOff() throws {
        let suiteName = "calendar-consent-test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = CalendarWriteConsentStore(defaults: defaults)
        #expect(!store.isConsented("acc-1"))
        store.setConsent(true, for: "acc-1")
        #expect(store.isConsented("acc-1"))
        #expect(!store.isConsented("acc-2"))
        let reopened = CalendarWriteConsentStore(defaults: defaults)
        #expect(reopened.isConsented("acc-1"))
        reopened.setConsent(false, for: "acc-1")
        #expect(!store.isConsented("acc-1"))

        let memory = CalendarWriteConsentStore(defaults: nil)
        #expect(!memory.isConsented("acc-1"))
        memory.setConsent(true, for: "acc-1")
        #expect(memory.isConsented("acc-1"))
        memory.setConsent(false, for: "acc-1")
        #expect(!memory.isConsented("acc-1"))

        let accounts = [googleAccount]
        let memoryAccounts = CalendarAccountStore(defaults: nil, initialAccounts: accounts)
        #expect(memoryAccounts.load() == accounts)
        var changed = accounts
        changed[0].isEnabled = false
        memoryAccounts.save(changed)
        #expect(memoryAccounts.load().first?.isEnabled == false)
    }

    @Test("write scopes stay off without consent for both providers")
    func writeScopesStayOffWithoutConsent() throws {
        #expect(GoogleCalendarAuthManager.scope(editing: false)
                == "https://www.googleapis.com/auth/calendar.events.readonly")
        let editingScopes = GoogleCalendarAuthManager.scope(editing: true)
            .split(separator: " ").map(String.init)
        #expect(editingScopes == [
            "https://www.googleapis.com/auth/calendar.events.readonly",
            "https://www.googleapis.com/auth/calendar.events",
        ])
        #expect(!GoogleCalendarAuthManager.scope(editing: false).contains("auth/calendar.events \""))

        #expect(CalendarAccountsPresentation.writeAccessLabel(consented: false) == "View only")
        #expect(CalendarAccountsPresentation.writeAccessLabel(consented: true) == "Can edit events")
        #expect(CalendarAccountsPresentation.consentButtonTitle(consented: false) == "Allow editing")
        #expect(CalendarAccountsPresentation.consentButtonTitle(consented: true) == "Turn off editing")
        #expect(CalendarAccountsPresentation.microsoftStatus(configured: false).contains("not configured"))
        #expect(CalendarAccountsPresentation.appRegistrationsURL?.scheme == "https")
        #expect(CalendarAccountsPresentation.microsoftStatus(configured: true) == "Microsoft Graph is configured.")

        let suiteName = "calendar-auth-settings-test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        #expect(!MicrosoftCalendarAuthSettings.load(from: defaults).isConfigured)
    }

    // MARK: - Editing refusal and round trips

    @Test("editing UI stays hidden without consent and refuses writes")
    func editingUIHiddenWithoutConsent() async {
        let client = RecordingEditingClient()
        let event = testEvent(
            id: "evt-1",
            title: "Fixture planning",
            start: testDate("2026-12-18T14:00:00Z"),
            canModify: true,
            myResponse: .needsAction
        )
        let model = CalendarEventEditorModel(
            event: event,
            calendar: googleCalendar,
            account: googleAccount,
            client: client,
            isWriteConsented: false
        )
        #expect(!model.canEdit)
        #expect(!model.showsEditActions)
        #expect(!model.showsDeleteAction)
        #expect(!model.showsRSVP)
        model.startEditing()
        #expect(model.mode == .detail)
        model.requestDelete()
        #expect(model.mode == .detail)

        await model.save()
        #expect(model.error == CalendarEditingCopy.writeNotConsented)
        await model.delete(notify: true)
        #expect(model.error == CalendarEditingCopy.writeNotConsented)
        await model.respond(.accepted)
        #expect(model.error == CalendarEditingCopy.writeNotConsented)
        #expect(client.updatedCalls.isEmpty)
        #expect(client.deletedCalls.isEmpty)
        #expect(client.respondedCalls.isEmpty)

        let newModel = CalendarNewEventModel(
            day: testDate("2026-12-18T12:00:00Z"),
            targets: [CalendarEventWriteTarget(account: googleAccount, calendar: googleCalendar)],
            client: client,
            isWriteConsented: false,
            now: testDate("2026-12-18T10:00:00Z")
        )
        #expect(!newModel.canCreate)
        await newModel.create()
        #expect(newModel.error == CalendarEditingCopy.writeNotConsented)
        #expect(client.createdCalls.isEmpty)
        #expect(!newModel.finished)
    }

    @Test("detail, edit, delete confirm and RSVP round-trip through the client")
    func editingPopoverRoundTripsThroughClient() async {
        let client = RecordingEditingClient()
        let event = testEvent(
            id: "evt-1",
            title: "Fixture planning",
            start: testDate("2026-12-18T14:00:00Z"),
            canModify: true,
            myResponse: .needsAction
        )
        let model = CalendarEventEditorModel(
            event: event,
            calendar: googleCalendar,
            account: googleAccount,
            client: client,
            isWriteConsented: true
        )
        #expect(model.mode == .detail)
        #expect(model.showsEditActions)
        #expect(model.showsDeleteAction)
        #expect(model.showsRSVP)

        model.startEditing()
        #expect(model.mode == .edit)
        #expect(model.draft.title == "Fixture planning")
        #expect(model.draft.location == "Room 1")
        #expect(model.draft.notes == "Old notes")
        model.draft.title = "Fixture updated"
        model.draft.location = "Room 2"
        model.draft.notes = "New notes"
        await model.save()
        #expect(model.mode == .detail)
        #expect(model.error == nil)
        #expect(model.updatedEvent?.title == "Fixture updated")
        #expect(client.updatedCalls.count == 1)
        #expect(client.updatedCalls.first?.draft.title == "Fixture updated")
        #expect(client.updatedCalls.first?.eventID == "evt-1")

        model.requestDelete()
        #expect(model.mode == .confirmDelete)
        model.cancelDelete()
        #expect(model.mode == .detail)
        model.requestDelete()
        await model.delete(notify: true)
        #expect(model.didDelete)
        #expect(model.error == nil)
        #expect(client.deletedCalls.count == 1)
        #expect(client.deletedCalls.first?.notify == true)
        #expect(client.deletedCalls.first?.eventID == "evt-1")

        await model.respond(.accepted)
        #expect(model.error == nil)
        #expect(client.respondedCalls.count == 1)
        #expect(client.respondedCalls.first?.response == .accepted)
        #expect(model.updatedEvent?.myResponse == .accepted)
    }

    @Test("an invalid range keeps the destination and draft available for correction")
    func correctInvalidRange() async {
        let client = RecordingEditingClient()
        let target = CalendarEventWriteTarget(account: googleAccount, calendar: googleCalendar)
        let model = CalendarNewEventModel(day: range.start, targets: [target], client: client, isWriteConsented: true)
        model.draft.title = "Review"
        model.draft.end = model.draft.start
        #expect(!model.canCreate)
        await model.create()
        #expect(!model.finished)
        #expect(model.selectedTarget?.calendar.id == googleCalendar.id)
        #expect(model.draft.title == "Review")
        model.draft.end = model.draft.start.addingTimeInterval(1800)
        #expect(model.canCreate)
    }

    @Test("a calendar card too narrow for its title and actions trails them on the content's right line",
          arguments: [CGFloat(372), 220])
    func wrappedCalendarActionsTrail(width: CGFloat) async throws {
        let card = CalendarCard(title: "Calendar accounts") {
            Button {} label: { TranscriberButtonLabel("Connect Google") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
            Button {} label: { TranscriberButtonLabel("Connect Microsoft") }
                .buttonStyle(.transcriber(.secondary, size: .regular))
        } content: {
            EmptyView()
        }
        let probe = RenderedViewProbe(card, width: rem(width), height: rem(200))
        await probe.settle()
        defer { probe.close() }
        let title = try #require(probe.node(containing: "Calendar accounts"))
        let google = try #require(probe.node(label: "Connect Google"))
        let microsoft = try #require(probe.node(label: "Connect Microsoft"))
        let rightLine = probe.window.frame.maxX - CalendarCardMetrics.innerPadding
        #expect(microsoft.frame.maxY <= title.frame.minY, "the actions did not wrap")
        #expect(abs(microsoft.frame.maxX - rightLine) <= 1.5, "\(microsoft.frame.maxX) of \(rightLine)")
        // Under each other, both end on that line.
        if google.frame.minY >= microsoft.frame.maxY {
            #expect(abs(google.frame.maxX - rightLine) <= 1.5, "\(google.frame.maxX) of \(rightLine)")
        }
    }

    @Test("the typed time keeps the leading zero of a 24 hour clock")
    func typedTimeText() throws {
        let zone = try #require(TimeZone(identifier: "Europe/Amsterdam"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let early = try #require(calendar.date(from: DateComponents(year: 2027, month: 3, day: 9, hour: 3, minute: 46)))
        #expect(CalendarTimeEntry.text(early, locale: Locale(identifier: "en_150"), timeZone: zone) == "03:46")
    }

    @Test("a typed event time reads in the common forms and a new day keeps the hour")
    func eventTimeEntry() throws {
        let cases: [(String, Int, Int)] = [("9", 9, 0), ("9:30", 9, 30), ("0930", 9, 30), ("14.30", 14, 30),
                                           ("2:30 PM", 14, 30), ("12 am", 0, 0), ("12pm", 12, 0), ("00:05", 0, 5)]
        for (text, hour, minute) in cases {
            let time = try #require(CalendarTimeEntry.parse(text), "\(text) was not read")
            #expect(time.hour == hour && time.minute == minute, "\(text)")
        }
        for text in ["", "noon", "25:00", "9:75", "13 pm", "9:3", "12:30:10", "-1"] {
            #expect(CalendarTimeEntry.parse(text) == nil, "\(text) was read as a time")
        }
        let calendar = Calendar.current
        let time = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 14, minute: 25)))
        let day = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22)))
        let moved = calendar.dateComponents([.day, .hour, .minute], from: CalendarTimeEntry.date(on: day, keepingTimeOf: time))
        #expect(moved.day == 22 && moved.hour == 14 && moved.minute == 25)
    }

    @Test("opening an event form replaces the other form and editing starts only when asked")
    func eventFormsOpenOneAtATime() {
        let client = RecordingEditingClient()
        let target = CalendarEventWriteTarget(account: googleAccount, calendar: googleCalendar)
        let event = testEvent(id: "form", title: "Review", start: range.start)
        let editor = CalendarEventEditorModel(event: event, calendar: googleCalendar, account: googleAccount,
                                              client: client, isWriteConsented: true)
        let forms = CalendarEventForms()
        #expect(!forms.isOpen)
        forms.open(editor, editing: false)
        #expect(forms.isOpen && editor.mode == .detail)
        forms.open(CalendarNewEventModel(day: range.start, targets: [target], client: client, isWriteConsented: true))
        #expect(forms.editor == nil && forms.newEvent != nil)
        forms.open(editor, editing: true)
        #expect(forms.newEvent == nil && editor.mode == .edit)
        forms.close()
        #expect(!forms.isOpen)
    }

    @Test("the new-event form round-trips through the client")
    func newEventFormRoundTripsThroughClient() async {
        let client = RecordingEditingClient()
        let target = CalendarEventWriteTarget(account: googleAccount, calendar: googleCalendar)
        let model = CalendarNewEventModel(
            day: testDate("2026-12-19T12:00:00Z"),
            targets: [target],
            client: client,
            isWriteConsented: true,
            now: testDate("2026-12-19T10:15:00Z")
        )
        #expect(model.canCreate)
        model.selectedTargetIndex = model.targets.count
        #expect(!model.canCreate)
        #expect(model.selectedTarget == nil)
        model.selectedTargetIndex = 0
        model.draft.title = "Fixture new event"
        model.draft.location = "Room 3"
        await model.create()
        #expect(model.finished)
        #expect(model.error == nil)
        #expect(model.createdEvent?.title == "Fixture new event")
        #expect(model.createdEvent?.location == "Room 3")
        #expect(client.createdCalls.count == 1)
        #expect(client.createdCalls.first?.0.title == "Fixture new event")
        #expect(client.createdCalls.first?.1 == googleCalendar.id)
        #expect(client.createdCalls.first?.2 == googleAccount.id)

        let invalid = CalendarNewEventModel(
            day: testDate("2026-12-19T12:00:00Z"),
            targets: [target],
            client: client,
            isWriteConsented: true,
            now: testDate("2026-12-19T10:15:00Z")
        )
        invalid.draft.end = invalid.draft.start.addingTimeInterval(-60)
        #expect(!invalid.draft.isValid)
        await invalid.create()
        #expect(invalid.error != nil)
        #expect(!invalid.finished)
        #expect(client.createdCalls.count == 1)
    }

    @Test("Google write operations round-trip with consent and refuse without it")
    func googleWriteClientRoundTrips() async throws {
        let recorder = GoogleRequestRecorder()
        let transport: CalendarHTTPTransport = { request in
            recorder.record(request)
            if request.httpMethod == "DELETE" {
                return CalendarHTTPResponse(data: Data(), statusCode: 204)
            }
            var title = "Fixture Google event"
            if let data = request.httpBody,
               let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let summary = object["summary"] as? String {
                title = summary
            }
            let json = """
            {"id":"evt-1","summary":"\(title)",
             "start":{"dateTime":"2026-12-18T14:00:00Z"},
             "end":{"dateTime":"2026-12-18T15:00:00Z"}}
            """
            return CalendarHTTPResponse(data: Data(json.utf8), statusCode: 200)
        }
        let client = GoogleCalendarWriteClient(
            transport: transport,
            tokenProvider: { _, _ in "fixture-token" },
            isWriteConsented: { _ in true }
        )
        var draft = CalendarEventDraft()
        draft.title = "Fixture Google event"
        draft.start = testDate("2026-12-18T14:00:00Z")
        draft.end = testDate("2026-12-18T15:00:00Z")
        draft.location = "Room 1"
        draft.notes = "Fixture notes"

        let created = try #require(try await client.create(draft, in: googleCalendar, account: googleAccount))
        #expect(created.title == "Fixture Google event")
        let createRequest = try #require(recorder.requests.last)
        #expect(createRequest.httpMethod == "POST")
        #expect(createRequest.url?.path == "/calendar/v3/calendars/primary/events")
        #expect(createRequest.url?.query?.contains("conferenceDataVersion=1") == true)
        #expect(createRequest.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-token")
        let createData = try #require(createRequest.httpBody)
        let createBody = try #require(try JSONSerialization.jsonObject(with: createData) as? [String: Any])
        #expect(createBody["summary"] as? String == "Fixture Google event")
        #expect(createBody["description"] as? String == "Fixture notes")
        #expect((createBody["location"] as? String) == "Room 1")

        var updateDraft = CalendarEventDraft(created)
        updateDraft.title = "Fixture changed"
        let updated = try #require(try await client.update(created, with: updateDraft, calendar: googleCalendar, account: googleAccount))
        #expect(updated.title == "Fixture changed")
        let updateRequest = try #require(recorder.requests.last)
        #expect(updateRequest.httpMethod == "PATCH")
        #expect(updateRequest.url?.path == "/calendar/v3/calendars/primary/events/evt-1")
        #expect(updateRequest.url?.query?.contains("sendUpdates=none") == true)

        try await client.delete(created, notify: true, account: googleAccount)
        let deleteRequest = try #require(recorder.requests.last)
        #expect(deleteRequest.httpMethod == "DELETE")
        #expect(deleteRequest.url?.path == "/calendar/v3/calendars/primary/events/evt-1")
        #expect(deleteRequest.url?.query?.contains("sendUpdates=all") == true)

        let guestEvent = testEvent(
            id: "evt-1",
            title: "Fixture Google event",
            start: testDate("2026-12-18T14:00:00Z"),
            source: .googleCalendar,
            calendarID: "primary",
            accountID: googleAccount.id,
            guests: [
                CalendarEventGuest(email: "jordan.vale@example.com", name: "Jordan Vale", response: .needsAction,
                                   isSelf: true, isOrganizer: false, isOptional: false),
                CalendarEventGuest(email: "avery.quinn@example.com", name: "Avery Quinn", response: .accepted,
                                   isSelf: false, isOrganizer: true, isOptional: false),
            ],
            canModify: true,
            myResponse: .needsAction
        )
        let responded = try #require(try await client.respond(guestEvent, .declined, calendar: googleCalendar, account: googleAccount))
        #expect(responded.title == "Fixture Google event")
        let respondRequest = try #require(recorder.requests.last)
        #expect(respondRequest.httpMethod == "PATCH")
        let respondData = try #require(respondRequest.httpBody)
        let respondBody = try #require(try JSONSerialization.jsonObject(with: respondData) as? [String: Any])
        let attendees = try #require(respondBody["attendees"] as? [[String: Any]])
        #expect(attendees.count == 2)
        #expect(attendees[0]["responseStatus"] as? String == "declined")
        #expect(attendees[1]["responseStatus"] as? String == "accepted")

        let refused = GoogleCalendarWriteClient(
            transport: transport,
            tokenProvider: { _, _ in "fixture-token" },
            isWriteConsented: { _ in false }
        )
        let countBefore = recorder.requests.count
        do {
            _ = try await refused.create(draft, in: googleCalendar, account: googleAccount)
            Issue.record("Google write ran without consent")
        } catch let error as CalendarClientError {
            guard case .writeNotConsented = error else {
                Issue.record("unexpected error \(error)")
                return
            }
        }
        #expect(recorder.requests.count == countBefore)
    }

    // MARK: - Controller and settings wiring

    @Test("account store keeps the first account for a duplicate id")
    func accountStoreDeduplicatesIDs() throws {
        let first = CalendarAccount(id: "dup", email: "first@example.com", provider: .google)
        let second = CalendarAccount(id: "dup", email: "second@example.com", provider: .google)
        let store = CalendarAccountStore(defaults: nil, initialAccounts: [first, second])
        #expect(store.load().map(\.email) == ["first@example.com"])
        #expect(!store.add(second))
        #expect(store.add(CalendarAccount(id: "other", email: "third@example.com", provider: .google)))
        #expect(store.load().count == 2)

        let controller = try makeController()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [first, second])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.refreshCalendarAccounts()
        #expect(controller.appState.calendarAccounts.map(\.id) == ["dup"])
        #expect(controller.appState.calendarAccountWriteConsent["dup"] == false)
    }

    @Test("upcoming events refresh runs the account loop and keeps its errors")
    func controllerRefreshUsesAccountLoop() async throws {
        let controller = try makeController()
        let now = Date()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount, microsoftAccount])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] },
                                                   accessStatus: { .denied }, requestAccess: { false })
        let event = testEvent(
            id: "account-event",
            title: "Account event",
            start: now.addingTimeInterval(600),
            end: now.addingTimeInterval(1200),
            source: .googleCalendar,
            calendarID: googleCalendar.id,
            accountID: googleAccount.id
        )
        controller.calendarAccountFetcher = { account, _, _ in
            if account.provider == .microsoft { throw FixtureLoopFailure.failed }
            return CalendarAccountFetchResult(calendars: [self.googleCalendar], events: [event])
        }

        let refreshed = await controller.refreshUpcomingCalendarEvents()
        #expect(refreshed)
        #expect(controller.appState.upcomingCalendarEvents.map(\.id) == ["account-event"])
        #expect(controller.appState.upcomingCalendarEvents.first?.accountID == googleAccount.id)
        #expect(controller.calendarAccountCalendars.map(\.id) == ["primary"])
        #expect(controller.calendarAccountFetchErrors.count == 1)
        #expect(controller.calendarAccountFetchErrors[0].contains("avery.quinn@example.com"))
    }

    @Test("the controller builds provider editing clients and routes writes per account")
    func controllerBuildsEditingClients() async throws {
        let controller = try makeController()
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        let googleClient = try #require(controller.calendarEditingClient(for: googleAccount))
        #expect(googleClient is GoogleCalendarWriteClient)
        let microsoftClient = try #require(controller.calendarEditingClient(for: microsoftAccount))
        #expect(microsoftClient is MicrosoftCalendarClient)
        let appleAccount = CalendarAccount(id: "mac:user@example.com", email: "user@example.com", provider: .apple)
        #expect(controller.calendarEditingClient(for: appleAccount) == nil)

        let event = testEvent(
            id: "evt-1",
            title: "Fixture planning",
            start: testDate("2026-12-18T14:00:00Z"),
            source: .googleCalendar,
            calendarID: googleCalendar.id,
            accountID: googleAccount.id,
            canModify: true
        )
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount])
        let model = try #require(controller.makeCalendarEventEditorModel(for: event))
        #expect(model.account.id == googleAccount.id)
        #expect(!model.showsEditActions)

        var draft = CalendarEventDraft()
        draft.title = "Fixture planning"
        draft.start = event.startDate
        draft.end = event.endDate
        do {
            _ = try await controller.calendarRoutingEditingClient().create(draft, in: googleCalendar, account: googleAccount)
            Issue.record("editing client ran without consent")
        } catch let error as CalendarClientError {
            guard case .writeNotConsented = error else {
                Issue.record("unexpected error \(error)")
                return
            }
        }

        controller.setCalendarAccountWriteConsent(googleAccount.id, true)
        let consentedModel = try #require(controller.makeCalendarEventEditorModel(for: event))
        #expect(consentedModel.showsEditActions)
        #expect(controller.calendarAccountStore.load().first?.id == googleAccount.id)
    }

    // MARK: - Typed times and fresh events

    private func newEventModel(_ client: RecordingEditingClient) -> CalendarNewEventModel {
        let model = CalendarNewEventModel(
            day: testDate("2026-12-19T12:00:00Z"), targets: [CalendarEventWriteTarget(account: googleAccount, calendar: googleCalendar)],
            client: client, isWriteConsented: true, now: testDate("2026-12-19T10:15:00Z"))
        model.draft.title = "Fixture"
        return model
    }

    @Test("adding an event uses the time still being typed and refuses one it cannot read")
    func typedTimesCountOnSave() async throws {
        let client = RecordingEditingClient()
        let model = newEventModel(client)
        let length = model.draft.end.timeIntervalSince(model.draft.start)
        model.typed.startTime = .unreadable
        #expect(model.canCreate)
        await model.create()
        #expect(model.refusedTyping && client.createdCalls.isEmpty && !model.finished)

        let typed = CalendarTimeEntry.date(model.draft.start, at: try #require(CalendarTimeEntry.parse("14:25")))
        model.typed.startTime = .readable(typed)
        await model.create()
        let sent = try #require(client.createdCalls.first?.0)
        let parts = Calendar.current.dateComponents([.hour, .minute], from: sent.start)
        #expect(parts.hour == 14 && parts.minute == 25)
        #expect(sent.end.timeIntervalSince(sent.start) == length)
        #expect(!model.refusedTyping && model.finished)
    }

    @Test("a typed end before the start says so while its button is off")
    func typedEndBeforeStart() async {
        let client = RecordingEditingClient()
        let model = newEventModel(client)
        model.typed.endTime = .readable(model.draft.start.addingTimeInterval(-3600))
        #expect(!model.canCreate && model.typed.endsTooEarly(in: model.draft))
        await model.create()
        #expect(client.createdCalls.isEmpty)
        model.typed.endTime = .unreadable
        #expect(model.canCreate && !model.typed.endsTooEarly(in: model.draft))
    }

    @Test("a day typed past the other end of a chat date range moves that end, and only unreadable text is refused")
    func typedChatRange() throws {
        let start = testDate("2026-12-10T00:00:00Z"), end = testDate("2026-12-18T00:00:00Z")
        let early = testDate("2026-12-05T00:00:00Z"), late = testDate("2026-12-20T00:00:00Z")
        let ending = try #require(MeetingChatScopePicker.range(start: start, end: end, typedStart: nil, typedEnd: .readable(early)))
        #expect(ending.from == early && ending.through == early)
        let starting = try #require(MeetingChatScopePicker.range(start: start, end: end, typedStart: .readable(late), typedEnd: nil))
        #expect(starting.from == late && starting.through == late)
        #expect(MeetingChatScopePicker.range(start: start, end: end, typedStart: .unreadable, typedEnd: nil) == nil)
    }

    @Test("saving an event reports it, and editing again starts from the saved event")
    func savedEventIsTheNextDraft() async {
        let client = RecordingEditingClient()
        let event = testEvent(id: "evt", title: "Before", start: range.start, calendarID: googleCalendar.id,
                              accountID: googleAccount.id, canModify: true)
        let model = CalendarEventEditorModel(event: event, calendar: googleCalendar, account: googleAccount,
                                             client: client, isWriteConsented: true)
        var changes: [CalendarEventChange] = []
        model.onChange = { changes.append($0) }
        model.startEditing()
        model.draft.title = "After"
        await model.save()
        #expect(changes == [.saved(model.updatedEvent)] && model.updatedEvent?.title == "After")
        model.startEditing()
        #expect(model.draft.title == "After")
    }

    @Test("a saved or deleted event changes the upcoming list at once and is read again")
    func changedEventRefreshesUpcoming() async throws {
        let controller = try makeController()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] })
        let start = Date().addingTimeInterval(600)
        func event(_ title: String) -> UnifiedCalendarEvent {
            testEvent(id: "evt", title: title, start: start, calendarID: googleCalendar.id, accountID: googleAccount.id)
        }
        var reads = 0
        controller.calendarAccountFetcher = { _, _, _ in
            reads += 1
            return CalendarAccountFetchResult(calendars: [self.googleCalendar], events: [event("After")])
        }
        let fetcher = controller.calendarAccountFetcher
        controller.calendarAccountFetcher = { _, _, _ in CalendarAccountFetchResult(calendars: [self.googleCalendar], events: [event("Before")]) }
        #expect(await controller.refreshUpcomingCalendarEvents())
        controller.calendarAccountFetcher = fetcher
        controller.calendarEventChanged(.saved(event("After")))
        #expect(controller.appState.upcomingCalendarEvents.map(\.title) == ["After"])
        controller.calendarEventChanged(.deleted(event("After")))
        #expect(controller.appState.upcomingCalendarEvents.isEmpty)
        for _ in 0..<100 where controller.appState.upcomingCalendarEvents.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
        #expect(reads > 0 && controller.appState.upcomingCalendarEvents.map(\.title) == ["After"])

        // An account that is switched off takes its meetings along at once.
        controller.setCalendarAccountEnabled(googleAccount.id, false)
        #expect(controller.appState.upcomingCalendarEvents.isEmpty)
    }

    /// Holds each account read until the test answers it, like a server that accepts and says nothing.
    @MainActor
    private final class StalledServer {
        private(set) var waiting: [CheckedContinuation<[UnifiedCalendarEvent], Never>] = []
        func read() async -> [UnifiedCalendarEvent] { await withCheckedContinuation { waiting.append($0) } }
        func waitForReads(_ count: Int) async {
            for _ in 0..<250 where waiting.count < count { try? await Task.sleep(for: .milliseconds(20)) }
        }
    }

    @Test("a stalled account holds back neither the Mac's meetings nor its own late answer")
    func stalledAccountKeepsPromptsRunning() async throws {
        let controller = try makeController()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        let start = Date().addingTimeInterval(600)
        func event(_ id: String, _ source: UnifiedCalendarEvent.CalendarSource = .googleCalendar) -> UnifiedCalendarEvent {
            testEvent(id: id, title: id, start: start, source: source, calendarID: googleCalendar.id, accountID: googleAccount.id)
        }
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in
            [testEvent(id: "mac", title: "mac", start: start, source: .eventKit, accountID: nil)]
        })
        let server = StalledServer()
        controller.calendarAccountFetcher = { _, _, _ in CalendarAccountFetchResult(events: await server.read()) }
        func shown() -> Set<String> { Set(controller.appState.upcomingCalendarEvents.map(\.id)) }

        // Every minute asks again while the first question is still open. Each one runs the checks.
        var checks = 0
        let first = Task { await controller.refreshUpcomingCalendarEvents { checks += 1 } }
        await server.waitForReads(1)
        #expect(checks == 1 && shown() == ["mac"])
        let second = Task { await controller.refreshUpcomingCalendarEvents { checks += 1 } }
        await server.waitForReads(2)
        #expect(checks == 2)
        try #require(server.waiting.count == 2)

        // The first answer is late but nothing newer has arrived, so it counts.
        server.waiting[0].resume(returning: [event("late")])
        #expect(await first.value)
        #expect(checks == 3 && shown() == ["mac", "late"])

        // A change retires the answers still on their way. The next ones are asked after it.
        controller.calendarEventChanged(.deleted(event("late")))
        #expect(shown() == ["mac"])
        await server.waitForReads(3)
        server.waiting[1].resume(returning: [event("late")])
        #expect(await second.value)
        #expect(shown() == ["mac"])
        try #require(server.waiting.count == 3)
        server.waiting[2].resume(returning: [event("fresh")])
        for _ in 0..<100 where !shown().contains("fresh") { try await Task.sleep(for: .milliseconds(20)) }
        #expect(shown() == ["mac", "fresh"])
    }

    @Test("a healthy account is shown and may be acted on while another one stalls")
    func healthyAccountDoesNotWait() async throws {
        let controller = try makeController()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount, microsoftAccount])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] })
        let start = Date().addingTimeInterval(600)
        let server = StalledServer()
        let stalled = googleAccount.id
        controller.calendarAccountFetcher = { account, _, _ in
            if account.id == stalled { return CalendarAccountFetchResult(events: await server.read()) }
            return CalendarAccountFetchResult(events: [testEvent(id: "healthy", title: "healthy", start: start, accountID: account.id)])
        }
        var acted: [Set<String>] = []
        let refresh = Task {
            await controller.refreshUpcomingCalendarEvents { acted.append(Set(controller.calendarEventsToActOn().map(\.id))) }
        }
        await server.waitForReads(1)
        for _ in 0..<250 where acted.count < 2 { try await Task.sleep(for: .milliseconds(20)) }
        #expect(controller.appState.upcomingCalendarEvents.map(\.id) == ["healthy"])
        #expect(acted.prefix(2) == [[], ["healthy"]])
        try #require(server.waiting.count == 1)
        server.waiting[0].resume(returning: [])
        #expect(await refresh.value)
    }

    @Test("a night old account answer is shown but not acted on until the account confirms it")
    func cancelledMeetingIsNotActedOn() async throws {
        let controller = try makeController()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        let old = Date().addingTimeInterval(600), moved = Date().addingTimeInterval(4200)
        let link = try #require(URL(string: "https://meet.google.com/abc-defg-hij"))
        func event(_ title: String, _ start: Date) -> UnifiedCalendarEvent {
            var event = testEvent(id: title, title: title, start: start, accountID: googleAccount.id)
            event.meetingURL = link
            return event
        }
        // The account last answered before the Mac slept. Since then the Mac heard the new time of "moved".
        controller.calendarAnswers.keep([googleAccount.id])
        let night = Date().addingTimeInterval(-18_000)
        let question = controller.calendarAnswers.ask(googleAccount.id, at: night, upTo: moved.addingTimeInterval(3600))
        controller.calendarAnswers.settle(question, CalendarAccountFetchResult(
            events: [event("cancelled", old), event("moved", old), event("stays", old)]))
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in
            [testEvent(id: "mac-moved", title: "moved", start: moved, source: .eventKit, accountID: nil),
             testEvent(id: "mac-stays", title: "stays", start: old, source: .eventKit, accountID: nil)]
        })
        controller.calendarAccountFetcher = { _, _, _ in CalendarAccountFetchResult(events: [event("moved", moved), event("stays", old)]) }
        var shown: [Set<String>] = [], acted: [[UnifiedCalendarEvent]] = []
        #expect(await controller.refreshUpcomingCalendarEvents {
            shown.append(Set(controller.appState.upcomingCalendarEvents.map(\.id)))
            acted.append(controller.calendarEventsToActOn())
        })
        try #require(acted.count == 2)
        #expect(shown[0].contains("cancelled"))
        #expect(Set(acted[0].map(\.id)) == ["mac-moved", "mac-stays"])
        #expect(acted[0].first { $0.id == "mac-stays" }?.meetingURL == link)
        #expect(Set(acted[1].map(\.id)) == ["mac-moved", "mac-stays"] && shown[1] == ["mac-moved", "mac-stays"])
    }

    @Test("round 5: a meeting moved out of the range is asked for by its ID and starts nothing at its old time")
    func movedOutOfTheRange() async throws {
        let link = try #require(URL(string: "https://meet.google.com/abc-defg-hij"))
        let old = Date().addingTimeInterval(-30), later = Date().addingTimeInterval(3 * 86_400)
        func event(_ id: String, _ start: Date, _ source: UnifiedCalendarEvent.CalendarSource = .googleCalendar) -> UnifiedCalendarEvent {
            var event = testEvent(id: id, title: "Moved", start: start, source: source, calendarID: googleCalendar.id,
                                  accountID: source == .eventKit ? nil : googleAccount.id)
            event.meetingURL = link
            return event
        }
        // Whichever calendar hears of the move first, the other one still repeats the old time.
        for macIsFirst in [true, false] {
            let controller = try makeController()
            controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount])
            controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
            let mac = event("m", old, .eventKit), google = event("g", old)
            controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [mac] })
            controller.calendarAccountFetcher = { _, _, _ in CalendarAccountFetchResult(calendars: [self.googleCalendar], events: [google]) }
            #expect(await controller.refreshUpcomingCalendarEvents())
            #expect(controller.calendarEventsToActOn().map(\.id) == ["m"])
            if macIsFirst {
                let moved = event("m", later, .eventKit)
                controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] },
                                                           currentEvents: { missing, _ in missing.map(\.id) == ["m"] ? [moved] : [] })
            } else {
                controller.calendarAccountFetcher = { _, _, _ in CalendarAccountFetchResult(calendars: [self.googleCalendar]) }
                controller.calendarEventLookup = { account, missing in
                    #expect(account.id == self.googleAccount.id && missing.id == "g")
                    return event("g", later)
                }
            }
            #expect(await controller.refreshUpcomingCalendarEvents())
            #expect(controller.appState.upcomingCalendarEvents.isEmpty && controller.calendarEventsToActOn().isEmpty)
        }
    }

    @Test("a missing event joins the answer when it moved, stays out when it is gone and is kept in mind on a failure")
    func missingEventsAreFollowed() async {
        let start = testDate("2026-12-18T10:00:00Z")
        func event(_ id: String, at start: Date) -> UnifiedCalendarEvent { testEvent(id: id, title: id, start: start) }
        let many = (0..<30).map { event("many\($0)", at: start) }
        var asked: Set<String> = []
        var result = CalendarAccountFetchResult()
        await result.follow(["moved", "same", "gone", "notFound", "offline"].map { event($0, at: start) } + many) { missing in
            asked.insert(missing.id)
            switch missing.id {
            case "moved": return event("moved", at: start.addingTimeInterval(86_400))
            case "same": return missing
            case "notFound": throw CalendarClientError.http(404, "", .google)
            case "offline": throw URLError(.timedOut)
            default: return nil
            }
        }
        #expect(result.events.map(\.id) == ["moved"] && asked.count == CalendarAccountFetchResult.lookupLimit)
        #expect(result.unreadEventKeys == Set(["offline"] + many.dropFirst(15).map(\.id)))
    }

    @Test("one event is read by its ID from Google and Microsoft, and a cancelled one is gone")
    func eventsAreReadByID() async throws {
        var urls: [String] = []
        var body = """
        {"id":"evt/1","status":"confirmed","summary":"Fixture","start":{"dateTime":"2026-12-19T10:00:00Z"},"end":{"dateTime":"2026-12-19T10:30:00Z"}}
        """
        let transport: CalendarHTTPTransport = { request in
            urls.append(request.url?.absoluteString ?? "")
            #expect(request.httpMethod == "GET" && request.timeoutInterval == CalendarHTTP.readTimeout)
            return CalendarHTTPResponse(data: Data(body.utf8), statusCode: 200)
        }
        // Reading asks for no consent to edit.
        let google = GoogleCalendarWriteClient(transport: transport, tokenProvider: { _, _ in "token" })
        let held = testEvent(id: "evt/1", title: "Fixture", start: testDate("2026-12-18T10:00:00Z"))
        let moved = try await google.current(held, calendar: googleCalendar, account: googleAccount)
        #expect(moved?.startDate == testDate("2026-12-19T10:00:00Z") && moved?.accountID == googleAccount.id)
        #expect(urls.last?.hasSuffix("/calendars/primary/events/evt%2F1") == true)
        body = body.replacingOccurrences(of: "confirmed", with: "cancelled")
        #expect(try await google.current(held, calendar: googleCalendar, account: googleAccount) == nil)

        body = """
        {"id":"evt/1","subject":"Fixture","start":{"dateTime":"2026-12-19T10:00:00.0000000"},"end":{"dateTime":"2026-12-19T10:30:00.0000000"}}
        """
        let microsoft = MicrosoftCalendarClient(transport: transport, tokenProvider: { _, _ in "token" })
        let read = try await microsoft.current(held, calendar: googleCalendar, account: microsoftAccount)
        #expect(read?.startDate == testDate("2026-12-19T10:00:00Z") && read?.providerEventID == "evt/1")
    }

    @Test("round 5: an old calendar answer turns no used microphone into a detected meeting")
    func oldAnswerDetectsNothing() throws {
        let controller = try makeController()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount])
        controller.calendarAnswers.keep([googleAccount.id])
        let link = try #require(URL(string: "https://meet.google.com/abc-defg-hij"))
        for (age, expected) in [(TimeInterval(200), nil), (100, "g")] as [(TimeInterval, String?)] {
            let question = controller.calendarAnswers.ask(googleAccount.id, at: Date().addingTimeInterval(-age), upTo: Date().addingTimeInterval(86_400))
            var event = testEvent(id: "g", title: "g", start: Date().addingTimeInterval(-300), accountID: googleAccount.id)
            // An event without a meeting link never turns a used microphone into a meeting while the
            // link filter is on, which it is by default, so the fixture carries a link.
            event.meetingURL = link
            controller.calendarAnswers.settle(question, CalendarAccountFetchResult(events: [event]))
            #expect(controller.currentOrNearbyCachedCalendarEvent()?.id == expected)
        }
    }

    @Test("an account whose read times out keeps its meetings, with the error beside them")
    func failedReadKeepsMeetings() async throws {
        let controller = try makeController()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] })
        let known = testEvent(id: "known", title: "known", start: Date().addingTimeInterval(600), accountID: googleAccount.id)
        controller.calendarAccountFetcher = { _, _, _ in CalendarAccountFetchResult(calendars: [self.googleCalendar], events: [known]) }
        #expect(await controller.refreshUpcomingCalendarEvents())
        controller.calendarAccountFetcher = { _, _, _ in throw URLError(.timedOut) }
        #expect(await controller.refreshUpcomingCalendarEvents())
        #expect(controller.appState.upcomingCalendarEvents.map(\.id) == ["known"] && controller.calendarEventsToActOn().map(\.id) == ["known"])
        #expect(controller.calendarAccountFetchErrors.count == 1 && controller.calendarAccountCalendars.count == 1)
    }

    @Test("a meeting hidden under one account's copy stays hidden when the other account answers first")
    func hiddenMeetingStaysHidden() async throws {
        let controller = try makeController()
        controller.calendarAccountStore = CalendarAccountStore(defaults: nil, initialAccounts: [googleAccount, microsoftAccount])
        controller.calendarWriteConsentStore = CalendarWriteConsentStore(defaults: nil)
        controller.calendarReader = CalendarReader(availableCalendars: { [] }, upcomingEvents: { _, _, _, _ in [] })
        let start = Date().addingTimeInterval(600)
        let server = StalledServer()
        let google = googleAccount.id
        func copy(_ account: CalendarAccount) -> CalendarAccountFetchResult {
            CalendarAccountFetchResult(events: [testEvent(id: account.id == google ? "g" : "o", title: "Shared", start: start,
                                                          source: account.id == google ? .googleCalendar : .microsoftCalendar, accountID: account.id)])
        }
        controller.calendarAccountFetcher = { account, _, _ in copy(account) }
        #expect(await controller.refreshUpcomingCalendarEvents())
        controller.hideCalendarEvent(try #require(controller.appState.upcomingCalendarEvents.first))
        controller.calendarAccountFetcher = { account, _, _ in
            account.id == google ? CalendarAccountFetchResult(events: await server.read()) : copy(account)
        }
        var acted: [[String]] = []
        let refresh = Task { await controller.refreshUpcomingCalendarEvents { acted.append(controller.calendarEventsToActOn().map(\.id)) } }
        for _ in 0..<250 where acted.count < 2 { try await Task.sleep(for: .milliseconds(20)) }
        await server.waitForReads(1)
        try #require(server.waiting.count == 1)
        server.waiting[0].resume(returning: [])
        #expect(await refresh.value)
        #expect(acted == [[], [], []] && controller.config.hiddenCalendarEventIDs == ["g", "o"])
        #expect(controller.appState.visibleUpcomingCalendarEvents.isEmpty)
    }

    @Test("calendar reads give up on a silent server sooner than writes do")
    func readsHaveAShortLimit() async throws {
        var limits: [String: TimeInterval] = [:]
        let client = MicrosoftCalendarClient(
            transport: { request in
                limits[request.httpMethod ?? ""] = request.timeoutInterval
                return CalendarHTTPResponse(data: Data("{}".utf8), statusCode: 200)
            },
            tokenProvider: { _, _ in "token" }, isWriteConsented: { _ in true })
        _ = try await client.fetchCalendars(account: microsoftAccount)
        _ = try? await client.create(CalendarEventDraft(), in: googleCalendar, account: microsoftAccount)
        #expect(limits["GET"] == CalendarHTTP.readTimeout)
        #expect(try #require(limits["POST"]) > CalendarHTTP.readTimeout)
    }

    @Test("a connected account supplies meetings while macOS access is off")
    func accountsSupplyMeetings() {
        var off = googleAccount
        off.isEnabled = false
        #expect(CalendarAccountsPresentation.suppliesMeetings(macAccess: false, accounts: [googleAccount]))
        #expect(!CalendarAccountsPresentation.suppliesMeetings(macAccess: false, accounts: [off]))
        #expect(!CalendarAccountsPresentation.suppliesMeetings(macAccess: false, accounts: []))
        #expect(CalendarAccountsPresentation.suppliesMeetings(macAccess: true, accounts: []))
    }
}
