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

`S` is `app/muesli-native/sources/muesli-native-app/`. `C` is `app/muesli-native/sources/muesli-cli/`. `T` is `app/muesli-native/tests/muesli-tests/`. `D` is `app/design-system/`. `R` is `specs/system/010-app-fork-improvements/086-veil-feature-port/research/research.md`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [ ] T001 Confirm every path and line named in `spec.md` and `R` with `rg` before editing (`S/`, `T/`). Verify: each cited file and line resolves in this tree and in the Veil tree.
- [ ] T002 Confirm the Graph client id situation with the operator record. Verify: `R` section 6 names the registration as an operator item and no client id is committed.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Add the Graph read client at `S/microsoft-calendar-client.swift` with fixture JSON tests at `T/microsoft-calendar-client-tests.swift`. Verify: `swift test --filter MicrosoftCalendarClientTests` passes.
- [ ] T004 Add the PKCE loopback auth at `S/microsoft-calendar-auth.swift`. Verify: the auth tests cover the loopback redirect and the token exchange with a fake server.
- [ ] T005 Add the account loop at `S/calendar-client.swift` with dedupe and per-account error collection, plus tests at `T/calendar-account-loop-tests.swift`. Verify: a failing account does not fail the fetch and the same meeting appears once.
- [ ] T006 Add the per-account consent flag with write scopes off by default, plus refusal tests. Verify: with consent off, no write scope is requested and the editing UI stays hidden.
- [ ] T007 Add the editing popovers at `S/calendar-event-editing.swift` with round-trip tests. Verify: detail, edit, delete confirm, RSVP and new-event forms round-trip through the client.
- [ ] T008 Register the new suites in TEST_FILTERS in `scripts/fork.sh` per D3. Verify: `rg` prints both suite names inside the filter list.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T009 Run the focused suites, then the full gate twice at normal priority. Verify: both logs end `gate exit=0`.
- [ ] T010 Run `bash scripts/fork.sh build`. Verify: the last line reads `ok`.
- [ ] T011 Re-take the calendar settings renders with the screenshot harness. Verify: the render log names the new account rows.
- [ ] T012 Record the result in `implementation-summary.md` and run `validate.sh --strict` on this packet. Verify: it prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed, or its deferral recorded with the operator
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Research**: See `R`, the 086 Veil port research this phase plans
<!-- /ANCHOR:cross-refs -->

---
