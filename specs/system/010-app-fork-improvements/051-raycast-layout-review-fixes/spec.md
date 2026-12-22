---
title: "Feature Specification: Phase 51: raycast-layout-review-fixes"
description: "Fixes for the gaps an independent design review found in the landed Raycast fidelity pass: the live Today card footer, the titlebar band, the iCloud button, the search panel size, the sidebar width, the selection plate and accessory ink, the notes rhythm, search dates, the coral logo and the Timeline density."
trigger_phrases:
  - "raycast layout review fixes"
  - "phase 51 raycast"
  - "Skilled Transcriber design review fixes"
  - "selection plate ash accessories"
  - "search panel 620"
importance_tier: "normal"
contextType: "general"
---
<!-- SPECKIT_TEMPLATE_SOURCE: spec-core | v2.4 -->
# Feature Specification: Phase 51: raycast-layout-review-fixes

<!-- SPECKIT_LEVEL: 2 -->
---

<!-- ANCHOR:metadata -->
## 1. METADATA

| Field | Value |
|-------|-------|
| **Level** | 2 |
| **Priority** | P1 |
| **Status** | Done: closed on 2026-12-18 in the recB lane, the real-window titlebar strip check on macOS 14 and the side-by-side image review deferred to the operator |
| **Created** | 2026-12-12 |
| **Branch** | none; built in the clone `~/transcriber-recovery/051`, first at the fidelity pass and then rebased onto People at `855f64e`, and handed back as `scratch/051.patch` |
| **Parent Spec** | ../spec.md |
| **Phase** | 51 of 51 |
| **Predecessor** | 047-raycast-layout-fidelity |
| **Successor** | None |
| **Handoff Criteria** | The patch applies with `git apply --check` to a fresh `855f64e`, the gate passes twice, `fork.sh build` prints its `ok` line, the checkers hold the baseline and the changed screens sit beside the mockups |
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:phase-context -->
## Phase Context

**Scope Boundary**: the gaps listed in `047-raycast-layout-fidelity/review.md`, in the shared list pieces, the sidebar, the dashboard layout, the Meetings list and Today band, the meeting page, Timeline, Dictations and the global search panel; their tests, screenshots and records. People, Settings and Models, and Chat are built in parallel by other designers and are not restyled here. Nothing is committed, pushed or installed, and Skilled Transcriber is not quit or launched.

**Dependencies**:
- Main of the nested repo at `855f64e` (rewritten history; the same tree as People plus the calendar crop), which carries the fidelity pass and People.
- The approved mockups in `~/transcriber-recovery/mockups/` and the review in the 047 folder.
<!-- /ANCHOR:phase-context -->

---

<!-- ANCHOR:problem -->
## 2. PROBLEM AND PURPOSE

### Problem Statement
The fidelity pass came close but an Opus high review measured gaps a person sees: the live Today card wrapped "Stop" in every committed picture, a blank titlebar band sat above the search bar in the real window, an iCloud ring button was the brightest thing in the top row, the search panel was a fixed 780 by 580 window with mostly empty space, the sidebar was 240 points against 196, the selection plate was brighter than the mockup and dropped row accessories below 4.5:1, the notes kept the wrong rhythm, search dates were long and subtitles repeated titles, and Timeline rows carried two chips.

### Purpose
Close each gap at the mockup's numbers, keep every function reachable, keep shared components value-level so the parallel designers can rebase, and list what still differs with a reason.
<!-- /ANCHOR:problem -->

<!-- ANCHOR:measured-behavior -->
### Measured Behavior
```text
$ gate.sh (855f64e, brief baseline)
Test run with 2068 tests in 191 suites passed.
$ checkers.sh (clean 855f64e worktree)
anchors: violations=42   playbook: violations=0   convention sources: violations=21   tests: 0
```
<!-- /ANCHOR:measured-behavior -->

---

<!-- ANCHOR:scope -->
## 3. SCOPE

### In Scope
- Review items 2.1 to 2.12 and the smaller items of 2.14 that fit inside these screens.
- Tests for each changed behavior, the changed screenshots, index and contact sheet, and the catalog and playbook entries they touch.
- The must-fix and cheap items of this packet's own `review.md`: opt-in top lift, a steady search panel height, the traffic-light floor, the iCloud error notice, edit-mode alignment and window drag on macOS 14.

### Out of Scope
- 2.13 column shades: twenty screens paint `backgroundBase` themselves, including the screens other designers own.
- The Today band column cap (2.14): capping at five pushes a busy day onto two rows.
- The sidebar People count (2.14): app state holds no such count.
- Key cap and header type at 10.5 points and the zero-padded time column (2.14): negligible or a locale choice.
<!-- /ANCHOR:scope -->

---

<!-- ANCHOR:requirements -->
## 4. REQUIREMENTS

### P0 - Blockers (MUST complete)

| ID | Requirement |
|----|-------------|
| REQ-001 | Every gap of the review is fixed or listed with its reason |
| REQ-002 | No function becomes unreachable; the iCloud command moves to each screen's Command-K panel |
| REQ-003 | The gate passes twice from the final tree and `fork.sh build` prints its `ok` line |

### P1 - Required (complete OR user-approved deferral)

| ID | Requirement |
|----|-------------|
| REQ-004 | Changed behavior has tests: titlebar layout, sidebar width, accessory contrast, iCloud command, Timeline tags, search dates, subtitles, order and size, notes rhythm, pane lines |
| REQ-005 | The changed screenshots are redrawn, copied and set beside the mockups at one point scale |
| REQ-006 | Catalog, playbook, screenshot index and contact sheet follow; the checkers hold the baseline |

> Acceptance criteria for these requirements live in `acceptance-criteria.md`,
> which is the document that decides whether this packet may close.
<!-- /ANCHOR:requirements -->

---

<!-- ANCHOR:success-criteria -->
## 5. SUCCESS CRITERIA

- **SC-001**: The side-by-side images in `~/transcriber-recovery/051-work/sbs/` show each changed screen next to its mockup at one scale.
- **SC-002**: `git apply --check` of `scratch/051.patch` exits 0 on a fresh `855f64e`.
<!-- /ANCHOR:success-criteria -->

---

<!-- ANCHOR:risks -->
## 6. RISKS & DEPENDENCIES

| Type | Item | Impact | Mitigation |
|------|------|--------|------------|
| Risk | Shared files change under parallel designers | Their patches conflict | Value-level edits only; every shared file is listed in the hand-back |
| Risk | Content under the see-through titlebar | Window drag and clicks in the top strip | Only bar screens and the meeting header lift; an AppKit drag strip on every supported macOS; the layout is tested in a titled window, the real feel is not captured |
| Risk | The search sheet grows when Command-K opens | A visible resize | It grows only as far as the action panel needs; reported for a real-window check |
| Dependency | Patch on `855f64e` | Applies only there | `git apply --check` on a fresh checkout |
<!-- /ANCHOR:risks -->

---

<!-- ANCHOR:questions -->
## 10. OPEN QUESTIONS

- What still differs from the mockups is listed in `implementation-summary.md`.
<!-- /ANCHOR:questions -->
