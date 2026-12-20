---
title: "Tasks: Phase 006: rename local code skill"
description: "Ordered tasks for rename local code skill: setup, implementation, verification, done-check and strict validation of packet 116 child 006."
trigger_phrases:
  - "rename local code skill tasks"
  - "identity cleanup rename local code skill tasks"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: tasks-core | v2.4 -->
# Tasks: Phase 006: rename local code skill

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

Let `PKT` be `specs/system/010-app-fork-improvements/116-identity-cleanup/006-rename-local-code-skill` and commands run from the repository root.
<!-- /ANCHOR:notation -->

---

<!-- ANCHOR:phase-1 -->
## Phase 1: Setup and mapping

- [ ] T001 git mv local-skills/local-skilled-transcriber to local-skills/sk-code-skilled-transcriber preserving 34 files. Verify: old folder gone and find new folder -type f | wc -l prints 34.
<!-- /ANCHOR:phase-1 -->

---

<!-- ANCHOR:phase-2 -->
## Phase 2: Implementation

- [ ] T002 Set name sk-code-skilled-transcriber and version 0.1.1.0 in SKILL.md and skill_id in graph-metadata.json. Verify: grep name line and python json skill_id check pass.
- [ ] T003 Update path and content markers in graph-metadata.json to app/native, scripts/checks, scripts/app.sh, transcriber-cli and renamed types. Verify: no old marker remains except reviewed compatibility and JSON parses.
- [ ] T004 Update 17 referencing files and internal skill references to new paths, names and commands. Verify: git grep exclusion scan returns 0 hits.
- [ ] T010 Rename the root agent skill sk-muesli-meetings to sk-skilled-transcriber in SKILL.md, ROUTER.md, root catalog, playbook, README, references, root benchmark/README.md and benchmark/reports/README.md, and list the parent repo AGENTS.md line and runtime skill links in scratch/parent-repo-renames.md. Verify: git grep -n sk-muesli-meetings outside changelog history and specs returns 0 hits, rg sk-skilled-transcriber benchmark/README.md prints the new title and the scratch list exists.
- [ ] T005 Add changelog/v0.1.1.0.md, update changelog README and add dated history line. Verify: new file exists with valid front matter and history line found.
<!-- /ANCHOR:phase-2 -->

---

<!-- ANCHOR:phase-3 -->
## Phase 3: Verification and close

- [ ] T006 Re-run MU-002 advisor-route scenario and record verdict and output path in scratch/advisor-route-rerun.md. Verify: file records MU-002 and PASS and links evidence.
- [ ] T007 Run link check, JSON parse, strict validation and done-check. Verify: validate prints RESULT: PASSED and done-check has no automated FAIL.
- [ ] T008 Run strict validation on this folder and record the output. Verify: `bash .skilled/skills/system-spec-kit/runtime/cli/spec/validate.sh PKT --strict --no-recursive` prints `RESULT: PASSED`.
- [ ] T009 Run `PKT/scripts/done-check.sh` and capture every leg status in `PKT/scratch/done-check.log`. Verify: no automated FAIL and only operator manual rows remain.
<!-- /ANCHOR:phase-3 -->

---

<!-- ANCHOR:completion -->
## Completion Criteria

- [ ] All tasks are marked `[x]` with evidence and no `[B]` blocked task remains
- [ ] Every requirement verification command ran and its observed output is recorded
- [ ] Both gate runs passed with zero failures and equal counts at or above baseline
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

- [ ] CHK-101 [P0] Previous child closed cleanly and the four checker baselines are recorded
- [ ] CHK-102 [P0] Inventory rows and compatibility map rows for this child match the tree at head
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
- [ ] CHK-132 [P0] Remote contracts, licence text and historical evidence stay exact under the compatibility map
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [ ] CHK-140 [P0] Active docs, catalog entries, playbook scenarios and anchors touched by this child are updated
- [ ] CHK-141 [P0] Spec, plan, tasks, acceptance, checklist, description, graph metadata and done-check are present and aligned
- [ ] CHK-142 [P0] Strict validation prints `RESULT: PASSED`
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
