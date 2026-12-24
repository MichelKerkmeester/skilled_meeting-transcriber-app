// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Join Link Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import Testing
@testable import TranscriberApp

@Suite("Meeting join link")
struct MeetingJoinLinkTests {
    private let meet = URL(string: "https://meet.google.com/abc-defg-hij")!

    @Test("A Meet link opens under the account of the meeting")
    func meetTakesTheAccount() {
        #expect(MeetingJoinLink.url(for: meet, account: "Alex.Winter+calls@example.com").absoluteString
            == "https://meet.google.com/abc-defg-hij?authuser=alex.winter%2Bcalls%40example.com")
        #expect(MeetingJoinLink.url(for: meet, account: nil) == meet)
        #expect(MeetingJoinLink.url(for: meet, account: "Work") == meet)
    }

    @Test("The account replaces a number in the link and the rest of the link stays")
    func accountReplacesTheNumber() {
        let link = URL(string: "https://meet.google.com/abc-defg-hij?authuser=0&hs=122")!
        #expect(MeetingJoinLink.url(for: link, account: "alex@example.com").absoluteString
            == "https://meet.google.com/abc-defg-hij?hs=122&authuser=alex%40example.com")
    }

    @Test("Links of other call apps stay as they are", arguments: [
        "https://example.zoom.us/j/123456789?pwd=abc", "https://teams.microsoft.com/l/meetup-join/abc",
        "https://calendar.google.com/calendar/event?eid=abc", "https://meet.google.com.example.com/abc-defg-hij"
    ])
    func otherLinksStay(link: String) throws {
        let url = try #require(URL(string: link))
        #expect(MeetingJoinLink.url(for: url, account: "alex@example.com") == url)
    }

    @Test("The joined room is still recognised with the account in its link")
    func roomIsStillRecognised() {
        let joined = MeetingJoinLink.url(for: meet, account: "alex@example.com")
        #expect(MeetingURLNormalizer.normalize(joined.absoluteString)?.id == MeetingURLNormalizer.normalize(meet.absoluteString)?.id)
    }

    @Test("Of several copies the work account goes first, a private one is better than none")
    func workGoesFirst() {
        #expect(MeetingJoinLink.preferredAccount(["alex@gmail.com", nil, "alex@example.com"]) == "alex@example.com")
        #expect(MeetingJoinLink.preferredAccount([nil, "alex@gmail.com"]) == "alex@gmail.com")
        #expect(MeetingJoinLink.preferredAccount([nil]) == nil)
    }

    @Test("A Mac calendar event takes the own guest entry, then the calendar, then its account")
    func macCalendar() {
        let account = MeetingJoinLink.macCalendarAccount
        #expect(account("mailto:alex@example.com", "Team", "alex@gmail.com") == "alex@example.com")
        #expect(account(nil, "alex@example.com", "Google") == "alex@example.com")
        #expect(account(nil, "Team", "alex@example.com") == "alex@example.com")
        #expect(account("mailto:alex@icloud.com", "Home", "iCloud") == nil)
    }

    @Test("An event without an own guest entry takes the connected Google account, never a Microsoft one")
    func connectedAccount() {
        var event = UnifiedCalendarEvent(id: "a", title: "Weekly", startDate: Date(), endDate: Date().addingTimeInterval(60),
                                         isAllDay: false, source: .googleCalendar, meetingURL: meet)
        let google = CalendarAccount(email: "alex@example.com", provider: .google)
        let microsoft = CalendarAccount(email: "alex@example.org", provider: .microsoft)
        event.accountID = google.id
        #expect(event.joinLink(accounts: [microsoft, google])?.query() == "authuser=alex%40example.com")
        event.accountID = microsoft.id
        #expect(event.joinLink(accounts: [microsoft, google]) == meet)
        event.meetingURL = nil
        #expect(event.joinLink(accounts: [google]) == nil)
    }

    @Test("Two events with one link each open under their own account")
    func sharedLink() {
        func event(_ id: String, account: String) -> UnifiedCalendarEvent {
            UnifiedCalendarEvent(id: id, title: "Weekly", startDate: Date(timeIntervalSince1970: 1_000), endDate: Date(timeIntervalSince1970: 2_000),
                                 isAllDay: false, source: .googleCalendar, meetingURL: meet, joinAccount: account)
        }
        let first = event("a", account: "alex@gmail.com")
        let second = event("b", account: "alex@example.com")
        let clicked = MeetingJoinLink.event(for: meet, occurrence: second.resolvedCalendarOccurrence, in: [first, second])
        #expect(clicked?.id == "b")
        #expect(clicked?.joinLink(accounts: [])?.query() == "authuser=alex%40example.com")
        // A link nobody can tell apart opens as its first event.
        #expect(MeetingJoinLink.event(for: meet, occurrence: nil, in: [first, second])?.id == "a")
        #expect(MeetingJoinLink.event(for: URL(string: "https://meet.google.com/other")!, occurrence: second.resolvedCalendarOccurrence, in: [first, second]) == nil)
    }
}
