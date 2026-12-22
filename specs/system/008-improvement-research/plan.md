---
title: "Implementation Plan: Skilled Transcriber improvement research"
description: "Five small fixes from the ranked research: a success-only export move, a complete rollback rule, a warning for unread action sections, a safe export folder path and a database-safe gitignore. Each fix is proven against a throwaway fixture."
trigger_phrases:
  - "Skilled Transcriber export move plan"
  - "Skilled Transcriber rollback rule fix"
  - "Skilled Transcriber folder path dot dot fix"
  - "Skilled Transcriber quick wins"
importance_tier: "normal"
contextType: "general"
---
# Implementation Plan: Skilled Transcriber improvement research

<!-- SPECKIT_LEVEL: 1 -->
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Python 3 standard library scripts, Markdown, gitignore |
| **Framework** | None. Plain scripts run by Skilled Transcriber's post-meeting hook or by a session |
| **Storage** | SQLite library read through temp fixtures only. The live library is never opened |
| **Testing** | Dry-run flags, a stub check and a temp-dir fixture built by `scratch/build-fixture.py`, plus `bash -n`, shellcheck and `python3 -m py_compile` |

### Overview
Five edits of under ten lines each change four scripts and docs and one ignore file. Every cited site was re-read against the code and confirmed, with the three deviations listed in the spec. Each fix is proven with a check that fails on today's code and passes after the edit.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [ ] All acceptance criteria met
- [ ] The `scripts/README.md` section 4 command prints `ok`, and the five behavioral checks in `tasks.md` print their expected output
- [ ] Docs updated (spec, plan, tasks and the three feature-catalog entries)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
Five independent point fixes. No shared code, no new file in the system, no new option and no new dependency.

### Key Components
- **`scripts/file_new_meeting.py`**: the hook. The `finally` clause becomes an `else` clause, so the export move starts only when `run()` returned.
- **`scripts/collect_meetings.py`**: the digest. One constant names the action-style headings it does not read, and one loop warns on stderr.
- **`scripts/export_notes.py`**: the export path builder. A `.` or `..` part falls back to `Untitled`, the fallback already used for an empty name.
- **`SKILL.md` and `.gitignore`**: one rule sentence and four ignore lines.

### Data Flow
The hook reads one event, files the meeting, then starts a detached `export_notes.py --wait-for` that sweeps the export folder. The fix moves the start of that detached process behind a successful filing. The digest and the export read the library read-only and are unchanged apart from the warning and the path rule.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:affected-surfaces -->
## FIX ADDENDUM: AFFECTED SURFACES

| Surface | Current Role | Action | Verification |
|---------|--------------|--------|--------------|
| `scripts/file_new_meeting.py:409-419` | Owns the start of the export move | update | `scratch/hook-order-check.py` prints `(1, 0)` and `(0, 1)` |
| `scripts/export_notes.py:260`, `:324-325` | Overwrites or removes files in the export folder | unchanged. The cause is the caller, and the backup is a separate ranked item | `rg -n 'start_export_move' scripts` prints the call and the definition only |
| `scripts/export_notes.py:161-180` | Only filesystem-bound `folder_paths` | update | Fixture dry run prints `Untitled/` lines and no `../` line |
| `scripts/move_meetings.py:82-96`, `scripts/collect_meetings.py:60-72` | Display-only `folder_paths`, joined with ` / ` | not a consumer of a path part, so unchanged | `rg -n -e 'Path\([^)]*paths' -e '/ *paths\[' scripts/move_meetings.py scripts/collect_meetings.py` prints nothing |
| `scripts/collect_meetings.py:196-197` | Splits the summary and builds the recap | update | Fixture run warns for meeting 1 and prints the same stdout |
| `SKILL.md:58`, `references/data-model.md:79`, `references/filing.md:67` | Rollback wording. The two references already carry the full recipe | update `SKILL.md` only | `sed -n 58p SKILL.md` holds the pattern and both files |
| `feature-catalog/filing/post-meeting-hook.md:33`, `feature-catalog/operations/open-action-items.md:24`, `feature-catalog/filing/notes-export-tree.md:31` | Describe the three changed behaviors | update | `rg -c` checks in tasks T006, T008 and T009 |
| `.gitignore` | Ignore rules | update | `git check-ignore -v` prints four lines |

Same-class producers: `rg -n 'finally' scripts` lists every other `finally` clause, and each closes a database handle. None starts a process. `rg -n 'name.replace' scripts` lists the export path builder as the only name-to-path join.

Invariant for the path fix: after the change no part of a folder path equals `.` or `..` and none holds `/`. Adversarial cases are a folder named `..`, one named `.`, one named ` .. ` with spaces and one named `a/..` (the slash becomes `-`, so the part is `a-..` and stays safe).
<!-- /ANCHOR:affected-surfaces -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`. Setup builds the fixture in a temp folder and records the failing baseline of each check. Implementation applies the five fixes and the three doc updates, one file per task. Verification reruns every check, the `scripts/README.md` validation command and the diff review.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

Run `python3 -I specs/system/008-improvement-research/scratch/hook-order-check.py` from the system root. It must print `failed filing (exit, moves started): (1, 0)` and `filed (exit, moves started): (0, 1)`. The export, collect and gitignore checks are in tasks T005, T007 and T009. All of them run on a temp fixture. None opens the live library, and none runs `transcriber-cli`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| `python3` and `sqlite3` module | Internal | Green | No fixture, so no behavioral check |
| `shellcheck` | Internal | Green. `command -v shellcheck` prints `/opt/homebrew/bin/shellcheck` | Run `bash -n` only and say so |
| Peer edits in the same scripts | Internal | Amber | Re-read the cited range before each edit |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a check fails after an edit, or the hook files a meeting wrongly
- **Procedure**:
  1. `git restore` the file named in the failing task, since each task edits one file and the repository holds no other change from this work
  2. Rerun the task's verify command and expect the baseline output from the spec's Measured Behavior
  3. Record the failure in `tasks.md` and stop

<!-- /ANCHOR:rollback -->
