---
title: "Feature Specification: Phase 49: raycast-layout-settings-models"
description: "Settings and Models in the Raycast layout: a search bar over a section list on the left and one-line form rows with a hairline between, Models as its own group, every setting still reachable."
trigger_phrases:
  - "raycast layout settings models"
  - "phase 49 raycast"
  - "settings section list"
  - "settings form rows"
  - "models form groups"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 49: raycast-layout-settings-models

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Superseded: replaced by 093-settings-modal, 056-raycast-models-list and 054-raycast-shared-search, closed on 2026-12-18 |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/transcriber-recovery/049` at `4391285` and handed back as `scratch/049.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 49 of 49 |
| **Predecessor** | 047-raycast-layout-fidelity |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `4391285`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the changed screens sit beside the mockup in `audit.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Settings screens (26 to 30) and the Models screens (31 to 35) of the approved mockup (`settings.png` and section 3.7 of the 041 layout proposal), their tests, screenshots and records. People and Chat are built in parallel by other designers and are not touched. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `4391285`: the fidelity pass, People (855f64e after the history rewrite) and the review-fix pass with the 196 point sidebar.
- The mockup `settings.png` and its CSS in `proposal/index.html`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Settings and Models still drew a page title, a centered segmented strip and rounded cards with uppercase headings. The strip was the widest and most chromatic control left on the page, and the five long pages scrolled past 2,500 points.

### Purpose
Replace the strip with a section list inside the page, draw every group as a gray heading over one-line rows with a hairline between, put the Models categories in the same list as their own group, match the mockup numbers and keep every setting and every model flow reachable.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh (4391285, coordinator baseline)
Test run with 2078 tests in 191 suites passed.
$ checkers (4391285)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A 48 point "Search settings…" bar over a 190 point section list: General, Dictations, Meetings, Appearance, Experimental, then a Models group with the Models categories.
- A search over every Settings heading and every visible row label, checked against the source; Return opens the first result and scrolls to its heading, Escape clears.
- The form style: 11 point semibold gray sentence-case headings, 46 point rows with the hairline in the row, 14 point labels, 11 point helper subtitles (warnings and errors stay 12), mini switches, a green dot for Granted, one-line iCloud sync and Local storage rows.
- Models: the same search bar and list, no title or strip, each model a group over a hairline instead of a card.
- Tests for the list, the search, opening a result, the full index, the form row height, the breakpoint and the section menu width; the editor identity test in both styles.
- A section menu in the search bar when the list would leave the form under 320 points, as in the 520 point minimum window.
- Fixture calendars and a pinned English (Europe) locale in the screenshot harness, so no picture shows this Mac's calendars, accounts or region format.

### Out of Scope
- Settings as its own window on Command-comma: the proposal leaves this open, so Settings stays in the main window.
- People, Chat and every other screen. The card style stays the default for them.
- An action bar on Settings: no Settings pane has a submit; changes apply at once.
- Changing which component every list screen uses for its search bar: Settings reuses the Meetings recipe as it is.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The segmented strips go; a section list with Models as its own group opens every pane and category |
| REQ-002 | Every setting stays reachable and download, select and delete still work on Models |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Changed behavior has tests, and each changed existing settings test is explained |
| REQ-005 | The changed screenshots are redrawn, reviewed and set beside the mockup in `audit.md` with matched numbers and remaining differences |
| REQ-006 | Catalog and playbook follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The comparison images in `~/transcriber-recovery/049-work/sbs/` show each changed screen next to the mockup and the 4391285 render.
- **SC-002**: `git apply --check` of `scratch/049.patch` exits 0 on a fresh `4391285`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Shared settings pieces are used by People, About, Dictionary and Time Turner | Restyling them would restyle screens owned by others | The form style is an environment value that only Settings and Models set; the card style stays the default and those screens render unchanged |
| Risk | The 540 point breakpoint now measures the form column | Rows stack in windows narrower than about 1,015 points instead of 844 | The breakpoint is about the room a label and a 275 point control need, so it keeps measuring that room; a test pins it |
| Risk | A hand-written search index drifts from the panes | A new heading cannot be found | A test reads the sources and fails on any heading or label missing from either side |
| Dependency | Patch on `4391285` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Should Settings become its own window on Command-comma? Answered by 093-settings-modal: Settings is its own window with toolbar tabs and one toolbar search, and the section list this packet built is gone. Recorded in decision-record.md ADR-001.
- What still differs from the mockup is listed in `implementation-summary.md` and `audit.md`.
<!-- /ANCHOR:questions -->
