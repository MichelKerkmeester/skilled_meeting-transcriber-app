---
title: "Implementation Summary"
description: "Phase 098 veil-port-calendar-accounts closed on 2026-12-19 in the veil lane: the Microsoft Graph read client and PKCE loopback auth, the multi-account loop with dedupe and per-account errors, per-account write consent off by default, the event editing detail, edit, confirm delete, RSVP and new-event views and models, the calendar settings account rows re-rendered, 18 new tests registered in TEST_FILTERS, both gate runs at 3253 tests in 303 suites, fork.sh build ok and validate.sh --strict RESULT: PASSED. Not pushed and not installed. The Microsoft Graph client id and the manual app check stay operator items."
trigger_phrases:
  - "veil port calendar accounts implementation summary"
  - "phase 098 implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/098-veil-port-calendar-accounts"
    last_updated_at: "2026-12-19T07:30:00Z"
    last_updated_by: "veil-lane"
    recent_action: "Closed the Veil port calendar accounts packet in the veil lane"
    next_safe_action: "Operator holds the written licence grant and Microsoft Graph client id, then phase 099"
    blockers:
      - "Written licence grant from the Veil owner before any push"
      - "Operator-held Microsoft Graph client id"
    key_files:
      - "app/native/sources/native-app/microsoft-calendar-client.swift"
      - "app/native/sources/native-app/microsoft-calendar-auth.swift"
      - "app/native/sources/native-app/calendar-client.swift"
      - "app/native/sources/native-app/calendar-event-editing.swift"
      - "app/native/sources/native-app/calendar-integration-views.swift"
      - "app/native/tests/transcriber-tests/microsoft-calendar-client-tests.swift"
      - "app/native/tests/transcriber-tests/calendar-account-loop-tests.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "veil-098-2026-12-19"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Write access is off by default per account and scope strings add the write scope only when consent is on"
      - "The Microsoft Graph client id is read from the microsoftCalendarClientID setting with an empty default"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 098-veil-port-calendar-accounts |
| **Status** | Done: closed on 2026-12-19 in the veil lane, the operator-held Microsoft Graph client id and manual checks in the running app deferred to the operator |
| **Completed** | 2026-12-19 |
| **Level** | 1 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

The second Veil port phase adds calendar accounts beyond the one Google account and the EventKit read: a Microsoft Graph read client beside the Google client, a multi-account loop with dedupe and per-account errors, optional write scopes behind a per-account consent flag that starts off, and the event editing views with their models. The only visible screen change is in Settings, Meetings tab, under Calendars.

### Microsoft Graph read client

`app/native/sources/native-app/microsoft-calendar-client.swift` is new and carries the provenance line `// Veil source: Sources/Veil/GraphCalendarClient.swift lines 6-347`. `MicrosoftCalendarClient` lists `/me/calendars` and reads `/me/calendars/{id}/calendarView` with the `$select` field list and `@odata.nextLink` pagination, maps `MicrosoftGraphCalendar` and `MicrosoftGraphEvent` into `CalendarAccountCalendar` and `UnifiedCalendarEvent` and sends the `Prefer` header for UTC times and plain text bodies. It also maps guests, organizer, my response, `canModify`, recurrence, all-day events, join link, web link and notes. The create, update, cancel or delete and respond methods follow Graph's requests, send notes only when changed, and refuse with `CalendarClientError.writeNotConsented` before any HTTP request when consent is off. The transport and token provider are injectable, so the fixture tests drive real request URLs, headers and JSON bodies without a network call.

### Microsoft Graph auth

`app/native/sources/native-app/microsoft-calendar-auth.swift` is new and carries the provenance line `// Veil source: Sources/Veil/MicrosoftAuth.swift lines 8-131`. `MicrosoftCalendarAuthSettings` reads the client id from the `microsoftCalendarClientID` setting with an empty default, so `isConfigured` is false until the operator supplies an app registration and the UI shows the not-configured state. `MicrosoftCalendarScopes.scope(editing:)` asks for `offline_access User.Read Calendars.Read` and adds `Calendars.ReadWrite` only when editing is true. `MicrosoftPKCE` builds the verifier, S256 challenge and state. `MicrosoftLoopbackCallback` listens on `127.0.0.1` with a configurable port and timeout and catches the redirect. `MicrosoftCalendarAuth` builds the authorization URL, exchanges the code, refreshes tokens with rotation, stores the token set in the existing `CredentialVault` under the account id and reads the profile address.

### Provider abstraction and account loop

`app/native/sources/native-app/calendar-client.swift` is new and carries the provenance line `// Veil source: Sources/Veil/CalendarClient.swift lines 24-303`. It holds `CalendarProvider`, `CalendarAccount`, `CalendarAccountCalendar`, `CalendarClientError`, `CalendarFetchError`, `CalendarEventResponse`, `CalendarEventGuest`, `CalendarEventDraft` with the Google body, the `CalendarEventEditingClient` protocol, `CalendarEventWriteTarget` and `CalendarAccountStore` in UserDefaults. `CalendarAccountLoop.fetch` skips disabled accounts, catches each account error into `errors`, keeps per-calendar errors from the account result and keeps the first event for each event id, then sorts by start time. `UnifiedCalendarEvent` gains the editing fields with defaults and the `microsoftCalendar` source and occurrence provider. `GoogleCalendarWriteClient` in `google-calendar-client.swift` mirrors the Graph write methods for Google and `GoogleCalendarAuthManager.scope(editing:)` adds `https://www.googleapis.com/auth/calendar.events` only when editing is true.

### Consent flag and calendar accounts in Settings

`app/native/sources/native-app/calendar-integration-views.swift` gains `CalendarWriteConsentStore` (per-account keys in UserDefaults, absent or false means off, with an in-memory form for fixtures), `CalendarAccountsPresentation` and `CalendarAccountsControl` with one row per Google or Microsoft account. Each row shows the account email, provider badge, include switch and a write access label of View only or Can edit events with an Allow editing or Turn off editing button. The header shows a Not configured badge and a clear Microsoft Graph not configured sentence when the client id is absent. `AppState` gains `calendarAccounts`, `calendarAccountWriteConsent` and `microsoftCalendarConfigured`, and `TranscriberController` gains the store properties and the refresh, enable and consent methods. `settings-view.swift` shows the control in the Calendars section on one line so the existing catalog anchor lines stay unchanged.

### Event editing views

`app/native/sources/native-app/calendar-event-editing.swift` is new and carries the provenance line `// Veil source: Sources/Veil/EventEditing.swift lines 14-474`. `CalendarEventEditorModel` holds the detail, edit and confirm-delete modes, the draft, the RSVP response and the busy and error state, and refuses every write with the consent message when not consented. `CalendarNewEventModel` holds the new-event draft and target picker. `CalendarEventPopover` draws the detail, guest list, RSVP controls, edit form and delete confirmation and `CalendarNewEventPopover` draws the new-event form on `TranscriberCard` with design tokens and shared components only. The views hide the editing and RSVP controls when consent is off and show a view-only note. `CalendarNewEventButton` hides when consent is off. No existing screen had a calendar event card popover host, so this phase provides the views and models for that host and tests them through the client.

### Tests and gate filters

- `app/native/tests/transcriber-tests/microsoft-calendar-client-tests.swift` (`MicrosoftCalendarClientTests`, 8 tests) covers the calendar list fixture, the paginated event fixture with guest, response, all-day and cancelled cases, per-calendar error collection and disabled calendars, write scope defaults and refusal, the Graph write round trip, the PKCE authorization URL, the loopback redirect with success and denied consent, and the token exchange and refresh against a local fake HTTP server.
- `app/native/tests/transcriber-tests/calendar-account-loop-tests.swift` (`CalendarAccountLoopTests`, 10 tests) covers a failing account, the same meeting across accounts, the event id collision keep-first rule, disabled accounts and per-calendar errors, consent store default off and persistence, write scope defaults for both providers, the editing UI hidden without consent, the detail, edit, delete confirm and RSVP round trip, the new-event round trip and the Google write client round trip with refusal.
- `scripts/fork.sh` registers `MicrosoftCalendarClientTests` and `CalendarAccountLoopTests` in `TEST_FILTERS`.
- `app/design-system/styles/veil-provenance.md` section 4 adds the four new ported files with their Veil source ranges.
- `app/feature-catalog/meeting-detection/google-calendar-account.md` and `app/feature-catalog/meetings-library/folder-browser.md` repoint two anchors whose source lines moved by one or thirteen lines, keeping the catalog violation count at the pre-existing 40.

### Renders

`28-settings-meetings` and `28-settings-meetings-full` were re-taken with the screenshot harness from fixture accounts in `SampleLibrary.calendarAccounts` (`jordan.vale@example.com` Google and `avery.quinn@example.com` Microsoft), so no picture shows a real account. The full page height moved from 2640 to 2860 to fit the new account card, the render test state description names the fixture Google and Microsoft account rows and their write consent controls, and both rows in `app/assets/screenshots/screens/index.md` carry the new state text and size. Both screenshot index `Head` lines point at the feature commit.
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How Was Delivered

By the DeepSeek worker in the veil lane clone on branch `veil`. Feature commit `d36e185f781d5c8e81e4a031f1153190f427bce2` with a body and the `Spec: system/010-app-fork-improvements/098-veil-port-calendar-accounts` trailer adds the four ported source files, the modified Google, controller, settings, state, sample library and core files, the two new test files, the provenance registry, the two catalog anchor lines and the re-taken renders. The closing records commit updates the packet docs, the screenshot index size and state rows, both index `Head` lines and the derived `description.json` and `graph-metadata.json`. Nothing was pushed, installed or launched.

The build ran with `TRANSCRIBER_FORK_CACHE=$HOME/Library/Caches/transcriber-fork-veil bash scripts/fork.sh build` at feature head `d36e185f` with the index `Head` lines pointed at that commit. Focused suites and both full gates ran through `~/transcriber-recovery/q061-work/bin/gate.sh` with `TRANSCRIBER_FORK_CACHE=$HOME/Library/Caches/transcriber-fork-recovery-app`. The render ran with the repo screenshot harness command, `TRANSCRIBER_SCREENSHOT_RENDER=1`, `CFFIXED_USER_HOME` set to a temporary home and `TRANSCRIBER_SCREENSHOT_ONLY=28-settings-meetings,28-settings-meetings-full`. Logs are under the gitignored `scratch/` folder of this packet.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions and Departures

| Decision | Why |
|----------|-----|
| Record the T002 discrepancy instead of claiming `R` section 6 names the Graph client id | `R` section 6 lists six operator decisions and omits the Graph registration. Q5 row 2 and `veil-provenance.md` section 2 name it, so the operator item stands and no client id is committed |
| Read the Graph client id from the `microsoftCalendarClientID` UserDefaults key with an empty default | The operator decision says credentials come from settings with an empty default and the feature shows a clear not-configured state. No settings field for a Graph client id exists in this packet, so the key is the setting storage and the state text names it |
| Give both write clients injectable transports and token providers, and test with fixture JSON and a local fake token server | The operator holds no Graph client id, the network is never needed in tests, and the test proves the real request URLs, headers, form bodies and response parsing |
| Make the account loop take a provider fetcher closure | The existing Google client owns its own sync logic and auth manager. The loop ports Veil's per-account loop shape over an injected fetcher so the dedupe, keep-first and error collection rules are tested directly |
| Keep editing views as models and views without wiring a new popover host into an existing screen | The app has no calendar event card popover host. The required visible change is the account list and consent UI in the Meetings settings tab. The editing views and models exist and their round trips are tested through the client |
| Fix `VeilProvenanceTests.liveTreeMatchesRegistry` path resolution with an alternate app folder lookup | The 097 test resolved `app/...` registry paths only against the repository root, which works in the local clone but not in the gate cache where the app folder is copied to `src/`. The registry keeps the recorded repository-root paths and the test now passes in both layouts |
| Repoint two feature catalog anchors | `google-calendar-client.swift` moved from line 93 to 107 after the new event fields and source case, and `storage-models.swift` `FolderMeetingRow` moved from 995 to 996 after the new occurrence provider case. Both catalog files now name the right lines and the catalog stays at 40 pre-existing violations |
| Use `TranscriberCard` for the editing popover chrome and untitled `TextField` under `transcriberField` | The design-system convention suite requires the shared card and field recipes. The first full gate caught the duplicated card recipe and the titled field, both fixed before the final gate runs |
| Report the real catalog baseline | The brief expects catalog violations equal to 1 for the agent-terminal row. At lane head the untouched baseline was 40 from the rebased anchor re-point in `e1653f51`. This packet left the count at 40 and changed no other catalog entry |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Focused new suites (`scratch/focused-build.log`) | `Test run with 18 tests in 2 suites passed`, `gate exit=0 seconds=58` at feature head `d36e185f` |
| Focused fix run (`scratch/focused2.log`) | `Test run with 59 tests in 9 suites passed`, `gate exit=0 seconds=106`, covering the two new suites plus `VeilProvenanceTests`, `DesignSystemConventionTests`, `UIPolishConventionTests`, `ForkBrandingTests`, `NativeDropdownGuardTests`, `SettingsSectionListTests` and `SettingsFormStyleTests` |
| Full gate run 1 (`scratch/gate1.log`) | `Test run with 3253 tests in 303 suites passed after 83.806 seconds`, `gate exit=0 seconds=190`, zero failures, head `d36e185f` |
| Full gate run 2 (`scratch/gate2.log`) | `Test run with 3253 tests in 303 suites passed after 63.773 seconds`, `gate exit=0 seconds=72`, zero failures, equal count to run 1 |
| Test count delta | 18 new tests in 2 new suites over the previous 3235 tests in 301 suites recorded by the phase 097 summary, with the count at 3253 tests in 303 suites |
| `fork.sh build` (`scratch/build.log`) | Starts `head=d36e185f781d5c8e81e4a031f1153190f427bce2`, passes the README image check, reaches the signed staging `ok` line for signature, bundle ID, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and ends `build exit=0` |
| Screenshot render (`scratch/render.log`) | `SCREENSHOT-RENDER wrote 2 pictures` for `28-settings-meetings` and `28-settings-meetings-full`, manifest state names the fixture Google and Microsoft account rows and write consent controls, sizes 940x640 and 940x2860, both stable |
| Screenshot set check | `python3 ~/transcriber-recovery/land/q094a/tools/check_set.py app/assets/screenshots` printed `pngs=252 linked=252 missing_links=0 unlinked=0`, `contact_sheet_images=252 contact_sheet_missing=0`, `blank=0` and `RESULT: PASS` |
| Feature catalog checker | `entries=280 anchors=1114 violations=40`, unchanged from the pre-existing baseline, with the two moved anchors repointed |
| Playbook checker | `scenarios=280 entries=280 violations=0`, unchanged |
| Convention checker | `files=1127 skipped=12 violations=0`, up from 1121 files because of the four new source files and two new test files, still zero violations |
| README images | `readme_images=15 missing=0 unlisted=0 moving=0 stale=0`, `RESULT: PASS` |
| Packet done-check (`scripts/done-check.sh`) | All five legs OK, `RESULT: PASS`, exit 0 on the closing head |
| `validate.sh --strict` on this packet | `Summary: Errors: 0  Warnings: 0`, `RESULT: PASSED` |
| Checks not run | No app install, no app launch, no VoiceOver or manual running-app check, and no push |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:evidence -->
## Evidence Paths

- `scratch/focused-build.log`: the 18-test focused run across `MicrosoftCalendarClientTests` and `CalendarAccountLoopTests`
- `scratch/focused2.log`: the 59-test fix run across the new suites and the convention, provenance, branding and settings suites
- `scratch/gate1.log`: full gate run 1 at `d36e185f`
- `scratch/gate2.log`: full gate run 2 at `d36e185f`, equal count to run 1
- `scratch/build.log`: `fork.sh build` log with the head line and the signed staging `ok` line
- `scratch/render.log`: screenshot harness log for `28-settings-meetings` and `28-settings-meetings-full`
<!-- /ANCHOR:evidence -->

---

<!-- ANCHOR:limitations -->
## Known Limitations and Operator Items

1. **Written licence grant**: the Veil source has no `LICENSE` file. The owner permission of 2026-12-17 is recorded in `app/design-system/styles/veil-provenance.md`, but a written licence grant from the Veil owner is required before any push of ported code. This is the operator's.
2. **Microsoft Graph client id**: the operator registers the Microsoft Graph app as a public client with PKCE loopback, delegated scopes only, and sets the client id for the `microsoftCalendarClientID` setting. With the empty default the feature shows its not-configured state and the tests use fixtures. No client id or key is committed.
3. **Google and Microsoft consent screen changes**: enabling optional write scopes per account in a live app needs the Google and Microsoft consent screen configuration for the operator's OAuth apps.
4. **Manual app check**: verify in the running app that the Calendars section of Settings, Meetings tab, shows the account rows with the include switch and the Allow editing consent step, and that macOS grants Calendar access as before. The fixture renders cover the screen drawing, not a running-app interaction.
5. **Push go-ahead**: all commits are local on branch `veil`. Nothing was pushed, installed or launched.
6. **Pre-existing documentation baselines**: the catalog anchor count is 40 at lane head, not the 1 the brief expects, from the rebased anchor re-point in `e1653f51`. The playbook, convention and README image checks pass at their baselines.
7. **Editing popover host**: the detail, edit, delete confirm, RSVP and new-event views exist with their models and round-trip tests, while the app has no calendar event card popover host yet and the only visible screen change this phase is the calendar account list and consent UI in Settings.
<!-- /ANCHOR:limitations -->

---
