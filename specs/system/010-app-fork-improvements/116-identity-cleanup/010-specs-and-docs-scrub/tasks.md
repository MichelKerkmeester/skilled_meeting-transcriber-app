---
title: "Tasks: Phase 010: specs and docs scrub"
description: "Ordered tasks for specs and docs scrub: baseline and map, spec folder renames, mention rewrites, licence reduction, local folder scrubs, tests and gates, final zero-hit sweep, done-check and strict validation of packet 116 child 010."
trigger_phrases:
  - "specs and docs scrub tasks"
  - "whole tree zero hit tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 010: specs and docs scrub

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

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/010-specs-and-docs-scrub` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Baseline and map

- [ ] T001 Record the predecessor baseline counts, `PKT/scratch/scrub-map.tsv`, `PKT/scratch/local-folder-map.tsv` and `PKT/scratch/orchestrator-folder-renames.md`. Verify: baseline records 1130 paths, 50578 occurrences and 2911 files or lower counts from 009, and both map files are non-empty.
- [ ] T002 Rename the three spec folders with `git mv`, update the 26 files' path metadata and every folder reference, run `repair-derived.cjs --apply` for each renamed folder and validate each strictly. Verify: `git ls-files specs | grep -i muesli | wc -l` prints 0 and each renamed folder validates with `RESULT: PASSED`.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T003 Rewrite every mention in tests, fixtures, scripts docs, GitHub files and `sk-code-skilled-transcriber/` docs with the shared map, keeping migration and mirror tests matching legacy values and upstream hosts only through encoded bytes or fragments. Verify: old token scan over those paths returns no line and no test is deleted.
- [ ] T004 Rewrite every mention in READMEs, `sk-skilled-transcriber/references`, `sk-skilled-transcriber/feature-catalog`, `sk-skilled-transcriber/manual-testing-playbook`, `sk-skilled-transcriber/changelog`, design-system docs, app docs and changelogs, preserving anchors, scenario ids, counts and links. Verify: old token scan over those paths returns no file and the four checkers and `check_set.py` pass.
- [ ] T004b Rewrite the remaining hit groups the 116 audits found: `sk-skilled-transcriber/scripts/**` code, docs and comments including `sk-skilled-transcriber/scripts/collect_meetings.py:41`, `sk-skilled-transcriber/scripts/status.sh:23-25` and the other eight code scripts, repository `scripts/**`, `sk-skilled-transcriber/assets/**` including `sk-skilled-transcriber/assets/config-snapshot/custom-words.json:8`, `.gitignore:15,39`, `app/.gitignore:110` including the `muesli_app_icon_traced` pattern, `sk-skilled-transcriber/benchmark/**` including `sk-skilled-transcriber/benchmark/README.md:2`, and `app/maintenance/**` including `app/maintenance/markers.json`. Verify: `rg -l -i muesli -- scripts sk-skilled-transcriber/scripts sk-skilled-transcriber/assets .gitignore app/.gitignore sk-skilled-transcriber/benchmark app/maintenance` returns no file and `git grep -i muesli -- scripts sk-skilled-transcriber/scripts sk-skilled-transcriber/assets .gitignore app/.gitignore sk-skilled-transcriber/benchmark app/maintenance` returns no line.
- [ ] T005 Rewrite every mention in `NOTICE`, `THIRD-PARTY-NOTICES`, both `LICENSE` files, `app/NOTICE`, retained licence texts, `about-acknowledgements.swift`, its tests and `scripts/check_licenses.sh`, reducing the inherited attribution to the MIT copyright line plus permission text with no project name and no old link while keeping every other third-party notice intact. Verify: `check_licenses.sh` prints missing=0 notices=complete, the copyright and permission lines are present, `cmp` shows `LICENSE` and `app/LICENSE` byte-identical to the predecessor head, and `PKT/scratch/licence-redaction-diff.md` proves every other third-party block unchanged.
- [ ] T006 Rewrite every mention in `specs/` with the shared map, including the 116 planning docs, closed packets and the legacy rename map, keeping front matter titles, template headers, anchors, links and documented facts. Run `repair-derived.cjs --apply` for every 116 folder and scrub this child folder last. Verify: `git grep -i muesli -- specs` returns nothing, the 116 parent and all twelve children validate with `RESULT: PASSED` and no new broken relative link exists.
- [ ] T007 Scrub the local working folder names under the orchestrator map in spec docs and elsewhere. Verify: `rg -l 'muesli-recovery' -- .` returns no file and the mapping and orchestrator rename status are recorded in scratch.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T008 Run build, previews, the 119 checker tests, every native suite including `Identity migration` and the mirror host suite, two full gates with `Suite "Identity migration" passed` and strict validation of the parent and twelve children. Verify: both gate logs end `gate exit=0 seconds=<n>` with zero failures and equal counts and every validation prints `RESULT: PASSED`.
- [ ] T009 Run the final sweep over the whole tree: `git grep -i muesli`, `git ls-files | grep -i muesli`, NUL-safe path and symlink scan, whole-tree content scan, compiled plist and resource checks, checkers, `check_licenses.sh`, `check_set.py`, build and gate logs, and record every command, exit status and excerpt in `PKT/scratch/final-sweep.md`. Verify: both zero-hit commands return only the named A10 blocked model rows in the one model source table, the done-check lists the 7 group names and the sweep file records all commands.
- [ ] T010 Run strict validation and `PKT/scripts/done-check.sh`, capture every leg status in `PKT/scratch/done-check.log`, and confirm the done-check itself carries no readable old token. Verify: validate prints `RESULT: PASSED`, done-check ends `RESULT: PASS` with no automated FAIL and only operator manual rows remain.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- [ ] Both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table and list the 7 group names
- [ ] Renamed spec folders, the 116 parent and all twelve children validate strictly
- [ ] Every other third-party notice is intact and `check_licenses.sh` passes
- [ ] Both gate runs passed with zero failures, equal counts and `Suite "Identity migration" passed`
- [ ] `PKT/scripts/done-check.sh` has no automated FAIL and strict validation prints `RESULT: PASSED`
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Checklist**: `checklist.md`
- **Acceptance**: `acceptance-criteria.md`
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

- [ ] CHK-101 [P0] Previous child closed cleanly and the baseline counts are recorded
- [ ] CHK-102 [P0] Shared scrub map, local folder map and licence redaction plan exist in `PKT/scratch/` before the first edit
- [ ] CHK-103 [P0] Every old token replacement row is collision-checked after Unicode normalization and case folding
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] No code comment names a packet, task, requirement or acceptance id
- [ ] CHK-111 [P0] No new prose uses an em dash or semicolon
- [ ] CHK-112 [P1] Code follows the renamed sk-code and local `sk-code-skilled-transcriber` style
- [ ] CHK-113 [P0] The done-check and tests build the old token from fragments or encoded bytes and never spell it as a readable literal
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] Every requirement verification command passes and its output is recorded
- [ ] CHK-121 [P0] Two full gate runs pass with zero failures and equal counts at or above baseline
- [ ] CHK-122 [P0] All 119 checker tests pass from `scripts/checks`
- [ ] CHK-123 [P0] The full native suite count is at or above baseline with the `Identity migration` and mirror host suite lines in both gates
- [ ] CHK-124 [P1] Operator manual and installed-app checks stay open for the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
- [ ] CHK-131 [P0] No push and no install happen in the lane
- [ ] CHK-132 [P0] Every third-party notice stays intact and only the inherited attribution is reduced
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated
- [ ] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED` for the renamed folders, the parent and twelve children
- [ ] CHK-143 [P0] Both whole-tree zero-hit commands return only the named A10 blocked model rows in the one model source table, the 7 group names are listed and the final sweep and redaction diff are recorded
- [ ] CHK-144 [P0] Every mention in `specs/`, changelogs, notices, licence files, READMEs, catalogs, playbooks and tests is rewritten with the shared map
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Only this child folder, the three renamed spec folders and the named doc, notice, spec and test paths change
- [ ] CHK-151 [P1] Scratch evidence lives under `PKT/scratch/` and is never committed with secrets
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. Every task, checklist row and acceptance row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
