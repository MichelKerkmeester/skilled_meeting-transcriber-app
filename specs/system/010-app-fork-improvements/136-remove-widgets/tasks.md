---
title: "Tasks: Remove the Widgets feature with its code and stored data"
description: "Tasks for the removal of Widgets and the one-time purge of its settings."
trigger_phrases:
  - "remove widgets tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Remove the Widgets feature with its code and stored data

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |
| `[P]` | Parallelizable |
| `[B]` | Blocked |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`. When `spec.md` declares a Watch Set, a `[x]` task appends `[VERIFIED_AT:<sha>]` naming the commit its Verify ran at, plus `:<digest12>` copied from the `expected_digest` detail EVIDENCE_STATE_FINGERPRINT prints with `--digests`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [ ] T001 Read every user of the shared parts on the joined head (`app/native/sources/native-app/widgets/`). Verify: `rg -il widget app/native/sources` lists the files and each one is named in the commit plan.
- [ ] T002 Drop the open widget repairs of design round 14 (`specs/system/010-app-fork-improvements/129-design-rereview/`). Verify: no build brief names a widget.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Delete the Widgets folder and its five test files (`app/native/sources/native-app/widgets/`). Verify: `git ls-files app/native/sources/native-app/widgets` prints nothing.
- [ ] T004 Remove the page, sidebar row, controller calls and app state (`app/native/sources/native-app/app-state.swift`). Verify: `rg -n -i widget app/native/sources/native-app/app-state.swift` prints nothing.
- [ ] T005 Remove the editor, its overhang and its search entry (`app/native/sources/native-app/settings-view.swift`). Verify: `rg -n -i widget app/native/sources/native-app/settings-view.swift` prints nothing.
- [ ] T006 Delete the Bluetooth code, panel, suite and permission text (`app/native/sources/native-app/bluetooth-audio.swift`). Verify: `rg -n BluetoothAudio app/native` prints nothing.
- [ ] T007 Cut music down to what the notice uses (`app/native/sources/native-app/music-control.swift`). Verify: the overlay sounds suite prints `issues 0`.
- [ ] T008 Delete the four settings once and keep them out of the library copy (`app/native/sources/transcriber-core/retired-feature-cleanup.swift`). Verify: the purge and migration suites print `issues 0`.
- [ ] T009 Remove the page from the command line tool (`app/native/sources/transcriber-cli/ui-command.swift`). Verify: `rg -n widgets app/native/sources/transcriber-cli` prints nothing.
- [ ] T010 Remove the test filters (`scripts/gate-config.sh`). Verify: `app/scripts/test_ci_test_shards.sh` exits 0.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [ ] T011 Compile the app and run the suites of the changed files (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`.
- [ ] T012 Start the build once on a made-up copy of the settings (`scratch/`). Verify: the four settings are gone and a second start changes nothing.
- [ ] T013 Draw the sidebar and Appearance at 100 and 150 percent and look at them (`app/assets/screenshots/`). Verify: neither shows Widgets.
- [ ] T014 Update catalog, playbook, design system, notices, README, ROADMAP, both skills and changelog (`app/`). Verify: all checkers print `violations=0`.
- [ ] T015 Mark packets 101 and 106 as removed by the operator and keep their history (`specs/system/010-app-fork-improvements/101-veil-port-widget-system/spec.md`). Verify: both name `136-remove-widgets`.
- [ ] T016 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]`
- [ ] No `[B]` blocked tasks remaining
- [ ] Manual verification passed
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: `spec.md` section 4
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: `plan.md` section 3
- [ ] CHK-003 [P1] The pause is lifted and round 14 is joined
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-010 [P0] `scripts/checks/convention_check.py app` prints `violations=0`
- [ ] CHK-011 [P0] The compile log holds no error
- [ ] CHK-012 [P1] Comments explain the durable why and name no packet or task
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-020 [P0] The suites of the changed files print `issues 0`
- [ ] CHK-021 [P0] The purge tests use made-up settings only, never those of the app
- [ ] CHK-022 [P1] A second launch and an earlier library are tested
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] The purge removes exactly four named settings
- [ ] CHK-031 [P0] Its log never prints the city or a layout
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P0] The changelog says the stored layout and city are deleted for good
- [ ] CHK-041 [P1] Catalog, playbook, skills, README and ROADMAP name no widget as a feature
- [ ] CHK-042 [P1] No private name or title stands in a tracked file or picture
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-050 [P1] Logs and trial pictures live outside the tracked tree
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|---|---|---|
| P0 Items | 9 | 2/9 |
| P1 Items | 6 | 0/6 |
| P2 Items | 0 | 0/0 |

**Verification Date**: not verified, planned on 2026-12-25
<!-- /ANCHOR:summary -->

---
