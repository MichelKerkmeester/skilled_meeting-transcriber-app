---
title: "Tasks: Phase 108: public-repo-scrub-and-apache-license"
description: "Task Format: T### Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "public repo scrub tasks"
  - "phase 108 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 108: public-repo-scrub-and-apache-license

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:notation -->
## Task Notation

| Prefix | Meaning |
|--------|---------|
| `[ ]` | Pending |
| `[x]` | Completed |

**Task Format**: `T### Description (file path). Verify: <command> prints <expected output>`
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Filing rules

- [x] T001 Move the title and folder rules into `filing_rules` in `local-settings.json` (`scripts/file_new_meeting.py`). Verify: the old and new `decide()` over 1656 cases print `differences 0`, and with no settings every outcome is `unmatched`.
- [x] T002 Add `local-settings.example.json` and `tests/test_file_new_meeting.py`, and swap the folders in `tests/test_resummarize_meetings.py`. Verify: root tests print `Ran 28 tests` and `OK`.
- [x] T003 Write the operator's rules and both names to `~/transcriber-recovery/builds/pub-local-settings.json`. Verify: the file holds ten rules, both names, and mode 600.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Scrub

- [x] T004 Replace real titles and folders in the references, catalog, playbook, router, skill, export script and the 003 spec packet. Verify: the strong term scan over HEAD prints nothing.
- [x] T005 Remove meeting ids and transcript quotes from the history, model comparison, vocabulary and system map references. Verify: no `meeting N` or `id N` with a real id remains in `references/`.
- [x] T006 Ignore `/.opencode`, `/.pi`, `/.skilled` and `/.vibe` (`.gitignore`). Verify: done-check leg 7.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Relicense

- [x] T007 Add the root `NOTICE` with the upstream MIT block from the old LICENSE lines 23 to 45. Verify: `check_licenses.sh` prints `missing=0`, and a copy with one word removed prints `missing=1`.
- [x] T008 Move 1022 first-party SPDX lines to `Apache-2.0` and make it the convention checker default. Verify: conversion tests print `Ran 119 tests` and `OK`, convention prints `violations=0`.
- [x] T009 Relicense the READMEs, notices, contributing guide, About screen and its tests, branding test, license checker, catalog and playbook entries and both pending changelogs. Verify: done-check leg 6.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Renders, build and gate

- [x] T010 Re-take the reference renders from the committed relicense tree. Verify: `check_set.py` prints `RESULT: PASS` with 191 pictures, and the README image check prints `stale=0`.
- [x] T011 Build at the render commit. Verify: `logs/build.log` starts with `head=` and holds the `ok` line.
- [x] T012 Run the gate twice. Verify: both logs print `gate exit=0` with at least 2928 tests.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Records

- [x] T013 Write this packet, the done-check and the build summary. Verify: `bash scripts/done-check.sh` fails only on manual rows.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`: T001 to T013 are ticked with their verification above.
- [x] No `[B]` blocked tasks remaining.
- [ ] Manual verification passed: the three `MANUAL` rows in `scripts/done-check.sh` stay with the operator and the main session. They are installing `pub-local-settings.json` as the live `local-settings.json`, pushing branch `pub` to the new public repository, and reading About with VoiceOver in the installed app. The work is done and landed through commit `6ebeae95`, which published the tree with fresh history, and the public push stays with the operator.
- [x] The artifact that proves the records: `scripts/done-check.sh` on the records commit reported 14 automatic legs OK, 0 FAIL and 3 MANUAL rows, per `implementation-summary.md` Verification.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Acceptance criteria**: `acceptance-criteria.md`
- **Working checklist**: `checklist.md`
- **Goal**: `goal.md`
- **Implementation summary**: `implementation-summary.md`
- **Done-check**: `scripts/done-check.sh`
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

- [x] CHK-101 [P0] Requirements documented in `spec.md`: REQ-001 to REQ-006, SC-001 and SC-002.
- [x] CHK-102 [P0] Technical approach defined in `plan.md`: the filing rules are an ordered `filing_rules` list in local settings, the scrub covers the tracked docs, playbook, catalog and early packet, and the relicense sets Apache 2.0 with a root `NOTICE`.
- [x] CHK-103 [P1] Dependencies identified and available: Python 3, bash, git, the private term list and the real filing rules file outside the repository, as recorded in `plan.md` section 6 and done-check legs 2, 3 and 11.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] The convention checker reports `files=1037 skipped=12 violations=0`, the same as its baseline.
- [x] CHK-111 [P1] `scripts/file_new_meeting.py` reads `filing_rules` from `local-settings.json` and holds no `TITLE_RULES` table, per done-check leg 2.
- [x] CHK-112 [P1] `scripts/check_licenses.sh` reports `pins=24 notices=complete missing=0` and fails on a copy of `NOTICE` with one word removed (`missing=1`).
- [x] CHK-113 [P1] `tests/test_file_new_meeting.py` covers every rule kind from the example settings, the ask case, the fallback and a filing run on a copy, per `plan.md` section 5 and `checklist.md`.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] The old and new `decide()` agree on 1656 cases with `differences 0`, and with no settings every outcome is `unmatched`.
- [x] CHK-121 [P0] Root Python tests print `Ran 28 tests` and `OK`, conversion tests print `Ran 119 tests` and `OK`, and `tests/test_file_new_meeting.py` passes, per done-check legs 3 and 8.
- [x] CHK-122 [P0] Both gate runs pass with 2928 tests in 249 suites, 0 failures and `gate exit=0`.
- [x] CHK-123 [P1] `check_set.py` prints `RESULT: PASS` for 191 pictures, all linked and none blank, and the README image check prints `stale=0`.
- [x] CHK-124 [P1] `scripts/done-check.sh` on the records commit reports 14 automatic legs OK, 0 FAIL and 3 MANUAL rows.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No real meeting title, folder name, meeting id, transcript quote, colleague name, email address or company name remains in the committed tree, per the final scan in `implementation-summary.md` and done-check leg 4.
- [x] CHK-131 [P0] With no settings or broken settings the filing hook files nothing and never crashes, covered by the side-by-side `unmatched` run and `FallbackTests`.
- [x] CHK-132 [P1] `.gitignore` ignores the local runtime links `/.opencode`, `/.pi`, `/.skilled` and `/.vibe`, per done-check leg 7.
- [x] CHK-133 [P1] The operator's real filing rules sit in `~/transcriber-recovery/builds/pub-local-settings.json` outside every repository, hold ten rules and both names, and have mode 600, per T003 and done-check leg 11.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] `spec.md`, `plan.md`, `tasks.md` and `acceptance-criteria.md` agree on the three work areas: filing rules in local settings, the scrub and the Apache 2.0 relicense with a root `NOTICE`.
- [x] CHK-141 [P1] `implementation-summary.md` records the defaults pending the operator and the final scan, so done-check leg 12 passes.
- [x] CHK-142 [P1] The READMEs, contributing guide, About screen, its notices text, the convention checker and the two pending changelogs say Apache 2.0, while `app/LICENSE` stays the upstream MIT copy and past changelog versions stay untouched.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] The real filing rules file lives at `~/transcriber-recovery/builds/pub-local-settings.json` outside every repository, and the tracked `local-settings.example.json` sits at the repository root, per done-check legs 2 and 11.
- [x] CHK-151 [P1] This packet holds its documents and `scripts/done-check.sh`, and the build and gate logs it names are `logs/build.log`, `logs/gate1.log` and `logs/gate2.log`, per T011, T012 and AC-005.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 13 | 13/13 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-18

The work is done and landed through commit `6ebeae95`, which published the tree with fresh history. The three manual rows in `scripts/done-check.sh` stay with the operator and the main session, and the public push stays with the operator.
<!-- /ANCHOR:summary -->
