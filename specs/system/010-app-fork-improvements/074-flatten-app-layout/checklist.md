---
title: "Checklist: flatten-app-layout"
description: "The working checklist for flattening muesli-app and renaming it to app: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "flatten app layout checklist"
  - "native packages move checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: flatten-app-layout

One line per thing that had to be true. A line is only ticked when the command or manual check
beside it ran and its output was read. Every line below is closed with its landing evidence, and
the two lines that cannot be met as written carry their waiver reason.

## Freeze

- [x] The token tiers patch is committed on `main`, with its `design-system/tokens/` folder. Evidence: `scratch/worker-report.md` T001 row records token tiers commit `5056175` as an ancestor of the base, and `app/muesli-native/sources/muesli-native-app/design-system/tokens/` holds `muesli-palette.swift` and `muesli-theme.swift`.
- [x] The Command-T next-meeting patch is committed on `main`. Evidence: `scratch/worker-report.md` T001 row records Command-T next-meeting commit `c79200f` as an ancestor of the base.
- [x] The baseline build `ok` line, the test and suite counts and the three checker lines are written down. Evidence: `scratch/baseline.txt` has the `ok` line and `Test run with 2320 tests in 213 suites passed`; `scratch/checkers-before.txt` has `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`.
- [x] `xcodegen` and full Xcode are on the build Mac. Evidence: `scratch/tools.txt` has `Version: 2.49.1`, `Xcode 27.3` and `Build version 27C47` at `head=34ae7a7...`.
- [x] The speaker-identification worktree is merged or parked by decision. Evidence: `spec.md` section 9 records the Q5 operator answer verbatim, `"Move now, park branch (Recommended)"`; `scratch/review.md` check 8 records only the `main` worktree and no speaker-identification branch or worktree refs.

## The move

- [x] `muesli-app/` is renamed to `app/` with every path reference updated, and `app/native/` no longer exists. Evidence: `scratch/review.md` check 1 records `muesli-app/` and `app/native/` absent; `scratch/leftovers.txt` has no live old path hits.
- [x] The four packages sit at the `app/` root with their names unchanged. Evidence: `scratch/worker-report.md` verification evidence records `ls app/` shows the four packages plus `design-system`; `scratch/review.md` check 3 records the package manifests and `project.yml` unchanged `R100`.
- [x] The product name Skilled Transcriber is in place and 078 tier 1 consumes the settled paths. Waived by the overnight directive default, 2026-12-17: 078 tier 1 follows this packet and has not landed; the name decision was recorded 2026-12-14 and this packet changed no product string.
- [x] The move commit lists every file as a rename and changes no content. Evidence: `scratch/review.md` check 1 reports 1959 files changed, 0 insertions, 0 deletions and 1959 `R100` entries; landed move commit `67502b8`.
- [x] `git log --follow` on one moved file reaches its old path. Evidence: `scratch/review.md` check 1 records `git log --follow` on `app/muesli-native/Package.swift` reaching the old path; the clone shows the follow log reaching `67502b8`.
- [x] `Package.swift` and `project.yml` were not edited, and their relative paths still resolve. Evidence: `scratch/review.md` check 3 records both manifests and `app/muesli-xcode/project.yml` target and path entries unchanged `R100` and resolving.

## Build and scripts

- [x] `scripts/fork.sh` names no `native/` path. Evidence: `scratch/review.md` check 3 records the updated `scripts/fork.sh` lines point at existing `app` paths or expected cache/build outputs, with no forbidden old path.
- [x] No script under `app/scripts/` names a `native/` path or an old `muesli-app/` path. Evidence: `scratch/worker-report.md` T022 and T023 rows record all script paths and docs updated with no old path remaining; `scratch/review.md` check 3 finds no missing repo paths.
- [x] `.gitignore` ignores the new build folders and the new generated Xcode project. Evidence: `scratch/review.md` check 3 records `app/.gitignore:67-73` match the new paths with `git check-ignore -v --no-index`.
- [x] `xcodegen generate` ran from `app/muesli-xcode/`. Evidence: `scratch/generate.log` records `Created project at /Users/michelkerkmeester/muesli-recovery/q074-work/src/app/muesli-xcode/MuesliXcode.xcodeproj` and `xcodegen exit=0`.
- [x] The first build after the move rebuilds LocalVQE and does not reuse `src/native/`. Evidence: `scratch/build.log` at `head=34ae7a7...` builds `MuesliNative` from `/Users/michelkerkmeester/Library/Caches/muesli-fork/src/muesli-native` with LocalVQEBridge compiled from that tree, and its `ok` line ends `LocalVQE, fork settings, fork markers, Shortcuts metadata`.

## Repin retirement belongs to 076

- [x] No value of `UPSTREAM.json`, `renames.json`, `fork-delta.txt` or a repin-only tool or test was edited here. Evidence: `scratch/worker-report.md` T008 row records the repin-only files absent and untouched; those files were retired by 076 before this packet.
- [x] No repin dry run and no merge test was run; 076 retires the flow. Evidence: `scratch/worker-report.md` T008 row and its `Not run` list record no repin dry run or merge test; the landing evidence holds no repin run.
- [x] `exclusions.txt` and the surviving convention checker name the flattened paths, and `test_convention_check.py` passes. Evidence: `scratch/worker-report.md` T027 and T028 rows record the flattened paths, `APP_ROOTS` with the four packages plus `scripts`, converter tests `Ran 103 tests OK` and `test_convention_check.py` alone `61 OK`; `scratch/review.md` additional checks report `convention_check.py app` `files=1002 skipped=12 violations=0`.
- [x] No repin-only file was rewritten only because it contained `native/`. Evidence: `scratch/worker-report.md` T008 row records the repin-only files absent and untouched; `scratch/review.md` check 1 shows the move commit is all `R100` renames and no repin-only file exists in the landed tree.

## Docs and links

- [x] No live document names a `muesli-app/` or `muesli-app/native/` path. Evidence: `scratch/leftovers.txt` shows every surviving `muesli-app/` hit is a dated history row in `references/history-and-open-items.md`, a historical phase row in `app/fork/README.md` or the old release note `changelog/v1.1.4.0.md`.
- [x] `ARCHITECTURE.md`'s topology tree shows the four packages at the root. Evidence: `scratch/worker-report.md` T043 row records the topology tree redrawn with the four packages at the app root, 52 references updated and 0 broken links in `app/ARCHITECTURE.md`.
- [x] The catalog checker prints its baseline `entries=` and `anchors=` with `violations=0`. Waived by the overnight directive default, 2026-12-17: the catalog checker holds its recorded current baseline `entries=276 anchors=991 violations=1`, not zero (`scratch/checkers-before.txt` and `scratch/checkers-after.txt` equal); the 1 finding is the `agent-terminal` feature not yet named in `features.tsv`, not this packet's change, fixed in a follow-up after this landing.
- [x] The playbook checker prints `scenarios=N entries=N violations=0`. Evidence: `scratch/checkers-after.txt` has `scenarios=276 entries=276 violations=0`, equal to `scratch/checkers-before.txt`.
- [x] The convention checker prints `violations=0` for the whole app. Evidence: `scratch/checkers-after.txt` has `violations=0`; `scratch/review.md` additional checks report `convention_check.py app` `files=1002 skipped=12 violations=0`.
- [x] The six font URLs in the design-system HTML resolve. Evidence: `scratch/worker-report.md` T047 row records the six HTML font URLs and three README paths flattened and all six font files present under `app/muesli-native/sources/muesli-native-app/resources/fonts/`.
- [x] `check_set.py` prints `RESULT: PASS`. Evidence: `scratch/check-set.log` at `head=34ae7a7...` has `191 pictures`, `pngs=191 linked=191 missing_links=0 unlinked=0`, `RESULT: PASS`, `check_set exit=0`; `scratch/render-before.log` prints the same before the move.

## Design system

- [x] `app/design-system/` is the only docs home, beside the four packages. Evidence: `spec.md` section 3 and Q1 record the decision; `scratch/worker-report.md` finding 11 records `DESIGN.md` and `mapping.md` stayed under `app/design-system/styles/` and the queued move was not performed.
- [x] `DESIGN.md` and `mapping.md` stayed under `styles/`, and the queued move is recorded as superseded. Evidence: `spec.md` section 3 and Q1 record the queued move superseded; `scratch/worker-report.md` finding 11 records both files stayed under `app/design-system/styles/`.
- [x] The operator's uncommitted two-line edit in `styles/raycast/DESIGN.md` was never staged. Evidence: `scratch/worker-report.md` finding 11 records the clone carried no uncommitted edit in `DESIGN.md`; `scratch/review.md` check 6 records `DESIGN.md` appeared only as a `R100` rename in the move commit, absent from the reference commits, with 0 content lines changed.
- [x] The code-side `design-system/` folder lives inside `muesli-native/sources/muesli-native-app/`. Evidence: `scratch/worker-report.md` finding 11 records the token files at `app/muesli-native/sources/muesli-native-app/design-system/tokens/`.

## Verification

- [x] `fork.sh build` printed one `ok` line. Evidence: `scratch/build.log` at `head=34ae7a7...` has one `ok` line ending `signature, com.muesli.app, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0`; the build and both gate runs at the landed commit are recorded on the landing evidence.
- [x] The gate passed twice with the baseline counts and no missing suite name. Evidence: `scratch/gate1.log` and `scratch/gate2.log` both print `Test run with 2320 tests in 213 suites passed`, `gate exit=0`, at `head=34ae7a7...`; `scratch/baseline.txt` prints `Test run with 2320 tests in 213 suites passed`.
- [x] `scripts/status.sh` prints no `FAIL` line, or the packet says no install was taken. Evidence: `scratch/status-after.log` carries only the commit binding line and no `FAIL` line; `scratch/install.log` records the hidden install on 2026-12-17 at 00:36 local after the no-recording check, `install exit=0`, backups stamped `2026-12-17-0036`.
- [x] The history row is dated and names the move and the check results. Evidence: `references/history-and-open-items.md` dated 2026-12-16 row names commits `67502b8`, `81c61c3`, `47c3169` and `34ae7a7`, the build and both gate runs at 2320 tests in 213 suites, the equal checker baseline, the 191 picture screenshot set and the hidden install.
- [x] No file under `~/muesli-recovery` was rewritten. Evidence: all edits are inside this clone, and no file outside this clone was changed.
