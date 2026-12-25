---
title: "Tasks: Manage meeting folders from the command line"
description: "Tasks for the folders commands."
trigger_phrases:
  - "cli meeting folders tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Manage meeting folders from the command line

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

- [x] T001 List every text that forbids folder changes and every writer of the order (`AGENTS.md`). Verify: the list stands in the build summary. [VERIFIED_AT:0ed9ccdfa:7b728bd4c2f5]
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T002 Add the checks and one-transaction writes (`app/native/sources/transcriber-core/dictation-store.swift`). Verify: the store tests print `issues 0`. Evidence: `FoldersCommandTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:363840f143e6]
- [x] T003 Add list, create, rename, move and file (`app/native/sources/transcriber-cli/folders-command.swift`). Verify: the command tests print `issues 0`. Evidence: `FoldersCommandTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:f99b96579076]
- [x] T004 Add delete with its list and confirmation (`app/native/sources/transcriber-cli/folders-command.swift`). Verify: the delete tests print `issues 0`. Evidence: `FoldersCommandTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:819563f7ab9b]
- [x] T005 Add reorder with backup and read back (`app/native/sources/transcriber-cli/folders-command.swift`). Verify: the order tests print `issues 0`. Evidence: `FoldersCommandTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:bdd8b8e000fe]
- [x] T006 Add the notice and the relay of the app (`app/native/sources/native-app/`). Verify: the relay tests print `issues 0`. Evidence: `FoldersCommandTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:f11c8620d27f]
- [x] T007 Add the warning for filing rules (`app/native/sources/transcriber-cli/folders-command.swift`). Verify: the warning test prints `issues 0`. Evidence: `FoldersCommandTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:2ada72ffdced]
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Write the suite and put it into the gate and a shard (`app/native/tests/transcriber-tests/folders-command-tests.swift`). Verify: `app/scripts/test_ci_test_shards.sh` exits 0. [VERIFIED_AT:e1f0e2e30:9035dc70832e]
- [x] T009 Compile and run the folder, speaker, dictionary and command line suites (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`. Evidence: folder, speaker, dictionary and command line suites print `issues 0` [VERIFIED_AT:e1f0e2e30:b6fc2548510f]
- [x] T010 Run each command once on a made-up library (`app/native/sources/transcriber-cli/`). Verify: the answers stand in the summary. Evidence: the run on a made-up library ends with `PASS`, the answers stand in `implementation-summary.md` [VERIFIED_AT:e1f0e2e30:b5e46486135d]
- [x] T011 Update rules, skills, catalog, playbook and changelog (`AGENTS.md`). Verify: all checkers print `violations=0`. Evidence: the checkers print `violations=0` [VERIFIED_AT:e1f0e2e30:61e0dcd47458]
- [x] T012 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`. Evidence: `validate.sh --strict --quiet` prints `RESULT: PASSED` [VERIFIED_AT:e1f0e2e30:46593d96a5a3]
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

- [x] CHK-020 [P0] The folder, speaker and dictionary suites and the new suite print `issues 0` Evidence: the run named in the verification table [VERIFIED_AT:e1f0e2e30:37cf97d35ad7]
- [x] CHK-021 [P0] Tests use a store of their own, never the settings of the app Evidence: each test makes a library of its own [VERIFIED_AT:e1f0e2e30:dc69aa86d907]
- [x] CHK-022 [P1] Unknown ids, cycles, double names and a broken tree are tested Evidence: `FoldersCommandTests` prints `issues 0` [VERIFIED_AT:e1f0e2e30:19dd02a5e508]
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No answer prints a key, a transcript or the settings file Evidence: the run on a made-up library shows ids, names and counts only [VERIFIED_AT:e1f0e2e30:33c891bf50c3]
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Changelog, catalog, playbook, design system and both skills describe the controls as built Evidence: the changelogs of app and command line skill, catalog and playbook name them [VERIFIED_AT:e1f0e2e30:ca8474400b33]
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
| P0 Items | 7 | 7/7 |
| P1 Items | 4 | 4/4 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-25
<!-- /ANCHOR:summary -->

---
