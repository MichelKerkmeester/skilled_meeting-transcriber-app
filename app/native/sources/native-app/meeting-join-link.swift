// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Join Link
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

// MARK: - 1. JOIN LINK

/// Decides under which Google account a call opens. A browser that is signed in to several Google
/// accounts opens a bare Meet link with the first one, which is often not the account that was
/// invited. Meet takes the address of the right account in the link.
enum MeetingJoinLink {
    /// The link with the account in it. Links of other call apps stay as they are.
    static func url(for link: URL, account: String?) -> URL {
        guard let account = CalendarAttendee.normalizedEmail(account),
              var parts = URLComponents(url: link, resolvingAgainstBaseURL: false),
              parts.host?.lowercased() == "meet.google.com" else { return link }
        // A number in the link counts the accounts of whoever sent it, not the ones signed in here.
        let others = (parts.percentEncodedQueryItems ?? []).filter { $0.name.lowercased() != "authuser" }
        guard let value = account.addingPercentEncoding(withAllowedCharacters: queryValue) else { return link }
        parts.percentEncodedQueryItems = others + [URLQueryItem(name: "authuser", value: value)]
        return parts.url ?? link
    }

    /// The account to open with when copies of one meeting name several: a work address goes before
    /// a private Gmail one, because a company call often lets in only its own accounts.
    static func preferredAccount(_ accounts: [String?]) -> String? {
        let known = accounts.compactMap(CalendarAttendee.normalizedEmail)
        return known.first { !isPrivateGmail($0) } ?? known.first
    }

    /// The account of an event from the Mac's calendars. The guest entry of this person comes first.
    /// An event without guests is told by its calendar: Google names the main calendar of an account
    /// after its address, and the account itself often carries it as well.
    static func macCalendarAccount(ownGuestAddress: String?, calendarTitle: String?, sourceTitle: String?) -> String? {
        [ownGuestAddress, calendarTitle, sourceTitle].lazy
            .compactMap(CalendarAttendee.normalizedEmail)
            .first { !isNeverGoogle($0) }
    }

    /// The event a link was clicked for. A series keeps one link for all its meetings and two
    /// calendars can hold the same link, so the link alone can name the event of another account.
    static func event(for link: URL, occurrence: CalendarOccurrenceReference?,
                      in events: [UnifiedCalendarEvent]) -> UnifiedCalendarEvent? {
        let sameLink = events.filter { $0.meetingURL == link }
        return sameLink.first { $0.resolvedCalendarOccurrence == occurrence } ?? sameLink.first
    }

    private static let queryValue = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))

    private static func isPrivateGmail(_ address: String) -> Bool {
        ["@gmail.com", "@googlemail.com"].contains { address.hasSuffix($0) }
    }

    /// Mail services of Apple and Microsoft. Google would ask to sign in with such an address
    /// instead of opening the call.
    private static func isNeverGoogle(_ address: String) -> Bool {
        ["@icloud.com", "@me.com", "@mac.com", "@outlook.com", "@hotmail.com", "@live.com"].contains { address.hasSuffix($0) }
    }
}

// MARK: - 2. CALENDAR EVENT

extension UnifiedCalendarEvent {
    /// The link that joins this meeting under its own account.
    func joinLink(accounts: [CalendarAccount] = CalendarAccountStore.shared.load()) -> URL? {
        guard let meetingURL else { return nil }
        let connected = accounts.first { $0.id == accountID && $0.provider == .google }?.email
        return MeetingJoinLink.url(for: meetingURL, account: joinAccount ?? connected)
    }
}
