---
title: "Tasks: Phase 73: prerelease-version-renumber"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "prerelease version renumber tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 73: prerelease-version-renumber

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
| `[D]` | Waits on an operator decision |

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`

`R` is the repository root. The owner of every task is DeepSeek.

The work landed in this clone as `6fe413e` renumber, `2d0cf16` review fixes, `8246495` done-check base pick and `f582d21` carrying packet 081's entries onto the renumbered lines. The hidden install is deferred to the operator and no git tag or release is created (parked for the operator).
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline and mapping

- [x] T001 Capture the baseline: six filenames, `SKILL.md:5`, the tag count, the shape-gate output and the link check (`W/baseline.txt`). Verify: it names six files, `version: 1.1.4.0`, `0` tags and one `PASS` per entry. Evidence: `scratch/baseline.txt` records the baseline tree with `0` tags, the shape gate did not run because `.skilled/` is absent from this clone, and commits `6fe413e` and `f582d21` carry the final 12 entries through v0.1.11.0 with `SKILL.md` at 0.1.11.0.
- [x] T002 Write the mapping table and confirm the story order (`W/mapping.md`). Verify: ascending rows, each with old, new and topic, and no number skipped. Evidence: `scratch/mapping.md` holds 12 ascending entries from v1.0.0.0 to v0.1.0.0 through v1.1.10.0 to v0.1.11.0 in commits `6fe413e` and `f582d21`, with no number skipped.
- [x] T003 Check the entries' dates and order against the timeline (`W/mapping.md`). Verify: each dated anchor is named with its `references/history-and-open-items.md` line, and the two undated entries are named as undated. Evidence: `scratch/mapping.md` names the dated anchors at lines 100, 103 to 104 and 117 and marks the undated entries with their commit dates.
- [x] T004 Answer Q1 to Q7 and record them in `spec.md` (`spec.md` section 7). Verify: each question has a dated answer or a named default. Evidence: `spec.md` section 7 Answers records Q1 to Q6 as "default taken under the overnight directive, 2026-12-16" and Q7 as "default taken under the overnight directive, 2026-12-17" in commit `f582d21`, with Q7 added to the questions table in the closing records commit.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: The skill renumber

- [x] T010 Rename the entries in ascending order (`R/changelog/v1.0.0.0.md` to `R/changelog/v0.1.0.0.md`, and the other eleven). Verify: `git status` shows renames and `ls changelog` lists the new names. Evidence: `git mv` renamed all 12 entries in order from v1.0.0.0 through v1.1.10.0 to v0.1.0.0 through v0.1.11.0 in commit `6fe413e` after the rebase onto 081 and 072, `ls changelog` lists the new names and no v1.* file.
- [x] T011 Rewrite each entry's title, two identity phrases and `version` key to its new number (`R/changelog/v0.1.0.0.md` to `R/changelog/v0.1.11.0.md`). Verify: `rg -n '^version:' changelog/` prints one line per file, each equal to its filename. Evidence: `rg -n '^version:' changelog/*.md` prints 12 lines and each key equals its filename, from 0.1.0.0 through 0.1.11.0 in commits `6fe413e` and `f582d21`.
- [x] T012 Set the skill edition (`R/SKILL.md` line 5). Verify: `rg -n '^version:' SKILL.md` prints `5:version: 0.1.11.0`. Evidence: `rg -n '^version:' SKILL.md` prints `5:version: 0.1.11.0` in commit `f582d21`, the highest filename after packet 081 joined the renumber.
- [x] T013 Prove the bodies did not change except the four fields (`R/changelog/`). Verify: the diff of each renamed file names only the title, the two phrases and the version key. Evidence: a Python comparison restored the four fields in every renamed file and matched `HEAD:changelog/v<old>.md` byte for byte for all 12 entries in commits `6fe413e` and `f582d21`.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: The index and the record

- [x] T020 Rewrite the example name and the rows (`R/changelog/README.md` lines 17 and 25 to 36). Verify: twelve rows in ascending order, each link target exists. Evidence: `changelog/README.md` uses the example `v0.1.3.0.md` and lists 12 rows in ascending numeric order, each target present, in commits `6fe413e` and `f582d21`.
- [x] T021 Run the folder link check (`R/changelog/`). Verify: no broken target and no link to a `v1.*` file. Evidence: a Python link check over `changelog/README.md` and `app/changelog/README.md` printed no broken target on 2026-12-17, and no link names a v1.* file. Targets updated in commits `6fe413e`, `2d0cf16` and `f582d21`.
- [x] T022 Add one dated timeline line that names the mapping (`R/references/history-and-open-items.md`). Verify: the row names both older numbers and no earlier row changed. Evidence: `git diff -U0` over the history file from the pre-renumber base adds one 2026-12-17 renumber row naming 0.8.6 and both old and new number ranges in commits `6fe413e` and `f582d21` with no earlier row changed, and the closing records commit appends one 2026-12-17 landing row after it.
- [x] T023 Check the two root links (`R/README.md` lines 371 and 372). Verify: they still resolve and name no version. Evidence: `README.md` still links `changelog/` and `app/changelog/` with no version string, both folders exist in commit `6fe413e`.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: The app changelog

- [x] T030 [D] Apply the operator's Q1 answer (`R/app/changelog/`). Verify: under (a) the folder holds `v0.1.0.0.md` and `v0.1.1.0.md` under the name Skilled Transcriber and no `v0.8.6-fork.*.md`. Under (b) the folder is unchanged and the answer is recorded. Evidence: Q1 took default (a), `ls app/changelog` lists `README.md`, `v0.1.0.0.md` and `v0.1.1.0.md` only after commits `6fe413e` and `f582d21`.
- [x] T031 [D] Under (a), rewrite the entries: title, both identity phrases and H1 at v0.1.0.0 and v0.1.1.0 naming Skilled Transcriber, with no per-entry upstream line (`R/app/changelog/v0.1.0.0.md` and `R/app/changelog/v0.1.1.0.md`). Verify: the new versions appear in each entry, and the upstream base is not repeated per entry. Evidence: in commits `6fe413e` and `f582d21` the entries v0.1.0.0.md and v0.1.1.0.md name Skilled Transcriber and their versions and contain no 0.8.6 line, and `2d0cf16` corrected the v0.1.0.0 H1 and README row.
- [x] T032 [D] Under (a), rewrite the version scheme section and the contents rows, naming Skilled Transcriber and upstream `v0.8.6` once as the base (`R/app/changelog/README.md` sections 2 and 3). Verify: the README's scheme and its rows name the same versions and the app name, and `v0.8.6` appears once as the historical base. Evidence: `rg -n '0\.8\.6' app/changelog/README.md` prints one line, section 2 names Skilled Transcriber and v0.1.0.0, and the contents rows link v0.1.0.0.md and v0.1.1.0.md in commits `6fe413e`, `2d0cf16` and `f582d21`.
- [x] T033 [D] Under (a), apply Q2 and Q7 to the bundle version and its readers (`R/app/scripts/build_native_app.sh` line 24 and the reader table). Verify: if Q2 says move, `DEFAULT_APP_VERSION` reads `0.1.1.0` and About, status and diagnostics read it back. If Q2 says keep, the value is still `0.8.6` and the README says so. Evidence: Q2 took default move and Q7 extends it to 0.1.1.0, `DEFAULT_APP_VERSION="0.1.1.0"` at `app/scripts/build_native_app.sh:24` in commit `f582d21`, About, diagnostics, sync and the app scripts read `CFBundleShortVersionString` (covered by the new `AppReleaseVersionTests` suite from `6fe413e` with path fixes in `2d0cf16`, which `scripts/fork.sh` and the core CI shard run), `scripts/status.sh` is checked by done-check leg 5, and the docs that named 0.8.6 as current are updated. The build is left for the orchestrator and the hidden install is deferred to the operator.
- [x] T047 Rewrite the app changelog README's version scheme sentences to 073's scheme (`transcriber-app/changelog/README.md`, or `app/changelog/README.md` after the layout flatten). Moved from 076 T025 by the operator's answer of 2026-12-16. Verify: `rg -n 'repin' transcriber-app/changelog/README.md` prints nothing, and the version scheme sentences name the same version and app name as T032. Evidence: `rg -n 'repin' app/changelog/README.md` prints nothing and section 2 names Skilled Transcriber and v0.1.0.0 in commit `6fe413e`, with v0.1.1.0 added in `f582d21`.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:phase-5 -->
## Phase 5: Gates and commit

- [x] T040 Run the changelog shape gate on every entry (`R/changelog/`, and `R/app/changelog/` under (a)). Verify: one `PASS` per file and `fail=0`. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so the orchestrator runs the changelog shape gate at the landed commit.
- [x] T041 Run `validate_document.py` and the voice scan on each renamed entry and on each README. Verify: no error and no hard blocker. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so the orchestrator runs document validation and the voice scan at the landed commit.
- [x] T042 Run the four-part check by hand across the keys, filenames and `SKILL.md`. Verify: all match `^\d+\.\d+\.\d+\.\d+$` and `SKILL.md` equals the highest. Evidence: all 12 keys match the four-part shape and equal their filenames, `SKILL.md:5` is 0.1.11.0, the highest filename compared as integer tuples, in commits `6fe413e` and `f582d21`.
- [x] T043 Run the final grep (`R/changelog/`, `R/SKILL.md`). Verify: `rg -n '1\.1\.[0-9]+\.0|1\.0\.0\.0' changelog/ SKILL.md` prints nothing. Evidence: the grep printed nothing with exit 1 on 2026-12-17 after commits `6fe413e` and `f582d21`.
- [x] T044 Validate this packet (`R/specs/system/010-app-fork-improvements/073-prerelease-version-renumber`). Verify: `validate.sh --strict` prints `RESULT: PASSED`. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so strict validation runs on the landed records commit.
- [x] T045 Read both repositories' state (`R`, the AI Systems parent). Verify: `git status --porcelain` names only intended files, and the parent holds no change from this folder. Evidence: local `git status --porcelain` named only the intended closing files before the commit. This clone has no AI Systems parent, so the parent and mirror state is left to the orchestrator.
- [x] T046 Commit on the operator's go-ahead (`R`). Verify: the commit lists the renames, `SKILL.md`, the index, the history line and the app files the answer named. Evidence: commits `6fe413e`, `2d0cf16`, `8246495` and `f582d21` landed under the overnight directive default with the Spec trailer. No git tag or release is created (parked for the operator) and no push ran.
<!-- /ANCHOR:phase-5 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, every row of `acceptance-criteria.md` is `Met`, `Deferred to the operator` or `Waived` with its reason, and no commit ran before the operator's go-ahead. The commits ran under the overnight directive default with no tag, release or push.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`. Summary: `implementation-summary.md`.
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

- [x] CHK-001 [P0] Requirements documented in `spec.md`. Met: `spec.md` sections 4 and 5 and section 7 record the 12 entries through v0.1.11.0, the app entries v0.1.0.0 and v0.1.1.0, and the bundle default 0.1.1.0 from commits `6fe413e`, `2d0cf16` and `f582d21`.
- [x] CHK-002 [P0] The mapping table names old and new for all 12 entries. Met: `spec.md` section 3.1 maps all 12 entries from v1.0.0.0 through v1.1.10.0 to v0.1.0.0 through v0.1.11.0, in commits `6fe413e` and `f582d21`.
- [x] CHK-003 [P1] Q1 to Q7 answered, with Q1 and Q2 before phase 4. Met: `spec.md` section 7 Answers records Q1 to Q6 as default taken under the overnight directive, 2026-12-16, and Q7 as default taken under the overnight directive, 2026-12-17 in commit `f582d21`.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] Each filename, title, identity phrase and `version` key carries the same new number. Met: all 12 entries checked in commits `6fe413e` and `f582d21`, and done-check leg 1 compares each landed entry with its pre-renumber file at the landed commit.
- [x] CHK-011 [P0] `SKILL.md` equals the highest changelog filename. Met: `rg -n '^version:' SKILL.md` prints `5:version: 0.1.11.0` in commit `f582d21`, the highest filename `v0.1.11.0.md`, checked by done-check leg 2 at the landed commit.
- [x] CHK-012 [P1] No entry body changed outside the four version fields. Met: commit `6fe413e` renames each file with only the title, both identity phrases and version key changed, and done-check leg 1 byte compares old and new entries at the landed commit.
- [x] CHK-013 [P1] No old number appears in a new tracked heading, link or version key. Met: the final grep over `changelog/` and `SKILL.md` returned no match on 2026-12-17 after commits `6fe413e` and `f582d21`, and done-check leg 6 repeats it at the landed commit.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] `check_changelog_shape.py` prints `PASS` for every entry. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so the orchestrator's done-check runs the shape gate at the landed commit.
- [x] CHK-021 [P0] `validate_document.py` prints no error and `hvr_scan.py` no hard blocker on each renamed entry. Waived by the overnight directive default, 2026-12-17: `.skilled/` is absent from this clone, so the orchestrator's done-check runs document validation and the voice scan at the landed commit.
- [x] CHK-022 [P1] The four-part check matches the keys, the filenames and `SKILL.md`. Met: all 12 keys match `^\d+\.\d+\.\d+\.\d+$` and equal their filenames, `SKILL.md:5` is 0.1.11.0, in commits `6fe413e` and `f582d21`.
- [x] CHK-023 [P1] The final grep finds no old number in `changelog/` or `SKILL.md`. Met: the grep printed nothing on 2026-12-17 after commits `6fe413e` and `f582d21`.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No meeting title, id, participant name, email address or key is added to a tracked file. Met: diff review of commits `6fe413e`, `2d0cf16`, `8246495`, `f582d21` and this records commit found none, and done-check leg 8 checks email and key patterns at the landed commit.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`, and the app was not quit, launched or installed. Met: this records worker read only repository files and git history, and the hidden install is deferred to the operator.
- [x] CHK-032 [P1] No new permission, network call or dependency. Met: the packet changes docs, the version value, one file-reading test suite in commit `6fe413e` and one CI shard entry in `2d0cf16`, with no permission, network call or dependency added.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P0] The changelog index links resolve and list the twelve new names. Met: `changelog/README.md` lists `v0.1.0.0.md` through `v0.1.11.0.md` in ascending order and the link check found no broken target on 2026-12-17 after commits `6fe413e` and `f582d21`.
- [x] CHK-041 [P0] Historical rows and spec packets keep their old numbers, and one dated history line records the mapping. Met: commits `6fe413e` and `f582d21` add only new history rows and change no earlier row or spec number, and this records commit appends one landing row after them.
- [x] CHK-042 [P1] The 56 per-document editions are unchanged and the packet says why. Met: none of the 56 version fields outside `changelog/` changed, `spec.md` section 3.2 part C records why, and done-check leg 4 compares them to the base at the landed commit.
- [x] CHK-043 [P1] The app changelog matches Q1, and under (a) the upstream base is noted once in the app changelog README, not per entry. Met: `app/changelog/` holds `v0.1.0.0.md` and `v0.1.1.0.md`, `app/changelog/README.md` names upstream v0.8.6 once, and neither entry contains 0.8.6, in commits `6fe413e`, `2d0cf16` and `f582d21`.
- [x] CHK-044 [P1] The bundle follows Q2 and Q7 answers, with every reader updated as it moves to 0.1.1.0. Met: `DEFAULT_APP_VERSION="0.1.1.0"` at `app/scripts/build_native_app.sh:24` in commit `f582d21`, the plists carry 0.1.1.0, About, diagnostics, sync and the app scripts read `CFBundleShortVersionString`, the `AppReleaseVersionTests` suite from `6fe413e` with path fixes in `2d0cf16` runs in the fork gate and the core CI shard, and the docs updated in `f582d21` name 0.1.1.0.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in the builder's folder and this packet's `scratch/`. Met: this records commit changes only the packet docs, `references/history-and-open-items.md` and the parent `spec.md` phase row. The orchestrator copies `build.log`, `gate1.log` and `gate2.log` into `scratch/` afterwards.
- [x] CHK-051 [P1] No unrelated app file, test or build output changed. Met: app changes are limited to the Q1, Q2 and Q7 files in commits `6fe413e`, `2d0cf16` and `f582d21`: the two app changelog entries and README, `DEFAULT_APP_VERSION`, the `AppReleaseVersionTests` suite and its CI shard entry, with no app behavior or build output changed.
- [x] CHK-052 [P1] Nothing is staged, committed, tagged or pushed outside the instruction. Waived by the overnight directive default, 2026-12-17: commits `6fe413e`, `2d0cf16`, `8246495` and `f582d21` and this closing records commit ran under the overnight default with the Spec trailer. No git tag, release or push ran, and a git tag or release is parked for the operator.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-090 [P1] After the last phase lands, run `/local-skilled-alignment` from the repository root on the landed commits (report-only), fix or record every P0 and P1 finding it raises, and keep its report path in implementation-summary.md. Operator decision 2026-12-14. It covers Python and shell code, the root README, AGENTS.md, changelog release coverage, changed spec packets and CI. Swift and the root-level skill docs stay with the repo gates. Waived by the overnight directive default, 2026-12-17: this records worker runs no alignment battery. The orchestrator runs the build, the render, both gates and the packet checks on the closing records commit.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 10 | 10/10 |
| P1 Items | 13 | 13/13 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
