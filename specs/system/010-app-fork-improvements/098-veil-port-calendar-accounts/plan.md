---
title: "Implementation Plan: Phase 098: veil-port-calendar-accounts"
description: "Add a Microsoft Graph read client, a multi-account loop with dedupe and per-account errors, write scopes that stay off until consent, and the event editing popovers, beside the EventKit and Google reads we have."
trigger_phrases:
  - "veil port calendar accounts plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 098: veil-port-calendar-accounts

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 5.9, SwiftUI, AppKit |
| **Storage** | Account tokens in the existing credential store, per-account consent flags in UserDefaults |
| **Testing** | Swift Testing via `swift test` and the fork gate |

### Overview
This phase adds a Microsoft Graph read client beside our Google client, on Veil's provider shape at `Veil/Sources/Veil/CalendarClient.swift:25-58`. The account loop fetches every enabled account, collects per-account errors and dedupes by event id. Write scopes stay off behind a per-account consent flag, and the editing popovers from `Veil/Sources/Veil/EventEditing.swift:7-474` render only for consented accounts. Fixture JSON tests carry the phase until the operator-held Graph client id arrives.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met. Evidence: REQ-001 to REQ-004 are covered by `MicrosoftCalendarClientTests` and `CalendarAccountLoopTests`, recorded in `implementation-summary.md` Verification.
- [x] The focused suites pass and the full gate runs twice at normal priority, ending `gate exit=0`. Evidence: `scratch/focused2.log` reports 59 tests in 9 suites passed and `gate exit=0`, and `scratch/gate1.log` and `scratch/gate2.log` each report 3253 tests in 303 suites passed and `gate exit=0`.
- [x] `fork.sh build` ends with `ok`. Evidence: `scratch/build.log` starts `head=d36e185f781d5c8e81e4a031f1153190f427bce2` and ends with the signed staging `ok` line and `build exit=0`.
- [x] Docs updated (spec/plan/tasks and `implementation-summary.md`) and `validate.sh --strict` prints `RESULT: PASSED`. Evidence: the closing records commit and the strict validator run recorded in `implementation-summary.md`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Provider abstraction over account loops, with write access behind an explicit consent flag

### Key Components
- **Graph read client**: `S/microsoft-calendar-client.swift`, new, on `Veil/Sources/Veil/GraphCalendarClient.swift:6`.
- **Graph auth**: `S/microsoft-calendar-auth.swift`, new, PKCE loopback on `Veil/Sources/Veil/MicrosoftAuth.swift:8-16`.
- **Account loop**: `S/calendar-client.swift`, new, on `Veil/Sources/Veil/CalendarClient.swift:38-58`.
- **Editing popovers**: `S/calendar-event-editing.swift`, new, on `Veil/Sources/Veil/EventEditing.swift:14-474`.
- **Consent flag**: per-account storage in `S/calendar-integration-views.swift`, off by default.

### Data Flow
The scheduler asks the account loop for events in a range. The loop fetches every enabled account, collects per-account errors and dedupes by event id, keep first. Editing goes back through the same client only when the account consented to write scopes.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Provider fetch tests with fixture JSON, account dedupe tests, edit-scope refusal tests, then the full gate twice at normal priority. Calendar settings renders re-taken with the screenshot harness. No tests were run for this planning packet. Build run: `scratch/focused2.log` passed 59 tests in 9 suites, both gate logs report 3253 tests in 303 suites passed, `scripts/fork.sh build` printed its `ok` line, the render log `scratch/render.log` wrote `28-settings-meetings` and `28-settings-meetings-full` with the new account rows, and `check_set.py` printed `RESULT: PASS`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

- 097-veil-port-foundation tokens and provenance
- The operator-held Graph client id, outside this packet
- D3 of `goal.md`: any new suite gets its filter in `scripts/fork.sh`
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Trigger: a broken calendar fetch or a consent prompt at launch. Revert the packet commit. Write scopes stay off, so no remote data changes.
<!-- /ANCHOR:rollback -->

---
