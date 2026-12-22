---
title: "Implementation Summary"
description: "Built on 2026-12-06: 712 Swift files renamed to kebab-case and every reference updated. Committed as 37f1289 and 737fbfe on 2026-12-07, both pushed."
trigger_phrases:
  - "file names implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/015-file-names"
    last_updated_at: "2026-12-07T12:00:00Z"
    last_updated_by: "doc-repair"
    recent_action: "Recorded commits 37f1289 and 737fbfe, both pushed, and the rulings of 2026-12-07"
    next_safe_action: "Nothing is left in this phase. Phase 016 may start"
    packet_purpose: "Purpose: Every Swift file but `main.swift` and `Package.swift` has a kebab-case name, every reference follows, the history of each file stays readable through one pure rename commit and a rename map lets an upstream update find each file."
    blockers: []
    key_files:
      - "transcriber-app/fork/conversion/renames.json"
      - "scripts/fork.sh"
      - "transcriber-app/fork/README.md"
      - "transcriber-app/native/TranscriberNative/Package.swift"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-015-file-names"
      parent_session_id: null
    completion_pct: 100
    open_questions: []
    answered_questions:
      - "Built file name, reworded rows, 712 and the gate list: Accept all four, 2026-12-07"
      - "Fan-out review: Accept the proof, no review, 2026-12-07"
      - "Brand list: Add iPhone and QoL, 2026-12-07"
---
<!-- SPECKIT_TEMPLATE_SOURCE: impl-summary-core | v2.4 -->
# Implementation Summary

<!-- SPECKIT_LEVEL: 2 -->
<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

---

<!-- ANCHOR:metadata -->
## Metadata

| Field | Value |
|-------|-------|
| **Spec Folder** | 015-file-names |
| **Completed** | 2026-12-07. Committed as `37f1289` and `737fbfe`, both pushed |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

Every Swift file under `transcriber-app/` but `main.swift` and the two `Package.swift` files has a kebab-case name, on disk and in the index. Every reference to a file by name follows. The phase landed as `37f1289`, 712 pure renames, and `737fbfe`, the reference updates in 46 files. Both are on `origin/main`.

### Phase 15: file-names

- 712 files were renamed. The plan says 710. `013-code-conventions/scratch/counts.txt` holds 715 Swift files, and that file wins. The operator accepted 712 on 2026-12-07.
- `renames.json` holds 712 entries. The check printed `renames=712 collisions=0 case-only=2`.
- The tool rewrote 189 mentions in 31 files of the app tree and 60 in four files of the fork layer and `references/`.
- Four mentions needed a hand edit, because the word rule of the tool does not see them: a file name built from two strings in `fork-query-plan-tests.swift`, two comments where the name stands before a full stop and one glob in a plan document.
- The base name `LLM.swift` is never rewritten. It is also the name of an outside library, and all 13 mentions mean the library. One of them is the package name in `Package.swift`.
- `scripts/fork.sh` gained five suite names in `TEST_FILTERS` and lost `CustomWordMatcherTests`, which matched a file name and no suite. A filter used to reach a second suite of a file through the file name. After the rename the gate ran 866 tests in 38 suites. With the five names it runs the baseline of 906 tests in 43 suites again.
- The brand list of the kebab rule gained `IPhone` and `QoL` by the operator's answer of 2026-12-07. Three files are named `iphone-bridge-card.swift`, `iphone-bridge-links.swift` and `qol-tests.swift`, not the `i-phone-` and `qo-l-` names of the rehearsal.
- `fork-delta.txt` names the 15 files the fork added by their new names. Its 39 other lines are upstream paths and did not change.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| 712 Swift files under `transcriber-app/native` and `transcriber-app/scripts` | Renamed | Kebab-case name, content identical. First commit |
| 40 files under `transcriber-app/` | Changed | The file names in them. The list is `scratch/commit-2-paths.txt` |
| `transcriber-app/fork/conversion/renames.json` | Changed | 712 entries, old path to new path |
| `transcriber-app/fork/conversion/exclusions.txt`, `fork-delta.txt`, `test_convention_check.py`, `transcriber-app/fork/code-conventions.md` | Changed | Tree paths under their new names |
| `transcriber-app/fork/README.md` | Changed | Mentions, the row for this phase and the note on the gate list |
| `scripts/fork.sh` | Changed, not in the plan | Five suite names added, `CustomWordMatcherTests` removed and two comment lines |
| `transcriber-app/fork/conversion/kebab_names.py`, `test_kebab_names.py`, `README.md` | Changed, not in the plan | The brand list gained `IPhone` and `QoL` |
| `references/data-model.md`, `references/history-and-open-items.md` | Changed | One mention and one timeline line |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The orchestrator ran `/speckit:implement` in autonomous mode on 2026-12-06 and ran every check itself. The rename was rehearsed in a work copy first, with a gate run, and then repeated in the tree.

Three read-only hunters looked for references the name search misses. The hunter on `go` and the hunter on `vibe` finished. The hunter on `devin` failed at once, because the daily quota was used up, and its slice ran on `go`. No dispatch was retried for a failed check. All three reports agree. They are in `scratch/references.txt`, and each finding was opened and checked before it was used. `codex` and the LLM Gateway were not used.

This run may not stage. So the files were moved with a plain rename on disk, not with `git mv`. The two commits were then rehearsed in a throwaway clone of the repository. The first commit comes from the index alone: `scratch/stage_moves.py` turns the index records of the mapped paths into moves, so every entry keeps its blob and git shows 712 lines `R100`. The second commit is a plain `git add` of four paths.

The recipe below was written for the commit task. The commits landed on 2026-12-07 as `37f1289` and `737fbfe`. The second holds three files more than `scratch/commit-2-paths.txt`, the brand list change, so step 4 as written no longer matches it. Which steps the commit task ran is not on file. The recipe, from the system folder:

1. `git ls-files -s -z -- transcriber-app | python3 -I specs/system/010-app-fork-improvements/015-file-names/scratch/stage_moves.py transcriber-app/fork/conversion/renames.json transcriber-app | git update-index -z --index-info`
2. `git diff --cached -M100% --name-status | grep -c '^R100'` must print 712, and the same with `grep -vc` must print 0. Then commit.
3. `git add -A -- transcriber-app scripts/fork.sh references/data-model.md references/history-and-open-items.md`
4. `git diff --cached --name-only | sort | diff - specs/system/010-app-fork-improvements/015-file-names/scratch/commit-2-paths.txt` must print nothing. Then commit and push both.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Plain renames on disk, no `git mv` | The run may not stage. The index recipe makes the pure rename commit later, and a clone proved it |
| `LLM.swift` stays in every reference | Every mention means the outside library. A rewrite would change the package name in the manifest |
| Five suite names in `TEST_FILTERS` | Without them the gate loses 40 tests. The names are type names, so a later rename cannot drop them again |
| The built file name in `fork-query-plan-tests.swift` was edited | The test reads `dictation-store.swift` and is in the gate. `logic_diff.py` lists the file, because the string is no whole file name. The operator accepted it on 2026-12-07 with `Accept all four` |
| Files under the excluded vendored folders keep their content | `TranscriberLLM/README.md` and `generation-limit.patch` name the library and its upstream path |
| The fan-out review was not run | Its lineages start in the repository root, which this run may not do. The operator ruled on 2026-12-07 `Accept the proof, no review` |
| AC-003 and AC-004 were reworded to what is measured | The planned counts of 0 could not hold. The operator accepted the rows on 2026-12-07 with `Accept all four` |
| `IPhone` and `QoL` joined the brand list | The operator's answer of 2026-12-07 `Add iPhone and QoL` |
| Worktrees of the hunters sat under `/private/tmp` | The briefs then hold no path with the account name |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Map | `renames=712 collisions=0 case-only=2` |
| Tool tests | `Ran 235 tests`, `OK` |
| Checker | `violations=1249`, unchanged |
| Gate from the tree | `Test run with 906 tests in 43 suites passed`, exit 0, twice on 2026-12-06. The test names equal the baseline. `$C/gate-last.log` of 2026-12-07 06:58, from a build copy with the final names, ends with the same result line |
| Build | 2026-12-06: `build exit=0`. The `ok` line ends with `fork settings, fork markers`. All 11 literals are in the staged app. No log of a build after the brand list change is on file |
| Delta | `delta=same files=54`, again on 2026-12-07 at `737fbfe` |
| First commit | In the clone 712 lines `R100`, 0 others. At `37f1289` the same, read on 2026-12-07 |
| Second commit | In the clone 43 files, and the clone tree equalled the working tree. `737fbfe` holds 46 files: the 43 and the brand list change in `kebab_names.py`, `test_kebab_names.py` and the tool `README.md` |
| File name criterion | 0 base names with a capital or an underscore, in the clone and at `737fbfe` |
| History | `git log --follow` prints 7 lines for `controller.swift` |
| Logic comparison, code folders | `logic_changes=2 files_checked=722`: one workflow file and the test with the built name. The same over the pushed commits on 2026-12-07 |
| Old names left | 1511 lines, all in files that hold old names by design. See `scratch/old-names-left.txt`. The same counts per file at `737fbfe`, and `dangling=105` |
| Acceptance | 8 criteria, 8 Met, none waived. AC-003, AC-004 and AC-008 were reworded by the operator's answers of 2026-12-07. Checklist: P0 8 of 8, P1 9 of 9, P2 1 of 1. See `acceptance-criteria.md` |
| Phase docs validate | See the validate task |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Committed and pushed.** The phase is `37f1289` and `737fbfe` on `main`, pushed to `origin/main`. Nothing about the commit is open. `scratch/commit.txt` holds only the id of `737fbfe`, so the first commit is read as its parent.
2. **`logic_diff.py` does not print 0.** It lists every changed file that is no code, by its byte rule, and one test. An independent check in `scratch/name_only_proof.py` shows which files differ by mapped names only. AC-003 now states the two files, by the operator's answer of 2026-12-07.
3. **The map holds paths relative to `transcriber-app/`.** A comparison over the commits of this repository needs each path prefixed. AC-003 does that in its command.
4. **Old names stay in 14 files by design.** The map, a test fixture, the delta file, tool tests, rule examples and the library name `LLM.swift`. AC-004 now states that, by the operator's answer of 2026-12-07.
5. **The review did not run.** The operator ruled on 2026-12-07 `Accept the proof, no review`. No review part exists for this phase.
6. **`refs` and `dangling` read the index.** Before the commit they missed the renamed files, so both were measured in the clone. Both were measured again at `737fbfe`.
7. **The word rule of `kebab_names.py` misses a name before a full stop and a name built from parts.** Two comments and one test string were found by the hunters and by a wider search. The tool was not changed.
8. **One upstream script reads history by name.** `transcriber-app/scripts/benchmark_dictation_pipeline.sh` runs `git show` for three files at an older commit. With a baseline from before the rename it finds no file. The script was not changed.
9. **Upstream's shard filters were not checked for the file name effect.** The fork does not run upstream's CI.
10. **The gate fails on the first commit alone.** Its tests still name source files by the old names. The fork README says so. Whether that commit compiles was not tried.
11. **The rehearsal predates the brand list change.** The clone, `scratch/commit-1-renames.txt` and `scratch/commit-2-paths.txt` hold the names `i-phone-bridge-card.swift`, `i-phone-bridge-links.swift` and `qo-l-tests.swift`. The pushed commits hold the eight-word names. The checks of 2026-12-07 above ran on the pushed state.
12. **The tool README says six brand words and lists eight.** Line 133 of `transcriber-app/fork/conversion/README.md` reads `The six brand words` before the eight names. This phase did not fix it.
<!-- /ANCHOR:limitations -->

---
