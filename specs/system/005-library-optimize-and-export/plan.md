---
title: "Implementation Plan: Skilled Transcriber library optimize and export"
description: "Re-transcribe the app's meetings through Code Mode, review every summary through cli-codex with a checker in front of every write, and export all notes into a mirrored tree that the post-meeting hook keeps current."
trigger_phrases:
  - "library optimize and export plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Skilled Transcriber library optimize and export

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3.9 (macOS), bash, Code Mode TypeScript chains |
| **Framework** | None; Skilled Transcriber 0.8.6 and its `transcriber-cli` |
| **Storage** | Skilled Transcriber's SQLite library, read-only except through `update-notes`; Markdown files under `meeting-notes/` |
| **Testing** | Playbook scenarios FIL-003 and FIL-004, `status.sh`, read-backs |

### Overview
Three streams: re-transcribe in the app, review summaries, export the tree. Each change to Skilled Transcriber is backed up first and read back after. The export is a new script that the post-meeting hook starts, so it stays current without a session.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met
- [x] `bash scripts/status.sh` exits 0 with every line `ok`, and `export_notes.py --all` prints `0 changes, 0 left in place` on a rerun
- [x] Docs updated (spec/plan/tasks)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Scripted operator workflow with a check before every write.

### Key Components
- **Re-transcribe driver** (session scratch): opens each meeting through Peekaboo in Code Mode, picks the model, confirms Skilled Transcriber's dialog through System Events, polls the database.
- **Review pipeline** (`context/review-005/`, git-ignored): `prep.py` writes inputs, `dispatch.sh` runs one cli-codex batch, `check.py` refuses unproven changes, `apply.py` backs up, writes with `update-notes` and reads back. `orchestrate.py` runs four batches at once.
- **`scripts/export_notes.py`**: renders Skilled Transcriber's export format and places each file by its meeting's folder path.

### Data Flow
Skilled Transcriber database -> review inputs -> Codex output -> checker -> `update-notes` -> Skilled Transcriber. Skilled Transcriber database -> `export_notes.py` -> `meeting-notes/<folder path>/`.
<!-- /ANCHOR:architecture -->


---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

FIL-003 runs the hook on a database copy and checks that the export move stays out of the live folder. FIL-004 rebuilds the tree in a scratch folder and compares a file with Skilled Transcriber's own export. Each re-transcription is checked for coverage against the original transcript, window by window.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

Code Mode needs Node 24 (`>=24.22.1 <25`, because `isolated-vm` 6 has no Node 26 build); nvm holds v24.23.0 beside the default v26. The `peekaboo` manual (`@steipete/peekaboo` 4.9.10) sits in the AI Systems `.utcp_config.json`. cli-codex 0.170.0 with ChatGPT login.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- Re-transcription: `transcriber-backup-2026-12-03-111022-before-retranscribe.db`, and `transcript-backup-ID-2026-12-03.txt` per meeting. Restoring a transcript is a database write with Skilled Transcriber closed and needs the operator's yes.
- Summaries: `transcriber-cli meetings update-notes ID --file notes-backup-ID-2026-12-03.md` (or `-before-review.md` where a regenerated summary was saved).
- Export tree: rebuild with `export_notes.py --all`; remove the hook's `start_export_move` call to turn the move off.
- Tooling: `nvm uninstall 24`; remove the `peekaboo` manual from `.utcp_config.json`.
<!-- /ANCHOR:rollback -->
