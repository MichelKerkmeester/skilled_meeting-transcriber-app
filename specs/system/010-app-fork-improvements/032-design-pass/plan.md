---
title: "Implementation Plan: Phase 32: design-pass"
description: "Apply the gated design-pass commits and the switch patch from the design clone onto the main tree, add the design-pass lines to the fork delta list, correct the stale docs and prove it with the main-cache gate, the build and a reversible patch."
trigger_phrases:
  - "design pass plan"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: plan-core | v2.4 -->
# Implementation Plan: Phase 32: design-pass

<!-- SPECKIT_LEVEL: 2 -->

---

<!-- ANCHOR:summary -->
## 1. SUMMARY

### Technical Context

| Aspect | Value |
|--------|-------|
| **Language/Stack** | Swift 6, SwiftUI, macOS app |
| **Framework** | SwiftUI with the app's `TranscriberTheme` and `TranscriberButtonStyle` |
| **Storage** | None |
| **Testing** | Swift Testing through `swift test` with the filters of `scripts/fork.sh` |

### Overview
The design pass changes view code in `transcriber-native-app` only. It lands as three `git apply` runs from the design clone, a hand edit of the delta list and doc corrections. The main-cache gate, `fork.sh build` and a reverse check of the recorded patch prove it.

The zoom reopening adds one observable zoom factor that the theme tokens and `rem(_:)` multiply (ADR-002). It was built tests first, converted in 14 file groups plus the deferred speaker files, and proved by 100 percent renders against the pre-zoom tree, renders at 67, 150 and 200 percent, and a process-wide state suite.
<!-- /ANCHOR:summary -->

---

<!-- ANCHOR:quality-gates -->
## 2. QUALITY GATES

### Definition of Ready
- [x] Problem statement clear and scope documented
- [x] Success criteria measurable
- [x] Dependencies identified

### Definition of Done
- [x] All acceptance criteria met
- [x] The gate prints 1535 or more tests with no failure beyond a rerun-confirmed flaky one, and `names.sh` prints `missing: 0`
- [x] Docs updated (spec/plan/tasks)
- [x] The zoom review leg is triaged (REQ-011)
<!-- /ANCHOR:quality-gates -->

---

<!-- ANCHOR:architecture -->
## 3. ARCHITECTURE

### Pattern
SwiftUI view composition.

### Key Components
- **`TranscriberSegmentedSwitch`**: one switch drawn from the app's own buttons. Without it the 11 stock pickers keep the system's blue-and-white selection that matches no other control.
- **`PeopleView` and `DictionaryView`**: the redesigned pages. The list leads and the settings follow below a rule.
- **`TranscriberZoom`**: the zoom model, its ladder of 67 to 200 percent and the stored level. `TranscriberTheme.metrics` and `rem(_:)` read its factor, which is exactly 1 at 100 percent.

### Data Flow
Unchanged. The views read and write the same controller calls and config fields as before.
<!-- /ANCHOR:architecture -->

---

<!-- ANCHOR:phases -->
## 4. IMPLEMENTATION PHASES

Setup snapshots the tree and runs the baseline gate. Implementation applies the three code steps, edits `fork-delta.txt` and corrects the docs. Verification runs the gate, the build, the checkers and the reverse patch check. The ordered work is in `tasks.md`.
<!-- /ANCHOR:phases -->

---

<!-- ANCHOR:testing -->
## 5. TESTING STRATEGY

| Test Type | Scope | Tools |
|-----------|-------|-------|
| Unit | The filtered suites of `scripts/fork.sh`, including the feedback capture lifecycle test | `swift test` in the main cache |
| Integration | The whole app build | `bash scripts/fork.sh build` |
| Render | The main pages at 67, 100, 150 and 200 percent, and 100 percent against the pre-zoom tree | The render harness and `compare-renders.py` in `~/transcriber-recovery/032z/render-harness/` |
| Process-wide | Zoom state preservation, with a synthetic home | `TRANSCRIBER_ZOOM_GLOBAL_TESTS=1 swift test --filter TranscriberZoomGlobalTests` |
| Manual | None run by this phase. The playbook scenarios of the People and Dictionary pages are the operator's | Playbook |
<!-- /ANCHOR:testing -->

---

<!-- ANCHOR:dependencies -->
## 6. DEPENDENCIES

| Dependency | Type | Status | Impact if Blocked |
|------------|------|--------|-------------------|
| Design clone and `switches.patch` under `/private/tmp` | Internal | Green | No source for the merge |
<!-- /ANCHOR:dependencies -->

---

<!-- ANCHOR:rollback -->
## 7. ROLLBACK PLAN

- **Trigger**: the operator rejects the redesign, or the gate or build fails in a way the merge caused.
- **Procedure**: `git apply -R scratch/032.patch` from the repository root, which restores every listed file to its state before this phase.
<!-- /ANCHOR:rollback -->

---

<!-- ANCHOR:phase-deps -->
## L2: PHASE DEPENDENCIES

```
Setup ──► Implementation ──► Verification
```

| Phase | Depends On | Blocks |
|-------|------------|--------|
| Setup | The tree snapshot | Implementation |
| Implementation | The baseline gate copy in the cache | Verification |
| Verification | All code and doc edits | Closure |
<!-- /ANCHOR:phase-deps -->

---
