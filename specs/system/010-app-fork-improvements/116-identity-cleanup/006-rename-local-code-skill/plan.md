---
title: "Implementation Plan: Phase 006: rename local code skill"
description: "Rename local-skills/local-skilled-transcriber to local-skills/sk-code-skilled-transcriber, set name sk-code-skilled-transcriber in SKILL.md and graph-metadata.json, update the 17 referencing files, add the changelog entry and re-run the skill's own advisor-route playbook scenario."
trigger_phrases:
  - "rename local code skill plan"
  - "identity cleanup rename local code skill plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 006: rename local code skill

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Markdown, JSON skill metadata and Python route tools |
| **Paths** | local-skills/sk-code-skilled-transcriber, app and reference pointers |
| **Branch** | `identity-006`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315` |

### Overview

Rename local-skills/local-skilled-transcriber to local-skills/sk-code-skilled-transcriber, set name sk-code-skilled-transcriber in SKILL.md and graph-metadata.json, update 17 referencing files and internal path references, add the changelog entry and re-run the advisor-route playbook scenario.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Inventory and compatibility rows for this child are recorded in `scratch/` and rechecked at head.
- [ ] Required tools and fixtures are present and the four checker baselines are recorded before editing.

### Definition of Done

- [ ] Every requirement R-001 to R-005 is met and proven by its verification command with observed exit status and output.
- [ ] Both full gate runs print zero failures and equal counts at or above the recorded baseline.
- [ ] `scripts/done-check.sh` prints no automated FAIL and only operator manual rows stay open.
- [ ] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

One local skill folder with new name and id, graph markers on the final app tree, references updated and one dated changelog entry.

### Key Components

- SKILL.md carries the new name, version 0.1.1.0 and updated app references.
- graph-metadata.json carries skill_id sk-code-skilled-transcriber, new markers and trigger phrases.
- 17 referencing files point to the new folder and name.
- Root agent skill sk-skilled-transcriber replaces sk-muesli-meetings across root docs, catalogs and playbook, including root benchmark/README.md and benchmark/reports/README.md titles, front matter and prose.
- changelog/v0.1.1.0.md records rename and scratch/advisor-route-rerun.md records the scenario result.

### Data Flow

Folder moves with git mv, name and metadata change, pointers in app and references update, changelog entry is added and advisor-route scenario runs against the renamed folder.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. git mv local-skills/local-skilled-transcriber to local-skills/sk-code-skilled-transcriber preserving 34 files.
2. Update path and content markers in graph-metadata.json to app/native, scripts/checks, scripts/app.sh, transcriber-cli and renamed types.
3. Rename the root agent skill across root docs, catalogs, playbook, references and root benchmark/README.md and benchmark/reports/README.md, and list external parent-repo renames in scratch/parent-repo-renames.md.
4. Re-run MU-002 advisor-route scenario and record verdict and output path in scratch/advisor-route-rerun.md.
4. Run link check, JSON parse, strict validation and done-check.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Static | Old name scan with specs and changelog exclusions, link check and JSON parse | zero hits outside allowed exclusions |
| Playbook | MU-002 advisor-route scenario re-run and recorded | scratch/advisor-route-rerun.md records PASS |
| Skill metadata | Surface detection path and content markers | graph metadata parse and match test |
| Validation | Strict validate and done-check | RESULT: PASSED |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Child 005 | app paths, types, tools and helper names final | Green before 006 |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Revert the 006 commit on branch identity restoring the old folder name and pointers. No app data changes. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
