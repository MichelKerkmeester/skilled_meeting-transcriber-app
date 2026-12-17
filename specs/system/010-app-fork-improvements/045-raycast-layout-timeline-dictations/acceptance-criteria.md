---
title: "Acceptance Criteria: Phase 45: raycast-layout-timeline-dictations"
description: "The criteria the Timeline and Dictations step satisfies before it closes, each met with evidence observed in the clone at b7ab1e9."
trigger_phrases:
  - "raycast layout timeline dictations acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 45: raycast-layout-timeline-dictations

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/045-raycast-layout-timeline-dictations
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
| AC-001 | REQ-001 | Given either list, When the arrows, Return, Escape, Command-J or Command-K arrive, Then the documented action runs for the focus | `ActivityKeyTests` and `ActivityActionTests` pass in both final gates; the panel keys are routed by `ActivityListModel` by code reading only | Met | - |
| AC-002 | REQ-002 | Given each row kind, When the panel opens, Then it lists the row's actions with keys no menu owns, Paste to front app on Command-Return and delete last in coral behind a confirmation | `ActivityActionTests` and the main menu collision test with its Return probe in `ActivityKeyTests` pass; `14b` and `15b` reviewed | Met | - |
| AC-003 | REQ-003 | Given an invitation, When it is closed, Then the next notice shows and the closed one stays closed after a config round trip | `ActivityHeaderTests` notice order and JSON round trip pass; `15` and `15c` reviewed | Met | - |
| AC-004 | REQ-004 | Given the final tree, When the gate and build run, Then both pass | `gate-final1.log` and `gate-final2.log`: `2034 tests in 184 suites passed`; `build2.log`: the `ok` line | Met | - |
| AC-005 | REQ-005 | Given either page, When it is drawn, Then the search field tops it, the figures are one gray line and the first row follows | `14-timeline.png`, `15-dictations.png`, `16-dictations-empty.png` and the `stats-line` gallery reviewed | Met | - |
| AC-006 | REQ-006 | Given any row, When it is drawn, Then it is one line with the time left and app and kind right, with no button | `ActivityRowTests` pass; the `dictation-row` gallery reviewed | Met | - |
| AC-007 | REQ-007 | Given the change, When the set is redrawn, Then the shots include the panel and notice states | `render2.log`: `wrote 103 pictures`; 9 pictures copied, 4 of them new, `stat-tiles.png` removed; the set check prints `RESULT: PASS` | Met | - |
| AC-008 | REQ-008 | Given the records, When the checkers run, Then they hold the baseline | anchors 42 with the same findings as `b7ab1e9`, playbook 0 with 269 for 269, convention 21 with the same findings and 0 | Met | - |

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

Every criterion is met in the clone, handed back as `scratch/045.patch`, which `git apply --check` accepts on a fresh `b7ab1e9`. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
