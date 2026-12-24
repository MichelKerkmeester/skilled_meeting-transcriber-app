---
title: "Feature Specification: Phase 098: veil-port-calendar-accounts"
description: "Calendar accounts beyond the one Google account: Microsoft Graph read, a multi-account model with dedupe, optional write scopes behind consent and the event editing popovers, on top of the EventKit read we already have."
trigger_phrases:
  - "veil port calendar accounts"
  - "phase 098 veil port calendar accounts"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 098: veil-port-calendar-accounts

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1, port phase 2 of the 086 Veil research |
| **Status** | Done: closed on 2026-12-19 in the veil lane, the operator-held Microsoft Graph client id and manual checks in the running app deferred to the operator |
| **Created** | 2026-12-18 |
| **Branch** | `veil` in the lane clone, no push |
| **Parent Spec** | ../spec.md |
| **Phase** | 098 |
| **Predecessor** | 097-veil-port-foundation |
| **Successor** | 099-veil-port-theme-engine |
| **Handoff Criteria** | The phase builds on its own lane, the focused suites and two full gate runs pass at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`. |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 098** of the app fork improvements specification, port phase 2 of the Veil port planned in `../086-veil-feature-port/research/research.md` section Q5.

**Scope Boundary**: the calendar clients, the account model, the consent flag and the editing views under `S/`, plus their tests. It changes no meeting content and no overlay placement.

**Dependencies**:
- 097-veil-port-foundation tokens and provenance
- The operator-held Graph client id, outside this packet
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`

**Deliverables**:
- A Microsoft Graph read client beside `S/google-calendar-client.swift`, with the delegated scopes `User.Read`, `Calendars.Read` and `offline_access`
- A multi-account model that loops every enabled account, collects per-account errors instead of throwing and dedupes the same meeting across accounts
- Optional write scopes (`calendar.events` for Google, `Calendars.ReadWrite` for Graph) behind an explicit per-account consent step, off by default
- Event editing popovers: detail, edit, confirm delete, RSVP and the new-event form
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
Our app reads the Mac calendars through EventKit and one Google account. Veil reads Google, Microsoft Graph and Mac calendars across many accounts at once, dedupes the same meeting across accounts, collects per-account errors instead of throwing, and can edit events back through optional write scopes. Porting that shape means a provider abstraction and a consent step, or every account after the first fails silently.

### Purpose
Give the scheduler a multi-account event source on Veil's proven shape, with write access off until the operator consents per account.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
Our calendar read today: EventKit import at app/native/sources/native-app/calendar-monitor.swift:6 and one Google account through google-calendar-client.swift.
Veil providers: google, microsoft, apple at Veil/Sources/Veil/GoogleAuth.swift:24.
Veil Graph scopes: Calendars.Read and Calendars.ReadWrite at Veil/Sources/Veil/MicrosoftAuth.swift:8-16.
Veil fetch loops every account and dedupes by event id at Veil/Sources/Veil/CalendarClient.swift:38-58.
Veil event editing: EventPopover modes at Veil/Sources/Veil/EventEditing.swift:14-474.
No Microsoft Graph code exists under app/native/sources (rg verified 2026-12-18).
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
1. A Microsoft Graph read client beside `S/google-calendar-client.swift`, with the delegated scopes `User.Read`, `Calendars.Read` and `offline_access`
2. A multi-account model that loops every enabled account, collects per-account errors instead of throwing and dedupes the same meeting across accounts
3. Optional write scopes (`calendar.events` for Google, `Calendars.ReadWrite` for Graph) behind an explicit per-account consent step, off by default
4. Event editing popovers: detail, edit, confirm delete, RSVP and the new-event form

### Out of Scope
- The Graph app registration itself. The operator holds the client id
- Any change to the meeting-now overlay placement decided in 064
- Write scopes enabled by default. They stay off until consent

### Files to Change

Path note: `S` is `app/native/sources/native-app/`, `C` is `app/native/sources/transcriber-cli/`, `T` is `app/native/tests/transcriber-tests/` and `D` is `app/design-system/`.

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `S/microsoft-calendar-client.swift` | New | The Graph read client, on `Veil/Sources/Veil/GraphCalendarClient.swift:6` |
| `S/microsoft-calendar-auth.swift` | New | The PKCE loopback auth, on `Veil/Sources/Veil/MicrosoftAuth.swift:8-16` |
| `S/calendar-client.swift` | New | The provider abstraction and account loop, on `Veil/Sources/Veil/CalendarClient.swift:25-58` |
| `S/calendar-event-editing.swift` | New | The editing popovers, on `Veil/Sources/Veil/EventEditing.swift:7-474` |
| `S/calendar-integration-views.swift` | Modify | The account list and the consent UI |
| `T/microsoft-calendar-client-tests.swift` | New | Fixture JSON fetch tests |
| `T/calendar-account-loop-tests.swift` | New | Dedupe and per-account error tests |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | A Microsoft Graph read client exists | Fixture JSON tests pass for calendar list and event fetch |
| REQ-002 | The account loop dedupes and collects per-account errors | A failing account does not fail the fetch, and the same meeting appears once |
| REQ-003 | Write scopes stay off behind consent | With consent off, no write scope is requested and the editing UI stays hidden |
| REQ-004 | The event editing popovers exist | Detail, edit, delete confirm, RSVP and new-event forms round-trip through the client |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The Graph read works against fixture JSON and the account loop dedupes with per-account errors collected.
- **SC-002**: Write scopes stay off without consent and the refusal tests pass.
- **SC-003**: The full gate runs twice at normal priority, `fork.sh build` prints `ok` and `validate.sh --strict` on this packet prints `RESULT: PASSED`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Graph app registration needs an operator-held client id | No live Graph fetch without it | Fixture tests carry the phase until the id arrives |
| Risk | Write scopes need Google and Microsoft consent screen changes | A scope request can fail consent | Keep write scopes off by default and ask per account |
| Risk | Dedupe by event id can merge distinct meetings | The wrong meeting shows | Keep Veil's keep-first rule and test the collision case |
| Dependency | The foundation tokens from 097 | New views draw on our roles | Land 097 first |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- The operator registers the Graph app and holds the client id. Recommended: delegated scopes only, public client, PKCE loopback as Veil does at `Veil/Sources/Veil/MicrosoftAuth.swift:8-16`. Still an operator item: the client id is read from the `microsoftCalendarClientID` setting with an empty default, the feature shows its not-configured state, and no client id is committed.
- Resolved on 2026-12-19: event editing landed in this phase behind the per-account consent flag, off by default. The detail, edit, confirm delete, RSVP and new-event views live in `app/native/sources/native-app/calendar-event-editing.swift` with round-trip tests through the client.
<!-- /ANCHOR:questions -->

---
