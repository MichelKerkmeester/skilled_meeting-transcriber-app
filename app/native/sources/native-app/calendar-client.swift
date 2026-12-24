// ───────────────────────────────────────────────────────────────
// MODULE: Calendar Client
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/CalendarClient.swift lines 24-303
import Foundation

/// One response from a calendar provider's HTTP endpoint.
struct CalendarHTTPResponse: Sendable, Equatable {
    let data: Data
    let statusCode: Int
}

typealias CalendarHTTPTransport = (URLRequest) async throws -> CalendarHTTPResponse

enum CalendarHTTP {
    /// How long a read may stay silent. A calendar that stalls then leaves its account the time to
    /// read the others. Writes keep the system's limit, since giving up on one leaves its result unknown.
    static let readTimeout: TimeInterval = 20

    static let urlSession: CalendarHTTPTransport = { request in
        let (data, response) = try await URLSession.shared.data(for: request)
        return CalendarHTTPResponse(data: data, statusCode: (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

/// Where a connected calendar account lives.
enum CalendarProvider: String, Codable, Equatable, Hashable, Sendable {
    case google
    case microsoft
    case apple

    var name: String {
        switch self {
        case .google: return "Google"
        case .microsoft: return "Microsoft"
        case .apple: return "Calendar"
        }
    }

    var idPrefix: String {
        switch self {
        case .google: return ""
        case .microsoft: return "ms:"
        case .apple: return "mac:"
        }
    }

    init(accountID: String) {
        self = accountID.hasPrefix("ms:") ? .microsoft : accountID.hasPrefix("mac:") ? .apple : .google
    }
}

/// One account in the multi-account calendar model.
struct CalendarAccount: Codable, Equatable, Hashable, Identifiable, Sendable {
    let id: String
    var email: String
    var provider: CalendarProvider
    var isEnabled: Bool

    init(id: String? = nil, email: String, provider: CalendarProvider, isEnabled: Bool = true) {
        self.id = id ?? provider.idPrefix + email.lowercased()
        self.email = email
        self.provider = provider
        self.isEnabled = isEnabled
    }
}

/// A calendar inside one account, as the provider reports it.
struct CalendarAccountCalendar: Identifiable, Equatable, Hashable, Sendable {
    let id: String
    let accountID: String
    let name: String
    let isPrimary: Bool
    let colorHex: String?
    let accessRole: String
    let onlineMeetingProvider: String?

    var displayName: String { name }
    var canWrite: Bool { accessRole == "writer" || accessRole == "owner" }
}

/// What one account or one loop returns: calendars, meetings and collected errors.
struct CalendarAccountFetchResult: Equatable, Sendable {
    var calendars: [CalendarAccountCalendar] = []
    var events: [UnifiedCalendarEvent] = []
    var errors: [String] = []
    /// Calendars that could not be read. Their earlier events still count until they are too old.
    var unreadCalendarIDs: Set<String> = []
    /// Events that are missing here and could not be asked for either, by their `CalendarAnswers.key`.
    var unreadEventKeys: Set<String> = []

    /// Asks for each event the account held before and left out now. One that was moved out of the
    /// range joins the events at its new time, one that is gone stays out, and one whose question
    /// fails is remembered, so it is asked for again.
    @MainActor
    mutating func follow(
        _ missing: [UnifiedCalendarEvent],
        lookup: @escaping @MainActor (UnifiedCalendarEvent) async throws -> UnifiedCalendarEvent?
    ) async {
        guard !missing.isEmpty else { return }
        // The next events matter first. A long list, as when a calendar is emptied, takes a few reads.
        let asked = missing.prefix(Self.lookupLimit)
        unreadEventKeys.formUnion(missing.dropFirst(Self.lookupLimit).map(CalendarAnswers.key))
        let answers = await withTaskGroup(of: (UnifiedCalendarEvent, Result<UnifiedCalendarEvent?, Error>).self) { group in
            for event in asked {
                group.addTask { @MainActor in
                    do { return (event, .success(try await lookup(event))) } catch { return (event, .failure(error)) }
                }
            }
            return await group.reduce(into: []) { $0.append($1) }
        }
        for (event, answer) in answers {
            switch answer {
            case .success(let found?) where found.startDate != event.startDate: events.append(found)
            case .success: continue
            case .failure(CalendarClientError.http(403, _, _)), .failure(CalendarClientError.http(404, _, _)),
                 .failure(CalendarClientError.http(410, _, _)): continue
            case .failure: unreadEventKeys.insert(CalendarAnswers.key(event))
            }
        }
    }

    static let lookupLimit = 20
}

enum CalendarClientError: LocalizedError {
    case http(Int, String, CalendarProvider = .google)
    case writeNotConsented
    case notConfigured
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .http(let code, let body, let provider):
            // Google and Microsoft Graph both put a readable explanation in error.message.
            let json = (try? JSONSerialization.jsonObject(with: Data(body.utf8))) as? [String: Any]
            let message = (json?["error"] as? [String: Any])?["message"] as? String
            let name = provider == .google ? "Google Calendar" : provider == .microsoft ? "Outlook" : "Calendar"
            if code == 0 { return body }
            return "\(name) error \(code): \(message ?? String(body.prefix(200)))"
        case .writeNotConsented:
            return "Allow editing for this calendar account first."
        case .notConfigured:
            return "Microsoft Graph is not configured."
        case .invalidResponse:
            return "The calendar service returned an unreadable response."
        }
    }
}

struct CalendarFetchError: LocalizedError {
    let calendar: String
    let underlying: Error
    var errorDescription: String? { "\(calendar): \(underlying.localizedDescription)" }
}

/// Asks every enabled account at the same time and hands each answer over as it arrives, so an
/// account that stalls holds up neither the question to the next one nor its answer.
@MainActor
struct CalendarAccountLoop {
    typealias AccountFetcher = (CalendarAccount, DateInterval, (CalendarAccountCalendar) -> Bool) async throws -> CalendarAccountFetchResult

    enum Arrival: Sendable {
        case answer(accountID: String, CalendarAccountFetchResult)
        case failure(accountID: String, String)
    }

    var accounts: [CalendarAccount]
    var fetchAccount: AccountFetcher

    /// Ends when every account has answered. Reading it to the end or cancelling the reader stops the rest.
    func answers(
        range: DateInterval,
        isEnabled: @escaping (CalendarAccountCalendar) -> Bool = { _ in true }
    ) -> AsyncStream<Arrival> {
        let (stream, continuation) = AsyncStream<Arrival>.makeStream()
        let asked = accounts.filter(\.isEnabled).map { account in
            Task {
                do {
                    continuation.yield(.answer(accountID: account.id, try await fetchAccount(account, range, isEnabled)))
                } catch {
                    continuation.yield(.failure(accountID: account.id, "\(account.email): \(error.localizedDescription)"))
                }
            }
        }
        Task {
            for question in asked { await question.value }
            continuation.finish()
        }
        continuation.onTermination = { _ in asked.forEach { $0.cancel() } }
        return stream
    }
}

enum CalendarEventResponse: String, Codable, Equatable, Sendable {
    case accepted
    case tentative
    case declined
    case needsAction
}

struct CalendarEventGuest: Identifiable, Equatable, Sendable {
    let email: String
    var name: String?
    var response: CalendarEventResponse
    let isSelf: Bool
    let isOrganizer: Bool
    let isOptional: Bool

    var id: String { email.lowercased() }

    var displayName: String {
        if let name, !name.isEmpty { return name }
        return String(email.split(separator: "@").first ?? "")
    }
}

extension UnifiedCalendarEvent {
    var providerEventID: String? { calendarOccurrence?.eventID }
    var hasOtherGuests: Bool { guests.contains { !$0.isSelf } }
    var isDeclined: Bool { myResponse == .declined }
}

/// What the event editor fills in, turned into the fields each provider expects.
struct CalendarEventDraft: Equatable {
    var title = ""
    var start = Date()
    var end = Date().addingTimeInterval(1800)
    var isAllDay = false
    var location = ""
    var notes = ""
    var addMeet = false

    init() {}

    init(_ event: UnifiedCalendarEvent) {
        title = event.title == "(No title)" ? "" : event.title
        start = event.startDate
        end = event.endDate
        isAllDay = event.isAllDay
        location = event.location ?? ""
        notes = event.notes ?? ""
    }

    /// A new event on `day`: the next half hour if it's today, otherwise 9:00; half an hour long.
    static func new(on day: Date, now: Date = Date()) -> CalendarEventDraft {
        let cal = Calendar.current
        var draft = CalendarEventDraft()
        if cal.isDate(day, inSameDayAs: now) {
            let mins = cal.component(.minute, from: now)
            let base = cal.date(bySetting: .second, value: 0, of: now) ?? now
            draft.start = cal.date(byAdding: .minute, value: mins < 30 ? 30 - mins : 60 - mins, to: base) ?? now
        } else {
            draft.start = cal.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
        }
        draft.end = draft.start.addingTimeInterval(1800)
        return draft
    }

    var isValid: Bool { isAllDay || end > start }

    /// Moving the start keeps the length, like Google Calendar.
    mutating func moveStart(to new: Date) {
        let length = end.timeIntervalSince(start)
        start = new
        end = new.addingTimeInterval(max(length, isAllDay ? 0 : 900))
    }

    /// The fields Google Calendar expects.
    var googleBody: [String: Any] {
        var body: [String: Any] = [
            "summary": title.trimmingCharacters(in: .whitespacesAndNewlines),
            "location": location,
            "description": notes,
        ]
        if isAllDay {
            let formatter = DateFormatter()
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd"
            let cal = Calendar.current
            let first = cal.startOfDay(for: start)
            // Google's end date is the day after the last day.
            let last = max(first, cal.startOfDay(for: end))
            let after = cal.date(byAdding: .day, value: 1, to: last) ?? last.addingTimeInterval(86_400)
            body["start"] = ["date": formatter.string(from: first), "dateTime": NSNull()]
            body["end"] = ["date": formatter.string(from: after), "dateTime": NSNull()]
        } else {
            let iso = ISO8601DateFormatter()
            let tz = TimeZone.current.identifier
            body["start"] = ["dateTime": iso.string(from: start), "timeZone": tz, "date": NSNull()]
            body["end"] = ["dateTime": iso.string(from: end), "timeZone": tz, "date": NSNull()]
        }
        return body
    }
}

/// The four write operations the event editing views send through a provider client.
@MainActor
protocol CalendarEventEditingClient {
    func create(_ draft: CalendarEventDraft, in calendar: CalendarAccountCalendar, account: CalendarAccount) async throws -> UnifiedCalendarEvent?
    func update(_ event: UnifiedCalendarEvent, with draft: CalendarEventDraft, calendar: CalendarAccountCalendar, account: CalendarAccount) async throws -> UnifiedCalendarEvent?
    func delete(_ event: UnifiedCalendarEvent, notify: Bool, account: CalendarAccount) async throws
    func respond(_ event: UnifiedCalendarEvent, _ response: CalendarEventResponse, calendar: CalendarAccountCalendar, account: CalendarAccount) async throws -> UnifiedCalendarEvent?
}

/// Reads one event by its ID, wherever its calendar has moved it. It is nil when the event is gone.
@MainActor
protocol CalendarEventLookupClient {
    func current(_ event: UnifiedCalendarEvent, calendar: CalendarAccountCalendar, account: CalendarAccount) async throws -> UnifiedCalendarEvent?
}

/// Sends each write to the client that owns the account, so the new-event form can list
/// calendars from several providers.
@MainActor
struct CalendarRoutingEditingClient: CalendarEventEditingClient {
    let clientForAccount: (CalendarAccount) -> (any CalendarEventEditingClient)?

    func create(_ draft: CalendarEventDraft, in calendar: CalendarAccountCalendar, account: CalendarAccount) async throws -> UnifiedCalendarEvent? {
        guard let client = clientForAccount(account) else { throw CalendarClientError.invalidResponse }
        return try await client.create(draft, in: calendar, account: account)
    }

    func update(_ event: UnifiedCalendarEvent, with draft: CalendarEventDraft, calendar: CalendarAccountCalendar, account: CalendarAccount) async throws -> UnifiedCalendarEvent? {
        guard let client = clientForAccount(account) else { throw CalendarClientError.invalidResponse }
        return try await client.update(event, with: draft, calendar: calendar, account: account)
    }

    func delete(_ event: UnifiedCalendarEvent, notify: Bool, account: CalendarAccount) async throws {
        guard let client = clientForAccount(account) else { throw CalendarClientError.invalidResponse }
        try await client.delete(event, notify: notify, account: account)
    }

    func respond(_ event: UnifiedCalendarEvent, _ response: CalendarEventResponse, calendar: CalendarAccountCalendar, account: CalendarAccount) async throws -> UnifiedCalendarEvent? {
        guard let client = clientForAccount(account) else { throw CalendarClientError.invalidResponse }
        return try await client.respond(event, response, calendar: calendar, account: account)
    }
}

/// One calendar and its account, which is what the new-event form picks between.
struct CalendarEventWriteTarget: Identifiable, Equatable, Sendable {
    let account: CalendarAccount
    let calendar: CalendarAccountCalendar

    var id: String { account.id + "|" + calendar.id }
}

/// Stores the connected calendar account list in UserDefaults, or in memory for previews and
/// fixtures where no real account may be read or written.
final class CalendarAccountStore {
    static let shared = CalendarAccountStore()
    static let accountsKey = "calendarAccounts.v1"

    private let defaults: UserDefaults?
    private var memoryAccounts: [CalendarAccount]

    init(defaults: UserDefaults? = .standard, initialAccounts: [CalendarAccount] = []) {
        self.defaults = defaults
        self.memoryAccounts = Self.deduplicated(initialAccounts)
    }

    static func deduplicated(_ accounts: [CalendarAccount]) -> [CalendarAccount] {
        var seen = Set<String>()
        return accounts.filter { seen.insert($0.id).inserted }
    }

    func load() -> [CalendarAccount] {
        if let defaults {
            guard let data = defaults.data(forKey: Self.accountsKey),
                  let accounts = try? JSONDecoder().decode([CalendarAccount].self, from: data) else {
                return []
            }
            return Self.deduplicated(accounts)
        }
        return memoryAccounts
    }

    func save(_ accounts: [CalendarAccount]) {
        let unique = Self.deduplicated(accounts)
        if let defaults {
            guard let data = try? JSONEncoder().encode(unique) else { return }
            defaults.set(data, forKey: Self.accountsKey)
        } else {
            memoryAccounts = unique
        }
    }

    @discardableResult
    func add(_ account: CalendarAccount) -> Bool {
        var accounts = load()
        guard !accounts.contains(where: { $0.id == account.id }) else { return false }
        accounts.append(account)
        save(accounts)
        return true
    }
}
