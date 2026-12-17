---
title: "Feature Specification: Phase 107: component-library-reference"
description: "Untitled UI and eight other open-source component libraries are read as references for a tiered design-system architecture, and the first build adds its design-to-code contract scaffold: a component manifest, a component entry template with one written entry, a W3C design tokens export of the Swift theme in the Figma variables layout with a golden test, and manifest guard tests in report mode. No component looks or behaves differently."
trigger_phrases:
  - "component library reference"
  - "untitled ui reference"
  - "component architecture"
  - "component manifest"
  - "design tokens export"
  - "design to code contract"
  - "phase 107 component library reference"
importance_tier: "normal"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 107: component-library-reference

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1, operator request of 2026-12-17 |
| **Status** | Research and decision delivered. Contract scaffold built on branch `q107s` in `~/muesli-recovery/land/q107s/src`, not pushed and not installed |
| **Created** | 2026-12-17 |
| **Branch** | `q107s`, started from the 094 Step A head `9cbcaefb` |
| **Parent Spec** | ../spec.md |
| **Phase** | 107 of 107 |
| **Predecessor** | 096-xcode-swiftui-previews, by packet numbering (097 to 106 are reserved for the Veil port plan) |
| **Successor** | None |
| **Design** | `decision.md` and its Operator decisions, `research/architecture-analysis.md` sections 4 and 5.1 step 3 |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 107** of the app fork improvements specification. It started as a reference packet beside the 087 to 095 design wave. The operator then adopted the tiered hybrid of `research/architecture-analysis.md` ("Adopt D + scaffold (Recommended)", 2026-12-17) and asked for its contract scaffold to land after 094 Step A and before 087.

**Scope Boundary**: the research files stay as written. The build adds the contract scaffold only: files under `app/design-system/`, two test files, two `TEST_FILTERS` lines and the docs that describe them. It changes no app source, so no component looks or behaves differently, and it creates no Figma file.

**Dependencies**:
- 094 Step A landed at `9cbcaefb`, which this branch starts from.
- The theme under `app/muesli-native/sources/muesli-native-app/design-system/tokens/` and the shared components named in the manifest.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The app's shared components had no list, no record of their variants and no token export, so a designer had nothing to import and a new shared view could appear without a spec. Operator, 2026-12-17 (verbatim): "Check online opensource component livraries like untitled ui, use those as base / reference for component design and component architecture". The components grew one packet at a time. Nothing lists which shared components exist, which enum cases are their variants or where each one is documented. Tokens live only in Swift, so a designer has nothing to import. An AI builder can add a new shared view without any spec, and nothing notices.

### Purpose
Give the design system a reference base and one adopted architecture (done in the research phase), and then a machine-readable contract that ties Swift, the README, the HTML catalogue and a future Figma library together, with guard tests that keep them in step.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
At 9cbcaefb, app/muesli-native/sources/muesli-native-app/:
  shared Muesli views and styles (not private) ...... 49 types
  of which named at least once in design-system/README.md .. 27
  component manifest ................................ none
  token export for design tools ..................... none
  test that fails on an unlisted shared view ........ none
Research phase: 9 repositories plus 25 Untitled UI doc files, 89M, all MIT or Apache 2.0.
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Research phase, delivered and kept as is: the downloads, `research/libraries.md`, `research/component-reference.md`, `research/architecture-analysis.md` and `decision.md`.
- `app/design-system/components.json`: every current shared Muesli component with its tier, Swift type, file, enum axes with their values, slots, parts, behaviour model and README and HTML anchors, plus the internal types the unlisted check skips with their reason.
- `app/design-system/component-entry-template.md`: the five headings and the rules for writing an entry, and a written **Badge** entry in `README.md`.
- `app/design-system/tokens/tokens.json`: the Swift theme in the W3C design tokens format, as three Figma variable collections.
- `DesignTokenExportTests`: the golden test, plus a coverage check that no palette value or theme role is left out.
- `DesignSystemManifestTests`: well-formedness, manifest parity and unlisted Muesli view, the last two in report mode.
- The design-system README and HTML catalogue, the theme catalog entry, the changelog and ARCHITECTURE.md.

### Out of Scope
- Any change to app source, any component's look or behaviour, and screenshots.
- A Figma file or Code Connect files. None exists yet.
- README entries for the other 30 components, which the parity report lists as the backlog.
- Switching the guard tests to failing, and the segmented control merge.

### Files Changed

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `app/design-system/components.json` | Create | The component manifest |
| `app/design-system/tokens/tokens.json` | Create | The token export |
| `app/design-system/component-entry-template.md` | Create | The five-heading entry template |
| `app/design-system/README.md` | Modify | Token export paragraph, Component manifest and entries section, the Badge entry |
| `app/design-system/muesli-design-system.html` | Modify | Component Manifest and Tokens entry with a Badge specimen |
| `app/muesli-native/tests/muesli-tests/design-token-export-tests.swift` | Create | Golden and coverage tests |
| `app/muesli-native/tests/muesli-tests/design-system-manifest-tests.swift` | Create | Manifest guard tests |
| `scripts/fork.sh` | Modify | The two suites in `TEST_FILTERS` |
| `app/feature-catalog/app-shell/theme.md`, `app/changelog/v0.1.1.0.md`, `app/ARCHITECTURE.md` | Modify | Describe the contract |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Untitled UI and six to eight other libraries are downloaded with commit and licence recorded | `research/libraries.md` lists each folder with its commit and the licence read from its LICENSE file |
| REQ-002 | No third-party code is committed | `git status --porcelain specs/system/context` prints nothing |
| REQ-003 | Every listed component family has a reference entry | `research/component-reference.md` has a numbered section for each of the 18 families |
| REQ-006 | A manifest lists every current shared component | `components.json` holds 31 components and 3 internals, and the unlisted check reports 0 findings |
| REQ-007 | Each manifest entry carries tier, Swift type, enum axes with values, README anchor and HTML anchor | Parity reports no missing type, part, model or axis mismatch, only missing doc entries |
| REQ-008 | Tokens are exported from the Swift theme in the Figma variables layout and a golden test fails on drift | `DesignTokenExportTests` passes on the committed file and failed on a one-digit canary |
| REQ-009 | The guard tests run in report mode | They print their findings and pass, and `enforced` is false |
| REQ-010 | No component behaviour or look changes | `git diff 9cbcaefb <code> -- app/muesli-native/sources` is empty |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | Each packet from 087 to 095 gets concrete changes with its build status | `decision.md` section 3 has one subsection per packet with a status |
| REQ-005 | The research phase changes no app source | Met then, and REQ-010 holds it for the build |
| REQ-011 | A README template with the five headings and one fully written example entry | `component-entry-template.md` and the README Badge entry |
| REQ-012 | Docs describe the contract and the checkers keep their baselines | Catalog, changelog, ARCHITECTURE and both design-system docs updated, checkers at baseline |
| REQ-013 | Build, two gates and the done-check pass | Build `ok`, both gates at or above 2928 tests with 0 failures, done-check fails only on operator rows |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: An AI builder or a designer reads `components.json` and finds every shared component, its variants and where it is documented.
- **SC-002**: A theme change that is not followed by `tokens.json` fails the gate with the regenerate command.
- **SC-003**: The parity report is the documentation backlog: each line names one missing entry.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Figma's importer rejects part of the file | Medium | The layout follows Figma's own export (one object per collection, colour objects with components and hex). A real import is an operator row |
| Risk | The token export misses a new role | Medium | The coverage test parses the palette and theme sources and fails on any role not exported |
| Risk | Report mode hides drift for too long | Low | The findings print in every gate log, and one constant switches them to failing |
| Dependency | Swift Testing reads files through `#filePath` | Low | The same pattern `MuesliModeStyleTests` already uses for the role map |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS AND DEFAULTS

- The defaults taken in this build are listed in `implementation-summary.md` Key Decisions, each "default, pending operator".
- The three research questions in `decision.md` section 5 are answered in its Operator decisions.
<!-- /ANCHOR:questions -->
