---
title: "Tasks: Generic identity cleanup"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "generic identity cleanup tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Generic identity cleanup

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

- [x] T001 Map tracked occurrences of organization, operator and personal path identifiers by category. Verify: occurrence inventory recorded in the session log.
- [x] T002 Create system packet `specs/system/020-generic-identity-cleanup/`. Verify: scaffold files exist.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Replace operator-name prose and organization-specific examples in skill docs, references, playbooks, catalog and history. Verify: tracked scan finds no old organization name and no operator-name prose.
- [x] T004 Neutralize the vocabulary snapshot and filing rule 9 (`assets/config-snapshot/custom-words.json`, `scripts/file_new_meeting.py`, `local-settings.json`). Verify: JSON valid; synthetic mandatory and monthly titles resolve rule 9 to the configured folder.
- [x] T005 Update tracked spec records, fixtures and workflow scripts (`specs/system/`, `muesli-app/native/muesli-native/tests/muesli-tests/dictionary-browser-tests.swift`). Verify: neutral fixture names; home-relative docs paths; workflow scripts use `$HOME` expressions.
- [x] T006 Add changelog v1.1.8.0, bump `SKILL.md`, append history row. Verify: changelog shape passes; history has the dated line.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T007 Run skill tests and checks. Verify: 16 tests pass; `status.sh` exits 0; list and validate counts hold.
- [x] T008 Validate docs and packets. Verify: typed doc checks report 0 errors; changelog shape `fail=0`; packet 020 strict validation prints `RESULT: PASSED`.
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
