---
title: "Feature Specification: Skilled Transcriber improvement research"
description: "The Skilled Transcriber Meetings system has grown through seven packets and no one had ranked what to improve next. A ten-iteration research run ranked the work. This packet also plans the five cheapest fixes from that ranking: a guarded export move, a complete rollback rule, a warning for unread action sections, a safe folder path and a database-safe gitignore."
trigger_phrases:
  - "Skilled Transcriber improvement research"
  - "Skilled Transcriber improvements ranked"
  - "Skilled Transcriber quick wins"
  - "Skilled Transcriber export move failed filing"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Skilled Transcriber improvement research

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P2 |
| **Status** | Complete |
| **Created** | 2026-12-04 |
| **Branch** | `main` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The Skilled Transcriber Meetings system has grown through seven packets. The research run in `research/research.md` ranked what to improve and found twelve headline items. Five of them are small, local and need no build or operator decision, and each one is a live defect or a gap:

1. `scripts/file_new_meeting.py` starts the export move from a `finally` block, so a filing that raised still starts the move.
2. `SKILL.md` step 4 names a rollback but gives no restore recipe, so a session that follows `SKILL.md` alone can leave `transcriber.db-wal` and `transcriber.db-shm` beside a restored database.
3. `scripts/collect_meetings.py` reads one heading, `Action Items`, so open items under `Commitments`, `Next Steps` or `Decision and Next Steps` vanish with no sign.
4. `scripts/export_notes.py` joins folder names into a filesystem path, and a folder named `..` writes outside the export folder.
5. `.gitignore` does not ignore database copies or a copied `config.json`.

### Purpose
Fix the five items with the smallest edit each, and prove each fix with a check against a throwaway fixture, never against the live library.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ python3 -I specs/system/008-improvement-research/scratch/hook-order-check.py
Error: meeting 5: simulated failure
failed filing (exit, moves started): (1, 1)
filed (exit, moves started): (0, 1)

$ python3 -I scripts/export_notes.py --all --dry-run --db $FX/fx.db --out $FX/out
wrote   ../2026-12-01-sync-notes.md
wrote   2026-12-01-sync-two-notes.md
wrote   Product/2026-12-01-sync-three-notes.md
dry run: 3 changes, 0 left in place

$ python3 -I scripts/collect_meetings.py --open-actions --db $FX/fx.db --from 2026-11-30 --to 2026-12-02 2>&1 >/dev/null | wc -l
0

$ git check-ignore -v transcriber.db transcriber.db-wal transcriber.db-shm config.json | wc -l
0
```
The first line pair shows a failed filing still starting one export move. The second block shows a folder named `..` exporting to a path outside the export folder. The third shows meeting 1, which holds an open item under `Commitments`, producing no warning. The fourth shows no ignore rule for any of the four paths. `$FX` is a temp folder built by `scratch/build-fixture.py`.
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE
<!-- DR-SEED:SCOPE -->

### In Scope
- Start the post-meeting export move only after the filing returned without an error.
- Add the restore recipe to the rollback rule in `SKILL.md`: the backup filename and the removal of the `-wal` and `-shm` files.
- Warn on stderr when the recap collector meets an action-style section it does not read.
- Replace a `.` or `..` folder-name part with `Untitled` in the export path builder.
- Ignore `*.db`, `*.db-wal`, `*.db-shm` and `/config.json` in `.gitignore`.
- Update the two feature-catalog entries and the one reference sentence that describe the changed behavior.
- Keep the research under `research/` as the evidence. The fix plan reads it and never edits it.

### Out of Scope
- The other seven headline items in the research ranking, among them the tracked-reference scrub, the sweep backup and the fork provenance check.
- `folder_paths` in `scripts/move_meetings.py` and `scripts/collect_meetings.py`. Both build a display string joined with ` / `, and neither touches the filesystem, so a `..` part is harmless there.
- Recognising the extra action headings as open items. The ask is a warning only.
- A version bump or a changelog entry. Unshipped work folds into the pending version, which the operator names.
- Reading meeting-notes/, local-settings.json, other specs/personal/ packets or the Skilled Transcriber application data folder, and running transcriber-cli or any Skilled Transcriber database command. Meeting content and names must not reach an outside service.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| scripts/file_new_meeting.py | Modify | Start the export move on the success path only (lines 414-419) |
| SKILL.md | Modify | Add the restore recipe to rollback step 4 (line 58) |
| scripts/collect_meetings.py | Modify | Name the unread action headings and warn when one appears (lines 40-46 and 196-197) |
| scripts/export_notes.py | Modify | Map `.` and `..` folder-name parts to `Untitled` (lines 176-179) |
| .gitignore | Modify | Four ignore rules for database copies and the settings copy |
| feature-catalog/filing/post-meeting-hook.md | Modify | State that the export move starts only after a successful filing (line 33) |
| feature-catalog/operations/open-action-items.md | Modify | State the stderr warning (line 24) |
| feature-catalog/filing/notes-export-tree.md | Modify | State the `Untitled` rule in the guards section (line 31) |
| specs/system/008-improvement-research/scratch/ | Create | Fixture builder and hook check, both already written |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
<!-- DR-SEED:REQUIREMENTS -->

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Run 10 research iterations on the topic and synthesize them. | research/research.md exists and the state log holds 10 iteration records. |
| REQ-003 | A filing that raised never starts the export move, and a filing that returned still does. | `python3 -I specs/system/008-improvement-research/scratch/hook-order-check.py` prints `(1, 0)` for a failed filing and `(0, 1)` for a filed one. |
| REQ-006 | No folder name writes outside the export folder. | The export dry run against the fixture prints no line that starts with `wrote   ..`. |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-002 | Every ranked improvement carries file and line evidence. | Each entry in research/research.md names at least one path:line. |
| REQ-004 | `SKILL.md` step 4 names the backup filename pattern and the `-wal` and `-shm` removal. | Line 58 of `SKILL.md` holds `transcriber-backup-<date>-before-<reason>.db`, `transcriber.db-wal` and `transcriber.db-shm`. |
| REQ-005 | The collector warns once per meeting and heading that holds an unread action section, and its stdout stays unchanged. | The fixture run prints one warning naming `Commitments` on stderr and the same two meetings on stdout. |
| REQ-007 | The four ignore rules apply and no tracked file becomes ignored. | `git check-ignore -v` prints four lines and `git ls-files -ci --exclude-standard` prints nothing. |
| REQ-008 | The three docs that describe the changed behavior match the code. | Each `rg` check in tasks T006, T008 and T009 prints its expected count. |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: research/research.md lists the improvements ranked by value and effort.
- **SC-002**: No iteration reads or names an excluded path.
- **SC-003**: Every fix has a check that fails on the code today and passes after the edit.
- **SC-004**: `bash -n`, shellcheck and `python3 -m py_compile` from `scripts/README.md` section 4 print `ok` after the last edit.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | pi with the DeepSeek V4.1 Flash route | Med: iterations fail if the route is down | Mark the iteration failed and stop after three in a row |
| Risk | An iteration reads an excluded path | High: private meeting content reaches an outside service | The prompt and strategy name the excluded paths, and each iteration is checked afterwards |
| Risk | A real folder named `Untitled` shares an export path with a `.` folder | Low: two folders export into one directory, and file names stay unique by date and title | Accepted. The existing empty-name case already maps to `Untitled` |
| Risk | The collector warns on every digest that holds such a meeting | Low: stderr noise only | Accepted. Gate the warning on `--open-actions` if the operator finds it loud |
| Risk | Peer edits touch the same scripts while this lands | Med: a stale line number | Re-read each cited range before the edit and halt on a mismatch |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- None
<!-- /ANCHOR:questions -->

---
