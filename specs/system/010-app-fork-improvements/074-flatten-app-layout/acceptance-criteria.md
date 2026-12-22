---
title: "Acceptance Criteria: the app layout flattened to four packages at the root"
description: "The criteria this packet must satisfy before it may be closed, each one met, waived by a decision record, or superseded by one."
trigger_phrases:
  - "flatten app layout acceptance criteria"
  - "app layout flatten acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: the app layout flattened to four packages at the root

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** `074-flatten-app-layout`
**Level:** 2
**Status:** Closed, 2026-12-17
**Date:** 2026-12-14, closed 2026-12-17
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the moved tree, When the app folder is listed, Then the four packages sit beside `design-system/`, `transcriber-app/` is renamed to `app/` and `transcriber-app/native/` does not exist | `scratch/worker-report.md` verification evidence records `ls app/` shows the four packages plus `design-system` and `test ! -e transcriber-app` and `test ! -e app/native` pass; `scratch/review.md` check 1 reports `transcriber-app/` and `app/native/` absent | Met | - |
| AC-002 | REQ-001 | Given the move commit, When its diff is read, Then every file is a rename with 100 percent similarity and no content line changed | `scratch/review.md` check 1 reports 1959 files changed, 0 insertions, 0 deletions and 1959 `R100` entries for move commit `67502b8`; `scratch/worker-report.md` T014 row records `DESIGN.md` `R100` and `git log --follow` reaching the old path | Met | - |
| AC-003 | REQ-002 | Given the final tree, When `fork.sh build` runs, Then it prints one `ok` line ending with the Shortcuts metadata check | `scratch/build.log` at `head=34ae7a7...` has one `ok` line ending `signature, com.skilled.transcriber, no update feed, LocalVQE, fork settings, fork markers, Shortcuts metadata` and `build exit=0` | Met | - |
| AC-004 | REQ-002 | Given the final tree, When the Xcode project is generated, Then it is made from `app/xcode/` and builds | `scratch/generate.log` records `Created project at /Users/michelkerkmeester/transcriber-recovery/q074-work/src/app/xcode/TranscriberXcode.xcodeproj` and `xcodegen exit=0`; `scratch/tools.txt` has `Version: 2.49.1`, `Xcode 27.3`; `scratch/build.log` ok line and `build exit=0` | Met | - |
| AC-005 | REQ-003 | Given the final tree, When the gate runs twice, Then both runs print the baseline test and suite counts and no baseline suite name is missing | `scratch/gate1.log` and `scratch/gate2.log` at `head=34ae7a7...` both print `Test run with 2320 tests in 213 suites passed` and `gate exit=0`; `scratch/baseline.txt` prints `Test run with 2320 tests in 213 suites passed` | Met | - |
| AC-006 | REQ-004 | Given the surviving convention checker, When the final tree is read, Then `exclusions.txt`, the exclusion roots and `test_convention_check.py` name the flattened paths under `app/` and the checker test prints `OK` | `scratch/worker-report.md` T027 and T028 rows record `exclusions.txt` without the five `native/` prefixes, `APP_ROOTS` with the four package names plus `scripts`, converter tests `Ran 103 tests OK` and `test_convention_check.py` alone `61 OK`; `scratch/review.md` additional checks report `convention_check.py app` `files=1002 skipped=12 violations=0` | Met | - |
| AC-007 | REQ-004 | Given the repin-only files, When the diff is read, Then `UPSTREAM.json`, `renames.json`, `fork-delta.txt`, the repin-only tools and tests are unchanged and 076 owns their retirement | `scratch/worker-report.md` T008 row records the repin-only files absent and untouched after 076 retired them before this packet; `scratch/review.md` check 1 reports the move commit is all `R100` renames under the app tree | Met | - |
| AC-008 | REQ-005 | Given the final tree, When the three checkers run, Then each equals its phase 0 baseline | `scratch/checkers-before.txt` and `scratch/checkers-after.txt` are equal: `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`; the 1 catalog finding is the `agent-terminal` feature not yet named in `features.tsv`, not this packet's change, fixed in a follow-up after this landing | Met | - |
| AC-009 | REQ-006 | Given the final tree, When every tracked file is searched for `transcriber-app/` and `src/native/`, Then nothing outside the completed spec packets and intended history lines matches | `scratch/leftovers.txt` shows every surviving `transcriber-app/` hit is a dated history row in `references/history-and-open-items.md`, a historical phase row in `app/fork/README.md` or the old release note `changelog/v1.1.4.0.md`; no live path hit remains | Met | - |
| AC-010 | REQ-007 | Given the design system decision, When the docs are read, Then `app/design-system/` is the single docs home, and the queued move of `DESIGN.md` and `mapping.md` is recorded as superseded with the operator's edit untouched | `spec.md` section 3 and Q1 record the single docs home and the superseded queued move; `scratch/worker-report.md` finding 11 records both files stayed under `app/design-system/styles/` and the clone carried no uncommitted edit in `DESIGN.md`; `scratch/review.md` check 6 records `DESIGN.md` appeared only as a `R100` rename with 0 content lines changed | Met | - |
| AC-011 | REQ-008 | Given the two screenshot indexes, When the render command and the paths are read, Then they name the flattened tree, and `check_set.py` prints `RESULT: PASS` | `scratch/worker-report.md` T046 row records the indexes carry the new paths and command substrings; `scratch/check-set.log` at `head=34ae7a7...` has `191 pictures`, `pngs=191 linked=191 missing_links=0 unlinked=0`, `RESULT: PASS`, `check_set exit=0`; `scratch/render-before.log` prints the same before the move | Met | - |
| AC-012 | REQ-009 | Given the final tree, When the repin-only files are checked, Then none was edited for the move and no repin dry run or merge test is run, because 076 retires the flow | `scratch/worker-report.md` T008 row records the repin-only files absent and untouched and its `Not run` list records no repin dry run or merge test; the landing evidence holds no repin-only edit or run | Met | - |
| AC-013 | REQ-010 | Given the final tree, When the install runs and `status.sh` follows, Then the app is healthy and no `FAIL` line prints, or the packet states that no install was taken | `scratch/install.log` records the hidden install on 2026-12-17 at 00:36 local after the no-recording check, `install exit=0`, backups stamped `2026-12-17-0036`, codesign verify passed, installed binary byte-matches the staged build and `transcriber-cli info` answers; `scratch/status-after.log` carries only the commit binding line and no `FAIL` line | Met | - |
| AC-014 | REQ-011 | Given the records, When the packet is read, Then the history row is dated, the parent names phase 074, and the seven documents agree on the counts | The 2026-12-16 row in `references/history-and-open-items.md`, updated in this records commit, names commits `67502b8`, `81c61c3`, `47c3169` and `34ae7a7`, the build and both gate runs at 2320 tests in 213 suites, the equal checker baseline, the 191 picture screenshot set and the hidden install; the parent `specs/system/010-app-fork-improvements/spec.md` phase row 74 names `074-flatten-app-layout/`; `spec.md`, `plan.md`, `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md` carry the same counts | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is `Met` with evidence from the landing. The catalog checker's recorded current baseline is `entries=276 anchors=991 violations=1`: the one finding is the `agent-terminal` feature not yet named in `features.tsv`, not this packet's change, fixed in a follow-up after this landing. The hidden install ran on 2026-12-17 at 00:36 local after the no-recording check with backups stamped `2026-12-17-0036`. `scripts/fork.sh build` and both gate runs at the landed commit passed with 2320 tests in 213 suites, the screenshot set holds 191 pictures with `RESULT: PASS`, and the alignment report at `scratch/alignment-report.md` has P0 0 and P1 0 with two P2 scratch-clone artifacts.
<!-- /ANCHOR:closure -->
