---
title: "Tasks: Skilled Transcriber improvement research"
description: "Ordered tasks for the five Skilled Transcriber quick wins. Each task names one file, its line range and a verify command with its expected output."
trigger_phrases:
  - "Skilled Transcriber quick wins tasks"
  - "Skilled Transcriber export move tasks"
  - "Skilled Transcriber gitignore database copies"
  - "Skilled Transcriber quick wins"
importance_tier: "normal"
contextType: "general"
---
# Tasks: Skilled Transcriber improvement research

<!-- SPECKIT_LEVEL: 1 -->
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->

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

Run every command from the system root. `$FX` is `${TMPDIR:-/tmp}/transcriber-fx`, the fixture folder T001 builds. `$PK` is `specs/system/008-improvement-research`. No task opens the live library or runs `transcriber-cli`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup

- [x] T001 Build the throwaway fixture and record the failing baseline (`specs/system/008-improvement-research/scratch/build-fixture.py`). Verify: `rm -rf $FX && mkdir -p $FX && python3 -I $PK/scratch/build-fixture.py $FX && ls $FX` prints `fx.db` and `out`, and `python3 -I $PK/scratch/hook-order-check.py 2>&1 | tail -2` prints `failed filing (exit, moves started): (1, 1)` then `filed (exit, moves started): (0, 1)`. Evidence: fixture holds `fx.db` and `out`. Baseline hook check printed `(1, 1)` then `(0, 1)`. Baseline T005, T007 and T010 checks failed (no warning, a `wrote   ../` line, 0 ignore lines).
- [x] T002 Re-read every cited range and halt on a mismatch (`scripts/file_new_meeting.py:409-419`, `scripts/export_notes.py:161-180`, `scripts/collect_meetings.py:40-46` and `:196-197`, `SKILL.md:58`, `.gitignore:1-20`). Verify: `sed -n 414p scripts/file_new_meeting.py` prints `    finally:`, `sed -n 178p scripts/export_notes.py` prints the `parts.append(name.replace("/", "-").strip() or "Untitled")` line, `sed -n 196p scripts/collect_meetings.py` prints `        sections = split_sections(notes)` and `sed -n 58p SKILL.md | rg -c 'Act with a rollback'` prints 1. Evidence: all four sed and rg checks matched, so no line had moved.

<!-- /ANCHOR:phase-1 -->
---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Start the export move on the success path only: change `finally:` to `else:` and keep the indented `try` and `except OSError` body, with a one-line comment that the move starts only after a filing that returned (`scripts/file_new_meeting.py:414-419`). Verify: `python3 -I $PK/scratch/hook-order-check.py 2>&1 | tail -2` prints `failed filing (exit, moves started): (1, 0)` then `filed (exit, moves started): (0, 1)`, and `python3 -m py_compile scripts/file_new_meeting.py` exits 0. Evidence: hook check prints `(1, 0)` then `(0, 1)`, `py_compile` exit 0.
- [x] T004 [P] Add the restore recipe to rollback step 4: quit Skilled Transcriber, copy the dated backup (`transcriber-backup-<date>-before-<reason>.db`, or the path `move_meetings.py` prints) over `transcriber.db` and delete `transcriber.db-wal` and `transcriber.db-shm` beside it (`SKILL.md:58`). Verify: `sed -n 58p SKILL.md | rg -o 'transcriber-backup-<date>-before-<reason>\.db|Skilled Transcriber\.db-wal|Skilled Transcriber\.db-shm' | sort -u | wc -l` prints 3. Evidence: the check prints 3.
- [x] T005 [P] Name the unread action headings in a constant `UNREAD_ACTION_SECTIONS = ("Commitments", "Next Steps", "Decision and Next Steps")` beside `RECAP_SECTIONS`, and after `split_sections(notes)` print one stderr line per meeting and present heading, reading `Warning: meeting <id> has a "<heading>" section that --open-actions does not read. Only "Action Items" is.` (`scripts/collect_meetings.py:40-46` and `:196-197`). Verify: `python3 -I scripts/collect_meetings.py --open-actions --db $FX/fx.db --from 2026-11-30 --to 2026-12-02 2>&1 >/dev/null | rg -c 'meeting 1 has a "Commitments"'` prints 1, and the same command with `2>/dev/null | rg -c '^### '` prints 2. Evidence: warning count 1, stdout `### ` count 2. Both failed before the edit.
- [x] T006 [P] State the warning in the open-items feature entry, in the paragraph that says it reads the `Action Items` section (`feature-catalog/operations/open-action-items.md:24`). Verify: `rg -c 'Commitments' feature-catalog/operations/open-action-items.md` prints 1. Evidence: `rg -c Commitments` prints 1.
- [x] T007 [P] Reject `.` and `..` parts in the export path builder: compute `part = name.replace("/", "-").strip()` and append `part` unless it is empty, `.` or `..`, in which case append `Untitled` (`scripts/export_notes.py:176-179`). Verify: `python3 -I scripts/export_notes.py --all --dry-run --db $FX/fx.db --out $FX/out | rg -c '^wrote   Untitled/'` prints 2, the same command piped to `rg -c '^wrote   \.'` prints 0, and `ls $FX/out | wc -l` prints 0 because a dry run writes nothing. Evidence: `Untitled/` count 2, no `wrote   .` line, `ls $FX/out | wc -l` prints 0, `py_compile` exit 0.
- [x] T008 [P] State the `Untitled` rule in the guards section of the export entry (`feature-catalog/filing/notes-export-tree.md:31`). Verify: `rg -c 'Untitled' feature-catalog/filing/notes-export-tree.md` prints at least 1. Evidence: `rg -c Untitled` prints 1.
- [x] T009 [P] State the guarded export start in the hook entry, in the paragraph that mentions the journal and `--dry-run` (`feature-catalog/filing/post-meeting-hook.md:33`). Verify: `rg -c 'only after the filing' feature-catalog/filing/post-meeting-hook.md` prints 1. Evidence: `rg -c "only after the filing"` prints 1.
- [x] T010 [P] Add the four ignore rules in one commented block after the `meeting-notes/` block: `*.db`, `*.db-wal`, `*.db-shm` and `/config.json` (`.gitignore:13`). Verify: `git check-ignore -v transcriber.db transcriber.db-wal transcriber.db-shm config.json | wc -l` prints 4, `git ls-files -ci --exclude-standard | wc -l` prints 0 and `git check-ignore scripts/config.json; echo $?` prints 1. Evidence: `git check-ignore -v` prints 4 lines, `git ls-files -ci --exclude-standard` prints 0, `scripts/config.json` exits 1.

<!-- /ANCHOR:phase-2 -->
---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification

- [x] T011 Run the script gate from `scripts/README.md` section 4 with the bytecode kept out of the tree (`scripts/`). Verify: `export PYTHONPYCACHEPREFIX=$FX/pyc; for s in scripts/*.sh; do bash -n "$s" && shellcheck "$s" || exit 1; done && for f in scripts/*.py; do python3 -m py_compile "$f" || exit 1; done && echo ok` prints `ok`. Evidence: the gate printed `ok`.
- [x] T012 Review the diff for scope: only the files named in the spec's Files to Change table changed. Verify: `git status --short` lists exactly `.gitignore`, `SKILL.md`, the three `scripts/` files and the three `feature-catalog/` files, plus the `.skilled` and `.opencode` links while they exist. Evidence: `git status --short` lists the eight named files plus the four temp links.
- [x] T013 Delete the fixture and confirm the live library and the notes were never touched (`$FX`). Verify: `rm -rf $FX && ls $FX 2>&1 | rg -c 'No such file'` prints 1, and `git status --short meeting-notes local-settings.json | wc -l` prints 0. Evidence: `$FX` removed (`No such file` count 1) and `git status --short meeting-notes local-settings.json | wc -l` prints 0.
- [x] T014 Run strict validation on this packet after the last doc edit (`specs/system/008-improvement-research/`). Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/008-improvement-research --strict` prints `RESULT: PASSED`. Evidence: see the validation line in implementation-summary.md.

<!-- /ANCHOR:phase-3 -->
---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks marked `[x]`
- [x] No `[B]` blocked tasks remaining
- [x] Each fix's check failed on the baseline from T001 and passes after its task
<!-- /ANCHOR:completion -->
---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: See `spec.md`
- **Plan**: See `plan.md`
- **Evidence**: See `research/research.md` sections 1 and 2

<!-- /ANCHOR:cross-refs -->
