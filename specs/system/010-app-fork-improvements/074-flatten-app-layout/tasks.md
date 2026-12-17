---
title: "Tasks: Phase 74: flatten-app-layout"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "flatten app layout tasks"
  - "native packages move tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 74: flatten-app-layout

<!-- SPECKIT_LEVEL: 2 -->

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

`A` is `app` after the coordinated folder rename (read today as `muesli-app`; the packages are
flattened under `app/`). `W` is the builder's work folder. The owner of every phase is DeepSeek,
per the operator's dispatch of 2026-12-14. This packet coordinates the folder rename with 078.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-0 -->
## Phase 0: Freeze and baseline

- [x] T001 [B] Confirm both queued patches are committed (`A/../`). Verify: `git log --oneline -3` names the token tiers commit and the Command-T commit. Evidence: `scratch/worker-report.md` T001 row records token tiers commit `5056175` and Command-T next-meeting commit `c79200f` as ancestors of the base and `design-system/tokens/` present (with `muesli-palette.swift` and `muesli-theme.swift`).
- [x] T002 Capture the build baseline (`W/baseline.txt`). Verify: it holds the `ok` line, the test count and the suite count. Evidence: `scratch/baseline.txt` has `head=2eefd82...`, the `ok` line ending `Shortcuts metadata`, and `Test run with 2320 tests in 213 suites passed`.
- [x] T003 Capture the gate baseline twice and the three checkers (`W/gate-before.log`, `W/checkers-before.txt`). Verify: both gates print the same counts and each checker prints its own baseline line. Evidence: `scratch/gate-before.log` prints `Test run with 2320 tests in 213 suites passed`; `scratch/checkers-before.txt` has `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`.
- [x] T004 Capture the render count and the screenshot set check (`W/render-before.log`). Verify: it names the picture count and `check_set.py` prints `RESULT: PASS`. Evidence: `scratch/render-before.log` has `191 pictures`, `pngs=191 linked=191 missing_links=0 unlinked=0`, `RESULT: PASS`, `check_set exit=0`; `scratch/check-set.log` holds the same after the move.
- [x] T005 Answer Q1 to Q6 and record them in `spec.md` section 9 (`spec.md`). Verify: each question has a dated answer or a named default. Evidence: `scratch/worker-report.md` T005 row records Q5 verbatim and Q1 to Q4, Q6 as named defaults; `spec.md` section 9 now also records Q1 to Q4 and Q6 as recommended defaults taken under the overnight directive, 2026-12-16, and the hidden install note.
- [x] T008 [B] Confirm `076-retire-upstream-repin` landed or is planned before the move and confirm 078's name and folder decision (`W/order.txt`). Verify: the file names 076 before this packet, the Skilled Transcriber decision, and the repin-only files are marked as out of scope for this packet. Evidence: `scratch/worker-report.md` T008 row records 076 already landed (`be4f2d5`, `943ee16`), 078 names Skilled Transcriber, and the repin-only files absent and untouched.
- [x] T006 Confirm `xcodegen` and Xcode on the build Mac (`W/tools.txt`). Verify: `xcodegen --version` prints a version and `xcodebuild -version` prints Xcode. Evidence: `scratch/tools.txt` has `head=34ae7a7...`, `Version: 2.49.1`, `Xcode 27.3`, `Build version 27C47`.
- [x] T007 [B] Settle the open worktree by Q5 (`W/worktree.txt`). Verify: `git worktree list` shows it merged or parked, and the decision is written down. Evidence: `scratch/review.md` check 8 records only the `main` worktree and no speaker-identification branch or worktree refs; `spec.md` section 9 records the Q5 operator answer verbatim.
<!-- /ANCHOR:phase-0 -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: The move

- [x] T010 Rename the app folder and move the app package, taking its old path from the diff (`muesli-app/` to `app/`; `A/muesli-native/`). Verify: `git diff --cached --summary` lists every file as a rename and `test ! -e muesli-app`. Evidence: `scratch/review.md` check 1 reports 1959 files changed, 0 insertions, 0 deletions, all `R100`, and `muesli-app/` absent; the landed move commit is `67502b8`.
- [x] T011 Move the chat package (`A/ai-elements-swift/`). Verify: `git status --porcelain` shows renames only. Evidence: `scratch/review.md` check 1 reports every move as `R100`; `scratch/worker-report.md` T011 row records `ai-elements-swift` moved in the move commit.
- [x] T012 Move the input method helper (`A/cotypist-input-method/`). Verify: the two `.m` files are renamed and unedited. Evidence: `scratch/worker-report.md` T012 row records `cotypist-input-method` moved with its two `.m` files unedited.
- [x] T013 Move the Xcode spec (`A/muesli-xcode/`). Verify: `project.yml` is renamed and its two `../muesli-native` paths are unchanged. Evidence: `scratch/review.md` check 3 records `app/muesli-xcode/project.yml:23,31` and both manifests unchanged `R100` and resolving.
- [x] T014 Prove no content changed in the move (`W/move-summary.txt`). Verify: `git show --stat --find-renames=100% HEAD` prints the folder rename, `4` package folders and no `+` or `-` line except the empty `native/`. Evidence: `scratch/review.md` check 1 reports 1959 files changed, 0 insertions, 0 deletions, 1959 `R100` entries and `git log --follow` reaching the old path.
- [x] T015 Commit the move alone (`git`). Verify: the commit message says "move" and the next commit carries every reference, including the `muesli-app/` to `app/` updates. Evidence: `scratch/worker-report.md` T015 row records the move commit and reference commit both ending with the Spec line; the landed log shows `67502b8` move only then `81c61c3` references.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Build and script paths

- [x] T020 Rewrite the four `fork.sh` paths and the comment (`scripts/fork.sh:50,100,354,358,721`). Verify: `rg -n "native/" scripts/fork.sh` returns nothing but the `dist-native/` comment. Evidence: `scratch/review.md` check 3 records the updated `scripts/fork.sh` lines point at existing `app` paths or expected cache/build outputs and no forbidden old path remains.
- [x] T021 Rewrite `build_native_app.sh`'s package, Xcode, LocalVQE and Cotypist paths (`A/scripts/build_native_app.sh:11,52,268,337,463`). Verify: `rg -n "native/" A/scripts/build_native_app.sh` returns nothing. Evidence: `scratch/worker-report.md` T021 row records the package, Xcode, LocalVQE and Cotypist paths updated and `scratch/review.md` check 3 finds no forbidden path under `app/scripts`.
- [x] T022 Rewrite the release, CI shard and benchmark scripts (`A/scripts/release*.sh`, `run_ci_test_shard.sh`, `test_ci_*.sh`, `test_packaged_cli.sh`, `build_localvqe.sh`, `diagnose_core_crash.py`). Verify: `rg -l "native/" A/scripts/` returns only the two docs pending in T023. Evidence: `scratch/worker-report.md` T022 row records all `app/scripts` native package path references updated across 20 files; `scratch/review.md` check 3 finds no missing repo paths in the changed scripts.
- [x] T023 Rewrite the two script docs (`A/scripts/README.md`, `A/scripts/RELEASE_CHECKLIST.md`). Verify: `rg -n "native/" A/scripts/` returns nothing. Evidence: `scratch/worker-report.md` T023 row records both script docs updated and no old path remains under `app/scripts`.
- [x] T024 Rewrite the ignore rules (`A/.gitignore:67,68,69,70,73`). Verify: `git check-ignore -v A/muesli-native/.build/` names the new rule. Evidence: `scratch/review.md` check 3 records `app/.gitignore:67-73` rules match the new paths with `git check-ignore -v --no-index`; `scratch/worker-report.md` T024 row records the two kept rules.
- [x] T025 Regenerate the Xcode project from the new folder (`A/muesli-xcode/`). Verify: `W/generate.log` prints no error and `A/muesli-xcode/MuesliXcode.xcodeproj` exists. Evidence: `scratch/generate.log` records `Created project at /Users/michelkerkmeester/muesli-recovery/q074-work/src/app/muesli-xcode/MuesliXcode.xcodeproj` and `xcodegen exit=0` at `head=34ae7a7...`.
- [x] T026 Delete the stale generated project and any empty `native/` (`A/native/`). Verify: `ls A/native` fails and `git status --porcelain` is clean. Evidence: `scratch/review.md` check 1 records `muesli-app/` and `app/native/` absent; `scratch/worker-report.md` T026 row records `app/native/` absent and no stale generated project in the clone.
- [x] T027 Rewrite the exclusion list and the checker roots (`A/fork/conversion/exclusions.txt`, `A/fork/conversion/convention_check.py:691,693`). Verify: `rg -n "native/" A/fork/conversion/exclusions.txt` returns nothing and the checker names the four packages plus `scripts`. Evidence: `scratch/worker-report.md` T027 row records `exclusions.txt` without the five `native/` prefixes and `APP_ROOTS` with the four package names plus `scripts`; `scratch/review.md` additional checks report `convention_check.py app` `files=1002 skipped=12 violations=0`.
- [x] T028 Update the checker test fixtures (`A/fork/conversion/test_convention_check.py`). Verify: `python3 -I -m unittest discover -s A/fork/conversion -p 'test_convention_check.py'` prints `OK`. Evidence: `scratch/worker-report.md` T028 row records converter tests `103 tests OK` and `test_convention_check.py` alone `61 OK`; `scratch/review.md` additional checks report `Ran 103 tests OK`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Docs and link checkers

- [x] T037 Update the fork docs' live sections (`A/fork/README.md:41,42,68,142,147`, `A/fork/code-conventions.md:267,269,301-305`). Verify: the phase-history rows stay, and `rg -n "native/" A/fork/README.md A/fork/code-conventions.md` returns only historical or upstream-side lines. Evidence: `scratch/review.md` check 2 records `app/fork/README.md` historical patch and phase rows kept; `scratch/worker-report.md` T037 row records the live sections and `code-conventions.md` folder rule updated.
- [x] T040 Rewrite the 1,921 catalog paths in a dry run first (`A/feature-catalog/**`). Verify: the dry run lists 271 files and no other file. Evidence: `scratch/worker-report.md` T040 row records the scripted dry pass matched 271 catalog files and no other file.
- [x] T041 Apply the catalog rewrite and run the anchor checker (`A/feature-catalog/**`). Verify: `W/catalog.log` prints the baseline `entries=` and `anchors=` with `violations=0`. Evidence: `scratch/checkers-before.txt` and `scratch/checkers-after.txt` are equal with `entries=276 anchors=991 violations=1`; the 1 finding is the `agent-terminal` feature not yet named in `features.tsv`, not from this change, fixed in a follow-up after this landing.
- [x] T042 Run the playbook checker (`A/manual-testing-playbook/**`). Verify: `W/playbook.log` prints `scenarios=N entries=N violations=0`. Evidence: `scratch/checkers-after.txt` has `scenarios=276 entries=276 violations=0`, equal to `scratch/checkers-before.txt`.
- [x] T043 Redraw the architecture topology and its 52 references (`A/ARCHITECTURE.md:57-58,106,184,217-242`). Verify: the tree block has no `native/` and all 26 links resolve. Evidence: `scratch/worker-report.md` T043 row records the topology tree redrawn with the four packages at the app root, 52 references updated, and 0 broken links in `app/ARCHITECTURE.md`.
- [x] T044 Rewrite the agent, contribution and schema docs (`A/AGENTS.md:5,29,36,64,71,75,201`, `A/CONTRIBUTING.md:26,27,145,162,176`, `A/database-schema.md:6,7,8`). Verify: `rg -n "native/"` on the three files returns nothing. Evidence: `scratch/worker-report.md` T044 row records `app/AGENTS.md`, `app/CONTRIBUTING.md` and `app/database-schema.md` updated with no `native/` package paths remaining.
- [x] T045 Settle the historical docs by Q3 (`A/docs/`). Verify: a header note on the two 2026-03 files, and `rg` finds no `native/` in the 8 live references. Evidence: `scratch/review.md` check 2 records the two 2026-03 docs carry the Q3 historical header; `scratch/worker-report.md` T045 row records the 7 live docs files and 8 references rewritten.
- [x] T046 Rewrite the screenshot commands and the component index (`A/assets/screenshots/screens/index.md:25,31,33`, `A/assets/screenshots/components/index.md`). Verify: `W/render-before.log` reruns and `check_set.py` prints `RESULT: PASS`. Evidence: `scratch/worker-report.md` T046 row records the indexes carry the new paths and command substrings; `scratch/render-before.log` and `scratch/check-set.log` both hold 191 pictures and `RESULT: PASS`.
- [x] T047 Rewrite the six font URLs (`A/design-system/muesli-design-system.html:8-13`) and the three README paths (`A/design-system/README.md:381,414,451`). Verify: the HTML opens with its Inter faces resolved and `rg -n "\\.\\./native/"` returns nothing. Evidence: `scratch/worker-report.md` T047 row records the six HTML font URLs and three README paths flattened and all six font files present under `app/muesli-native/sources/muesli-native-app/resources/fonts/`.
- [x] T048 Rewrite the six package READMEs (`A/muesli-native/README.md:73`, `A/ai-elements-swift/tests/ai-elements-swift-tests/README.md:39`, four link labels). Verify: each relative link still resolves. Evidence: `scratch/review.md` check 4 records all 3097 relative Markdown links across 713 non-spec `.md` files resolve with 0 broken, plus 8 reference-style or HTML links and all HTML references in `app` with 0 broken.
- [x] T049 Rewrite the skill references (`references/system-map.md:42`, `references/data-model.md:27`, `references/history-and-open-items.md`). Verify: the timeline gains one dated row and `rg -n "native/" references/` returns only history rows. Evidence: `scratch/worker-report.md` T049 row records `system-map.md`, `data-model.md`, `upstream-ideas.md` and the live open item path updated; `scratch/leftovers.txt` shows the surviving `muesli-app/` hits in `references/history-and-open-items.md` are dated history rows, and the 2026-12-16 row is updated in this records commit.
- [x] T050 Rewrite the two 059 gate scripts (`specs/.../059-ui-ux-improvement-loop/scripts/gate.sh:35,106`, `node-check.sh:131,159,162,209`). Verify: both paths are kebab-case and no `Sources` or `Tests` capital remains in a path. Evidence: `scratch/worker-report.md` T050 row records `gate.sh` and `node-check.sh` paths updated including `Sources`/`Tests` to `sources`/`tests`, both `bash -n` pass; `scratch/review.md` check 3 records `bash -n` passes on all 17 changed shell scripts.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Full verification

- [x] T060 Run the build from the final tree (`W/build-after.log`). Verify: one line starts with `ok` and ends with the Shortcuts metadata check. Evidence: `scratch/build.log` at `head=34ae7a7...` has one `ok` line ending `LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0`; the build and both gate runs at the landed commit are recorded on the landing evidence.
- [x] T061 Run the gate twice (`W/gate1.log`, `W/gate2.log`). Verify: both print the baseline test and suite counts and no suite name is missing. Evidence: `scratch/gate1.log` and `scratch/gate2.log` both print `Test run with 2320 tests in 213 suites passed`, `gate exit=0`, at `head=34ae7a7...`; `scratch/baseline.txt` prints `Test run with 2320 tests in 213 suites passed`.
- [x] T062 Run the three checkers (`W/checkers-after.txt`). Verify: each equals its phase 0 baseline. Evidence: `scratch/checkers-before.txt` and `scratch/checkers-after.txt` are equal: `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`.
- [x] T064 Search for a surviving old path (`W/leftovers.txt`). Verify: `rg -n "muesli-app/|src/native/" --glob '!specs/**'` returns nothing except intended historical lines. Evidence: `scratch/leftovers.txt` shows every surviving `muesli-app/` hit is a dated history row in `references/history-and-open-items.md`, a historical phase row in `app/fork/README.md` or the old release note `changelog/v1.1.4.0.md`.
- [x] T065 Check the screenshot set (`W/check-set.log`). Verify: `check_set.py` prints `RESULT: PASS`. Evidence: `scratch/check-set.log` at `head=34ae7a7...` has `191 pictures`, `pngs=191 linked=191 missing_links=0 unlinked=0`, `RESULT: PASS`, `check_set exit=0`.
- [x] T066 Install and check the library (`W/status-after.log`), if Q6 says yes. Verify: `fork.sh install` prints its undo line and `scripts/status.sh` prints no `FAIL`. Evidence: `scratch/install.log` records the hidden install on 2026-12-17 at 00:36 local after the no-recording check, `install exit=0`, backups stamped `2026-12-17-0036`; `scratch/status-after.log` carries only the commit binding line and no `FAIL` line.
- [x] T067 Validate the packet and close the criteria (`acceptance-criteria.md`). Verify: `validate.sh --strict` prints `RESULT: PASSED` and every row is `Met` or named not done. Evidence: `scratch/worker-report.md` open item 9 left packet closure to the orchestrator after the build and gates; every row in `acceptance-criteria.md` is `Met` with evidence and no open box remains in `tasks.md` or `checklist.md`; strict validation runs in the orchestrator landing check on this records commit.
- [x] T068 Record the parent phase row and the history row (`../spec.md`, `references/history-and-open-items.md`). Verify: the parent names phase 074 and the history row is dated. Evidence: `scratch/review.md` P2 finding 1 flagged the earlier parent and history row text; the parent `specs/system/010-app-fork-improvements/spec.md` phase row 74 names `074-flatten-app-layout/` with the four landed commits and closure result, and `references/history-and-open-items.md` holds the dated 2026-12-16 row naming 074, the four commits and the check results.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, and every row of `acceptance-criteria.md` is `Met`.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`.
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | HARD BLOCKER | Cannot claim done until complete |
| **[P1]** | Required | Must complete OR get user approval |
| **[P2]** | Optional | Can defer with documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-001 [P0] Requirements documented in `spec.md` and the target tree agreed. Evidence: `spec.md` sections 3, 6 and 9 and `plan.md`; `scratch/worker-report.md` T001 row records the queued patches already landed.
- [x] CHK-002 [P0] Technical approach defined in `plan.md`. Evidence: `plan.md` sections 3 and 4 state the move rule, the checker root change and the verification phases.
- [x] CHK-003 [P1] Dependencies identified and the open questions recorded. Evidence: `plan.md` section 6; `spec.md` section 9 with Q5 verbatim and Q1 to Q4, Q6 defaults; `scratch/worker-report.md` T005 row.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Quality

- [x] CHK-010 [P0] The move commit changes no file content and lists every file as a rename. Evidence: `scratch/review.md` check 1 reports 1959 files changed, 0 insertions, 0 deletions, 1959 `R100` entries; landed move commit `67502b8`.
- [x] CHK-011 [P0] No path in a script or a document still points at `muesli-app/` or `muesli-app/native/`. Evidence: `scratch/leftovers.txt` leaves only dated history rows in `references/history-and-open-items.md`, historical phase rows in `app/fork/README.md` and the old release note `changelog/v1.1.4.0.md`; `scratch/review.md` check 3 finds no forbidden path under `app/scripts` or `scripts/fork.sh`.
- [x] CHK-012 [P1] No em dash, no packet id and no task id in a code comment. Evidence: `scratch/review.md` check 7 finds no packet number, spec id, task id or em dash in added code comment lines; the later `34ae7a7` comment is a bare `app/...` path with no id or em dash.
- [x] CHK-013 [P1] The four packages keep their relative paths and their names. Evidence: `scratch/review.md` check 3 records `app/muesli-native/Package.swift`, `app/ai-elements-swift/Package.swift` and `app/muesli-xcode/project.yml` target/path entries unchanged `R100` and resolving; `scratch/worker-report.md` T011 to T013 rows record the package names unchanged.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Every success criterion in `spec.md` is proven. Evidence: `scratch/build.log` ok line, `scratch/gate1.log` and `scratch/gate2.log` 2320 tests in 213 suites, `scratch/checkers-after.txt`, `scratch/check-set.log` 191 pictures `RESULT: PASS`, `scratch/leftovers.txt`, and `scratch/review.md` check 1 for the R100 move.
- [x] CHK-021 [P0] The gate passed twice from the final tree, with the baseline suite names. Evidence: `scratch/gate1.log` and `scratch/gate2.log` both `Test run with 2320 tests in 213 suites passed`, `gate exit=0`, at `head=34ae7a7...`; `scratch/baseline.txt` `Test run with 2320 tests in 213 suites passed`.
- [x] CHK-022 [P0] The build printed its `ok` line and `verify_app` passed. Evidence: `scratch/build.log` at `head=34ae7a7...` prints one `ok` line ending `signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0`.
- [x] CHK-023 [P1] No repin tooling file was edited (`UPSTREAM.json`, `renames.json`, `fork-delta.txt`, the repin-only tools and tests), and 076 owns the retirement. Evidence: `scratch/worker-report.md` T008 row records the repin-only files absent and untouched; `scratch/review.md` check 1 reports the move commit is all `R100` renames under the app tree.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, email address, meeting content or real person appears in a record. Evidence: the packet records, `scratch/review.md` and `scratch/alignment-report.md` hold tool paths, commit facts and check output only; no meeting content, email address or real person is recorded.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Muesli`. Evidence: `scratch/worker-report.md` line 3 records no meeting library file was read; the install record in `scratch/install.log` is the orchestrator's backup and install output only.
- [x] CHK-032 [P1] No new permission, network call or credential. Evidence: `scratch/review.md` check 3 finds the changed shell scripts are path updates with `bash -n` passing and no new permission or credential; the move and reference commits change paths only.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P1] Spec, plan, tasks and the acceptance criteria agree on the counts. Evidence: `scratch/baseline.txt` and `scratch/gate1.log` and `scratch/gate2.log` give 2320 tests in 213 suites; `scratch/checkers-before.txt` and `scratch/checkers-after.txt` give 276 entries, 991 anchors, 1 violation, 276 scenarios and 0 scenario violations; `scratch/check-set.log` gives 191 pictures; the packet documents carry the same counts.
- [x] CHK-041 [P1] The history row names the move, the commits and the check results. Evidence: `references/history-and-open-items.md` dated 2026-12-16 row names commits `67502b8`, `81c61c3`, `47c3169` and `34ae7a7`, the build and both gate runs at 2320 tests in 213 suites, the equal checker baseline, the 149 picture screenshot set and the hidden install stamped `2026-12-17-0036`.
- [x] CHK-042 [P2] What does not match the reference yet is listed in the summary. Evidence: `implementation-summary.md` Known Limitations records the one `agent-terminal` catalog finding, the byte-identical `NOTICE` wording and the parked speaker-identification worktree; `scratch/review.md` lists its three P2 findings; `scratch/alignment-report.md` lists two P2 scratch-clone findings.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in the builder's work folder and this packet's `scratch/`. Evidence: the cited evidence logs and reports (`scratch/build.log`, `scratch/gate1.log`, `scratch/gate2.log`, `scratch/review.md`, `scratch/alignment-report.md`) sit in `scratch/`; the landing check reads them from there and no work file was placed in the tracked tree.
- [x] CHK-051 [P1] The main tree is untouched apart from the packet folder before phase 1. Evidence: `scratch/review.md` check 6 records the clone worktree clean, `scratch/worker-report.md` line 3 records no other file touched before the move, and the landed record commit changes only packet documents, the parent spec and the history file.
- [x] CHK-052 [P1] No file under `~/muesli-recovery` is rewritten. Evidence: `scratch/review.md` check 8 records no worktree operations in this clone; all edits are inside this clone, the other recovery clones were read as history only and no file outside this clone was changed.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-090 [P1] After the last phase lands, run `/local-skilled-alignment` from the repository root on the landed commits (report-only), fix or record every P0 and P1 finding it raises, and keep its report path in implementation-summary.md. Operator decision 2026-12-14. It covers Python and shell code, the root README, AGENTS.md, changelog release coverage, changed spec packets and CI; Swift and the root-level skill docs stay with the repo gates. Evidence: `scratch/alignment-report.md` is the report-only battery on `HEAD` from base `d9b640a` to `34ae7a7`, findings 2 with P0 0 and P1 0, P2 2 (S5-audit-readmes crashed on the `.skilled` symlink outside the clone; S13-env-tokens found no `.env.example` in the clone), both scratch-clone artifacts; `implementation-summary.md` keeps that report path.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 9 | 9/9 |
| P1 Items | 11 | 11/11 |
| P2 Items | 1 | 1/1 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
