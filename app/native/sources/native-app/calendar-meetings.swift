// ───────────────────────────────────────────────────────────────
// MODULE: Calendar Meetings
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

// MARK: - 1. WHAT THE CALENDARS SAID

/// What macOS Calendar and each connected account last said, and when they were asked. A failed read
/// changes nothing but the error, so the age of the last good answer is all that ever expires.
struct CalendarAnswers {
    /// The source that stands for macOS Calendar. It comes first, so its copy is shown by default.
    static let macID = "macos-calendar"

    /// One event as one calendar holds it.
    struct Copy {
        var event: UnifiedCalendarEvent
        /// Stays the same when the calendar moves the event, which the event's own ID may not.
        let key: String
        /// When the question behind this copy was asked. The server may have looked no later than that.
        var askedAt: Date
        /// When the source first gave this title and time. It is the distant past for what the source
        /// may have held before it was ever asked.
        var saidAt = Date.distantPast
        /// When the source moved or renamed the event, if it did.
        var changedAt: Date?
        var formerIDs: Set<String> = []
        /// The keys it had before. Moving a whole series on the Mac gives each of its meetings another.
        var formerKeys: Set<String> = []
        /// The last answer did not cover it: it lies past the end of what was asked for, or it was
        /// missing and could not be asked for. The list leaves it out, and its history still counts.
        var isAway = false

        /// Its calendar. Two entries of one calendar are always two meetings.
        var calendar: String { "\(event.source.rawValue)|\(event.calendarID ?? event.accountID ?? "")" }
        /// What this entry is and was known by. All meetings of a series on the Mac share one ID, which
        /// therefore names none of them.
        var names: Set<String> { formerKeys.union(isMacSeries ? [key] : formerIDs.union([event.id, key])) }
        /// The same for this entry alone. Two calendars that share a provider's ID each have their own.
        var entryNames: Set<String> { Set(names.map { "\(calendar)|\($0)" }) }
        fileprivate var isMacSeries: Bool { event.source == .eventKit && event.resolvedCalendarOccurrence.seriesID != nil }
    }

    /// A title and time that a source has taken back. Another calendar that still repeats it is behind.
    struct Withdrawal {
        fileprivate(set) var key: String
        let title: String
        let startDate: Date
        let calendarID: String?
        let at: Date
        fileprivate let calendar: String
        fileprivate let names: Set<String>
        fileprivate let link: URL?

        init(_ copy: Copy, at date: Date) {
            key = copy.key
            calendar = copy.calendar
            names = copy.names
            link = copy.event.meetingURL
            title = copy.event.title.lowercased()
            startDate = copy.event.startDate
            calendarID = copy.event.calendarID
            at = date
        }

        func covers(_ copy: Copy) -> Bool {
            copy.event.title.lowercased() == title && CalendarMeetings.isSameStart(copy.event.startDate, startDate)
        }

        /// True when two calendars took back the same meeting, as far as its link tells.
        fileprivate func isSame(as other: Withdrawal) -> Bool {
            link != nil && link == other.link && title == other.title && CalendarMeetings.isSameStart(startDate, other.startDate)
        }

        /// True for a copy that says what was taken back and has not said so anew since.
        func outdates(_ copy: Copy) -> Bool { copy.saidAt <= at && covers(copy) }
    }

    struct Source {
        let id: String
        var copies: [Copy] = []
        var withdrawals: [Withdrawal] = []
        var calendars: [CalendarAccountCalendar] = []
        var errors: [String] = []
        fileprivate var hasAnswered = false
        /// The calendars that no answer has covered yet.
        fileprivate var unheard: Set<String> = []
        /// The newest question that was answered or failed.
        fileprivate var lastAnswered = 0
        /// How far ahead the last good answer looked, and which calendars it could not read.
        fileprivate var horizon = Date.distantPast
        fileprivate var unread: Set<String> = []
    }

    private struct Question {
        let sourceID: String
        let askedAt: Date
        let horizon: Date
    }

    private(set) var sources = [Source(id: Self.macID)]
    private var open: [Int: Question] = [:]
    private var lastQuestion = 0

    var calendars: [CalendarAccountCalendar] { sources.flatMap(\.calendars) }
    var errors: [String] { sources.flatMap(\.errors) }
    var copies: [Copy] { sources.flatMap(\.copies) }
    /// The meetings of a series on the Mac, which have a key of their own and share an ID.
    var macSeries: [Copy] { copies.filter(\.isMacSeries) }

    /// Forgets every account but these at once, and takes over their order.
    mutating func keep(_ accountIDs: [String]) {
        let ids = [Self.macID] + accountIDs
        sources = ids.map { id in sources.first { $0.id == id } ?? Source(id: id) }
        open = open.filter { ids.contains($0.value.sourceID) }
    }

    /// Notes that a source is asked for its events up to `horizon`.
    mutating func ask(_ sourceID: String, at date: Date, upTo horizon: Date) -> Int {
        lastQuestion += 1
        open[lastQuestion] = Question(sourceID: sourceID, askedAt: date, horizon: horizon)
        return lastQuestion
    }

    /// Takes over an answer, unless a newer good one arrived or its question was retired.
    @discardableResult
    mutating func settle(_ question: Int, _ result: CalendarAccountFetchResult) -> Bool {
        guard let asked = open.removeValue(forKey: question),
              let index = sources.firstIndex(where: { $0.id == asked.sourceID }) else { return false }
        // Older questions close with it, so a late answer to one never replaces this.
        open = open.filter { $0.value.sourceID != asked.sourceID || $0.key > question }
        var source = sources[index]
        let old = source.copies
        var taken: [Withdrawal] = []
        var renamed: [String: String] = [:]
        let keys = Set(result.events.map(Self.key)), oldKeys = Set(old.map(\.key))
        let gone = old.filter {
            !keys.contains($0.key) && $0.event.startDate < asked.horizon && $0.event.endDate > asked.askedAt
        }
        // Moving a whole series replaces its events, so the new one goes on where the old one stopped.
        let predecessors = Self.predecessors(of: result.events, at: result.events.indices.filter {
            !oldKeys.contains(Self.key(result.events[$0])) && result.events[$0].startDate < source.horizon
        }, in: gone)
        let read = result.events.enumerated().map { index, event -> Copy in
            let key = Self.key(event)
            var same = old.filter { $0.key == key }
            if let predecessor = predecessors[index] {
                same = [predecessor]
                renamed[predecessor.key] = key
            }
            if let before = same.first(where: { $0.event.calendarID == event.calendarID }) ?? same.first {
                var copy = Self.restated(before, as: event, key: key, at: asked.askedAt)
                copy.isAway = event.startDate >= asked.horizon
                if copy.changedAt == asked.askedAt { taken.append(Withdrawal(before, at: asked.askedAt)) }
                return copy
            }
            let isNews = source.hasAnswered && event.startDate < source.horizon
                && !(event.calendarID.map(source.unread.contains) ?? false)
            return Copy(event: event, key: key, askedAt: asked.askedAt, saidAt: isNews ? asked.askedAt : .distantPast)
        }
        let answered = Set(read.map(\.key))
        source.copies = read + old.filter { copy in
            // A calendar that could not be read keeps its events and their time, like a failed account.
            if copy.event.calendarID.map(result.unreadCalendarIDs.contains) ?? false { return true }
            guard !answered.contains(copy.key), renamed[copy.key] == nil else { return false }
            // The answer says nothing about what lies past its end.
            return result.unreadEventKeys.contains(copy.key) || copy.event.startDate >= asked.horizon
        }.map { copy in
            guard !(copy.event.calendarID.map(result.unreadCalendarIDs.contains) ?? false) else { return copy }
            var copy = copy
            copy.isAway = true
            return copy
        }
        for index in taken.indices { taken[index].key = renamed[taken[index].key] ?? taken[index].key }
        for index in source.withdrawals.indices {
            if let key = renamed[source.withdrawals[index].key] { source.withdrawals[index].key = key }
        }
        source.withdrawals = (source.withdrawals + taken).filter { withdrawal in
            withdrawal.startDate > asked.askedAt.addingTimeInterval(-CalendarMeetings.memory)
                && !read.contains { $0.key == withdrawal.key && $0.saidAt == asked.askedAt && withdrawal.covers($0) }
        }
        // A series that moves by its own interval gives one meeting the key that another had.
        let current = Set(source.copies.map(\.key))
        for index in source.copies.indices { source.copies[index].formerKeys.subtract(current) }
        source.calendars = result.calendars
        if question > source.lastAnswered { source.errors = result.errors }
        source.lastAnswered = max(source.lastAnswered, question)
        source.unheard = source.hasAnswered ? source.unheard.intersection(result.unreadCalendarIDs) : result.unreadCalendarIDs
        source.hasAnswered = true
        source.horizon = asked.horizon
        source.unread = result.unreadCalendarIDs
        sources[index] = source
        return true
    }

    /// Whether every calendar has said what it holds at the time of an event. Before that, the people
    /// of a meeting may be more than the listed event names.
    func haveAllAnswered(about event: UnifiedCalendarEvent) -> Bool {
        sources.allSatisfy { $0.hasAnswered && $0.unheard.isEmpty && event.startDate < $0.horizon }
    }

    /// Records why a read failed. The last good events and their time stay.
    mutating func fail(_ question: Int, _ error: String) {
        guard let asked = open.removeValue(forKey: question),
              let index = sources.firstIndex(where: { $0.id == asked.sourceID }),
              question > sources[index].lastAnswered else { return }
        sources[index].lastAnswered = question
        sources[index].errors = [error]
    }

    /// Refuses every answer still on its way, because what it was asked about has changed.
    mutating func retireQuestions() { open = [:] }

    mutating func setCalendars(_ calendars: [CalendarAccountCalendar], for id: String) {
        if !sources.contains(where: { $0.id == id }) { sources.append(Source(id: id)) }
        guard let index = sources.firstIndex(where: { $0.id == id }) else { return }
        sources[index].calendars = calendars
    }

    /// Takes over what the person just changed on an account, which the server has confirmed.
    mutating func apply(_ change: CalendarEventChange, at now: Date) {
        retireQuestions()
        let changed: UnifiedCalendarEvent
        switch change {
        case .saved(nil): return
        case .saved(let event?), .deleted(let event): changed = event
        }
        let key = Self.key(changed)
        guard let index = sources.firstIndex(where: { source in
            (changed.accountID == nil || source.id == changed.accountID) && source.copies.contains { $0.key == key }
        }) else { return }
        let copies = sources[index].copies.filter { $0.key == key }
        guard let before = copies.first(where: { $0.event.calendarID == changed.calendarID }) ?? copies.first else { return }
        // Every copy of the same event on this account follows, whichever calendar it is on.
        sources[index].copies.removeAll { $0.key == key }
        if case .saved = change {
            var event = changed
            event.accountID = changed.accountID ?? before.event.accountID
            event.calendarName = changed.calendarName ?? before.event.calendarName
            event.calendarColorHex = changed.calendarColorHex ?? before.event.calendarColorHex
            let copy = Self.restated(before, as: event, key: key, at: now)
            sources[index].copies.append(copy)
            guard copy.changedAt == now else { return }
        }
        // The old time is taken back, so a calendar that has yet to hear of it cannot bring it up again.
        let withdrawal = Withdrawal(before, at: now)
        if !sources[index].copies.contains(where: { $0.key == key && withdrawal.covers($0) }) {
            sources[index].withdrawals.append(withdrawal)
        }
    }

    /// The events an answer leaves out although the source held them and they are not over. Whoever
    /// read the answer asks for these one by one, since one of them may have moved out of its range.
    func missing(
        from result: CalendarAccountFetchResult, of sourceID: String, at now: Date, upTo horizon: Date
    ) -> [UnifiedCalendarEvent] {
        guard let source = sources.first(where: { $0.id == sourceID }) else { return [] }
        let answered = Set(result.events.map(Self.key))
        return source.copies.filter { copy in
            copy.event.endDate > now && copy.event.startDate < horizon && !answered.contains(copy.key)
                && !(copy.event.calendarID.map(result.unreadCalendarIDs.contains) ?? false)
        }.map(\.event).sorted { $0.startDate < $1.startDate }
    }

    /// The event that each new one of a series stands for, by the place of the new one: the nearest of
    /// its own day in the same series and calendar. A daily meeting that moves from the morning to the
    /// evening is nearer to that of the next morning. Only a series that kept none of its days takes the
    /// nearest of any day, since what is left over otherwise is that of a day which was not read or is over.
    private static func predecessors(of events: [UnifiedCalendarEvent], at places: [Int], in gone: [Copy]) -> [Int: Copy] {
        var gone = gone
        var found: [Int: Copy] = [:]
        var keptDays: Set<String> = []
        for isSameDay in [true, false] {
            for place in places where found[place] == nil {
                let event = events[place]
                guard let seriesID = event.resolvedCalendarOccurrence.seriesID else { continue }
                let series = "\(event.calendarID ?? "")|\(seriesID)"
                guard isSameDay || !keptDays.contains(series), let nearest = gone.indices.filter({
                    gone[$0].event.resolvedCalendarOccurrence.seriesID == seriesID && gone[$0].event.calendarID == event.calendarID
                        && (!isSameDay || Calendar.current.isDate(gone[$0].event.startDate, inSameDayAs: event.startDate))
                }).min(by: {
                    abs(gone[$0].event.startDate.timeIntervalSince(event.startDate))
                        < abs(gone[$1].event.startDate.timeIntervalSince(event.startDate))
                }) else { continue }
                found[place] = gone.remove(at: nearest)
                if isSameDay { keptDays.insert(series) }
            }
        }
        return found
    }

    private static func restated(_ before: Copy, as event: UnifiedCalendarEvent, key: String, at date: Date) -> Copy {
        var copy = Copy(event: event, key: key, askedAt: date, saidAt: before.saidAt, changedAt: before.changedAt,
                        formerIDs: before.formerIDs, formerKeys: before.formerKeys)
        if before.key != key { copy.formerKeys.insert(before.key) }
        if before.event.id != event.id { copy.formerIDs.insert(before.event.id) }
        if before.event.startDate != event.startDate || before.event.title.lowercased() != event.title.lowercased() {
            copy.saidAt = date
            copy.changedAt = date
        }
        return copy
    }

    /// The people of every copy, once each. The Mac's copy comes first, since it has the fuller names.
    static func people(of copies: [Copy]) -> [CalendarAttendee] {
        CalendarAttendee.deduplicated(copies.flatMap(\.event.attendees))
    }

    /// EventKit gives every occurrence of a series one ID, so those also need their original time.
    static func key(_ event: UnifiedCalendarEvent) -> String { key(event.resolvedCalendarOccurrence) }

    static func key(_ occurrence: CalendarOccurrenceReference) -> String {
        guard occurrence.provider == .eventKit, let series = occurrence.seriesID else { return occurrence.eventID }
        return "\(series)|\(occurrence.originalStartTime.timeIntervalSince1970)"
    }

    /// The meetings that the key of one in a series on the Mac may name, which are none for any other
    /// key. The key leaves out the calendar, so there is one for each calendar that holds the series. An
    /// earlier version kept things under the identity of the occurrence, which names its calendar.
    func seriesOccurrences(forKey key: String) -> [CalendarOccurrenceReference] {
        if let occurrence = CalendarOccurrenceReference(recurringIdentityKey: key) { return [occurrence] }
        guard let bar = key.lastIndex(of: "|"), let seconds = TimeInterval(key[key.index(after: bar)...]) else { return [] }
        let seriesID = String(key[..<bar]), start = Date(timeIntervalSince1970: seconds)
        let calendarIDs = Set(macSeries.map(\.event.resolvedCalendarOccurrence).filter { $0.seriesID == seriesID }.map(\.calendarID))
        return calendarIDs.sorted { ($0 ?? "") < ($1 ?? "") }.map {
            CalendarOccurrenceReference(provider: .eventKit, calendarID: $0, eventID: seriesID, seriesID: seriesID, originalStartTime: start)
        }
    }
}

// MARK: - 2. WHAT THE APP REMEMBERS

/// What the person or the app already did with each meeting. It holds for every copy of the meeting at
/// once, whichever is shown next, and never for another meeting of the same name.
struct CalendarMeetingKeys: Equatable {
    /// One meeting at one time.
    struct Meeting: Equatable {
        fileprivate var start: Date
        fileprivate var ids: Set<String>
        /// The names of its entries, and of the entries that stood beside one of them in one calendar.
        fileprivate var names: Set<String>
        fileprivate var others: Set<String> = []
        /// The entries that said this start. A calendar that is behind says another.
        fileprivate var agreed: Set<String>
        fileprivate var titles: Set<String>
        fileprivate var links: Set<URL>
        fileprivate var calendars: Set<String>

        /// Also holds for a copy that arrives after the hidden one has gone.
        var isHidden = false
        /// Started, asked about or passed over by automatic recording.
        var handled = false
        /// Has a recording, however that was started.
        var recorded = false
        var notified = false
        var dismissed = false
        var snoozedUntil: Date?

        fileprivate init(_ copies: [CalendarAnswers.Copy], agreeing: [CalendarAnswers.Copy], at start: Date) {
            self.start = start
            ids = copies.reduce(into: []) { $0.formUnion($1.formerIDs.union([$1.event.id])) }
            names = copies.reduce(into: []) { $0.formUnion($1.names) }
            agreed = agreeing.reduce(into: []) { $0.formUnion($1.entryNames) }
            titles = Set(agreeing.map { $0.event.title.lowercased() })
            links = Set(agreeing.compactMap(\.event.meetingURL))
            calendars = Set(copies.map(\.calendar))
        }

        fileprivate init(_ event: UnifiedCalendarEvent) {
            let copy = CalendarAnswers.Copy(event: event, key: CalendarAnswers.key(event), askedAt: event.startDate)
            self.init([copy], agreeing: [copy], at: event.startDate)
        }

        fileprivate func holds(_ names: Set<String>, at start: Date) -> Bool {
            CalendarMeetings.isSameStart(self.start, start) && !self.names.isDisjoint(with: names)
        }

        /// Takes over all that is known of a meeting that turned out to be this one.
        fileprivate mutating func merge(_ other: Meeting) {
            ids.formUnion(other.ids)
            names.formUnion(other.names)
            others.formUnion(other.others)
            agreed.formUnion(other.agreed)
            titles.formUnion(other.titles)
            links.formUnion(other.links)
            calendars.formUnion(other.calendars)
            for mark in Self.marks { self[keyPath: mark] = self[keyPath: mark] || other[keyPath: mark] }
            snoozedUntil = [snoozedUntil, other.snoozedUntil].compactMap { $0 }.max()
        }

        /// Whether this may be the same meeting although none of its entries is left. A calendar that
        /// replaced its entry keeps the link, and another calendar may have a link of its own.
        fileprivate func mayBe(_ other: Meeting) -> Bool {
            CalendarMeetings.isSameStart(start, other.start) && !titles.isDisjoint(with: other.titles)
                && names.isDisjoint(with: other.others) && others.isDisjoint(with: other.names)
                && (calendars.isDisjoint(with: other.calendars) || links.isEmpty || other.links.isEmpty || !links.isDisjoint(with: other.links))
        }

        fileprivate var occurrences: [String] { ids.map { MeetingNowLogic.occurrenceKey(id: $0, startDate: start) } }

        private static let marks: [WritableKeyPath<Meeting, Bool>] = [
            \.isHidden, \.handled, \.recorded, \.notified, \.dismissed,
        ]
    }

    /// Event IDs, which the settings file keeps.
    var hidden: Set<String> = []
    fileprivate(set) var meetings: [Meeting] = []
    /// The hidden and recorded meetings themselves, also past their end while their call goes on.
    private(set) var done: [DoneMeeting] = []

    /// The marks by occurrence, for the overlay.
    var dismissed: Set<String> { occurrences(\.dismissed) }
    var snoozed: [String: Date] {
        meetings.reduce(into: [:]) { snoozed, meeting in
            guard let until = meeting.snoozedUntil else { return }
            for key in meeting.occurrences { snoozed[key] = until }
        }
    }

    private func occurrences(_ mark: KeyPath<Meeting, Bool>) -> Set<String> {
        Set(meetings.filter { $0[keyPath: mark] }.flatMap(\.occurrences))
    }

    static func occurrence(_ event: UnifiedCalendarEvent) -> String {
        MeetingNowLogic.occurrenceKey(id: event.id, startDate: event.startDate)
    }

    private mutating func update(_ event: UnifiedCalendarEvent, _ change: (inout Meeting) -> Void) {
        let new = Meeting(event)
        let known = meetings.indices.filter { meetings[$0].holds(new.names, at: new.start) }
        for index in known { change(&meetings[index]) }
        guard known.isEmpty else { return }
        meetings.append(new)
        change(&meetings[meetings.count - 1])
    }

    mutating func insert(_ event: UnifiedCalendarEvent, in mark: WritableKeyPath<Meeting, Bool>) {
        update(event) { $0[keyPath: mark] = true }
    }

    mutating func hide(_ event: UnifiedCalendarEvent) {
        hidden.insert(event.id)
        insert(event, in: \.isHidden)
    }

    mutating func snooze(_ event: UnifiedCalendarEvent, until date: Date) {
        update(event) { $0.snoozedUntil = date }
    }

    /// Forgets what was hidden, for when the settings show a meeting again.
    mutating func forgetHidden() {
        for index in meetings.indices { meetings[index].isHidden = false }
        done.removeAll { !$0.isRecorded }
    }

    /// Notes a detected call, which keeps a done meeting on that may be this call. Without its link it
    /// is rather the call of another meeting on that service that is running, if a calendar has one.
    mutating func noteCall(_ call: MeetingCandidate, vouched: [UnifiedCalendarEvent], at now: Date) {
        for index in done.indices where done[index].start <= now && !done[index].isOver(at: now) {
            switch done[index].relation(to: call) {
            case .same: done[index].lastCallAt = now
            case .possible:
                let others = vouched.filter { !done[index].isOne($0) }
                if !CalendarMeetings.mayBeRunning(call, in: others, at: now) { done[index].lastCallAt = now }
            case .other: break
            }
        }
    }

    /// Keeps a recorded meeting on while its recording runs, also past its end. Detection rests during a
    /// recording that was started by hand, so no call says that it goes on.
    mutating func keepOn(_ event: UnifiedCalendarEvent, at now: Date) {
        guard event.startDate <= now, !event.isAllDay else { return }
        keepOn(DoneMeeting(copyKeys: [CalendarAnswers.key(event)], start: event.startDate, end: event.endDate,
                           links: Set([event.meetingURL].compactMap { $0 }), isRecorded: true, isHidden: false), at: now)
    }

    /// The same for one that was done before the recording. It may have been forgotten since.
    mutating func keepOn(_ meeting: DoneMeeting, at now: Date) {
        if let index = done.firstIndex(where: { $0.isSame(as: meeting) }) {
            done[index].lastCallAt = now
        } else {
            var meeting = meeting
            meeting.lastCallAt = now
            done.append(meeting)
        }
    }

    /// Whether a call is in the room of a hidden meeting that is on.
    func isHiddenCall(_ call: MeetingCandidate, at now: Date) -> Bool {
        done.contains { $0.isHidden && $0.start <= now && !$0.isOver(at: now) && $0.relation(to: call) == .same }
    }

    /// Takes over the done meetings of the list. One that has started stays until its call is over,
    /// also when its calendar moves or drops it.
    fileprivate mutating func replaceDone(with listed: [DoneMeeting], at now: Date) {
        let known = done
        done = listed.map { meeting in
            guard let before = known.first(where: { $0.isSame(as: meeting) }) else { return meeting }
            var meeting = meeting
            meeting.lastCallAt = before.lastCallAt
            // One that is on does not start anew when a copy with a later start is all that is left, and
            // its call may still be the one that a copy which has gone linked to.
            if before.start <= now {
                meeting.start = min(meeting.start, before.start)
                meeting.links.formUnion(before.links)
            }
            return meeting
        } + known.filter { old in old.start <= now && !old.isOver(at: now) && !listed.contains { $0.isSame(as: old) } }
    }

    /// All that the meeting of an entry is or was known by, also once that meeting has left the list.
    func names(of key: String) -> Set<String> {
        meetings.filter { $0.names.contains(key) }.reduce(into: [key]) { $0.formUnion($1.names) }
    }

    func contains(_ event: UnifiedCalendarEvent, in mark: KeyPath<Meeting, Bool>) -> Bool {
        let new = Meeting(event)
        return meetings.contains { $0[keyPath: mark] && $0.holds(new.names, at: new.start) }
    }
}

/// A meeting that was hidden or already has a recording, so its call never records by itself.
struct DoneMeeting: Equatable {
    /// How long a call may be gone before it counts as over.
    static let callGap: TimeInterval = 300
    /// How early someone may join the call of a meeting.
    static let earlyJoin: TimeInterval = 3600

    let copyKeys: Set<String>
    fileprivate(set) var start: Date
    let end: Date
    /// Two calendars may each have a link of their own for one meeting.
    fileprivate(set) var links: Set<URL>
    let isRecorded: Bool
    let isHidden: Bool
    fileprivate(set) var lastCallAt: Date?

    func relation(to call: MeetingCandidate) -> MeetingCalendarAssociation.Relation {
        guard !links.isEmpty else { return MeetingCalendarAssociation.relation(of: call, to: nil) }
        let relations = links.map { MeetingCalendarAssociation.relation(of: call, to: $0) }
        return relations.contains(.same) ? .same : relations.contains(.possible) ? .possible : .other
    }

    /// True for its own event, and false once that has moved to another time.
    func isOne(_ event: UnifiedCalendarEvent) -> Bool {
        copyKeys.contains(CalendarAnswers.key(event)) && CalendarMeetings.isSameStart(start, event.startDate)
    }

    fileprivate func isSame(as other: DoneMeeting) -> Bool {
        !copyKeys.isDisjoint(with: other.copyKeys) && CalendarMeetings.isSameStart(start, other.start)
    }

    func isRunning(at now: Date) -> Bool { start <= now && now < end }
    func isOver(at now: Date) -> Bool { now.timeIntervalSince(max(end, lastCallAt ?? end)) > Self.callGap }
}

// MARK: - 3. THE DECISION

/// Decides which meetings the list shows and which the app may act on by itself: open the overlay,
/// prompt or start a recording. It has no clock, network or state of its own.
enum CalendarMeetings {
    /// How old the last good answer may be for the app to act on it: two of the reads each minute.
    static let maxAge: TimeInterval = 150
    /// How long a key or a withdrawn time outlives the start it belongs to.
    static let memory: TimeInterval = 86_400

    struct Decision {
        /// One event per meeting, in order of start. It includes hidden ones, which the views leave out.
        var list: [UnifiedCalendarEvent] = []
        /// The meetings that are not hidden and that a source still vouches for.
        var toActOn: [UnifiedCalendarEvent] = []
        /// The keys, carried over to every copy.
        var keys: CalendarMeetingKeys
        /// All that each listed meeting is and was known by, under the key of the event it is listed as.
        fileprivate(set) var entries: [String: Set<String>] = [:]

        /// All that any listed meeting is and was known by.
        var allNames: Set<String> { entries.values.reduce(into: []) { $0.formUnion($1) } }

        /// All that the meeting of an event is and was known by, also when another copy is listed now.
        func names(of event: UnifiedCalendarEvent) -> Set<String> {
            let key = CalendarAnswers.key(event)
            return listed(key).flatMap { entries[CalendarAnswers.key($0)] } ?? keys.names(of: key)
        }

        /// The listed event of the meeting that an entry belongs to, also when another copy is shown now.
        func listed(_ key: String) -> UnifiedCalendarEvent? {
            list.first { CalendarAnswers.key($0) == key }
                ?? list.first { entries[CalendarAnswers.key($0)]?.contains(key) ?? false }
        }
    }

    static func isSameStart(_ first: Date, _ second: Date) -> Bool { abs(first.timeIntervalSince(second)) < 300 }

    /// Until when a call that is on now may be the call of this event: the end of the event, or nil for
    /// one that starts later than `lead` from now or lasts all day.
    static func callEnd(of event: UnifiedCalendarEvent, at now: Date, lead: TimeInterval) -> Date? {
        event.isAllDay || event.startDate > now.addingTimeInterval(lead) ? nil : event.endDate
    }

    /// Whether a stored meeting is a recording or the page of an event. It may be from another
    /// calendar's copy than the one that is listed now, or from before a move.
    /// - Parameters:
    ///   - names: all that the event's meeting is known by, from the decision that listed it.
    ///   - allNames: the same of every listed meeting.
    static func isStored(
        _ meeting: MeetingRecord, for event: UnifiedCalendarEvent, knownAs names: Set<String>, among allNames: Set<String>,
        at now: Date, calendar: Calendar = .current
    ) -> Bool {
        let own = event.resolvedCalendarOccurrence
        let copy = CalendarAnswers.Copy(event: event, key: CalendarAnswers.key(own), askedAt: event.startDate)
        let names = names.union(copy.names)
        if let occurrence = meeting.calendarOccurrence {
            let key = CalendarAnswers.key(occurrence)
            if names.contains(key) || occurrence.identityKey == own.identityKey { return true }
            // The whole series may have moved while nothing was remembered, as before a restart. Then no
            // listed meeting has the stored key, although the stored time is not over, and that day's
            // meeting of the series is the one.
            guard copy.isMacSeries, occurrence.provider == .eventKit, occurrence.seriesID == own.seriesID,
                  occurrence.calendarID == own.calendarID, !allNames.contains(key),
                  calendar.isDate(occurrence.originalStartTime, inSameDayAs: own.originalStartTime),
                  let start = MeetingBrowserLogic.parseDate(meeting.startTime) else { return false }
            return start.addingTimeInterval(meeting.durationSeconds) > now
        }
        // An older or synced meeting has the ID alone.
        guard let id = meeting.calendarEventID else { return false }
        if names.contains(id) { return true }
        // A series on the Mac shares that ID, so the time tells which of its meetings this is.
        guard id == own.eventID, let start = MeetingBrowserLogic.parseDate(meeting.startTime) else { return false }
        return isSameStart(start, event.startDate) || start > event.startDate && start < event.endDate
    }

    /// The stored meetings whose series on the Mac has moved, by their ID, with the occurrence that each
    /// one is now. Stored under that, it stays known after a restart and past the end of its old time.
    /// - Parameter stored: every stored meeting of these series, so none takes the place of another.
    static func movedOccurrences(
        of stored: [MeetingRecord], in answers: CalendarAnswers, keys: CalendarMeetingKeys, at now: Date, calendar: Calendar = .current
    ) -> [Int64: CalendarOccurrenceReference] {
        let taken = Set(stored.compactMap(\.calendarOccurrence).map { CalendarAnswers.key($0) })
        return stored.reduce(into: [:]) { moved, meeting in
            guard let old = meeting.calendarOccurrence else { return }
            let end = MeetingBrowserLogic.parseDate(meeting.startTime)?.addingTimeInterval(meeting.durationSeconds)
            moved[meeting.id] = movedCopy(of: old, endingAt: end, in: answers, keys: keys, taken: taken, at: now,
                                          calendar: calendar)?.event.resolvedCalendarOccurrence
        }
    }

    /// The meeting that one of a series on the Mac is since the series moved, or nil when it did not.
    /// - Parameters:
    ///   - end: when the meeting ends at its old time.
    ///   - taken: the keys of the meetings that already have what is to be moved.
    static func movedCopy(
        of old: CalendarOccurrenceReference, endingAt end: Date?, in answers: CalendarAnswers, keys: CalendarMeetingKeys,
        taken: Set<String>, at now: Date, calendar: Calendar = .current
    ) -> CalendarAnswers.Copy? {
        guard old.provider == .eventKit, let seriesID = old.seriesID,
              let mac = answers.sources.first(where: { $0.id == CalendarAnswers.macID }) else { return nil }
        let key = CalendarAnswers.key(old), held = answers.macSeries
        guard !held.contains(where: { $0.key == key }) else { return nil }
        let series = held.filter {
            let own = $0.event.resolvedCalendarOccurrence
            return !$0.isAway && own.seriesID == seriesID && own.calendarID == old.calendarID
        }
        if let copy = series.first(where: { $0.formerKeys.contains(key) }) { return copy }
        // It moved while nothing was remembered, as before a restart: `isStored` has the same rule. A
        // key that is remembered belongs to a meeting that is over or was deleted, and one past the
        // end of what was read may still be there.
        guard !keys.meetings.contains(where: { $0.names.contains(key) }), old.originalStartTime < mac.horizon,
              let end, end > now else { return nil }
        func distance(_ copy: CalendarAnswers.Copy) -> TimeInterval {
            abs(copy.event.resolvedCalendarOccurrence.originalStartTime.timeIntervalSince(old.originalStartTime))
        }
        return series.filter {
            !taken.contains($0.key)
                && calendar.isDate(old.originalStartTime, inSameDayAs: $0.event.resolvedCalendarOccurrence.originalStartTime)
        }.min { distance($0) < distance($1) }
    }

    /// Whether a call without a clear room may be one of the given meetings that is running.
    static func mayBeRunning(_ call: MeetingCandidate, in events: [UnifiedCalendarEvent], at now: Date) -> Bool {
        events.contains {
            !$0.isAllDay && $0.meetingURL != nil && $0.startDate <= now && now < $0.endDate
                && MeetingCalendarAssociation.relation(of: call, to: $0.meetingURL) != .other
        }
    }

    /// The event for a meeting that was noted earlier. Its copy may have changed since.
    static func find(id: String, title: String, startDate: Date, in events: [UnifiedCalendarEvent]) -> UnifiedCalendarEvent? {
        let near = events.filter { isSameStart($0.startDate, startDate) }
        return near.first { $0.id == id } ?? near.first { $0.title.lowercased() == title.lowercased() }
    }

    /// - Parameters:
    ///   - shownIDs: the IDs in the list so far. A meeting keeps the one it was shown under.
    ///   - accountsUntil: account events that start later stay out. The Mac applies its own window.
    static func decide(
        _ answers: CalendarAnswers, at now: Date, keys: CalendarMeetingKeys, shownIDs: Set<String>,
        accountsUntil: Date, disabledCalendarIDs: Set<String>
    ) -> Decision {
        var decision = Decision(keys: keys)
        decision.keys.meetings = []
        var done: [DoneMeeting] = []
        let groups = meetings(answers, at: now, until: accountsUntil, disabledCalendarIDs: disabledCalendarIDs, keys: keys)
        let shown: [Shown] = groups.compactMap { group in
            // The newest move or rename sets the time. Without one the copy shown so far does, then the order.
            func isShown(_ copy: CalendarAnswers.Copy) -> Bool { shownIDs.contains(copy.event.id) }
            let standing = group.standing.isEmpty ? group.copies : group.standing
            let newest = standing.compactMap(\.changedAt).max()
            let leading = standing.filter { $0.changedAt == newest }
            guard let time = leading.first(where: { isShown($0) && !$0.isAway }) ?? leading.first(where: { !$0.isAway })
                ?? leading.first else { return nil }
            return Shown(group: group, time: time,
                         agreeing: standing.filter { isSameStart($0.event.startDate, time.event.startDate) })
        }
        let (known, forgotten) = recall(shown, keys.meetings)
        for (one, var meeting) in zip(shown, known) {
            let (time, agreeing) = (one.time, one.agreeing)
            let start = time.event.startDate
            meeting.isHidden = meeting.isHidden || one.group.copies.contains {
                !$0.formerIDs.union([$0.event.id]).isDisjoint(with: keys.hidden)
            }
            if meeting.isHidden {
                // One ID stands for a whole series on the Mac, whose other meetings are not hidden.
                decision.keys.hidden.formUnion(one.group.copies.filter { !$0.isMacSeries }.map(\.event.id))
            }
            let isHidden = meeting.isHidden
            decision.keys.meetings.append(meeting)
            if isHidden || meeting.recorded, !time.event.isAllDay {
                done.append(DoneMeeting(copyKeys: Set(one.group.copies.map(\.key)), start: start, end: time.event.endDate,
                                        links: Set(agreeing.compactMap(\.event.meetingURL)),
                                        isRecorded: meeting.recorded, isHidden: isHidden))
            }
            // Its marks still carry over, for a copy that comes back at another time.
            let current = agreeing.filter { !$0.isAway }
            guard !one.group.standing.isEmpty, let first = current.first else { continue }
            // A hidden meeting shows a copy that the views leave out by its ID.
            let candidates = current.filter {
                $0.event.startDate == start && $0.event.title.lowercased() == time.event.title.lowercased()
                    && (!isHidden || decision.keys.hidden.contains($0.event.id))
            }
            let shown = candidates.first { shownIDs.contains($0.event.id) } ?? candidates.first ?? (time.isAway ? first : time)
            var event = shown.event
            if event.meetingURL == nil { event.meetingURL = current.lazy.compactMap(\.event.meetingURL).first }
            // One meeting can stand in a private and in a work calendar. The call opens under the work
            // account, whichever copy is shown.
            event.joinAccount = MeetingJoinLink.preferredAccount([event.joinAccount] + current.map(\.event.joinAccount))
            // The people belong to the meeting, whichever copy is shown.
            event.attendees = CalendarAnswers.people(of: one.group.standing)
            if !isHidden || decision.keys.hidden.contains(event.id) {
                decision.list.append(event)
                decision.entries[CalendarAnswers.key(event), default: []].formUnion(meeting.names)
            }
            if !isHidden, current.contains(where: { now.timeIntervalSince($0.askedAt) <= maxAge }) {
                decision.toActOn.append(event)
            }
        }
        decision.list.sort { $0.startDate < $1.startDate }
        decision.toActOn.sort { $0.startDate < $1.startDate }
        decision.keys.replaceDone(with: done, at: now)
        decision.keys.meetings += forgotten.filter { $0.start > now.addingTimeInterval(-memory) }
        for index in decision.keys.meetings.indices where (decision.keys.meetings[index].snoozedUntil ?? .distantFuture) <= now {
            decision.keys.meetings[index].snoozedUntil = nil
        }
        return decision
    }

    /// The links of the meetings that once stood beside this one under one title and time.
    private static func namesakeLinks(of names: Set<String>, in remembered: [CalendarMeetingKeys.Meeting]) -> Set<URL> {
        let others = remembered.filter { !$0.names.isDisjoint(with: names) }.reduce(into: Set<String>()) { $0.formUnion($1.others) }
        return remembered.filter { !$0.names.isDisjoint(with: others) }.reduce(into: []) { $0.formUnion($1.links) }
    }

    /// One meeting with the copy that sets its time, and the copies that agree with that.
    private struct Shown {
        let group: Meeting
        let time: CalendarAnswers.Copy
        let agreeing: [CalendarAnswers.Copy]
        var names: Set<String> { group.copies.reduce(into: []) { $0.formUnion($1.names) } }
    }

    /// Finds what is remembered of each meeting: by its entries, or else by its title when none of its
    /// own entries is left. The second part is what belongs to none of them.
    private static func recall(
        _ shown: [Shown], _ remembered: [CalendarMeetingKeys.Meeting]
    ) -> ([CalendarMeetingKeys.Meeting], [CalendarMeetingKeys.Meeting]) {
        var left = Set(remembered.indices)
        var known = shown.map { one in
            var meeting = CalendarMeetingKeys.Meeting(one.group.copies, agreeing: one.agreeing, at: one.time.event.startDate)
            meeting.others = one.group.others
            for index in remembered.indices where remembered[index].holds(one.names, at: meeting.start) {
                meeting.merge(remembered[index])
                left.remove(index)
            }
            return meeting
        }
        // One that is still around at another time is not the one that is looked for. An entry that
        // never said the remembered time only repeats an older one.
        let present = shown.flatMap(\.group.copies).reduce(into: Set<String>()) { $0.formUnion($1.entryNames) }
        let missing = left.filter { remembered[$0].agreed.isDisjoint(with: present) }
        // The two may have stood side by side at another time, or one has the link of the other's namesake.
        func wereBeside(_ first: CalendarMeetingKeys.Meeting, _ second: CalendarMeetingKeys.Meeting) -> Bool {
            remembered.contains {
                !$0.names.isDisjoint(with: first.names) && !$0.others.isDisjoint(with: second.names)
                    || !$0.names.isDisjoint(with: second.names) && !$0.others.isDisjoint(with: first.names)
            } || first.links.isDisjoint(with: second.links)
                && !second.links.isDisjoint(with: namesakeLinks(of: first.names, in: remembered))
        }
        for isLinked in [true, false] {
            for index in known.indices {
                for candidate in missing.intersection(left).sorted()
                where (!isLinked || !remembered[candidate].links.isDisjoint(with: known[index].links))
                    && remembered[candidate].mayBe(known[index]) && !wereBeside(remembered[candidate], known[index]) {
                    known[index].merge(remembered[candidate])
                    left.remove(candidate)
                }
            }
        }
        let series = Set(shown.flatMap(\.group.copies).filter(\.isMacSeries).map(\.key))
        for index in known.indices {
            // A key that a meeting of a series had before may be that of another one now.
            known[index].names.subtract(series.subtracting(shown[index].group.copies.map(\.key)))
            // A copy that is behind may repeat the time at which the meeting was hidden, and hidden outlasts a move.
            for copy in shown[index].group.copies where !isSameStart(copy.event.startDate, known[index].start) {
                let behind = CalendarMeetingKeys.Meeting([copy], agreeing: [copy], at: copy.event.startDate)
                known[index].isHidden = known[index].isHidden || missing.contains {
                    remembered[$0].isHidden && remembered[$0].mayBe(behind) && !wereBeside(remembered[$0], behind)
                }
            }
            // What the calendars show now goes before what was seen earlier.
            known[index].names.subtract(shown[index].group.others)
            known[index].others.subtract(shown[index].names)
        }
        return (known, left.sorted().map { remembered[$0] })
    }

    /// The copies of one meeting, in the order of their sources. Those left standing are the ones that
    /// do not repeat a time which another calendar took back without naming a new one.
    private struct Meeting {
        var copies: [CalendarAnswers.Copy] = []
        var standing: [CalendarAnswers.Copy] = []
        /// The names of the entries that share a calendar, title and time with one of its own.
        var others: Set<String> = []
    }

    /// Copies are one meeting when they share a provider's ID, share title and time, or one repeats
    /// what another calendar took back. Two entries of one calendar never are, also not through a
    /// third copy: each finds its own, and two that were seen side by side stay apart from then on.
    private static func meetings(
        _ answers: CalendarAnswers, at now: Date, until end: Date, disabledCalendarIDs: Set<String>, keys: CalendarMeetingKeys
    ) -> [Meeting] {
        func isOff(_ calendarID: String?) -> Bool { calendarID.map(disabledCalendarIDs.contains) ?? false }
        let copies = answers.sources.flatMap { source in
            source.copies.filter {
                $0.event.endDate > now && !isOff($0.event.calendarID)
                    && ($0.isAway || source.id == CalendarAnswers.macID || $0.event.startDate < end)
            }.map { Entry(source: source.id, copy: $0, keys: keys) }
        }

        var parent = Array(copies.indices)
        var members = copies.indices.map { [$0] }
        func root(_ index: Int) -> Int {
            var index = index
            while parent[index] != index { index = parent[index] }
            return index
        }
        /// Makes two copies one meeting, unless that takes two entries of one calendar together.
        @discardableResult func join(_ first: Int, _ second: Int) -> Bool {
            let (first, second) = (min(root(first), root(second)), max(root(first), root(second)))
            guard first != second else { return true }
            guard !members[first].contains(where: { one in members[second].contains { copies[one].isApart(from: copies[$0]) } })
            else { return false }
            parent[second] = first
            members[first] += members[second]
            return true
        }

        var byID: [String: Int] = [:]
        for index in copies.indices where copies[index].copy.event.source != .eventKit {
            let id = "\(copies[index].copy.event.source.rawValue)|\(copies[index].copy.event.id)"
            if let first = byID[id] { join(first, index) } else { byID[id] = index }
        }

        // A calendar that repeats what another one took back is behind. What was one meeting before stays
        // one, then come the copies that still agree, and what is left over has not heard of the change.
        var withdrawals = answers.sources.flatMap { source in
            source.withdrawals.filter { !isOff($0.calendarID) }.map { withdrawal in
                TakenBack(source: source.id, withdrawal: withdrawal, successor: copies.indices.first {
                    copies[$0].source == source.id && copies[$0].copy.key == withdrawal.key && !withdrawal.outdates(copies[$0].copy)
                }, known: Set(keys.meetings.indices.filter { !keys.meetings[$0].names.isDisjoint(with: withdrawal.names) }))
            }
        }
        // One calendar may have moved a meeting that another one deleted. A third that repeats the old time
        // still belongs to the moved one, with all that was done with it.
        withdrawals = withdrawals.filter { $0.successor != nil } + withdrawals.filter { $0.successor == nil }
        var gone = Set<Int>()
        var isBehind: [Int: Int] = [:]
        func follow(onlyKnown: Bool) {
            for (position, one) in withdrawals.enumerated() {
                let withdrawal = one.withdrawal
                // A calendar that took it back itself has another meeting there now.
                var heard = one.heard
                for other in withdrawals where other.withdrawal.calendar != withdrawal.calendar && other.withdrawal.isSame(as: withdrawal) {
                    heard.insert(other.withdrawal.calendar)
                }
                defer { withdrawals[position].heard = heard }
                if let successor = one.successor { heard.formUnion(members[root(successor)].map { copies[$0].copy.calendar }) }
                func isKnown(_ index: Int) -> Bool { !copies[index].known.isDisjoint(with: one.known) }
                func rank(_ index: Int) -> (Int, Int, TimeInterval, Int) {
                    let event = copies[index].copy.event
                    return (isKnown(index) ? 0 : 1, event.meetingURL == withdrawal.link ? 0 : 1,
                            abs(event.startDate.timeIntervalSince(withdrawal.startDate)), index)
                }
                let otherLinks = namesakeLinks(of: withdrawal.names, in: keys.meetings).subtracting([withdrawal.link].compactMap { $0 })
                let outdated = copies.indices.filter { index in
                    withdrawal.outdates(copies[index].copy) && !gone.contains(index) && (!onlyKnown || isKnown(index))
                        && copies[index].beside.isDisjoint(with: one.known)
                        && (isKnown(index) || copies[index].copy.event.meetingURL.map { !otherLinks.contains($0) } ?? true)
                        // Whoever stands beside the calendar's own other entry is a copy of that one.
                        && !members[root(index)].contains { copies[$0].copy.calendar == withdrawal.calendar && copies[$0].copy.key != withdrawal.key }
                }.sorted { rank($0) < rank($1) }
                for index in outdated where !heard.contains(copies[index].copy.calendar) {
                    if let successor = one.successor {
                        let behind = members[root(index)].filter { withdrawal.outdates(copies[$0].copy) }
                        guard join(successor, index) else { continue }
                        for one in behind where one != successor { isBehind[one] = successor }
                        heard.formUnion(members[root(successor)].map { copies[$0].copy.calendar })
                    } else {
                        gone.formUnion(copies.indices.filter { copies[$0].isSameEntry(as: copies[index]) && withdrawal.outdates(copies[$0].copy) })
                        heard.insert(copies[index].copy.calendar)
                    }
                }
            }
        }
        follow(onlyKnown: true)

        var others = Array(repeating: Set<String>(), count: copies.count)
        var pairs: [(rank: Rank, first: Int, second: Int)] = []
        for sameTitle in Dictionary(grouping: copies.indices, by: { copies[$0].copy.event.title.lowercased() }).values {
            let inOrder = sameTitle.sorted { copies[$0].copy.event.startDate < copies[$1].copy.event.startDate }
            for (position, first) in inOrder.enumerated() {
                for second in inOrder[(position + 1)...] {
                    guard isSameStart(copies[first].copy.event.startDate, copies[second].copy.event.startDate) else { break }
                    if copies[first].isOtherEntry(than: copies[second]) {
                        others[first].formUnion(copies[second].copy.names)
                        others[second].formUnion(copies[first].copy.names)
                    } else {
                        pairs.append((Rank(copies[first], copies[second], hidden: keys.hidden), first, second))
                    }
                }
            }
        }
        for pair in pairs.sorted(by: { $0.rank < $1.rank }) { join(pair.first, pair.second) }
        follow(onlyKnown: false)

        // Two calendars that moved the same meeting to different times still hold one meeting. Another
        // link says that they each moved one of two namesakes.
        for (position, first) in withdrawals.enumerated() {
            for second in withdrawals[(position + 1)...] where first.source != second.source
                && first.withdrawal.title == second.withdrawal.title
                && isSameStart(first.withdrawal.startDate, second.withdrawal.startDate) {
                guard let one = first.successor, let other = second.successor else { continue }
                let links = Set([one, other].compactMap { copies[$0].copy.event.meetingURL })
                if links.count < 2 { join(one, other) }
            }
        }

        // Who is behind a copy that is over is over as well.
        while let next = isBehind.first(where: { gone.contains($0.value) && !gone.contains($0.key) }) { gone.insert(next.key) }

        return copies.indices.filter { parent[$0] == $0 }.map { root in
            let members = members[root].sorted()
            return Meeting(copies: members.map { copies[$0].copy }, standing: members.filter { !gone.contains($0) }.map { copies[$0].copy },
                           others: members.reduce(into: []) { $0.formUnion(others[$1]) })
        }
    }

    /// A time that a source took back, with the copy that has the new one and the calendars that know.
    private struct TakenBack {
        let source: String
        let withdrawal: CalendarAnswers.Withdrawal
        let successor: Int?
        let known: Set<Int>
        var heard: Set<String> = []
    }

    /// A copy with the remembered meetings that it belongs to, and those it was seen beside.
    private struct Entry {
        let source: String
        let copy: CalendarAnswers.Copy
        let known: Set<Int>
        let beside: Set<Int>

        init(source: String, copy: CalendarAnswers.Copy, keys: CalendarMeetingKeys) {
            let names = copy.names
            self.source = source
            self.copy = copy
            known = Set(keys.meetings.indices.filter { !keys.meetings[$0].names.isDisjoint(with: names) })
            beside = Set(keys.meetings.indices.filter { !keys.meetings[$0].others.isDisjoint(with: names) })
        }

        func isSameEntry(as other: Entry) -> Bool { copy.calendar == other.copy.calendar && copy.key == other.copy.key }
        func isOtherEntry(than other: Entry) -> Bool {
            guard copy.calendar == other.copy.calendar, copy.key != other.copy.key else { return false }
            // An entry that is missing right now may have been replaced by one with the same link.
            return copy.isAway == other.copy.isAway || copy.event.meetingURL != other.copy.event.meetingURL
        }
        func isApart(from other: Entry) -> Bool {
            isOtherEntry(than: other) || !known.isDisjoint(with: other.beside) || !beside.isDisjoint(with: other.known)
        }
    }

    /// Which copies find each other first when a calendar holds namesakes. It is the same on every read:
    /// the pair known from before, then the same link, start, hidden state and end, then their keys.
    private struct Rank: Comparable {
        private let order: [Double]
        private let keys: [String]

        init(_ first: Entry, _ second: Entry, hidden: Set<String>) {
            let (one, two) = (first.copy.event, second.copy.event)
            order = [
                first.known.isDisjoint(with: second.known) ? 1 : 0,
                one.meetingURL == nil || two.meetingURL == nil ? 1 : one.meetingURL == two.meetingURL ? 0 : 2,
                abs(one.startDate.timeIntervalSince(two.startDate)),
                hidden.contains(one.id) == hidden.contains(two.id) ? 0 : 1,
                abs(one.endDate.timeIntervalSince(two.endDate)),
            ]
            keys = [first, second].map { "\($0.source)|\($0.copy.calendar)|\($0.copy.key)" }.sorted()
        }

        static func < (first: Rank, second: Rank) -> Bool {
            first.order == second.order ? first.keys.lexicographicallyPrecedes(second.keys)
                : first.order.lexicographicallyPrecedes(second.order)
        }
    }
}
