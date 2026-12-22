---
title: "Implementation Plan: Skilled Transcriber library open items"
description: "Build and test the filing hook on a copy, run the model clips in $TMPDIR, then make every library change in one window with Skilled Transcriber closed and read each one back."
trigger_phrases:
  - "library open items plan"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Skilled Transcriber library open items

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3.9 (system), Bash |
| **Framework** | None |
| **Storage** | Skilled Transcriber's SQLite `transcriber.db` and `config.json` |
| **Testing** | A replay of the rules over a database copy, end-to-end runs on the copy, one live run |

### Overview
One new script files a finished meeting by the standing rules when Skilled Transcriber calls it. The other answers are a guarded move, a vocabulary entry and two settings, made together with the app closed. The model comparison runs read-only on clips in `$TMPDIR`.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] The operator's answers recorded for every open item
- [x] Skilled Transcriber's hook contract read from its source (`MeetingHookRunner.swift`)
- [x] No meeting recording: every meeting reads `completed`

### Definition of Done
- [x] The rule replay finds no filed decision that differs from the operator's folders
- [x] `bash scripts/status.sh` exits 0 with the hook and export on
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Single hook script.

### Key Components
- **`scripts/file_new_meeting.py`**: reads the event, decides by rule, writes the folder and journals.
- **`scripts/status.sh`**: fails on a hook or export path other than the approved one.

### Data Flow
Skilled Transcriber finishes a meeting, starts the hook with `{"id":N,...}` on stdin, the hook reads the title and participants, picks a folder or none, writes `folder_id` when the meeting has none and appends one line to `meeting-hook-filing.jsonl`.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Replay `decide()` over every meeting of a database copy and compare with the operator's folders. Then pipe events into the script on the copy: a filed daily, a rerun, a missing meeting, bad JSON, a wrong schema, a boolean id, a missing folder and a renamed parent. Last, one live event for a new daily.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

`/usr/bin/python3` (3.9.6), `sqlite3`, `afconvert` and `transcriber-cli` from Skilled Transcriber 0.8.6. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

The decided meeting: quit Skilled Transcriber, copy `transcriber-backup-2026-12-01-232219-before-move.db` over `transcriber.db` and delete the `-wal` and `-shm` files. Settings: quit Skilled Transcriber and copy `config-backup-2026-12-01-232220.json` over `config.json`. A hook decision: the meeting had no folder before, so move it back with `move_meetings.py` or in the app.
<!-- /ANCHOR:rollback -->

---
