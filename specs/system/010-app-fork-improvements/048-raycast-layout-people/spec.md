---
title: "Feature Specification: Phase 48: raycast-layout-people"
description: "The People screen of the Skilled Transcriber Raycast layout: one keyboard list of named and unnamed voices under a search bar with a scope chip, the selected person in a 330 point pane with samples and meetings, the action bar, and Play sample, Rename, Merge and Forget voice in the Command-K panel, matched to the approved mockup's numbers."
trigger_phrases:
  - "raycast layout people"
  - "phase 48 raycast"
  - "Skilled Transcriber people list"
  - "people detail pane"
  - "unnamed voices section"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 48: raycast-layout-people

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
| **Branch** | none; built in the clone `~/transcriber-recovery/048` at `31e36ad` and handed back as `scratch/048.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 48 of 48 |
| **Predecessor** | 047-raycast-layout-fidelity |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `31e36ad`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the People list and pane sit beside the mockup in `audit.md` with every remaining numeric difference named |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the People screen of option A of the 041 layout proposal (section 3.4 and the People mockup), the store reads and the rename it needs, the shared list avatar and a plain list icon the mockup draws, their tests, screenshots and records. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `31e36ad`, which carries the fidelity pass and its shared list pieces.
- The People mockup (`~/transcriber-recovery/048-work/mock/people.html` and `people.png`) and the Raycast Style Reference in `transcriber-app/design-system/styles/raycast/DESIGN.md`.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The People page was still a centered settings page: cards of people with chevrons, a separate page per person with a back button, and the switches, review, calibration and voice data below a rule. It had no keyboard list, no pane, no action bar and no Command-K panel, unlike every other list screen of the Raycast layout.

### Purpose
Rebuild People as the mockup draws it, to the mockup's numbers, with every speaker naming flow still reachable: through the list, the pane, the panel or the voice settings sheet.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh (31e36ad, coordinator baseline)
Test run with 2055 tests in 189 suites passed.
$ checkers.sh ~/transcriber-recovery/048-base (31e36ad)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- The list: the 48 point search bar with "Search people…" and an "Everyone" scope chip (Everyone, Named voices, Unnamed voices); "Voices" and "Unnamed voices" as sections of one list with 36 point rows, 22 point Iron initials, meeting and sample counts, and the Return cap with "name" on an unnamed voice.
- The pane: 330 points, the 36 point initials, the name and "Last heard", the facts between hairlines, one play line per sample, the meetings of the person.
- The action bar: the row count, Rename with Command-R, Play sample or Name voice with Return, Ask and Actions.
- Command-K: Play sample, Rename, Merge with, Open a meeting, Delete a sample, Forget voice (coral), Ask, Review older meetings, Voice settings and calibration, Forget all voices (coral).
- Store: meeting counts per person, the meetings of a person, the people Contacts names, and a rename that refuses an empty, taken or Contacts name.
- Shared pieces the mockup numbers: the 22 point Iron avatar of a list row and a plain 15 point Iron icon square.

### Out of Scope
- Changes to the shared section header, action bar, search bar or selection plate, whose remaining differences are listed in `audit.md`.
- Settings, Models and the other screens.
- Installing the build or capturing the running app.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | The People list and pane match the mockup's numbers, and every remaining numeric difference is listed with its reason |
| REQ-002 | Every speaker naming flow stays reachable: play and delete a sample, forget one voice or all, name an unnamed voice, the switches, the review and its undo, the calibration |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Changed behavior has tests: sections and scope, search, accessories, words, Return, first selection, keys against the menu, the bottom edge, meeting counts, rename and merge |
| REQ-005 | The changed screenshots are redrawn, reviewed and set beside the mockup with the before picture |
| REQ-006 | Catalog, playbook and user guide follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The comparison images in `~/transcriber-recovery/048-work/sbs/` show the mockup, the before picture and the after picture for the People list and the pane.
- **SC-002**: `git apply --check` of `scratch/048.patch` exits 0 on a fresh `31e36ad`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Rename of a person Contacts names | Contacts writes the old name back at the next attach | The store refuses it and the screen says to change the name in Contacts |
| Risk | The switches leave the page | People who used them here cannot find them | "Voice settings and calibration…" in Command-K opens them in a sheet; Settings keeps them too |
| Risk | The shared avatar grows from 16 to 22 points | Global search People rows change too | The search mockup draws the same 22 point avatar; the redrawn search shots are reviewed |
| Dependency | Patch on `31e36ad` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- Unnamed voices as a section or a filter: answered as a section of the same list, because the mockup draws it so; the scope chip also filters to them.
- What still differs from the mockup is listed in `audit.md`.
<!-- /ANCHOR:questions -->
