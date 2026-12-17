---
title: "Checklist: component-library-reference"
description: "The working checklist for the design-system contract scaffold: what must be true before it is called done, and how each line is proven."
trigger_phrases:
  - "component manifest checklist"
  - "phase 107 checklist"
importance_tier: "normal"
contextType: "general"
---

# Checklist: component-library-reference

One line per thing that had to be true. A line is ticked only when the command or check beside it ran and its output was read. The code lands locally on branch `q107s` with the Spec trailer, never pushed and never installed.

## Contract

- [x] CHK-001 The manifest lists every current shared component with tier, Swift type, axes with values and anchors. Met: done-check leg 2, the unlisted report prints 0 findings.
- [x] CHK-002 Every type, part, model and axis in the manifest exists in Swift and every axis lists exactly its enum's cases. Met: the parity report holds only missing doc entries, the two tier 2 entries without a model and the table with no Root.
- [x] CHK-003 The token file is the export of the Swift theme in the Figma variables layout. Met: done-check leg 3, `committedFileMatchesTheme`.
- [x] CHK-004 The golden test fails on drift. Met: the canary run with one hex digit changed failed with the regenerate command.
- [x] CHK-005 The guard tests run in report mode. Met: `enforced = false`, both report lines print and the suite passes.
- [x] CHK-006 No component behaviour or look changed. Met: done-check leg 1, no app source diff.
- [x] CHK-007 Template with five headings and one written entry. Met: done-check leg 5.

## Build and docs

- [x] CHK-008 README and HTML describe the contract with Untitled UI named. Met: done-check leg 5 and the headless capture of the HTML entry.
- [x] CHK-009 Catalog, changelog and ARCHITECTURE aligned, checkers at baseline. Met: done-check legs 6 and 7.
- [x] CHK-010 Build prints its `ok` line and both gate runs pass at or above 2928 tests. Met: done-check legs 8 and 9.
- [x] CHK-011 No screenshot changed and `check_set.py` passes. Met: done-check leg 10, `scratch/check-set.log`.
- [ ] CHK-012 Operator rows, deferred to the operator in `scratch/manual.md`.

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

- [x] CHK-101 [P0] Requirements documented in `spec.md`
- [x] CHK-102 [P0] Approach defined in `plan.md`, the tiered hybrid and the scaffold adopted in `decision.md`
- [x] CHK-103 [P1] q094a gate results read and the checker baseline captured at `9cbcaefb`
<!-- /ANCHOR:pre-impl -->

---

<!-- ANCHOR:code-quality -->
## Code Quality

- [x] CHK-110 [P0] Convention checker reports 0 violations, and its comment-history advice stays at the base's 109
- [x] CHK-111 [P1] No app source changed, so no raw colour or size was added
- [x] CHK-112 [P1] Code comments keep the durable why and name no packet or task id
- [x] CHK-113 [P0] No SwiftUI `Menu`, menu `Picker`, `NSMenu`, `NSPopUpButton` or `contextMenu` added
<!-- /ANCHOR:code-quality -->

---

<!-- ANCHOR:testing -->
## Testing Checklist

- [x] CHK-120 [P0] `DesignTokenExportTests` and `DesignSystemManifestTests` in `TEST_FILTERS`
- [x] CHK-121 [P0] Both gate runs pass at or above 2928 tests
- [ ] CHK-122 [P1] Operator rows, deferred to the operator
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:security -->
## Security

- [x] CHK-130 [P0] No secrets, no real names, meeting titles or email addresses in tracked files. The HTML specimen uses generic badge words
- [x] CHK-131 [P0] No third-party reference image and no downloaded library tracked
<!-- /ANCHOR:security -->

---

<!-- ANCHOR:docs -->
## Documentation

- [x] CHK-140 [P1] Design-system README and HTML, catalog, changelog and ARCHITECTURE.md updated
- [x] CHK-141 [P1] The playbook is unchanged because nothing in the installed app changed, and the playbook checker stays at baseline
<!-- /ANCHOR:docs -->

---

<!-- ANCHOR:file-org -->
## File Organization

- [x] CHK-150 [P1] Logs kept in `scratch/`, which git ignores
<!-- /ANCHOR:file-org -->

---

<!-- ANCHOR:summary -->
## Verification Summary

| Category | Total | Verified |
|----------|-------|----------|
| P0 Items | 8 | 8/8 |
| P1 Items | 7 | 6/7 |

**Verification Date**: 2026-12-17
<!-- /ANCHOR:summary -->
