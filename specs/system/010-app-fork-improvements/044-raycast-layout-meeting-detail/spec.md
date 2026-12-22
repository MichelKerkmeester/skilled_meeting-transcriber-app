---
title: "Feature Specification: Phase 44: raycast-layout-meeting-detail"
description: "Second layout step of the Raycast redesign of Skilled Transcriber: the meeting page gets a slim header, an action bar with Return, Command-J and Command-K, a panel with every former header action and its key, coral and amber status tags and a key-cap player, and the gaps the first step left in the Meetings list are closed."
trigger_phrases:
  - "raycast layout meeting detail"
  - "phase 44 raycast"
  - "meeting page keyboard"
  - "meeting detail action panel"
  - "floating composer panel"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 44: raycast-layout-meeting-detail

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/transcriber-recovery/044` at `b0a1090` and handed back as `scratch/044.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 44 of 44 |
| **Predecessor** | 043-raycast-layout-pilot |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `b0a1090`, the gate passes twice apart from known load flakes, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the meeting screenshots are redrawn and reviewed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the meeting detail page, its player and people control, the floating composer, the list row accessory, the Today band scope, the scope menu chevron, the upcoming card actions and the Settings wording for the join default; their tests and screenshot fixtures; the catalog, playbook, design reference, user guide, READMEs and fork records. Other screens are not started. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `b0a1090`, which carries the first layout step.
- The 041 layout proposal and the operator decisions recorded below.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
After the first step the Meetings list is a keyboard list, but a meeting page still has the old header: a back button, a row of buttons and menus, a context strip and a notes toolbar. Nothing on it is reachable from the keyboard, and the first step left six gaps in the list.

### Purpose
Make the meeting page a keyboard document page on the shared pieces and close the list gaps.

### Operator Decisions
These came with the brief and bind the build:
1. Keyboard first everywhere.
2. Page titles stay where a list or a document has its own header.
3. The chat composer lives behind Command-J and the action bar owns the bottom edge.
4. Screens are built one at a time in the order of the proposal; this step is the meeting page only.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/044   (b0a1090)
Test run with 1983 tests in 173 suites passed after 55.022 seconds.
$ checkers (same tree)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A slim header: a `Meetings ›` crumb that Escape follows, the editable title, a gray meta line and the Notes and Transcript switch with its keys.
- The action bar with the Return action, Ask and Actions, and a Command-K panel with every former header action.
- Coral and amber status tags, the player in the row and key-cap style.
- The step 1 gaps: the floating composer, the saved recording symbol, the Today band in a folder, the scope menu chevron, the upcoming card actions and the Settings wording.

### Out of Scope
- Other screens, the compact quick notes window and the recording paths of the controller.
- Installing the build or checking it in the running app.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `meeting-detail-chrome.swift` | Create | Shortcuts, Return action, panel groups, key routing, crumb and meta line |
| `meeting-detail-view.swift` | Modify | Slim header, page keys, panel, pages, alerts; old header removed |
| `meeting-recording-player-view.swift`, `meeting-participants-view.swift` | Modify | Key-cap player row; a people popover that a key can open |
| `meetings-view.swift`, `meetings-list-layout.swift`, `list-components.swift`, `meetings-today-overview.swift`, `dashboard-root-view.swift`, `meeting-chat-view.swift` | Modify | Panel state, floating composer, row symbol, band scope, chevron, card actions |
| `settings-view.swift`, `meeting-join-default-action.swift`, `controller.swift` | Modify | Today wording in text and comments |
| `meeting-detail-chrome-tests.swift`, `screenshot-reference-render-tests.swift`, `scripts/fork.sh` | Create / Modify | Seven suites, fixtures and shots, suites registered |
| Catalog, playbook, design reference, user guide, READMEs, fork records, screenshots | Modify / Create | Records |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Return runs one documented primary action, Escape closes the composer first and goes back only with no field focused, and Command-J and Command-K toggle the composer and the panel |
| REQ-002 | Every former header action is in the panel with a key; no page key collides with a menu item, and Delete is coral behind a confirmation |
| REQ-003 | The composer floats as one instance anchored to the bar, keeps its draft and closes on Escape |
| REQ-004 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | The header holds at most two always visible controls; status tags use coral and amber; the player takes the row and key-cap look |
| REQ-006 | The list gaps are closed: saved recording symbol, folder band, chevron, card actions, Settings wording |
| REQ-007 | The meeting shots are redrawn with panel and composer states, and reviewed |
| REQ-008 | Catalog, playbook, design reference, user guide, READMEs and fork records follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The seven new suites pass in both final gates.
- **SC-002**: `git apply --check` of `scratch/044.patch` exits 0 on a fresh `b0a1090`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A page key takes a key a menu item owns | A menu shortcut breaks | A test compares every page key with `AppDelegate().standardMenus().mainMenu`; the switch uses Option-Command-1 and 2 because the View menu owns Command-1 and 2 |
| Risk | Floating the composer remounts it | The draft is lost | The composer keeps its place in the view tree and only its modifiers change |
| Risk | Mark loses its key with the header button | Notes cannot be marked live | Mark is a page action that also passes through the notes editor |
| Dependency | Patch on `b0a1090` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still does not match the decisions is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
