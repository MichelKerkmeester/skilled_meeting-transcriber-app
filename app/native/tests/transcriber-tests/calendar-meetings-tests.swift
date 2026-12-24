// ───────────────────────────────────────────────────────────────
// MODULE: Calendar Meetings Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore
import Testing
@testable import TranscriberApp

// MARK: - 1. NAMED FAULTS

@Suite("Calendar meetings decision")
struct CalendarMeetingsTests {
    /// The controller's part: it asks, hands over the answers and keeps what the decision returns.
    private struct Bench {
        var answers = CalendarAnswers()
        var keys = CalendarMeetingKeys()
        var list: [UnifiedCalendarEvent] = []
        var act: [UnifiedCalendarEvent] = []
        var disabled: Set<String> = []
        let start = Date(timeIntervalSince1970: 1_797_600_000)

        init(_ accounts: String...) { answers.keep(accounts) }

        func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

        mutating func ask(_ source: String, at seconds: TimeInterval) -> Int {
            answers.ask(source, at: at(seconds), upTo: at(86_400))
        }

        mutating func answer(_ source: String, at seconds: TimeInterval, _ events: UnifiedCalendarEvent...) {
            let question = ask(source, at: seconds)
            answers.settle(question, .init(events: events))
            decide(at: seconds)
        }

        mutating func decide(at seconds: TimeInterval) {
            let decision = CalendarMeetings.decide(answers, at: at(seconds), keys: keys, shownIDs: Set(list.map(\.id)),
                                                   accountsUntil: at(86_400), disabledCalendarIDs: disabled)
            (list, act, keys) = (decision.list, decision.toActOn, decision.keys)
        }

        func event(_ id: String, _ title: String = "Review", at seconds: TimeInterval, on account: String? = nil,
                   calendar: String? = nil, link: String? = nil) -> UnifiedCalendarEvent {
            let source: UnifiedCalendarEvent.CalendarSource = account == nil ? .eventKit
                : account == "outlook" ? .microsoftCalendar : .googleCalendar
            return UnifiedCalendarEvent(id: id, title: title, startDate: at(seconds), endDate: at(seconds + 1800), isAllDay: false,
                                        source: source, calendarID: calendar ?? account ?? "mac",
                                        meetingURL: link.flatMap(URL.init(string:)), accountID: account)
        }
    }

    @Test("round 4: a meeting on two accounts keeps its identity while either is still being asked")
    func twoAccountsKeepOneIdentity() {
        for set in [\CalendarMeetingKeys.Meeting.handled, \.dismissed, \.notified, \.recorded] {
            var bench = Bench("google", "outlook")
            bench.answer("google", at: 0, bench.event("g", at: 600, on: "google"))
            bench.answer("outlook", at: 1, bench.event("o", at: 600, on: "outlook"))
            bench.keys.insert(bench.list[0], in: set)
            _ = bench.ask("google", at: 60)
            bench.answer("outlook", at: 60, bench.event("o", at: 600, on: "outlook"))
            #expect(bench.list.map(\.id) == ["g"] && bench.act.map(\.id) == ["g"])
            #expect(bench.keys.contains(bench.act[0], in: set))
        }
        var bench = Bench("google", "outlook")
        bench.answer("google", at: 0, bench.event("g", at: 600, on: "google"))
        bench.keys.hide(bench.list[0])
        _ = bench.ask("google", at: 60)
        bench.answer("outlook", at: 60, bench.event("o", at: 600, on: "outlook"))
        #expect(bench.act.isEmpty && bench.keys.hidden == ["g", "o"])
        // The hidden copy's account leaves, and the other copy stays hidden.
        bench.answers.keep(["outlook"])
        bench.decide(at: 61)
        #expect(bench.act.isEmpty)
    }

    @Test("round 4: a timed out read keeps the last answer until that is 150 seconds old")
    func failedReadKeepsTheLastAnswer() {
        var bench = Bench("google")
        bench.answer("google", at: 0, bench.event("g", at: 600, on: "google"))
        let question = bench.ask("google", at: 60)
        bench.answers.fail(question, "timed out")
        bench.decide(at: 100)
        #expect(bench.answers.errors == ["timed out"] && bench.list.map(\.id) == ["g"] && bench.act.map(\.id) == ["g"])
        bench.decide(at: 150)
        #expect(bench.act.count == 1)
        bench.decide(at: 151)
        #expect(bench.act.isEmpty && bench.list.count == 1)
        bench.answer("google", at: 160)
        #expect(bench.list.isEmpty && bench.answers.errors.isEmpty)
    }

    @Test("round 3: a meeting cancelled while the Mac slept is listed and starts nothing")
    func nightOldAnswerStartsNothing() {
        var bench = Bench("google")
        bench.answer("google", at: 0, bench.event("g", at: 18_000, on: "google"))
        bench.answer(CalendarAnswers.macID, at: 18_010)
        #expect(bench.list.map(\.id) == ["g"] && bench.act.isEmpty)
    }

    @Test("round 3: a moved meeting leaves its old time with the first calendar that says so")
    func firstMoveWins() {
        for macIsFirst in [true, false] {
            var bench = Bench("google")
            func say(_ isMac: Bool, _ time: TimeInterval, _ start: TimeInterval) {
                if isMac { bench.answer(CalendarAnswers.macID, at: time, bench.event("m", at: start)) }
                else { bench.answer("google", at: time, bench.event("g", at: start, on: "google")) }
            }
            say(true, 0, 600)
            say(false, 1, 600)
            #expect(bench.list.map(\.id) == ["m"])
            say(macIsFirst, 60, 4200)
            #expect(bench.list.map(\.startDate) == [bench.at(4200)] && bench.act.map(\.startDate) == [bench.at(4200)])
            // The other calendar repeats the old time, which is no news.
            say(!macIsFirst, 61, 600)
            #expect(bench.list.map(\.startDate) == [bench.at(4200)])
            say(!macIsFirst, 120, 4200)
            #expect(bench.list.count == 1)
        }
    }

    @Test("round 2: a late answer counts until a newer one has arrived, and never after a change")
    func lateAnswers() {
        var bench = Bench("google")
        let questions = (0..<3).map { bench.ask("google", at: TimeInterval($0 * 60)) }
        func used(_ index: Int) -> Bool { bench.answers.settle(questions[index], .init(events: [bench.event("\(index)", at: 600, on: "google")])) }
        let results = [used(0), used(2), used(1)]
        #expect(results == [true, true, false])
        bench.decide(at: 130)
        #expect(bench.list.map(\.id) == ["2"])
        // A newer failure does not make an older good answer worthless, and its error stays.
        let slow = bench.ask("google", at: 180), failed = bench.ask("google", at: 240)
        bench.answers.fail(failed, "offline")
        let isUsed = bench.answers.settle(slow, .init(events: [bench.event("slow", at: 600, on: "google")]))
        #expect(isUsed && bench.answers.errors == ["offline"])
        let retired = bench.ask("google", at: 300)
        bench.answers.apply(.deleted(bench.event("slow", at: 600, on: "google")), at: bench.at(301))
        let isRefused = !bench.answers.settle(retired, .init(events: [bench.event("slow", at: 600, on: "google")]))
        bench.decide(at: 302)
        #expect(isRefused && bench.list.isEmpty)
    }

    // MARK: Merging

    @Test("copies are one meeting by title and a start within five minutes, and the Mac's copy leads")
    func copiesMerge() {
        var bench = Bench("google", "outlook")
        bench.answer(CalendarAnswers.macID, at: 0, bench.event("m1", at: 600), bench.event("m2", at: 600, calendar: "other"),
                     bench.event("late", "Late", at: 9000))
        bench.answer("google", at: 1, bench.event("g", "REVIEW", at: 720, on: "google", link: "https://meet.google.com/abc-defg-hij"),
                     bench.event("next", at: 4200, on: "google"), bench.event("early", "Early", at: 300, on: "google"))
        #expect(bench.list.map(\.id) == ["early", "m1", "next", "late"])
        #expect(bench.list[1].meetingURL?.host() == "meet.google.com")
        bench.disabled = ["mac", "other"]
        bench.decide(at: 2)
        #expect(bench.list.map(\.id) == ["early", "g", "next"])
        bench.answers.keep([])
        bench.decide(at: 3)
        #expect(bench.list.isEmpty && bench.act.isEmpty)
    }

    @Test("a calendar that could not be read keeps its events and their time beside the others")
    func unreadCalendarKeepsItsEvents() {
        var bench = Bench("google")
        let work = bench.event("w", "Work", at: 600, on: "google", calendar: "work")
        let team = bench.event("t", "Team", at: 900, on: "google", calendar: "team")
        bench.answer("google", at: 0, work, team)
        let question = bench.ask("google", at: 120)
        bench.answers.settle(question, .init(events: [work], errors: ["Team: offline"], unreadCalendarIDs: ["team"]))
        bench.decide(at: 160)
        #expect(bench.list.map(\.id) == ["w", "t"] && bench.act.map(\.id) == ["w"])
    }

    @Test("two meetings with one title stay two when only one of them moves")
    func namesakesStayApart() {
        var bench = Bench("google", "outlook")
        bench.answer("google", at: 0, bench.event("a", at: 600, on: "google"), bench.event("b", at: 660, on: "google"))
        bench.answer("outlook", at: 1, bench.event("o", at: 660, on: "outlook"))
        bench.answer("google", at: 60, bench.event("a", at: 4200, on: "google"), bench.event("b", at: 660, on: "google"))
        #expect(bench.list.map(\.startDate) == [bench.at(660), bench.at(4200)])
    }

    @Test("hiding one shown occurrence never hides the rest of a series on the Mac")
    func seriesKeepsItsOtherOccurrences() {
        var bench = Bench("google")
        func occurrence(_ seconds: TimeInterval) -> UnifiedCalendarEvent {
            var event = bench.event("series", at: seconds)
            event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                                   seriesID: "s", originalStartTime: bench.at(seconds))
            return event
        }
        bench.answer("google", at: 0, bench.event("g", at: 600, on: "google"))
        bench.keys.hide(bench.list[0])
        bench.answer(CalendarAnswers.macID, at: 1, occurrence(600), occurrence(7200))
        #expect(bench.act.map(\.startDate) == [bench.at(7200)] && bench.keys.hidden == ["g"])
        bench.answers.keep([])
        bench.decide(at: 2)
        #expect(bench.act.map(\.startDate) == [bench.at(7200)] && bench.list.count == 1)
    }

    @Test("an edit in the app moves every copy, and a snooze and a dismissal follow the shown one")
    func editMovesEveryCopy() {
        var bench = Bench("google", "outlook")
        bench.answer(CalendarAnswers.macID, at: 0, bench.event("m", at: 600))
        bench.answer("google", at: 1, bench.event("g", at: 600, on: "google"))
        bench.answer("outlook", at: 2, bench.event("o|600", at: 600, on: "outlook"))
        bench.keys.snooze(bench.list[0], until: bench.at(500))
        bench.answers.keep(["google", "outlook"])
        bench.disabled = ["mac"]
        bench.decide(at: 3)
        #expect(bench.keys.snoozed[CalendarMeetingKeys.occurrence(bench.list[0])] == bench.at(500))
        bench.disabled = []
        bench.answers.apply(.saved(bench.event("g", at: 4200, on: "google")), at: bench.at(10))
        bench.decide(at: 10)
        #expect(bench.list.map(\.startDate) == [bench.at(4200)] && bench.act.count == 1)
        #expect(bench.keys.snoozed[CalendarMeetingKeys.occurrence(bench.list[0])] == nil)
        bench.answers.apply(.deleted(bench.list[0]), at: bench.at(20))
        bench.decide(at: 20)
        #expect(bench.list.isEmpty)
    }

    @Test("a hidden meeting stays hidden when its copy is deleted and another calendar moves it")
    func hiddenOutlivesItsCopy() {
        var bench = Bench("google", "outlook")
        bench.answer("google", at: 0, bench.event("g", at: 600, on: "google"))
        bench.keys.hide(bench.list[0])
        bench.answers.apply(.deleted(bench.list[0]), at: bench.at(1))
        bench.answer("outlook", at: 2, bench.event("o", at: 600, on: "outlook"))
        #expect(bench.list.isEmpty && bench.keys.hidden == ["g", "o"])
        bench.answer("outlook", at: 60, bench.event("o", at: 4200, on: "outlook"))
        #expect(bench.act.isEmpty)
    }

    @Test("round 6: a hidden or handled meeting stays so on a new copy while another calendar still repeats its old time")
    func lateCopyKeepsTheMeetingDone() {
        for set in [\CalendarMeetingKeys.Meeting.isHidden, \.dismissed, \.handled, \.recorded] {
            var bench = Bench("google", "outlook")
            bench.answer(CalendarAnswers.macID, at: 0, bench.event("m", at: 1200))
            bench.answer("google", at: 1, bench.event("g", at: 1200, on: "google"))
            bench.answer("google", at: 60, bench.event("g", at: 2400, on: "google"))
            #expect(bench.list.map(\.startDate) == [bench.at(2400)])
            if set == \.isHidden { bench.keys.hide(bench.list[0]) } else { bench.keys.insert(bench.list[0], in: set) }
            bench.decide(at: 61)
            bench.disabled = ["google"]
            bench.answer(CalendarAnswers.macID, at: 70, bench.event("m", at: 1200))
            let new = bench.event("o", at: 2400, on: "outlook")
            bench.answer("outlook", at: 80, new)
            #expect(bench.keys.contains(new, in: set))
            #expect(bench.act.contains { $0.id == "o" } == (set != \.isHidden))
        }
    }

    @Test("round 6: a calendar that is behind belongs to the moved meeting, also when a third one deleted it")
    func movedAndDeletedAtOnce() {
        var bench = Bench("google", "outlook")
        bench.answer(CalendarAnswers.macID, at: 0, bench.event("m", at: 600))
        bench.answer("google", at: 1, bench.event("g", at: 600, on: "google"))
        bench.answer("outlook", at: 2, bench.event("o", at: 600, on: "outlook"))
        bench.answers.apply(.deleted(bench.event("g", at: 600, on: "google")), at: bench.at(10))
        bench.answers.apply(.saved(bench.event("o", at: 4200, on: "outlook")), at: bench.at(11))
        bench.decide(at: 11)
        #expect(bench.list.map(\.id) == ["o"])
        bench.keys.hide(bench.list[0])
        bench.decide(at: 12)
        bench.answers.keep([])
        // The Mac hears of the next move when both accounts are off.
        bench.answer(CalendarAnswers.macID, at: 60, bench.event("m", at: 7200))
        #expect(bench.act.isEmpty && bench.keys.hidden.contains("m"))
    }

    @Test("round 6: a hidden meeting stays hidden when its other account repeats the old time under the same ID")
    func sharedIDAtTwoTimes() {
        var bench = Bench("g1", "g2")
        for account in ["g1", "g2"] { bench.answer(account, at: 0, bench.event("shared", at: 600, on: account)) }
        bench.answers.apply(.saved(bench.event("shared", at: 4200, on: "g2")), at: bench.at(10))
        bench.decide(at: 10)
        #expect(bench.list.map(\.startDate) == [bench.at(4200)])
        bench.keys.insert(bench.list[0], in: \.isHidden)
        bench.decide(at: 11)
        // The account that moved it goes off, and the Mac brings its copy at the new time.
        bench.answers.keep(["g1"])
        bench.answer(CalendarAnswers.macID, at: 60, bench.event("m", at: 4200))
        #expect(!bench.act.contains { $0.id == "m" })
    }

    @Test("round 6: a new copy at the time a meeting was hidden is hidden, also while another calendar has a newer time")
    func hiddenTimeOnACopyThatIsBehind() {
        var bench = Bench("google", "outlook")
        bench.answer("outlook", at: 0, bench.event("o", at: 600, on: "outlook"))
        bench.answer("google", at: 1, bench.event("g", at: 600, on: "google"))
        bench.answer(CalendarAnswers.macID, at: 2, bench.event("m", at: 4200))
        bench.keys.hide(bench.event("m", at: 4200))
        bench.disabled = ["mac"]
        bench.decide(at: 3)
        // Outlook names the hidden time, and Google has already moved on.
        bench.answers.apply(.saved(bench.event("g", at: 7200, on: "google")), at: bench.at(61))
        let late = bench.ask("outlook", at: 60)
        bench.answers.settle(late, .init(events: [bench.event("o", at: 4200, on: "outlook")]))
        bench.decide(at: 62)
        #expect(bench.act.isEmpty)
    }

    // MARK: Namesakes

    /// Two meetings of one name at one time, as the Mac and Google hold them.
    private func namesakes(_ bench: Bench, apart: TimeInterval = 60) -> (mac: [UnifiedCalendarEvent], google: [UnifiedCalendarEvent]) {
        ([bench.event("m1", at: 600), bench.event("m2", at: 600 + apart)],
         [bench.event("g1", at: 600, on: "google"), bench.event("g2", at: 600 + apart, on: "google")])
    }

    private func say(_ bench: inout Bench, _ source: String, at seconds: TimeInterval, _ events: [UnifiedCalendarEvent]) {
        let question = bench.ask(source, at: seconds)
        bench.answers.settle(question, .init(events: events))
        bench.decide(at: seconds)
    }

    @Test("two entries in one calendar are two meetings, also beside copies in another calendar")
    func entriesOfOneCalendarStayTwo() {
        var bench = Bench("google", "outlook")
        let (mac, google) = namesakes(bench)
        say(&bench, CalendarAnswers.macID, at: 0, mac)
        #expect(bench.list.map(\.id) == ["m1", "m2"] && bench.act.map(\.id) == ["m1", "m2"])
        // One copy between the two belongs to one of them and ties them together for neither.
        bench.answer("outlook", at: 1, bench.event("o", at: 630, on: "outlook"))
        #expect(bench.list.map(\.id) == ["m1", "m2"])
        for order in [google, google.reversed()] {
            say(&bench, "google", at: 2, order)
            #expect(bench.list.map(\.id) == ["m1", "m2"] && bench.act.count == 2)
        }
        bench.answers.keep(["google"])
        bench.disabled = ["mac"]
        bench.decide(at: 3)
        #expect(bench.list.map(\.id) == ["g1", "g2"])
    }

    @Test("what is done with one namesake never reaches the other, also when the first one is deleted")
    func marksStayWithOneNamesake() {
        for set in [\CalendarMeetingKeys.Meeting.handled, \.dismissed, \.notified, \.recorded, \.isHidden] {
            var bench = Bench("google")
            // The same time leaves nothing but the memory to tell the two pairs apart.
            let (mac, google) = namesakes(bench, apart: 0)
            say(&bench, CalendarAnswers.macID, at: 0, mac)
            say(&bench, "google", at: 1, google)
            if set == \.isHidden { bench.keys.hide(mac[0]) } else { bench.keys.insert(mac[0], in: set) }
            bench.decide(at: 2)
            #expect(bench.keys.contains(mac[0], in: set) && !bench.keys.contains(mac[1], in: set))
            #expect(bench.act.contains { $0.id == "m2" })
            // Google hears of the deletion first, then the Mac.
            say(&bench, "google", at: 60, [google[1]])
            say(&bench, CalendarAnswers.macID, at: 61, [mac[1]])
            #expect(bench.act.map(\.id) == ["m2"] && !bench.keys.contains(mac[1], in: set) && !bench.keys.contains(google[1], in: set))
            bench.answers.keep([])
            bench.decide(at: 62)
            #expect(bench.act.map(\.id) == ["m2"])
        }
        var bench = Bench()
        let mac = namesakes(bench).mac
        say(&bench, CalendarAnswers.macID, at: 0, mac)
        bench.keys.snooze(mac[0], until: bench.at(500))
        bench.decide(at: 1)
        #expect(bench.keys.snoozed == [CalendarMeetingKeys.occurrence(mac[0]): bench.at(500)])
    }

    @Test("one namesake that moves or is deleted leaves the other in place on every calendar")
    func oneNamesakeLeaves() {
        for isDeleted in [true, false] {
            var bench = Bench("google")
            let (mac, google) = namesakes(bench)
            say(&bench, CalendarAnswers.macID, at: 0, mac)
            say(&bench, "google", at: 1, google)
            let moved = bench.event("g1", at: 4200, on: "google")
            bench.answers.apply(isDeleted ? .deleted(google[0]) : .saved(moved), at: bench.at(10))
            bench.decide(at: 10)
            let rest = isDeleted ? [660] : [660, 4200] as [TimeInterval]
            #expect(bench.list.map(\.startDate) == rest.map(bench.at))
            // The Mac repeats both for a while. Once it has let go of one, the other is not behind.
            say(&bench, CalendarAnswers.macID, at: 60, mac)
            #expect(bench.list.map(\.startDate) == rest.map(bench.at))
            say(&bench, CalendarAnswers.macID, at: 120, isDeleted ? [mac[1]] : [bench.event("m1", at: 4200), mac[1]])
            say(&bench, "google", at: 121, isDeleted ? [google[1]] : [moved, google[1]])
            #expect(bench.list.map(\.startDate) == rest.map(bench.at) && bench.act.count == rest.count)
            bench.answers.keep([])
            bench.decide(at: 122)
            #expect(bench.list.map(\.startDate) == rest.map(bench.at))
        }
    }

    @Test("round 6: a namesake deleted on one calendar and moved on another leaves the second one in place")
    func namesakeDeletedAndMoved() {
        var bench = Bench("google", "outlook")
        let links = ["https://\(Self.room)", "https://meet.google.com/xxx-yyyy-zzz"]
        func both(_ id: String, _ account: String?) -> [UnifiedCalendarEvent] {
            (0...1).map { bench.event("\(id)\($0)", at: 600, on: account, link: links[$0]) }
        }
        bench.disabled = ["outlook"]
        say(&bench, CalendarAnswers.macID, at: 0, both("m", nil))
        say(&bench, "google", at: 1, both("g", "google"))
        say(&bench, "outlook", at: 2, both("o", "outlook"))
        bench.answers.apply(.deleted(both("o", "outlook")[1]), at: bench.at(10))
        bench.answers.apply(.saved(bench.event("g1", at: 4200, on: "google", link: links[1])), at: bench.at(11))
        bench.decide(at: 11)
        // Outlook is switched on again and holds neither of them.
        bench.disabled = []
        say(&bench, "outlook", at: 20, [])
        let rest = bench.act.map(\.startDate)
        #expect(rest == [bench.at(600), bench.at(4200)])
        // Google alone still vouches for the one that stayed.
        say(&bench, "google", at: 160, [both("g", "google")[0], bench.event("g1", at: 4200, on: "google", link: links[1])])
        #expect(bench.act.map(\.startDate) == rest)
    }

    // MARK: Moves out of the range

    @Test("round 5: a meeting moved out of the read range leaves its old time on every calendar")
    func movedOutOfTheRange() {
        var bench = Bench("google")
        bench.answer(CalendarAnswers.macID, at: 0, bench.event("m", at: 600))
        bench.answer("google", at: 1, bench.event("g", at: 600, on: "google"))
        bench.keys.hide(bench.event("other", "Other", at: 600))
        // Google's answer leaves the meeting out, so it is asked for by its ID.
        let missing = bench.answers.missing(from: .init(), of: "google", at: bench.at(60), upTo: bench.at(86_400))
        #expect(missing.map(\.id) == ["g"])
        bench.answer("google", at: 60, bench.event("g", at: 90_000, on: "google"))
        #expect(bench.list.isEmpty && bench.act.isEmpty)
        // The Mac has not synced yet, and Google's next answer has nothing to add.
        bench.answer(CalendarAnswers.macID, at: 120, bench.event("m", at: 600))
        bench.answer("google", at: 121)
        #expect(bench.list.isEmpty && bench.act.isEmpty)
        #expect(bench.answers.missing(from: .init(), of: "google", at: bench.at(180), upTo: bench.at(86_400)).isEmpty)
        bench.answer("google", at: 180, bench.event("g", at: 900, on: "google"))
        #expect(bench.list.map(\.id) == ["g"] && bench.act.map(\.startDate) == [bench.at(900)])
    }

    @Test("a missing meeting that could not be asked for is not shown and is asked for again")
    func missingMeetingIsAskedAgain() {
        var bench = Bench("google")
        let event = bench.event("g", at: 600, on: "google")
        bench.answer("google", at: 0, event)
        bench.answer(CalendarAnswers.macID, at: 1, bench.event("m", at: 600))
        let question = bench.ask("google", at: 60)
        bench.answers.settle(question, .init(unreadEventKeys: [CalendarAnswers.key(event)]))
        bench.decide(at: 60)
        #expect(bench.list.map(\.id) == ["m"])
        #expect(bench.answers.missing(from: .init(), of: "google", at: bench.at(120), upTo: bench.at(86_400)).map(\.id) == ["g"])
        bench.answer("google", at: 120, bench.event("g", at: 90_000, on: "google"))
        #expect(bench.list.isEmpty)
    }

    @Test("a series that is moved as a whole takes its old times along")
    func movedSeries() {
        var bench = Bench("google")
        func occurrence(_ id: String, _ seconds: TimeInterval) -> UnifiedCalendarEvent {
            var event = bench.event(id, at: seconds, on: "google")
            event.calendarOccurrence = CalendarOccurrenceReference(provider: .googleCalendar, calendarID: "google", eventID: id,
                                                                   seriesID: "s", originalStartTime: bench.at(seconds))
            return event
        }
        bench.answer(CalendarAnswers.macID, at: 0, bench.event("m", at: 600))
        bench.answer("google", at: 1, occurrence("s_600", 600))
        bench.keys.hide(bench.list[0])
        bench.answer("google", at: 60, occurrence("s_4200", 4200))
        #expect(bench.list.allSatisfy { bench.keys.hidden.contains($0.id) } && bench.act.isEmpty)
        #expect(bench.keys.hidden.contains("s_4200"))
    }

    // MARK: Detected calls

    private typealias Policy = ScheduledMeetingNotificationPolicy

    private func call(_ url: String?, _ platform: MeetingCandidate.Platform = .googleMeet,
                      session: String = "call", app: String? = nil) -> MeetingCandidate {
        MeetingCandidate(id: session, platform: platform, appName: "App", url: url, evidence: [.micActive],
                         startedAt: Date(timeIntervalSince1970: 0), meetingTitle: nil, sourceBundleID: app)
    }

    private static let room = "meet.google.com/abc-defg-hij"

    @Test("round 5: a detected call of a hidden or recorded meeting starts nothing, also beside the next one in its room")
    func detectedCallOfADoneMeeting() {
        for isHidden in [true, false] {
            var bench = Bench("google")
            let link = "https://\(Self.room)"
            func answer(_ seconds: TimeInterval) {
                bench.answer("google", at: seconds, bench.event("first", "First", at: 0, on: "google", link: link),
                             bench.event("next", "Next", at: 1800, on: "google", link: link))
            }
            func match(_ seconds: TimeInterval, _ url: String? = Self.room, _ platform: MeetingCandidate.Platform = .googleMeet) -> Policy.DetectedCallMatch {
                bench.decide(at: seconds)
                return Policy.detectedCallMatch(call(url, platform), vouched: bench.act, keys: bench.keys, now: bench.at(seconds))
            }
            answer(0)
            #expect(match(10) == .event(bench.list[0]))
            // An old answer does not turn a call into a calendar meeting.
            #expect(match(200) == .noEvent)
            if isHidden { bench.keys.hide(bench.list[0]) } else { bench.keys.insert(bench.list[0], in: \.recorded) }
            answer(1560)
            // The next meeting is four minutes away, and the call is still the first one's.
            #expect(match(1560) == .doneMeeting)
            // A desktop call has no link. Another room or service is another call.
            #expect(match(1560, nil) == .doneMeeting && match(1560, nil, .unknown) == .doneMeeting)
            #expect(match(1560, nil, .zoom) == .noEvent && match(1560, "meet.google.com/xxx-yyyy-zzz") == .noEvent)
            answer(1810)
            #expect(match(1810) == bench.act.first.map { .event($0) })
        }
    }

    @Test("round 5: a done meeting that runs past its end or is joined early still counts until its call is over")
    func doneMeetingOutlivesItsEnd() {
        var bench = Bench("google")
        let link = "https://\(Self.room)"
        bench.answer("google", at: -7200, bench.event("g", at: 0, on: "google", link: link))
        bench.keys.hide(bench.list[0])
        func match(_ seconds: TimeInterval, _ url: String? = Self.room) -> Policy.DetectedCallMatch {
            bench.decide(at: seconds)
            return Policy.detectedCallMatch(call(url), vouched: bench.act, keys: bench.keys, now: bench.at(seconds))
        }
        #expect(match(-7000) == .noEvent)
        #expect(match(-1200) == .doneMeeting && match(-1200, nil) == .doneMeeting)
        bench.decide(at: 60)
        // The meeting has left the list and its calendar, and the call goes on.
        for minute in 1...60 {
            bench.keys.noteCall(call(Self.room), vouched: bench.act, at: bench.at(TimeInterval(minute * 60)))
            bench.answer("google", at: TimeInterval(minute * 60))
        }
        #expect(bench.list.isEmpty)
        #expect(match(3600) == .doneMeeting && match(3600, nil) == .doneMeeting)
        // Dropping out for a moment is not the end, and five minutes without a call are.
        #expect(match(3890) == .doneMeeting && match(3901) == .noEvent)
    }

    @Test("round 6: a desktop call in the second of two meetings on one service is not the first one's")
    func backToBackDesktopCalls() {
        for isHidden in [true, false] {
            var bench = Bench("google")
            func match(_ seconds: TimeInterval) -> Policy.DetectedCallMatch {
                bench.answer("google", at: seconds, bench.event("first", "First", at: 0, on: "google", link: "https://zoom.us/j/111"),
                             bench.event("second", "Second", at: 1800, on: "google", link: "https://zoom.us/j/222"))
                bench.keys.noteCall(call(nil, .zoom), vouched: bench.act, at: bench.at(seconds))
                return Policy.detectedCallMatch(call(nil, .zoom), vouched: bench.act, keys: bench.keys, now: bench.at(seconds))
            }
            #expect(match(10) == .noEvent)
            if isHidden { bench.keys.hide(bench.list[0]) } else { bench.keys.insert(bench.list[0], in: \.recorded) }
            for minute in 1..<30 { #expect(match(TimeInterval(minute * 60)) == .doneMeeting) }
            // The call is seen every minute, which must not carry the first meeting into the second.
            for minute in 30...45 { #expect(match(TimeInterval(minute * 60)) == .noEvent) }
            #expect(!bench.keys.done.contains { !$0.isOver(at: bench.at(2700)) })
            // Once the second one has its recording, its own call asks as well.
            bench.keys.insert(bench.event("second", "Second", at: 1800, on: "google"), in: \.recorded)
            #expect(match(2760) == .doneMeeting)
        }
    }

    @Test("round 7: a recording of a call without a link counts for one meeting, the running one first")
    func recordingCountsForOneMeeting() {
        func bench(at seconds: TimeInterval, only second: Bool = false) -> Bench {
            var bench = Bench("google")
            let first = bench.event("first", "First", at: 0, on: "google", link: "https://zoom.us/j/111")
            let next = bench.event("second", "Second", at: 1800, on: "google", link: "https://zoom.us/j/222")
            if second { bench.answer("google", at: seconds, next) } else { bench.answer("google", at: seconds, first, next) }
            return bench
        }
        func recorded(_ bench: Bench, _ seconds: TimeInterval, _ platform: MeetingCandidate.Platform = .zoom) -> String? {
            Policy.recordedMeeting(of: call(nil, platform), vouched: bench.act, keys: bench.keys, now: bench.at(seconds))?.id
        }
        // Four minutes before the second one the call is the first one's, and the second still records.
        var both = bench(at: 1560)
        #expect(recorded(both, 1560) == "first" && recorded(both, 1560, .unknown) == "first" && recorded(both, 1560, .teams) == nil)
        both.keys.insert(both.list[0], in: \.recorded)
        both.answer("google", at: 1860, both.event("first", "First", at: 0, on: "google", link: "https://zoom.us/j/111"),
                    both.event("second", "Second", at: 1800, on: "google", link: "https://zoom.us/j/222"))
        #expect(both.act.map(\.id) == ["second"] && !both.keys.contains(both.act[0], in: \.recorded))
        #expect(Policy.detectedCallMatch(call(nil, .zoom), vouched: both.act, keys: both.keys, now: both.at(1860)) == .noEvent)
        #expect(recorded(both, 1860) == "second")
        // A second recording of the first one's call, or a click on a hidden one's, says nothing of the next.
        for isHidden in [true, false] {
            var done = bench(at: 1560)
            if isHidden { done.keys.hide(done.list[0]) } else { done.keys.insert(done.list[0], in: \.recorded) }
            done.decide(at: 1560)
            #expect(recorded(done, 1560) == nil)
        }
        // With none running, the call is that of someone who joined the next one early.
        #expect(recorded(bench(at: 1560, only: true), 1560) == "second" && recorded(bench(at: 1400, only: true), 1400) == nil)
    }

    @Test("round 8: a recording of a call in a meeting's own room counts for that meeting and for no other")
    func recordingInARoomCountsForThatMeeting() {
        var bench = Bench("google")
        let (first, second) = ("https://teams.microsoft.com/l/meetup-join/one", "https://teams.microsoft.com/l/meetup-join/two")
        bench.answer("google", at: 60, bench.event("first", "First", at: 0, on: "google", link: first),
                     bench.event("second", "Second", at: 0, on: "google", link: second),
                     bench.event("later", "Later", at: 1800, on: "google", link: "https://zoom.us/j/333"))
        func recorded(_ url: String, _ platform: MeetingCandidate.Platform = .teams) -> String? {
            Policy.recordedMeeting(of: call(url, platform), vouched: bench.act, keys: bench.keys, now: bench.at(60))?.id
        }
        #expect(recorded(first) == "first" && recorded(second) == "second")
        // Teams links do not name their room, so without its own link the hidden one's call looked like the other's.
        bench.keys.hide(bench.list.first { $0.id == "first" }!)
        bench.decide(at: 60)
        #expect(recorded(first) == nil && recorded(second) == "second")
        // Too early for its own meeting, which says nothing of another one.
        #expect(recorded("https://zoom.us/j/333", .zoom) == nil)
    }

    /// A recording by hand from one moment to another, of a call that was seen at its start or not.
    private func byHand(_ bench: Bench, from start: TimeInterval, to end: TimeInterval, seen: MeetingCandidate? = nil,
                        meeting: UnifiedCalendarEvent? = nil) -> RecordedCall {
        var recording = RecordedCall(startedAt: bench.at(start), call: seen, isDetected: false, meeting: meeting,
                                     vouched: bench.act, keys: bench.keys)
        _ = recording.count(room: seen?.url, vouched: bench.act, at: bench.at(start))
        recording.end(at: bench.at(end))
        return recording
    }

    @Test("round 9: a call first seen after a recording counts for the first meeting that ran during it, also when it has ended")
    func callAfterARecordingCountsForTheFirstMeeting() {
        let (one, two) = ("https://teams.microsoft.com/l/meetup-join/one", "https://teams.microsoft.com/l/meetup-join/two")
        func counted(_ after: MeetingCandidate, from start: TimeInterval, to end: TimeInterval = 1860, hides: Bool = false,
                     links: (String, String) = ("https://zoom.us/j/111", "https://zoom.us/j/222")) -> String? {
            var bench = Bench("google")
            let first = bench.event("first", "First", at: 0, on: "google", link: links.0)
            let next = bench.event("second", "Second", at: 1800, on: "google", link: links.1)
            bench.answer("google", at: start, first, next)
            if hides { bench.keys.hide(bench.list[0]); bench.decide(at: start) }
            var recording = byHand(bench, from: start, to: end)
            // The first one has ended by now, so the calendars vouch for the second one alone.
            bench.answer("google", at: end, first, next)
            return recording.count(callAfterwards: after, vouched: bench.act)?.id
        }
        // Recorded from the first one on, from before it, and from shortly before it.
        for start in [60, -900, -120] as [TimeInterval] {
            #expect(counted(call(nil, .zoom), from: start) == "first", "from \(start)")
            #expect(counted(call(one, .teams), from: start, links: (one, two)) == "first", "Teams from \(start)")
        }
        // The person has moved on to the second one, whose own link says so.
        #expect(counted(call(two, .teams), from: 60, links: (one, two)) == "second")
        #expect(counted(call(nil, .zoom), from: 1810) == "second" && counted(call(nil, .teams), from: 60) == nil)
        // The call of a hidden meeting says nothing of the next one, and a meeting after the stop is not recorded.
        #expect(counted(call(nil, .zoom), from: 60, hides: true) == nil)
        #expect(counted(call(two, .teams), from: 60, hides: true, links: (one, two)) == "second")
        #expect(counted(call(nil, .zoom), from: -240, to: -60) == nil)
    }

    @Test("round 9: a call after a recording by hand asks, also when its meeting is over or the next one has begun")
    func callAfterARecordingAsks() {
        for hasNext in [false, true] {
            var bench = Bench("google")
            let first = bench.event("first", "First", at: 0, on: "google", link: "https://zoom.us/j/111")
            let next = bench.event("second", "Second", at: 2400, on: "google", link: "https://zoom.us/j/222")
            bench.answer("google", at: 60, first)
            let recording = byHand(bench, from: 60, to: 2460, seen: call(nil, .zoom, app: "us.zoom.xos"), meeting: first)
            bench.keys.insert(first, in: \.recorded)
            // Eleven minutes past the end the recording still runs, and each look at the calendar keeps its meeting on.
            for second in stride(from: 120, through: 2460, by: 60) as StrideThrough<TimeInterval> {
                bench.keys.keepOn(first, at: bench.at(second))
                if hasNext { bench.answer("google", at: second, first, next) } else { bench.answer("google", at: second, first) }
            }
            #expect(recording.asks(about: call(nil, .zoom, session: "later", app: "us.zoom.xos"), at: bench.at(2478)))
            #expect(!recording.asks(about: call(nil, .teams, session: "other", app: "com.microsoft.teams2"), at: bench.at(2478)))
            // The call goes on, and a later session of it is still the first one's unless the next one has begun.
            for second in stride(from: 2470, through: 4000, by: 60) as StrideThrough<TimeInterval> {
                if hasNext { bench.answer("google", at: second, next) } else { bench.answer("google", at: second) }
                bench.keys.noteCall(call(nil, .zoom), vouched: bench.act, at: bench.at(second))
                let match = Policy.detectedCallMatch(call(nil, .zoom), vouched: bench.act, keys: bench.keys, now: bench.at(second))
                #expect(match == (hasNext ? .noEvent : .doneMeeting), "\(second)")
            }
        }
    }

    @Test("round 9: the time in which a call asks starts when detection looks again")
    func callAsksOnceDetectionLooksAgain() {
        let bench = Bench()
        let late = call(nil, .zoom)
        // After a stop: 15 seconds of rest and 15 to find the call.
        var stopped = byHand(bench, from: 0, to: 100)
        stopped.detectionRests(until: bench.at(115), at: bench.at(100))
        #expect(stopped.asks(about: late, at: bench.at(130)) && !stopped.asks(about: late, at: bench.at(131)))
        // A dictation much later does not open it again.
        stopped.detectionRests(until: .distantFuture, at: bench.at(500))
        #expect(!stopped.asks(about: late, at: bench.at(501)))
        // A discard says that detection rests for two minutes, and the capture ends after it.
        var discarded = RecordedCall(startedAt: bench.at(0), call: nil, isDetected: false, meeting: nil, vouched: [], keys: bench.keys)
        _ = discarded.count(room: nil, vouched: [], at: bench.at(0))
        discarded.detectionRests(until: bench.at(220), at: bench.at(100))
        discarded.end(at: bench.at(101))
        discarded.detectionRests(until: bench.at(220), at: bench.at(101))
        #expect(discarded.asks(about: late, at: bench.at(235)) && !discarded.asks(about: late, at: bench.at(236)))
        // A dictation right after the stop, and the rest that follows it.
        var dictated = byHand(bench, from: 0, to: 100)
        dictated.detectionRests(until: .distantFuture, at: bench.at(105))
        #expect(dictated.asks(about: late, at: bench.at(400)))
        dictated.detectionRests(until: bench.at(415), at: bench.at(400))
        #expect(dictated.asks(about: late, at: bench.at(430)) && !dictated.asks(about: late, at: bench.at(431)))
        // Detection followed this one, so it knows the call itself.
        var followed = byHand(bench, from: 0, to: 100)
        followed.source = MeetingAutoStopSource(candidate: late)
        #expect(!followed.asks(about: late, at: bench.at(110)))
    }

    @Test("round 10: a recording started for a link counts as followed only once detection has seen its call")
    func linkedRecordingIsFollowedOnceItsCallIsSeen() {
        var bench = Bench("google")
        let link = URL(string: "https://zoom.us/j/111")!
        let meeting = bench.event("first", "First", at: 0, on: "google", link: link.absoluteString)
        bench.answer("google", at: 0, meeting)
        let desktop = call(nil, .zoom, session: "desktop", app: "us.zoom.xos")
        let browser = call("zoom.us/j/111", .zoom, session: "browser", app: "com.google.Chrome")
        // Another call was on when the person joined this one.
        let before = call(Self.room, .googleMeet, session: "before", app: "com.google.Chrome")
        for (seen, isFollowed) in [(desktop, false), (browser, true)] {
            var tracker = MeetingAutoStopTracker()
            tracker.arm(source: MeetingAutoStopSource(meetingURL: link, requiresExactRoomMatch: true))
            var recording = RecordedCall(startedAt: bench.at(0), call: before, isDetected: false, meeting: meeting,
                                         vouched: bench.act, keys: bench.keys)
            recording.source = tracker.source
            _ = recording.count(room: tracker.source?.normalizedURL, vouched: bench.act, at: bench.at(0))
            #expect(recording.meetingByHand?.id == "first")
            _ = tracker.observe(candidate: seen, now: bench.at(60), gracePeriod: 10)
            recording.source = tracker.source
            #expect(recording.isFollowed == isFollowed && (recording.meetingByHand == nil) == isFollowed)
            recording.end(at: bench.at(2400))
            #expect(recording.asks(about: desktop, at: bench.at(2418)) == !isFollowed)
            // A call elsewhere is not the recorded one, and neither is the one from before.
            for other in [before, call("zoom.us/j/999", .zoom), call(nil, .teams)] {
                #expect(!recording.asks(about: other, at: bench.at(2418)))
            }
        }
    }

    @Test("round 9: a call joined long before its meeting counts for it from its start on, and one recording for one meeting")
    func earlyCallCountsFromTheStartOfItsMeeting() {
        var bench = Bench("google")
        let link = "https://meet.google.com/abc-defg-hij"
        let first = bench.event("first", "First", at: 480, on: "google", link: link)
        let next = bench.event("second", "Second", at: 2280, on: "google", link: link)
        bench.answer("google", at: 0, first, next)
        let early = call(link, .googleMeet), room = MeetingAutoStopSource(meetingURL: URL(string: link)!)?.normalizedURL
        #expect(Policy.recordedMeeting(of: early, vouched: bench.act, keys: bench.keys, now: bench.at(0)) == nil)
        var recording = RecordedCall(startedAt: bench.at(0), call: early, isDetected: true, meeting: nil, vouched: bench.act, keys: bench.keys)
        var other = recording
        let before = recording.count(room: room, vouched: bench.act, at: bench.at(479))
        let start = recording.count(room: room, vouched: bench.act, at: bench.at(480))
        let again = recording.count(room: room, vouched: bench.act, at: bench.at(2280))
        #expect(before == nil && start?.id == "first" && again == nil)
        let elsewhere = other.count(room: "meet.google.com/xyz-defg-hij", vouched: bench.act, at: bench.at(480))
        #expect(elsewhere == nil)
    }

    @Test("round 6: a hidden meeting later on the same service does not hold back the one that is running")
    func laterDoneMeetingOnTheService() {
        var bench = Bench("google")
        bench.answer("google", at: 0, bench.event("now", "Now", at: 0, on: "google", link: "https://zoom.us/j/111"),
                     bench.event("later", "Later", at: 2400, on: "google", link: "https://zoom.us/j/222"))
        bench.keys.hide(bench.list[1])
        bench.decide(at: 10)
        func match(_ url: String?) -> Policy.DetectedCallMatch {
            Policy.detectedCallMatch(call(url, .zoom), vouched: bench.act, keys: bench.keys, now: bench.at(10))
        }
        #expect(match(nil) == .noEvent && match("zoom.us/j/222") == .doneMeeting)
    }

    @Test("round 6: a hidden entry without a link, such as a focus block, holds back no call on a known service")
    func focusBlockHoldsNothingBack() {
        for isHidden in [true, false] {
            var bench = Bench("google")
            bench.answer("google", at: 0, bench.event("block", "Focus", at: 0, on: "google"))
            if isHidden { bench.keys.hide(bench.list[0]) } else { bench.keys.insert(bench.list[0], in: \.recorded) }
            bench.decide(at: 10)
            func match(_ url: String?, _ platform: MeetingCandidate.Platform) -> Policy.DetectedCallMatch {
                Policy.detectedCallMatch(call(url, platform), vouched: bench.act, keys: bench.keys, now: bench.at(10))
            }
            #expect(bench.keys.done.count == 1)
            #expect(match(Self.room, .googleMeet) == .noEvent && match(nil, .zoom) == .noEvent && match(nil, .teams) == .noEvent)
            // Nothing at all is known of this call, so it may be the entry's own.
            #expect(match(nil, .unknown) == .doneMeeting)
        }
    }

    @Test("round 6: a hidden meeting with a link of its own on each calendar knows its call by either")
    func eitherLinkIsItsCall() {
        var bench = Bench("google", "outlook")
        bench.answer("google", at: 0, bench.event("g", at: 0, on: "google", link: "https://\(Self.room)"))
        bench.answer("outlook", at: 1, bench.event("o", at: 0, on: "outlook", link: "https://zoom.us/j/111"))
        bench.keys.hide(bench.list[0])
        func match(_ url: String) -> Policy.DetectedCallMatch {
            Policy.detectedCallMatch(call(url), vouched: bench.act, keys: bench.keys, now: bench.at(10))
        }
        bench.decide(at: 10)
        #expect(match(Self.room) == .doneMeeting && match("zoom.us/j/111") == .doneMeeting && match("zoom.us/j/222") == .noEvent)
        // An account that is switched off during the call takes its link along, and the call goes on.
        bench.answers.keep(["outlook"])
        bench.decide(at: 11)
        #expect(match(Self.room) == .doneMeeting && match("zoom.us/j/111") == .doneMeeting)
    }

    @Test("a meeting shown again in the settings may be recorded, and a recorded one stays done")
    func shownAgain() {
        var bench = Bench("google")
        bench.answer("google", at: 0, bench.event("h", "Hidden", at: 0, on: "google"), bench.event("r", "Recorded", at: 0, on: "google"))
        bench.keys.hide(bench.event("h", "Hidden", at: 0))
        bench.keys.insert(bench.event("r", "Recorded", at: 0), in: \.recorded)
        bench.decide(at: 1)
        #expect(bench.keys.done.count == 2)
        bench.keys.hidden = []
        bench.keys.forgetHidden()
        bench.decide(at: 2)
        #expect(bench.keys.done.map(\.copyKeys) == [["r"]] && bench.act.count == 2)
    }

    @Test("round 11: a second recording by hand keeps its meeting on past the end, also a hidden one")
    func secondRecordingKeepsItsMeetingOn() {
        let desktop = call(nil, .zoom, app: "us.zoom.xos")
        for isHidden in [false, true] {
            // The call was seen when the second recording began, or only after it.
            for seen in [desktop, nil] {
                var bench = Bench("google")
                let meeting = bench.event("g", at: 0, on: "google", link: "https://zoom.us/j/111")
                bench.answer("google", at: 1200, meeting)
                if isHidden { bench.keys.hide(meeting) } else { bench.keys.insert(meeting, in: \.recorded) }
                bench.answer("google", at: 1230, meeting)
                #expect(Policy.recordedMeeting(of: desktop, vouched: bench.act, keys: bench.keys, now: bench.at(1260)) == nil)
                var recording = byHand(bench, from: 1260, to: 2400, seen: seen)
                #expect(recording.meetingByHand == nil && (recording.doneMeetingByHand == nil) == (seen == nil))
                // It runs ten minutes past the end of the meeting, which has left its calendar by then.
                for second in stride(from: 1260, through: 2400, by: 60) as StrideThrough<TimeInterval> {
                    if let done = recording.doneMeetingByHand { bench.keys.keepOn(done, at: bench.at(second)) }
                    if second < 1800 { bench.answer("google", at: second, meeting) } else { bench.answer("google", at: second) }
                }
                #expect(recording.asks(about: desktop, at: bench.at(2418)))
                let marked = recording.count(callAfterwards: desktop, vouched: bench.act)
                #expect(marked == nil && recording.doneMeetingByHand != nil)
                if let done = recording.doneMeetingByHand { bench.keys.keepOn(done, at: bench.at(2418)) }
                // The microphone is gone for a while, and the call comes back as a new session.
                for second in [2418, 2460, 2700] as [TimeInterval] {
                    bench.answer("google", at: second)
                    let match = Policy.detectedCallMatch(call(nil, .zoom, session: "\(second)"), vouched: bench.act, keys: bench.keys, now: bench.at(second))
                    #expect(match == .doneMeeting, "hidden \(isHidden), seen \(seen != nil), \(second)")
                }
                #expect(Policy.detectedCallMatch(call(nil, .teams), vouched: bench.act, keys: bench.keys, now: bench.at(2460)) == .noEvent)
            }
        }
        // A call on another service is not that meeting's, and a start that never captured says nothing.
        var bench = Bench("google")
        let meeting = bench.event("g", at: 0, on: "google", link: "https://zoom.us/j/111")
        bench.answer("google", at: 60, meeting)
        bench.keys.insert(meeting, in: \.recorded)
        bench.decide(at: 60)
        #expect(byHand(bench, from: 60, to: 120, seen: call(nil, .teams)).doneMeetingByHand == nil)
        let cancelled = RecordedCall(startedAt: bench.at(60), call: desktop, isDetected: false, meeting: nil, vouched: bench.act, keys: bench.keys)
        #expect(cancelled.doneMeetingByHand == nil)
    }

    @Test("round 11: a meeting has the people of every copy, whichever one is listed")
    func peopleOfEveryCopy() throws {
        func person(_ name: String) throws -> CalendarAttendee {
            try #require(CalendarAttendee(identifier: "\(name)@example.test", displayName: name, emailAddress: "\(name)@example.test"))
        }
        let (alice, bob, carol) = (try person("alice"), try person("bob"), try person("carol"))
        for own in [[], [alice, carol]] {
            var bench = Bench("google")
            var account = bench.event("g", at: 600, on: "google"), mac = bench.event("m", at: 600)
            account.attendees = own
            mac.attendees = [alice, bob]
            bench.answer("google", at: 0, account)
            #expect(bench.list.map(\.attendees) == [own])
            bench.answer(CalendarAnswers.macID, at: 5, mac)
            let everyone = [alice, bob] + own.filter { $0 == carol }
            #expect(bench.list.map(\.id) == ["g"] && bench.list[0].attendees == everyone && bench.act == bench.list)
            // The account moves it, and the Mac has yet to hear of that.
            var moved = bench.event("g", at: 4200, on: "google")
            moved.attendees = own
            bench.answer("google", at: 60, moved)
            #expect(bench.list.map(\.startDate) == [bench.at(4200)] && bench.list[0].attendees == everyone)
        }
        // The Mac's copy is listed, as after each start. It may have no guests, and each account adds its own.
        for onTheMac in [[], [alice]] {
            var bench = Bench("google", "outlook")
            var mac = bench.event("m", at: 600), google = bench.event("g", at: 600, on: "google"), outlook = bench.event("o", at: 600, on: "outlook")
            mac.attendees = onTheMac
            google.attendees = [alice, bob]
            outlook.attendees = [bob, carol]
            bench.answer(CalendarAnswers.macID, at: 0, mac)
            bench.answer("google", at: 1, google)
            bench.answer("outlook", at: 2, outlook)
            #expect(bench.list.map(\.id) == ["m"] && bench.list[0].attendees == [alice, bob, carol] && bench.act == bench.list)
            // Once the meeting is over, what the calendars said last still tells who was invited.
            bench.decide(at: 2500)
            let names = bench.keys.names(of: "m")
            #expect(bench.list.isEmpty && names.isSuperset(of: ["m", "g", "o"]))
            #expect(CalendarAnswers.people(of: bench.answers.copies.filter { names.contains($0.key) }) == [alice, bob, carol])
        }
    }

    @Test("round 12: only an event that is on or about to start says until when its call may last")
    func callEndOfAnEvent() {
        let bench = Bench()
        let event = bench.event("m", at: 600)
        #expect(CalendarMeetings.callEnd(of: event, at: bench.at(900), lead: 300) == bench.at(2400))
        #expect(CalendarMeetings.callEnd(of: event, at: bench.at(300), lead: 300) == bench.at(2400))
        #expect(CalendarMeetings.callEnd(of: event, at: bench.at(299), lead: 300) == nil)
        let allDay = UnifiedCalendarEvent(id: "d", title: "Offsite", startDate: bench.at(0), endDate: bench.at(86_400), isAllDay: true, source: .eventKit)
        #expect(CalendarMeetings.callEnd(of: allDay, at: bench.at(900), lead: 300) == nil)
    }

    @Test("round 12: a stored meeting stays that of its event when another calendar's copy is listed, and never of the next in its series")
    func storedMeetingFollowsItsEvent() {
        for isSeries in [false, true] {
            var bench = Bench("google")
            func mac(_ week: Int, _ title: String, at seconds: TimeInterval) -> UnifiedCalendarEvent {
                var event = bench.event(isSeries ? "series" : "m\(week)", title, at: seconds)
                guard isSeries else { return event }
                event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                                       seriesID: "s", originalStartTime: bench.at(TimeInterval(week) * 3600))
                return event
            }
            func stored(_ event: UnifiedCalendarEvent, hasOccurrence: Bool = true) -> MeetingRecord {
                MeetingRecord(id: 1, title: event.title, startTime: ISO8601DateFormatter().string(from: event.startDate), durationSeconds: 0,
                              rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil,
                              calendarEventID: event.resolvedCalendarOccurrence.eventID,
                              calendarOccurrence: hasOccurrence ? event.resolvedCalendarOccurrence : nil)
            }
            func isListed(_ meeting: MeetingRecord) -> [Bool] {
                let decision = CalendarMeetings.decide(bench.answers, at: bench.at(120), keys: bench.keys, shownIDs: Set(bench.list.map(\.id)),
                                                       accountsUntil: bench.at(86_400), disabledCalendarIDs: [])
                return decision.list.map { CalendarMeetings.isStored(meeting, for: $0, knownAs: decision.names(of: $0),
                                                                        among: decision.allNames, at: bench.at(120)) }
            }
            let first = mac(1, "One", at: 3600), second = mac(2, "Two", at: 7200)
            bench.answer(CalendarAnswers.macID, at: 0, first, second)
            // An older or synced meeting has no occurrence.
            for hasOccurrence in [true, false] {
                #expect(isListed(stored(first, hasOccurrence: hasOccurrence)) == [true, false])
                #expect(isListed(stored(second, hasOccurrence: hasOccurrence)) == [false, true])
            }
            bench.answer("google", at: 1, bench.event("g1", "One", at: 3600, on: "google"), bench.event("g2", "Two", at: 7200, on: "google"))
            // The account moves and renames the first one, and the Mac follows later.
            bench.answer("google", at: 60, bench.event("g1", "One again", at: 5400, on: "google"), bench.event("g2", "Two", at: 7200, on: "google"))
            #expect(bench.list[0].id == "g1" && isListed(stored(first)) == [true, false] && isListed(stored(second)) == [false, true])
            bench.answer(CalendarAnswers.macID, at: 90, mac(1, "One again", at: 5400), mac(2, "Two", at: 7200))
            #expect(isListed(stored(first)) == [true, false] && isListed(stored(second)) == [false, true])
            // A page of the account's copy is that of the Mac's copy as well.
            let account = stored(bench.event("g1", "One again", at: 5400, on: "google"))
            bench.answers.keep([])
            bench.decide(at: 100)
            #expect(bench.list.map(\.source) == [.eventKit, .eventKit] && isListed(account) == [true, false])
        }
    }

    @Test("round 11: a capture mode chosen for a meeting follows a move that an account reports first")
    func captureModeFollowsTheMeeting() {
        for isSeries in [false, true] {
            var bench = Bench("google")
            var choices = MeetingCaptureModeChoices()
            // Every meeting of a series on the Mac has the same ID.
            func mac(_ week: Int, _ title: String, at seconds: TimeInterval) -> UnifiedCalendarEvent {
                var event = bench.event(isSeries ? "series" : "m\(week)", title, at: seconds)
                guard isSeries else { return event }
                event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                                       seriesID: "s", originalStartTime: bench.at(TimeInterval(week) * 3600))
                return event
            }
            func account(_ id: String, _ title: String, at seconds: TimeInterval) -> UnifiedCalendarEvent {
                bench.event(id, title, at: seconds, on: "google")
            }
            func listed() -> [String?] {
                let decision = CalendarMeetings.decide(bench.answers, at: bench.at(120), keys: bench.keys, shownIDs: Set(bench.list.map(\.id)),
                                                       accountsUntil: bench.at(86_400), disabledCalendarIDs: [])
                choices.follow(decision.entries)
                return decision.list.map { choices.mode(forEventID: CalendarAnswers.key($0))?.rawValue }
            }
            bench.answer(CalendarAnswers.macID, at: 0, mac(1, "One", at: 3600), mac(2, "Two", at: 7200))
            bench.answer("google", at: 1, account("g1", "One", at: 3600), account("g2", "Two", at: 7200))
            choices.set(.inPerson, forEventID: CalendarAnswers.key(bench.list[0]))
            #expect(listed() == ["in_person", nil])
            // The account moves and renames the first one, and the Mac still has the old time.
            bench.answer("google", at: 60, account("g1", "One again", at: 5400), account("g2", "Two", at: 7200))
            #expect(bench.list[0].id == "g1" && listed() == ["in_person", nil])
            // The Mac follows. The list keeps the account's copy, unless the other week has the Mac's shared ID.
            bench.answer(CalendarAnswers.macID, at: 90, mac(1, "One again", at: 5400), mac(2, "Two", at: 7200))
            #expect(bench.list[0].id == (isSeries ? "series" : "g1") && listed() == ["in_person", nil])
            // The account goes, and the Mac's copy is what is left.
            bench.answers.keep([])
            bench.decide(at: 100)
            #expect(bench.list.count == 2 && listed() == ["in_person", nil])
            #expect(choices.modes.count == 1)
        }
    }

    /// The choice stood under the copy that was shown, and the account's copy took the place in the list.
    @Test("the models chosen for a meeting follow a move that an account reports first, and live until its new end")
    func modelChoiceFollowsTheMeeting() throws {
        var bench = Bench("google")
        var choices = MeetingModelChoices()
        func follow() {
            let decision = CalendarMeetings.decide(bench.answers, at: bench.at(120), keys: bench.keys, shownIDs: Set(bench.list.map(\.id)),
                                                   accountsUntil: bench.at(86_400), disabledCalendarIDs: [])
            choices.follow(decision.list, known: decision.entries)
        }
        func liveIDs() -> [String?] { bench.list.map { choices.choice(for: .event($0))?.liveID } }
        bench.answer(CalendarAnswers.macID, at: 0, bench.event("m1", "One", at: 3600), bench.event("m2", "Two", at: 7200))
        bench.answer("google", at: 1, bench.event("g1", "One", at: 3600, on: "google"), bench.event("g2", "Two", at: 7200, on: "google"))
        choices.set(.init(liveID: "off"), for: .event(bench.list[0]))
        choices.set(.init(liveID: "off"), for: .nextMeeting)
        follow()
        #expect(liveIDs() == ["off", nil])
        let moved = bench.event("g1", "One again", at: 5400, on: "google")
        bench.answer("google", at: 60, moved, bench.event("g2", "Two", at: 7200, on: "google"))
        follow()
        #expect(bench.list[0].id == "g1" && liveIDs() == ["off", nil])
        #expect(choices.entries[CalendarAnswers.key(moved)]?.expiresAt == moved.endDate.addingTimeInterval(MeetingModelChoices.retention))
        #expect(choices.choice(for: .nextMeeting)?.liveID == "off" && choices.entries.count == 2)

        // An earlier version kept it under the identity of the shown copy.
        var stored = MeetingModelChoices()
        let two = bench.list[1]
        stored.set(.init(liveID: "off"), for: .event(key: two.resolvedCalendarOccurrence.identityKey, end: two.endDate))
        stored.follow(bench.list, known: [:])
        #expect(stored.choice(for: .event(two))?.liveID == "off" && stored.entries.count == 1)
    }

    @Test("round 13: a series on the Mac that moves as a whole keeps its stored meetings and chosen capture modes")
    func movedSeriesKeepsItsMeetings() throws {
        var bench = Bench()
        var choices = MeetingCaptureModeChoices()
        // Moving the series changes the original start of each of its meetings.
        func meeting(at seconds: TimeInterval) -> UnifiedCalendarEvent {
            var event = bench.event("series", at: seconds)
            event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                                   seriesID: "s", originalStartTime: bench.at(seconds))
            return event
        }
        func page(_ event: UnifiedCalendarEvent) -> MeetingRecord {
            MeetingRecord(id: 1, title: event.title, startTime: ISO8601DateFormatter().string(from: event.startDate), durationSeconds: 1800,
                          rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil, calendarEventID: "series",
                          calendarOccurrence: event.resolvedCalendarOccurrence)
        }
        func listed(_ stored: UnifiedCalendarEvent) -> [Bool] {
            let decision = CalendarMeetings.decide(bench.answers, at: bench.at(120), keys: bench.keys, shownIDs: Set(bench.list.map(\.id)),
                                                   accountsUntil: bench.at(86_400), disabledCalendarIDs: [])
            choices.follow(decision.entries)
            return decision.list.map {
                CalendarMeetings.isStored(page(stored), for: $0, knownAs: decision.names(of: $0), among: decision.allNames, at: bench.at(120))
            }
        }
        let first = meeting(at: 3600), second = meeting(at: 10_800)
        bench.answer(CalendarAnswers.macID, at: 0, first, second)
        choices.set(.inPerson, forEventID: CalendarAnswers.key(first))
        bench.answer(CalendarAnswers.macID, at: 60, meeting(at: 5400), meeting(at: 12_600))
        #expect(listed(first) == [true, false] && listed(second) == [false, true])
        #expect(choices.modes == [CalendarAnswers.key(meeting(at: 5400)): .inPerson])
        // It moves on, and the first of its times still counts.
        bench.answer(CalendarAnswers.macID, at: 90, meeting(at: 5700), meeting(at: 12_900))
        #expect(listed(first) == [true, false] && listed(second) == [false, true])
        #expect(choices.modes == [CalendarAnswers.key(meeting(at: 5700)): .inPerson])

        // A move by its own interval gives one meeting the key of another, which then is that one's alone.
        bench = Bench()
        bench.answer(CalendarAnswers.macID, at: 0, meeting(at: 3600), meeting(at: 7200))
        bench.answer(CalendarAnswers.macID, at: 60, meeting(at: 7200), meeting(at: 10_800))
        #expect(listed(meeting(at: 7200)) == [true, false])
        bench.answer(CalendarAnswers.macID, at: 90, meeting(at: 3600), meeting(at: 7200), meeting(at: 10_800))
        #expect(listed(meeting(at: 3600)) == [true, false, false] && listed(meeting(at: 7200)) == [false, true, false])

        // After a restart only the day tells, and only while the stored time is not over.
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = try #require(TimeZone(identifier: "UTC"))
        let moved = meeting(at: 5400), nextDay = meeting(at: 5400 + 86_400)
        func isStored(for event: UnifiedCalendarEvent, among others: [UnifiedCalendarEvent] = [], at seconds: TimeInterval = 120) -> Bool {
            CalendarMeetings.isStored(page(first), for: event, knownAs: [], among: Set(([moved, nextDay] + others).map(CalendarAnswers.key)),
                                      at: bench.at(seconds), calendar: utc)
        }
        #expect(isStored(for: moved) && !isStored(for: nextDay))
        #expect(!isStored(for: moved, among: [first]) && !isStored(for: moved, at: 5400))
        var other = moved
        other.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                               seriesID: "another", originalStartTime: moved.startDate)
        #expect(!isStored(for: other))
    }

    /// One meeting of a daily series on the Mac, by its day and hour in the calendar of this Mac.
    private func daily(_ day: Int, _ hour: Int) throws -> UnifiedCalendarEvent {
        let calendar = Calendar.current
        let first = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_797_600_000))
        let date = try #require(calendar.date(byAdding: .day, value: day, to: first))
        let start = try #require(calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date))
        var event = UnifiedCalendarEvent(id: "series", title: "Standup", startDate: start, endDate: start.addingTimeInterval(1800),
                                         isAllDay: false, source: .eventKit, calendarID: "mac")
        event.calendarOccurrence = CalendarOccurrenceReference(provider: .eventKit, calendarID: "mac", eventID: "series",
                                                               seriesID: "s", originalStartTime: start)
        return event
    }

    private func page(_ id: Int64, of event: UnifiedCalendarEvent) -> MeetingRecord {
        MeetingRecord(id: id, title: event.title, startTime: ISO8601DateFormatter().string(from: event.startDate), durationSeconds: 1800,
                      rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil, calendarEventID: "series",
                      calendarOccurrence: event.resolvedCalendarOccurrence)
    }

    @Test("round 14: a daily meeting that moves from morning to evening goes on from that of its own day")
    func movedSeriesStaysOnItsDays() throws {
        // By distance alone each evening goes on from the next morning. The first morning may be over.
        for hour in [8, 10] {
            var answers = CalendarAnswers()
            let end = try daily(3, 0).startDate
            for (hour, events) in [(7, try (0..<3).map { try daily($0, 9) }), (hour, try (0..<3).map { try daily($0, 22) })] {
                let question = answers.ask(CalendarAnswers.macID, at: try daily(0, hour).startDate, upTo: end)
                answers.settle(question, .init(events: events))
            }
            let former = answers.copies.map(\.formerKeys)
            let mornings = try (0..<3).map { Set([CalendarAnswers.key(try daily($0, 9))]) }
            #expect(former == (hour == 8 ? mornings : [Set<String>()] + mornings.dropFirst()))
        }
        // A series that moves to other days still goes on from the nearest.
        var answers = CalendarAnswers()
        for (hour, event) in [(7, try daily(0, 9)), (8, try daily(2, 9))] {
            let question = answers.ask(CalendarAnswers.macID, at: try daily(0, hour).startDate, upTo: try daily(3, 0).startDate)
            answers.settle(question, .init(events: [event]))
        }
        #expect(answers.copies.map(\.formerKeys) == [[CalendarAnswers.key(try daily(0, 9))]])
    }

    @Test("round 14: a stored meeting of a series that moved is stored under its new time, and one that is over is not")
    func storedMeetingTakesItsNewTime() throws {
        let end = try daily(3, 0).startDate
        /// Reads the Mac at each hour of the first day, and says where the stored meetings are then.
        func moved(_ reads: [(at: Int, events: [UnifiedCalendarEvent])], stored: [MeetingRecord]) throws -> [Int64: Date] {
            var answers = CalendarAnswers(), keys = CalendarMeetingKeys(), now = end
            for read in reads {
                now = try daily(0, read.at).startDate
                answers.settle(answers.ask(CalendarAnswers.macID, at: now, upTo: end), .init(events: read.events))
                keys = CalendarMeetings.decide(answers, at: now, keys: keys, shownIDs: [], accountsUntil: end, disabledCalendarIDs: []).keys
            }
            return CalendarMeetings.movedOccurrences(of: stored, in: answers, keys: keys, at: now).mapValues(\.originalStartTime)
        }
        let old = try daily(0, 9), new = try daily(0, 14), next = try daily(1, 9), nextNew = try daily(1, 14)
        let pages = [page(1, of: old), page(2, of: next)]
        // While the app runs, and after a restart. A page keeps its place while its own meeting is there.
        #expect(try moved([(7, [old, next]), (8, [new, nextNew])], stored: pages) == [1: new.startDate, 2: nextNew.startDate])
        #expect(try moved([(8, [new, nextNew])], stored: pages) == [1: new.startDate, 2: nextNew.startDate])
        #expect(try moved([(8, [old, new, next])], stored: pages).isEmpty)
        // The one at nine is over or was deleted, and the one at two is another meeting of that day.
        #expect(try moved([(8, [old, new]), (10, [new])], stored: [page(1, of: old)]).isEmpty)
        #expect(try moved([(7, [old, new]), (8, [new])], stored: [page(1, of: old)]).isEmpty)
        #expect(try moved([(10, [new])], stored: [page(1, of: old)]).isEmpty)
        // Another page has that place already, and a page past the end of what was read may still be right.
        #expect(try moved([(8, [new])], stored: [page(1, of: old), page(2, of: new)]).isEmpty)
        #expect(try moved([(8, [new])], stored: [page(1, of: try daily(4, 9))]).isEmpty)

        // Under its new time it is that meeting's also once the old time is over and nothing is remembered.
        #expect(CalendarMeetings.isStored(page(1, of: old), for: new, knownAs: [], among: [], at: try daily(0, 8).startDate))
        #expect(!CalendarMeetings.isStored(page(1, of: old), for: new, knownAs: [], among: [], at: try daily(0, 10).startDate))
        let followed = MeetingRecord(id: 1, title: "Standup", startTime: ISO8601DateFormatter().string(from: old.startDate), durationSeconds: 1800,
                                     rawTranscript: "", formattedNotes: "", wordCount: 0, folderID: nil, calendarEventID: "series",
                                     calendarOccurrence: new.resolvedCalendarOccurrence)
        #expect(CalendarMeetings.isStored(followed, for: new, knownAs: [], among: [], at: try daily(0, 10).startDate))
    }

    @Test("round 13: only an answer of every calendar about a meeting's time tells who is not invited")
    func everyCalendarHasAnswered() {
        var bench = Bench("google", "outlook")
        let event = bench.event("m", at: 600)
        bench.answer(CalendarAnswers.macID, at: 0, event)
        bench.answer("google", at: 1)
        #expect(!bench.answers.haveAllAnswered(about: event))
        bench.answers.fail(bench.ask("outlook", at: 2), "offline")
        #expect(!bench.answers.haveAllAnswered(about: event))
        // One of its calendars could not be read, and later another one, which it had read before.
        for (seconds, unread, isComplete) in [(3, "work", false), (4, "home", true), (5, "work", true)] as [(TimeInterval, String, Bool)] {
            let question = bench.ask("outlook", at: seconds)
            bench.answers.settle(question, .init(unreadCalendarIDs: [unread]))
            #expect(bench.answers.haveAllAnswered(about: event) == isComplete)
        }
        bench.answers.fail(bench.ask("google", at: 60), "offline")
        #expect(bench.answers.haveAllAnswered(about: event))
        #expect(!bench.answers.haveAllAnswered(about: bench.event("late", at: 90_000)))
        // An account that is added has yet to say something.
        bench.answers.keep(["google", "outlook", "new"])
        #expect(!bench.answers.haveAllAnswered(about: event))
    }

    // MARK: Random sequences

    @Test("random sequences never mix up namesakes that nothing but their entries tells apart")
    func randomNamesakes() {
        var failures: [String] = []
        var checked = 0
        for seed in UInt64(1)...800 {
            var world = NamesakeWorld(seed: seed)
            if let failure = world.run() { failures.append("seed \(seed): \(failure)\n" + world.log.joined(separator: "\n")) }
            checked += world.checked
        }
        #expect(failures.isEmpty, "\(failures.count) failed, first \(failures.first ?? "")")
        #expect(checked > 10_000)
    }

    @Test("the random sequences that once found a fault keep the rules")
    func pinnedSequences() {
        // Hidden meetings that came back, the link of an account switched off during its call, namesakes
        // nobody can tell apart, a call after a recorded meeting that moved, and the call of a meeting
        // that one calendar moved and another deleted.
        for seed in [745_067, 790_007, 724_284, 752_045, 2_009_137, 2_009_274, 359, 4_024_101, 5_033_626, 6_030_876,
                     10_068_385, 10_146_016, 30_055_491, 40_135_576, 40_164_207, 40_173_497] as [UInt64] {
            var world = CalendarWorld(seed: seed)
            let failure = world.run()
            #expect(failure == nil, "seed \(seed), \(failure?.rule ?? ""): \(failure?.detail ?? "")")
        }
    }

    @Test("thousands of random sequences keep the five calendar rules after every step")
    func randomSequences() {
        var failures: [String: Int] = [:]
        var examples: [String] = []
        var tally = CalendarWorld.Tally()
        for seed in UInt64(1)...1500 {
            var world = CalendarWorld(seed: seed)
            let failure = world.run()
            tally.add(world.tally)
            guard let failure else { continue }
            failures[failure.rule, default: 0] += 1
            if failures[failure.rule] == 1 { examples.append("seed \(seed), \(failure.rule): \(failure.detail)\n" + world.log.suffix(60).joined(separator: "\n")) }
        }
        #expect(failures.isEmpty, "\(failures.sorted { $0.key < $1.key })\n\(examples.joined(separator: "\n\n"))")
        // The checks mean little when the sequences never reach them.
        print("calendar sequences: \(tally)")
        #expect(tally.checked > tally.skipped * 5 && tally.acted > 10_000 && tally.kept > 1000 && tally.moved > 1000)
        #expect(tally.away > 100 && tally.namesakes > 5000 && tally.calls > 500 && tally.overruns > 100 && tally.started > 500)
    }
}

// MARK: - 2. RANDOM NAMESAKES

/// Two or three meetings with one title, one time and no link, in every one of two or three calendars.
/// Nobody can say which copies belong together, so this counts: a calendar's own entries stay as many
/// meetings, and one choice of the person never reaches two of them.
private struct NamesakeWorld {
    private var random: CalendarSeededGenerator
    private(set) var log: [String] = []
    private(set) var checked = 0
    private let zero = Date(timeIntervalSince1970: 1_797_600_000)
    private var now: Date
    private let sources: [String]
    /// The entries each calendar has, and those its last answer named.
    private var held: [Set<Int>]
    private var said: [Set<Int>]
    private var hides = 0
    private var marks = 0
    private var deleted = 0
    private var answers = CalendarAnswers()
    private var keys = CalendarMeetingKeys()
    private var list: [UnifiedCalendarEvent] = []

    init(seed: UInt64) {
        random = CalendarSeededGenerator(state: seed)
        now = zero
        sources = [CalendarAnswers.macID, "g1", "ms2"].prefix(Int.random(in: 2...3, using: &random)).map { $0 }
        held = Array(repeating: Set(0..<Int.random(in: 2...3, using: &random)), count: sources.count)
        said = Array(repeating: [], count: sources.count)
        answers.keep(Array(sources.dropFirst()))
    }

    private func event(_ number: Int, _ source: Int) -> UnifiedCalendarEvent {
        UnifiedCalendarEvent(id: "\(sources[source])-\(number)", title: "Series", startDate: zero.addingTimeInterval(7200),
                             endDate: zero.addingTimeInterval(9000), isAllDay: false,
                             source: source == 0 ? .eventKit : source == 1 ? .googleCalendar : .microsoftCalendar,
                             calendarID: sources[source], accountID: source == 0 ? nil : sources[source])
    }

    private mutating func answer(_ source: Int) {
        now += 1
        let question = answers.ask(sources[source], at: now, upTo: zero.addingTimeInterval(86_400))
        said[source] = held[source]
        answers.settle(question, .init(events: held[source].sorted().shuffled(using: &random).map { event($0, source) }))
        log.append("\(sources[source]) has \(held[source].sorted())")
    }

    mutating func run() -> String? {
        for source in sources.indices {
            answer(source)
            if let failure = check() { return failure }
        }
        for _ in 0..<Int.random(in: 10...30, using: &random) {
            let source = sources.indices.randomElement(using: &random)!
            switch Int.random(in: 0..<10, using: &random) {
            case 0..<5: answer(source)
            case 5:
                guard let shown = list.first(where: { !keys.hidden.contains($0.id) }), hides == 0 else { continue }
                log.append("hid \(shown.id)")
                keys.hide(shown)
                hides += 1
            case 6:
                guard let shown = list.randomElement(using: &random), marks == 0 else { continue }
                log.append("recorded \(shown.id)")
                keys.insert(shown, in: \.recorded)
                marks += 1
            case 7:
                guard source > 0, deleted == 0, let number = said[source].sorted().randomElement(using: &random) else { continue }
                now += 1
                log.append("deleted \(event(number, source).id) in the app")
                answers.apply(.deleted(event(number, source)), at: now)
                held[source].remove(number)
                said[source].remove(number)
                deleted += 1
            default:
                guard let number = held[source].sorted().randomElement(using: &random), held[source].count > 1 else { continue }
                log.append("\(sources[source]) lost \(number)")
                held[source].remove(number)
            }
            if let failure = check() { return failure }
        }
        return nil
    }

    private mutating func check() -> String? {
        let decision = CalendarMeetings.decide(answers, at: now, keys: keys, shownIDs: Set(list.map(\.id)),
                                               accountsUntil: zero.addingTimeInterval(86_400), disabledCalendarIDs: [])
        keys = decision.keys
        list = decision.list
        checked += 1
        for source in sources.indices {
            // Also an entry that is gone tells whether a choice once reached two of them.
            let ever = (0...2).map { event($0, source) }
            if ever.filter({ keys.hidden.contains($0.id) }).count > hides { return "hidden more than was asked on \(sources[source])" }
            if ever.filter({ keys.contains($0, in: \.recorded) }).count > marks { return "recorded more than was asked on \(sources[source])" }
            // The one deleted in the app may still stand on a calendar that has not heard of it.
            if decision.toActOn.count < said[source].count - hides - deleted { return "acts on \(decision.toActOn.map(\.id)), \(sources[source]) has \(said[source].count)" }
        }
        return nil
    }
}

// MARK: - 3. RANDOM CALENDARS

private struct CalendarSeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Invented meetings on two to four calendars that answer late, out of order or not at all. It keeps
/// its own record of who said what, and checks the decision against that and never against itself.
private struct CalendarWorld {
    struct Tally {
        var checked = 0, skipped = 0, acted = 0, kept = 0, moved = 0, away = 0, calls = 0, overruns = 0, started = 0
        var namesakes = 0
        mutating func add(_ other: Tally) {
            checked += other.checked; skipped += other.skipped; acted += other.acted
            kept += other.kept; moved += other.moved; away += other.away
            calls += other.calls; overruns += other.overruns; started += other.started
            namesakes += other.namesakes
        }
    }

    struct Failure { let rule: String, detail: String }

    /// One meeting on one calendar source, as that source really has it. A series event gets a new
    /// ID when it moves, and nobody can ask for the old one.
    struct Holding { let calendar: String, eventID: String, drift: TimeInterval, idFollowsTime: Bool, isSeries: Bool }

    /// What a source last said about a meeting, by an answer that counts.
    struct Statement {
        var start: Date, exact: Date, id: String, calendar: String, askedAt: Date
        /// The question whose answer changed the time, and the times it had said before.
        var movedAt: Date?
        var earlier: [Date] = []
        /// It lies past what the source was asked for.
        var isAway = false
        var isSeries = false
    }

    struct Snapshot { let source: Int, order: Int, askedAt: Date, horizon: Date, said: [Int: Statement], off: Set<String> }

    enum Action: CaseIterable { case notified, dismissed, handled, recorded }

    private var random: CalendarSeededGenerator
    private(set) var log: [String] = []
    private(set) var tally = Tally()

    // The world
    private let zero = Date(timeIntervalSince1970: 1_797_600_000)
    private var now: Date
    private var sources: [String]
    private var starts: [Date] = []
    private var titles: [String] = []
    private var rooms: [String] = []
    /// The first two meetings have one title and one time, and every calendar holds them both. Only
    /// their links tell which copies belong together.
    private var areNamesakes = false
    private var isAmbiguous = false
    private var had: [Int: Set<Date>] = [:]
    /// The calendars that were seen with both namesakes at one time.
    private var linked: Set<Set<Int>> = []
    /// Every time a calendar has named for a meeting.
    private var everSaid: [Int: [Int: Set<Date>]] = [:]
    private var used: [Date] = []
    /// The call that is going on: the meeting whose room it is in, and whether its link is known.
    private var call: (meeting: Int, hasLink: Bool)?
    private var holdings: [[Int: Holding]] = []
    private var nextSlot = 1
    private var off: Set<String> = []
    private var present: Set<Int>
    private var waiting: [Int: Snapshot] = [:]
    private var order = 0

    // The record
    private var said: [Int: [Int: Statement]] = [:]
    private var lastGood: [Int: Int] = [:]
    private var tookBack: [Int: Set<Int>] = [:]
    private var horizons: [Int: Date] = [:]
    /// What was missing from an answer and could not be asked for.
    private var unsure: [Int: [Int: Statement]] = [:]
    /// The hidden and recorded meetings seen running, with their end and the last sign of their call.
    private var ran: [(meeting: Int, start: Date, end: Date, lastCall: Date)] = []
    private var hiddenIDs: Set<String> = []
    private var hiddenStarts: [Int: [Date]] = [:]
    private var done: [Int: [(Action, Date)]] = [:]
    private var lastShown: [Int: (id: String, exact: Date, start: Date)] = [:]

    // The code under test
    private var answers = CalendarAnswers()
    private var keys = CalendarMeetingKeys()
    private var list: [UnifiedCalendarEvent] = []
    private var act: [UnifiedCalendarEvent] = []

    init(seed: UInt64) {
        random = CalendarSeededGenerator(state: seed)
        now = zero
        let count = Int.random(in: 2...4, using: &random)
        sources = [CalendarAnswers.macID]
        present = Set(0..<count)
        areNamesakes = Int.random(in: 0..<3, using: &random) == 0
        for number in 1..<count { sources.append(Bool.random(using: &random) ? "g\(number)" : "ms\(number)") }
        for meeting in 0..<Int.random(in: areNamesakes ? 2...3 : 1...3, using: &random) {
            // The first two share a title, like two occurrences of a series.
            titles.append(meeting < 2 ? "Series" : "Single")
            starts.append(newStart())
            rooms.append(Bool.random(using: &random) ? "abc-defg-hij" : "xyz-uvwx-rst")
            let isShared = Int.random(in: 0..<4, using: &random) == 0
            var holding: [Int: Holding] = [:]
            for source in 0..<count where source == meeting % count || Int.random(in: 0..<3, using: &random) > 0 {
                let name = sources[source]
                let isSeries = !isShared && source > 0 && Int.random(in: 0..<5, using: &random) == 0
                holding[source] = Holding(
                    calendar: "\(name)-\(Int.random(in: 0...1, using: &random))",
                    eventID: isShared && name.hasPrefix("g") ? "g-m\(meeting)" : "\(name)-m\(meeting)",
                    drift: Int.random(in: 0..<6, using: &random) == 0 ? 120 : 0, idFollowsTime: name.hasPrefix("ms"), isSeries: isSeries)
            }
            holdings.append(holding)
        }
        if areNamesakes {
            starts[1] = starts[0]
            rooms[1] = rooms[0] == "abc-defg-hij" ? "xyz-uvwx-rst" : "abc-defg-hij"
            for source in 0..<count {
                let calendar = "\(sources[source])-0"
                for meeting in 0...1 {
                    holdings[meeting][source] = Holding(calendar: calendar, eventID: "\(sources[source])-m\(meeting)", drift: 0,
                                                        idFollowsTime: sources[source].hasPrefix("ms"), isSeries: false)
                }
            }
        }
        answers.keep(accountIDs)
    }

    private var accountIDs: [String] { sources.indices.dropFirst().filter(present.contains).map { sources[$0] } }

    /// How far ahead the calendars are asked.
    private static let window: TimeInterval = 14_400

    /// Ten minutes apart and never used twice, so no two times can be taken for one another.
    private mutating func newStart(isFar: Bool = false) -> Date {
        nextSlot += Int.random(in: 1...3, using: &random)
        var start = max(zero, now).addingTimeInterval(TimeInterval(nextSlot * 600) + (isFar ? Self.window : 0))
        while used.contains(where: { abs($0.timeIntervalSince(start)) < 600 }) { start += 600 }
        used.append(start)
        return start
    }

    // MARK: Steps

    mutating func run() -> Failure? {
        for source in sources.indices { ask(source) }
        for _ in 0..<Int.random(in: 20...60, using: &random) {
            step()
            if let failure = check() { return failure }
        }
        return nil
    }

    private mutating func step() {
        switch Int.random(in: 0..<100, using: &random) {
        case 0..<4:
            // Most of what can go wrong does so around a start or an end.
            let start = starts.randomElement(using: &random)!
            let next = start.addingTimeInterval(TimeInterval.random(in: -400...2300, using: &random))
            if next > now { pass(next.timeIntervalSince(now)) }
            for source in present.sorted() { ask(source) }
        case 4..<7:
            call = call != nil && Bool.random(using: &random) ? nil
                : (starts.indices.randomElement(using: &random)!, Int.random(in: 0..<3, using: &random) > 0)
            note("call is \(call.map { "\(rooms[$0.meeting]) \($0.hasLink ? "with" : "without") a link" } ?? "over")")
        case 7..<20: pass(TimeInterval.random(in: 1...70, using: &random))
        case 20..<23: pass(TimeInterval.random(in: 151...9000, using: &random))
        case 23..<43: ask(present.sorted().randomElement(using: &random)!)
        case 43..<70:
            guard let question = waiting.keys.sorted().randomElement(using: &random) else { return }
            answer(question)
        case 70..<76:
            guard let question = waiting.keys.sorted().randomElement(using: &random), let asked = waiting[question] else { return }
            waiting[question] = nil
            note("\(sources[asked.source]) failed on question \(asked.order)")
            answers.fail(question, "timed out")
        case 76..<82:
            let meeting = starts.indices.randomElement(using: &random)!
            // It may move to its namesake's time, but never back to one of its own.
            let joins = areNamesakes && meeting < 2 && Bool.random(using: &random) && starts[1 - meeting] > now
                && !had[meeting, default: []].contains(starts[1 - meeting])
            had[meeting, default: []].insert(starts[meeting])
            starts[meeting] = joins ? starts[1 - meeting] : newStart(isFar: Int.random(in: 0..<3, using: &random) == 0)
            note("meeting \(meeting) moved to \(clock(starts[meeting]))")
        case 82..<84:
            let meeting = starts.indices.randomElement(using: &random)!
            guard let source = holdings[meeting].keys.sorted().randomElement(using: &random) else { return }
            holdings[meeting][source] = nil
            note("\(sources[source]) dropped meeting \(meeting)")
        case 84..<91: use()
        case 91..<94:
            let calendar = "\(sources.randomElement(using: &random)!)-\(Int.random(in: 0...1, using: &random))"
            if off.remove(calendar) == nil { off.insert(calendar) }
            note("calendar \(calendar) is \(off.contains(calendar) ? "off" : "on")")
        case 94..<98:
            guard let source = sources.indices.dropFirst().randomElement(using: &random) else { return }
            if present.remove(source) == nil { present.insert(source) }
            said[source] = nil
            lastGood[source] = nil
            tookBack[source] = nil
            unsure[source] = nil
            horizons[source] = nil
            waiting = waiting.filter { $0.value.source != source }
            note("account \(sources[source]) is \(present.contains(source) ? "on" : "off")")
            answers.keep(accountIDs)
        default: edit()
        }
    }

    private mutating func pass(_ seconds: TimeInterval) {
        let end = now.addingTimeInterval(seconds)
        while now < end {
            now = min(end, now.addingTimeInterval(200))
            noteCall()
        }
        note("time is \(clock(now))")
    }

    private func start(_ meeting: Int, _ holding: Holding) -> Statement {
        let exact = starts[meeting].addingTimeInterval(holding.drift)
        let eventID = holding.isSeries ? "\(clock(exact))-\(holding.eventID)" : holding.eventID
        return Statement(start: starts[meeting], exact: exact, id: holding.idFollowsTime ? "\(eventID)|\(clock(exact))" : eventID,
                         calendar: holding.calendar, askedAt: now, isAway: exact >= now.addingTimeInterval(Self.window),
                         isSeries: holding.isSeries)
    }

    private mutating func ask(_ source: Int) {
        now += 0.01
        order += 1
        var known: [Int: Statement] = [:]
        for meeting in starts.indices {
            guard let holding = holdings[meeting][source], !off.contains(holding.calendar) else { continue }
            let statement = start(meeting, holding)
            if statement.exact.addingTimeInterval(1800) > now { known[meeting] = statement }
        }
        let question = answers.ask(sources[source], at: now, upTo: now.addingTimeInterval(Self.window))
        waiting[question] = Snapshot(source: source, order: order, askedAt: now, horizon: now.addingTimeInterval(Self.window), said: known, off: off)
        note("asked \(sources[source]), question \(order)")
    }

    private func event(_ meeting: Int, _ source: Int, _ statement: Statement) -> UnifiedCalendarEvent {
        let kind: UnifiedCalendarEvent.CalendarSource = source == 0 ? .eventKit : sources[source].hasPrefix("ms") ? .microsoftCalendar : .googleCalendar
        return UnifiedCalendarEvent(
            id: statement.id, title: titles[meeting], startDate: statement.exact, endDate: statement.exact.addingTimeInterval(1800),
            isAllDay: false, source: kind, calendarID: statement.calendar,
            calendarOccurrence: CalendarOccurrenceReference(
                provider: kind.occurrenceProvider, calendarID: statement.calendar,
                eventID: String(statement.id.split(separator: "|")[0]),
                seriesID: statement.isSeries ? "\(source)-\(meeting)" : nil, originalStartTime: statement.exact),
            meetingURL: URL(string: "https://meet.google.com/\(rooms[meeting])"), accountID: source == 0 ? nil : sources[source])
    }

    private mutating func answer(_ question: Int) {
        guard let asked = waiting.removeValue(forKey: question) else { return }
        let source = asked.source
        let unread: Set<String> = Int.random(in: 0..<8, using: &random) == 0 ? ["\(sources[source])-0"] : []
        let events = asked.said.keys.sorted().compactMap { meeting in
            asked.said[meeting].flatMap { unread.contains($0.calendar) || $0.isAway ? nil : event(meeting, source, $0) }
        }
        var result = CalendarAccountFetchResult(events: events, unreadCalendarIDs: unread)
        // Each missing event is asked for by its ID, which can fail as well.
        let silent = Set(starts.indices.filter { _ in Int.random(in: 0..<4, using: &random) == 0 })
        for held in answers.missing(from: result, of: sources[source], at: asked.askedAt, upTo: asked.horizon)
        where !asked.off.contains(held.calendarID ?? "") {
            guard let meeting = meeting(of: held) else { continue }
            if silent.contains(meeting) { result.unreadEventKeys.insert(CalendarAnswers.key(held)) }
            else if let new = asked.said[meeting], new.isAway, !new.isSeries {
                result.events.append(event(meeting, source, new))
            }
        }
        note("\(sources[source]) answered question \(asked.order): \(events.map { "\($0.id) \(clock($0.startDate))" })\(unread.isEmpty ? "" : " without \(unread)"), moved away: \(result.events.dropFirst(events.count).map { "\($0.id) \(clock($0.startDate))" }), unsure: \(result.unreadEventKeys.sorted())")
        answers.settle(question, result)
        guard asked.order > lastGood[source] ?? 0 else { return }
        lastGood[source] = asked.order
        let seenUntil = horizons[source]
        horizons[source] = asked.horizon
        for meeting in starts.indices {
            let before = said[source]?[meeting] ?? unsure[source]?[meeting]
            if let before, unread.contains(before.calendar) { continue }
            let isSeries = before?.isSeries == true
            if let new = asked.said[meeting], !unread.contains(new.calendar), !new.isAway {
                // Only an event of the time already read can stand for one that is gone.
                let isNewSeries = isSeries && before.map { $0.id != new.id
                    && (new.exact >= seenUntil ?? .distantPast || $0.exact.addingTimeInterval(1800) <= asked.askedAt) } ?? false
                if isNewSeries, let before { leave(meeting, source, before) }
                state(new, meeting, source, isNewSeries ? nil : before)
                continue
            }
            guard let before else { continue }
            if before.exact >= asked.horizon {
                said[source]?[meeting]?.isAway = true
                continue
            }
            let isAsked = before.exact.addingTimeInterval(1800) > asked.askedAt && !asked.off.contains(before.calendar)
            if isAsked, silent.contains(meeting) {
                leave(meeting, source, before)
                unsure[source, default: [:]][meeting] = before
            } else if isAsked, let new = asked.said[meeting], new.isAway, !isSeries, !unread.contains(new.calendar) {
                tally.away += 1
                state(new, meeting, source, before)
            } else {
                leave(meeting, source, before)
            }
        }
    }

    private mutating func state(_ new: Statement, _ meeting: Int, _ source: Int, _ before: Statement?) {
        var new = new
        if let before {
            new.movedAt = before.movedAt
            new.earlier = before.earlier
            if before.start != new.start {
                new.movedAt = new.askedAt
                new.earlier.append(before.start)
                tally.moved += 1
                if hiddenIDs.contains(before.id) { hiddenIDs.insert(new.id) }
            }
        }
        tookBack[source]?.remove(meeting)
        unsure[source]?[meeting] = nil
        said[source, default: [:]][meeting] = new
        everSaid[meeting, default: [:]][source, default: []].insert(new.start)
    }

    private mutating func leave(_ meeting: Int, _ source: Int, _ before: Statement, always: Bool = false) {
        said[source]?[meeting] = nil
        unsure[source]?[meeting] = nil
        // A source that moved the meeting and then lost it still knows that the old time is over.
        if always || !before.earlier.isEmpty { tookBack[source, default: []].insert(meeting) }
    }

    /// The person or the app does something with a meeting in the list.
    private mutating func use() {
        guard let event = list.randomElement(using: &random), let meeting = meeting(of: event) else { return }
        let base = event.startDate
        if Int.random(in: 0..<4, using: &random) == 0 {
            note("hid \(event.id)")
            keys.hide(event)
            hiddenIDs.insert(event.id)
            hiddenStarts[meeting, default: []].append(base)
            return
        }
        let action = Action.allCases.randomElement(using: &random)!
        note("\(action) \(event.id)")
        keys.insert(event, in: Self.set(action))
        done[meeting, default: []].append((action, base))
    }

    private static func set(_ action: Action) -> WritableKeyPath<CalendarMeetingKeys.Meeting, Bool> {
        switch action {
        case .notified: \.notified
        case .dismissed: \.dismissed
        case .handled: \.handled
        case .recorded: \.recorded
        }
    }

    /// The person moves or deletes a meeting of an account in the app.
    private mutating func edit() {
        guard let source = present.sorted().dropFirst().randomElement(using: &random),
              let meeting = said[source]?.keys.sorted().randomElement(using: &random), let before = said[source]?[meeting],
              let holding = holdings[meeting][source], !holding.isSeries else { return }
        waiting = [:]
        now += 0.01
        if Bool.random(using: &random) {
            had[meeting, default: []].insert(starts[meeting])
            starts[meeting] = newStart()
            var new = start(meeting, holding)
            // What the person saved needs no answer to be known.
            new.isAway = false
            note("edited \(before.id) to \(clock(new.exact))")
            answers.apply(.saved(event(meeting, source, new)), at: now)
            state(new, meeting, source, before)
        } else {
            holdings[meeting][source] = nil
            note("deleted \(before.id)")
            answers.apply(.deleted(event(meeting, source, before)), at: now)
            leave(meeting, source, before, always: true)
        }
    }

    // MARK: Checks

    private func meeting(of event: UnifiedCalendarEvent) -> Int? {
        event.id.split(separator: "|")[0].split(separator: "-").last.flatMap { Int($0.dropFirst()) }
    }

    /// What the sources that count now say about a meeting.
    private func statements(_ meeting: Int, in record: [Int: [Int: Statement]]) -> [Statement] {
        sources.indices.filter(present.contains).compactMap { record[$0]?[meeting] }
            .filter { !off.contains($0.calendar) && $0.exact.addingTimeInterval(1800) > now }
    }

    /// The statements that the calendars themselves tie to the given ones, by a time both have said or
    /// by a shared ID. Without such a tie nobody can tell that two calendars mean the same meeting.
    private func tied(to first: [Statement], among all: [Statement]) -> [Statement] {
        var tied = first, rest = all.filter { one in !first.contains { $0.id == one.id && $0.calendar == one.calendar } }
        while let next = rest.firstIndex(where: { one in
            tied.contains { !Set([$0.start] + $0.earlier).isDisjoint(with: [one.start] + one.earlier) || $0.id == one.id }
        }) { tied.append(rest.remove(at: next)) }
        return tied
    }

    /// A calendar that took a time of the meeting back and has no new one, so the others may be behind.
    private func isWithdrawn(_ index: Int) -> Bool {
        present.contains { source in
            tookBack[source]?.contains(index) ?? false
                || (said[source]?[index].map { $0.exact.addingTimeInterval(1800) <= now && !$0.earlier.isEmpty } ?? false)
        }
    }

    /// Whether one of these calendars ever named the same time as one that had the hidden entry. The app
    /// remembers that they hold one meeting, also after an answer without it, and this record does not.
    private func mayBeHidden(_ index: Int, _ near: [Statement]) -> Bool {
        let ever = everSaid[index] ?? [:]
        let hidden = ever.values.filter { times in
            times.contains { time in (hiddenStarts[index] ?? []).contains { abs($0.timeIntervalSince(time)) < 300 } }
        }
        return sources.indices.contains { source in
            near.contains { $0.id == said[source]?[index]?.id } && hidden.contains { !$0.isDisjoint(with: ever[source] ?? []) }
        }
    }

    private mutating func check() -> Failure? {
        let decision = CalendarMeetings.decide(answers, at: now, keys: keys, shownIDs: Set(list.map(\.id)),
                                               accountsUntil: now.addingTimeInterval(Self.window), disabledCalendarIDs: off)
        keys = decision.keys
        (list, act) = (decision.list, decision.toActOn)
        func fail(_ rule: String, _ detail: String) -> Failure { Failure(rule: rule, detail: detail) }

        if let failure = checkCall(decision) { return failure }
        noteNamesakes()
        for index in starts.indices where index > 1 || !isAmbiguous {
            let all = statements(index, in: said)
            let near = all.filter { !$0.isAway && $0.exact < now.addingTimeInterval(Self.window) }
            let shown = decision.list.filter { meeting(of: $0) == index }
            let acted = decision.toActOn.filter { meeting(of: $0) == index }
            tally.acted += acted.count

            // Rule 2 holds for every event, whatever else is known.
            for event in acted {
                guard near.contains(where: { now.timeIntervalSince($0.askedAt) <= 150 && abs($0.exact.timeIntervalSince(event.startDate)) < 300 })
                else { return fail("2 acts without a fresh source", "\(event.id) \(clock(event.startDate))") }
            }
            if near.isEmpty, !shown.isEmpty || !acted.isEmpty { return fail("4 shows what no source holds", "\(shown.map(\.id))") }

            // Rule 1: hidden stays hidden under every ID it had and for every copy at its time.
            func isHiddenCopy(_ one: Statement) -> Bool {
                hiddenIDs.contains(one.id) || (hiddenStarts[index] ?? []).contains { abs($0.timeIntervalSince(one.exact)) < 300 }
            }
            let known = statements(index, in: said) + statements(index, in: unsure)
            for one in tied(to: known.filter(isHiddenCopy), among: known) {
                hiddenIDs.insert(one.id)
                hiddenStarts[index, default: []].append(one.exact)
            }
            let isHidden = all.contains(where: isHiddenCopy)
            // Without an entry, or with two, either copy may stand for the meeting afterwards.
            if shown.count != 1 { lastShown[index] = nil }
            guard tied(to: Array(all.prefix(1)), among: all).count == all.count else {
                lastShown[index] = nil
                tally.skipped += 1
                continue
            }
            tally.checked += 1
            noteRun(index, isHidden: isHidden, all)
            if isHidden {
                tally.kept += 1
                if let event = acted.first { return fail("1 acts on a hidden meeting", event.id) }
                if let event = shown.first(where: { !keys.hidden.contains($0.id) }) { return fail("1 shows a hidden meeting", event.id) }
            }
            if shown.count > 1 || acted.count > 1 { return fail("1 one meeting is two", "\(shown.map { "\($0.id) \(clock($0.startDate))" })") }

            // Rule 5: the newest answer that changed the time decides it.
            let newest = all.filter { $0.movedAt != nil }.max { $0.movedAt! < $1.movedAt! }
            let expected = newest?.start ?? near.first?.start
            let isClear = all.allSatisfy { one in one.start == expected || all.contains { $0.earlier.contains(one.start) } }
            guard let expected, isClear, !isWithdrawn(index) else { lastShown[index] = nil; continue }
            guard near.contains(where: { $0.start == expected }) else {
                lastShown[index] = nil
                if let event = shown.first { return fail("5 shown although it moved away", "\(event.id) \(clock(event.startDate))") }
                continue
            }
            guard let event = shown.first else {
                if isHidden { continue }
                return fail("3 a known meeting is gone", "meeting \(index)")
            }
            if abs(event.startDate.timeIntervalSince(expected)) >= 300 { return fail("5 shown at a replaced time", "\(event.id) \(clock(event.startDate))") }
            // Rule 1: what was done with it holds for its time, and a new time starts clean.
            for (action, base) in done[index] ?? [] where abs(base.timeIntervalSince(event.startDate)) < 300 {
                tally.kept += 1
                if let copy = ([event] + acted).first(where: { !keys.contains($0, in: Self.set(action)) }) {
                    return fail("1 forgets it was \(action)", "\(event.id), acts on \(copy.id)")
                }
            }
            for action in Action.allCases where keys.contains(event, in: Self.set(action)) {
                if !(done[index] ?? []).contains(where: { $0.0 == action && abs($0.1.timeIntervalSince(event.startDate)) < 300 }) {
                    return fail("1 invents that it was \(action)", event.id)
                }
            }

            let isFresh = near.contains { $0.start == expected && now.timeIntervalSince($0.askedAt) <= 150 }
            if isFresh, !isHidden, !mayBeHidden(index, near), acted.map(\.id) != [event.id] { return fail("2 leaves out a fresh meeting", "\(event.id), acts on \(acted.map(\.id))") }

            // Rule 1: the shown copy keeps standing for the meeting for as long as it is there.
            if let last = lastShown[index], last.start == expected, !isHidden, all.allSatisfy({ $0.start == $0.exact }),
               near.contains(where: { $0.id == last.id && $0.start == expected }), event.id != last.id {
                return fail("1 identity changes", "\(last.id) to \(event.id)")
            }
            lastShown[index] = (event.id, event.startDate, expected)
        }
        return nil
    }

    /// Two calendars that each hold only one of two namesakes seem to hold copies of one meeting. Nobody
    /// can tell, unless a calendar holds both or the two calendars were seen with both of them before.
    /// It makes no difference whether the entry is still there: the app remembers a meeting by its title
    /// and time after an account is off or an entry has moved or gone.
    private mutating func noteNamesakes() {
        guard areNamesakes, !isAmbiguous else { return }
        func live(_ meeting: Int, _ source: Int) -> Date? {
            (said[source]?[meeting] ?? unsure[source]?[meeting]).flatMap {
                present.contains(source) && !off.contains($0.calendar) && $0.exact.addingTimeInterval(1800) > now ? $0.start : nil
            }
        }
        let both = sources.indices.filter { live(0, $0) != nil && live(0, $0) == live(1, $0) }
        for first in both { for second in both where live(0, first) == live(0, second) { linked.insert([first, second]) } }
        tally.namesakes += both.count
        for first in sources.indices {
            for second in sources.indices where second != first && !linked.contains([first, second]) {
                let shared = everSaid[0]?[first]?.intersection(everSaid[1]?[second] ?? []) ?? []
                if shared.contains(where: { start in start.addingTimeInterval(1800) > now && !both.contains { live(0, $0) == start } }) {
                    isAmbiguous = true
                }
            }
        }
    }

    // MARK: Calls

    private func candidate(_ room: String, hasLink: Bool) -> MeetingCandidate {
        MeetingCandidate(id: "call", platform: .googleMeet, appName: "App", url: hasLink ? "meet.google.com/\(room)" : nil,
                         evidence: [.micActive], startedAt: zero, meetingTitle: nil)
    }

    private func isCall(of meeting: Int) -> Bool { call.map { !$0.hasLink || rooms[$0.meeting] == rooms[meeting] } ?? false }

    /// Whether a meeting that the app may act on is running beside this one. Every one of them has a
    /// link of the same service, so a call without a link is rather that one's.
    private func isAnotherOn(than index: Int, at start: Date) -> Bool {
        act.contains {
            (meeting(of: $0) != index || abs($0.startDate.timeIntervalSince(start)) >= 300) && $0.startDate <= now && now < $0.endDate
        }
    }

    /// The call is seen all the time, also while nothing else happens.
    private mutating func noteCall() {
        ran.removeAll { now.timeIntervalSince(max($0.end, $0.lastCall)) > 300 }
        guard let call else { return }
        keys.noteCall(candidate(rooms[call.meeting], hasLink: call.hasLink), vouched: act, at: now)
        for index in ran.indices where isCall(of: ran[index].meeting) && (call.hasLink || !isAnotherOn(than: ran[index].meeting, at: ran[index].start)) {
            ran[index].lastCall = now
        }
    }

    /// Notes a hidden or recorded meeting that all its calendars agree is running. It ends with the first copy that does, which may be all that is left.
    private mutating func noteRun(_ index: Int, isHidden: Bool, _ all: [Statement]) {
        let missing = statements(index, in: unsure)
        guard let start = all.first?.start, all.allSatisfy({ $0.start == start && !$0.isAway }),
              missing.allSatisfy({ $0.start == start }) else { return }
        let isRecorded = (done[index] ?? []).contains { $0.0 == .recorded && abs($0.1.timeIntervalSince(start)) < 300 }
        let end = (all + missing).map(\.exact).min()!.addingTimeInterval(1800)
        guard isHidden || isRecorded, (all + missing).allSatisfy({ $0.exact <= now }), now < end else { return }
        ran.removeAll { $0.meeting == index && $0.start == start }
        ran.append((index, start, end, isCall(of: index) ? now : .distantPast))
    }

    /// Rule 1 for calls: the call of a hidden or recorded meeting starts nothing by itself, also past
    /// its end and beside another meeting in its room.
    private mutating func checkCall(_ decision: CalendarMeetings.Decision) -> Failure? {
        noteCall()
        func match(_ room: String, _ hasLink: Bool) -> ScheduledMeetingNotificationPolicy.DetectedCallMatch {
            ScheduledMeetingNotificationPolicy.detectedCallMatch(candidate(room, hasLink: hasLink), vouched: decision.toActOn, keys: keys, now: now)
        }
        for run in ran where now < run.end {
            for hasLink in [true, false] where match(rooms[run.meeting], hasLink) != .doneMeeting {
                return Failure(rule: "1 records the call of a done meeting", detail: "meeting \(run.meeting), link \(hasLink)")
            }
            tally.calls += 1
        }
        if let call, let run = ran.first(where: { now >= $0.end && $0.lastCall == now && isCall(of: $0.meeting) }) {
            let found = match(rooms[call.meeting], call.hasLink)
            // Another meeting that is on in the same room may be recorded.
            var isNext = false
            if case .event(let event) = found, let next = meeting(of: event) { isNext = rooms[next] == rooms[call.meeting] && event.startDate <= now }
            // So may one that runs now when the call has no link to tell.
            if !call.hasLink, found == .noEvent, isAnotherOn(than: run.meeting, at: run.start) { isNext = true }
            if found != .doneMeeting, !isNext {
                return Failure(rule: "1 records a done meeting past its end", detail: "meeting \(run.meeting), \(found)")
            }
            tally.overruns += 1
        }
        // Without any hidden or recorded meeting the call of a running one is recorded.
        if hiddenStarts.isEmpty, !done.values.joined().contains(where: { $0.0 == .recorded }) {
            for event in decision.toActOn where event.startDate <= now {
                guard let meeting = meeting(of: event), case .event(let found) = match(rooms[meeting], true),
                      self.meeting(of: found).map({ rooms[$0] }) == rooms[meeting] else {
                    return Failure(rule: "1 leaves out a call it may record", detail: event.id)
                }
                tally.started += 1
            }
        }
        return nil
    }

    private func clock(_ date: Date) -> String { String(Int(date.timeIntervalSince(zero))) }
    private mutating func note(_ line: String) { log.append("  \(clock(now)) \(line)") }
}
