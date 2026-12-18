---
title: "Feature Specification: Phase 56: raycast-models-list"
description: "The Models page as decision 3A: one searchable list grouped by category with a status chip per row, the selected model in a detail pane, Return for its main action and every action in Command-K. Closed in the fixB lane on 2026-12-18, with the row restated by 071, the Settings window and Models tab rebuilt by 093, the guide and playbook aligned to HEAD and the dead compact-search fields removed."
trigger_phrases:
  - "raycast models list"
  - "phase 56 raycast"
  - "models detail pane"
  - "models status chip"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 56: raycast-models-list

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the fixB lane, row and Settings navigation superseded by 071 and 093, manual checks in the running app deferred to the operator |
| **Created** | 2026-12-12 |
| **Branch** | main, built in the hand-off clone at 40385e5, rebased onto d81a564 and handed back as scratch/056.patch, then landed on main |
| **Parent Spec** | ../spec.md |
| **Phase** | 56 of 56 |
| **Predecessor** | 049-raycast-layout-settings-models |
| **Successor** | None |
| **Handoff Criteria** | Closed: the packet validates with RESULT: PASSED, the Models list and pane at HEAD follow 071 and 093, and the manual check in the running app stays with the operator |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Models page (screens 31 to 35 and five new Models shots), the Models row of the Settings section list, their tests, screenshots and records. The tint (053) and the search bars (054) were owned in parallel. This packet landed on main. Packet 071 restated its row fields, packet 093 moved Settings, Models, Shortcuts and About into the Settings window and retired the narrow and minimum Models renders, and the fixB lane closed the remaining docs and dead compact-search fields in this clone without pushing or installing.

**Dependencies**:
- Main of the nested repo at `40385e5`, with the Settings and Models section list and form rows of 049.
- Decision 3A on `specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html`, section 3.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Models is one searchable list grouped by category, with a status pill in a fixed 100 point column before the glyph, setting chips after the name and the selected model in a detail pane. Before packet 056 it showed one category at a time as a long form of model groups, each with its own header, badge and buttons, and took five rows of the section list, so finding a model meant knowing its category.

### Purpose
Draw every model in one searchable list grouped by category, as Raycast's AI and Extensions settings do: 36 point rows with a glyph, name, size and a status chip, the selected model in a pane with its description, options, progress and buttons, Return for its main action and Command-K for every action, while every model flow and the Finite Settings contract stay as they are.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh (40385e5, coordinator baseline)
Test run with 2089 tests in 194 suites passed.
$ checkers (40385e5)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- One list grouped by Dictation, Live meetings, Cleanup, Quill and Cotypist (only when available), with experimental and unavailable models under their own headings.
- A "Search models…" bar with an "All categories" scope chip, built from the shared search pieces.
- 36 point rows with the status pill in a fixed 100 point column before the glyph, then the model glyph, name, Language, Precision and Output setting chips after the name where exposed, and the size at the right edge. Statuses read Active, Update, Downloaded, Available, Not downloaded, Incompatible, Unavailable or the percent while downloading.
- A 330 point detail pane: description, size and state, variant, language and precision menus, progress, update notice, Download, Pause, Update, Set Active and a coral Delete that confirms first. In a narrow window the pane sits under the list.
- Return runs the main action, Command Return sets active when Return updates, Control X deletes, Command-K lists every action.
- The Models page as the Models tab of the Settings window. The original 056 handoff had one Models row in the Settings section list, which 093 replaced with that window and tab.
- Tests for the list logic and the list keys. Renders of the list, detail, downloading, update and action panel states. The narrow and minimum Models states 31d and 31f were retired by 093.

### Out of Scope
- The background tint and the search bar components, owned by 053 and 054.
- A Shortcuts row in the section list (decision 4) and moving Experimental below Models as the 3A sketch draws it.
- Disk size on the action bar ("3.8 GB on disk"): it would need a disk read the view may not make.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Models is one searchable list grouped by category with a status chip per row and a detail pane |
| REQ-002 | Every model flow (download, pause, update, set active, delete with confirmation, variants, languages) still works, from the pane, Return and Command-K, with availability from `settingsModelAvailability` and no disk read in a view body |
| REQ-003 | The gate runs twice from the final tree with no new failures and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Changed behavior has tests, and the new keys pass the menu collision check |
| REQ-005 | The changed screenshots are redrawn and set beside the 3A mockup in `audit.md` with matched numbers and remaining differences |
| REQ-006 | User guide, catalog and playbook follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The Models pages at HEAD are covered by the Dark renders listed in `app/assets/screenshots/screens/index.md`, and the differences from 3A stay recorded in `audit.md`. The comparison images sit outside this repository and the operator decides whether to keep them.
- **SC-002**: The packet validates with `RESULT: PASSED` and the fixB lane build and both gate runs pass at HEAD.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The search bar file is changed by 054 at the same time | A rebase conflict in `settings-section-list.swift` | The change there is additive: an optional page search and one Models row |
| Risk | Return and Command-K reach flows that lived only in card buttons | An action could skip a confirmation | Delete and Update set the same confirmation state the pane buttons set; nothing deletes without the alert |
| Dependency | Patch on `d81a564` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Should Experimental move below Models? Packet 093 rebuilt Settings as a separate window with the fixed toolbar tab order General, Dictation, Meetings, Appearance, Experimental, Models, Shortcuts and About, so the 3A sketch's reordering is not taken.
- What still differs from the mockup is listed in `implementation-summary.md` and `audit.md`.
<!-- /ANCHOR:questions -->
