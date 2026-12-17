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
- [x] T003 Write the operator's rules and both names to `~/muesli-recovery/builds/pub-local-settings.json`. Verify: the file holds ten rules, both names, and mode 600.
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
