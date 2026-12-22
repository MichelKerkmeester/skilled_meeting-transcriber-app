---
title: "Tasks: Skilled Transcriber library open items"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "library open items tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Skilled Transcriber library open items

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

`H` is `scripts/file_new_meeting.py`. `DB` is `$HOME/Library/Application Support/Skilled Transcriber/transcriber.db`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Read the hook contract from Skilled Transcriber's source (`MeetingHookRunner.swift`). Verify: the event is `{"schemaVersion":1,"event":"meeting.completed","kind":"meeting","id":N,"completedAt":...}` on stdin.
- [x] T002 Check how Skilled Transcriber writes a folder (`DictationStore.swift`). Verify: `grep -n "folder_id = ?"` shows only `UPDATE meetings SET folder_id = ? WHERE id = ?`.
- [x] T003 Confirm no meeting is recording (`DB`). Verify: `select meeting_status, count(*)` prints `completed|140`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T004 Write the hook (`H`). Verify: the replay over a copy prints `agree 101` and no differing filed meeting.
- [x] T005 Teach the status check the approved paths (`scripts/status.sh`). Verify: a fake config with other paths prints two `FAIL` lines and exits 1.
- [x] T006 Compare three models on three clips (`references/improving-meetings.md`). Verify: nine runs exit 0 and the clips are deleted.
- [x] T007 Move the decided meeting and apply the settings with Skilled Transcriber closed (`DB`, `config.json`). Verify: `Updated 1 of 1`, a config backup path, and the values read back after relaunch.
- [x] T008 Update the docs, catalog, playbook, snapshot and release note. Verify: `validate_document.py` reports 0 issues on each.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T009 Run the hook on one live meeting (`H`). Verify: the new daily lists under `D. Growth` through `transcriber-cli meetings list --folder-id`.
- [x] T011 File the six meetings left unfiled before the hook (`DB`). Verify: `status.sh` prints `0 unfiled` and the CLI lists each id in its folder.
- [x] T012 Run `whisper-large-turbo` on the same three clips (`references/improving-meetings.md`). Verify: three runs exit 0 and the clips are deleted.
- [x] T013 Switch the meeting model to `parakeet-v3` with Skilled Transcriber closed (`config.json`). Verify: a config backup path, and after relaunch `meeting_transcription_backend = fluidaudio` with dictation still `parakeet-unified`.
- [x] T010 Run the skill gates. Verify: `validate_skill_package.py --strict` exits 0, `ci-skill-root-metadata.cjs` prints `passed=1`, `status.sh` exits 0.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Manual verification passed: the live hook run filed a new daily
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
<!-- /ANCHOR:cross-refs -->

---
