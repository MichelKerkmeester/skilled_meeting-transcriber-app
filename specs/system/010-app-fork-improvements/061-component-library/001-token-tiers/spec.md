---
title: "Feature Specification: Phase 1: Token tiers"
description: "MuesliTheme mixes 24 raw hex primitives with the semantic roles and has no component tier, so components hard-code their own sizes. This phase splits the tiers, adds the missing roles, makes the convention readers recursive and captures the ratchet baseline, with no rendered change."
trigger_phrases:
  - "muesli token tiers"
  - "primitive semantic component tokens"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 1: Token tiers

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P0 |
| **Status** | Complete |
| **Created** | 2026-12-13 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 1 of 6 |
| **Predecessor** | None |
| **Successor** | 002-atoms |
| **Handoff Criteria** | All P0 requirements pass and the screenshot render diff is empty or operator-approved |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 1** of the Muesli component library and design system setup specification. The audit, background research and full proposal are in `../research.md`.

**Scope Boundary**: Tokens, folder layout and the baseline only. No component API changes and no screen migration.

**Dependencies**:
- Operator decision on folder layout (parent spec open question 1)
- Operator decision on off-scale values (open question 4)

**Deliverables**:
- `MuesliPalette` primitive enum aliased by `MuesliTheme`
- Missing semantic roles: `paneTitle`, `controlHeight`, `compactControlHeight`, `hairline`, icon sizes
- Recursive source readers in both convention suites
- `design-system-baseline.tsv` with per-file counts for each raw-value rule

**Acceptance criteria**:
1. `MuesliPalette` owns the 24 hex primitives and only the semantic tier reads them.
2. `MuesliTheme` exposes the missing pane-title, control-height, compact-control-height, hairline and icon roles.
3. Both convention readers recurse into the new `design-system/` folder, proven by a deliberate offender in a subfolder.
4. `design-system-baseline.tsv` records the starting count per rule and file, and its totals match `../research.md` section 2.4.
5. The screenshot reference render of every screen and gallery shows no changed picture.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`muesli-theme.swift` declares its 24 raw hex primitives inline beside the semantic roles, and there is no component-token tier, so components such as `MuesliKeyCap`, `MuesliBadge` and the scope chip hard-code radii, padding and sizes that no test can tell apart from a one-off. Screens repeat roles the ramp lacks (a 15 pt title at 9 main-window sites, four of them pane headers), and the 28 pt control height is a literal inside both `muesliField` and `MuesliTextButton`. The convention suites list only the top folder of the app target, so any later move into a subfolder would hide files from every rule.

### Purpose
Three explicit token tiers over `MuesliTheme`, recursive convention readers and a recorded ratchet baseline, with an empty screenshot diff.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run from `muesli-app/native/muesli-native/sources/muesli-native-app` at HEAD `dd126b6` on 2026-12-13, unless the command names a repo-relative path.
```text
$ grep -cE "static let [A-Za-z]+Hex = 0x" muesli-theme.swift
24
$ grep -n "contentsOfDirectory" ../../tests/muesli-tests/ui-polish-convention-tests.swift
67:        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Move the `*Hex` constants into a `MuesliPalette` enum and alias them from `MuesliTheme`, keeping every public name working.
- Add the semantic roles the audit found missing, each with a doc comment naming its use.
- Make `UIPolishConventionTests.sources()` and `MuesliModeStyleTests` read the app target recursively.
- Create the `design-system/` folder (or the chosen layout) and move the token files into it.
- Capture `design-system-baseline.tsv` from the audit rules.

### Out of Scope
- Component API changes - they belong to phases 002 to 004
- Snapping off-scale values - each snap changes pixels and is reviewed per screen in later phases

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `muesli-app/native/muesli-native/sources/muesli-native-app/muesli-theme.swift` | Modify | Alias primitives, add missing roles |
| `muesli-app/native/muesli-native/sources/muesli-native-app/design-system/tokens/muesli-palette.swift` | Create | Primitive palette |
| `muesli-app/native/muesli-native/tests/muesli-tests/ui-polish-convention-tests.swift` | Modify | Recursive source reader |
| `muesli-app/native/muesli-native/tests/muesli-tests/muesli-mode-style-tests.swift` | Modify | Read palette values through the new enum |
| `muesli-app/native/muesli-native/tests/muesli-tests/design-system-baseline.tsv` | Create | Ratchet baseline |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Primitives live in one enum and only the semantic tier reads them | `rg -n 'Hex = 0x' muesli-app/native/muesli-native/sources/muesli-native-app` lists only the palette file |
| REQ-002 | No rendered change | Screenshot reference render of all screens and components shows zero changed pictures against the pre-phase set |
| REQ-003 | Convention suites see subfolders | A deliberate offender placed in a subfolder makes `swift test --filter UIPolishConventionTests` fail, then is removed |
| REQ-004 | Baseline recorded | `design-system-baseline.tsv` exists with one row per rule and file, and its totals match the counts in research.md section 2.4 |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-005 | Missing roles named | `paneTitle`, `controlHeight`, `compactControlHeight`, `hairline` and icon sizes exist in `MuesliTheme` with doc comments |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: `swift test` passes with the same test count plus the new reader checks.
- **SC-002**: The screenshot render diff lists zero changed pictures.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Screenshot render suite (`MUESLI_SCREENSHOT_RENDER=1`) | No pixel proof without it | Render before and after from the same fixture home |
| Risk | Moving files breaks `#filePath`-relative paths in tests | Med | Run the full suite after each move; make the readers recursive before any move |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Snap or add a token for the 15 pt title role? Answered by the operator's "add few roles, snap rest": `paneTitle()` names the 15 point value now, and snapping stays a per-screen render change in a later phase.
<!-- /ANCHOR:questions -->

---
