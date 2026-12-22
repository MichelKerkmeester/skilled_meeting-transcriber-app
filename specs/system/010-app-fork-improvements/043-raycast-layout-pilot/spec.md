---
title: "Feature Specification: Phase 43: raycast-layout-pilot"
description: "First layout step of the Raycast redesign of Skilled Transcriber: shared keyboard list pieces (one-line row, selection, action bar, Command-K action panel, key caps), the Meetings list rebuilt on them with a search-first top and a detail pane, the composer moved behind Command-J on that list, and a Today band that replaces the Coming Up card."
trigger_phrases:
  - "raycast layout pilot"
  - "phase 43 raycast"
  - "meetings keyboard list"
  - "today band"
  - "Skilled Transcriber action panel"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 43: raycast-layout-pilot

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Complete |
| **Created** | 2026-12-11 |
| **Branch** | none; built in the clone `~/transcriber-recovery/043` on top of a local base commit that applies `041.patch` to `250fa18`, and handed back as `scratch/043.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 43 of 43 |
| **Predecessor** | 041-raycast-full-look |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `250fa18` with `041.patch` applied first, the gate passes twice apart from the known dictionary CLI flake, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the meeting screenshots are redrawn |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the shared list pieces, the Meetings list, the Today band and the bottom edge of the dashboard; their tests and screenshot fixtures; the catalog, playbook, design reference, user guide, fork records and history. Out of bounds: the recording and detection paths of `controller.swift`, `scheduled-meeting-notification-policy.swift`, `meeting-candidate-resolver.swift`, browser detection and settings option text, which another agent owns. Nothing is committed on main, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main at `250fa18` with `041-raycast-full-look/scratch/041.patch` applied.
- The 041 layout proposal and the operator's decisions recorded below.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
After 041 the app reads as Raycast in color and type, but its layout does not: the Meetings page has a page title, a filter field, a round Quick Note button, an Import menu, a Templates button, a folder and trash button on every row, a docked composer and a Coming Up card. Nothing can be done from the keyboard.

### Purpose
Build the keyboard list once and prove it on the Meetings list, with a Today band that shows the day at a glance.

### Operator Decisions
These came with the brief and bind the build:
1. Keyboard first: up and down move the selection, Return runs the primary action, the selection survives a refresh, Escape goes back.
2. Page titles go. The search field is the top of the page and filters the list, with a scope menu on its right (all meetings or a folder) that replaces the filter field. Meetings and People stay reachable.
3. Bottom edge, option A: the docked composer moves behind Command-J with the same chat behavior. A 36 to 38 point action bar shows the screen name and a count or a toast on the left, and the primary action with a Return cap, "Ask" with Command-J and "Actions" with Command-K on the right. Other screens keep the composer. Skills and slash commands keep working.
4. Built once: the one-line row, keyboard selection, the action bar, the Command-K action panel (filterable, sections, destructive in coral, never taking a menu-owned shortcut) and the key cap.
5. Meeting rows: title, a coral Recording or amber Processing tag, folder tag, start time and length. The per-row folder button goes; Command-K holds Move to folder (Shift-Command-M), open, rename and delete (coral, with confirmation). A detail pane on the right in wide windows. New meeting is Command-N; the floating button goes.
6. Today band: "Today" with the date and a count line; cards in time order for recorded, live (coral border and time, Recording tag, Stop with its existing shortcut) and upcoming meetings (Join and transcribe on Return). It replaces the Coming Up card. A day line with spans and the current time in coral. Cards are clickable and keyboard reachable, and the band is the first selection section. An empty day shows "Nothing today yet" and the next event. Many meetings stay readable. Real data only.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/043   (base commit: 250fa18 + 041.patch)
Test run with 1958 tests in 168 suites passed after 49.256 seconds.
$ docchecks.sh (same tree)
anchors: violations=1   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Shared pieces in two new files: `list-components.swift` and `list-keyboard.swift`.
- The Meetings list rebuilt in `meetings-view.swift` with `meetings-list-layout.swift`; the Today band in `meetings-today-overview.swift`.
- The dashboard bottom edge: one mounted composer, folded on the Meetings list, and the action bar (`dashboard-root-view.swift`, `meeting-chat-view.swift`).
- Pure view-model tests, screenshot fixtures and the records that describe the page.

### Out of Scope
- Other screens moving to the keyboard list.
- The areas the other agent owns, named in the scope boundary.
- Installing the build or checking it in the running app.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `list-components.swift`, `list-keyboard.swift` | Create | Shortcut model, key cap, row, selection plate, action bar, action panel and its logic, selection and key routing, key monitor |
| `meetings-list-layout.swift`, `meetings-today-overview.swift` | Create | List order, accessories, bottom edge layout, chrome model, detail pane; Today overview logic, band, cards and day line |
| `meetings-view.swift` | Modify | The list rebuilt; old header, filter, menus, round button, Coming Up and banner removed |
| `dashboard-root-view.swift`, `meeting-chat-view.swift` | Modify | Bottom edge and a composer focus request |
| `meetings-list-layout-tests.swift`, `screenshot-reference-render-tests.swift` | Create / Modify | Five suites; new fixtures and shots |
| `scripts/fork.sh`, `run_ci_test_shard.sh` | Modify | Suites registered |
| Catalog, playbook, design reference, user guide, fork records, history, screenshots | Modify / Create | Records |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Up, down, Return and Escape drive the list; the selection survives a refresh and moves to a neighbor when its item goes |
| REQ-002 | The window never takes a key a menu item owns, never takes plain typing or Delete in a text field, and leaves the composer its own keys |
| REQ-003 | The Today band groups by local day, keeps a live recording across midnight, drops ended and hidden events, never shows an event twice, and shows "Nothing today yet" with the next event |
| REQ-004 | The composer stays one mounted instance with its draft across screens, and chat keeps working |
| REQ-005 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-006 | Rows, action bar, action panel and key caps follow the operator decisions above |
| REQ-007 | The Dark meeting screenshots are redrawn with an action panel shot and a chat panel shot, and reviewed |
| REQ-008 | Catalog, playbook, design reference, user guide and fork records follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The five new suites pass in both final gates and `WindowAppearanceTests` keeps passing.
- **SC-002**: `git apply --check` of `scratch/043.patch` exits 0 on a fresh `250fa18` with `041.patch` applied.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A window key monitor swallows a key the user meant for a field or a menu | Typing or a menu shortcut breaks | Routing tests for each focus kind and a test that compares every list shortcut with the real main menu |
| Risk | Folding the composer on one screen loses its draft | Chat breaks | The composer stays mounted at zero height; the existing persistent chat test passes |
| Risk | The other agent edits `meetings-view.swift` or the controller | Merge conflicts | The file list in the report; no edit to the controller |
| Dependency | Patch on top of `041.patch` | Applies only after 041 | `git apply --check` on that base |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still does not match the decisions is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
