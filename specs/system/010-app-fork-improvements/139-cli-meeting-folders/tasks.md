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

- [ ] T002 Add the checks and one-transaction writes (`app/native/sources/transcriber-core/dictation-store.swift`). Verify: the store tests print `issues 0`.
- [ ] T003 Add list, create, rename, move and file (`app/native/sources/transcriber-cli/folders-command.swift`). Verify: the command tests print `issues 0`.
- [ ] T004 Add delete with its list and confirmation (`app/native/sources/transcriber-cli/folders-command.swift`). Verify: the delete tests print `issues 0`.
- [ ] T005 Add reorder with backup and read back (`app/native/sources/transcriber-cli/folders-command.swift`). Verify: the order tests print `issues 0`.
- [ ] T006 Add the notice and the relay of the app (`app/native/sources/native-app/`). Verify: the relay tests print `issues 0`.
- [ ] T007 Add the warning for filing rules (`app/native/sources/transcriber-cli/folders-command.swift`). Verify: the warning test prints `issues 0`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Write the suite and put it into the gate and a shard (`app/native/tests/transcriber-tests/folders-command-tests.swift`). Verify: `app/scripts/test_ci_test_shards.sh` exits 0. [VERIFIED_AT:0ed9ccdfa:9035dc70832e]
- [ ] T009 Compile and run the folder, speaker, dictionary and command line suites (`app/native/tests/transcriber-tests/`). Verify: the run prints `issues 0`.
- [ ] T010 Run each command once on a made-up library (`app/native/sources/transcriber-cli/`). Verify: the answers stand in the summary.
- [ ] T011 Update rules, skills, catalog, playbook and changelog (`AGENTS.md`). Verify: all checkers print `violations=0`.
- [ ] T012 Validate this packet (`spec.md`). Verify: `validate.sh --strict --quiet` prints `RESULT: PASSED`.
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

- [ ] CHK-020 [P0] The folder, speaker and dictionary suites and the new suite print `issues 0`
- [ ] CHK-021 [P0] Tests use a store of their own, never the settings of the app
- [ ] CHK-022 [P1] Unknown ids, cycles, double names and a broken tree are tested
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-030 [P0] No answer prints a key, a transcript or the settings file
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-040 [P1] Changelog, catalog, playbook, design system and both skills describe the controls as built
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
| P0 Items | 7 | 2/7 |
| P1 Items | 4 | 0/4 |
| P2 Items | 0 | 0/0 |

**Verification Date**: not verified, planned on 2026-12-25
<!-- /ANCHOR:summary -->

---
