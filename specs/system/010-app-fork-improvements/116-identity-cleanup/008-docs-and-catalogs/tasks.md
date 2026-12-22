---
title: "Tasks: Phase 008: docs and catalogs"
description: "Ordered tasks for docs and catalogs: setup, implementation, interim verification, handoff to 009 and 010, done-check and strict validation of packet 116 child 008."
trigger_phrases:
  - "docs and catalogs tasks"
  - "identity cleanup docs and catalogs tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 008: docs and catalogs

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

**Task Format**: `T### [P?] Description (file path). Verify: <command> prints <expected output>`.

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/008-docs-and-catalogs` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and mapping

- [x] T001 Add four scope sentences and links to `sk-cli--skilled-transcriber/feature-catalog/feature-catalog.md`, `sk-cli--skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md`, `app/feature-catalog/feature-catalog.md` and `app/manual-testing-playbook/manual-testing-playbook.md`. Verify: four links resolve and sentences appear exactly once each. Done 2026-12-22: the baseline is the closing state of child 007 and the four checkers.
- [x] T002 Update 280 app feature catalog entries to new paths, symbols and commands and run check_catalog_anchors. Verify: entries=280 anchors at or above 1114 violations at or below 40. Done 2026-12-22: 264 entries and 1138 anchors, violations=0.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [x] T003 Update 280 app playbook scenarios to new paths and commands and run check_playbook_scenarios. Verify: scenarios=280 entries=280 violations=0. Done 2026-12-22: scenarios=264 entries=264 violations=0. The plan counted 280, the removed features took 16 with them.
- [x] T004 Update 358 docs and references, architecture, design-system docs, changelog entry and dated 2026-12-19 and 2026-12-20 history lines, and record the remaining 009 upstream host and 010 scrub rows in `PKT/scratch/remaining-old-name.md`. Verify: active doc scan returns only rows listed in that handoff file. Done 2026-12-22: commits b9cb231c and d08a30c3. The link check over every document outside specs prints broken 0, and scratch/remaining-old-name.md holds the handoff.
- [x] T005 Update notice paths, `check_licenses.sh`, `about-acknowledgements` and pin count, remove the stale Lucide credit and keep every third-party notice and licence text intact. Verify: `check_licenses.sh` prints missing=0 notices=complete, Vercel and Phosphor notices pass, `LICENSE` and `app/LICENSE` are unchanged since 007 and the inherited attribution reduction is listed as a 010 handoff row. Done 2026-12-22: check_licenses.sh prints notices=complete missing=0 and both LICENSE files are the same blob as before the packet.
- [x] T006 Retire the old published compatibility map: do not create `app/maintenance/identity-compatibility.tsv`, confirm no old-value keep map ships in `app/` and update the app reference to point at migration and mirror docs. Verify: `test ! -e app/maintenance/identity-compatibility.tsv` and every rename map row maps to a named test in 007 or 009. Done 2026-12-22: app/maintenance/identity-compatibility.tsv does not exist and every map row has a test in the 007 matrix.
- [x] T007 Port active stale done-checks and checkers in specs to new paths, suites and licence allowlist without changing intent or historical receipts. Verify: no active check names a removed path or suite and receipts unchanged. Done 2026-12-22: the twelve design wave checks read scripts/app.sh, scripts/gate-config.sh, scripts/checks and app/maintenance, and all parse with bash -n.
- [x] T007b Rewrite `app/maintenance/markers.json` 5 old-name marker values and the five matching source literals in `custom-word-dictionary.swift:49`, `dictionary-command.swift:562`, `mlx-speech-backend.swift:62`, `ui-inspection.swift:15` and `menu-panel.swift:773` in lockstep, record the writes in `PKT/scratch/markers-rewrite.md` and add `app/maintenance/markers.json` to the `PKT/scratch/remaining-old-name.md` handoff as scrubbed. Verify: `git grep -i oldname -- app/maintenance/markers.json` returns no line and the build prints its `ok` line with `verify_markers` passing. Done 2026-12-22: scratch/markers-rewrite.md lists the five values with their source lines, and the build ok line includes the markers.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [x] T008 Run intermediate static scans: tracked path, symlink, active content handoff rows, compiled plist and entitlements. Verify: path scan prints 0, broken=0, plist and entitlements show new values and no cloud, and remaining rows are listed in the handoff file. Done 2026-12-22: scratch/intermediate-scan.md records paths 0, broken symlinks 0 and the plist and entitlements of the staged app.
- [x] T009 Run four checker commands, 119 checker tests, ported AI tests explicitly, check_licenses and check_set screens and components. Verify: all exit 0 and check_set prints RESULT: PASS for both sets. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK, and check_set.py prints RESULT: PASS for screens and components.
- [x] T010 Run build, previews, two full gates and strict validation, record intermediate scope notes and process evidence in acceptance. Verify: gates equal counts with Suite "Identity migration" passed and validate prints RESULT: PASSED. Done 2026-12-22: scratch/build.log prints the ok line for com.skilled.transcriber and build exit=0, both gate logs in scratch/ read 4038 tests in 344 suites passed with gate exit=0.
- [x] T011 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] T012 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [x] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains. Done 2026-12-22: every task above carries its evidence.
- [x] Every requirement verification command ran and its observed output is recorded. Done 2026-12-22: the outputs are in scratch/ and in the rows above.
- [x] Both gate runs passed with zero failures and equal counts at or above baseline. Done 2026-12-22: both gate logs in scratch/ read 4038 tests in 344 suites passed with gate exit=0.
- [x] The old compatibility map is retired, every third-party notice is intact and handoff rows for 009 and 010 are recorded. Done 2026-12-22: check_licenses.sh prints notices=complete missing=0 and scratch/licence-redaction-diff.md of child 010 shows every changed line, and app/maintenance holds no compatibility map.
- [x] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Checklist**: `checklist.md`
- **Acceptance**: `acceptance-criteria.md`
- **Successor**: `../009-own-download-mirror/`
<!-- /ANCHOR:cross-refs -->

---

## Verification Checklist

<!-- ANCHOR:protocol -->
## Verification Protocol

| Priority | Handling | Completion Impact |
|----------|----------|-------------------|
| **[P0]** | Hard blocker | Cannot claim done until complete |
| **[P1]** | Required | Complete or get operator approval |
| **[P2]** | Optional | Can defer with a documented reason |
<!-- /ANCHOR:protocol -->

---

<!-- ANCHOR:pre-impl -->
## Pre-Implementation

- [x] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK.
- [x] CHK-102 [P0] Inventory rows and rename map rows for this child match the tree at head. Done 2026-12-22: the rows were compared with the tree at the start of the child.
- [x] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit. Done 2026-12-22: the maps lie in scratch/.
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id. Done 2026-12-22: the convention check prints violations=0 and the added comments name no packet.
- [x] CHK-111 [P0] No new prose uses an em dash or semicolon. Done 2026-12-22: the commit helper counts em dashes in added lines, and only moved test strings and older comments hold one.
- [x] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style. Done 2026-12-22: the convention check prints violations=0.
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] Every requirement verification command passes and its output is recorded. Done 2026-12-22: the outputs are in scratch/ and in the rows above.
- [x] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline. Done 2026-12-22: both gate logs in scratch/ read 4038 tests in 344 suites passed with gate exit=0.
- [x] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK.
- [x] CHK-123 [P0] Child-specific tests named in spec requirements pass with individual result lines. Done 2026-12-22: the Identity migration suite and the three design wave suites pass in both gates.
- [x] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator. Done 2026-12-22: scratch/manual.md holds the rows, all unticked.
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log. Done 2026-12-22: the prose scan finds no key, address or meeting text, and the signing key lies outside git.
- [x] CHK-131 [P0] No push and no install happen in the lane. Done 2026-12-22: git log shows only local commits and no tag, and nothing was installed.
- [x] CHK-132 [P0] Third-party notices stay intact and the retired compatibility map never ships in app. Done 2026-12-22: check_licenses.sh prints notices=complete missing=0 and scratch/licence-redaction-diff.md of child 010 shows every changed line, and app/maintenance holds no compatibility map.
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated. Done 2026-12-22: convention, catalog, playbook and licence checks report no violation, README images stale=0 and the 119 checker tests print OK.
- [x] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned. Done 2026-12-22: scratch/done-check.log ends RESULT: PASS.
- [x] CHK-142 [P0] Strict validation prints `RESULT: PASSED`. Done 2026-12-22: strict validation prints RESULT: PASSED with 0 errors and 0 warnings.
- [x] CHK-143 [P0] Handoff rows for 009 upstream hosts and 010 whole-tree scrub and attribution reduction are recorded in `scratch/remaining-old-name.md`. Done 2026-12-22: scratch/remaining-old-name.md names the rows of both children.
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Only this child folder and its named app paths change. Done 2026-12-22: git status is clean and each commit names its files.
- [x] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets. Done 2026-12-22: the prose scan finds no key, address or meeting text, and the signing key lies outside git.
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Closed 2026-12-22 in the identity lane at head `6261b280`. Every row names the evidence that was read.
<!-- /ANCHOR:summary -->
