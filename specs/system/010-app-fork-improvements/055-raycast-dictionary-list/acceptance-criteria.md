---
title: "Acceptance Criteria: Phase 55: raycast-dictionary-list"
description: "The criteria the Dictionary list step satisfies before it closes, each with evidence observed in the clone, rebased after review onto d81a564."
trigger_phrases:
  - "raycast dictionary list acceptance criteria"
importance_tier: "important"
contextType: "implementation"
---
<!-- SPECKIT_TEMPLATE_SOURCE: acceptance-criteria | v2.4 -->
# Acceptance Criteria: Phase 55: raycast-dictionary-list

<!-- HVR_REFERENCE: .skilled/skills/sk-doc/sk-create-with-human-voice/references/hvr-rules.md -->

> This document decides whether the packet may close. A packet is closeable when
> every row below is `Met`, `Waived` or `Superseded`. A `Waived` or `Superseded`
> row MUST name an ADR that exists in `decision-record.md`.

---

<!-- ANCHOR:metadata -->
## 1. METADATA

**Packet:** system/010-app-fork-improvements/055-raycast-dictionary-list
**Level:** 2
**Status:** Closed on 2026-12-18 in the recB lane as superseded by 088-dictionary-inline-fields
**Date:** 2026-12-12
<!-- /ANCHOR:metadata -->

---

<!-- ANCHOR:criteria -->
## 2. CRITERIA

One row per criterion. `AC-ID` is stable once written: supersede a criterion, never renumber it.

| AC-ID | REQ | Given / When / Then | Verification | Status | Waiver |
|-------|-----|---------------------|--------------|--------|--------|
| AC-001 | REQ-001 | Given the Dictionary, When it opens, edits, shows Command-K or marks words, Then it draws the 2A list, inline editor, panel and bulk bar | Renders 17, 17b, 17c, 17d and 18 in `~/transcriber-recovery/055-work/after-r/screens/dark/`, side by side with the mock in `~/transcriber-recovery/055-work/sbs/`, after the review fixes | Met | - |
| AC-002 | REQ-002 | Given thresholds, tags, import, export and suggestions, When a person looks for them, Then each is still reachable and the store is unchanged | Presets and the slider in the panel and the editor; tags by hover, Command-T and the bulk bar; import and export in the panel; the switch in the list and the panel; `CustomWord` and the codec untouched; CLI and relay tests pass alone | Met | - |
| AC-003 | REQ-003 | Given the final tree, When the gate and build run, Then both pass | Loop round 1, from the final tree: `~/transcriber-recovery/055-work/loop/r1-gate2.log` passed clean, `Test run with 2107 tests in 194 suites passed`. `r1-gate1.log` failed only in Dictionary CLI write, Dictionary external change and StreamingVadController, which pass in `r1-gate1-flakes.log` (68 tests in 3 suites). The earlier seed runs had no clean full run. `r1-build.log`: the `ok` line | Met | - |
| AC-004 | REQ-004 | Given the changed behavior, When the tests run, Then they cover it and the keys avoid the menu | Nine tests in `dictionary-list-layout-tests.swift`, the Default chip asserted again in round 1, including the menu collision test, keyboard marking and the Command-K while editing outcome | Met | - |
| AC-005 | REQ-005 | Given the change, When the set is redrawn, Then the states sit beside the mock with numbers and differences | `render-after-r.log`: `wrote 117 pictures`; five sbs images; numbers and differences in `implementation-summary.md` | Met | - |
| AC-006 | REQ-006 | Given the records, When the checkers run, Then they hold the baseline | anchors 42 with the same findings as `85782c0` (diff empty), playbook 0, convention 21 and 0 | Met | - |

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

**Closeable:** Yes. Closed on 2026-12-18 in the recB lane as superseded.

Every row is `Met` from evidence observed in the clone, rebased after review onto d81a564 on 2026-12-12 (one full gate run clean at 2107 tests in 194 suites, the other failing only in timing suites that pass on rerun, and the build printing its `ok` line). The rows stay Met because they record what was observed at landing. The packet is superseded on purpose by 088-dictionary-inline-fields, which rebuilt the page as an editable table on the operator's request that fields be visible by default: at HEAD `DictionaryEditRow` has zero hits and the four-case `DictionarySort` became `DictionarySortKey` with a key-and-direction sort. The capabilities this packet introduced stay reachable in 088's evolved form, which 088 required to keep working. The supersession is recorded in decision-record.md ADR-001. The patch artifact `scratch/055.patch` is gitignored and absent, so the patch check cannot re-run. The code is verified at HEAD instead. This packet's manual checks are moot for the replaced design. The live manual and VoiceOver checks belong to 088 and stay with the operator.
<!-- /ANCHOR:closure -->
