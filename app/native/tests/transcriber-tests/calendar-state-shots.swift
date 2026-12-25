// ───────────────────────────────────────────────────────────────
// MODULE: Calendar State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the calendar forms, for the screenshot reference. Every name, title and address in them is invented.
import AppKit
import SwiftUI
import Testing
@testable import TranscriberApp

@MainActor
enum CalendarStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    private static let now = Date(timeIntervalSinceReferenceDate: 1_000_000_000)

    static func components() -> [Shot] {
        [
            Shot(name: "calendar-accounts-narrow", state: "Calendar accounts in the narrowest card: the buttons of the head and of each account go under what they belong to, and a long address keeps 20 letters", fitWidth: 404, view: { _ in
                AnyView(accounts.padding(TranscriberTheme.spacing16))
            }),
            Shot(name: "calendar-accounts-long", state: "Calendar accounts at the width of the form with an address of 40 letters, one row with Can edit and one with View only", fitWidth: 816, view: { _ in
                AnyView(accounts.padding(TranscriberTheme.spacing16))
            }),
            Shot(name: "calendar-event-two-days", state: "New event over two days: both dates with their weekday share a row, every field starts and ends on one line", fitWidth: 816, view: { _ in
                AnyView(newEvent.padding(TranscriberTheme.spacing16))
            }),
            narrowEvent,
        ]
    }

    /// The narrow form adds rows once it has measured its width, which a sheet sized from its
    /// first layout cuts off. Its canvas is named, tall enough for the whole card and its footer.
    private static var narrowEvent: Shot {
        var shot = Shot(name: "calendar-event-two-days-narrow", state: "New event over two days in the narrowest card: the end date and All day have a row of their own, and the footer closes the card", size: NSSize(width: 404, height: 560), view: { _ in
            AnyView(newEvent.padding(TranscriberTheme.spacing16).frame(maxHeight: .infinity, alignment: .top))
        })
        shot.canvas = .sheet
        return shot
    }

    private static let writable = CalendarAccount(email: "jordan.vale@example.com", provider: .google)
    private static let readable = CalendarAccount(email: "avery.quinn.research.and.design@example.com", provider: .microsoft)

    private static var accounts: some View {
        CalendarAccountsControl(
            accounts: [writable, readable], consent: [writable.id: true], microsoftConfigured: true, microsoftClientID: "fixture-client-id",
            onSetEnabled: { _, _ in }, onSetWriteConsent: { _, _ in }, onSetMicrosoftClientID: { _ in }, onConnectGoogle: {}, onConnectMicrosoft: {}
        )
    }

    private static var newEvent: some View {
        let calendar = CalendarAccountCalendar(id: "primary", accountID: writable.id, name: "Work", isPrimary: true,
                                               colorHex: nil, accessRole: "writer", onlineMeetingProvider: nil)
        let model = CalendarNewEventModel(day: now, targets: [CalendarEventWriteTarget(account: writable, calendar: calendar)],
                                          client: RecordingEditingClient(), isWriteConsented: true, now: now)
        model.draft.title = "Design days"
        model.draft.location = "Studio 3"
        model.draft.end = model.draft.end.addingTimeInterval(86_400)
        return CalendarNewEventPopover(model: model, inline: true)
    }
}
