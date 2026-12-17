---
title: "Acceptance Criteria: Phase 46: raycast-layout-search-sidebar"
description: "The criteria the search panel and sidebar step satisfies before it closes, each met with evidence observed in the clone at d5120de."
trigger_phrases:
  - "raycast layout search sidebar acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 46: raycast-layout-search-sidebar

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/046-raycast-layout-search-sidebar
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
| AC-001 | REQ-001 | Given the panel, When a scope is chosen from the menu, Then the request is set as the chip set it and the menu reads it back | `GlobalSearchScopeTests` pass in both final gates; `46-panel-global-search.png` shows the menu with its chevron right of the field | Met | - |
| AC-002 | REQ-002 | Given results, When they are drawn and keys arrive, Then each is one line with a kind icon, the field keeps the arrows, Return and Escape, and Command-K opens a panel whose keys no menu owns | `GlobalSearchRowTests` and `GlobalSearchActionTests` with the main menu check pass; `46b` and `46c` reviewed; the key monitor's live routing checked by code reading only | Met | - |
| AC-003 | REQ-003 | Given each hinted destination, When the real main menu is built, Then a View item with that title binds that key, Command-1 and Command-2 unchanged | `SidebarShortcutTests` and the unchanged `StandardMenuShortcutTests` and `ZoomMenuTests` pass; the list screens' collision tests pass against the new menu | Met | - |
| AC-004 | REQ-004 | Given the final tree, When the gate and build run, Then both pass | `gate-final1.log` and `gate-final2.log`: `2051 tests in 189 suites passed`; `build.log`: the `ok` line | Met | - |
| AC-005 | REQ-005 | Given the sidebar, When it is drawn, Then rows are 32 points under the three headers with a Search row and gray counts, and the column does not clip | `SidebarSectionTests` pass; the `sidebar` gallery and `14-timeline.png` reviewed | Met | - |
| AC-006 | REQ-006 | Given a New tag, When it is drawn, Then it is the neutral gray tag; Command-F routing is not touched | `sidebar` gallery and the `new-feature-badges` and `settings-rows` galleries differ from the `d5120de` render only by the tag; no change to `focusSearchField` or the meeting find bar in the diff | Met | - |
| AC-007 | REQ-007 | Given the change, When the set is redrawn, Then the search and sidebar shots are new and reviewed | `render2.log`: `wrote 105 pictures`; 62 pictures copied, 2 of them new, matching the render byte for byte; the set check prints `RESULT: PASS` | Met | - |
| AC-008 | REQ-008 | Given the records, When the checkers run, Then they hold the baseline | anchors 42 with the same findings as `d5120de`, playbook 0 with 269 for 269, convention 21 with the same findings and 0 | Met | - |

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

Every criterion is met in the clone, handed back as `scratch/046.patch`, which `git apply --check` accepts on a fresh `d5120de`. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
