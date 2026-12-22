---
title: "Implementation Plan: Phase 004: fold ai-elements-swift into the design system"
description: "Replace every ai-elements-swift call site with our own design-system components and tokens, rebuild only the markdown renderer, icon set, shimmer, disclosure, activity row and response as design-system atoms, molecules and organisms with component folders, gallery renders and manifest entries, delete unused components and the package, port the kept tests and keep the Vercel Apache-2.0 and Phosphor MIT notices."
trigger_phrases:
  - "fold ai-elements-swift into the design system plan"
  - "fold ai-elements-swift plan"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 004: fold ai-elements-swift into the design system

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language** | Swift 6, SwiftUI, Python icon generator, Python checkers and Markdown |
| **Paths** | app/native design-system folders and tests, app/design-system components, licence folder |
| **Branch** | `identity-004`, builds sequentially in packet 116 |
| **Gate** | `scripts/app.sh` build, shared `scripts/gate-config.sh`, two full gate runs and child `scripts/done-check.sh` |
| **Freeze** | Pre-116 reference and inventory verified at head `fb96315` |

### Overview

Replace all 22 AIElementsSwift importers with our own design-system components, rebuild only the markdown renderer, icons, shimmer, disclosure, activity row and response as atoms, molecules and organisms on our tokens, delete unused components and the package, port 22 kept tests and retain the Vercel and Phosphor notices.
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

Design-system tiers own every shared component. Call sites use our components and tokens, package-specific theme and unused pieces disappear, and the icon generator moves with its artwork.

### Key Components

- Markdown organism rebuilt from AIMarkdownBlock and related types with tables, lists, quotes, code and task states.
- Response organism and molecule set rebuilt from AIResponse, AIReasoning and AISourcePassage.
- Icon atoms rebuilt from AIIconName, AIIconWeight, AIIconBadge, AIIcon, AIIconImage and shapes with generator and Phosphor assets.
- Disclosure and activity row molecules rebuilt from AIDisclosure and AIActivityRow, shimmer atom rebuilt from AIShimmer.

### Data Flow

The 22 importing files switch to design-system components, theme tokens replace AIElementsTheme, kept types become design-system Swift files under app/native/sources/native-app/design-system with component docs and gallery renders, then package folder and dependency are removed.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Follow the ordered tasks in `tasks.md`, which owns every Setup, Implementation and Verification checkbox and task state.

1. Build scratch/ai-callsite-map.tsv covering 22 importing files and 44 declared AI symbols.
2. Rebuild icons and shimmer as atoms and disclosure and activity row as molecules with Reduce Motion support.
3. Delete app/ai-elements-swift, remove Package.swift dependency, product and test target, update Package.resolved and scripts/app.sh.
4. Run build, previews, both gates and strict validation.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | Ported markdown 13, icon geometry 5 and reasoning duration 4 tests in TranscriberTests | Swift Testing and XCTest in both gates |
| Design system | Manifest, catalog, token export and convention suites plus A1 folder symlink checks | DesignSystemManifestTests, DesignSystemCatalogTests, DesignTokenExportTests, DesignSystemConventionTests |
| Visual | Dedicated gallery render per rebuilt component | check_set.py components and screens |
| Licence | Vercel Apache-2.0 and Phosphor MIT notices | check_licenses.sh prints missing=0 notices=complete |
| Manual | Installed app checks and operator rows | Operator only, recorded in scratch, never ticked by a worker |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Child 003 | renamed modules and types in place | Green before 004 |
| 115 design wave | landed design-system components, DESIGN.md and token names | Consume landed names |
| 113 loop contract | plan-116, build-116 and land-116 checks | Present | This child must keep parent plan, tasks, old-path absence, path scan and Identity migration gate conditions satisfied |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: a build, test or check fails outside this child's repair, an invariant is violated or the operator rejects the step.
- **Procedure**: Revert the 004 commits on branch identity restoring app/ai-elements-swift, Package.swift dependency and the ported tests. The package stays in git history and notices remain. Keep the pre-116 reference and scratch evidence. Never push or install from the lane.
<!-- /ANCHOR:rollback -->
