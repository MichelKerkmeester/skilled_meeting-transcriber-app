---
title: "Tasks: Skilled Transcriber canonical Meeting summary format"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "summary template format tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Skilled Transcriber canonical Meeting summary format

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

- [x] T001 Inspect the live library summary headings and reference layout. Verify: `python3 scripts/render_summary.py --all --dry-run` reported 174 changed before backfill and 5 meetings without summary headings.
- [x] T002 Back up `config.json` and record the reference template sections. Verify: `ls "$HOME/Library/Application Support/Skilled Transcriber/config-backup-2026-12-15-1757.json"` prints the backup.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Write the canonical renderer, guarded write and wait-for mode (`scripts/render_summary.py`). Verify: `python3 -m py_compile scripts/render_summary.py` exits 0.
- [x] T004 Add synthetic unit tests for format, mapping, fallback, missing sections and idempotence (`tests/test_render_summary.py`). Verify: `python3 tests/test_render_summary.py` exits 0.
- [x] T005 Update the Meeting prompt with Skilled Transcriber closed and update the snapshot (`config.json`, `assets/config-snapshot/meeting-templates.json`). Verify: `transcriber-cli skills get template-7B1E6A52-3C4D-4E8F-9A10-BA57E2000001` shows `### In Short` and `bash scripts/status.sh` exits 0.
- [x] T006 Start the detached summary waiter from the post-meeting hook (`scripts/file_new_meeting.py`). Verify: `python3 -m py_compile scripts/file_new_meeting.py` exits 0 and the hook log constant names `meeting-hook-summary-format.log`.
- [x] T007 Convert live summaries with backup and verify read-back (`transcriber-cli meetings update-notes` via `scripts/render_summary.py --all --write`). Verify: `python3 scripts/render_summary.py --all --dry-run` prints `0 changed, 0 errors` and 174 `notes-backup-*-2026-12-15.md` files exist.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T008 Run the unit tests and script validation. Verify: `python3 -m unittest discover -s tests` exits 0, `for f in scripts/*.py; do python3 -m py_compile "$f" || exit 1; done` exits 0.
- [x] T009 Check the wait-for path. Verify: `python3 scripts/render_summary.py --wait-for <id> --settle-seconds 0 --dry-run` prints `meeting <id>: unchanged`.
- [x] T010 Update the recap collector, references, catalog, playbook, history and changelog. Verify: `python3 -I scripts/collect_meetings.py --from 2026-12-15 --to 2026-12-15 --format json` lists Discussion Points and Action Items sections, and `rg -n 'summary-renderer|NOTE-003|v1.1.5.0' feature-catalog manual-testing-playbook references/history-and-open-items.md changelog` lists them.
- [x] T011 Run the changelog shape check and strict spec validation. Verify: `check_changelog_shape.py` reports `fail=0` and `validate.sh specs/system/017-summary-template-format --strict` reports `RESULT: PASSED`.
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
