---
title: "Acceptance Criteria: Phase 28: native-folder-names"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record or superseded by one."
trigger_phrases:
  - "native folder names acceptance criteria"
importance_tier: "important"
contextType: "implementation"
_memory:
  continuity:
    packet_pointer: "system/010-app-fork-improvements/028-native-folder-names"
    last_updated_at: "2026-12-07T19:10:00Z"
    last_updated_by: "build-session"
    recent_action: "Recorded the built phase: ten rows Met, four rows wait"
    next_safe_action: "Run the fan-out review, then make the two commits on the operator's go-ahead"
    blockers: []
    key_files: []
    session_dedup:
      fingerprint: "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      session_id: "scaffold-028-native-folder-names"
      parent_session_id: null
    completion_pct: 85
    open_questions:
      - "None. A missing xcodegen is recorded as not confirmed"
    answered_questions:
      - "Rename all, new phase, 2026-12-07"
      - "028, run before 021, 2026-12-07"
      - "Questions 1 to 8 of spec.md section 10, 2026-12-07"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 28: native-folder-names

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/028-native-folder-names
**Level:** 2
**Status:** In Progress
**Date:** 2026-12-07
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it. A new row takes the highest AC-ID plus one.

`gate`, `gate_list`, `gate_names`, `delta_bg` and `capital_folders` are the functions in the `tasks.md` notation block. `$SC`, `$C`, `$RC`, `$U` and `$K` are the variables defined there.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the first commit of this phase, When its changes are listed with exact rename detection, Then all 815 are pure renames | `git show -M100% --name-status --format= "$(tail -n 1 scratch/commit.txt)~1" \| grep -c '^R100'` prints 815 and the same command with `grep -vc '^R100'` prints 0 Not observed yet: the command reads `scratch/commit.txt`, which the commit task writes after the operator's go-ahead. Observed 2026-12-07 on the clone: the commit `moves` showed 815 lines `R100` and 0 others  Observed after the commits on 2026-12-07: 815 and 0 at `61fbac7` | Met | - |
| AC-002 | REQ-002 | Given the tree after the phase, When the folders under `transcriber-app/native` are searched for a capital letter, Then none is found on disk or in the index | `capital_folders transcriber-app` prints 0 and `git ls-files transcriber-app/native \| sed 's#/[^/]*$##' \| LC_ALL=C grep -c '[A-Z]'` prints 0 Observed 2026-12-07 for the disk half: `capital_folders transcriber-app` prints 0 in the tree. The index half waits for the commit, because the moves sit on disk unstaged and the index still names the old folders  Observed after the commits on 2026-12-07: the index half prints 0 at `8d62359` | Met | - |
| AC-003 | REQ-003 | Given the moves alone, When each moved file is compared with its old path through the move map, Then no logic differs | `python3 -I "$K/logic_diff.py" --repo "$RC" --base HEAD~3 --head HEAD~2 --renames "$SC/repo-moves.json" \| tail -n 1` prints `logic_changes=0 files_checked=815` Observed 2026-12-07 on the clone: `logic_changes=0 files_checked=815`. In the tree the same tool prints `logic_changes=5 files_checked=815`, because the tree holds the moves and the references at once, and the byte comparison shows 0 of 1104 paths differ from the clone | Met | - |
| AC-004 | REQ-004 | Given the reference commit of the clone, When each rewritten file is rebuilt from its old version by the rule and the hand list, Then it equals the file | `python3 -I "$SC/rewrite_refs.py" verify "$SC/folder-map.tsv" "$SC/hand-edits.tsv" "$RC" HEAD~1 "$SC/rewrite-files.txt" \| tail -n 1` printed `path_only=ok files=63` before the `tools` commit, recorded in `scratch/proof.txt` Observed 2026-12-07: `path_only=ok files=63`. The control with the planned hand list of 21 rows printed `path_only=failed` | Met | - |
| AC-005 | REQ-004 | Given everything after the moves, When the logic is compared through the new rename map, Then three code files differ and no other | `python3 -I "$K/logic_diff.py" --repo "$RC" --base HEAD~2 --head HEAD --renames "$RC/transcriber-app/fork/conversion/renames.json" \| grep -E '\.(swift\|m\|h\|c\|py\|sh)$'` prints `kebab_names.py`, `test_kebab_names.py` and `native/ai-elements-swift/Package.swift` and nothing else Observed 2026-12-07 on the clone at the tools commit `c20ffa8`: `logic_changes=33 files_checked=69`. The logic list holds 33 lines with three code files, `kebab_names.py`, `test_kebab_names.py` and `native/ai-elements-swift/Package.swift`. The other 30 are documents and data files under the byte rule. The gate review fixes that amended the commit to `e743eac` touched three documents and one docstring of `kebab_names.py` | Met | - |
| AC-006 | REQ-005 | Given the tree after the phase, When the whole filter list runs, Then it passes with the baseline counts and the same test names | `gate "$(gate_list)"` prints `Test run with 906 tests in 43 suites passed` and `gate exit=0`, and `diff "$SC/gate-names-before.txt" "$SC/gate-names-after.txt"` prints nothing Observed 2026-12-07 from the tree, run 2 alone: `Test run with 906 tests in 43 suites passed after 20.767 seconds.` and `gate exit=0`, and the names `diff` prints nothing. Run 1 ran beside the tool tests and failed only in `permitWaitDoesNotConsumeActiveBudget()`. The gate review fixes came after the run and touched no file under `native/` or `scripts/` | Met | - |
| AC-007 | REQ-005 | Given the tree after the phase, When the release build runs, Then it ends with its `ok` line | The last line of `bash scripts/fork.sh build` starts with `ok` and ends with `fork markers`, and `build exit=0` Observed 2026-12-07 from the tree: `build exit=0`, and the last line starts with `ok` and ends with `fork markers`. The LocalVQE runtime was reused, not rebuilt | Met | - |
| AC-008 | REQ-005 | Given the tree and the upstream base, When the delta check runs with the new map and the new list, Then the delta is the recorded one | `tail -n 1 "$SC/delta-after.txt"` prints `delta=same files=69` Observed 2026-12-07 after the gate review fixes: `delta=same files=69` | Met | - |
| AC-009 | REQ-006 | Given the rename map, When its entries are counted and looked up, Then it holds 857, every value exists and every tracked file under `native/` is a value | `python3 -I -c 'import json; print(len(json.load(open("transcriber-app/fork/conversion/renames.json"))))'` prints 857, the lookup of T014 prints 0 and `git ls-files transcriber-app/native \| sed 's#^transcriber-app/##' \| sort \| comm -23 - <(python3 -I -c 'import json; print("\n".join(sorted(json.load(open("transcriber-app/fork/conversion/renames.json")).values())))') \| wc -l` prints 0 Observed 2026-12-07 on the clone, which equals the tree byte for byte, because `git ls-files` in the tree still names the old paths: `entries=857`, 0 values missing on disk and 0 of the 815 tracked files under `native/` not a value. The `comm` form needs `LC_ALL=C sort`. The locale sort printed 22 by its other order | Met | - |
| AC-010 | REQ-007 | Given the tree after the phase, When the checker, the tool tests and the name check run, Then each prints its baseline | `violations=0`, `OK` after `Ran 246 tests` and `dangling=107` Observed 2026-12-07 from the tree: `violations=0`, `Ran 246 tests` and `OK`, and `dangling=105`. The tool lists files from the index, which still names the old paths while the moves are unstaged. The clone holds the same bytes committed and prints `dangling=107` | Met | - |
| AC-011 | REQ-008 | Given the tree after the phase, When it is searched for folder mentions, Then only the lines kept by design are left | The `find_refs.py` command of T017 on the tree, piped into `diff - "$SC/refs-left-by-design.txt"`, prints nothing Observed 2026-12-07 on the clone at `e743eac`, because the tool lists files from the index and the moves in the tree are unstaged: 65 lines. `scratch/refs-left-by-design.txt` now holds those 65 lines. The first run printed 66, and one docstring line went with the gate review fix. The planned list held 75 | Met | - |
| AC-012 | REQ-009 | Given the moved files, When their base names are compared with those of the commit before, Then the lists are equal | The `diff` of T022 prints nothing and `git diff "$(tail -n 1 scratch/commit.txt)~2" "$(tail -n 1 scratch/commit.txt)" -- 'transcriber-app/native/*/Package.swift' \| grep -E '^[-+][^-+]' \| grep -c 'name:'` prints 6, the two target lines of the UI package and the product line, each once out and once in, with every `name:` value unchanged Not observed yet: the second command reads `scratch/commit.txt`, which the commit task writes. Observed 2026-12-07: the `diff` of T022 prints nothing. On the clone diff `HEAD~2..HEAD` the two manifests hold 6 `name:` lines, three out and three in, with every `name:` value unchanged  Observed after the commits on 2026-12-07: the second command prints 6 | Met | - |
| AC-013 | REQ-010 | Given the ten license and notice lines that name a renamed folder, When each is compared with its version at `HEAD`, Then only the folder path differs and no license file changed | `path_only=ok files=63` holds with the three `NOTICE` files and `ai-icon.swift` in the list, and `git diff -M100% --name-status HEAD` lists every `LICENSE` file and every file under `licenses/` as `R100` or not at all Observed 2026-12-07: `path_only=ok files=63` with the three `NOTICE` files and `ai-icon.swift` in the list. On the clone the license files over moves and references show 19 `R100` and 0 others, and in the tree 21 license files hold 0 that differ in content. The tree command needs the commit, because unstaged moves show no `R100` | Met | - |
| AC-014 | REQ-011 | Given the tree with the phase applied, When the short fan-out review runs in a scratch clone, Then two lineages finish three iterations each, every finding has a verdict against the repository and the links are unchanged | The part `013-phase-reviews-pt-14` holds three iteration files per lineage, `scratch/review-triage.txt` holds a verdict per finding and `ls -la .skilled .opencode .pi .vibe \| diff - "$SC/links-before.txt"` prints nothing Observed 2026-12-07: part `013-phase-reviews-pt-14` ran in the scratch clone `$C/review-028` at `8bb16c7`, with the 815 moves as one commit of the clone and the references as its working tree change, `compared=1104 different=0` against the tree and the tooling links inside the clone only. `go` finished three iterations on attempt 1. `vibe` attempt 1 wrote three iterations and the runner refused it as stamped after completion, so its folder is `attempt-1/vibe/`, and attempt 2 with `--only-lineage vibe` finished three iterations. `fanout-merge.cjs` prints `merged_verdict` `FAIL` from the terminal gate `coverage`, with P0 0, P1 0 and P2 4. Each lineage ends with `Review verdict: PASS`. `scratch/review-triage.txt` holds a verdict for each of the four, for the one the lineage resolved itself and for the two findings only the refused attempt wrote: two fixed (the `project.yml` row of `spec.md` and one sentence of the tool README, tools commit of the clone now `e20a145`), two accepted and one that does not hold. The clone is deleted and the links equal `links-before.txt` | Met | - |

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

**Closeable:** No. The phase is built in the working tree on 2026-12-07, unstaged. It is not committed and not pushed. It is not closeable until the two commits are made.

All 14 rows are Met on 2026-12-07. AC-001, AC-002 and AC-012 were observed after the commits `61fbac7` and `8d62359`, pushed on the operator's go-ahead. No row is waived. The operator decided the phase on 2026-12-07 with `Rename all, new phase` and `028, run before 021`, answered the eight questions of `spec.md` the same day and gave the go-ahead to build with `Build it`. The commits wait for their own go-ahead.
<!-- /ANCHOR:closure -->
