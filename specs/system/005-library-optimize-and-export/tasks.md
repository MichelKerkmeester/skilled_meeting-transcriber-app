---
title: "Tasks: Skilled Transcriber library optimize and export"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "library optimize and export tasks"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Skilled Transcriber library optimize and export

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

- [x] T001 Back up the library before any change (`~/Library/Application Support/Skilled Transcriber/`). Verify: `transcriber-backup-2026-12-03-111022-before-retranscribe.db` passes `quick_check` and holds 147 live meetings.
- [x] T002 Save every summary and the 14 transcripts. Verify: 144 `notes-backup-ID-2026-12-03.md` and 14 `transcript-backup-ID-2026-12-03.txt` files exist.
- [x] T003 Bring Code Mode back with a desktop tool, on the operator's yes. Verify: the Code Mode server answers `tools/list`, and `search_tools` returns the `peekaboo` tools.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Re-transcribe the 14 meetings with audio through Peekaboo and System Events. Verify: each reads `meeting_status = completed` with a changed transcript.
- [x] T005 Review every summary through cli-codex behind `check.py` and `apply.py` (`context/review-005/`). Verify: `apply.jsonl` shows 128 applied and 14 unchanged, every applied one with `notes_match` and `transcript_unchanged` true.
- [x] T006 Add `scripts/export_notes.py` and `assets/export-footer.txt`. Verify: a rewritten export of an unchanged meeting is byte-identical to Skilled Transcriber's.
- [x] T007 Make the hook start the export move, kept out of the live folder when testing on a copy (`scripts/file_new_meeting.py`). Verify: FIL-003 leaves `meeting-notes/` untouched.
- [x] T008 Update references, guide, SKILL, AGENTS, README, changelog, catalog, playbook and history. Verify: `validate_document.py` reports 0 issues with each document's type.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Check each re-transcription against its original. Verify: words per window are lower evenly, and the last line falls where the original's speech ended.
- [x] T010 Run FIL-003 and FIL-004. Verify: both PASS (see `implementation-summary.md`).
- [x] T011 Write the tree. Verify: `export_notes.py --all` then a rerun prints `0 changes, 0 left in place`; 144 files.
- [x] T013 Review the two dailies recorded after the review, on the operator's answer. Verify: `apply.jsonl` shows both applied with `notes_match` and `transcript_unchanged` true; `export_notes.py --all` rerun prints `0 changes`.
- [x] T014 Write the brainstorm's gamification and feature ideas, with suggestions, to `context/brainstorm-feed-findings-ideas.md` (git-ignored). Verify: `hvr_scan.py` reports 0 hard blockers.
- [x] T015 Add the ideas to the five ClickUp product pages through Aside, per OD-012. Verify: a fresh-tab read-back of each page shows the new blocks with the page's heading level, labelled bullets and no names; Community is unchanged.
- [x] T012 Run `bash scripts/status.sh`. Verify: exit 0, every line `ok`.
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
- **Decisions**: See `decision-record.md`
<!-- /ANCHOR:cross-refs -->

---



