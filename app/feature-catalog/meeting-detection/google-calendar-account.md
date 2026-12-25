---
title: "Google Calendar account"
description: "The Google Calendar account layer signs in with OAuth and keeps access and refresh tokens in the credential vault."
trigger_phrases:
  - "google calendar account"
  - "connect google calendar"
  - "google calendar sign in"
  - "google oauth calendar"
version: 1.1.0.0
---

# Google Calendar account

## 1. OVERVIEW

The calendar account layer signs Google and Microsoft accounts in with OAuth and keeps their tokens in the credential vault. Settings, Meetings tab, under Calendars shows a Calendar accounts card: Connect Google and Connect Microsoft in its header, one row per connected account with a Show box, the address and provider, and Can edit with Make view only or View only with Allow editing, and a Microsoft Graph setup row that folds the client ID field with **Open app registrations** and says Configured or Not configured. Allow editing first opens a consent card inside the row that names the account and the provider, with Cancel and Continue. Showing an account's calendars and editing on it are separate choices. The Calendars section opens with an intro line and an **Add event** button, whose form takes the place of both cards until it is saved or cancelled. Its dates name their weekday, and **Add end date** in the Date row shows a second date for an event that ends on another day. A Calendars on this Mac card below carries Manage accounts and Open Calendar and, while macOS access is off, a warning notice with Allow access or Review access. The connected accounts feed the upcoming events through the account loop, and the events listed under the Mac card open their details, the answer to an invitation, Edit and Delete in place.

---

## 2. HOW IT WORKS

`load` on `GoogleCalendarCredentials` reads `google-oauth.json` from the app bundle first, then a development copy in the user config folder. The file supplies `client_id`, `client_secret` and `verified`. Without that file `isAvailable` is false and `signIn` throws the error "Google Calendar credentials not configured".

`signIn` makes a PKCE verifier and challenge, starts a loopback listener on the port in `redirectURI`, opens the Google authorization page and waits for the redirect for `callbackTimeoutSeconds`. The request asks for the read-only calendar events scope unless write consent is on. The manager compares the returned state with the expected value and answers the browser with "Sign-in failed" on a mismatch. A valid code leads to the token exchange and to a page that reads "Google Calendar connected".

Tokens go to `CredentialFileMigration` under `access_token`, `refresh_token` and `expires_at`, and the older `google-calendar-auth.json` file is migrated into the vault. `validAccessToken` returns the stored token while it is still valid and refreshes an expired one. Without a readable `expires_at` it returns the stored token as it is. `signOut` deletes the stored tokens. `isVerified` reports the `verified` flag of the credentials.

`connectGoogleCalendarAccount` runs `signIn`, reads the primary calendar address and adds a `CalendarAccount` to `CalendarAccountStore`. `connectMicrosoftCalendarAccount` runs `MicrosoftCalendarAuth.signIn` with the PKCE loopback listener, reads the account address from Graph, saves the tokens under the account id and adds the account. `MicrosoftCalendarAuthSettings` reads the client id from `microsoftCalendarClientID`, which the Settings field writes. The PKCE generator checks the random source status and aborts the sign-in on failure, and the loopback callback escapes the error parameter before it enters its HTML page.

`refreshUpcomingCalendarEvents` shows the macOS calendar events first, together with the account events it already knows, and asks the accounts. `CalendarAccountLoop` asks every enabled account at the same time and hands over each answer as it arrives, so an account whose server stalls holds back neither the Mac's own meetings nor another account's. `CalendarAnswers` keeps the last good answer of the Mac and of each account with the time it was asked for. A read that fails or times out records its error and changes nothing else, and when only some calendars of an account fail, those keep their events. A good answer without events removes them. A late answer counts unless a newer good one has already arrived or an event changed in the app after it was asked for. A calendar read gives up after 20 silent seconds.

An answer covers a range of days, so a meeting that moved out of it is only missing. `CalendarAnswers.missing` names what a calendar held before and leaves out now, and `CalendarAccountFetchResult.follow` asks the account for each of those events by its ID, at most 20 at a time. `CalendarReader.currentEvents` does the same for macOS Calendar. A moved event tells its new time, so its old time is over on every calendar. A deleted one is gone from that calendar only. When the question fails the event leaves the list and is asked for again with the next answer. When a whole series moves within the range, its new events take the place of the old ones.

`CalendarMeetings.decide` turns those answers, the time and the stored keys into the list and the meetings the app may act on. It has no clock, network or state of its own. Copies are one meeting when they share the provider's ID, or their title and a start within five minutes, or when one repeats a time another calendar has taken back. Two entries in one calendar are always two meetings, also when they share a title and a time and also when a third calendar holds a copy between them. Each entry then finds its own copy: the one it was known with before, then the same link, then the nearest start. The meeting keeps the ID it was first shown under for as long as that copy is there, with the Mac's copy first when several are new. Whichever copy is shown, the listed event has the people of the Mac's copy as well as its own. The newest calendar answer that changes the meeting's time or title sets it. A calendar merely repeating an older time does not move it back. The prompt, overlay and automatic recording checks run after each answer and act only on a meeting that is not hidden and that a source vouches for with an answer of at most 150 seconds old. An older one stays in the list. `CalendarMeetingKeys` remembers each meeting with its entries and what was hidden, dismissed, snoozed, prompted, handled or recorded, for every copy of it at once and never for its namesake. Switching an account off removes its meetings before anything is read again. Microsoft accounts read through `MicrosoftCalendarClient.fetch` with the Graph transport and token provider. Google accounts read through `GoogleCalendarClient.fetchCalendarList` and `fetchUpcomingEvents`. `GoogleCalendarClient.parseEvent` fills guests, the user response, organizer, write permission, location, notes, link and recurrence, and `GoogleCalendarClient.parseCalendarListEntry` keeps the calendar access role.

`GoogleCalendarWriteClient` and `MicrosoftCalendarClient` send edits, deletes, responses and new events for an account whose write consent is on and refuse every write with `CalendarClientError.writeNotConsented` when it is off. `CalendarEventForms` holds which form is open, one at a time. `CalendarEventFormCard` draws the new or edit form with a labelled row each for the title, starts, ends, location and notes, a typed time beside each date through `CalendarTimeEntry`, the destination calendar named on the save button and warning notices that carry the error of a refused save, and on the edit form the save button reads Try again once a save has failed. Text still being typed in a date or time field counts when the button is pressed, through `CalendarTypedDates`, and text that cannot be read keeps the form open with a notice instead of sending the old time. A typed end before the start turns the button off and says so in the same moment. `CalendarAccountEvents` lists the upcoming account events with their details, RSVP and confirm delete. `calendarEventChanged` puts a saved, answered or deleted event in that list at once and reads the calendars again, as switching an account on or off and connecting one do. `CalendarRoutingEditingClient` sends a new event to the client that owns the selected account.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/google-calendar-auth-manager.swift` | Shared | line 36: GoogleCalendarAuthManager runs the sign-in, the refresh and the token storage |
| `native/sources/native-app/google-calendar-credentials.swift` | Shared | line 8: GoogleCalendarCredentials loads the client values from the bundled file |
| `native/sources/native-app/google-calendar-client.swift` | Shared | line 115: GoogleCalendarClient reads calendar events with the access token |
| `native/sources/native-app/microsoft-calendar-client.swift` | Shared | `MicrosoftCalendarClient` reads Graph calendars and events and sends consented writes |
| `native/sources/native-app/microsoft-calendar-auth.swift` | Shared | `MicrosoftCalendarAuth` runs the PKCE loopback sign-in, token refresh and token storage |
| `native/sources/native-app/calendar-client.swift` | Shared | `CalendarAccountLoop` asks the enabled accounts together and hands over each answer or failure as it arrives |
| `native/sources/native-app/calendar-meetings.swift` | Shared | `CalendarAnswers` keeps what each calendar last said and `CalendarMeetings` decides what is shown and what may be acted on |
| `native/sources/native-app/calendar-event-editing.swift` | Handler | `CalendarEventPopover` and `CalendarNewEventPopover` draw the event cards inside the page, and `CalendarTimeEntry` reads typed times. Invalid dates disable Add while leaving the form editable. A failed save keeps the draft. Provider refresh and local calendar access have separate status lines |
| `native/sources/native-app/calendar-integration-views.swift` | Handler | `CalendarAccountsControl` lists and connects accounts, `CalendarEventForms` keeps one form open and `CalendarAccountEvents` lists the account events |
| `native/sources/native-app/controller.swift` | Handler | `refreshUpcomingCalendarEvents`, `connectGoogleCalendarAccount`, `connectMicrosoftCalendarAccount` and the editing client factory wire the accounts into the app |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/credential-migration-tests.swift` | Automated test | Checks that the stored Google tokens migrate into the vault and that sign out removes them |
| `native/tests/transcriber-tests/google-calendar-tests.swift` | Automated test | Checks the event parsing, people fields and the choice of the event for a detected call |
| `native/tests/transcriber-tests/calendar-meetings-tests.swift` | Automated test | Checks the merge and the decision with a named test per earlier fault and thousands of random sequences of answers, failures and changes |
| `native/tests/transcriber-tests/microsoft-calendar-client-tests.swift` | Automated test | Checks the Graph read and write fixtures, the PKCE loopback auth and the missing organizer default |
| `native/tests/transcriber-tests/calendar-account-loop-tests.swift` | Automated test | Checks the account loop, consent, the editing round trips and the controller account wiring |

---

## 4. SOURCE METADATA

- Group: Meeting detection
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `meeting-detection/google-calendar-account.md`
- Origin: upstream

Related references:
- [calendar-access.md](calendar-access.md) - Grants macOS calendar access, which the app's calendar list uses
- [calendar-monitor.md](calendar-monitor.md) - Builds the calendar event list the meeting features read
