---
title: "Feature Specification: Phase 55: raycast-dictionary-list"
description: "The Dictionary page as the approved option 2A: a Raycast one-line list with a plain search bar and scope chip, inline editing on Return, a Command-K panel per word, multi-select with a bulk bar, every current capability kept."
trigger_phrases:
  - "raycast dictionary list"
  - "phase 55 raycast"
  - "dictionary one-line list"
  - "dictionary inline edit"
  - "dictionary bulk bar"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 55: raycast-dictionary-list

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Superseded: replaced by 088-dictionary-inline-fields, closed on 2026-12-18 |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/transcriber-recovery/055` at `40385e5`, rebased after review into `~/transcriber-recovery/055r` at `d81a564`, and handed back as `scratch/055.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 55 of 55 |
| **Predecessor** | 052-raycast-layout-user-feedback-1 |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `d81a564`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the four Dictionary states sit beside the decisions-page mock |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the Dictionary page (`dictionary-view.swift`, `dictionary-browser-views.swift`, a new `dictionary-list-layout.swift`, two additive edits in `dictionary-browser.swift`), its tests, screenshots, catalog and playbook entries. The background tint and the search bars are redesigned in parallel by other designers; this step uses the shared tokens and search-bar pieces so their changes flow in. The dictionary store contracts, the CLI and the relay are not touched.

**Dependencies**:
- Main of the nested repo at `d81a564` (first built on `40385e5`).
- Option 2A of the decisions page (`specs/system/context/screenshots/decision-pages/next-wave-decisions/index.html`, section 2) and the Mobbin table research.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
Every Dictionary row showed two always-visible boxed inputs, a threshold dropdown, a tag button and a trash button, under a boxed search, a sort picker and three filter dropdowns, with a page title and a Suggestions card above. Six words carried about thirty controls, so the words were the quietest thing on the screen.

### Purpose
Draw each word as one Raycast line and move every control behind Return, hover, Command-K and multi-select, while keeping thresholds, tags, import and export and suggestions reachable.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate (40385e5, brief baseline)
Test run with 2089 tests in 194 suites passed.
$ checkers (clean checkout of 40385e5)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
$ render (40385e5)
SCREENSHOT-RENDER wrote 108 pictures
$ gate (85782c0, coordinator baseline; d81a564 adds changelog files only)
Test run with 2099 tests in 194 suites passed.
$ checkers (clean checkout of 85782c0)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- A plain 48 point search bar ("Search 6 words…", no focus ring) with one scope chip holding Show, Threshold, Tag and Sort and naming the active filter.
- A one-line suggestions switch (with a "Suggestions" header and one line per pending suggestion only when Skilled Transcriber has some), also in Command-K.
- 36 point word lines: a W tile, the word, an arrow and the replacement in gray (a faint dash when empty), the threshold band and up to two tags as chips; hover swaps the chips for edit, tags and more.
- Return edits in place (word, Tab to replacement, threshold beside them), Return saves and Escape cancels; Command-N adds a word the same way.
- A Command-K panel per word: Edit word, Set threshold (presets and custom), Edit tags, Duplicate, Select, Delete word in coral with a confirmation; a Dictionary section with Add word, Import, Export, the suggestions switch and Clear filters.
- Multi-select by Command-click, Shift-click or Select, and a bulk bar with Clear, Set threshold, Add tag, Delete N and Actions.
- Tests, four renders, catalog, playbook and user guide.

### Out of Scope
- The background tint and the search bar component (other designers).
- Hover in the renders: the harness cannot hover, so the hover state is described, not drawn.
- The dictionary CLI, the external-change relay and the stored format.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The Dictionary draws as the 2A one-line list with the search bar, scope chip, action bar, inline editor, Command-K panel and bulk bar |
| REQ-002 | Thresholds (presets and the slider), tags, import, export and suggestions stay reachable; store contracts unchanged |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Changed behavior has tests, and new keys pass the main-menu collision test |
| REQ-005 | The four states are rendered and set beside the decisions-page mock with matched numbers and remaining differences |
| REQ-006 | Catalog, playbook and user guide follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The comparison images in `~/transcriber-recovery/055-work/sbs/` show each state next to the mock and the 40385e5 render.
- **SC-002**: `git apply --check` of `scratch/055.patch` exits 0 on a fresh `d81a564`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | The suggestions switch is a feature tour target | Moving it only into Command-K would leave the tour pointing at nothing | The switch stays as one line in the list and is also in Command-K |
| Risk | The mock's Command-M is Minimize in the Window menu | The key would never reach the list | Set threshold takes Shift-Command-M; a test pins every key free of the menu |
| Risk | Parallel tint and search-bar work | Conflicts with hard-coded colors or a private search field | Only theme tokens and the shared `transcriberField(chrome: .bare)`, `transcriberListSearchBar()` and scope chip are used |
| Dependency | Patch on `d81a564` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still differs from the mock is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
