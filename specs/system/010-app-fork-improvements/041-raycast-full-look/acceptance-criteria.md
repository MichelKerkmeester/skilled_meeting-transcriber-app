---
title: "Acceptance Criteria: Phase 41: raycast-full-look"
description: "The criteria the Raycast full look packet satisfies before it closes, each met with evidence observed in the clone and checked against 250fa18."
trigger_phrases:
  - "raycast full look acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 41: raycast-full-look

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/041-raycast-full-look
**Level:** 2
**Status:** Complete
**Date:** 2026-12-11
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the app sources, When they are searched and drawn, Then no plain control is blue or green | Grep audit of the sources: no system hue, no `accentColor`, no literal chromatic hex outside the theme; every coral, amber, green and blue site is a status, live, destructive, agent or category use; `01-meetings-list.png`, `04-meeting-notes.png`, `29-settings-appearance.png`, `buttons.png` and `segmented-switch.png` show gray and white controls | Met | - |
| AC-002 | REQ-002 | Given a saved config naming any accent preset, When it loads and saves, Then other settings stay and the key is gone; no accent setting exists | `red.log`: 30 issues on `250fa18`; `TranscriberNeutralAccentTests` passes in the final gates for all seven stored values, through the config store, and for the removed setting | Met | - |
| AC-003 | REQ-003 | Given the role map and the theme, When either drifts or a pair falls under its target, Then the gate fails | `TranscriberModeStyleTests` pins 22 roles; `TranscriberColorRolesTests` checks Iron on Mist 5.89 at its lowest, Mist text 6.97, coral text 5.20, dark ink on coral 5.22; `mapping.md` section 7 | Met | - |
| AC-004 | REQ-004 | Given the change, When the gate and build run, Then both pass | `gate-final-2.log`, `gate-final-3.log`, `gate-final-4.log`: `1958 tests in 168 suites passed`; `gate-final-1.log` failed once in a dictionary CLI notification test that passed in the three later runs; `build.log`: the `ok` line | Met | - |
| AC-005 | REQ-005 | Given the theme fonts, When they resolve, Then they are bundled Inter faces on the Raycast scale | `TranscriberTypographyTests` passes: every weight resolves to an `Inter-*` face from the bundle with stable digits; `TranscriberMetricsTests` pins title1 at 24 medium | Met | - |
| AC-006 | REQ-006 | Given the added colors, When the docs are read, Then each has a role | `raycast/DESIGN.md` "Skilled Transcriber extension" section; `mapping.md` section 4 | Met | - |
| AC-007 | REQ-007 | Given content wider than the sidebar column, When it is laid out, Then its leading edge stays at the window edge | `red-sidebar.log`: 4 issues on the old composition, content at -72 points; the test passes in the final gates. The operator's trigger was not reproduced with fixtures, long names, long folders, zoom 90 to 150, window resizes or divider drags, as the summary states | Met | - |
| AC-008 | REQ-008 | Given the proposal, When it is read, Then every screen has change, reason, effort, risk and questions, with an order | `layout-proposal.md` sections 3 to 5 | Met | - |
| AC-009 | REQ-009 | Given the change, When the set is redrawn and the checkers run, Then the pictures are reviewed and the checkers hold the baseline | `render-3.log` `wrote 91 pictures`; anchors 1, playbook 0, convention 21 and 0, as at baseline | Met | - |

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
`decision-record.md`. A waiver naming an ADR that is not there fails validation:
the point of a waiver is that someone recorded the reasoning, so an unbacked
waiver is treated as an unmet criterion rather than as a pass.
<!-- /ANCHOR:criteria -->

---

<!-- ANCHOR:closure -->
## 3. CLOSURE STATEMENT

**Closeable:** Yes

Every criterion is met in the clone, handed back as `scratch/041.patch`, which `git apply --check` accepts on a fresh checkout of `250fa18`. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
