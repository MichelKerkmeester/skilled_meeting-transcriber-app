---
title: "Tasks: Phase 098: veil-port-calendar-accounts"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "veil port calendar accounts tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 098: veil-port-calendar-accounts

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`S` is `app/native/sources/native-app/`. `C` is `app/native/sources/transcriber-cli/`. `T` is `app/native/tests/transcriber-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree. Evidence: `rg` and `sed` resolved `app/native/sources/native-app/calendar-monitor.swift:6`, `Veil/Sources/Veil/GoogleAuth.swift:24`, `Veil/Sources/Veil/MicrosoftAuth.swift:8-16`, `Veil/Sources/Veil/CalendarClient.swift:38-58` and `Veil/Sources/Veil/EventEditing.swift:14-474` in the external read-only `veil-main` tree. The popover and new-event form end at line 474 and the header button follows to line 489.
- [x] T002 Confirm the Graph client id situation with the operator record. Verify: `R` section 6 names the registration as an operator item and no client id is committed. Evidence: the registration is recorded as an operator item in `R` Q5 row 2 and in `app/design-system/styles/veil-provenance.md` section 2, and no client id is committed. Departure: `R` section 6 lists six operator decisions and does not repeat the Graph client id item, although Q5 row 2 does. `MicrosoftCalendarAuthSettings` reads the id from the `microsoftCalendarClientID` setting with an empty default, the not-configured state is shown, and the fixture tests use no real id.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add the Graph read client at `S/microsoft-calendar-client.swift` with fixture JSON tests at `T/microsoft-calendar-client-tests.swift`. Verify: `swift test --filter MicrosoftCalendarClientTests` passes. Evidence: `MicrosoftCalendarClient` reads the calendar list and paginated calendarView event fixtures through an injected transport, maps guests, responses, all-day events, links and cancellable writes, and `MicrosoftCalendarClientTests` passed in `scratch/focused-build.log` and `scratch/focused2.log`. The source carries the provenance line `// Veil source: Sources/Veil/GraphCalendarClient.swift lines 6-347`.
- [x] T004 Add the PKCE loopback auth at `S/microsoft-calendar-auth.swift`. Verify: the auth tests cover the loopback redirect and the token exchange with a fake server. Evidence: `MicrosoftPKCE` builds the S256 challenge, the authorization URL test checks the read-only scope set, `loopbackCallbackHandlesRedirect` starts the real `MicrosoftLoopbackCallback` listener and checks the code and denied consent paths, and `tokenExchangeWithFakeServer` runs the exchange and refresh against a local `NWListener` fake token server and asserts the form fields and rotated refresh token. The source carries the provenance line `// Veil source: Sources/Veil/MicrosoftAuth.swift lines 8-131`.
- [x] T005 Add the account loop at `S/calendar-client.swift` with dedupe and per-account error collection, plus tests at `T/calendar-account-loop-tests.swift`. Verify: a failing account does not fail the fetch and the same meeting appears once. Evidence: `CalendarAccountLoop` loops enabled accounts, collects thrown and per-calendar errors and keeps the first event id. `failingAccountDoesNotFailFetch`, `sameMeetingAcrossAccountsAppearsOnce`, `collisionCaseKeepsFirstCopy` and `disabledAccountAndPerCalendarErrors` passed. The source carries the provenance line `// Veil source: Sources/Veil/CalendarClient.swift lines 24-303`.
- [x] T006 Add the per-account consent flag with write scopes off by default, plus refusal tests. Verify: with consent off, no write scope is requested and the editing UI stays hidden. Evidence: `CalendarWriteConsentStore` reads absent keys as false, `GoogleCalendarAuthManager.scope(editing:)` and `MicrosoftCalendarScopes.scope(editing:)` exclude the write scopes when editing is false, `CalendarAccountsControl` shows the account rows and the Microsoft not-configured state in the Meetings settings tab, and both write clients and the editing models refuse without consent. `writeScopesStayOffWithoutConsent`, `consentStoreDefaultsOff` and `editingUIHiddenWithoutConsent` passed.
- [x] T007 Add the editing popovers at `S/calendar-event-editing.swift` with round-trip tests. Verify: detail, edit, delete confirm, RSVP and new-event forms round-trip through the client. Evidence: `CalendarEventPopover` and `CalendarNewEventPopover` render detail, edit, confirm delete, RSVP and new-event forms on `TranscriberCard` with design-system tokens. `editingPopoverRoundTripsThroughClient`, `newEventFormRoundTripsThroughClient` and `googleWriteClientRoundTrips` pass, and `writeOperationsRoundTripWithConsent` covers the Graph write bodies. The source carries the provenance line `// Veil source: Sources/Veil/EventEditing.swift lines 14-474`.
- [x] T008 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints both suite names inside the filter list. Evidence: `scripts/fork.sh` `TEST_FILTERS` lists `MicrosoftCalendarClientTests` and `CalendarAccountLoopTests` after `DesignTokenRoleTests`, and both full gate logs ran them for 18 tests in 2 suites.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`. Evidence: `scratch/focused-build.log` reports 18 tests in 2 suites passed for the new suites and `scratch/focused2.log` reports 59 tests in 9 suites passed with `gate exit=0 seconds=106`, `scratch/gate1.log` reports `Test run with 3253 tests in 303 suites passed` and `gate exit=0 seconds=190`, and `scratch/gate2.log` reports the same 3253 tests in 303 suites passed and `gate exit=0 seconds=72`.
- [x] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`. Evidence: `scratch/build.log` starts `head=d36e185f781d5c8e81e4a031f1153190f427bce2`, reaches the signed staging `ok` line for signature, bundle ID, no update feed, LocalVQE, fork settings, fork markers and Shortcuts metadata, and ends `build exit=0`.
- [x] T011 Re-take the calendar settings renders with the screenshot harness. Verify: the render log names the new account rows. Evidence: `scratch/render.log` reports `SCREENSHOT-RENDER wrote 2 pictures` for `28-settings-meetings` and `28-settings-meetings-full`, whose manifest state names the fixture Google and Microsoft account rows and their write consent controls. The full page is 940x2860 and both index rows carry the new state text. `python3 ~/transcriber-recovery/land/q094a/tools/check_set.py app/assets/screenshots` printed `pngs=252 linked=252` and `RESULT: PASS`.
- [x] T012 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`. Evidence: `implementation-summary.md` records the build, focused, render, gate and validator results. The final strict validator run printed `Summary: Errors: 0  Warnings: 0` and `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]` Evidence: T001 to T012 carry `[x]` and their own evidence above.
- [x] No `[B]` blocked tasks remaining Evidence: no task carries `[B]`.
- [x] Manual verification passed, or its deferral recorded with the operator Evidence: the calendar settings render was re-taken with fixture accounts, and manual checks in the running app, the operator-held Microsoft Graph client id and the written licence grant from the Veil owner before any push are recorded as operator items in `implementation-summary.md`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
