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

- [x] T001 Read every user of the shared parts on the joined head (`app/native/sources/native-app/widgets/`). Verify: `rg -il widget app/native/sources` lists the files and each one is named in the commit plan. Evidence: `git grep -il widget -- app/native/sources` names two files, the purge and its call in `controller.swift` [VERIFIED_AT:e1f0e2e30:baea905b8def]
- [x] T002 Drop the open widget repairs of design round 14 (`specs/system/010-app-fork-improvements/129-design-rereview/`). Verify: no build brief names a widget. Evidence: no open repair of round 14 names a widget, the last ones left with the pages [VERIFIED_AT:e1f0e2e30:c3ef06b4e0fc]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Delete the Widgets folder and its five test files (`app/native/sources/native-app/widgets/`). Verify: `git ls-files app/native/sources/native-app/widgets` prints nothing. Evidence: `git ls-files app/native/sources/native-app/widgets` prints nothing [VERIFIED_AT:e1f0e2e30:9ccd8b5e6593]
- [x] T004 Remove the page, sidebar row, controller calls and app state (`app/native/sources/native-app/app-state.swift`). Verify: `rg -n -i widget app/native/sources/native-app/app-state.swift` prints nothing. Evidence: `rg -n -i widget app/native/sources/native-app/app-state.swift` prints nothing [VERIFIED_AT:e1f0e2e30:6c72c875c872]
- [x] T005 Remove the editor, its overhang and its search entry (`app/native/sources/native-app/settings-view.swift`). Verify: `rg -n -i widget app/native/sources/native-app/settings-view.swift` prints nothing. Evidence: `rg -n -i widget app/native/sources/native-app/settings-view.swift` prints nothing [VERIFIED_AT:e1f0e2e30:cdab65aca271]
- [x] T006 Delete the Bluetooth code, panel, suite and permission text (`app/native/sources/native-app/bluetooth-audio.swift`). Verify: `rg -n BluetoothAudio app/native` prints nothing. Evidence: `rg -n BluetoothAudio app/native` prints nothing [VERIFIED_AT:e1f0e2e30:ef6085b070e8]
- [x] T007 Cut music down to what the notice uses (`app/native/sources/native-app/music-control.swift`). Verify: the overlay sounds suite prints `issues 0`. Evidence: the overlay sounds and music control suites print `issues 0` [VERIFIED_AT:e1f0e2e30:63bf234ee118]
- [x] T008 Delete the four settings once and keep them out of the library copy (`app/native/sources/transcriber-core/retired-feature-cleanup.swift`). Verify: the purge and migration suites print `issues 0`. Evidence: `RetiredFeatureCleanupTests` and `IdentityMigrationTests` print `issues 0` [VERIFIED_AT:e1f0e2e30:a4a23daf3180]
- [x] T009 Remove the page from the command line tool (`app/native/sources/transcriber-cli/ui-command.swift`). Verify: `rg -n widgets app/native/sources/transcriber-cli` prints nothing. Evidence: `rg -n widgets app/native/sources/transcriber-cli` prints nothing [VERIFIED_AT:e1f0e2e30:cb2691ef65f3]
- [x] T010 Remove the test filters (`scripts/gate-config.sh`). Verify: `app/scripts/test_ci_test_shards.sh` exits 0. Evidence: `app/scripts/test_ci_test_shards.sh` exits 0 [VERIFIED_AT:e1f0e2e30:7555c0ba2dda]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T011 Compile the app and run the suites of the changed files (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`. Evidence: the app compiles and the suites of the changed files print `issues 0` [VERIFIED_AT:e1f0e2e30:ad863555e6cc]
- [x] T012 Run the purge twice on a made-up copy of the settings, by its test suite and not by a start of the app (`app/native/tests/`). Verify: the four settings are gone and a second start changes nothing. Evidence: no real start was made, because it opens windows on the operator's screen. The purge suite runs the same code on made-up settings: the four are gone, look-alikes stay and a second run changes nothing. The next install is the first real run [VERIFIED_AT:e1f0e2e30:694466c7fcdc]
- [x] T013 Draw the sidebar and Appearance at 100 and 150 percent and look at them (`app/assets/screenshots/`). Verify: neither shows Widgets. Evidence: pictures 23z and 29 at 100 and 150 percent were looked at, neither shows Widgets [VERIFIED_AT:e1f0e2e30:c0dd29eeb5d5]
- [x] T014 Update catalog, playbook, design system, notices, README, ROADMAP, both skills and changelog (`app/`). Verify: all checkers print `violations=0`. Evidence: convention, catalog and playbook checkers print `violations=0` [VERIFIED_AT:e1f0e2e30:aa64c31fae71]
- [x] T015 Mark packets 101 and 106 as removed by the operator and keep their history (`specs/system/010-app-fork-improvements/101-veil-port-widget-system/spec.md`). Verify: both name `136-remove-widgets`. Evidence: both `spec.md` files name `136-remove-widgets` [VERIFIED_AT:e1f0e2e30:a0f8ba600f0f]
- [x] T016 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`. Evidence: `validate.sh --strict --quiet` prints `RESULT: PASSED` [VERIFIED_AT:e1f0e2e30:60e26f4bea2d]
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed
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

- [x] CHK-001 [P0] Requirements documented in spec.md. Evidence: `spec.md` section 4 [VERIFIED_AT:e1f0e2e30:4305ae0d1043]
- [x] CHK-002 [P0] Technical approach defined in plan.md. Evidence: `plan.md` section 3 [VERIFIED_AT:e1f0e2e30:7bb592508282]
- [x] CHK-003 [P1] The pause is lifted and round 14 is joined Evidence: the operator lifted the pause on 2026-12-25 and the round stands on the same branch [VERIFIED_AT:e1f0e2e30:48b4c54ec109]
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `scripts/checks/convention_check.py app` prints `violations=0` Evidence: it prints `violations=0` [VERIFIED_AT:e1f0e2e30:691e42b07796]
- [x] CHK-011 [P0] The compile log holds no error Evidence: the compile ends with `exit=0` [VERIFIED_AT:e1f0e2e30:dbca04b06cf5]
- [x] CHK-012 [P1] Comments explain the durable why and name no packet or task Evidence: the convention checker reads every changed file [VERIFIED_AT:e1f0e2e30:88b98a5836b1]
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] The suites of the changed files print `issues 0` Evidence: the test run named in the verification table [VERIFIED_AT:e1f0e2e30:d0c4c2c67525]
- [x] CHK-021 [P0] The purge tests use made-up settings only, never those of the app Evidence: each test makes a settings store of its own [VERIFIED_AT:e1f0e2e30:04eb3d9d23dd]
- [x] CHK-022 [P1] A second launch and an earlier library are tested Evidence: both are tests of the purge and migration suites [VERIFIED_AT:e1f0e2e30:082dd578072a]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] The purge removes exactly four named settings Evidence: `widgetsPreferenceKeys` holds four names and the test compares what is left [VERIFIED_AT:e1f0e2e30:36c271ea1e23]
- [x] CHK-031 [P0] Its log never prints the city or a layout Evidence: the log line holds the name of a setting and never its value [VERIFIED_AT:e1f0e2e30:a39aa2ac00bd]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P0] The changelog says the stored layout and city are deleted for good Evidence: `app/changelog/v0.1.1.0.md` says it in the entry on Widgets [VERIFIED_AT:e1f0e2e30:106aef17a7d9]
- [x] CHK-041 [P1] Catalog, playbook, skills, README and ROADMAP name no widget as a feature Evidence: the word is left only as the accessibility term and as a retired scenario number [VERIFIED_AT:e1f0e2e30:232c7f6add0f]
- [x] CHK-042 [P1] No private name or title stands in a tracked file or picture Evidence: the pictures use the made-up library [VERIFIED_AT:e1f0e2e30:96868a3c0a0b]
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Logs and trial pictures live outside the tracked tree Evidence: they stand in the recovery folder outside the repository [VERIFIED_AT:e1f0e2e30:d8f702358f37]
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|---|---|---|
| P0 Items | 9 | 9/9 |
| P1 Items | 6 | 6/6 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-25
<!-- /ANCHOR:summary -->

---
