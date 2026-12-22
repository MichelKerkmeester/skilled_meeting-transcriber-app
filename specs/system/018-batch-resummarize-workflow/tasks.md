---
title: "Tasks: Skilled Transcriber batch resummarize workflow"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "batch resummarize workflow tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Skilled Transcriber batch resummarize workflow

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

- [x] T001 Read existing Skilled Transcriber skill routing, scripts, feature catalog and playbook conventions. Verify: `ROUTER.md` and `SKILL.md` identifies the `IMPROVE` intent and reference list.
- [x] T002 Create system packet `specs/system/018-batch-resummarize-workflow/`. Verify: scaffold files exist.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Add batch helper with list/generate/validate/apply/metadata modes (`scripts/resummarize_meetings.py`). Verify: `python3 -m py_compile scripts/resummarize_meetings.py` exits 0.
- [x] T004 Add synthetic unit tests (`tests/test_resummarize_meetings.py`). Verify: `python3 -m unittest discover -s tests` passes 16 tests.
- [x] T005 Add workflow reference and router intent (`references/batch-resummarize.md`, `ROUTER.md`, `SKILL.md`, `AGENTS.md`). Verify: `rg -n 'RESUMMARIZE|batch-resummarize' ROUTER.md SKILL.md AGENTS.md` lists them.
- [x] T006 Add catalog entry, NOTE-004, README, changelog 1.1.6.0 and history line. Verify: files exist and `check_changelog_shape.py` passes.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T007 Run unit tests and live list check. Verify: 16 tests pass; `--list --exclude <id>` prints `target_count=173`, `daily= 93`, `meeting= 80`.
- [x] T008 Validate existing generated scratch set with new helper. Verify: `--validate --out-dir specs/personal/001-resummarize-meeting-summaries/scratch --exclude <id>` prints `present=173 bad=0`.
- [x] T009 Run doc validators. Verify: packet 018 strict validation `RESULT: PASSED`; changelog shape check `fail=0`.
- [x] T010 Align the helper and docs with sk-code-skilled and sk-create-skill templates (`scripts/resummarize_meetings.py`, `references/batch-resummarize.md`, `feature-catalog/notes-and-templates/batch-resummarize.md`, `changelog/v1.1.6.0.md`). Verify: all 25 functions carry type hints and docstrings, lines under 120 columns, specific exception handling, and typed `validate_document.py` checks report 0 issues.
- [x] T011 Complete routing and index integration (`ROUTER.md`, `SKILL.md`, `AGENTS.md`, `README.md`, `references/README.md`, `scripts/README.md`). Verify: `ROUTER.md` bullet keywords equal `INTENT_SIGNALS`, SKILL keyword comment contains resummarize phrases, and README counts match 18 catalog entries and 30 scenarios.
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
