---
title: "Acceptance Criteria: Phase 38: mode-restyle"
description: "The criteria the mode restyle packet satisfies before it closes, each met with evidence observed in the clone and on main."
trigger_phrases:
  - "mode restyle acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 38: mode-restyle

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/038-mode-restyle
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
| AC-001 | REQ-001 | Given the role map and the theme, When either drifts, Then the gate fails | `gate-tests-first.log`: 33 issues on the `cb13941` theme; `gate-after-theme.log`: `20 tests in 2 suites passed`; `mutant-theme.log` 6 issues, `mutant-map.log` 1 issue, both reverted | Met | - |
| AC-002 | REQ-002 | Given every mode and every accent, When contrast is computed, Then text holds 4.5:1, field edges 3:1 and accent text 6:1 | `scratch/contrast-table.tsv`: 301 pairs, lowest text 4.55, edge 3.12, accent text 6.01; the 6 FAIL rows are the Amber and Green preset fills on Light surfaces, which read the same on the old surfaces; the new suite checks text and edges on the resolved surfaces in the gate | Met | - |
| AC-003 | REQ-003 | Given the change, When the gate and build run, Then both pass | `gate-final-1.log` and `gate-final-2.log`: `1961 tests in 166 suites passed` against `1955 tests in 165 suites` at baseline, 0 baseline names missing; `build.log`: `ok ... Shortcuts metadata` | Met | - |
| AC-004 | REQ-004 | Given future UI work, When it reads the design rules, Then it reaches the mapping | `transcriber-app/design-system/styles/` holds three `DESIGN.md`, three `source.md` with Refero links and `mapping.md`; `transcriber-app/AGENTS.md` and `design-system/README.md` point at it | Met | - |
| AC-005 | REQ-005 | Given the accent and type choices, When the mapping is read, Then each has its evidence | `mapping.md` sections 2 and 3: olive and blue defaults, coral rejected for its likeness to the recording red, Nunito Sans kept with the reasons | Met | - |
| AC-006 | REQ-006 | Given the change, When the set is redrawn, Then before and after exist and were compared | `scratch/screenshots-before/` 273 PNGs from `cb13941`; `render-after.log` `wrote 273 pictures`, 259 changed; `check_set.py` `RESULT: PASS`; pairs in `~/transcriber-recovery/038-work/compare/` checked against the three Refero previews | Met | - |
| AC-007 | REQ-007 | Given the records, When the checkers run, Then they hold the baseline | anchors `violations=1`, playbook `violations=0`, convention 21 and 0, all as before; the CI guard lists 112 suites, as before, without the new one | Met | - |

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

Every criterion is met in the clone at `442bd37`, handed back as `scratch/038.patch`, which applies to main at `cb13941`. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
