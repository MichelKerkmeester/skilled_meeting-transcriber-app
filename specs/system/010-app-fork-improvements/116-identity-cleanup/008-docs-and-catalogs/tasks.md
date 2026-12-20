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

- [ ] T001 Add four scope sentences and links to `sk-skilled-transcriber/feature-catalog/feature-catalog.md`, `sk-skilled-transcriber/manual-testing-playbook/manual-testing-playbook.md`, `app/feature-catalog/feature-catalog.md` and `app/manual-testing-playbook/manual-testing-playbook.md`. Verify: four links resolve and sentences appear exactly once each.
- [ ] T002 Update 280 app feature catalog entries to new paths, symbols and commands and run check_catalog_anchors. Verify: entries=280 anchors at or above 1114 violations at or below 40.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Update 280 app playbook scenarios to new paths and commands and run check_playbook_scenarios. Verify: scenarios=280 entries=280 violations=0.
- [ ] T004 Update 358 docs and references, architecture, design-system docs, changelog entry and dated 2026-12-19 and 2026-12-20 history lines, and record the remaining 009 upstream host and 010 scrub rows in `PKT/scratch/remaining-old-name.md`. Verify: active doc scan returns only rows listed in that handoff file.
- [ ] T005 Update notice paths, `check_licenses.sh`, `about-acknowledgements` and pin count, remove the stale Lucide credit and keep every third-party notice and licence text intact. Verify: `check_licenses.sh` prints missing=0 notices=complete, Vercel and Phosphor notices pass, `LICENSE` and `app/LICENSE` are unchanged since 007 and the inherited attribution reduction is listed as a 010 handoff row.
- [ ] T006 Retire the old published compatibility map: do not create `app/maintenance/identity-compatibility.tsv`, confirm no old-value keep map ships in `app/` and update the app reference to point at migration and mirror docs. Verify: `test ! -e app/maintenance/identity-compatibility.tsv` and every rename map row maps to a named test in 007 or 009.
- [ ] T007 Port active stale done-checks and checkers in specs to new paths, suites and licence allowlist without changing intent or historical receipts. Verify: no active check names a removed path or suite and receipts unchanged.
- [ ] T007b Rewrite `app/maintenance/markers.json` 5 old-name marker values and the five matching source literals in `custom-word-dictionary.swift:49`, `dictionary-command.swift:562`, `mlx-speech-backend.swift:62`, `ui-inspection.swift:15` and `menu-panel.swift:773` in lockstep, record the writes in `PKT/scratch/markers-rewrite.md` and add `app/maintenance/markers.json` to the `PKT/scratch/remaining-old-name.md` handoff as scrubbed. Verify: `git grep -i muesli -- app/maintenance/markers.json` returns no line and the build prints its `ok` line with `verify_markers` passing.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T008 Run intermediate static scans: tracked path, symlink, active content handoff rows, compiled plist and entitlements. Verify: path scan prints 0, broken=0, plist and entitlements show new values and no cloud, and remaining rows are listed in the handoff file.
- [ ] T009 Run four checker commands, 119 checker tests, ported AI tests explicitly, check_licenses and check_set screens and components. Verify: all exit 0 and check_set prints RESULT: PASS for both sets.
- [ ] T010 Run build, previews, two full gates and strict validation, record intermediate scope notes and process evidence in acceptance. Verify: gates equal counts with Suite "Identity migration" passed and validate prints RESULT: PASSED.
- [ ] T011 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T012 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- [ ] Every requirement verification command ran and its observed output is recorded
- [ ] Both gate runs passed with zero failures and equal counts at or above baseline
- [ ] The old compatibility map is retired, every third-party notice is intact and handoff rows for 009 and 010 are recorded
- [ ] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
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

- [ ] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded
- [ ] CHK-102 [P0] Inventory rows and rename map rows for this child match the tree at head
- [ ] CHK-103 [P0] Reviewed maps exist in `PKT/scratch/` before the first edit
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id
- [ ] CHK-111 [P0] No new prose uses an em dash or semicolon
- [ ] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Every requirement verification command passes and its output is recorded
- [ ] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline
- [ ] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`
- [ ] CHK-123 [P0] Child-specific tests named in spec requirements pass with individual result lines
- [ ] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
- [ ] CHK-131 [P0] No push and no install happen in the lane
- [ ] CHK-132 [P0] Third-party notices stay intact and the retired compatibility map never ships in app
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated
- [ ] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED`
- [ ] CHK-143 [P0] Handoff rows for 009 upstream hosts and 010 whole-tree scrub and attribution reduction are recorded in `scratch/remaining-old-name.md`
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Only this child folder and its named app paths change
- [ ] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. Every task, checklist row and acceptance row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
