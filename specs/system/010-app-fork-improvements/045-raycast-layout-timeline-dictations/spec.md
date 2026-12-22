---
title: "Feature Specification: Phase 45: raycast-layout-timeline-dictations"
description: "Third layout step of the Raycast redesign of Skilled Transcriber: the Timeline and Dictations pages become keyboard lists with the search field on top, the stat tiles as one gray line, one-line rows, Return to copy, Command-Return to paste into the front app and the two invitation cards as a dismissible notice in the action bar."
trigger_phrases:
  - "raycast layout timeline dictations"
  - "phase 45 raycast"
  - "timeline keyboard list"
  - "dictations keyboard list"
  - "paste to front app"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 45: raycast-layout-timeline-dictations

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
| **Branch** | none; built in the clone `~/transcriber-recovery/045` at `b7ab1e9` and handed back as `scratch/045.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 45 of 45 |
| **Predecessor** | 044-raycast-layout-meeting-detail |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `b7ab1e9`, the gate passes twice apart from known load flakes, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the Timeline and Dictations screenshots are redrawn and reviewed |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Timeline and Dictations pages, their rows, header line, notice and keys; the shared row, bar and menu check they need; a paste to the front app and a dictation search in the controller; their tests and screenshot fixtures; the catalog, playbook, design reference, user guide, READMEs and fork records. Other screens are not started. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `b7ab1e9`, which carries the first two layout steps.
- Section 3.3 of the 041 layout proposal and the operator decisions recorded below.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The Timeline and Dictations pages are still documents: a page title, four stat tiles, two invitation cards and rows 56 to 110 points tall with copy and trash icons. On Dictations the first row starts about 430 points down the page, and nothing on either page is reachable from the keyboard.

### Purpose
Make both pages keyboard lists on the shared pieces of the first two steps, with the first row right under the search field.

### Operator Decisions
These came with the brief and bind the build:
1. The stat tiles become one compact line of gray accessories in the header; no page title beyond the search field.
2. The "Your words, formatted for each app" and "Sync with iPhone" cards become a dismissible notice in the action bar, and a dismissal persists.
3. Rows are one line of about 40 points: the time in gray tabular figures on the left, the text as title, app and kind on the right. The per-row copy button goes; Return copies and "Paste to front app" on Command-Return sits in the Command-K panel with the other row actions, delete in coral behind a confirmation.
4. Up and down move the selection, Escape behaves as in the first two steps, and every new key is checked against the real main menu.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh ~/transcriber-recovery/045   (b7ab1e9)
Test run with 2012 tests in 180 suites passed after 54.124 seconds.
$ checkers (same tree)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A search row on each page, with the activity menu on the Timeline and a full-history search on Dictations.
- One gray line of figures that open Insights, with the filters and the Privacy switch on the same line.
- One-line rows of every kind, a selection driven by the arrows, Return, Command-Return, Command-Y and Control-X, a Command-K panel and a right-click menu with the same row actions.
- The action bar and the folded composer on both pages, and the app formatting and iPhone sync invitations as one notice in the bar.

### Out of Scope
- Other screens, the Vidshots page and its rows, Insights itself.
- Installing the build or checking it in the running app.

### Files to Change

| File Path | Change Type | Description |
|-----------|-------------|-------------|
| `activity-list-layout.swift` | Create | Shortcuts, rows, Return action, panel actions, key routing, stats line, notice, paste policy |
| `activity-list-components.swift` | Create | List model with its key handling, row view, details under a row, panel overlay |
| `timeline-view.swift`, `dictations-view.swift`, `dictation-row-view.swift` | Modify | Keyboard list pages; the old rows removed; dictation details kept |
| `list-components.swift`, `meetings-list-layout.swift`, `dashboard-root-view.swift`, `iphone-bridge-card.swift`, `controller.swift` | Modify | Leading time, bar notice, Return in the menu check, bottom edge, compact sync card, paste and dictation search |
| `activity-list-layout-tests.swift`, `meetings-list-layout-tests.swift`, `screenshot-reference-render-tests.swift`, `scripts/fork.sh` | Create / Modify | Four suites, the bottom edge test, fixtures and shots, suites registered |
| Catalog, playbook, design reference, user guide, READMEs, fork records, screenshots | Modify / Create | Records |
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Up and down move the selection, Return copies a text or opens a meeting or Vidshot, Escape closes the composer first and then clears the search, and Command-J and Command-K toggle the composer and the panel |
| REQ-002 | Every row action is in the panel with its key: Paste to front app on Command-Return, delete in coral on Control-X behind a confirmation; no list key collides with a menu item |
| REQ-003 | The invitation cards become one notice in the action bar and a dismissal survives a restart |
| REQ-004 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-005 | No page title beyond the search field; the stat tiles are one gray line; the first row sits right under the header |
| REQ-006 | Rows are one line with the time in tabular figures on the left and the app and kind on the right; no per-row button |
| REQ-007 | The Timeline and Dictations shots are redrawn with panel and notice states, and reviewed |
| REQ-008 | Catalog, playbook, design reference, user guide, READMEs and fork records follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The four new suites pass in both final gates.
- **SC-002**: `git apply --check` of `scratch/045.patch` exits 0 on a fresh `b7ab1e9`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | A list key takes a key a menu item owns | A menu shortcut breaks | A test compares every list key with `AppDelegate().standardMenus().mainMenu`; the menu check now reads Return key equivalents too, proven with a probe menu |
| Risk | Paste fires into Skilled Transcriber itself | Text lands in the search field | Skilled Transcriber hides first and pastes only once another app is in front, else the text stays on the clipboard |
| Risk | Rows lose the full text, the trace and the Quill conversation | Long text cannot be read | Command-Y shows them under the row; a right click keeps "Copy CUA Trace" |
| Dependency | Patch on `b7ab1e9` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still does not match the decisions is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
