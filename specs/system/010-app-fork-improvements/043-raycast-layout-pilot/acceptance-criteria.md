---
title: "Acceptance Criteria: Phase 43: raycast-layout-pilot"
description: "The criteria the Raycast layout pilot satisfies before it closes, each met with evidence observed in the clone on top of 250fa18 with 041.patch."
trigger_phrases:
  - "raycast layout pilot acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 43: raycast-layout-pilot

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/043-raycast-layout-pilot
**Level:** 2
**Status:** Complete
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the list, When up, down, Return and Escape arrive or the items change, Then the selection moves, runs, goes back and survives | `TranscriberListSelectionTests` and `TranscriberKeyRoutingTests` pass in both final gates | Met | - |
| AC-002 | REQ-002 | Given a key, When a menu item owns it, a field is focused or the composer is focused, Then the window does not take it | `TranscriberKeyRoutingTests` covers each focus kind, Delete and plain typing, and compares every list shortcut with `AppDelegate().standardMenus().mainMenu`; Stop is marked menu-owned | Met | - |
| AC-003 | REQ-003 | Given meetings and events, When the band is built, Then it shows today's cards in order with the right count and the empty line | `TodayOverviewTests` passes: grouping, empty day, midnight, live across midnight, ended and hidden events, dedupe, many meetings; `02-meetings-today.png` and `02b-meetings-today-quiet-day.png` reviewed | Met | - |
| AC-004 | REQ-004 | Given the composer, When the user moves across screens, Then it stays one instance with its draft | `WindowAppearanceTests` "persistent chat keeps its native editor and draft across browsing destinations" passes in both final gates; `01c-meetings-chat-panel.png` reviewed | Met | - |
| AC-005 | REQ-005 | Given the final tree, When the gate and build run, Then both pass | `gate-final-1.log` and `gate-final-2.log`: `1980 tests in 173 suites passed`; `build-2.log`: the `ok` line | Met | - |
| AC-006 | REQ-006 | Given the decisions, When the list is drawn, Then rows, bar, panel and key caps follow them | `01-meetings-list.png`, `01b-meetings-action-panel.png`, `01d-meetings-narrow.png` and the three component galleries reviewed; the gaps are listed in the summary | Met | - |
| AC-007 | REQ-007 | Given the change, When the set is redrawn, Then the meeting shots include the panel and chat states | `render-final.log`: `wrote 97 pictures`; 10 pictures copied into the set, 02-meetings-coming-up removed | Met | - |
| AC-008 | REQ-008 | Given the records, When the checkers run, Then they hold the baseline | anchors 1, playbook 0 with 269 scenarios for 269 entries, convention 21 and 0 | Met | - |

### Status values

| Value | Meaning |
|-------|---------|
| `Met` | Verified. The Verification cell names evidence that was actually observed. |
| `Unmet` | Not yet satisfied. Blocks closure. |
| `Waived` | Deliberately not pursued. Requires an ADR in the Waiver cell. |
| `Superseded` | Replaced by a different criterion or decision. Requires an ADR in the Waiver cell. |

### Waiver cell

Write `-` when the row is `Met` or `Unmet`. Write `ADR-NNN` when the row is
`Waived` or `Superseded`, naming a decision record that exists in
`decision-record.md`. A waiver naming an ADR that is not there fails validation.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met in the clone, handed back as `scratch/043.patch`, which `git apply --check` accepts on a fresh `250fa18` with `041.patch` applied. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
