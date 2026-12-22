---
title: "Tasks: Generic meeting template names"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "generic template names tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Generic meeting template names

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
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Inspect branded template names in tracked files, live config, database and exports. Verify: `git grep` lists the affected files; SQLite counts show Meeting 88 and Daily 93 after rename planning.
- [x] T002 Create system packet `specs/system/019-generic-template-names/`. Verify: scaffold files exist.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Rename template names and identifiers in scripts, tests, snapshot and docs (`SKILL.md`, `ROUTER.md`, `AGENTS.md`, `README.md`, `USER-GUIDE.md`, references, catalog, playbook, packets). Verify: `git grep` finds no branded template names, identifiers or output keys.
- [x] T004 Back up live config and database, then rename custom template names in `config.json` and matching `selected_template_name` rows in `transcriber.db` with Skilled Transcriber closed. Verify: config and database read-back shows `Meeting` and `Daily`; `PRAGMA integrity_check` prints `ok`.
- [x] T005 Relaunch Skilled Transcriber and refresh notes exports. Verify: `bash scripts/status.sh` exits 0; exports show generic Template headers with only the pre-existing unmatched file left.
- [x] T006 Add changelog v1.1.7.0, bump `SKILL.md` version and update history. Verify: `check_changelog_shape.py` passes; history has the rename row.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T007 Run tests and script checks. Verify: 16 tests pass; `--list --exclude 183` prints `target_count=173`, `daily= 93`, `meeting= 80`; `--validate` prints `bad=0`.
- [x] T008 Run doc and packet validators. Verify: typed `validate_document.py` checks report 0 issues; packets 017, 018 and 019 strict validation print `RESULT: PASSED`.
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
