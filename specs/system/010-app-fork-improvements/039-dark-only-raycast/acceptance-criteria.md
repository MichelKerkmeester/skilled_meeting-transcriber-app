---
title: "Acceptance Criteria: Phase 39: dark-only-raycast"
description: "The criteria the Dark-only Raycast packet satisfies before it closes, each met with evidence observed in the clone and checked against main."
trigger_phrases:
  - "dark only raycast acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 39: dark-only-raycast

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/039-dark-only-raycast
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
| AC-001 | REQ-001 | Given a saved config naming light, system or ultraDark, When it loads, Then it loads as Dark with other settings kept and is written back without the keys | `gate-tests-first.log`: 35 issues on the `c0cfee8` source; final gates pass the decode, config-store and apply tests; `mutant-config.log` 10 issues | Met | - |
| AC-002 | REQ-002 | Given the settings definitions, When the manual and voice snapshots are read, Then no appearance other than Dark is offered | "no setting offers an appearance other than dark" passes in both final gates; `mutant-choice.log` 12 issues; the Theme row and sidebar switcher are gone from `29-settings-appearance.png` | Met | - |
| AC-003 | REQ-003 | Given the role map and the theme, When either drifts or contrast or hierarchy fails, Then the gate fails | `TranscriberModeStyleTests` passes; `mutant-theme.log` 2 issues; `mutant-map.log` 1 issue; `scratch/contrast-table.tsv` 107 pairs, 0 FAIL, steps 2.07 and 1.61 | Met | - |
| AC-004 | REQ-004 | Given the change, When the gate and build run, Then both pass | `gate-final-1.log` and `gate-final-2.log`: `1958 tests in 167 suites passed` against `1961 tests in 166 suites`; the 13 missing names are removed or renamed mode tests; `build-final.log`: `ok ... Shortcuts metadata` | Met | - |
| AC-005 | REQ-005 | Given the Raycast reference, When `mapping.md` is read, Then each rule is applied, adapted or not applied with a reason | `mapping.md` sections 3 and 4: the accent and preset decision and 35 ledger rows over color, shape, depth, type and components: 15 applied (2 already in place), 6 adapted, 13 not applied, 1 with no Raycast rule | Met | - |
| AC-006 | REQ-006 | Given the removed modes, When the tree is searched, Then their material is gone or rewritten | Granola and Warp folders and the Light and Ultra Dark screenshot folders deleted (186 files); sources grep clean of the removed API; remaining doc mentions name the removal or are dated test records | Met | - |
| AC-007 | REQ-007 | Given the change, When the set is redrawn, Then it is reviewed | `render-after.log` `wrote 91 pictures`, 84 changed against the `c0cfee8` Dark set; `check_set.py` `RESULT: PASS`; pairs in `~/transcriber-recovery/039-work/compare/` compared with the Raycast preview | Met | - |
| AC-008 | REQ-008 | Given the records, When the checkers run, Then they hold the baseline | anchors `violations=1`, playbook `violations=0`, convention 21 and 0, all as at baseline | Met | - |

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

Every criterion is met in the clone at `a32b405`, handed back as `scratch/039.patch` (359 files), which `git apply --check` accepts on main at `c0cfee8`. Nothing is applied on main or installed.
<!-- /ANCHOR:closure -->
