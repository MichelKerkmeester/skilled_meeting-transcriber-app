---
title: "Feature Specification: Phase 47: raycast-layout-fidelity"
description: "Fidelity pass of the Raycast redesign of Skilled Transcriber: the sidebar, search bars, Today band, list rows, action bar, action panel, meeting header and notes and the global search panel are brought to the sizes, spacing, type and colors of the approved mockups, checked picture by picture."
trigger_phrases:
  - "raycast layout fidelity"
  - "phase 47 raycast"
  - "Skilled Transcriber mockup fidelity"
  - "one key cap per shortcut"
  - "today band one row"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 47: raycast-layout-fidelity

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the real-window and VoiceOver checks in the installed app deferred to the operator |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/transcriber-recovery/047` at `459bdae` and handed back as `scratch/047.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 47 of 47 |
| **Predecessor** | 046-raycast-layout-search-sidebar |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `459bdae`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the changed screens sit beside the mockups in `audit.md` |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: every gap the Phase 1 audit (`audit.md`) found between the approved mockups (option A of the 041 layout proposal) and what Skilled Transcriber draws, in the shared list pieces, the sidebar, the Meetings list and Today band, the meeting page, Timeline, Dictations and the global search panel; their tests, screenshots and records. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `459bdae`, which carries the search and sidebar step.
- The mockups of the 041 layout proposal and the audit in this folder.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Earlier steps reported a match with the design, but the running app still differed in ways a person sees at once: shortcuts drawn as two or three key caps, a Today band that wrapped onto two rows inside the list column, a two-line meeting header, notes in a narrow centered column, an opaque title bar, a sidebar greeting, capital section headers and 32 point rows, and a search panel with an always-on filter row.

### Purpose
Match the mockup numbers for sizes, spacing, type, colors and row heights, keep every working feature reachable (through Command-K where the mockup drops a control) and say what still differs and why.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh (459bdae, coordinator baseline, twice)
Test run with 2051 tests in 189 suites passed.
$ checkers (459bdae)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Shared pieces: one key cap per shortcut, 36 point rows, sentence case section headers, a bare 48 point search bar with a scope chip, the 38 point action bar with a secondary action, the 330 point action panel with its filter on top.
- Sidebar: 28 point rows, no greeting, Library, Capture and App in sentence case, Chat in App, counts on Meetings and Dictionary, no All Meetings row.
- Meetings: the Today band across the page in one row, three-line cards, a 4 point day line, Command-T, the first row selected, a quieter detail pane, Move on the bar.
- Meeting page: one 48 point header line, segment key caps, full-width notes with the mockup type, a transparent title bar.
- Timeline and Dictations: bare search bars and chips, the figure line wording, the tip notice, Paste to front app on the bar, sentence case days.
- Global search: one search bar with a scope chip, grouped results, filters through Command-K, Close on the bar.

### Out of Scope
- The content background (#07080a against the mockup's #000), which is a design token.
- People, Settings and other screens the mockups do not change.
- Installing the build or capturing the running app again.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every visible gap of the audit is fixed or listed with its reason |
| REQ-002 | No working feature becomes unreachable; a control the mockup drops stays in the Command-K panel |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Changed behavior has tests: sidebar grouping and order, row height, counts, first selection, Command-T, band columns, short durations, grouped search results |
| REQ-005 | The changed screenshots are redrawn, reviewed and set beside the mockups in `audit.md` |
| REQ-006 | Catalog, playbook and design reference follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The comparison images in `audit.md` show each changed screen next to its mockup.
- **SC-002**: `git apply --check` of `scratch/047.patch` exits 0 on a fresh `459bdae`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Chat moves to the App section | Saved sidebar orders break | Chat keeps its place in the saved order and draws in App, so saved orders stay valid and their tests still pass |
| Risk | The search panel drops its date and app controls | Filters become hard to find | Date range and Filter by app are Command-K rows; the app row shows while it filters |
| Risk | The transparent title bar | Content may sit under the traffic lights | Only the sidebar column runs under the bar; it cannot be tested in the harness and is listed as untested |
| Dependency | Patch on `459bdae` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still differs from the mockups is listed in `implementation-summary.md` and `audit.md`.
<!-- /ANCHOR:questions -->
