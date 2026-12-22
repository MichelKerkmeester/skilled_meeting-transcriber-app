---
title: "Implementation Plan: Phase 002: rename paths and files"
description: "Rename the package tree, modules folders, Xcode spec, 118 file basenames, design-system and app assets, the design-system HTML, the SPM cache script and entitlements off oldname and fork with one deterministic collision-checked map, intermediate git moves and parity proof, and update every path reference."
trigger_phrases:
  - "rename paths and files plan"
  - "identity cleanup rename paths and files plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 002: rename paths and files

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Git moves, Python rename generator, Swift package and XcodeGen path edits |
| **Paths** | app/native, app/native/sources native-app, native-app-shell, transcriber-core, transcriber-cli, transcriber-llm, app/native/tests/transcriber-tests, app/xcode, assets and scripts |
| **Branch** | `identity-002`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315` |

### Overview

Apply a deterministic collision-checked rename to 9 directory names and 118 file basenames including 96 Swift files, assets, entitlements, design-system HTML and SPM cache script, use intermediate git moves and update every path reference.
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

- [ ] Every requirement R-001 to R-007 is met and proven by its verification command with observed exit status and output.
- [ ] Both full gate runs print zero failures and equal counts at or above the recorded baseline.
- [ ] `scripts/done-check.sh` prints no automated FAIL and only operator manual rows stay open.
- [ ] `validate.sh --strict --no-recursive` prints `RESULT: PASSED`.
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern

One deterministic path map over the frozen tree with collision checks after Unicode NFC and case folding, parity proof, pure move commits and a reference update commit.

### Key Components

- Rename generator writes scratch/path-rename-map.tsv and parity proof.
- Package.swift and project.yml paths point at app/native and app/xcode.
- Asset and entitlement names map explicitly to app.icns, app_icon.png, LocalOnly.entitlements and App.entitlements.
- Reference updater rewrites manifests, scripts, checkers, docs, catalog and playbook paths without touching history text.

### Data Flow

Generator maps old to new paths, checks collisions, drives git mv moves, then a mechanical reference pass updates manifests, imports paths, checkers and docs before build and gate verification.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Generate scratch/path-rename-map.tsv for 9 directory names and 118 file basenames with explicit exceptions.
2. Move app/oldname-native to app/native and source and test directories to new module folder names.
3. Update all path references in code, scripts, workflows, docs, feature catalog and playbook entries mechanically.
4. Run land-116 path expression, NUL-safe symlink scan and strict validation.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Static | Path scan, collision check, relocation parity and symlink scan | git ls-files and Python scans |
| Checker | 119 checker tests and 4 checker commands | python3 -I and checker CLIs |
| Build | Swift build, preview build and optional xcodegen | scripts/app.sh build and previews |
| Gate | Two full gate runs at equal counts | gate logs |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Child 001 | moves checkers and wrapper to scripts | Green before 002 |
| Child 003 | renames symbols on top of new paths | Next child |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Revert the 002 move and reference commits on branch identity and rebuild at 001 head. No app logic changed. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
