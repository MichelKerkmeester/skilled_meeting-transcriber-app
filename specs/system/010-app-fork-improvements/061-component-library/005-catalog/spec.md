---
title: "Feature Specification: Phase 5: Catalog"
description: "The render suite draws 27 component galleries, but only resting and disabled looks, because hover, press and focus are private state. This phase turns it into a full render sheet of every component, variant, size and state, with a completeness test."
trigger_phrases:
  - "Skilled Transcriber component render sheet"
  - "Skilled Transcriber components catalog screen"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 5: Catalog

<!-- SPECKIT_LEVEL: 1 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 1 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the c061 lane, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-13 |
| **Branch** | `main` |
| **Parent Spec** | ../spec.md |
| **Phase** | 5 of 6 |
| **Predecessor** | 004-organisms |
| **Successor** | 006-enforcement-and-migration |
| **Handoff Criteria** | All P0 requirements pass and the screenshot render diff is empty or operator-approved |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 5** of the Skilled Transcriber component library and design system setup specification. The audit, background research and full proposal are in `../research.md`.

**Scope Boundary**: Catalog and completeness only. Enforcement rules beyond completeness are phase 006.

**Dependencies**:
- 002 to 004 complete, so every component exists in its final form
- Operator decision on the debug Components screen (open question 2)

**Deliverables**:
- `TranscriberForcedInteractionState` environment value read by component chrome
- A gallery per component: variant by size by state
- Contact sheet grouped by tier
- Catalog completeness test
- Optional debug-only Components screen

**Acceptance criteria**:
1. Every component gallery shows every variant, size and state, including forced hover, pressed and focused.
2. `TranscriberForcedInteractionState` is read only by design-system chrome and the debug screen.
3. The contact sheet is regenerated from the manifest, grouped by tier, and its link check passes.
4. The catalog completeness test fails when one gallery shot or one doc page is removed.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
The screenshot reference suite draws 27 component galleries, and the contact sheet shows them, but hover, press and keyboard focus are state each control keeps to itself, so no picture shows them, and nothing fails when a new component ships without a gallery or a doc page.

### Purpose
A render sheet that shows every component in every variant, size and state, grouped by tier on the contact sheet, and a test that fails when a component lacks a gallery or a doc page.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run from `transcriber-app/native/sources/native-app` at HEAD `dd126b6` on 2026-12-13, unless the command names a repo-relative path.
```text
$ ls transcriber-app/assets/screenshots/components/dark | wc -l
      27
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Add a forced-interaction environment value that chrome reads in place of private hover and press state when set.
- Rebuild each component gallery as a variant by size by state grid.
- Group the components index and contact sheet by tier through the existing index builder.
- Add a test that fails when a component in the design-system folder has no gallery shot or no doc page.
- Build the debug Components screen from the gallery views if the operator chooses it.

### Out of Scope
- Shipping the Components screen in release builds - debug only by design
- Snapshot assertions in the normal gate - the render suite stays opt-in behind `TRANSCRIBER_SCREENSHOT_RENDER=1`

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `transcriber-app/native/tests/transcriber-tests/screenshot-reference-render-tests.swift` | Modify | Galleries with forced states |
| `transcriber-app/native/sources/native-app/design-system/tokens/forced-state.swift` | Create | Forced interaction environment value |
| `transcriber-app/assets/screenshots/components/index.md` | Modify | Grouped by tier |
| `transcriber-app/native/tests/transcriber-tests/design-system-catalog-tests.swift` | Create | Completeness test |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | Every state drawn | Each interactive component's gallery shows rest, hover, pressed, focused and disabled, plus selected where it applies |
| REQ-002 | Completeness enforced | Removing one gallery shot or one doc page makes the catalog test fail |
| REQ-003 | Contact sheet current | The contact sheet shows every component gallery, grouped by tier, and its link checker passes |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | Forced state is test-only | `rg -n TranscriberForcedInteractionState transcriber-app/native/sources/native-app` shows only design-system chrome and the debug screen |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Component picture count rises from 27 to one per component.
- **SC-002**: Catalog completeness test passes.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | Index builder kept in the screenshot-reference packet scratch | Contact sheet cannot regroup without it | Copy the builder into this phase's scratch and keep it there |
| Risk | Forced state leaks into a release build | Low | Default is nil; only the render suite and the debug screen set it, and a test checks the setters |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Build the debug Components screen now or after the sweep?
<!-- /ANCHOR:questions -->

---
