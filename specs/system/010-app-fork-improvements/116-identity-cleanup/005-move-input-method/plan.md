---
title: "Implementation Plan: Phase 005: move input method into native sources"
description: "Move main.m, CotypistController.m and README.md from app/cotypist-input-method to app/native/sources/cotypist-input-method, update the clang build step, helper path and bundle wiring, convention checker exclusion, app README and architecture, the two typing suggestion catalog entries, local skill graph metadata and history reference, and prove the bundled helper builds."
trigger_phrases:
  - "move input method into native sources plan"
  - "identity cleanup move input method into native sources plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 005: move input method into native sources

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Objective-C, C, Swift 6, Bash, Python checker and Markdown |
| **Paths** | app/native/sources/cotypist-input-method, app/scripts/build_native_app.sh, helper plist and bundle |
| **Branch** | `identity-005`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315` |

### Overview

Move main.m, CotypistController.m and README.md to app/native/sources/cotypist-input-method, update the clang build step, helper path and bundle wiring, convention checker roots and exclusions, app docs, two catalog entries, local skill metadata and history, and prove the bundled helper builds.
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

- [ ] Every requirement R-001 to R-006 is met and proven by its verification command with observed exit status and output.
- [ ] Both full gate runs print zero failures and equal counts at or above the recorded baseline.
- [ ] `scripts/done-check.sh` prints no automated FAIL and only operator manual rows stay open.
- [ ] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

Input method sources live inside the native sources tree, compiled by clang into the embedded helper, checked by the convention checker and referenced through one path.

### Key Components

- app/native/sources/cotypist-input-method/main.m and CotypistController.m compile into the helper bundle.
- app/scripts/build_native_app.sh compiles from the new path and writes helper Info.plist, connection name and en strings.
- cotypist-service.swift, cotypist-setup.swift and test_packaged_cli.sh point at the moved helper path with the intermediate helper names that exist before child 007. Child 007 aligns the final helper identity names in its helper alignment task.
- Catalog entries and local skill metadata point at the new source path.

### Data Flow

Build script calls xcrun clang with the two source files under app/native/sources/cotypist-input-method, writes the helper executable and Info.plist into Contents/Library/Input Methods, signs and verifies the app bundle. The app service finds the helper and socket in the new support folder.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Move main.m, CotypistController.m and README.md to app/native/sources/cotypist-input-method with git mv.
2. Update helper path and executable constants in cotypist-service.swift, cotypist-setup.swift, cotypist-socket-server.swift and test_packaged_cli.sh for the moved folder and intermediate helper names. Final helper identity alignment belongs to child 007.
3. Build app, verify helper Info.plist, connection name, signature and packaged CLI check.
4. Run two full gate runs and strict validation.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Build | clang compile, Info.plist keys, signature and deep verify of helper | scripts/app.sh build and codesign --verify --deep --strict |
| Packaged CLI | test_packaged_cli.sh expects moved helper path | script exits 0 |
| Checker | convention_check.py over moved C and ObjC files and 119 tests | violations=0 and 119 tests pass |
| Docs | Catalog anchors and playbook scenarios | check_catalog_anchors and check_playbook_scenarios |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Child 004 | design system folded and package removed | Green before 005 |
| Child 007 | final helper name and identity strings | This child wires intermediate names. Child 007 has the explicit final helper alignment task |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Revert the 005 commit on branch identity restoring app/cotypist-input-method and build script paths. Rebuild and gate at 004 head. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
