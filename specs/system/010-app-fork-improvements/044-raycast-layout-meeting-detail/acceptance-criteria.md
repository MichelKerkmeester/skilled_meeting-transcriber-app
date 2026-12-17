---
title: "Acceptance Criteria: Phase 44: raycast-layout-meeting-detail"
description: "The criteria the meeting page step satisfies before it closes, each met with evidence observed in the clone at b0a1090."
trigger_phrases:
  - "raycast layout meeting detail acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 44: raycast-layout-meeting-detail

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/044-raycast-layout-meeting-detail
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
| AC-001 | REQ-001 | Given a meeting page, When Return, Escape, Command-J or Command-K arrive, Then the documented action runs for the focus | `MeetingDetailPrimaryActionTests` and `MeetingDetailKeyTests` pass in both final gates | Met | - |
| AC-002 | REQ-002 | Given each meeting state, When the panel opens, Then it lists every former header action with a unique key that no menu owns, Delete coral behind a confirmation | `MeetingDetailActionPanelTests` and the main menu collision test in `MeetingDetailKeyTests` pass; `04b-meeting-action-panel.png` reviewed | Met | - |
| AC-003 | REQ-003 | Given the composer, When it opens on a meeting page or the list, Then it floats over the bar as one instance and Escape closes it | `MeetingsComposerPanelTests` passes; `04c-meeting-chat-panel.png` and `01c-meetings-chat-panel.png` reviewed; the Escape path is by code reading only | Met | - |
| AC-004 | REQ-004 | Given the final tree, When the gate and build run, Then both pass | `gate-final3.log` and `gate-final4.log`: `2012 tests in 180 suites passed`; `build.log`: the `ok` line | Met | - |
| AC-005 | REQ-005 | Given the page, When it is drawn, Then the header has at most two controls, coral and amber tags and the key-cap player | `04`, `06`, `07`, `08`, `09` and `10` meeting shots reviewed; gaps listed in the summary | Met | - |
| AC-006 | REQ-006 | Given the list, When it is drawn, Then the five gaps are closed | `MeetingsListGapTests` passes; `02c-meetings-today-folder.png` and the `meeting-row` gallery reviewed; Settings text reads Today | Met | - |
| AC-007 | REQ-007 | Given the change, When the set is redrawn, Then the meeting shots include the panel and composer states | `render2.log`: `wrote 100 pictures`; 19 pictures copied, 3 of them new | Met | - |
| AC-008 | REQ-008 | Given the records, When the checkers run, Then they hold the baseline | anchors 42 with the same findings as `b0a1090`, playbook 0 with 269 for 269, convention 21 and 0 | Met | - |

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

Every criterion is met in the clone, handed back as `scratch/044.patch`, which `git apply --check` accepts on a fresh `b0a1090`. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
