---
title: "Implementation Plan: Phase 003: rename code identifiers"
description: "Rename 351 distinct Oldname Swift identifiers across 114 files, 299 declared types, 11 module and product names, 17 test filter suites, 23 lowercase oldname_ identifiers and 227 OLDNAME_* environment names with reviewed collision-checked maps, and update every code, test, script, manifest and catalog anchor reference."
trigger_phrases:
  - "rename code identifiers plan"
  - "identity cleanup rename code identifiers plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 003: rename code identifiers

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, shell, Python checkers and Markdown anchors |
| **Paths** | app/native, scripts/gate-config.sh, scripts/app.sh, app/scripts, catalogs and docs |
| **Branch** | `identity-003`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315` |

### Overview

Rename 351 distinct Oldname identifiers, 299 declared types, 11 module and product names, 17 test filter suites, 23 lowercase oldname_ identifiers and 227 OLDNAME_* environment names with reviewed collision maps and update imports, scripts, tests, docs and catalog anchors.
**Ordering:** This child builds before child 006. At this child's head the agent skill lives at the repository root and the code skill at `local-skills/local-skilled-transcriber/`, so the root skill and local-skill paths in this plan are their pre-006 locations. Child 006 moves both skills to `sk-cli--skilled-transcriber/` and `sk-code--skilled-transcriber/` at the repository root and updates the same references.

<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready

- [ ] The previous child closed on strict validation, done-check and two gate runs and the tree is clean.
- [ ] Inventory and compatibility rows for this child are recorded in `scratch/` and rechecked at head.
- [ ] Required tools and fixtures are present and the four checker baselines are recorded before editing.

### Definition of Done

- [ ] Every requirement R-001 to R-008 is met and proven by its verification command with observed exit status and output.
- [ ] Both full gate runs print zero failures and equal counts at or above the recorded baseline.
- [ ] `scripts/done-check.sh` prints no automated FAIL and only operator manual rows stay open.
- [ ] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Reviewed symbol and environment maps generated from rg, collision checked at visibility, applied as one mechanical change with anchor updates.

### Key Components

- Symbol map covers 351 Oldname identifiers and 23 oldname_ identifiers with old, new, kind, count and collision result.
- Module map covers 11 package, product, target, project and test names and all import updates.
- Environment map covers 227 OLDNAME_ names to TRANSCRIBER_ names across Swift, shell and Python.
- Suite list updates 17 test filters and renamed suite declarations with no test dropped.

### Data Flow

Map generator reads the frozen tree and writes scratch maps. Rename pass rewrites declarations and references across 114 declaring and 681 importing files, then an anchor pass updates catalogs and docs before build and gates.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Generate scratch/symbol-rename-map.tsv from the rg inventory and record collision results.
2. Rename 299 declared types and member references across sources and tests with the reviewed map.
3. Preserve 11 stored literals and com.oldname string values unchanged for child 007.
4. Run strict validation and close child done-check.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Renamed Swift suites and test function counts | Both gates with individual suite pass lines |
| Static | Collision check and leftover identifier and env scans | rg and Python maps |
| Build | Package build, previews and CLI help | swift build and app.sh build |
| Docs | Catalog anchors, playbook, convention and README checks | Four checker commands |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Child 002 | new paths and module folders exist | Green before 003 |
| Children 004 and 005 | consume new module and type names | Next children |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Revert the 003 commits on branch identity. No stored strings changed, so no data migration is undone. Rebuild and gate at 002 head. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
