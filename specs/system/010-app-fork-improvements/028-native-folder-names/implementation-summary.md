---
title: "Implementation Summary"
description: "Built in the working tree on 2026-12-07: 36 folders under transcriber-app/native renamed to kebab-case, 815 files moved and every reference rewritten, with logic_changes=0 for the moves and path_only=ok for the references. Not staged, not committed."
trigger_phrases:
  - "native folder names implementation summary"
importance_tier: "normal"
contextType: "general"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/028-native-folder-names"
    last_updated_at: "2026-12-07T19:10:00Z"
    last_updated_by: "build-session"
    recent_action: "Built phase 028 in the working tree, unstaged, both reviews triaged"
    next_safe_action: "Wait for the operator's go-ahead, then make the two commits from the lists in scratch"
    packet_purpose: "Purpose: No folder under `transcriber-app/native` holds a capital letter, every reference follows, the history of each file stays readable through one pure rename commit and the rename map lets an upstream update find each file and each folder."
    blockers: []
    key_files:
      - "transcriber-app/native/Package.swift"
      - "transcriber-app/fork/conversion/renames.json"
      - "scripts/fork.sh"
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-028-native-folder-names"
      parent_session_id: null
    completion_pct: 90
    open_questions: []
    answered_questions: []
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
| **Spec Folder** | 028-native-folder-names |
| **Completed** | Built on 2026-12-07, unstaged. The two commits wait for the operator |
| **Level** | 2 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:what-built -->
## What Was Built

No folder under `transcriber-app/native` holds a capital letter in the working tree. The 36 capitalized folders now have kebab-case names, and the 815 tracked files under `native/` sit in them with the same content and the same file names. Every reference to a native path follows. No module, target, product, package or file was renamed. Nothing is staged and nothing is committed. The two commits wait for the operator's go-ahead.

### Phase 28: native-folder-names

- The moves: `move_files.py` of phase 015 printed `moved=815` in the tree. In the rehearsal clone the moves commit holds 815 lines `R100` and 0 others, and `logic_diff.py` prints `logic_changes=0 files_checked=815` for it.
- The references: `rewrite_refs.py` printed `rewritten=63 replacements=201 hand=50`. The 63 files are the 59 planned, `transcriber-app/NOTICE`, the two `NOTICE` files of the UI package and `ai-icon.swift`. `rewrite_refs.py verify` prints `path_only=ok files=63`.
- The notice lines: only the folder path changed, by the operator's answer. 21 license files exist at `HEAD`, 19 of them moved and 0 differ in content.
- The bundled folders were renamed, by the operator's answer, and the four string lookups in three app sources follow.
- The UI package keeps its product name. The main manifest names it with `package: "ai-elements-swift"`.
- The rename map holds 857 entries: 706 changed values, 109 added files and 36 folder pairs.
- The delta file grew from 68 to 69 lines. The new line is the manifest of the UI package, which gained two `path:` arguments.
- `kebab_names.py` compares folder names without case and reads renamed Swift files only in `refs` and `rewrite`. Two new tests hold the two changes.
- The hand-written additions: the folder rule in `code-conventions.md`, the row of this phase in the fork README, a paragraph in the tool README and a dated timeline line.

### Files Changed

| File | Action | Purpose |
|------|--------|---------|
| 815 files under `transcriber-app/native` | Moved on disk, not staged | The 36 renamed folders. The list is `scratch/commit-1-renames.txt` |
| 69 paths of `scratch/commit-2-paths.txt`, 19 of them moved files | Changed, not staged | The 63 rewritten files, the tool and its tests, the rename map, the delta file, the tool README and the timeline |
| `transcriber-app/fork/conversion/kebab_names.py` and `test_kebab_names.py` | Changed, not staged | The tool change and two tests |
| `transcriber-app/fork/conversion/renames.json` | Changed, not staged | 857 entries |
| `transcriber-app/fork/conversion/fork-delta.txt` | Changed, not staged | 69 lines |
| `transcriber-app/fork/README.md`, `transcriber-app/fork/code-conventions.md`, `transcriber-app/fork/conversion/README.md` and `references/history-and-open-items.md` | Changed, not staged | The hand-written additions and the gate review fixes |
| `scripts/fork.sh` | Changed, not staged | Four lines out and four in |
| `spec.md`, `tasks.md`, `acceptance-criteria.md`, `implementation-summary.md` and `goal.md` of this folder | Updated | The built state, the evidence and the deviations. The packet docs are git-ignored |
<!-- /ANCHOR:what-built -->

---

<!-- ANCHOR:how-delivered -->
## How It Was Delivered

The build started on 2026-12-07 on the operator's go-ahead `Build it`. The operator first answered the eight questions of `spec.md`, and the docs were amended for the answers and validated. The orchestrating session ran every move, rewrite and check itself.

It made a rehearsal clone of the repository at `8bb16c7` under the cache and moved the files there in a commit of its own. Six hunters on DeepSeek routes read worktrees of the clone for missed references, read-only. They came back with no new hand row. Meanwhile the session rewrote the references in the clone, proved them path-only, applied the tool change with its two tests, updated the rename map and wrote the delta file again. The whole gate list passed against the clone. The clone holds three commits: moves, references and tools.

Then the session moved the 815 files in the tree on disk, without staging, and applied the diff of the clone's references and tools with `git apply`. 0 of the 1104 tracked paths differ from the clone. The tree checks, the gate, the build and the license check ran from the tree.

The session handed over at 18:36Z because its context was nearly full, and a new session continued from `scratch/state.md`. The read-only gate review returned five P2 findings. All five were real and were fixed in the clone, which amended the tools commit to `e743eac`. The difference went into the tree as `fix1.diff`, and the byte comparison printed 0 again. After the fixes the delta check, the tree logic line, the UI package tests and the search for folder mentions ran. The short fan-out review then ran in a scratch clone with two lineages of three iterations each. It wrote four P2 findings and no P0 or P1. Two were fixed, the `project.yml` row of `spec.md` and one sentence of the tool README, which amended the tools commit of the clone to `e20a145`. After that fix the gate, the build and the delta check ran once more from the tree and each passed.

### Hunters

| Hunt | Routes | Result |
|------|--------|--------|
| A | `vibe`, `go` | No finding that needs a path edit |
| B | `vibe`, `devin` | Every finding already covered or no path |
| C | `devin`, `go` | Every finding already covered or no path. Both read the rewritten cell of `code-conventions.md` line 166 as a claim about SwiftPM, so that cell was reworded |

Every worktree printed only `?? HUNT/`. No route printed `429` as an error, and no hunt was dispatched a second time. The verdicts are in `scratch/hunt-findings.txt`.
<!-- /ANCHOR:how-delivered -->

---

<!-- ANCHOR:decisions -->
## Key Decisions

| Decision | Why |
|----------|-----|
| Moves by file, not by folder | Every file lands in a folder that does not exist yet, so no move changes case only and no two-step move is needed on this disk |
| The folder pairs go into `renames.json` | `logic_diff.py` then accepts a path that differs only by folder names, and the delta file grows by one line and not by about 25 |
| `package: "ai-elements-swift"` in the product line | SwiftPM takes the identity of a local package from its folder. This fix changes one string and keeps the main manifest out of the delta file |
| A rehearsal clone of the whole repository | The references sit inside and outside `transcriber-app/`, so the work copy of the earlier phases does not hold them all |
| Two commits | One commit would hide the 19 moved files that also change and lose the proof that 815 files moved unchanged |
| Path words only in the notice lines | The operator's answer to question 1. The license text stays byte for byte |
| Fixes go through the clone | The tree gets the clone's diff, so the byte comparison stays the proof that the tree equals the clone |

### Deviations

| Deviation | Why |
|-----------|-----|
| Moves on disk, not staged | `move_files.py` of phase 015 moved the files without staging. The first commit is built from the index with `stage_moves.py` after the go-ahead |
| Hunt worktrees under `/private/tmp` | They sat under `/private/tmp/transcriber-fork-028/wt`, so no brief holds the account name |
| New sample names in the two tests | With the first sample names `dangling` printed 109. The new names are already in the dangling list, so it stays 107 |
| `dangling=105` in the tree | The tool lists files from the index, which still names the old paths while the moves are unstaged. The clone holds the same bytes committed and prints 107 |
| One reworded cell in `code-conventions.md` | Two hunters read the rewritten cell as a claim about SwiftPM. It now reports that both packages keep their tests under `tests/` |
| The kept-by-design list is 65 lines | Planned 75, first run 66. The notice rewrite removed 13 lines, 4 new lines name an old path as an example, a bundle path or a label, and one docstring line went with a gate review fix |
| A failed first gate run from the tree | Run 1 ran beside the tool tests at load 7.2 and failed only in `permitWaitDoesNotConsumeActiveBudget()`. Run 2 alone passed |
| The Verify of T025 counts the wrong text | `LocalVQE runtime` stands once, as the packaging line. The rebuild header stands 0 times and the 13 runtime files are dated before the phase, so the runtime was reused and not rebuilt |
| The fork README updated beyond its row | The sentence on `712 entries`, its conventions row and its check section line, which read `delta=same files=54` and now reads `delta=same files=69` |
| Tree logic line `logic_changes=5` | The tree holds the moves and the references at once. The proof of the moves alone is the clone line with the byte comparison |
| xcodegen installed after the build | The operator chose `Install via Homebrew and check`. Undo: `brew uninstall xcodegen` |
| Five P2 fixes after the gate | The gate review findings were wording and counts in three documents and one docstring, fixed through the clone |
<!-- /ANCHOR:decisions -->

---

<!-- ANCHOR:verification -->
## Verification

| Check | Result |
|-------|--------|
| Setup | `prev-ok` and a clean tree. `folders=36 files=815 case-only-paths=0 collisions=0`, `lists-ok`. 36 capital folders, 815 tracked files, 0 untracked or ignored, 14 `path:` lines. Upstream base `ecc2af2` |
| Moves | Clone: `applied=815`, 815 lines `R100` and 0 others, 0 capital folders. Tree: `moved=815`, 0 capital folders, 815 files under `transcriber-app/native`. The base name `diff` prints nothing |
| Path-only | `path_only=ok files=63`. Control with the planned hand list of 21 rows: `path_only=failed` |
| Logic of the moves | Clone `HEAD~3..HEAD~2`: `logic_changes=0 files_checked=815`. Tree: `logic_changes=5 files_checked=815`, the five moved files that the references also changed |
| Logic of the references | Clone `HEAD~2..HEAD` at `c20ffa8`: `logic_changes=33 files_checked=69`, with three code files, `kebab_names.py`, `test_kebab_names.py` and `native/ai-elements-swift/Package.swift` |
| Checker | `violations=0` on the clone and on the tree |
| Tool tests | `Ran 246 tests` and `OK`, then `Ran 247 tests` and `OK` with the negative test the operator asked for after the build. Control 1 fails `test_target_and_test_source_are_found_under_lowercase_folders`. Control 2 fails `test_refs_and_rewrite_skip_folders_and_files_that_kept_their_name`. Both controls ran twice |
| Rename map | `entries=857 changed=706 files-added=109 folders-added=36`. 0 values missing, 0 tracked files under `native` not a value, with `LC_ALL=C sort` |
| Dangling names | Clone `dangling=107`. Tree `dangling=105`, read from the index while the moves are unstaged |
| Delta | Before: `delta=same files=68`. Clone write: 69 lines, `delta-file-ok`. From the tree after the gate review fixes: `delta=same files=69` |
| Gate baseline | `Test run with 906 tests in 43 suites passed after 23.960 seconds.`, `gate exit=0`, 904 names equal to the list of phase 020, 948 `passed after` lines. Tool tests `Ran 244 tests` and `OK` |
| Gate, clone | `Test run with 906 tests in 43 suites passed after 21.264 seconds.`, `gate exit=0`, names equal to the baseline. 724 compile lines and 0 lines with `native/TranscriberNative` |
| Gate, tree | Run 1: `gate exit=1`, failed only in `permitWaitDoesNotConsumeActiveBudget()` under the session's own load, and that name was missing. Run 2 alone: `Test run with 906 tests in 43 suites passed after 20.767 seconds.`, `gate exit=0`, the names `diff` prints nothing |
| Build | `build exit=0`. The last line starts with `ok` and ends with `fork markers`. The LocalVQE runtime was reused, not rebuilt: the one match of `LocalVQE runtime` is the packaging line |
| UI package tests | Clone and tree: `Executed 15 tests, with 0 failures`, exit 0. No `.build` folder left in the tree |
| Byte comparison | 0 of 1104 tracked paths differ from the clone, after the first apply and again after `fix1.diff` |
| License files | 21 at `HEAD`, 19 moved, 0 differ in content. `transcriber-app/NOTICE`: 8 changed lines, four out and four in |
| Kept-by-design mentions | `find_refs.py` on the clone at `e743eac`: 65 lines, now in `scratch/refs-left-by-design.txt` |
| Must not change | `UPSTREAM.json` and `markers.json` untouched. `scripts/fork.sh`: 8 changed lines, four out and four in |
| Links | Equal to `links-before.txt`. `git worktree list` prints 1 |
| Scope | 865 new or changed paths, all in `commit-1-renames.txt` or `commit-2-paths.txt`. Nothing staged |
| Hygiene | On the clone diff: 0 added lines with a spec path, phase number or task id, 0 with a mail address. 6 `name:` lines, three out and three in, every value unchanged |
| xcodegen | Confirmed after the build by the main session on the operator's answer `Install via Homebrew and check`: xcodegen 2.49.0, `xcodegen generate` on a copy of the renamed tree printed `Created project`, the project names the new folders 11 times and the old ones 0 times, and a control with a missing folder fails with `missing source directory` |
| Gate review | `COMMENTED`, P0 0, P1 0, P2 5. All five real and fixed through the clone, tools commit now `e743eac` |
| Fan-out review | Part `013-phase-reviews-pt-14`, two lineages with three iterations each in a scratch clone. Merged verdict `FAIL` from the terminal gate `coverage`, P0 0, P1 0, P2 4. Two fixed, two accepted, and one more that the lineage resolved itself does not hold (`scratch/review-triage.txt`). Tools commit of the clone now `e20a145`. Links unchanged |
| Final state | After both review fixes 0 of 1104 tracked paths differ between the clone and the tree. Gate from the tree: 906 tests in 43 suites passed, `gate exit=0`, the same 904 names. Build from the tree: `build exit=0` with the `ok` line, and the runtime was reused again. Delta from the tree: `delta=same files=69` (`scratch/delta-final.txt`) |
| Phase docs validate | `validate.sh --recursive --strict` on the parent exits 0 with `RESULT: PASSED` for 29 folders and 0 `FAILED`, after `repair-derived.cjs --apply` on this folder |
<!-- /ANCHOR:verification -->

---

<!-- ANCHOR:limitations -->
## Known Limitations

1. **Not committed.** The phase sits in the working tree, unstaged. The two commits wait for the operator's go-ahead. AC-001, AC-002 and AC-012 read the commits.
2. **xcodegen is confirmed after the build.** Confirmed after the build by the main session on the operator's answer `Install via Homebrew and check`: xcodegen 2.49.0, `xcodegen generate` on a copy of the renamed tree printed `Created project`, the project names the new folders 11 times and the old ones 0 times, and a control with a missing folder fails with `missing source directory`.
3. **A case-sensitive volume was not tested.** Every check ran on this disk, which ignores case.
4. **`logic_diff.py` has a blind spot.** With folder pairs in the map it no longer sees a string that changes from a folder name to its kebab form. The path-only proof covers that for this phase.
5. **The upstream cost is not measured here.** A later phase measures how many more conflicts the folder renames add.
6. **The widened folder match is not pinned by a negative test.** `_swiftpm_target` takes `sources` and `tests` in any case. The tree holds no folder of that name outside the four package roots, so the tool reads this tree as before.
<!-- /ANCHOR:limitations -->

---
