---
title: "Implementation Plan: Phase 001: relocate fork layer"
description: "Retire app/fork by moving its four checkers and 119 tests to scripts/checks, its three data files to app/maintenance, and scripts/fork.sh to scripts/app.sh, update every caller and cache path, and share one package and test-filter definition with non-empty filter and missing-suite guards."
trigger_phrases:
  - "relocate fork layer plan"
  - "identity cleanup relocate fork layer plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 001: relocate fork layer

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Bash and Python 3 stdlib checkers, Markdown and YAML workflows |
| **Paths** | scripts/checks/, app/maintenance/, scripts/app.sh, scripts/gate-config.sh |
| **Branch** | `identity-001`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315` |

### Overview

Move app/fork/conversion to scripts/checks, move features.tsv, settings.json and markers.json to app/maintenance, rename scripts/fork.sh to scripts/app.sh, update 65 callers and both external runners, and share one package and filter definition with empty-filter and missing-suite guards.
**Ordering:** This child builds before child 006. At this child's head the agent skill lives at the repository root and the code skill at `local-skills/local-skilled-transcriber/`, so the root skill and local-skill paths in this plan are their pre-006 locations. Child 006 moves both skills to `sk-skilled-transcriber/` and `sk-code-skilled-transcriber/` at the repository root and updates the same references.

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

One build wrapper and one checker folder outside the app tree with maintenance data in app/maintenance and one shared package and filter definition read by app.sh and external runners.

### Key Components

- scripts/app.sh owns status, build, previews and install and reads app/maintenance records.
- scripts/gate-config.sh owns package path and TEST_FILTERS and rejects empty filters and missing suites.
- scripts/checks holds 4 checkers, 4 test files, exclusions.txt and README with 119 tests.
- app/maintenance holds features.tsv 50 rows, markers.json 32 markers and settings.json 2 keys with exact moved bytes. Child 008 later rewrites the five old-name marker strings with their matching source literals in lockstep.

### Data Flow

Callers and external runners read the shared definition, run checker suites from scripts/checks, and build through scripts/app.sh using app/maintenance data.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Record freeze head, checker baselines and suite count in scratch/freeze-head.md.
2. Move features.tsv, settings.json and markers.json to app/maintenance and prove exact bytes and counts.
3. Update 65 callers, workflows, checkers fixtures, scripts check_licenses.sh and docs path references.
4. Run strict validation and close the child done-check.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | 119 Python tests for the four moved checkers | python3 -I -m unittest discover -s scripts/checks -p "test_*.py" |
| Checker | Four checker runs over the tree | catalog, playbook, convention and README commands at or below baseline |
| Build | Build, previews and two full gate runs | scripts/app.sh and shared gate definition in isolated caches |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| 113 verify contract | uses scripts/checks and app/maintenance paths | Green |
| Children 002 to 008 | rely on moved checker and wrapper paths | Sequential order |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Revert the 001 commits on branch identity and restore scripts/fork.sh, app/fork and runner lines from the revert. No user data changes. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
