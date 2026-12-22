---
title: "Implementation Plan: Skilled Transcriber canonical Meeting summary format"
description: "Build a deterministic Python renderer for the canonical Meeting layout, update the default template prompt snapshot, start the renderer from the post-meeting hook and convert the live summaries."
trigger_phrases:
  - "summary template format plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Skilled Transcriber canonical Meeting summary format

<!-- SPECKIT_LEVEL: 1 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3.9+, Markdown, bash |
| **Framework** | Skilled Transcriber skill scripts and `transcriber-cli` |
| **Storage** | Skilled Transcriber SQLite library through `transcriber-cli` only |
| **Testing** | `unittest` synthetic fixtures and the live `--all --dry-run` check |

### Overview
`scripts/render_summary.py` parses `formattedNotes`, maps speaker labels through `transcriber-cli speakers show`, renders the canonical body or full reference document, and writes through `update-notes` after a notes backup. The Meeting prompt and snapshot are updated with Skilled Transcriber closed, and the hook starts a detached waiter after each meeting. The live library is converted with `--all --write` and checked idempotent with `--all --dry-run`.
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
- [x] `python3 tests/test_render_summary.py` passes and `python3 scripts/render_summary.py --all --dry-run` prints `0 changed, 0 errors`
- [x] Docs updated (spec/plan/tasks/implementation summary)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Pipeline renderer over Skilled Transcriber CLI reads with a guarded CLI write.

### Key Components
- **`scripts/render_summary.py`**: parses sections, maps speakers, renders canonical body/document, writes notes after backup and waits for a meeting to settle.
- **`scripts/file_new_meeting.py`**: starts the detached `render_summary.py --wait-for ID` waiter after filing.
- **`assets/config-snapshot/meeting-templates.json`**: holds the updated Meeting prompt matching the canonical section order.

### Data Flow
`transcriber-cli meetings get ID` and `transcriber-cli speakers show ID` feed `render_summary.py`. The renderer writes `formattedNotes` through `transcriber-cli meetings update-notes` only when `--write` is given, saving the previous notes as a backup first.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. It owns the Setup, Implementation and Verification phase checkboxes and task state.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Run `python3 tests/test_render_summary.py`, then `python3 scripts/render_summary.py --all --dry-run` and expect `0 changed, 0 errors` after backfill. Run `python3 scripts/render_summary.py --wait-for <id> --settle-seconds 0 --dry-run` as a waiter smoke test. Run `python3 -I scripts/collect_meetings.py --from D --to D --format json` to confirm the collector reads the `### ` sections. The full script validation compiles every script and runs the unit tests.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

Python 3 standard library, `/Applications/Skilled Transcriber.app/Contents/MacOS/transcriber-cli`, and `osascript` for closing and relaunching Skilled Transcriber during the template change. No new package.
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

Restore `config.json` from `config-backup-2026-12-15-1757.json` with Skilled Transcriber closed and relaunch. Restore each meeting's summary with `transcriber-cli meetings update-notes ID --file` using its `notes-backup-ID-2026-12-15.md` beside `transcriber.db`. Remove `scripts/render_summary.py` and the hook's `start_summary_format` call to revert the skill change.
<!-- /ANCHOR:rollback -->
