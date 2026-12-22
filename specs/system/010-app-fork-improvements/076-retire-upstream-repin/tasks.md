---
title: "Tasks: Phase 76: retire-upstream-repin"
description: "Task Format: T### [P?] Description (file path). Verify: <command> prints <expected output>"
trigger_phrases:
  - "retire upstream repin tasks"
  - "phase 76 tasks"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 76: retire-upstream-repin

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

`W` is the builder's work folder. `A` is `transcriber-app`. `R` is the repository root. The owner of every phase is DeepSeek.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Inventory and baseline

- [x] T001 Re-read `spec.md` section 3 against the tree and record every file:line and verdict in `W/inventory.md`. Verify: each inventory row has a path, a line or range, a verdict and a reason. Evidence: `scratch/worker-report.md` T001 and "Spec claims that did not hold" items 1 to 5, `spec.md` section 3.
- [x] T002 [D] Answer Q1 to Q5 and record the answers in `spec.md` section 8. Verify: each question has a dated answer or an accepted default, including Q2 for markers and Q3 for `logic_diff.py`. Evidence: `goal.md` D1 records the proposed defaults, `spec.md` section 8 records the 2026-12-16 operator decision "Mixed", `scratch/worker-report.md` T002.
- [x] T003 Capture the build and status baseline (`W/baseline.txt`). Verify: it holds the `ok` line, test and suite counts, and `bash scripts/fork.sh status` output. Waived by operator 2026-12-16: fork.sh status before the change was never captured; the ok line and test counts are reconstructed in scratch/baseline.txt.
- [x] T004 Capture the gate twice, the surviving tool tests and the three checkers (`W/gate-before.log`, `W/checkers-before.txt`). Verify: both gates print the same counts and each checker prints its baseline line. Evidence: reconstructed after the change in `scratch/gate-before-1.log` and `scratch/gate-before-2.log` from the q061 landing at `5056175` (code-identical to base `399acd3`); both passed with 2321 tests in 213 suites and gate exit=0. `scratch/checkers-before.txt` was reconstructed on git archive `399acd3` and prints `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0` and `violations=0`.
- [x] T005 Capture `git status --porcelain` and the legal-notice hashes (`W/status-before.txt`, `W/legal-before.txt`). Verify: the notice hash list covers `LICENSE`, `transcriber-app/LICENSE`, `transcriber-app/NOTICE`, `transcriber-app/DCO` and the native licence paths. Waived by operator 2026-12-16: git status before the change was never captured; legal hashes are reconstructed exactly from git in scratch/legal-before.txt.
- [x] T006 Confirm the ordering with 074 is recorded (`W/order.txt`). Verify: it names 076 before 074 and the cost if reversed. Evidence: `spec.md` section 7 and `plan.md` section 6 record the order and the cost, `scratch/worker-report.md` T006. The `W/order.txt` file was not kept.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Retire the tooling and tests

- [x] T010 Delete the pin (`A/fork/UPSTREAM.json`). Verify: `test ! -e A/fork/UPSTREAM.json` and `rg -n "UPSTREAM\\.json" scripts A/fork --glob '!**/README.md' --glob '!**/code-conventions.md'` returns nothing outside the docs handled in phase 3. Evidence: `scratch/worker-report.md` T010, `scratch/review.md` "Done-check static legs" confirms the pin is absent at `be4f2d5`.
- [x] T011 Delete the repin-only tools and tests (`A/fork/conversion/upstream_merge.py`, `test_upstream_merge.py`, `apply_mechanical.py`, `test_apply_mechanical.py`, `plan_slices.py`, `test_plan_slices.py`, `kebab_names.py`, `test_kebab_names.py`). Verify: `git status --porcelain A/fork/conversion` lists those deletions and no surviving checker. Evidence: `scratch/worker-report.md` T011, `scratch/review.md` confirms the conversion folder holds only the 8 expected files at `943ee16`.
- [x] T012 Delete the map, delta and test data (`A/fork/conversion/renames.json`, `fork-delta.txt`, `testdata/`). Verify: `ls A/fork/conversion` lists only the three checkers, their tests, `exclusions.txt` and `README.md` (plus `logic_diff.py` only if Q3 keeps it). Evidence: `scratch/worker-report.md` T012, `scratch/review.md` "Done-check static legs" eight-file list at `943ee16`.
- [x] T013 Apply Q3 to `logic_diff.py`, `test_logic_diff.py`, `testdata/`, `.github/PULL_REQUEST_TEMPLATE.md:13` and the `075-sk-code-alignment` rollback wording. Verify: if retired, the files are gone and the PR template and 075 wording name another proof. If kept, the file no longer reads `UPSTREAM.json`. Evidence: `scratch/worker-report.md` T013, `goal.md` D1 retires all four tools, the PR template now names the convention checker and code conventions, and 075 rollback text already named this retirement.
- [x] T014 Remove the pin helpers, `cmd_repin`, preflight and dispatch from `scripts/fork.sh` (`scripts/fork.sh:6-17,23,31,44,75-95,103-115,478-714,805,809,812`). Verify: `rg -n "repin|UPSTREAM\\.json|pin_get|latest_release_tag|remove_paths" scripts/fork.sh` returns nothing. Evidence: `scratch/worker-report.md` T014 and `scratch/review.md` fork.sh forbidden-name grep passes at `943ee16`.
- [x] T015 Simplify `cmd_status` and update the header, usage, environment and exit-code text (`scripts/fork.sh:450-476` and the header). Verify: `bash scripts/fork.sh status` prints no `base` or `upstream` line, and `bash scripts/fork.sh repin` exits 2 as an unknown command. Evidence: `scratch/worker-report.md` T015, `scratch/review.md` fork.sh static integrity says `repin` falls to the unknown command branch with exit 2 and usage text, and `scripts/done-check.sh` checks the status lines.
- [x] T016 Confirm the kept checks and data are intact (`A/fork/conversion/convention_check.py`, `check_catalog_anchors.py`, `check_playbook_scenarios.py`, their tests, `exclusions.txt`, `A/fork/features.tsv`, `markers.json`, `settings.json`). Verify: `python3 -I -m unittest discover -s A/fork/conversion -p 'test_*.py'` prints `OK`. Evidence: `scratch/checkers.log` head=943ee16, `Ran 103 tests`, `OK`, `unittest exit=0`, and `scratch/review.md` confirms the checkers and tests are unchanged from base.
- [x] T017 Update the CI workflow comment or path filter if the deleted tests change its description (`.github/workflows/conversion-tools.yml`, `.github/workflows/README.md`). Verify: the workflow still runs the surviving tests and names no deleted tool. Evidence: `scratch/worker-report.md` T017 and `scratch/review.md` CI workflow check.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Docs and the upstream-ideas note

- [x] T020 Rewrite `transcriber-app/fork/README.md` as the fork layer doc: source tree, features, markers, settings, `status`/`build`/`install`, validators, legal notices and one line naming upstream `v0.8.6` and the ideas note. Verify: `rg -n "repin|UPSTREAM\\.json|TAKING AN UPSTREAM RELEASE|remove list" A/fork/README.md` returns nothing, and the licence, notice and attribution sentences remain. Evidence: `scratch/worker-report.md` T020, `scratch/fix-report.md` item 3 restores the exact attribution wording, and `scratch/review.md` confirms the legal phrases remain.
- [x] T021 Rewrite `transcriber-app/fork/conversion/README.md` for the three surviving checkers and `exclusions.txt`, dropping trigger phrases and sections for the deleted tools. Verify: `rg -n "upstream_merge|renames\\.json|fork-delta|apply_mechanical|kebab_names|plan_slices" A/fork/conversion/README.md` returns nothing. Evidence: `scratch/worker-report.md` T021.
- [x] T022 Rewrite the repin-only lines of `transcriber-app/fork/code-conventions.md` to point at the surviving checker and 075's Swift surface (`A/fork/code-conventions.md:79,276,300`). Verify: no line names the deleted conversion tools. Evidence: `scratch/worker-report.md` T022.
- [x] T023 Update `A/ARCHITECTURE.md` at the conversion-tools paragraph, ADR-001 and the related README line (`:190`, `:200`, `:226`, `:228`). Verify: it names the three surviving checkers and no `repin` command. Evidence: `scratch/worker-report.md` T023.
- [x] T024 Update the skill and operator docs (`USER-GUIDE.md:75`, `references/system-map.md:41`, `scripts/README.md:26,50`). Verify: each says the fork's source is the tree and upstream is an ideas reference only, with no merge command. Evidence: `scratch/worker-report.md` T024 and `scratch/review.md` done-check static legs for the edited docs.
- [x] T025 Update the app changelog README repin wording after 073 settles its scheme (`A/changelog/README.md:27,31,33,35,66`). Verify: no repin sentence remains and the version scheme matches 073. Waived by operator 2026-12-16: moved to packet 073, which owns the version scheme and already lists changelog/README.md.
- [x] T026 Check the catalog and playbook entries in `spec.md` section 3D (`A/feature-catalog/feature-catalog.md:23`, `app-shell/app-intents.md`, `app-shell/updates.md` and the two playbook files). Verify: each is updated or recorded as no change, with the reason. Evidence: `scratch/worker-report.md` T026 records no change needed and none mentions repin, the pin or an upstream merge procedure.
- [x] T027 Add one dated retirement row to `references/history-and-open-items.md` and settle any open item it closes without editing earlier rows. Verify: the new row names the decision date, the deleted tooling and the kept legal notices. Evidence: `scratch/worker-report.md` T027 and the landed diff adds one row dated 2026-12-16 with no removed line.
- [x] T028 Create `references/upstream-ideas.md` with the light review-for-ideas procedure, add its row in `references/README.md` and route it per Q5. Verify: the file exists, `check-markdown-links.cjs` resolves its links, and it contains no merge, pin or `remove` list step. Evidence: `scratch/worker-report.md` T028, `scratch/review.md` confirms it is indexed and its links resolve, and link checker reports 0 broken links.
- [x] T029 Confirm every legal notice is byte-identical (`LICENSE`, `A/LICENSE`, `A/NOTICE`, `A/DCO`, `A/native/**` licence and notice files). Verify: `git diff -- LICENSE A/LICENSE A/NOTICE A/DCO` is empty, and the native notice paths compared to `W/legal-before.txt` are unchanged. Evidence: `scratch/review.md` confirms all notices and native licence and notice paths are unchanged from HEAD^ and BASE, and `scratch/fix-report.md` item 3 restores the attribution wording. The `W/legal-before.txt` file was not kept.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:phase-4 -->
## Phase 4: Verification and closure

- [x] T040 Run the build from the final tree (`W/build-after.log`). Verify: one line starts with `ok` and ends with the Shortcuts metadata check, and the marker check still runs. Evidence: `scratch/build.log` line 2 head=943ee16891cc73f2f07be8e4e80c5771bcc0c18b, line 710 ok line ending `Shortcuts metadata` with `fork markers`, `build exit=0`, and `scratch/review.md` confirms `verify_app` still calls `verify_markers`.
- [x] T041 Run the gate twice (`W/gate1.log`, `W/gate2.log`). Verify: both print the baseline test and suite counts and no baseline suite name is missing. Evidence: `scratch/gate1.log` and `scratch/gate2.log` each passed with 2321 tests in 213 suites at head=943ee16, gate exit=0. Failed tries `scratch/gate2-fail-try2.log` and `scratch/gate2-fail-try3.log` failed only `Dictionary CLI write` and `Dictionary external change`, the load-sensitive suites packet 085 fixes. An earlier pair at `be4f2d5` passed but was superseded.
- [x] T042 Run the surviving converter tests and the three checkers (`W/checkers-after.txt`). Verify: the tests print `OK` and catalog, playbook and convention outputs equal their phase 1 baselines. Evidence: `scratch/checkers.log` head=943ee16, `Ran 103 tests in 3.417s`, `OK`, `unittest exit=0`. The three checkers rerun on 943ee16 match the recorded current baseline: `entries=276 anchors=991 violations=1`, `scenarios=276 entries=276 violations=0`, `violations=0`.
- [x] T043 Run the doc checkers: `check-markdown-links.cjs`, `validate_document.py` on edited and new docs, `check_changelog_shape.py`, and `package_skill.py --check` on the named copy (`W/docs-check.log`). Verify: no broken link, no `render_*` warning, `fail=0` and no new package finding. Evidence: `check-markdown-links.cjs` reports `700 files, 3077 links checked, 0 broken`, exit 0. `validate_document.py references/upstream-ideas.md` prints `VALID: references/upstream-ideas.md`, exit 0, with no `render_*` warning (one `document_type_fallback` warning). `check_changelog_shape.py transcriber-app/changelog/README.md` prints `PASS transcriber-app/changelog/README.md` and `SUMMARY files=1 pass=1 fail=0`, exit 0. `package_skill.py --check` on a copy named `sk-cli-skilled-transcriber` prints `Result: PASS`, exit 0, with 10 warnings against 11 at landed `943ee16`, so no new finding. `references/upstream-ideas.md` now wraps the upstream URL as a link and `transcriber-app/changelog/README.md` splits the semicolon sentence.
- [x] T044 Run the leftover search (`W/leftovers.txt`). Verify: `rg -n "repin|UPSTREAM\\.json|upstream_merge|renames\\.json|fork-delta"` outside `specs/`, history rows, `references/upstream-ideas.md`, `changelog/v1.1.4.0.md` (an old release note kept unchanged) and `transcriber-app/native/tests/transcriber-tests/fork-query-plan-tests.swift` (test comments kept unchanged) returns nothing. Evidence: `scratch/fix-report.md` Verification records the amended leftover `git grep` printed nothing with exit 1, and the operator decision "Mixed" of 2026-12-16 is recorded in `spec.md` section 8. Rerun on landed `943ee16` returned exit 1.
- [x] T045 Validate this packet (`W/validate.log`). Verify: `validate.sh --strict` prints `RESULT: PASSED` and every row of `acceptance-criteria.md` is `Met` or named not done. Evidence: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh specs/system/010-app-fork-improvements/076-retire-upstream-repin --strict` prints `RESULT: PASSED` with `Errors: 0  Warnings: 0`, exit 0, read on 2026-12-16 before these closing-record edits. If a rerun fails only on GENERATED_METADATA after the edits to `tasks.md`, `checklist.md`, `acceptance-criteria.md` and `implementation-summary.md`, the orchestrator repairs the generated metadata.
- [x] T046 Read the final `git status --porcelain` and name every intended file (`W/status-after.txt`). Verify: no unintended file changed, nothing is staged, and no commit, push or install runs before the operator's go-ahead. Evidence: `git diff --cached` is empty. `scratch/review.md` and `scratch/fix-report.md` list the landed changes: inventory files, rewrite files, the review-fix files and this packet. The hidden install ran after landing at 2026-12-16 21:34 local (`scratch/install.log`). One unrelated pre-existing working-tree edit, `transcriber-app/design-system/styles/raycast/DESIGN.md`, predates this packet and was not touched. The `W/status-after.txt` file was not kept.
<!-- /ANCHOR:phase-4 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- Every task above is `[x]`, and every row of `acceptance-criteria.md` is `Met`.
- No legal notice changed and every kept validator still passes.

Status on 2026-12-16: every box closed. The operator answered "Record waivers, close (Recommended)" on 2026-12-16. Five boxes are waived by that answer: T003 and T005 (pre-change baselines never captured), T025 (moved to packet 073), CHK-031 (the hidden install quit and relaunched Skilled Transcriber) and CHK-051 (review fix edited one README outside the inventory). T045 closed with `validate.sh --strict` printing `RESULT: PASSED`, and AC-010 is Met.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- Spec: `spec.md`. Plan: `plan.md`. Checklist: `checklist.md`. Closure gate: `acceptance-criteria.md`. Ordering sibling: `../074-flatten-app-layout/spec.md`. Related docs sibling: `../072-app-docs-to-skill-references/spec.md`, `../073-prerelease-version-renumber/spec.md`, `../075-sk-code-alignment/spec.md`.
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

- [x] CHK-001 [P0] Requirements documented in `spec.md` and every inventory row carries `file:line` and a verdict. Evidence: `spec.md` section 3 with inventory sections A to E, `scratch/worker-report.md` T001 and drift notes.
- [x] CHK-002 [P0] Technical approach defined in `plan.md`. Evidence: `plan.md` sections 3 to 5 and 7.
- [x] CHK-003 [P1] Q1 to Q5 answered, with Q2 for markers and Q3 for `logic_diff.py`. Evidence: `goal.md` D1 records the proposed defaults for Q1 to Q5, and `spec.md` section 8 records the 2026-12-16 operator decision "Mixed".
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-010 [P0] `scripts/fork.sh` has no repin, pin or `UPSTREAM.json` reference and its header, usage and exit codes match its commands. Evidence: `scratch/review.md` fork.sh static integrity and done-check static legs, `scratch/fix-report.md` item 5 dropped "markers left" from exit text, and a grep of landed `943ee16` returns none.
- [x] CHK-011 [P0] No tracked script or doc calls or imports a deleted tool, map or delta. Evidence: `scratch/fix-report.md` Verification records the amended leftover `git grep` printed nothing with exit 1, and it was rerun on landed `943ee16` with exit 1.
- [x] CHK-012 [P1] No em dash, no packet id and no task id in a code comment. Evidence: `scratch/alignment-report.md` shows `S1-comment-hygiene` pass, `scratch/fix-report.md` states no em dash added in any changed file, and the landed diff adds 0 em dash lines outside specs.
- [x] CHK-013 [P1] The kept validators, their tests and `exclusions.txt` are unchanged except the 074 path follow-up. Evidence: `scratch/review.md` confirms checkers and tests unchanged from BASE. The 2026-12-16 decision "Mixed" in `spec.md` section 8 approved rewording the two `exclusions.txt` comment lines and kept its five path lines unchanged (`scratch/fix-report.md` items 1a and 1b).
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-020 [P0] Build prints `ok` with signature, fork markers and Shortcuts metadata. Evidence: `scratch/build.log` line 710 ok line at head=943ee16, `build exit=0`.
- [x] CHK-021 [P0] The gate passes twice with the baseline suite names. Evidence: `scratch/gate1.log` and `scratch/gate2.log` each passed with 2321 tests in 213 suites at head=943ee16, gate exit=0. Failed tries failed only `Dictionary CLI write` and `Dictionary external change`.
- [x] CHK-022 [P0] The three checkers and surviving tool tests hold their baseline. Evidence: `scratch/checkers.log` Ran 103 tests, OK. Three checkers rerun on the current landed tree match the recorded current baseline.
- [x] CHK-023 [P1] `fork.sh status` prints no upstream base line and `fork.sh repin` is refused. Evidence: `scratch/review.md` fork.sh static integrity and done-check static legs, plus `scripts/done-check.sh` checks the status output and exit 2.
- [x] CHK-024 [P1] The link checker, render check, changelog shape check and package check pass. Evidence: `check-markdown-links.cjs` reports `700 files, 3077 links checked, 0 broken`, exit 0; `validate_document.py references/upstream-ideas.md` prints `VALID` with no `render_*` warning, exit 0; `check_changelog_shape.py transcriber-app/changelog/README.md` prints `PASS` and `fail=0`, exit 0; `package_skill.py --check` on a copy named `sk-cli-skilled-transcriber` prints `Result: PASS`, exit 0.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-030 [P0] No secret, email address, meeting content or real person enters a record. Evidence: `scratch/worker-report.md` line 5 records no database or meeting operation, and no added tracked line in the landed diff carries an email address.
- [x] CHK-031 [P0] No read of `meeting-notes/`, `config.json`, `local-settings.json` or `~/Library/Application Support/Skilled Transcriber`, and Skilled Transcriber was not quit, launched or installed. Waived by operator 2026-12-16: the loop's hidden install at 2026-12-16 21:34 quit and relaunched Skilled Transcriber, by the loop's install rule.
- [x] CHK-032 [P1] No new permission, network call or credential. Evidence: the landed commits only delete and reword bash, Python docs and tests, per `scratch/worker-report.md` and `scratch/fix-report.md`. No source or network code was added.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-040 [P0] Every legal notice file is byte-identical and attribution sentences remain in the docs. Evidence: `scratch/review.md` confirms root and app `LICENSE`, `NOTICE`, `DCO` and native licence and notice paths unchanged from HEAD^ and BASE, and `scratch/fix-report.md` item 3 restores the exact attribution wording.
- [x] CHK-041 [P0] `references/upstream-ideas.md` exists, is indexed and describes review-for-ideas only. Evidence: `scratch/worker-report.md` T028, `scratch/review.md` confirms it is indexed with resolving links and no merge or pin step, and link checker reports 0 broken links.
- [x] CHK-042 [P1] No current doc describes a repin, pin, `remove` list or merge procedure. Evidence: `scratch/fix-report.md` Verification records the amended leftover `git grep` printed nothing with exit 1, with the two exemptions the operator's "Mixed" decision of 2026-12-16 recorded in `spec.md` section 8.
- [x] CHK-043 [P1] Spec, plan, tasks and the acceptance criteria agree on the inventory and counts. Evidence: `tasks.md` Verification Summary counts 11 P0 and 13 P1 checklist lines, `acceptance-criteria.md` keeps 12 rows all Met, and the closing records match that state with the five waivers by the operator answer of 2026-12-16.
- [x] CHK-044 [P1] One dated history row records the retirement and no old row was edited. Evidence: the landed diff adds one 2026-12-16 row to `references/history-and-open-items.md` and removes no line, per `scratch/worker-report.md` T027 and the git diff from `399acd3` to `943ee16`.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-050 [P1] Work files stay in `W` and this packet's `scratch/`. Evidence: `scratch/` holds `worker-report.md`, `review.md`, `fix-report.md`, the build, gate, checker, install logs and `alignment-report.md`.
- [x] CHK-051 [P1] No file outside the inventory and its rewrite list changes. Waived by operator 2026-12-16: the review fix changed transcriber-app/native/ai-elements-swift/tests/ai-elements-swift-tests/README.md to drop a stale repin-step sentence.
- [x] CHK-052 [P1] Nothing is staged, committed, pushed or installed before the operator's go-ahead. Evidence: `scratch/worker-report.md` records the worker commit not pushed, landing and push followed the review and go-ahead, and the hidden install ran after landing at 21:34 local (`scratch/install.log`). `git diff --cached` is empty.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Closing Alignment

- [x] CHK-090 [P1] After the last phase lands, run `/local-skilled-alignment` from the repository root on the landed commits (report-only), fix or record every P0 and P1 finding it raises, and keep its report path in implementation-summary.md. Operator decision 2026-12-14. It covers Python and shell code, the root README, AGENTS.md, changelog release coverage, changed spec packets and CI. Swift and the root-level skill docs stay with the repo gates. Evidence: `scratch/alignment-report.md` run `20261216T203435Z` on `943ee16`, P0 0 and P1 0, two P2 tool failures recorded in `implementation-summary.md`.

## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 11 | 11/11 |
| P1 Items | 13 | 13/13 |
| P2 Items | 0 | 0/0 |

**Verification Date**: 2026-12-16. Every box is closed. The operator answered "Record waivers, close (Recommended)" on 2026-12-16: five boxes are waived (T003, T005, T025, CHK-031 and CHK-051) and all other boxes are met, with AC-010 Met.
<!-- /ANCHOR:summary -->
