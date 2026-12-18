---
title: "Feature Specification: Phase 3: Molecules"
description: "Rows, headers, search bars, menus, notices and empty states are shared in some screens and rewritten in others: 14 custom row structs, two drifting pane headers and four separate notice views. This phase gives each molecule one shared form."
trigger_phrases:
  - "muesli molecule components"
  - "muesli rows headers notices"
importance_tier: "normal"
contextType: "planning"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 3: Molecules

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
| **Phase** | 3 of 6 |
| **Predecessor** | 002-atoms |
| **Successor** | 004-organisms |
| **Handoff Criteria** | All P0 requirements pass and the screenshot render diff is empty or operator-approved |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

This is **Phase 3** of the Muesli component library and design system setup specification. The audit, background research and full proposal are in `../research.md`.

**Scope Boundary**: Molecules only. The action bar, action panel, player and cards wait for phase 004.

**Dependencies**:
- 002-atoms complete
- Operator decision on one notice model (research.md section 7, decision 7)

**Deliverables**:
- `MuesliListRow` extended with the variants custom rows need
- `MuesliPaneHeader` replacing both pane headers
- `MuesliNotice` with info, success, failure and progress styles
- Shared menu label and scope chip
- Doc pages per molecule

**Acceptance criteria**:
1. `MuesliPaneHeader` replaces `ModelsPaneHeader` and `PeoplePaneHeader`, and both old struct names are gone.
2. One `MuesliNotice` model replaces the four notice views and still feeds the action-bar toast.
3. Each of the 14 custom row structs either uses `MuesliListRow` or is documented with the reason it stays custom.
4. Every main-window `Menu` label uses the shared menu label modifier or is allowlisted.
5. Each molecule has a gallery and a doc page.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM & PURPOSE

### Problem Statement
`MuesliListRow` has 8 call sites while 14 custom row structs in 11 files draw their own rows. `ModelsPaneHeader` and `PeoplePaneHeader` are one header written twice and already differ in padding and subtitle ink. Toasts are a string on the action bar while `ActivityNoticeView`, `ModelsUpdateNotice`, `PeopleErrorNotice` and `MeetingPreparationBanner` each draw a notice their own way, and 35 `Menu` sites style their labels by hand.

### Purpose
One shared row, section header, pane header, search bar, scope chip, menu label, notice and empty state, each consumed by every screen that shows that part.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
Run from `muesli-app/native/muesli-native/sources/muesli-native-app` at HEAD `dd126b6` on 2026-12-13, unless the command names a repo-relative path.
```text
$ grep -nE "struct (ModelsPaneHeader|PeoplePaneHeader|ModelsStatusChip|ActivityNoticeView|ModelsUpdateNotice|PeopleErrorNotice)\b" *.swift
activity-list-layout.swift:430:struct ActivityNoticeView: View {
models-list-layout.swift:240:struct ModelsStatusChip: View {
models-list-layout.swift:373:struct ModelsPaneHeader: View {
models-list-layout.swift:425:struct ModelsUpdateNotice: View {
person-voice-detail-view.swift:143:struct PeoplePaneHeader: View {
people-view.swift:1060:struct PeopleErrorNotice: View {
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Extend `MuesliListRow` and its accessory enum so the custom rows can move onto it, or document why a row stays custom.
- Replace `ModelsPaneHeader` and `PeoplePaneHeader` with one `MuesliPaneHeader` reading `paneTitle`.
- Create `MuesliNotice` and move the four notice views and the action bar toast onto it.
- Unify menu labels and the scope chip as one documented modifier.
- Keep `MuesliEmptyState`, `MuesliSearchBar` and settings rows, moving them into the molecules folder with doc pages.

### Out of Scope
- Organisms such as the action panel - phase 004
- New list behaviors - structure only

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `muesli-app/native/muesli-native/sources/muesli-native-app/muesli-list-components.swift` | Split | Row, headers, scope chip to their own files |
| `muesli-app/native/muesli-native/sources/muesli-native-app/models-list-layout.swift` | Modify | Pane header, notice, row onto shared molecules |
| `muesli-app/native/muesli-native/sources/muesli-native-app/person-voice-detail-view.swift` | Modify | Pane header onto `MuesliPaneHeader` |
| `muesli-app/native/muesli-native/sources/muesli-native-app/activity-list-layout.swift` | Modify | Notice onto `MuesliNotice` |
| `muesli-app/native/muesli-native/sources/muesli-native-app/people-view.swift` | Modify | Error notice onto `MuesliNotice` |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS
REQ ids run in one sequence across the P0 and P1 tables.

### P0 - Blockers (MUST complete)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-001 | One pane header | `rg -n 'struct (ModelsPaneHeader|PeoplePaneHeader)' muesli-app/native/muesli-native/sources/muesli-native-app` prints nothing |
| REQ-002 | One notice model | `rg -n 'struct (ActivityNoticeView|ModelsUpdateNotice|PeopleErrorNotice)' muesli-app/native/muesli-native/sources/muesli-native-app` prints nothing |
| REQ-003 | Custom rows accounted for | Each of the 14 custom row structs either uses `MuesliListRow` or is listed in the row doc page with the reason it stays custom |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement | Acceptance Criteria |
|----|-------------|---------------------|
| REQ-004 | Menus share a label | Every `Menu` label in a main-window view uses the shared menu label modifier or is allowlisted |
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: Molecule look-alike rules in the ratchet reach zero.
- **SC-002**: Screenshot diff reviewed and approved.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Dependency | `MuesliActionBar` toast string | Notice model must still feed the bar | Give the bar a `MuesliNotice?` in place of `toast: String?` |
| Risk | Row variants grow into a configuration knot | Med | Cap the row API at the Raycast accessory model; a row that needs more stays a documented custom view |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 7. OPEN QUESTIONS

- Should the meeting preparation banner join the notice model or stay a separate organism?
<!-- /ANCHOR:questions -->

---
