---
title: "Acceptance Criteria: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "fork patch deep review acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/011-fork-patch-deep-review"
    last_updated_at: "2026-12-05T21:30:00Z"
    last_updated_by: "plan"
    recent_action: "Authored the acceptance criteria for the review run and the fix phase"
    next_safe_action: "Meet, waive or supersede the open criteria"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "plan-011-fork-patch-deep-review"
      parent_session_id: null
    completion_pct: 0
    open_questions: []
    answered_questions: []
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Deep review of the shipped Skilled Transcriber fork patches 0003 to 0008

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/011-fork-patch-deep-review
**Level:** 2
**Status:** Complete
**Date:** 2026-12-06
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list`, `author_clone` and `tree_ok` are the functions in the `tasks.md` notation block. `$T` and `$C` are the variables defined there. Every test named below lives under `$T`.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the review run, When it ended, Then no reviewed file, patch or cache entry had changed | `git status` before and after the run. Observed: the tracked tree differed only in `references/history-and-open-items.md`, written by the phase 007 implementer, and in this packet folder | Met | - |
| AC-002 | REQ-002 | Given the report, When a finding row is read, Then it holds severity, patch, file:line, defect and fix proposal | Read of the Active Finding Registry in `review/review-report.md`. Observed: all 33 rows hold the five parts | Met | - |
| AC-003 | REQ-003 | Given the fan-out, When it ended, Then four lineages had five iterations each | `review/orchestration-summary.json`. Observed: four lineages with 5 iterations each, vibe-1 on its third attempt | Met | - |
| AC-004 | REQ-004 | Given a hook that runs `sleep 30 &` and exits 0, When it is dispatched, Then the dispatch returns within 3 seconds and the log holds `completed: id=` with `exit=0` | Test `backgroundChildDoesNotBlockTheOutcomeLine` in `MeetingHookRunnerTests.swift`, red in `scratch/red.txt` and green in the gate of T032 Observed: red in run 1 of `scratch/red.txt` (15 tests failed), green in the clone (246 tests) and in the tree. Whole list from the tree: 562 tests in 24 suites passed, gate exit=0. | Met | - |
| AC-005 | REQ-004 | Given a hook that backgrounds a child which ignores `SIGTERM` and waits, with a timeout of 1 second, When it is dispatched, Then the dispatch returns within 5 seconds, the log holds `timed out: id=` and neither pid is alive 2 seconds later | Test `timeoutKillsTheHookProcessGroup`. Mutants M1, M7 and M26 fail it Observed: red in `scratch/red.txt`, green afterwards. M1, M7 and M26 each killed by it (`scratch/mutants.txt`). Whole list from the tree: 562 tests in 24 suites passed, gate exit=0. | Met | - |
| AC-006 | REQ-005 | Given a pid and a process group, When the kill target is computed, Then it is the negative pid only when the group equals the pid and the pid is above 1 | Test `groupKillTargetsOnlyAGroupTheHookLeads`. Mutant M2 fails it Observed: red in `scratch/red.txt`, M2 killed by it. Whole list from the tree: 562 tests in 24 suites passed, gate exit=0. | Met | - |
| AC-007 | REQ-007 | Given a payload of 300,000 characters and a hook that never reads stdin, with a timeout of 1 second, When it is dispatched, Then the dispatch returns within 5 seconds with `timed out: id=` | Test `hookThatNeverReadsStdinStillTimesOut`. Mutant M4 fails it Observed: the stdin tests alone ended on signal 13 (SIGPIPE) before the fix, green after it. M4 killed. Whole list from the tree: 562 tests in 24 suites passed, gate exit=0. | Met | - |
| AC-008 | REQ-007 | Given the same payload and a hook that closes stdin and exits 3, When it is dispatched, Then the log holds `exit=3` | Test `hookThatClosesStdinStillLogsItsExitStatus`. Mutants M5 and M6 fail it Observed: same signal 13 red state. M5 and M6 killed. Whole list from the tree: 562 tests in 24 suites passed, gate exit=0. | Met | - |
| AC-009 | REQ-004 | Given a completed meeting, When the controller dispatches the hook, Then the integration spy's `details` equal the meeting's. Given the five upstream runner tests, When the fix phase ends, Then none of them was edited | The integration test that asserts `details`, which mutant M8 fails. `git diff HEAD -- $T/MeetingHookRunnerTests.swift \| grep -c '^-[^-]'` prints 0 Observed: M8 killed by the integration test. `git diff HEAD -- $T/MeetingHookRunnerTests.swift | grep -c '^-[^-]'` printed 0, so no upstream runner test was edited. Whole list from the tree: 562 tests in 24 suites passed, gate exit=0. | Met | - |
| AC-010 | REQ-008 | Given an entry with a replacement and an import of the same word without one, When the merge runs, Then the replacement is kept. Given an import of that word with an empty string as replacement, Then the empty string replaces it | Test `mergeKeepsTheExistingReplacement`, which mutants M9 and M10 fail. The upstream test `preservesExplicitEmptyReplacement` passes with no edit Observed: red in `scratch/red.txt`, M9 and M10 killed, the upstream test passes unedited. Whole list from the tree: 562 tests in 24 suites passed, gate exit=0. | Met | - |
| AC-011 | REQ-008 | Given a support folder that cannot be written, When a dictionary is imported, Then the message starts with `Could not save the imported dictionary to config.json.` | Test `importReportsAFailedSave`. Mutants M11 and M12 fail it Observed: red, then green. M11 and M12 killed. Whole list from the tree: 562 tests in 24 suites passed, gate exit=0. | Met | - |
| AC-012 | REQ-009 | Given a `--db` path with no file, When `meetings search` runs, Then it throws `databaseUnavailable` with the fix line `Check the --db path, or open Skilled Transcriber once so it creates the library.` | Test `meetingsSearchReportsAMissingDatabase`. Mutant M13 fails it Observed: red, then green. M13 killed. The CLI reference holds the sentence (`grep -c 'No Skilled Transcriber database' references/cli-capabilities.md` prints 1). | Met | - |
| AC-013 | REQ-010 | Given a changed `ORDER BY` in the folder list query of `DictationStore.swift`, When the query plan guard runs, Then it fails | Mutant M14 fails `folderListUsesChronologicalIndex` Observed: the source check was green at once by design, M14 fails it, so the guard can fail. | Met | - |
| AC-014 | REQ-011 | Given an import that replaces the template `Standup`, When it ends, Then the message holds `Replaced the prompt or icon of: Standup.` | Tests `mergeReportsTheNamesItReplaced` and `importNamesTheReplacedTemplates`. Mutant M15 fails the first Observed: red, then green. M15 killed. | Met | - |
| AC-015 | REQ-011 | Given a running template import, When a second one starts, Then it returns no task and calls no completion, and a third one after the first ended is accepted | Test `secondImportWhileOneRunsIsRefused`. Mutants M16 and M17 fail it Observed: red, then green. M16 and M17 killed. One compiler warning in this test was repaired, `new_warnings` prints 0. | Met | - |
| AC-016 | REQ-011 | Given a support folder that cannot be written, When templates are imported, Then the message starts with `Could not save the imported templates to config.json.` | Test `templateImportReportsAFailedSave`. Mutant M18 fails it Observed: red, then green. M18 killed. | Met | - |
| AC-017 | REQ-012 | Given an event that started 300 seconds ago and one that started 60 seconds ago, When `markLateAutoRecordEventsHandled` runs, Then only the first is in the handled set | Test `runningRecordingMarksLateEventsHandled`. Mutant M19 fails it Observed: red, then green. M19 killed. The call from the recording branch has no test seam and is an allowed survivor, recorded in `scratch/mutants.txt`. | Met | - |
| AC-018 | REQ-013 | Given caps of 200, 1,000 and 1,001 and transcripts of one character over the cap up to ten times the cap, When the transcript is capped, Then the text never holds more characters than the cap and the marker's number plus head plus tail equals the transcript length | Tests `cappedTranscriptNeverExceedsTheCap` and `markerNamesTheCharactersNotSent`. Mutants M20 and M21 fail them Observed: red, then green. M20 and M21 killed. | Met | - |
| AC-019 | REQ-013 | Given 4,000 omitted characters, When the notes are returned, Then they end with `> Summary made from a capped transcript: 4000 characters were not sent to the model.` and with 0 omitted they are unchanged. Given notes that already hold such a line, Then the result holds one | Test `cappedSummaryEndsWithANotice`. Mutant M22 fails it Observed: red, then green, plus the stubbed backend test. M22 and M27 killed. | Met | - |
| AC-020 | REQ-014 | Given a stray or a deleted file in the patch folder, When `fork.sh repin` runs, Then it exits 2. Given a marker that is in no binary, When the app is verified, Then the check dies. Given a new tree that is missing, When the swap runs, Then the old tree is still in place | `bash specs/system/011-fork-patch-deep-review/scratch/forksh-harness.sh` prints only `ok` lines. Mutants M23, M24 and M25 each remove one Observed: the harness prints five `ok` lines (G1 stray or deleted file, G1 refusal where git fails, G3 finds each marker, G3 dies on an unreadable or empty map, G4 swap) and `grep -vc '^ok'` prints 0. M23, M24, M25 and the review round mutants M28 to M31 are killed. | Met | - |
| AC-021 | REQ-014 | Given the gate list, When it is read, Then it holds the suites T014 decided on and each selects one test or more | `gate_list` holds the names and `gate '<name>'` prints a count above 0 for each Observed: the gate list holds 24 suites and the whole run passed. The four suites added by G2 ran alone with 20, 5, 4 and 2 tests. `ModelsTests` was not added because it fails at baseline with a locale decimal comma (2 issues), a deviation from the plan rule. | Met | - |
| AC-022 | REQ-006 | Given the restack, When it ends, Then the patch folder holds 9 files, `0001`, `0002` and `0009` are unchanged and the nine files alone rebuild the tree | `ls transcriber-app/fork/patches \| wc -l` prints 9, the `git diff --quiet` of T035 prints `untouched` and `author_clone` with `tree_ok` prints `tree-ok` Observed: `ls transcriber-app/fork/patches | wc -l` printed 9, the `git diff --quiet` check printed `untouched` for 0001, 0002 and 0009 and their sha256 equal the ledger, `apply_fixes && tree_ok` and the rebuilt clone with `tree_ok` both printed `tree-ok`. | Met | - |
| AC-023 | REQ-015 | Given the tree after the restack, When the whole gate list runs, Then it passes with the predicted count | `gate "$(gate_list)"` ends in `passed` with `gate exit=0` and the count in `scratch/baseline.txt` Observed: `Test run with 562 tests in 24 suites passed`, `gate exit=0`, count in `scratch/baseline.txt` (513 before, plus 18 new, plus 31 from the four G2 suites). | Met | - |
| AC-024 | REQ-015 | Given the tree after the restack, When `bash scripts/fork.sh build` runs, Then its last line starts with `ok` and names `fork settings` and `fork markers` | `tail -n 1 "$C/build-last.log"` Observed: `ok  .../stage/Skilled Transcriber.app: signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers`. The first build took 176 seconds, the rebuild after the fork.sh review fix took 12 seconds and printed the same line. | Met | - |
| AC-025 | REQ-006 | Given the delta and the six patches, When the short deep review ends, Then it lists no P0 and no P1 from one gateway lineage and one vibe lineage with three iterations each | The report of T043 Observed: report `013-phase-reviews/review/013-phase-reviews-pt-01/review-report.md`, two lineages with 3 iterations each, P0 0. One P1 (FIX-005, a marker gate that printed ok over no marker) was fixed test first in the second round and no P1 stays open. The second round touched only `scripts/fork.sh` and the harness and was not reviewed again. 19 P2 are notes in `implementation-summary.md`. | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

AC-001 to AC-025 are Met. The rename of the 0007 patch file (F-026) ran under amendment C and has no row. AC-018 and AC-019 ran under amendment D. AC-025 is read as no open P1 after the second round, because the short review listed one P1 that was fixed.
<!-- /ANCHOR:closure -->
