---
title: "Tasks: Identity cleanup"
description: "Ordered task list for the identity cleanup phase parent: plan and validate the eight children, build them in order, gate each child twice, prove the path, content, migration and rollback claims and land the packet."
trigger_phrases:
  - "identity cleanup tasks"
  - "identity cleanup build order tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Identity cleanup

<!-- SPECKIT_LEVEL: phase -->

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

Let `P` be `specs/system/010-app-fork-improvements/116-identity-cleanup`, `S` be the Skilled repository root and `V` be `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh`.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Planning and freeze

- [ ] T001 Read operator amendments A2 to A6 and the A7 addendum, the advisor answer sections and the three loop checks, then freeze a clean signed pre-116 reference and record the four checker baselines and gate count in `P/scratch/freeze-head.md` (`P/spec.md`, `P/plan.md`). Verify: `test -s P/scratch/freeze-head.md` exits 0 and `git status --porcelain` is empty.
- [ ] T002 Re-inventory every advisor identifier and added miss against the frozen tree with `rg`, record counts and evidence in `P/identifier-inventory.json`, and review `P/compatibility-map.tsv` (`P/identifier-inventory.json`, `P/compatibility-map.tsv`). Verify: `python3 -I -c 'import json; d=json.load(open("P/identifier-inventory.json")); assert d["totals"]["tracked_paths_marked"]==1119'` exits 0.
- [ ] T003 Validate the parent and all eight children strictly and record the result (`P`). Verify: `bash $S/.skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh P --strict --no-recursive` prints exactly one `RESULT: PASSED`.
- [ ] T004 Commit the parent packet and each child folder on branch `identity` with a body and the folder's `Spec:` trailer, then register 116 in the parent map and parent graph metadata (`P`, `../spec.md`, `../graph-metadata.json`). Verify: `git log -1 --format=%B` carries `Spec: system/010-app-fork-improvements/116-identity-cleanup` and `git status --porcelain` is empty.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Build children in order

- [ ] T005 Build child 001-relocate-fork-layer from the pre-116 freeze, moving the checkers, data and wrapper and sharing the package and filter definition (`P/001-relocate-fork-layer/`). Verify: `bash P/001-relocate-fork-layer/scripts/done-check.sh` has no automated FAIL and all 119 checker tests pass.
- [ ] T006 Build child 002-rename-paths-and-files with the deterministic collision-checked path map and parity proof (`P/002-rename-paths-and-files/`). Verify: `git ls-files | grep -v '^specs/' | grep -iE 'muesli|fork' | wc -l` prints 0.
- [ ] T007 Build child 003-rename-code-identifiers with the reviewed Swift symbol map, module and test filter renames and catalog anchor updates (`P/003-rename-code-identifiers/`). Verify: the renamed suites pass in both gates and no old Swift or `MUESLI_*` identifier remains outside the compatibility map and historical records.
- [ ] T008 Build child 004-fold-ai-elements, folding the package into the design system, deleting unused components and the test target, porting kept tests and retaining notices (`P/004-fold-ai-elements/`). Verify: `test ! -d app/ai-elements-swift` exits 0 and no app Swift or `Package.swift` mentions `AIElementsSwift` or `ai-elements-swift`.
- [ ] T009 Build child 005-move-input-method, moving the three files, updating the clang build step, helper wiring, docs, catalog and skill metadata (`P/005-move-input-method/`). Verify: `ls app/native/sources/cotypist-input-method/CotypistController.m` exits 0 and the build bundles the helper.
- [ ] T010 Build child 006-rename-local-code-skill, updating the skill name, 17 referencing files, changelog and advisor-route scenario (`P/006-rename-local-code-skill/`). Verify: `grep -q '^name: sk-code-skilled-transcriber$' local-skills/sk-code-skilled-transcriber/SKILL.md` exits 0.
- [ ] T011 Build child 007-identity-migration with the new on-disk identifiers, gated locked bootstrap, non-destructive copy, defaults and Keychain migration, rollback and `IdentityMigrationTests` (`P/007-identity-migration/`). Verify: `Suite "Identity migration" passed` is in both gate logs and every required migration case has an individual pass line.
- [ ] T012 Build child 008-docs-and-catalogs with the four catalog cross-links, updated docs, catalogs, playbook, notices, published compatibility map and final sweep (`P/008-docs-and-catalogs/`). Verify: all four checkers, `check_licenses.sh` and `check_set.py` pass and the final path and content scans are clean.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T013 Run the two full gate runs for the final child head, record build, gate, migration matrix, rollback, checker, licence and render evidence in the child scratch folders (`P/008-docs-and-catalogs/scratch/`). Verify: both gate logs end `gate exit=0 seconds=<n>` with equal test counts at or above baseline and no failure line.
- [ ] T014 Rerun `plan-116`, `build-116` and `land-116` contract checks against the lane tree and confirm the four old paths are gone, the path scan yields 0 tracked hits and `Suite "Identity migration" passed` is present (`../113-loop-finish-all-open-and/scripts/verify.sh`). Verify: a clean local invocation of each check prints `OK plan-116`, `OK build-116` and `OK land-116` when the external logs exist, otherwise record the exact missing external log in acceptance.
- [ ] T015 Port active stale done-checks and checkers in specs that name renamed files or suites, without changing their intent or history, and record the four scope notes and process evidence in acceptance (`P/008-docs-and-catalogs/acceptance-criteria.md`). Verify: `rg -n 'app/fork|scripts/fork\\.sh|local-skilled-transcriber|ai-elements-swift|cotypist-input-method' specs/system/010-app-fork-improvements/115-*` returns only reviewed historical references.
- [ ] T016 Run strict validation on the parent and every child, inspect the scoped diff and confirm no unrelated file changed, then close 116 (`P`). Verify: every `validate.sh --strict --no-recursive` run prints `RESULT: PASSED` and `git status --porcelain` is empty before close.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks marked `[x]` with evidence and no `[B]` blocked task remains
- [ ] Every child `scripts/done-check.sh` has no automated FAIL and only operator manual rows stay open
- [ ] Two full gate runs pass with zero failures, equal counts and `Suite "Identity migration" passed`
- [ ] The four catalog cross-links resolve, the four checkers and `check_licenses.sh` pass, and `check_set.py` passes
- [ ] Strict validation prints `RESULT: PASSED` for the parent and all eight children
- [ ] `land-116` path scan and old-path absence hold at the final head
<!-- /ANCHOR:completion -->

---

<!-- ANCHOR:cross-refs -->
## Cross-References

- **Specification**: `spec.md`
- **Plan**: `plan.md`
- **Identifier inventory**: `identifier-inventory.json`
- **Compatibility map**: `compatibility-map.tsv`
- **Child folders**: `001-relocate-fork-layer/` to `008-docs-and-catalogs/`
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

- [ ] CHK-101 [P0] The eight child folders exist with spec, plan, tasks, acceptance criteria, checklist, description, graph metadata and done-check
- [ ] CHK-102 [P0] The verified inventory totals and compatibility map match the freeze head and pass strict validation
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [ ] CHK-110 [P0] Every rename is deterministic and collision-checked after Unicode NFC normalization and case folding
- [ ] CHK-111 [P0] No code comment names a packet, task, requirement or acceptance id and no new prose uses an em dash or semicolon
- [ ] CHK-112 [P0] Design-system components, tokens and manifest entries follow the 115 conventions and the four checkers stay at or below baseline
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [ ] CHK-120 [P0] `IdentityMigrationTests` with `@Suite("Identity migration")` is in `TEST_FILTERS` and passes in both gates
- [ ] CHK-121 [P0] All 119 checker tests pass from `scripts/checks` and the four checkers pass over the new tree
- [ ] CHK-122 [P0] The kept AI Elements markdown, icon, reasoning and response tests are ported to `TranscriberTests` and pass
- [ ] CHK-123 [P0] Two full gate runs print zero failures and equal counts at or above the recorded baseline
- [ ] CHK-124 [P1] The build, previews, packaged CLI, helper bundle, signing team, LocalVQE, disabled update feed and install recovery pass in isolation
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [ ] CHK-130 [P0] Every migration copies non-destructively, stops on ambiguity and never weakens Keychain ACLs or exports plaintext
- [ ] CHK-131 [P0] Remote contracts and signed payloads stay exact under the compatibility map and cloud stays disabled
- [ ] CHK-132 [P0] No secret, real email address, real colleague name or private meeting content appears in a tracked file or log
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Root and app catalogs carry the four reciprocal links and front matter
- [ ] CHK-141 [P0] 358 docs, 280 catalog entries and 280 playbook scenarios use new names, paths and anchors
- [ ] CHK-142 [P0] Notices, `check_licenses.sh`, `DESIGN.md`, README indexes and the compatibility map document are updated
- [ ] CHK-143 [P0] Strict validation prints `RESULT: PASSED` for the parent and every child
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [ ] CHK-150 [P1] Checkers live at `scripts/checks/`, data at `app/maintenance/`, checkers data and wrapper are separate from the app source
- [ ] CHK-151 [P1] Only the 116 packet folder, the parent registration lines and the app paths named in child plans change
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

- Planned only. No task is ticked. Every child task, acceptance row and checklist row starts open until the build lane records observed command output and exit status.
<!-- /ANCHOR:summary -->
